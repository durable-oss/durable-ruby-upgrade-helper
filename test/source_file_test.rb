# frozen_string_literal: true

class SourceFileTest < Minitest::Test
  include DurableRubyUpgradeHelper

  def test_disable_comment
    file = SourceFile.new("a # ruby-upgrade-helper:disable\nb # ruby-upgrade-helper:disable X/Y, Z/W\nc\n")
    assert file.disabled?("Any/Rule", 1)
    assert file.disabled?("Z/W", 2)
    refute file.disabled?("Any/Rule", 2)
    refute file.disabled?("Any/Rule", 3)
  end
end
