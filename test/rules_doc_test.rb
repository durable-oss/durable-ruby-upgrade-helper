# frozen_string_literal: true

require "English"

class RulesDocTest < Minitest::Test
  include DurableRubyUpgradeHelper

  def test_rules_doc_lists_every_rule
    doc = RulesDoc.render
    Registry.all.each { |rule| assert_includes doc, "### #{rule.rule_id}" }
    assert_includes doc, "5.1 actionpack: Remove deprecated support to :text in render"
  end

  # Runs in its own process: other tests register throwaway rules in this one.
  def test_rule_counts_doc_is_current
    script = File.expand_path("../script/rule_counts.rb", __dir__)
    output = IO.popen([RbConfig.ruby, script, "--check", { err: %i[child out] }], &:read)
    assert $CHILD_STATUS.success?, output
  end
end
