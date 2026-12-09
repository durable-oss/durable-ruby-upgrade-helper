# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActionView
      # +confirm:+ and +disable_with:+ options were deprecated in Rails 4.0 in favor of data attributes,
      # and removed in 4.1: from then on they render as plain HTML attributes that rails-ujs ignores.
      class ConfirmToData < Rule
        deprecated "4.0", changelog: 'actionpack: Deprecate :confirm in favor of data: { confirm: "Text" } for button_to, button_tag, image_submit_tag, link_to and submit_tag'
        changelog(
          '4.0 actionpack: Deprecate :disable_with in favor of data: { disable_with: "Text" }',
          "4.1 actionview: Remove :confirm and :disable_with options for UrlHelper#link_to and #button_to (commit 8b80d72327)"
        )
        removed "4.1", changelog: "actionview: Remove :confirm and :disable_with options from FormTagHelper (commit cb8348b56f)"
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
