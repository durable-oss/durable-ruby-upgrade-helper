# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Ruby
      # lambda(&block) never turned a proc into a lambda: it returned the proc
      # unchanged. Ruby 3.0 warns, and 3.3 raises ArgumentError.
      class LambdaBlockArgument < Rule
        subject "ruby"
        deprecated "3.0", changelog: "NEWS: Kernel#lambda now warns if called without a literal block"
        removed "3.3", changelog: "NEWS: When given a non-lambda, non-literal block, Kernel#lambda now raises " \
                                  "ArgumentError"
        summary "Use the proc itself instead of lambda(&proc)."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :lambda && node.arguments.nil?
          return unless node.receiver.nil? || constant_name(node.receiver) == "Kernel"

          block = node.block
          return unless block.is_a?(Prism::BlockArgumentNode)

          expression = block.expression
          return if already_lambda?(expression)

          add_offense(node, message: "`lambda(&...)` returns the proc unchanged and raises ArgumentError from " \
                                     "Ruby 3.3 when it is not a lambda; use the proc directly.") do |c|
            c.replace(call_range(node), expression.slice) if expression
          end
        end

        private

        # The call through its closing paren. Prism before 2.0 ends a call's
        # location at its block argument, before the ")".
        def call_range(node)
          finish = [node.location.end_offset, node.closing_loc&.end_offset.to_i].max
          node.location.start_offset...finish
        end

        # Symbols, method objects, and lambda literals make lambdas already.
        def already_lambda?(expression)
          expression.is_a?(Prism::SymbolNode) || expression.is_a?(Prism::LambdaNode) ||
            (expression.is_a?(Prism::CallNode) && expression.name == :method && expression.receiver.nil?)
        end
      end
    end
  end
end
