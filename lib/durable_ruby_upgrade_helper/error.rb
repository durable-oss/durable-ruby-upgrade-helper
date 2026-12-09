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
end
