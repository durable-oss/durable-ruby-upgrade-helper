# frozen_string_literal: true

require "yaml"

module DurableRailsUpgradeHelper
  # Project settings, read from +.rails-upgrade-helper.yml+ at the project root.
  #
  # @example .rails-upgrade-helper.yml
  #   from: "6.1"
  #   target: "7.1"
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
    FILE_NAME = ".rails-upgrade-helper.yml"

    DEFAULT_EXCLUDE = [
      ".git/**/*", ".bundle/**/*", "vendor/**/*", "node_modules/**/*", "tmp/**/*",
      "log/**/*", "coverage/**/*", "public/**/*", "db/schema.rb", "storage/**/*"
    ].freeze

    # @return [String, nil] highest Rails version whose rules apply
    attr_reader :target
    # @return [Array<String>] glob patterns of files never inspected
    attr_reader :exclude
    # @return [Array<String>] rule files or globs to load, relative to the root
    attr_reader :requires
    # @return [String, nil] Rails version the app runs today
    attr_reader :from
    # @return [Boolean] whether modernization rules run by default
    attr_reader :modernize

    # Reads +path+, or the default file under +root+, or returns an empty config.
    #
    # @param root [String]
    # @param path [String, nil] explicit config file
    # @return [Config]
    # @raise [ConfigurationError] if the file is unreadable or malformed
    def self.load(root:, path: nil)
      path ||= File.join(root, FILE_NAME)
      return new unless File.exist?(path)

      data = YAML.safe_load_file(path) || {}
      raise ConfigurationError, "#{path}: expected a mapping at the top level" unless data.is_a?(Hash)

      new(data, root)
    rescue Psych::Exception, SystemCallError => e
      raise ConfigurationError, "#{path}: #{e.message}"
    end

    # @param data [Hash] parsed configuration
    # @param root [String] directory +require+ globs are relative to
    # @raise [UnknownRuleError] if +rules+ names an unknown rule
    def initialize(data = {}, root = Dir.pwd)
      @requires = Array(data["require"]).map { |glob| File.expand_path(glob, root) }
      Registry.load(*@requires) unless @requires.empty?
      @target = data["target"]&.to_s
      @modernize = data["modernize"] == true
      @from = data["from"]&.to_s
      @exclude = DEFAULT_EXCLUDE + Array(data["exclude"])
      @rule_settings = (data["rules"] || {}).to_h do |id, settings|
        [Registry.find(id.to_s).rule_id, settings || {}]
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
