# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Ruby
      # Proc.new, proc, and lambda without a block used to capture the block
      # of the enclosing method. lambda stopped in Ruby 2.7; Proc.new and proc
      # stopped in 3.0. Both now raise ArgumentError.
      class ProcWithoutBlock < Rule
        subject "ruby"
        deprecated "2.7", changelog: "NEWS: proc/lambda without block is deprecated"
        removed "3.0"
        versions_per_offense true
        summary "Take the block as &block instead of calling proc/Proc.new/lambda without one."

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return if node.arguments || node.block
          return unless (label = capturing_call(node))

          removed = node.name == :lambda ? "2.7" : "3.0"
          add_offense(node, message: "`#{label}` without a block raises ArgumentError from Ruby #{removed}; " \
                                     "declare a `&block` parameter and use it.",
                            deprecated_in: "2.7", removed_in: removed)
        end

        private

        def capturing_call(node)
          case node.name
          when :proc, :lambda
            node.name.to_s if node.receiver.nil? || constant_name(node.receiver) == "Kernel"
          when :new
            "Proc.new" if constant_name(node.receiver) == "Proc"
          end
        end
      end
    end
  end
end
