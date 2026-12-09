# frozen_string_literal: true

module DurableRubyUpgradeHelper
  # One occurrence of an outdated pattern.
  class Offense
    # @return [Class<Rule>] the rule that found it
    attr_reader :rule
    # @return [String] path as given to the runner
    attr_reader :path
    # @return [Integer] 1-based line
    attr_reader :line
    # @return [Integer] 1-based column
    attr_reader :column
    # @return [Integer] number of characters to underline on the first line
    attr_reader :length
    # @return [String]
    attr_reader :message
    # @return [String] the offending source, used to match offenses across passes
    attr_reader :snippet
    # @return [String] the full text of the offense's first line
    attr_reader :source_line
    # @return [Correction, nil]
    attr_reader :correction
    # @return [String] version (of {#subject}) that deprecated this pattern
    attr_reader :deprecated_in
    # @return [String, nil] version (of {#subject}) that removed it, if any
    attr_reader :removed_in

    # @param rule [Class<Rule>]
    # @param path [String]
    # @param line [Integer]
    # @param column [Integer]
    # @param length [Integer]
    # @param message [String]
    # @param snippet [String]
    # @param source_line [String]
    # @param correction [Correction, nil]
    def initialize(rule:, path:, line:, column:, length:, message:, snippet:, source_line:, correction: nil,
                   deprecated_in: nil, removed_in: nil, safe: nil)
      @rule = rule
      @path = path
      @line = line
      @column = column
      @length = length
      @message = message
      @snippet = snippet
      @source_line = source_line
      @correction = correction
      @deprecated_in = deprecated_in || rule.deprecated_in
      @removed_in = removed_in
      @safe = safe
    end

    # @return [String] what the versions are versions of: "ruby", "rails", or a gem name
    def subject
      rule.subject
    end

    # @return [Lifecycle]
    def lifecycle
      Lifecycle.new(deprecated_in: deprecated_in, removed_in: removed_in, subject: subject)
    end

    # @param versions [Versions, nil] versions the project is checked against;
    #   a subject missing from them counts as its latest release
    # @return [Symbol] :upcoming, :deprecated, or :removed
    def phase(versions)
      lifecycle.phase(versions && versions[subject])
    end

    # @return [String] the rule's identifier, e.g. "ActionController/FilterToAction"
    def rule_id
      rule.rule_id
    end

    # @return [Boolean] whether this offense carries an automatic fix
    def correctable?
      !correction.nil?
    end

    # @return [Boolean] whether the fix preserves behavior in the usual case
    def safe?
      @safe.nil? ? rule.safe? : @safe
    end

    # @param level [Symbol] the fixes a run applies, one of {Runner::FIX_LEVELS}
    # @return [Boolean] whether a run at that level applies this offense's fix
    def fixable?(level)
      return false unless correctable?

      level == :unsafe || (level == :safe && safe?)
    end

    # @return [Array] key used to match this offense with one found after fixing
    def match_key
      [rule_id, snippet]
    end

    # @param versions [Versions, nil] versions the project is checked against
    # @return [Hash] JSON-ready representation
    def to_h(versions = nil)
      {
        rule: rule_id,
        subject: subject,
        deprecated_in: deprecated_in,
        removed_in: removed_in,
        phase: phase(versions),
        path: path,
        line: line,
        column: column,
        message: message,
        correctable: correctable?,
        safe: safe?
      }
    end
  end
end
