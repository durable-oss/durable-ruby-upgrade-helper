# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActiveSupport
      # String#first and String#last with a negative limit were deprecated in
      # Rails 6.0 and raise ArgumentError from 6.1. Before that,
      # +str.first(-n)+ dropped the last n characters and +str.last(-n)+ the
      # first n. Only literal limits are found. The fix rewrites to the slice
      # the old call returned; it is unsafe because the receiver may be an
      # Array, where a negative limit has always raised.
      class StringNegativeLimit < Rule
        deprecated "6.0", changelog: "activesupport: Deprecate using negative limits in String#first and String#last"
        removed "6.1", changelog: "activesupport: String#first/#last raise ArgumentError for a negative limit " \
                                  "(no CHANGELOG entry)"
        summary "String#first/#last with a negative limit raise from Rails 6.1; slice the string instead."
        autocorrect :unsafe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless %i[first last].include?(node.name) && node.call_operator_loc && node.block.nil?

          args = arguments(node)
          return unless args.size == 1 && args.first.is_a?(Prism::IntegerNode) && args.first.value.negative?

          count = -args.first.value
          slice = node.name == :first ? "[0...-#{count}]" : "[#{count}..]"
          add_offense(node, message: "`#{node.name}(#{args.first.slice})` raises ArgumentError from Rails 6.1; " \
                                     "use `#{slice}` for the old String result.") do |c|
            next if node.safe_navigation? # str&.first(-1): the slice would drop the nil guard

            c.replace(node.call_operator_loc.start_offset...node.location.end_offset, slice)
          end
        end
      end
    end
  end
end
