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
end
