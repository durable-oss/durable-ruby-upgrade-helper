# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Ruby
      # BigDecimal.new was removed in bigdecimal 2.0, which Ruby 2.7 ships.
      class BigDecimalNew < Rule
        subject "ruby"
        deprecated "2.5", changelog: "NEWS: bigdecimal: The following features have been deprecated: BigDecimal.new"
        removed "2.7", changelog: "NEWS (2.6): BigDecimal.new will be removed in version 2.0"
        summary "Use BigDecimal(...) instead of BigDecimal.new(...)."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :new && constant_name(node.receiver)&.delete_prefix("::") == "BigDecimal"

          add_offense(node, message: "`BigDecimal.new` was removed in bigdecimal 2.0 (Ruby 2.7); use `BigDecimal()`.") do |c|
            fix(c, node)
          end
        end

        private

        # BigDecimal() is a Kernel method, so the receiver becomes plain
        # +BigDecimal+: +::BigDecimal(x)+ does not parse. Without parentheses
        # the arguments are wrapped, since +::BigDecimal x+ does not parse
        # either. A bare +BigDecimal.new+ is left alone: dropping +.new+
        # would leave a constant reference.
        def fix(correction, node)
          start = node.receiver.location.start_offset
          if node.opening_loc
            correction.replace(start...node.message_loc.end_offset, "BigDecimal")
          elsif (args = argument_range(node))
            text = node.slice[(args.begin - node.location.start_offset)...(args.end - node.location.start_offset)]
            correction.replace(start...args.end, "BigDecimal(#{text})")
          end
        end

        # Offsets spanning the arguments and any &block argument.
        def argument_range(node)
          parts = [*node.arguments&.arguments, (node.block if node.block.is_a?(Prism::BlockArgumentNode))].compact
          return if parts.empty?

          parts.first.location.start_offset...parts.last.location.end_offset
        end
      end
    end
  end
end
