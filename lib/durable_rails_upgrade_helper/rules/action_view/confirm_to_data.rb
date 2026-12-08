# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActionView
      # +confirm:+ and +disable_with:+ options were deprecated in Rails 4.0 in favor of data attributes.
      class ConfirmToData < Rule
        deprecated "4.0", changelog: %q(actionpack: Deprecate :confirm in favor of data: { confirm: "Text" } for button_to, button_tag, image_submit_tag, link_to and submit_tag)
        changelog(
          %q(4.0 actionpack: Deprecate :disable_with in favor of data: { disable_with: "Text" })
        )
        summary "Move confirm:/disable_with: into data: { ... }."
        autocorrect :safe

        HELPERS = %i[link_to link_to_if link_to_unless link_to_unless_current button_to submit_tag button_tag submit
                     image_submit_tag].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless HELPERS.include?(node.name)

          hash = options_hash(node)
          moves = %w[confirm disable_with].filter_map { |key| [find_pair(hash, key), key] if find_pair(hash, key) }
          return if moves.empty?

          keys = moves.map { |_, key| "`#{key}:`" }.join(" and ")
          add_offense(moves.first.first, message: "#{keys} as an option was removed in Rails 4.1; " \
                                                  "use `data: { #{moves.map(&:last).map { |k| "#{k}: ..." }.join(", ")} }`.") do |c|
            move_into_data(c, hash, moves)
          end
        end
      end
    end
  end
end
