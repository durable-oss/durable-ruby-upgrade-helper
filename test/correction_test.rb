# frozen_string_literal: true

class CorrectionTest < Minitest::Test
  include DurableRubyUpgradeHelper

  FakeOffense = Struct.new(:correction)

  def test_remove_lines_deletes_a_line_left_holding_only_a_comment
    assert_equal "a\nc\n", edited("a\n  b # note\nc\n") { |c| c.remove_lines(4...5) }
  end

  def test_remove_lines_keeps_other_code_on_the_line
    assert_equal "x; \n", edited("x; b\n") { |c| c.remove_lines(3...4) }
  end

  def test_remove_lines_handles_a_last_line_without_newline
    assert_equal "a\n", edited("a\nb") { |c| c.remove_lines(2...3) }
  end

  def test_inclusive_ranges_include_their_end
    assert_equal "Zc", edited("abc") { |c| c.replace(0..1, "Z") }
  end

  def test_insert_after
    assert_equal "ab!c", edited("abc") { |c| c.insert_after(1...2, "!") }
  end

  def test_unsupported_targets_are_rejected
    assert_raises(ArgumentError) { Correction.new("abc").replace(1, "x") }
  end

  private

  def edited(source)
    correction = Correction.new(source)
    yield correction
    Corrector.apply(source, [FakeOffense.new(correction)]).first
  end
end
