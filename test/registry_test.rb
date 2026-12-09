# frozen_string_literal: true

class RegistryTest < Minitest::Test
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

  def test_every_rule_file_defines_the_rule_its_path_names
    Dir[File.join(Registry::BUILTIN_GLOB)].each do |path|
      dept, name = path.split("/").last(2)
      next if dept == "support"

      id = [dept, name.delete_suffix(".rb")].map { |part| part.split("_").map(&:capitalize).join }.join("/")
      assert Registry.default[id], "#{path} should define #{id}"
    end
  end

  def test_register_rejects_a_rule_without_an_id
    error = assert_raises(ConfigurationError) { Registry.default.dup.register(Class.new(Rule)) }
    assert_match(/has no rule id/, error.message)
  end

  def test_load_rejects_a_pattern_matching_nothing
    Dir.mktmpdir do |dir|
      error = assert_raises(ConfigurationError) { Registry.default.dup.load("#{dir}/*.rb") }
      assert_equal "no rule files match #{dir}/*.rb", error.message
    end
  end

  def test_load_skips_files_that_define_no_rules
    Dir.mktmpdir do |dir|
      File.write("#{dir}/helper.rb", "module RuleLoadHelper; VALUE = 1; end\n")
      registry = Registry.default.dup
      assert_equal ["#{dir}/helper.rb"], registry.load("#{dir}/helper.rb")
      assert_equal Registry.default.all, registry.all
    end
  end
end
