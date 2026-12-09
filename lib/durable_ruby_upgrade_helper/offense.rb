# frozen_string_literal: true

require "forwardable"

module DurableRubyUpgradeHelper
  # One occurrence of an outdated pattern.
  class Offense
    extend Forwardable

    # Where an offense is in its file, and the text found there.
    class Location
      # @return [String] path as given to the runner
      attr_reader :path
      # @return [Integer] 1-based line of the offense's start
      attr_reader :line
      # @return [Integer] 1-based column of the offense's start
      attr_reader :column
      # @return [Integer] number of characters to underline on the first line
      attr_reader :length
      # @return [String] the offending source, used to match offenses across passes
      attr_reader :snippet
      # @return [String] the full text of the offense's first line
      attr_reader :source_line

      # @param path [String]
      # @param line [Integer]
      # @param column [Integer]
      # @param length [Integer]
      # @param snippet [String]
      # @param source_line [String]
      def initialize(path:, line:, column:, length:, snippet:, source_line:)
        @path = path
        @line = line
        @column = column
        @length = length
        @snippet = snippet
        @source_line = source_line
        freeze
      end
    end

    # @return [Class<Rule>] the rule that found it
    attr_reader :rule
    # @return [Location]
    attr_reader :location
    # @return [String]
    attr_reader :message
    # @return [Lifecycle] when this pattern was deprecated and removed
    attr_reader :lifecycle
    # @return [Correction, nil]
    attr_reader :correction

    # @!method path
    #   @return [String] path as given to the runner
    # @!method line
    #   @return [Integer] 1-based line
    # @!method column
    #   @return [Integer] 1-based column
    # @!method length
    #   @return [Integer] number of characters to underline on the first line
    # @!method snippet
    #   @return [String] the offending source, used to match offenses across passes
    # @!method source_line
    #   @return [String] the full text of the offense's first line
    def_delegators :location, :path, :line, :column, :length, :snippet, :source_line

    # @!method subject
    #   @return [String] what the versions are versions of: "ruby", "rails", or a gem name
    # @!method deprecated_in
    #   @return [String] version (of {#subject}) that deprecated this pattern
    # @!method removed_in
    #   @return [String, nil] version (of {#subject}) that removed it, if any
    def_delegators :lifecycle, :subject, :deprecated_in, :removed_in

    # @param rule [Class<Rule>]
    # @param location [Location]
    # @param message [String]
    # @param lifecycle [Lifecycle, nil] defaults to the rule's
    # @param correction [Correction, nil]
    # @param safe [Boolean, nil] whether the fix is safe; nil means the rule's setting
    def initialize(rule:, location:, message:, lifecycle: nil, correction: nil, safe: nil)
      @rule = rule
      @location = location
      @message = message
      @lifecycle = lifecycle || rule.lifecycle
      @correction = correction
      @safe = safe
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
