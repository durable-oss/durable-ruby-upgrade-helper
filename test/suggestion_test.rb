# frozen_string_literal: true

class SuggestionTest < Minitest::Test
  include DurableRubyUpgradeHelper

  def test_suggestion_hint
    assert_equal " (did you mean FilterToAction?)", Suggestion.hint("FilterToActon", %w[FilterToAction RenderText])
    assert_equal "", Suggestion.hint("Qwertyuiop", %w[FilterToAction RenderText])
    assert_match(/\A \(did you mean abc[de] or abc[de]\?\)\z/, Suggestion.hint("abcx", %w[abcd abce zzzz]))
  end
end
