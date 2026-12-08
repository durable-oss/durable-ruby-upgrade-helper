# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveSupport
      # The ActiveSupport::Deprecation singleton was deprecated in Rails 7.1.
      class DeprecationSingleton < Rule
        deprecated "7.1", changelog: "activesupport: Deprecate usage of the singleton ActiveSupport::Deprecation"
        removed "7.2", changelog: "activesupport: Remove deprecated ActiveSupport::Deprecation delegation to instance"
        summary "Use an ActiveSupport::Deprecation instance instead of the singleton."

        METHODS = %i[warn silence behavior behavior= silenced silenced= deprecation_warning].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless METHODS.include?(node.name) && constant_name(node.receiver) == "ActiveSupport::Deprecation"

          add_offense(node, message: "The `ActiveSupport::Deprecation` singleton was deprecated in Rails 7.1; " \
                                     "create your own instance (e.g. `MyLib.deprecator`) or use `Rails.application.deprecators`.")
        end
      end
    end
  end
end
