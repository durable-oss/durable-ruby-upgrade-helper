# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module Rails
      # String middleware names were deprecated in Rails 5.0.
      class MiddlewareStrings < Rule
        deprecated "5.0", changelog: "actionpack: Using strings or symbols for middleware class names is deprecated"
        removed "5.1", changelog: "actionpack: Remove deprecated support to passing strings or symbols to the middleware stack"
        summary "Refer to middleware by constant, not by string."
        autocorrect :safe

        POSITIONS = { use: [0], unshift: [0], delete: [0], insert_before: [0, 1], insert_after: [0, 1],
                      insert: [0, 1], swap: [0, 1] }.freeze
        CONSTANT = /\A(?:::)?[A-Z]\w*(?:::[A-Z]\w*)*\z/

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          positions = POSITIONS[node.name]
          return unless positions && call_chain(node.receiver).last == "middleware"

          args = arguments(node)
          positions.each do |i|
            arg = args[i]
            next unless (arg.is_a?(Prism::StringNode) || arg.is_a?(Prism::SymbolNode)) && CONSTANT.match?(arg.unescaped)

            kind = arg.is_a?(Prism::StringNode) ? "String" : "Symbol"
            add_offense(arg, message: "#{kind} middleware names were deprecated in Rails 5.0; use `#{arg.unescaped}`.") do |c|
              c.replace(arg, arg.unescaped)
            end
          end
        end
      end
    end
  end
end
