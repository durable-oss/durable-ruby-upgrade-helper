# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActionController
      # On Ruby 3, test request helpers take options as keywords, not a positional hash.
      class RequestOptionsSplat < Rule
        deprecated "6.0"
        summary "Splat option hashes passed to test request helpers (Ruby 3)."
        autocorrect :unsafe
        files "**/test/**/*.rb", "**/spec/**/*.rb"

        VARIABLES = [Prism::LocalVariableReadNode, Prism::InstanceVariableReadNode, Prism::CallNode].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless HttpPositionalArguments::VERBS.include?(node.name) && node.receiver.nil?

          args = arguments(node)
          return unless args.size == 2 && VARIABLES.any? { |k| args.last.is_a?(k) }
          return if args.last.is_a?(Prism::CallNode) && (args.last.arguments || args.last.block)

          add_offense(args.last, message: "On Ruby 3 a positional hash is not converted to keywords; " \
                                          "use `**#{args.last.slice}` (and make sure it holds params:/headers:/...).") do |c|
            c.insert_before(args.last, "**")
          end
        end
      end
    end
  end
end
