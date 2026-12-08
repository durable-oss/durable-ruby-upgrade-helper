# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveRecord
      # serialized_attributes was deprecated in Rails 4.2 and removed in 5.0.
      class SerializedAttributes < Rule
        deprecated "4.2", changelog: "activerecord: Deprecate serialized_attributes without replacement"
        removed "5.0", changelog: "activerecord: Remove deprecated serialized_attributes"
        summary "serialized_attributes was removed; use type_for_attribute."

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :serialized_attributes

          add_offense(node.message_loc, message: "`serialized_attributes` was removed in Rails 5.0; use " \
                                                 "`type_for_attribute(name)` or `attribute_types`.")
        end
      end
    end
  end
end
