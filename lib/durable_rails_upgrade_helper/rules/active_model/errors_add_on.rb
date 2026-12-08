# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveModel
      # errors.add_on_blank and errors.add_on_empty were removed in Rails 5.1.
      class ErrorsAddOn < Rule
        deprecated "5.0", changelog: "activemodel: Deprecate ActiveModel::Errors#add_on_empty and #add_on_blank with no replacement"
        removed "5.1", changelog: "activemodel: Removed deprecated methods in ActiveModel::Errors: #get, #set, []=, add_on_empty and add_on_blank"
        summary "errors.add_on_blank/add_on_empty were removed; use errors.add(attr, :blank/:empty)."

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless %i[add_on_blank add_on_empty].include?(node.name)

          kind = node.name.to_s.delete_prefix("add_on_")
          add_offense(node.message_loc, message: "`#{node.name}` was removed in Rails 5.1; " \
                                                 "use `errors.add(attr, :#{kind}) if attr.#{kind}?`.")
        end
      end
    end
  end
end
