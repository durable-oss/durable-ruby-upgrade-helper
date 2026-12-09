# frozen_string_literal: true

class LifecycleTest < Minitest::Test
  include DurableRubyUpgradeHelper

  def test_lifecycle_phases
    life = Lifecycle.new(deprecated_in: "5.0", removed_in: "5.1")
    assert_equal :upcoming, life.phase("4.2")
    assert_equal :deprecated, life.phase("5.0.7")
    assert_equal :removed, life.phase("5.1")
    assert_equal :removed, life.phase(nil)
    assert_equal :deprecated, Lifecycle.new(deprecated_in: "5.0").phase(nil)
    assert_equal "Rails 5.0, removed in 5.1", life.to_s
  end

  def test_lifecycle_names_its_subject
    assert_equal "Ruby 2.7, removed in 3.2", Lifecycle.new(deprecated_in: "2.7", removed_in: "3.2", subject: "ruby").to_s
    assert_equal "devise 4.0", Lifecycle.new(deprecated_in: "4.0", subject: "devise").to_s
    life = Lifecycle.new(deprecated_in: "2.7", removed_in: "3.2", subject: "ruby")
    assert_equal :deprecated, life.phase(Versions.parse("ruby=3.1,rails=8.0"))
    assert_equal :removed, life.phase(Versions.parse("rails=6.0")), "no Ruby version means the latest Ruby"
  end
end
