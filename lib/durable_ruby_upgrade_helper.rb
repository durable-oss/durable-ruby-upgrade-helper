# frozen_string_literal: true

require "prism"
require "durable_ruby_code_edit"
require_relative "durable_ruby_upgrade_helper/version"

# Scans Ruby and Rails projects for code that newer releases of Ruby, Rails,
# or other gems deprecate or remove and, where a mechanical rewrite exists,
# fixes it.
#
# @example Scan a project, then write the safe fixes
#   report = DurableRubyUpgradeHelper::Runner.new(paths: ["."], fix: :safe).run
#   report.offense_count # => 12
#   DurableRubyUpgradeHelper::Writer.write(report)
module DurableRubyUpgradeHelper
  autoload :Error,              "#{__dir__}/durable_ruby_upgrade_helper/error"
  autoload :ConfigurationError, "#{__dir__}/durable_ruby_upgrade_helper/error"
  autoload :UnknownRuleError,   "#{__dir__}/durable_ruby_upgrade_helper/error"
  # Byte-offset edits, the ERB transform, and the unified diff come from
  # durable-ruby-code-edit; these names stay for existing callers.
  Edit = DurableRubyCodeEdit::Edit
  Erb = DurableRubyCodeEdit::Erb
  Diff = DurableRubyCodeEdit::Diff

  autoload :Correction,         "#{__dir__}/durable_ruby_upgrade_helper/correction"
  autoload :Corrector,          "#{__dir__}/durable_ruby_upgrade_helper/corrector"
  autoload :Offense,            "#{__dir__}/durable_ruby_upgrade_helper/offense"
  autoload :SourceFile,         "#{__dir__}/durable_ruby_upgrade_helper/source_file"
  autoload :Lifecycle,          "#{__dir__}/durable_ruby_upgrade_helper/lifecycle"
  autoload :Versions,           "#{__dir__}/durable_ruby_upgrade_helper/versions"
  autoload :RailsVersion,       "#{__dir__}/durable_ruby_upgrade_helper/rails_version"
  autoload :RubyVersion,        "#{__dir__}/durable_ruby_upgrade_helper/ruby_version"
  autoload :Rule,               "#{__dir__}/durable_ruby_upgrade_helper/rule"
  autoload :Registry,           "#{__dir__}/durable_ruby_upgrade_helper/registry"
  autoload :Config,             "#{__dir__}/durable_ruby_upgrade_helper/config"
  autoload :Inspector,          "#{__dir__}/durable_ruby_upgrade_helper/inspector"
  autoload :Runner,             "#{__dir__}/durable_ruby_upgrade_helper/runner"
  autoload :FileResult,         "#{__dir__}/durable_ruby_upgrade_helper/report"
  autoload :Report,             "#{__dir__}/durable_ruby_upgrade_helper/report"
  autoload :RulesDoc,           "#{__dir__}/durable_ruby_upgrade_helper/rules_doc"
  autoload :CLI,                "#{__dir__}/durable_ruby_upgrade_helper/cli"
  autoload :Formatters,         "#{__dir__}/durable_ruby_upgrade_helper/formatters"
  autoload :Lockfiles,          "#{__dir__}/durable_ruby_upgrade_helper/lockfiles"
  autoload :Selection,          "#{__dir__}/durable_ruby_upgrade_helper/selection"
  autoload :Suggestion,         "#{__dir__}/durable_ruby_upgrade_helper/suggestion"
  autoload :Writer,             "#{__dir__}/durable_ruby_upgrade_helper/writer"
  autoload :WriteError,         "#{__dir__}/durable_ruby_upgrade_helper/error"
  autoload :RuleError,          "#{__dir__}/durable_ruby_upgrade_helper/error"

  # Rule classes, one department module per Rails framework
  # (Rules::ActiveRecord, Rules::ActionController, ...).
  module Rules; end

  # Registers a rule defined outside the Rules namespace (e.g. in a plugin
  # gem) in {Registry.default}, so every later run sees it.
  #
  # @param rule [Class<Rule>]
  # @param id [String] defaults to the rule's id
  # @return [Class<Rule>]
  def self.register_rule(rule, id = rule.rule_id)
    Registry.register(rule, id)
  end

  # Requires rule files (paths or globs) and registers the rules they define
  # in {Registry.default}, so every later run sees them.
  #
  # @param patterns [Array<String>]
  # @return [Array<String>] files loaded
  def self.load_rules(*patterns)
    Registry.load(*patterns)
  end
end
