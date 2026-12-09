# frozen_string_literal: true

module DurableRubyUpgradeHelper
  class Rule
    # Edits that several rules make to hashes and argument lists, written
    # into a {Correction}. Private to rules.
    module Edits
      include NodeQueries

      private

      # Rewrites a symbol key, keeping its style (+key:+, +:key =>+, +"key":+).
      def rename_key(correction, assoc, new_name)
        key = assoc.key
        text = key.slice
        replacement =
          if text.start_with?(":") then ":#{new_name}"
          elsif text.end_with?(":") then "#{new_name}:"
          else new_name
          end
        correction.replace(key, replacement)
      end

      # Removes one element of a comma-separated list along with its separator.
      def remove_list_element(correction, siblings, element)
        index = siblings.index(element)
        if index.positive?
          correction.remove(siblings[index - 1].location.end_offset...element.location.end_offset)
        elsif siblings.size > 1
          correction.remove(element.location.start_offset...siblings[1].location.start_offset)
        else
          correction.remove(element)
        end
      end

      # Removes several elements of one comma-separated list in a single edit set.
      # Adjacent removals would otherwise produce overlapping edits.
      def remove_list_elements(correction, siblings, elements)
        return remove_list_element(correction, siblings, elements.first) if elements.size == 1

        kept = siblings - elements
        span = siblings.first.location.start_offset...siblings.last.location.end_offset
        correction.replace(span, kept.map(&:slice).join(", "))
      end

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

        remove_list_elements(correction, hash.elements, moves.map(&:first))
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
