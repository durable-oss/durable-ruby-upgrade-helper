# frozen_string_literal: true

module DurableRubyUpgradeHelper
  # Base class for every error this gem raises.
  class Error < StandardError; end

  # Raised when a configuration file or command-line option is invalid.
  class ConfigurationError < Error; end

  # Raised when a rule name given on the command line or in configuration is unknown.
  class UnknownRuleError < ConfigurationError; end

  # Raised when a fixed file cannot be written.
  class WriteError < Error; end

  # Raised when a rule raises while inspecting a file. That is a bug in the
  # rule, not in the file; the original exception is the +cause+.
  class RuleError < Error
    # @return [String] id of the rule that failed
    attr_reader :rule_id
    # @return [String] path of the file it was inspecting
    attr_reader :path
    # @return [Integer] line of the node it was handling
    attr_reader :line

    # @param rule_id [String]
    # @param path [String]
    # @param line [Integer]
    # @param error [Exception] what the rule raised
    def initialize(rule_id, path, line, error)
      @rule_id = rule_id
      @path = path
      @line = line
      super("#{rule_id} failed at #{path}:#{line}: #{error.class}: #{error.message}")
    end
  end
end
