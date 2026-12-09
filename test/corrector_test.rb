# frozen_string_literal: true

class CorrectorTest < Minitest::Test
  include DurableRubyUpgradeHelper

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

  def test_multibyte_source_is_edited_by_byte_offset
    assert_fix "DeliverNow", "# ünïcödé\nUserMailer.héllo.deliver\n", "# ünïcödé\nUserMailer.héllo.deliver_now\n"
  end
end
