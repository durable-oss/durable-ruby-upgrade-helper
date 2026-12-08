# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveSupport
      # Callback and validation conditions given as strings were eval'd in the
      # record; a lambda is run the same way (instance_exec).
      class StringCallbackConditions < Rule
        deprecated "5.1", changelog: "activesupport: Deprecate passing string to :if and :unless conditional options on set_callback and skip_callback"
        removed "5.2", changelog: "activesupport: Remove deprecated :if and :unless string filter for callbacks"
        summary "Use a lambda or a method name for :if/:unless, not a string."
        autocorrect :safe

        CALLBACK = /\A(?:(?:before|after|around)_\w+|validates?(?:_\w+)?|validate|set_callback|skip_callback)\z/

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.receiver.nil? && CALLBACK.match?(node.name.to_s)

          %w[if unless].each do |option|
            value = find_pair(options_hash(node), option)&.value
            conditions = value.is_a?(Prism::ArrayNode) ? value.elements : [value]
            conditions.grep(Prism::StringNode).each { |string| report(option, string) }
          end
        end

        private

        def report(option, string)
          add_offense(string, message: "String `#{option}:` conditions were removed in Rails 5.2; " \
                                       "use `-> { #{string.unescaped} }`.") do |c|
            c.replace(string, "-> { #{string.unescaped} }")
          end
        end
      end
    end
  end
end
