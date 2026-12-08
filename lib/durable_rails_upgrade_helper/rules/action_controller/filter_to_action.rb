# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActionController
      # +before_filter+ and friends were deprecated in Rails 5.0 and removed in 5.1.
      class FilterToAction < Rule
        deprecated "5.0", changelog: "actionpack: Deprecate all *_filter callbacks in favor of *_action callbacks"
        removed "5.1", changelog: "actionpack: Remove deprecated before_filter, skip_filter, ... methods"
        changelog(
          "4.0 actionpack: Rename all action callbacks from *_filter to *_action",
          "5.0 actionpack: Deprecate AbstractController#skip_action_callback in favor of individual skip_callback methods"
        )
        summary "Use *_action callbacks instead of *_filter."
        autocorrect :safe

        RENAMES = %w[before after around].flat_map do |kind|
          [
            ["#{kind}_filter", "#{kind}_action"],
            ["skip_#{kind}_filter", "skip_#{kind}_action"],
            ["prepend_#{kind}_filter", "prepend_#{kind}_action"],
            ["append_#{kind}_filter", "append_#{kind}_action"]
          ]
        end.to_h.freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          if node.receiver.nil? && %i[skip_filter skip_action_callback].include?(node.name)
            add_offense(node.message_loc,
                        message: "`#{node.name}` was removed in Rails 5.1; use skip_before_action, " \
                                 "skip_after_action, or skip_around_action.")
            return
          end

          replacement = RENAMES[node.name.to_s]
          return unless replacement && node.receiver.nil?

          add_offense(node.message_loc, message: "`#{node.name}` was removed in Rails 5.1; use `#{replacement}`.") do |c|
            c.replace(node.message_loc, replacement)
          end
        end
      end
    end
  end
end
