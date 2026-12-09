# frozen_string_literal: true

module DurableRubyUpgradeHelper
  # Versions keyed by what they are versions of: "ruby", "rails", or any gem
  # name. Used for the versions a project runs today (read from its files),
  # and for --target and --from.
  #
  # @example
  #   Versions.parse("ruby=3.4,rails=7.1")["rails"] # => "7.1"
  class Versions
    include Enumerable

    NAME = /\A[A-Za-z0-9][\w.-]*\z/
    LABELS = { "ruby" => "Ruby", "rails" => "Rails" }.freeze
    # Rails ships as gems that share one version; a project that locks only
    # some of them (activerecord without rails, say) still runs that Rails.
    RAILS_COMPONENTS = %w[railties activesupport activemodel activerecord actionpack actionview
                          activejob actionmailer actioncable activestorage actionmailbox actiontext].freeze

    # @param name [String]
    # @return [String] "Ruby", "Rails", or the gem name unchanged
    def self.label(name)
      LABELS.fetch(name, name)
    end

    # Builds versions from command-line or config input.
    #
    # @param input [Versions, Hash, String, Array<String>, nil] a mapping, or
    #   "name=version" pairs separated by commas
    # @param what [String] the setting's name, for error messages
    # @return [Versions]
    # @raise [ConfigurationError] for a bare version, a bad name, or a bad version
    def self.parse(input, what: "version")
      case input
      when Versions then input
      when nil then new
      when Hash then new(input.to_h { |name, version| [name.to_s, version.to_s] }, what: what)
      when String, Array then new(pairs(Array(input), what), what: what)
      else raise ConfigurationError, "#{what}: expected name=version pairs, got #{input.inspect}"
      end
    end

    # Reads the versions a project runs today: every gem in its Gemfile.lock,
    # and Ruby from the lockfile's RUBY VERSION, .ruby-version, .tool-versions,
    # or the Gemfile's +ruby+ line, in that order.
    #
    # @param root [String] project root
    # @return [Versions]
    def self.detect(root)
      found = {}
      lock = File.join(root, "Gemfile.lock")
      lock_text = File.file?(lock) ? File.read(lock) : ""
      lock_text.scan(/^ {4}([\w.-]+) \(([^)\s-]+)[^)]*\)$/) { |name, version| found[name] ||= version }
      found["rails"] ||= found.values_at(*RAILS_COMPONENTS).compact.first
      ruby = lock_text[/^RUBY VERSION\n\s+ruby (\d[\d.]*)/, 1] ||
             read_first(root, ".ruby-version", /\A\s*(?:ruby-)?(\d+(?:\.\d+)*)/) ||
             read_first(root, ".tool-versions", /^ruby\s+(\d+(?:\.\d+)*)/) ||
             read_first(root, "Gemfile", /^\s*ruby\s*\(?\s*["'](?:~>\s*|>=\s*)?(\d+(?:\.\d+)*)/)
      found["ruby"] = ruby if ruby
      new(found.compact, what: "detected version")
    end

    def self.pairs(items, what)
      items.flat_map { |item| item.to_s.split(",") }.map(&:strip).reject(&:empty?).to_h do |pair|
        name, version = pair.split("=", 2)
        unless version
          raise ConfigurationError, "#{what}: #{pair.inspect} has no name; write NAME=VERSION, e.g. rails=#{pair} or ruby=#{pair}"
        end

        [name.strip, version.strip]
      end
    end
    private_class_method :pairs

    def self.read_first(root, file, pattern)
      path = File.join(root, file)
      File.file?(path) ? File.read(path)[pattern, 1] : nil
    end
    private_class_method :read_first

    # @param versions [Hash{String => String}]
    # @param what [String] for error messages
    # @raise [ConfigurationError]
    def initialize(versions = {}, what: "version")
      versions.each do |name, version|
        raise ConfigurationError, "#{what}: invalid name #{name.inspect}" unless name.match?(NAME)

        Gem::Version.new(version)
      rescue ArgumentError => e
        raise ConfigurationError, "#{what}: invalid #{name} version #{version.inspect}: #{e.message}"
      end
      @versions = versions.to_h { |name, version| [name.downcase, version] }.freeze
    end

    # @param name [String]
    # @return [String, nil]
    def [](name)
      @versions[name]
    end

    # @param name [String]
    # @return [Gem::Version, nil]
    def gem_version(name)
      version = @versions[name]
      version && Gem::Version.new(version)
    end

    # @param name [String]
    # @return [Boolean]
    def key?(name)
      @versions.key?(name)
    end

    # @param other [Versions] wins where both name a version
    # @return [Versions]
    def merge(other)
      self.class.new(@versions.merge(other.to_h))
    end

    # @param names [Array<String>]
    # @return [Versions] only the given names
    def slice(*names)
      self.class.new(@versions.slice(*names.flatten))
    end

    # @yieldparam name [String]
    # @yieldparam version [String]
    def each(&)
      @versions.each(&)
    end

    # @return [Boolean]
    def empty?
      @versions.empty?
    end

    # @return [Hash{String => String}]
    def to_h
      @versions.dup
    end

    # @return [String] e.g. "Ruby 3.4, Rails 7.1"
    def to_s
      map { |name, version| "#{self.class.label(name)} #{version}" }.join(", ")
    end

    # @param other [Object]
    # @return [Boolean]
    def ==(other)
      other.is_a?(Versions) && to_h == other.to_h
    end
  end
end
