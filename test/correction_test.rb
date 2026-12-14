# frozen_string_literal: true

class CorrectionTest < Minitest::Test
  include DurableRubyUpgradeHelper

  FakeOffense = Struct.new(:correction)

  # Editing itself is tested in durable-ruby-code-edit; this checks that
  # corrections built by rules apply through Corrector.
  def test_corrections_are_edit_sets
    assert_kind_of DurableRubyCodeEdit::EditSet, Correction.new("abc")
    assert_equal "a!bc", edited("abc") { |c| c.insert_after(0...1, "!") }
  end

  private

  def edited(source)
    correction = Correction.new(source)
    yield correction
    Corrector.apply(source, [FakeOffense.new(correction)]).first
  end
end
