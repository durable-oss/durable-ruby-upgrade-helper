# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveSupport
      # +to_s(:format)+ was deprecated in Rails 7.0 and removed in 7.1.
      class ToFormattedString < Rule
        deprecated "7.0", changelog: "activesupport: Deprecate passing a format to #to_s in favor of #to_formatted_s"
        removed "7.1", changelog: "activesupport: Remove deprecated option to passing a format to #to_s"
        summary "Use to_fs(:format) instead of to_s(:format)."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :to_s && node.receiver && node.message_loc

          args = arguments(node)
          return unless args.size == 1 && symbol?(args.first)

          add_offense(node.message_loc, message: "`to_s(:#{args.first.unescaped})` was removed in Rails 7.1; use `to_fs`.") do |c|
            c.replace(node.message_loc, "to_fs")
          end
        end
      end
    end
  end
end
