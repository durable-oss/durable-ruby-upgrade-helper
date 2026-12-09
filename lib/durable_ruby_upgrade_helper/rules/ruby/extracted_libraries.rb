# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Ruby
      # Standard libraries that Ruby stopped shipping, or turned into bundled
      # gems. A bundled gem is installed with Ruby, but under Bundler it loads
      # only when the Gemfile or gemspec lists it, so `require "csv"` raises
      # LoadError on Ruby 3.4 in an app whose Gemfile.lock lacks csv.
      #
      # Offenses are skipped when the nearest Gemfile.lock has the gem; for
      # bundled gems, also when there is no Gemfile.lock (plain `ruby` loads them).
      class ExtractedLibraries < Rule
        subject "ruby"
        deprecated "3.0"
        versions_per_offense true
        summary "Add libraries that left Ruby's default gems to the Gemfile."
        changelog "3.0 NEWS: WEBrick has been removed from the Ruby standard library",
                  "3.0 NEWS: SDBM has been removed from the Ruby standard library",
                  "3.0 NEWS: net-telnet and xmlrpc have been removed from the bundled gems",
                  "3.1 NEWS: The following default gems are now bundled gems: net-ftp, net-imap, net-pop, " \
                  "net-smtp, matrix, prime, debug",
                  "3.1 NEWS: The following gems has been removed from the Ruby standard library: dbm, gdbm, tracer",
                  "3.3 NEWS: RubyGems and Bundler warn if users do require the following gems without adding " \
                  "them to Gemfile or gemspec",
                  "3.3 NEWS: racc is promoted to bundled gems",
                  "3.4 NEWS: The following bundled gems are promoted from default gems",
                  "4.0 NEWS: The following bundled gems are promoted from default gems",
                  "4.0 NEWS: CGI library is removed from the default gems"

        Library = Struct.new(:kind, :deprecated, :removed, keyword_init: true)

        # gem name => what happened. :removed means Ruby no longer ships it;
        # :bundled means it ships as a bundled gem.
        LIBRARIES = {
          **%w[webrick sdbm net-telnet xmlrpc].to_h { |g| [g, Library.new(kind: :removed, deprecated: "3.0", removed: "3.0")] },
          **%w[dbm gdbm tracer].to_h { |g| [g, Library.new(kind: :removed, deprecated: "3.1", removed: "3.1")] },
          **%w[net-ftp net-imap net-pop net-smtp matrix prime debug].to_h do |g|
            [g, Library.new(kind: :bundled, deprecated: "3.1", removed: "3.1")]
          end,
          "racc" => Library.new(kind: :bundled, deprecated: "3.3", removed: "3.3"),
          **%w[abbrev base64 bigdecimal csv drb getoptlong mutex_m nkf observer resolv-replace rinda
               syslog].to_h { |g| [g, Library.new(kind: :bundled, deprecated: "3.3", removed: "3.4")] },
          **%w[ostruct pstore benchmark logger rdoc win32ole irb reline readline fiddle].to_h do |g|
            [g, Library.new(kind: :bundled, deprecated: "3.4", removed: "4.0")]
          end,
          "cgi" => Library.new(kind: :removed, deprecated: "4.0", removed: "4.0")
        }.freeze

        # Required paths that do not start with their gem's name.
        FEATURES = { "kconv" => "nkf" }.freeze
        # Still part of Ruby after the rest of its library left.
        KEPT = %w[cgi/escape].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :require && (node.receiver.nil? || constant_name(node.receiver) == "Kernel")

          path = arguments(node).first
          return unless arguments(node).size == 1 && path.is_a?(Prism::StringNode)

          feature = path.unescaped
          gem = gem_for(feature)
          return unless gem && !locked_gem?(gem)

          library = LIBRARIES.fetch(gem)
          return if library.kind == :bundled && !bundler?

          add_offense(node, message: message(feature, gem, library),
                            deprecated_in: library.deprecated, removed_in: library.removed)
        end

        private

        def gem_for(feature)
          return if KEPT.include?(feature)
          return FEATURES[feature] if FEATURES.key?(feature)

          first, second = feature.split("/", 3)
          name = first == "net" && second ? "net-#{second}" : first
          name if LIBRARIES.key?(name)
        end

        def bundler?
          !Rule.lockfile_for(File.dirname(File.expand_path(file.path))).nil?
        end

        def message(feature, gem, library)
          text =
            if library.kind == :removed
              "`#{feature}` is no longer part of Ruby since #{library.removed}; add `gem \"#{gem}\"` to the Gemfile."
            else
              "`#{gem}` is a bundled gem since Ruby #{library.removed}; under Bundler `require \"#{feature}\"` " \
                "fails unless the Gemfile or gemspec lists it. Add `gem \"#{gem}\"`."
            end
          text += " For CGI.escape and escapeHTML alone, `require \"cgi/escape\"` is enough." if gem == "cgi"
          text
        end
      end
    end
  end
end
