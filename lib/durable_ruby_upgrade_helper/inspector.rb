# frozen_string_literal: true

module DurableRubyUpgradeHelper
  # Runs a set of rules over one parsed file in a single tree walk.
  class Inspector
    # @param rules [Array<Class<Rule>>]
    # @param config [Config]
    # @param selection [Selection] its +target+ and +from+ drop offenses
    #   outside the upgrade; its +phases+ say which to keep
    # @param at [Versions] versions that decide each offense's phase
    def initialize(rules, config: Config.new, selection: Selection.new, at: Versions.new)
      @rules = rules
      @config = config
      @selection = selection
      @at = at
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

      offenses = active.flat_map(&:offenses).select { |o| in_selection?(o) }
      offenses.sort_by { |o| [o.line, o.column, o.rule_id] }
    end

    private

    def in_selection?(offense)
      return false if beyond_target?(offense) || removed_before_from?(offense)

      @selection.all_phases? || @selection.phases.include?(offense.phase(@at))
    end

    def beyond_target?(offense)
      limit = @selection.target.gem_version(offense.subject)
      limit && Gem::Version.new(offense.deprecated_in) > limit
    end

    def removed_before_from?(offense)
      start = @selection.from.gem_version(offense.subject)
      start && offense.removed_in && Gem::Version.new(offense.removed_in) <= start
    end
  end
end
