# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveModel
      # errors.add_on_blank and errors.add_on_empty were removed in Rails 5.1.
      class ErrorsAddOn < Rule
        deprecated "5.0", changelog: "activemodel: Deprecate ActiveModel::Errors#add_on_empty and #add_on_blank with no replacement"
        removed "5.1", changelog: "activemodel: Removed deprecated methods in ActiveModel::Errors: #get, #set, []=, add_on_empty and add_on_blank"
        changelog "5.0 activemodel: Deprecate ActiveModel::Errors#get, #set and #[]= methods that have inconsistent behavior"
        summary "errors.add_on_blank/add_on_empty/get/set were removed; use errors.add and errors[]."

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return errors_get_set(node) if %i[get set].include?(node.name)
          return unless %i[add_on_blank add_on_empty].include?(node.name)

          kind = node.name.to_s.delete_prefix("add_on_")
          add_offense(node.message_loc, message: "`#{node.name}` was removed in Rails 5.1; " \
                                                 "use `errors.add(attr, :#{kind}) if attr.#{kind}?`.")
        end

        private

        # errors.get(:a) returned nil for no errors, errors[:a] returns []; so
        # these are reported, not rewritten.
        def errors_get_set(node)
          return unless node.receiver.is_a?(Prism::CallNode) && node.receiver.name == :errors

          advice = node.name == :get ? "use `errors[attr]` (it returns [] rather than nil)" : "use `errors.add(attr, message)`"
          add_offense(node.message_loc, message: "`errors.#{node.name}` was removed in Rails 5.1; #{advice}.")
        end
      end
    end
  end
end
