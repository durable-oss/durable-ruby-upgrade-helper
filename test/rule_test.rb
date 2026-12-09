# frozen_string_literal: true

class RuleTest < Minitest::Test
  include DurableRubyUpgradeHelper

  # Rule classes exist once the registry has required their files.
  def setup
    Registry.default
  end

  def test_rule_ids_come_from_constant_paths
    assert_equal "ActionController/FilterToAction", Rules::ActionController::FilterToAction.rule_id
    assert_same Rules::ActiveRecord::ApplicationRecord, Registry.find("ActiveRecord/ApplicationRecord")
    refute_includes Registry.all, Rules::Support::InheritApplicationBase
  end

  def test_lifecycle_dsl_records_changelog
    rule = Rules::ActionController::FilterToAction
    assert_equal ["5.0", "5.1"], [rule.deprecated_in, rule.removed_in]
    assert_equal "4.0", rule.changelog.first[/\A[\d.]+/]
    assert(rule.changelog.any? { |e| e.start_with?("5.1 actionpack: Remove deprecated") })
  end

  def test_per_offense_versions
    source = "config.serve_static_assets = true\nconfig.serve_static_files = true\n"
    offenses = runner("RenamedConfiguration").process_source(source, path: "config/application.rb").offenses
    assert_equal([%w[4.2 5.0], %w[5.0 5.1]], offenses.map { |o| [o.deprecated_in, o.removed_in] })
  end
end
