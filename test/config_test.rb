# frozen_string_literal: true

class ConfigTest < Minitest::Test
  include DurableRubyUpgradeHelper

  def test_config_rule_settings
    config = Config.new("rules" => { "UpdateAttributes" => { "enabled" => false },
                                     "FilterToAction" => { "exclude" => ["app/controllers/legacy/**/*"] } })
    refute config.enabled?(Registry.find("UpdateAttributes"))
    refute config.applies?(Registry.find("FilterToAction"), "app/controllers/legacy/a_controller.rb")
    assert config.applies?(Registry.find("FilterToAction"), "app/controllers/a_controller.rb")
    assert_raises(UnknownRuleError) { Config.new("rules" => { "Nope" => {} }) }
  end

  def test_config_takes_version_mappings
    config = Config.new({ "target" => { "ruby" => "3.4", "rails" => "7.1" }, "from" => { "ruby" => 3.1 } })
    assert_equal "3.4", config.target["ruby"]
    assert_equal "3.1", config.from["ruby"]
    assert_raises(ConfigurationError) { Config.new({ "target" => "7.1" }) }
  end

  def test_load_without_a_file_is_the_default
    Dir.mktmpdir do |dir|
      config = Config.load(root: dir)
      assert_empty config.target
      refute config.modernize
    end
  end

  def test_load_rejects_a_non_mapping
    Dir.mktmpdir do |dir|
      path = "#{dir}/config.yml"
      File.write(path, "- a\n- b\n")
      error = assert_raises(ConfigurationError) { Config.load(root: dir, path: path) }
      assert_equal "#{path}: expected a mapping at the top level", error.message
    end
  end

  def test_load_reports_malformed_yaml_with_its_path
    Dir.mktmpdir do |dir|
      path = "#{dir}/config.yml"
      File.write(path, "target: [unclosed\n")
      error = assert_raises(ConfigurationError) { Config.load(root: dir, path: path) }
      assert error.message.start_with?("#{path}: "), error.message
    end
  end

  def test_load_treats_an_empty_file_as_empty
    Dir.mktmpdir do |dir|
      File.write("#{dir}/#{Config::FILE_NAME}", "")
      assert_empty Config.load(root: dir).target
    end
  end

  def test_exclude_adds_to_the_defaults
    config = Config.new("exclude" => ["legacy/**/*"])
    assert config.excluded?("legacy/a.rb")
    refute config.excluded?("app/a.rb")
  end
end
