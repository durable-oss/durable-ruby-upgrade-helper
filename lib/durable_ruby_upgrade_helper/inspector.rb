# frozen_string_literal: true

module DurableRubyUpgradeHelper
  # Runs a set of rules over one parsed file in a single tree walk.
  class Inspector
    # @param rules [Array<Class<Rule>>]
    # @param config [Config]
    # @param target [Versions] drop offenses deprecated after these versions
    # @param from [Versions] drop offenses removed in or before these versions
    # @param at [Versions] versions that decide each offense's phase
    # @param phases [Array<Symbol>] phases to keep (see {Lifecycle::PHASES})
    def initialize(rules, config: Config.new, target: Versions.new, from: Versions.new, at: Versions.new,
                   phases: Lifecycle::PHASES)
      @rules = rules
      @config = config
      @target = target
      @from = from
      @at = at
      @phases = phases
    end

    # @param file [SourceFile]
    # @return [Array<Offense>] offenses sorted by position
    def inspect_file(file)
      active = @rules.select { |rule| @config.applies?(rule, file.relative_path) }.map { |rule| rule.new(file) }
      return [] if active.empty?

      dispatch = Hash.new { |hash, key| hash[key] = [] }
      active.each { |rule| rule.class.node_types.each { |type| dispatch[type] << rule } }
      handlers = dispatch.to_h { |type, rules| [type, [rules, :"on_#{type.to_s.delete_suffix("_node")}"]] }

      file.each_node do |node|
        rules, method = handlers[node.type]
        rules&.each { |rule| rule.public_send(method, node) }
      end

      offenses = active.flat_map(&:offenses)
      offenses.reject! { |o| beyond_target?(o) || removed_before_from?(o) }
      offenses.select! { |o| @phases.include?(o.phase(@at)) } unless @phases == Lifecycle::PHASES
      offenses.sort_by { |o| [o.line, o.column, o.rule_id] }
    end

    private

    def beyond_target?(offense)
      limit = @target.gem_version(offense.subject)
      limit && Gem::Version.new(offense.deprecated_in) > limit
    end

    def removed_before_from?(offense)
      start = @from.gem_version(offense.subject)
      start && offense.removed_in && Gem::Version.new(offense.removed_in) <= start
    end
  end
end
