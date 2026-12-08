# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module Rails
      # Boolean show_exceptions was deprecated in Rails 7.1 and removed in 7.2.
      class ShowExceptions < Rule
        deprecated "7.1"
        removed "7.2", changelog: "actionpack: Remove deprecated support to set config.action_dispatch.show_exceptions to true and false"
        summary "Set config.action_dispatch.show_exceptions to :all, :rescuable, or :none."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless config_call?(node, "action_dispatch", "show_exceptions=")

          value = arguments(node).first
          replacement = { Prism::TrueNode => ":all", Prism::FalseNode => ":none" }[value.class]
          return unless replacement

          add_offense(value, message: "Boolean `show_exceptions` was deprecated in Rails 7.1; use `#{replacement}` " \
                                      "(or `:rescuable`).") do |c|
            c.replace(value, replacement)
          end
        end
      end
    end
  end
end
