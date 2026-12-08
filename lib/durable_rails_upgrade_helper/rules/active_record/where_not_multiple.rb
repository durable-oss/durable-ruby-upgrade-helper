# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveRecord
      # where.not with several conditions changed from NOR to NAND in Rails 6.1.
      class WhereNotMultiple < Rule
        deprecated "6.0", changelog: "activerecord: Deprecate where.not working as NOR and will be changed to NAND in Rails 6.1"
        removed "6.1"
        summary "Split where.not with several conditions; its meaning changed in Rails 6.1."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :not && node.receiver.is_a?(Prism::CallNode)

          where = node.receiver
          return unless where.name == :where && where.arguments.nil? && where.block.nil?

          args = arguments(node)
          return unless args.size == 1 && args.first.is_a?(Prism::KeywordHashNode) && args.first.elements.size > 1
          return unless args.first.elements.all?(Prism::AssocNode)

          add_offense(node, message: "`where.not` with several conditions means NOR before Rails 6.1 and NAND after. " \
                                     "The fix chains them to keep the old NOR meaning.") do |c|
            dot = node.call_operator_loc.slice
            chained = args.first.elements.map { |pair| "where#{dot}not(#{pair.slice})" }.join(dot)
            c.replace(where.message_loc.start_offset...node.location.end_offset, chained)
          end
        end
      end
    end
  end
end
