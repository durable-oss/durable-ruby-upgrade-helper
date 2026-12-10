# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActionView
      # +div_for+ and +content_tag_for+ moved to the record_tag_helper gem in
      # Rails 5.0; Rails kept stubs that raised with a pointer to the gem
      # until 6.0 removed ActionView::Helpers::RecordTagHelper. Calls are
      # reported unless the bundle has the gem.
      class RecordTagHelper < Rule
        deprecated "5.0"
        removed "5.0", changelog: "actionview: Extracted ActionView::Helpers::RecordTagHelper to external gem " \
                                  "(record_tag_helper) and added removal notices"
        changelog "6.0 actionview: Remove ActionView::Helpers::RecordTagHelper"
        summary "div_for/content_tag_for need the record_tag_helper gem since Rails 5.0; use dom_id and dom_class."

        HELPERS = %i[div_for content_tag_for].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless HELPERS.include?(node.name) && node.receiver.nil? && !arguments(node).empty?
          return if file.locked_gem?("record_tag_helper")

          add_offense(node.message_loc,
                      message: "`#{node.name}` was removed in Rails 5.0; add `gem \"record_tag_helper\"` or write " \
                               "the tag with `id: dom_id(record), class: dom_class(record)`.")
        end
      end
    end
  end
end
