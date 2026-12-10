# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActiveSupport
      # Loggers that include ActiveSupport::LoggerThreadSafeLevel no longer
      # need to call +after_initialize+; Rails 6.0 turned it into a method that
      # only warned, and 6.1 removed it, so the call raises NoMethodError.
      # Deleting the call is safe. Active Record's +after_initialize+ callback
      # always takes a block or a method name, so it is not matched.
      class LoggerAfterInitialize < Rule
        deprecated "6.0", changelog: "activesupport: LoggerThreadSafeLevel#after_initialize only warns " \
                                     "(no CHANGELOG entry)"
        removed "6.1", changelog: "activesupport: Remove deprecated ActiveSupport::LoggerThreadSafeLevel#after_initialize"
        summary "Delete calls to the logger's after_initialize; Rails 6.1 removed it."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :after_initialize && node.arguments.nil? && node.block.nil?

          add_offense(node, message: "`after_initialize` on a logger was removed in Rails 6.1 and did nothing in " \
                                     "6.0; delete the call.") do |c|
            c.remove_lines(node)
          end
        end
      end
    end
  end
end
