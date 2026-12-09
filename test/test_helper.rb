# frozen_string_literal: true

if ENV["COVERAGE"]
  require "simplecov"
  SimpleCov.start do
    add_filter "/test/"
    enable_coverage :branch
    minimum_coverage line: Integer(ENV.fetch("COVERAGE_MIN", 0)), branch: Integer(ENV.fetch("COVERAGE_BRANCH_MIN", 0))
  end
end

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)
require "durable_ruby_upgrade_helper"
require "minitest/autorun"
require "tmpdir"
require "fileutils"

module Minitest
  class Test
    # Offenses +rule_id+ finds in +source+. Other options go to the runner
    # (e.g. +root:+, which bounds the Gemfile.lock lookup).
    def offenses_for(rule_id, source, path: "app/models/example.rb", **options)
      runner(rule_id, **options).process_source(source, path: path).offenses
    end

    # Asserts that fixing +source+ with +rule_id+ yields +expected+.
    def assert_fix(rule_id, source, expected, path: "app/models/example.rb", unsafe: false, **options)
      result = runner(rule_id, fix: unsafe ? :unsafe : :safe, **options).process_source(source, path: path)
      assert_nil result.error
      assert_equal expected, result.corrected_source
    end

    # Asserts that +rule_id+ reports +source+ but leaves it unchanged under --fix-unsafe.
    def assert_no_fix(rule_id, source, path: "app/models/example.rb")
      result = runner(rule_id, fix: :unsafe).process_source(source, path: path)
      refute_empty result.offenses, "expected an offense"
      assert_equal source, result.corrected_source
    end

    # Asserts that +rule_id+ reports nothing for +source+.
    def assert_no_offense(rule_id, source, path: "app/models/example.rb", **options)
      assert_empty offenses_for(rule_id, source, path: path, **options)
    end

    def runner(rule_id, **options)
      DurableRubyUpgradeHelper::Runner.new(paths: [], only: [rule_id],
                                           config: DurableRubyUpgradeHelper::Config.new, **options)
    end
  end
end
