# frozen_string_literal: true

require_relative "../support/method_renames"

module DurableRubyUpgradeHelper
  module Rules
    module ActiveSupport
      # Active Support core extensions that were renamed or removed.
      class RenamedMethods < Support::MethodRenames
        summary "Replace renamed or removed Active Support core extensions."
        changelog(
          "4.0 activesupport: Deprecates the compatibility method Module#local_constant_names, use Module#local_constants instead",
          "4.1 activesupport: Remove deprecated Module#local_constant_names in favor of Module#local_constants",
          "5.0 activesupport: Deprecate Module.local_constants. Please use Module.constants(false) instead",
          "5.0 activesupport: Deprecated Module#qualified_const_ in favour of the builtin Module#const_ methods",
          "5.1 activesupport: Remove deprecated method Module.local_constants",
          "5.1 activesupport: Remove deprecated methods Module.qualified_const_defined?, ...",
          "5.2 activesupport: Deprecate Module#reachable? method",
          "5.2 activesupport: Deprecate Inflections#acronym_regex (deprecate :acronym_regex, no CHANGELOG entry)",
          "6.0 activesupport: Remove deprecated Module#reachable? method",
          "6.0 activesupport: Remove deprecated #acronym_regex method from Inflections",
          "6.0 activesupport: Rename Module#parent, Module#parents, and Module#parent_name to module_parent, ...",
          "6.0 activesupport: Deprecate ActiveSupport::Multibyte::Unicode#downcase/upcase/swapcase in favor of String#downcase/upcase/swapcase",
          "6.0 activesupport: Deprecate ActiveSupport::Multibyte::Unicode#normalize and ActiveSupport::Multibyte::Chars#normalize in favor of String#unicode_normalize",
          "6.0 activesupport: Deprecate ActiveSupport::Multibyte::Chars.consumes? in favor of String#is_utf8?",
          "6.0 activesupport: Deprecate ActiveSupport::Multibyte::Unicode#pack_graphemes(array) and #unpack_graphemes(string)",
          "6.1 activesupport: Remove deprecated Module#parent_name, Module#parent and Module#parents",
          "6.1 activesupport: Remove deprecated ActiveSupport::Multibyte::Chars#consumes? and ActiveSupport::Multibyte::Chars#normalize",
          "6.1 activesupport: Deprecate ActiveSupport::Multibyte::Unicode.default_normalization_form",
          "6.1 activesupport: Remove deprecated ActiveSupport::Multibyte::Unicode.pack_graphemes, ... downcase, upcase and swapcase",
          "7.0 activesupport: Remove deprecate ActiveSupport::Multibyte::Unicode.default_normalization_form",
          "7.0 activesupport: ActiveSupport::DescendantsTracker now mostly delegate to Class#descendants on Ruby 3.1 (direct_descendants deprecated)",
          "7.1 activesupport: DescendantsTracker#direct_descendants removed in 1aa24639f7 (no CHANGELOG entry)",
          "8.0 activesupport: Deprecate Benchmark.ms core extension",
          "8.1 activesupport: Remove deprecated Benchmark.ms method",
          "8.1 activesupport: Deprecate String#mb_chars and ActiveSupport::Multibyte::Chars"
        )

        UNICODE = "ActiveSupport::Multibyte::Unicode"
        # Rails' normalization forms and Ruby's names for them.
        NORMALIZATION_FORMS = { "c" => "nfc", "d" => "nfd", "kc" => "nfkc", "kd" => "nfkd" }.freeze
        # +str.mb_chars+, the receiver of Chars#normalize.
        MB_CHARS = lambda do |receiver|
          receiver.is_a?(Prism::CallNode) && receiver.name == :mb_chars && receiver.arguments.nil? && receiver.block.nil?
        end

        # +ActiveSupport::Inflector.inflections+ (with or without a locale) or
        # +Inflections.instance+, the receivers of Inflections#acronym_regex.
        INFLECTIONS = lambda do |receiver|
          receiver.is_a?(Prism::CallNode) && receiver.block.nil? &&
            (receiver.name == :inflections ||
              (receiver.name == :instance && receiver.receiver&.slice&.end_with?("Inflections")))
        end

        # Unicode.downcase(str) => str.downcase
        def self.string_method(name)
          lambda do |node|
            args = node.arguments&.arguments || []
            next unless args.size == 1

            arg = args.first
            simple = arg.is_a?(Prism::LocalVariableReadNode) || arg.is_a?(Prism::InstanceVariableReadNode) ||
                     arg.is_a?(Prism::StringNode) || (arg.is_a?(Prism::CallNode) && arg.arguments.nil? && arg.block.nil?)
            "#{simple ? arg.slice : "(#{arg.slice})"}.#{name}"
          end
        end

        # Benchmark.ms { ... } => ActiveSupport::Benchmark.realtime(:float_millisecond) { ... }
        def self.benchmark_realtime(node)
          call = "ActiveSupport::Benchmark.realtime(:float_millisecond"
          case node.block
          when Prism::BlockNode then "#{call}) #{node.block.slice}"
          when Prism::BlockArgumentNode then "#{call}, #{node.block.slice})"
          end
        end

        # str.mb_chars.normalize(:kd) => str.unicode_normalize(:nfkd); with no
        # form, Rails' default (:kc, unless the app changed it).
        def self.chars_normalize(node)
          arg = node.arguments&.arguments&.first
          form = arg ? arg.is_a?(Prism::SymbolNode) && NORMALIZATION_FORMS[arg.unescaped] : "nfkc"
          return unless form

          string = node.receiver.receiver
          "#{"#{string.slice}." if string}unicode_normalize(:#{form})"
        end

        rename :local_constant_names, "constants(false).map(&:to_s)", receiver: :class_like, args: 0,
                                                                      deprecated: "4.0", removed: "4.1"
        rename :local_constants, "constants(false)", receiver: :any, args: 0, deprecated: "5.0", removed: "5.1"
        rename :qualified_const_get, "const_get", receiver: :any, deprecated: "5.0", removed: "5.1"
        rename :qualified_const_defined?, "const_defined?", receiver: :any, deprecated: "5.0", removed: "5.1"
        rename :qualified_const_set, "const_set", receiver: :any, deprecated: "5.0", removed: "5.1"
        rename :reachable?, receiver: :class_like, args: 0, deprecated: "5.2", removed: "6.0",
                            hint: "inline its body: `!mod.anonymous? && mod.name.safe_constantize.equal?(mod)`"
        rename :acronym_regex, receiver: INFLECTIONS, args: 0, deprecated: "5.2", removed: "6.0",
                               hint: "build the pattern from `acronyms.values`, e.g. " \
                                     "`Regexp.union(inflections.acronyms.values)`"
        rename :parent, "module_parent", receiver: :class_like, args: 0, deprecated: "6.0", removed: "6.1"
        rename :parent_name, "module_parent_name", receiver: :class_like, args: 0, deprecated: "6.0", removed: "6.1"
        rename :parents, "module_parents", receiver: :class_like, args: 0, deprecated: "6.0", removed: "6.1"
        %i[downcase upcase swapcase].each do |name|
          rename name, string_method(name), receiver: UNICODE, deprecated: "6.0", removed: "6.1",
                                            hint: "use `String##{name}`"
        end
        rename :normalize, receiver: UNICODE, deprecated: "6.0", removed: "6.1", hint: "use `String#unicode_normalize`"
        rename :normalize, ->(node) { chars_normalize(node) }, receiver: MB_CHARS, args: 1, deprecated: "6.0",
                                                               removed: "6.1"
        rename :normalize, ->(node) { chars_normalize(node) }, receiver: MB_CHARS, args: 0, deprecated: "6.0",
                                                               removed: "6.1", fix: :unsafe,
                                                               hint: "use `unicode_normalize(:nfkc)`, Rails' default form"
        # Rails 6.0's body; is_utf8?, which the deprecation suggests, also checks validity.
        rename :consumes?, string_method("encoding.equal?(Encoding::UTF_8)"), receiver: "ActiveSupport::Multibyte::Chars",
                                                                              args: 1, deprecated: "6.0", removed: "6.1"
        # Only Unicode.normalize and Chars#normalize read it, and 6.1 removed both.
        rename :default_normalization_form=, receiver: UNICODE, args: 1, deprecated: "6.1", removed: "7.0",
                                             hint: "delete it; nothing reads it since Rails 6.1 (pass the form " \
                                                   "to `unicode_normalize` instead)"
        rename :default_normalization_form, receiver: UNICODE, args: 0, deprecated: "6.1", removed: "7.0",
                                            hint: "use the form you pass to `unicode_normalize` (Rails' default was :nfkc)"
        rename :pack_graphemes, receiver: UNICODE, deprecated: "6.0", removed: "6.1",
                                hint: 'use `array.flatten.pack("U*")`'
        rename :unpack_graphemes, receiver: UNICODE, deprecated: "6.0", removed: "6.1",
                                  hint: "use `string.scan(/\\X/).map(&:codepoints)`"
        rename :direct_descendants, "subclasses", receiver: :class_like, args: 0, deprecated: "7.0", removed: "7.1"
        # Rails 8.0's Benchmark.ms is exactly this; it needs Rails 8.0, hence unsafe.
        rename :ms, ->(node) { benchmark_realtime(node) },
               receiver: "Benchmark", deprecated: "8.0", removed: "8.1", fix: :unsafe,
               hint: "use `ActiveSupport::Benchmark.realtime(:float_millisecond) { ... }` (Rails 8.0+)"
        rename :mb_chars, receiver: :any, args: 0, deprecated: "8.1",
                          hint: "call String methods directly (`upcase`, `unicode_normalize`, ...)"
      end
    end
  end
end
