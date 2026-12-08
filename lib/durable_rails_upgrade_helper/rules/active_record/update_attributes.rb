# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveRecord
      # +update_attributes+ was deprecated in Rails 6.0 and removed in 6.1.
      class UpdateAttributes < Rule
        deprecated "6.0", changelog: "activerecord: Deprecate update_attributes/! in favor of update/!"
        removed "6.1", changelog: "activerecord: Remove deprecated ActiveRecord::Base#update_attributes and #update_attributes!"
        summary "Use update/update! instead of update_attributes/update_attributes!."
        autocorrect :unsafe

        RENAMES = { update_attributes: "update", update_attributes!: "update!" }.freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          replacement = RENAMES[node.name]
          return unless replacement && node.message_loc

          add_offense(node.message_loc, message: "`#{node.name}` was removed in Rails 6.1; use `#{replacement}`.") do |c|
            c.replace(node.message_loc, replacement)
          end
        end
      end
    end
  end
end
