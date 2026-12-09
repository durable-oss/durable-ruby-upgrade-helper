# frozen_string_literal: true

require "English"

class CoreTest < Minitest::Test
  include DurableRubyUpgradeHelper

  def test_registry_lists_rules_with_metadata
    rules = Registry.all
    assert_operator rules.size, :>=, 25
    rules.each do |rule|
      assert_match %r{\A\w+/\w+\z}, rule.rule_id
      assert rule.deprecated_in, "#{rule.rule_id} needs deprecated_in"
      assert rule.summary, "#{rule.rule_id} needs summary"
      next unless rule.removed_in

      assert_operator Gem::Version.new(rule.removed_in), :>=, Gem::Version.new(rule.deprecated_in), rule.rule_id
    end
    assert_equal rules.map(&:rule_id).uniq, rules.map(&:rule_id)
  end

  def test_registry_finds_short_names
    assert_equal "ActiveRecord/UpdateAttributes", Registry.find("UpdateAttributes").rule_id
    assert_raises(UnknownRuleError) { Registry.find("Nope") }
  end

  def test_corrector_skips_overlapping_edits
    file = SourceFile.new("abcdef")
    rule = Class.new(Rule) { rule_id("Test/Overlap") }
    rule.autocorrect(:safe)
    rule.deprecated("1.0")
    instance = rule.new(file)
    first = instance.add_offense(file.ast) { |c| c.replace(0...3, "X") }
    second = instance.add_offense(file.ast) { |c| c.replace(2...4, "Y") }
    out, applied = Corrector.apply("abcdef", [first, second])
    assert_equal "Xdef", out
    assert_equal [first], applied
  end

  def test_rule_ids_come_from_constant_paths
    assert_equal "ActionController/FilterToAction", Rules::ActionController::FilterToAction.rule_id
    assert_same Rules::ActiveRecord::ApplicationRecord, Registry.find("ActiveRecord/ApplicationRecord")
    refute_includes Registry.all, Rules::Support::InheritApplicationBase
  end

  def test_every_rule_file_defines_the_rule_its_path_names
    Dir[File.join(Registry::BUILTIN_GLOB)].each do |path|
      dept, name = path.split("/").last(2)
      next if dept == "support"

      id = [dept, name.delete_suffix(".rb")].map { |part| part.split("_").map(&:capitalize).join }.join("/")
      assert Registry.default[id], "#{path} should define #{id}"
    end
  end

  def test_lockfile_lookup_stops_at_the_root
    Dir.mktmpdir do |dir|
      File.write("#{dir}/Gemfile.lock", "GEM\n  specs:\n    responders (3.1.1)\n")
      FileUtils.mkdir_p("#{dir}/app/sub")
      nested = Lockfiles.new("#{dir}/app")
      assert_nil nested.lockfile_for("#{dir}/app/sub/x.rb")
      assert_nil nested.lockfile_for("#{dir}/x.rb")
      whole = Lockfiles.new(dir)
      assert_equal "#{dir}/Gemfile.lock", whole.lockfile_for("#{dir}/app/sub/x.rb")
      assert whole.locked?("#{dir}/app/sub/x.rb", "responders")
      refute whole.locked?("#{dir}/app/sub/x.rb", "rails")
    end
  end

  def test_fix_levels
    assert_raises(ArgumentError) { Runner.new(paths: [], config: Config.new, fix: true) }
    source = "File.exists?(\"x\")\nuser.trust\n"
    counts = %i[none safe unsafe].map do |level|
      result = Runner.new(paths: [], config: Config.new, fix: level).process_source(source, path: "app/x.rb")
      result.offenses.count { |o| result.corrected?(o) }
    end
    assert_equal [0, 1, 2], counts
  end

  def test_runner_writes_nothing_until_asked
    Dir.mktmpdir do |dir|
      File.write("#{dir}/a.rb", "File.exists?(\"x\")\n")
      report = Runner.new(paths: [dir], root: dir, config: Config.new, fix: :safe).run
      assert_equal "File.exists?(\"x\")\n", File.read("#{dir}/a.rb")
      assert_equal ["#{dir}/a.rb"], Writer.write(report)
      assert_equal "File.exist?(\"x\")\n", File.read("#{dir}/a.rb")
    end
  end

  def test_suggestion_hint
    assert_equal " (did you mean FilterToAction?)", Suggestion.hint("FilterToActon", %w[FilterToAction RenderText])
    assert_equal "", Suggestion.hint("Qwertyuiop", %w[FilterToAction RenderText])
    assert_match(/\A \(did you mean abc[de] or abc[de]\?\)\z/, Suggestion.hint("abcx", %w[abcd abce zzzz]))
  end

  def test_unknown_rule_suggests_by_full_id_or_name
    error = assert_raises(UnknownRuleError) { Registry.find("ActionController/FilterToActon") }
    assert_equal "unknown rule: ActionController/FilterToActon (did you mean ActionController/FilterToAction?)",
                 error.message
  end

  def test_load_registers_a_rule_reopened_by_another_file
    rule = <<~RUBY
      module DurableRubyUpgradeHelper
        module Rules
          module Custom
            class Reopened < Rule
              summary "Reopened."
              deprecated "1.0"
            end
          end
        end
      end
    RUBY
    Dir.mktmpdir do |dir|
      File.write("#{dir}/first.rb", rule)
      File.write("#{dir}/second.rb", rule)
      first = Registry.default.dup
      first.load("#{dir}/first.rb")
      assert first["Custom/Reopened"]
      # The class now dates from first.rb, which is gone; second.rb reopens it.
      File.delete("#{dir}/first.rb")
      second = Registry.default.dup
      second.load("#{dir}/second.rb")
      assert second["Custom/Reopened"], "a rule reopened by the loaded file should be registered"
      # second.rb is already required; a later registry still gets its rules.
      third = Registry.default.dup
      third.load("#{dir}/second.rb")
      assert third["Custom/Reopened"]
      assert_nil Registry.default["Custom/Reopened"]
    end
  end

  def test_register_rejects_conflicting_ids
    impostor = Class.new(Rule) { rule_id("ActionController/FilterToAction") }
    assert_raises(ConfigurationError) { Registry.default.dup.register(impostor) }
  end

  def test_lifecycle_phases
    life = Lifecycle.new(deprecated_in: "5.0", removed_in: "5.1")
    assert_equal :upcoming, life.phase("4.2")
    assert_equal :deprecated, life.phase("5.0.7")
    assert_equal :removed, life.phase("5.1")
    assert_equal :removed, life.phase(nil)
    assert_equal :deprecated, Lifecycle.new(deprecated_in: "5.0").phase(nil)
    assert_equal "Rails 5.0, removed in 5.1", life.to_s
  end

  def test_lifecycle_dsl_records_changelog
    rule = Rules::ActionController::FilterToAction
    assert_equal ["5.0", "5.1"], [rule.deprecated_in, rule.removed_in]
    assert_equal "4.0", rule.changelog.first[/\A[\d.]+/]
    assert(rule.changelog.any? { |e| e.start_with?("5.1 actionpack: Remove deprecated") })
  end

  def test_disable_comment
    file = SourceFile.new("a # ruby-upgrade-helper:disable\nb # ruby-upgrade-helper:disable X/Y, Z/W\nc\n")
    assert file.disabled?("Any/Rule", 1)
    assert file.disabled?("Z/W", 2)
    refute file.disabled?("Any/Rule", 2)
    refute file.disabled?("Any/Rule", 3)
  end

  def test_multibyte_source_is_edited_by_byte_offset
    assert_fix "DeliverNow", "# ünïcödé\nUserMailer.héllo.deliver\n", "# ünïcödé\nUserMailer.héllo.deliver_now\n"
  end

  def test_target_filters_rules
    ids = Runner.new(paths: [], config: Config.new, target: "rails=5.0").rules.map(&:rule_id)
    assert_includes ids, "ActionController/FilterToAction"
    refute_includes ids, "ActiveRecord/EnumKeywordArguments"
  end

  def test_invalid_target
    assert_raises(ConfigurationError) { Runner.new(paths: [], config: Config.new, target: "banana") }
  end

  def test_syntax_errors_are_reported_not_raised
    result = runner("UpdateAttributes").process_source("def (\n")
    assert_match(/syntax error/, result.error)
  end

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

  def test_per_offense_versions
    source = "config.serve_static_assets = true\nconfig.serve_static_files = true\n"
    offenses = runner("RenamedConfiguration").process_source(source, path: "config/application.rb").offenses
    assert_equal([%w[4.2 5.0], %w[5.0 5.1]], offenses.map { |o| [o.deprecated_in, o.removed_in] })
  end

  def test_diff
    diff = Diff.unified("a\nb\nc\n", "a\nB\nc\n", path: "x.rb")
    assert_equal "--- a/x.rb\n+++ b/x.rb\n@@ -1,3 +1,3 @@\n a\n-b\n+B\n c\n", diff
    assert_equal "", Diff.unified("same", "same", path: "x.rb")
  end

  def test_config_rule_settings
    config = Config.new("rules" => { "UpdateAttributes" => { "enabled" => false },
                                     "FilterToAction" => { "exclude" => ["app/controllers/legacy/**/*"] } })
    refute config.enabled?(Registry.find("UpdateAttributes"))
    refute config.applies?(Registry.find("FilterToAction"), "app/controllers/legacy/a_controller.rb")
    assert config.applies?(Registry.find("FilterToAction"), "app/controllers/a_controller.rb")
    assert_raises(UnknownRuleError) { Config.new("rules" => { "Nope" => {} }) }
  end
end
