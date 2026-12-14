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

  # A shared base: settings made here apply to subclasses.
  BASE = Class.new(Rule) do
    abstract!
    subject "Devise"
    autocorrect :unsafe
    files "app/models/**/*.rb"
    category :modernization
    versions_per_offense true
  end

  def test_settings_on_a_base_class_are_inherited
    child = Class.new(BASE)
    assert_predicate BASE, :abstract?
    refute_predicate child, :abstract?, "abstract! is not inherited"
    assert_equal ["devise", :unsafe, ["app/models/**/*.rb"], :modernization, true],
                 [child.subject, child.autocorrect, child.files, child.category, child.versions_per_offense]
    assert_predicate child, :correctable?
    refute_predicate child, :safe?
    assert_predicate child, :modernization?
  end

  def test_subclass_settings_override_the_base
    child = Class.new(BASE) do
      subject "ruby"
      autocorrect :safe
      files "**/*.rake"
      category :deprecation
      versions_per_offense false
    end
    assert_equal ["ruby", :safe, ["**/*.rake"], :deprecation, false],
                 [child.subject, child.autocorrect, child.files, child.category, child.versions_per_offense]
  end

  def test_defaults
    rule = Class.new(Rule)
    assert_equal ["rails", :none, Rule::DEFAULT_FILES, :deprecation, false],
                 [rule.subject, rule.autocorrect, rule.files, rule.category, rule.versions_per_offense]
    refute_predicate rule, :correctable?
    assert_nil rule.rule_id, "a class outside Rules::<Department> has no id"
    assert_nil rule.deprecated
    assert_nil rule.removed
    assert_equal Gem::Version.new("0"), rule.gem_version
  end

  def test_applies_to_matches_default_file_patterns
    rule = Class.new(Rule)
    %w[app/models/a.rb lib/tasks/x.rake config.ru Gemfile gemfiles/rails_7.gemfile Rakefile
       app/views/a/b.html.erb app/views/a.xml.builder test/fixtures/users.yml .hidden/a.rb].each do |path|
      assert rule.applies_to?(path), path
    end
    %w[README.md config/database.yml app/assets/a.js].each { |path| refute rule.applies_to?(path), path }
  end

  def test_changelog_is_sorted_by_version_and_deduplicated
    rule = Class.new(Rule) do
      removed "6.0", changelog: "activerecord: Remove it"
      deprecated "5.0", changelog: "activerecord: Deprecate it"
      changelog "4.2 activerecord: Add the replacement", "4.2 activerecord: Add the replacement"
    end
    assert_equal ["4.2 activerecord: Add the replacement", "5.0 activerecord: Deprecate it",
                  "6.0 activerecord: Remove it"], rule.changelog
    assert_equal %w[5.0 6.0], [rule.deprecated, rule.removed]
  end

  def test_per_offense_removal_keeps_the_rules_deprecation
    rule = Class.new(Rule) do
      rule_id "Test/PerOffense"
      subject "ruby"
      deprecated "2.7"
      removed "3.0"

      def on_call(node)
        case node.name
        when :removal_only then add_offense(node, removed_in: "3.4")
        when :deprecation_only then add_offense(node, deprecated_in: "3.1")
        when :plain then add_offense(node)
        end
      end
    end
    file = SourceFile.new("removal_only\ndeprecation_only\nplain\n", path: "app/x.rb")
    offenses = Inspector.new([rule]).inspect_file(file)
    assert_equal([%w[2.7 3.4], ["3.1", nil], %w[2.7 3.0]], offenses.map { |o| [o.deprecated_in, o.removed_in] })
    assert_equal ["ruby"], offenses.map(&:subject).uniq
  end

  def test_add_offense_skips_the_fix_of_a_report_only_rule
    rule = Class.new(Rule) do
      rule_id "Test/ReportOnly"

      def on_call(node)
        add_offense(node) { |fix| fix.replace(node.location, "x") }
      end
    end
    offense = Inspector.new([rule]).inspect_file(SourceFile.new("foo\n", path: "app/x.rb")).first
    refute_predicate offense, :correctable?
  end

  def test_add_offense_drops_an_empty_correction
    rule = Class.new(Rule) do
      rule_id "Test/EmptyFix"
      autocorrect :safe

      def on_call(node)
        add_offense(node) { |_fix| nil }
      end
    end
    offense = Inspector.new([rule]).inspect_file(SourceFile.new("foo\n", path: "app/x.rb")).first
    refute_predicate offense, :correctable?
  end

  def test_offense_location_of_a_multiline_node
    rule = Class.new(Rule) do
      rule_id "Test/Multiline"

      def on_call(node)
        add_offense(node) if node.name == :foo
      end
    end
    offense = Inspector.new([rule]).inspect_file(SourceFile.new("  foo(1,\n      2)\n", path: "app/x.rb")).first
    assert_equal [1, 3, 6, "foo(1,\n      2)", "  foo(1,"],
                 [offense.line, offense.column, offense.length, offense.snippet, offense.source_line]
  end
end
