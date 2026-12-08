# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveRecord
      # attr_accessible/attr_protected were removed in Rails 4.0.
      class AttrAccessible < Rule
        deprecated "4.0", changelog: "activerecord: Remove integration between Active Record and ActiveModel::MassAssignmentSecurity, protected_attributes gem should be added"
        removed "4.0"
        summary "attr_accessible/attr_protected were removed; use strong parameters."

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless %i[attr_accessible attr_protected].include?(node.name) && node.receiver.nil?

          add_offense(node.message_loc, message: "`#{node.name}` was removed in Rails 4.0; permit attributes " \
                                                 "in the controller with strong parameters.")
        end
      end
    end
  end
end
