# frozen_string_literal: true

module DurableRubyUpgradeHelper
  # Applies the corrections attached to offenses to a source string.
  module Corrector
    module_function

    # Applies every correction that does not overlap one accepted before it.
    # Offenses whose edits conflict are left for a later pass.
    #
    # @param source [String]
    # @param offenses [Array<Offense>] offenses carrying a correction
    # @return [Array(String, Array<Offense>)] the new source and the offenses applied
    def apply(source, offenses)
      by_correction = offenses.to_h { |offense| [offense.correction, offense] }.compare_by_identity
      new_source, applied = DurableRubyCodeEdit::Rewriter.apply(source, offenses.map(&:correction))
      [new_source, applied.map { |correction| by_correction[correction] }]
    end
  end
end
