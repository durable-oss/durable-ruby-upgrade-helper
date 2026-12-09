# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Ruby
      # $SAFE became an ordinary global variable in Ruby 3.0: setting it no
      # longer restricts anything.
      class SafeLevel < Rule
        subject "ruby"
        deprecated "2.7", changelog: "NEWS: Access and setting of $SAFE will now always display a warning"
        removed "3.0", changelog: "NEWS: $SAFE and $KCODE are now normal global variables with no special behavior"
        summary "$SAFE has no special meaning since Ruby 3.0."

        MESSAGE = "`$SAFE` is an ordinary global variable since Ruby 3.0; it no longer restricts anything. " \
                  "Remove it, and do not rely on it to sandbox untrusted input."

        # @param node [Prism::GlobalVariableReadNode]
        # @return [void]
        def on_global_variable_read(node)
          check(node)
        end

        # @param node [Prism::GlobalVariableWriteNode]
        # @return [void]
        def on_global_variable_write(node)
          check(node)
        end

        # @param node [Prism::GlobalVariableOperatorWriteNode]
        # @return [void]
        def on_global_variable_operator_write(node)
          check(node)
        end

        # @param node [Prism::GlobalVariableOrWriteNode]
        # @return [void]
        def on_global_variable_or_write(node)
          check(node)
        end

        private

        def check(node)
          add_offense(node, message: MESSAGE) if node.name == :$SAFE
        end
      end
    end
  end
end
