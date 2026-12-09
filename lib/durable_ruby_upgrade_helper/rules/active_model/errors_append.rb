# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActiveModel
      # Mutating errors[:attr] was deprecated in Rails 6.1 and removed in 7.0.
      class ErrorsAppend < Rule
        versions_per_offense true
        deprecated "5.0", changelog: "activemodel: Deprecate ActiveModel::Errors#get, #set and #[]="
        removed "7.0", changelog: "activemodel: Remove deprecated enumeration of ActiveModel::Errors instances as a Hash"
        changelog(
          "5.1 activemodel: Removed deprecated methods in ActiveModel::Errors: #get, #set, []=, ...",
          "6.1 activemodel: Encapsulate each validation error as an Error object"
        )
        summary "Use errors.add(:attr, msg) instead of errors[:attr] << msg or errors[:attr] = msg."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          if node.name == :<<
            append(node)
          elsif node.name == :[]= && errors_call?(node.receiver)
            assign(node)
          end
        end

        private

        def errors_call?(node)
          node.is_a?(Prism::CallNode) && node.name == :errors && node.arguments.nil?
        end

        def append(node)
          index = node.receiver
          return unless index.is_a?(Prism::CallNode) && index.name == :[] && errors_call?(index.receiver)

          keys = arguments(index)
          message = arguments(node).first
          add_offense(node, message: "Appending to errors[...] was removed in Rails 7.0; use `errors.add`.",
                            deprecated_in: "6.1", removed_in: "7.0") do |c|
            next unless keys.size == 1 && message && !message.is_a?(Prism::SymbolNode)

            c.replace(node, "#{index.receiver.slice}.add(#{keys.first.slice}, #{message.slice})")
          end
        end

        def assign(node)
          key, message = arguments(node)
          add_offense(node, message: "Assigning to errors[...] was removed in Rails 5.1; use `errors.add`.",
                            deprecated_in: "5.0", removed_in: "5.1") do |c|
            unless arguments(node).size == 2 && !message.is_a?(Prism::SymbolNode) && !message.is_a?(Prism::ArrayNode)
              next
            end

            c.replace(node, "#{node.receiver.slice}.add(#{key.slice}, #{message.slice})")
          end
        end
      end
    end
  end
end
