# frozen_string_literal: true

class RailsVersionTest < Minitest::Test
  include DurableRubyUpgradeHelper

  def test_detect_prefers_the_rails_gem
    assert_equal "7.1.3", RailsVersion.detect({ "rails" => "7.1.3", "activerecord" => "7.0.0" })
  end

  def test_detect_falls_back_to_a_component
    assert_equal "6.1.7", RailsVersion.detect({ "nokogiri" => "1.16.0", "activesupport" => "6.1.7" })
  end

  def test_detect_without_rails
    assert_nil RailsVersion.detect({ "nokogiri" => "1.16.0" })
  end
end
