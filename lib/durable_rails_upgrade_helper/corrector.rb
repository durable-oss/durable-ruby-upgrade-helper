# frozen_string_literal: true

module DurableRailsUpgradeHelper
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
      accepted = []
      applied = []
      offenses.sort_by { |o| o.correction.edits.map(&:start_offset).min }.each do |offense|
        edits = offense.correction.edits
        next if edits.any? { |e| accepted.any? { |a| a.overlaps?(e) } }

        accepted.concat(edits)
        applied << offense
      end

      buffer = source.b
      accepted.sort_by { |e| [-e.start_offset, -e.end_offset] }.each do |edit|
        buffer[edit.start_offset...edit.end_offset] = edit.text.b
      end
      [buffer.force_encoding(source.encoding), applied]
    end
  end
end
