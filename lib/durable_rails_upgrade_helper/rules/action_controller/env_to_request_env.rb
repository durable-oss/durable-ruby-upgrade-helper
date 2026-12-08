# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActionController
      # Calling +env+ in a controller was deprecated in Rails 5.0.
      class EnvToRequestEnv < Rule
        deprecated "5.0"
        removed "5.1", changelog: "actionpack: Remove deprecated ActionController::Metal#env"
        summary "Use request.env instead of env in controllers."
        autocorrect :safe
        files "**/app/controllers/**/*.rb"

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :env && node.receiver.nil? && node.arguments.nil? && node.block.nil?
          return if node.opening_loc

          add_offense(node, message: "`env` in controllers was deprecated in Rails 5.0; use `request.env`.") do |c|
            c.replace(node, "request.env")
          end
        end
      end
    end
  end
end
