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
          return unless node.opening_loc

          add_offense(node, message: "`BigDecimal.new` was removed in bigdecimal 2.0 (Ruby 2.7); use `BigDecimal()`.") do |c|
            c.remove(node.call_operator_loc.start_offset...node.message_loc.end_offset)
          end
        end
      end
    end
  end
end
