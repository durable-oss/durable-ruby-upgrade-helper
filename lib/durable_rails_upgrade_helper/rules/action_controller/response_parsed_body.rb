# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActionController
      # +JSON.parse(response.body)+ in tests; Rails 5.0 added response.parsed_body.
      class ResponseParsedBody < Rule
        deprecated "5.0"
        summary "Use response.parsed_body instead of JSON.parse(response.body)."
        category :modernization
        autocorrect :safe
        files "**/test/**/*.rb", "**/spec/**/*.rb"

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :parse && constant_name(node.receiver)&.delete_prefix("::") == "JSON"

          args = arguments(node)
          return unless args.size == 1 && args.first.is_a?(Prism::CallNode)

          body = args.first
          return unless body.name == :body && body.arguments.nil? && response?(body.receiver)

          add_offense(node, message: "Use `#{body.receiver.slice}.parsed_body` (Rails 5.0+).") do |c|
            c.replace(node, "#{body.receiver.slice}.parsed_body")
          end
        end

        private

        def response?(node)
          (node.is_a?(Prism::CallNode) && node.name == :response && node.receiver.nil? && node.arguments.nil?) ||
            (node.is_a?(Prism::InstanceVariableReadNode) && node.name == :@response)
        end
      end
    end
  end
end
