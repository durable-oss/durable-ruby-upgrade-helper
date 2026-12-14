# frozen_string_literal: true

module DurableRubyUpgradeHelper
  class Rule
    # Rails-specific edits that several rules make, written into a
    # {Correction}. Key renames and list removals are methods of the
    # correction itself. Private to rules.
    module Edits
      include NodeQueries

      private

      # Moves +moves+ ([[pair, new_key], ...]) from an options hash into its
      # +data:+ hash, creating +data: { ... }+ when there is none.
      # Returns false (and edits nothing) when +data:+ is not a hash literal.
      def move_into_data(correction, hash, moves)
        moved_text = moves.map { |pair, key| "#{key}: #{pair.value.slice}" }.join(", ")
        data = find_pair(hash, "data")
        if data.nil?
          add_data_hash(correction, hash, moves.map(&:first), moved_text)
          return true
        end
        return false unless data.value.is_a?(Prism::HashNode)

        correction.remove_list_elements(hash.elements, moves.map(&:first))
        inner = data.value.elements
        if inner.empty?
          correction.replace(data.value, "{ #{moved_text} }")
        else
          correction.insert_before(inner.first, "#{moved_text}, ")
        end
        true
      end

      # Replaces the +moved+ pairs of +hash+ with a new +data: { ... }+ pair.
      def add_data_hash(correction, hash, moved, moved_text)
        new_pair = "data: { #{moved_text} }"
        if moved.size == 1
          correction.replace(moved.first, new_pair)
        else
          kept = hash.elements - moved
          span = hash.elements.first.location.start_offset...hash.elements.last.location.end_offset
          correction.replace(span, [*kept.map(&:slice), new_pair].join(", "))
        end
      end
    end
  end
end
