# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveSupport
      # alias_method_chain was deprecated in Rails 5.0 and removed in 5.1.
      class AliasMethodChain < Rule
        deprecated "5.0", changelog: "activesupport: Deprecate alias_method_chain in favour of Module#prepend"
        removed "5.1", changelog: "activesupport: Remove deprecated method alias_method_chain"
        summary "alias_method_chain was removed; use Module#prepend."

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :alias_method_chain

          add_offense(node.message_loc, message: "`alias_method_chain` was removed in Rails 5.1; " \
                                                 "use Module#prepend and `super`.")
        end
      end
    end
  end
end
