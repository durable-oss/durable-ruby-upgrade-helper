# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module Rails
      # Rails.application.secrets was deprecated in Rails 7.1 and removed in 7.2.
      class Secrets < Rule
        deprecated "7.1", changelog: "railties: Deprecate calling Rails.application.secrets"
        removed "7.2", changelog: "railties: Remove deprecated Rails.application.secrets"
        summary "Rails.application.secrets was removed; use credentials."

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :secrets && call_chain(node).last(2) == %w[application secrets]

          add_offense(node, message: "`Rails.application.secrets` was removed in Rails 7.2; move values to " \
                                     "`Rails.application.credentials` or ENV.")
        end
      end
    end
  end
end
