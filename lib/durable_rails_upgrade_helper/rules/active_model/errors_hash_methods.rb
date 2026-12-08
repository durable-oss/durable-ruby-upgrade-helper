# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveModel
      # Treating errors as a hash was deprecated in Rails 6.1.
      class ErrorsHashMethods < Rule
        deprecated "6.1", changelog: "activemodel: Encapsulate each validation error as an Error object"
        removed "7.0", changelog: "activemodel: Remove deprecated support to delete errors from ActiveModel::Errors#messages"
        summary "Use the ActiveModel::Errors API instead of hash methods."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          if errors_call?(node.receiver) && (node.arguments.nil? || node.name == :slice!)
            hash_method(node)
          elsif node.name == :delete && node.receiver.is_a?(Prism::CallNode) && node.receiver.name == :messages &&
                errors_call?(node.receiver.receiver)
            add_offense(node, message: "Deleting through errors.messages was deprecated in Rails 6.1; " \
                                       "use `errors.delete`.") do |c|
              c.replace(node.receiver, node.receiver.receiver.slice)
            end
          end
        end

        private

        def errors_call?(node)
          node.is_a?(Prism::CallNode) && node.name == :errors && node.arguments.nil?
        end

        def hash_method(node)
          case node.name
          when :keys
            add_offense(node.message_loc, message: "`errors.keys` was deprecated in Rails 6.1; use " \
                                                   "`errors.attribute_names`.") do |c|
              c.replace(node.message_loc, "attribute_names")
            end
          when :to_h
            add_offense(node.message_loc, message: "`errors.to_h` was deprecated in Rails 6.1; use `errors.to_hash`.") do |c|
              c.replace(node.message_loc, "to_hash")
            end
          when :values
            add_offense(node.message_loc, message: "`errors.values` was deprecated in Rails 6.1; use " \
                                                   "`errors.map(&:message)` or `errors.messages.values`.")
          when :slice!
            add_offense(node.message_loc, message: "`errors.slice!` was deprecated in Rails 6.1.")
          end
        end
      end
    end
  end
end
