# frozen_string_literal: true

module DurableRubyUpgradeHelper
  # Rule registry, loaded in the abachrome style: the bottom of this file
  # requires every rule file by glob, then walks the {Rules} namespace and
  # registers every concrete {Rule} subclass under the id its constant path
  # gives it. Rules are therefore registered as soon as the registry loads.
  #
  # Third-party rules either live in a department module under {Rules} and
  # are picked up by {.load}, or call {DurableRubyUpgradeHelper.register_rule}.
  module Registry
    BUILTIN_GLOB = File.join(__dir__, "rules", "**", "*.rb")

    class << self
      # @return [Hash{String => Class<Rule>}] rules by id
      def registry
        @registry ||= {}
      end

      # @param rule [Class<Rule>]
      # @param id [String] defaults to the rule's own id
      # @return [Class<Rule>]
      # @raise [ConfigurationError] if the rule has no id or the id is taken by another class
      def register(rule, id = rule.rule_id)
        raise ConfigurationError, "#{rule} has no rule id; define it under Rules::<Department>" unless id

        existing = registry[id]
        raise ConfigurationError, "rule id #{id} is taken by #{existing}" if existing && existing != rule

        registry[id] = rule
      end

      # Registers every concrete rule class found under +namespace+.
      # @param namespace [Module]
      # @return [void]
      def register_all(namespace = Rules)
        namespace.constants.sort.each do |name|
          constant = namespace.const_get(name)
          if constant.is_a?(Class)
            register(constant) if constant < Rule && !constant.abstract?
          elsif constant.is_a?(Module) && constant.name&.start_with?(namespace.name)
            register_all(constant)
          end
        end
      end

      # Requires rule files and registers what they define.
      # @param patterns [Array<String>] files or glob patterns
      # @return [Array<String>] the files required
      # @raise [ConfigurationError] if a pattern matches nothing
      def load(*patterns)
        files = patterns.flat_map do |pattern|
          matches = Dir[File.expand_path(pattern)]
          raise ConfigurationError, "no rule files match #{pattern}" if matches.empty?

          matches
        end
        files.each { |file| require file }
        register_all
        files
      end

      # @return [Array<Class<Rule>>] every registered rule, sorted by id
      def all
        registry.values.sort_by(&:rule_id)
      end

      # @param id [String] full id ("ActiveRecord/UpdateAttributes") or the part after the slash
      # @return [Class<Rule>]
      # @raise [UnknownRuleError] if no rule matches
      def find(id)
        registry[id] ||
          registry.values.find { |r| r.rule_id.split("/").last == id } ||
          raise(UnknownRuleError, "unknown rule: #{id}")
      end
    end
  end

  # Load all rule files
  Dir[Registry::BUILTIN_GLOB].each do |file|
    require file
  end

  # Auto-register all rules
  Registry.register_all
end
