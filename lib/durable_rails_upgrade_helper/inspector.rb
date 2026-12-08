# frozen_string_literal: true

module DurableRailsUpgradeHelper
  # Runs a set of rules over one parsed file in a single tree walk.
  class Inspector
    # @param rules [Array<Class<Rule>>]
    # @param config [Config]
    # @param target [String, nil] drop offenses deprecated after this Rails version
    # @param from [String, nil] drop offenses removed in or before this Rails version
    # @param at [String, nil] Rails version that decides each offense's phase
    # @param phases [Array<Symbol>] phases to keep (see {Lifecycle::PHASES})
    def initialize(rules, config: Config.new, target: nil, from: nil, at: nil, phases: Lifecycle::PHASES)
      @rules = rules
      @config = config
      @target = target && Gem::Version.new(target)
      @from = from && Gem::Version.new(from)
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
      offenses.select! { |o| Gem::Version.new(o.deprecated_in) <= @target } if @target
      offenses.reject! { |o| o.removed_in && Gem::Version.new(o.removed_in) <= @from } if @from
      offenses.select! { |o| @phases.include?(o.phase(@at)) } unless @phases == Lifecycle::PHASES
      offenses.sort_by { |o| [o.line, o.column, o.rule_id] }
    end
  end
end
