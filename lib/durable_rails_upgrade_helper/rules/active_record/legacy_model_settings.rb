# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveRecord
      # set_table_name and friends were removed in Rails 4.0.
      class LegacyModelSettings < Rule
        deprecated "3.2"
        removed "4.0"
        summary "Use self.table_name = ... instead of set_table_name."
        autocorrect :safe

        SETTINGS = %w[table_name primary_key inheritance_column sequence_name locking_column].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          setting = node.name.to_s.delete_prefix("set_")
          return unless node.receiver.nil? && node.name.to_s.start_with?("set_") && SETTINGS.include?(setting)

          args = arguments(node)
          add_offense(node, message: "`#{node.name}` was removed in Rails 4.0; use `self.#{setting} =`.") do |c|
            c.replace(node, "self.#{setting} = #{args.first.slice}") if args.size == 1 && node.block.nil?
          end
        end
      end
    end
  end
end
