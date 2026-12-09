# frozen_string_literal: true

require "did_you_mean"

module DurableRubyUpgradeHelper
  # "Did you mean" hints for a name the user mistyped: a rule id, an option.
  module Suggestion
    # At most this many candidates are named in one hint.
    MAX_SUGGESTIONS = 3

    module_function

    # @param word [String] what the user typed
    # @param candidates [Array<String>] the valid names
    # @return [String] " (did you mean X?)" or " (did you mean X or Y?)",
    #   to append to an error message; empty when nothing is close
    # @example
    #   Suggestion.hint("FilterToActon", ["FilterToAction", "RenderText"])
    #   # => " (did you mean FilterToAction?)"
    def hint(word, candidates)
      matches = DidYouMean::SpellChecker.new(dictionary: candidates.uniq).correct(word).first(MAX_SUGGESTIONS)
      return "" if matches.empty?

      *rest, last = matches
      " (did you mean #{rest.empty? ? last : "#{rest.join(", ")} or #{last}"}?)"
    end
  end
end
