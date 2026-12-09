# frozen_string_literal: true

class DiffTest < Minitest::Test
  include DurableRubyUpgradeHelper

  def test_diff
    diff = Diff.unified("a\nb\nc\n", "a\nB\nc\n", path: "x.rb")
    assert_equal "--- a/x.rb\n+++ b/x.rb\n@@ -1,3 +1,3 @@\n a\n-b\n+B\n c\n", diff
    assert_equal "", Diff.unified("same", "same", path: "x.rb")
  end
end
