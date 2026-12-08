# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module Ruby
      # BigDecimal.new was removed in bigdecimal 2.0 (Ruby 2.7, required by Rails 7.0).
      class BigDecimalNew < Rule
        deprecated "7.0"
        removed "7.0"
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
