# frozen_string_literal: true

require "yaml"

module DurableRubyUpgradeHelper
  # Project settings, read from +.ruby-upgrade-helper.yml+ at the project root.
  #
  # A +require:+ list loads Ruby files from the project, so {.load} honors it
  # only when the caller trusts the project (+--trust-config+ on the command
  # line). Scanning a checkout you have not reviewed should never run its code.
  #
  # @example .ruby-upgrade-helper.yml
  #   from:
  #     ruby: "3.1"
  #     rails: "6.1"
  #   target:
  #     ruby: "3.4"
  #     rails: "7.1"
  #   modernize: true
  #   require:
  #     - "lib/upgrade_rules/**/*.rb"
  #   exclude:
  #     - "lib/legacy/**/*"
  #   rules:
  #     ActiveRecord/UpdateAttributes:
  #       enabled: false
  #     ActionController/FilterToAction:
  #       exclude:
  #         - "app/controllers/legacy/**/*"
  class Config
    FILE_NAME = ".ruby-upgrade-helper.yml"

    DEFAULT_EXCLUDE = [
      ".git/**/*", ".bundle/**/*", "vendor/**/*", "node_modules/**/*", "tmp/**/*",
      "log/**/*", "coverage/**/*", "public/**/*", "db/schema.rb", "storage/**/*"
    ].freeze

    # @return [Versions] highest versions, by subject, whose rules apply
    attr_reader :target
    # @return [Array<String>] glob patterns of files never inspected
    attr_reader :exclude
    # @return [Array<String>] rule files or globs to load, relative to the root
    attr_reader :requires
    # @return [Versions] versions, by subject, the project runs today
    attr_reader :from
    # @return [Boolean] whether modernization rules run by default
    attr_reader :modernize

    # Reads +path+, or the default file under +root+, or returns an empty config.
    # Loads the rule files the config's +require:+ list names, if trusted.
    #
    # @param root [String]
    # @param path [String, nil] explicit config file
    # @param trust [Boolean] allow +require:+ to load Ruby files
    # @param registry [Registry] where +require:+ rules are registered and
    #   +rules:+ names are looked up. Pass a copy of {Registry.default} (and
    #   give the same copy to the {Runner}) to keep loaded rules to one run.
    # @return [Config]
    # @raise [ConfigurationError] if the file is unreadable or malformed, or
    #   has a +require:+ list and +trust+ is false
    def self.load(root:, path: nil, trust: false, registry: Registry.default)
      path ||= File.join(root, FILE_NAME)
      return new unless File.exist?(path)

      data = read(path)
      requires = require_globs(data, root)
      unless requires.empty?
        raise ConfigurationError, untrusted_message(path) unless trust

        registry.load(*requires)
      end
      new(data, root, registry)
    end

    # @param path [String]
    # @return [Hash]
    # @raise [ConfigurationError] if the file is unreadable or not a mapping
    def self.read(path)
      data = YAML.safe_load_file(path) || {}
      raise ConfigurationError, "#{path}: expected a mapping at the top level" unless data.is_a?(Hash)

      data
    rescue Psych::Exception, SystemCallError => e
      raise ConfigurationError, "#{path}: #{e.message}"
    end
    private_class_method :read

    # @param data [Hash] parsed configuration
    # @param root [String]
    # @return [Array<String>] absolute rule-file globs
    def self.require_globs(data, root)
      Array(data["require"]).map { |glob| File.expand_path(glob, root) }
    end

    def self.untrusted_message(path)
      "#{path} lists rule files under require:, which would run code from the project. " \
        "Pass --trust-config to load them, or --config FILE to use a different config"
    end
    private_class_method :untrusted_message

    # Builds a config from parsed data. It records +require:+ but loads
    # nothing; {.load} does that. Rules named under +rules:+ must already be
    # registered.
    #
    # @param data [Hash] parsed configuration
    # @param root [String] directory +require+ globs are relative to
    # @param registry [Registry] where +rules:+ names are looked up
    # @raise [UnknownRuleError] if +rules+ names an unknown rule
    def initialize(data = {}, root = Dir.pwd, registry = Registry.default)
      @requires = self.class.require_globs(data, root)
      @target = Versions.parse(data["target"], what: "target")
      @modernize = data["modernize"] == true
      @from = Versions.parse(data["from"], what: "from")
      @exclude = DEFAULT_EXCLUDE + Array(data["exclude"])
      @rule_settings = (data["rules"] || {}).to_h do |id, settings|
        [registry.find(id.to_s).rule_id, settings || {}]
      end
    end

    # @param relative_path [String]
    # @return [Boolean] whether the file is excluded for every rule
    def excluded?(relative_path)
      matches_any?(exclude, relative_path)
    end

    # @param rule [Class<Rule>]
    # @return [Boolean] whether the config leaves the rule switched on
    def enabled?(rule)
      @rule_settings.dig(rule.rule_id, "enabled") != false
    end

    # @param rule [Class<Rule>]
    # @param relative_path [String]
    # @return [Boolean] whether the rule should inspect the file
    def applies?(rule, relative_path)
      rule.applies_to?(relative_path) &&
        !matches_any?(Array(@rule_settings.dig(rule.rule_id, "exclude")), relative_path)
    end

    private

    def matches_any?(patterns, path)
      patterns.any? { |pattern| File.fnmatch?(pattern, path, Rule::PATTERN_FLAGS) }
    end
  end
end
