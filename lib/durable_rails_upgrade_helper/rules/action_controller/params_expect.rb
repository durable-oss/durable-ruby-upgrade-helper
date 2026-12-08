# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActionController
      # Rails 8.0 adds params.expect, which answers malformed params with 400 instead of 500.
      class ParamsExpect < Rule
        deprecated "8.0"
        summary "Use params.expect instead of params.require(...).permit(...)."
        category :modernization
        autocorrect :unsafe
        files "**/app/controllers/**/*.rb"

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :permit && call_chain(node).last(3) == %w[params require permit]

          required = arguments(node.receiver)
          return unless required.size == 1 && required.first.is_a?(Prism::SymbolNode)

          add_offense(node, message: "Rails 8.0 adds `params.expect`, which rejects malformed params with 400. " \
                                     "Check nested arrays in the fix: `[[...]]` means an array of hashes.") do |c|
            permitted = arguments(node).map { |arg| element(arg) }
            next if node.block || permitted.empty? || permitted.include?(nil)

            c.replace(node, "params.expect(#{required.first.unescaped}: [#{permitted.join(", ")}])")
          end
        end

        private

        def element(node)
          case node
          # Rebuild literals: inside %w[] / %i[] the slice is a bare word.
          when Prism::SymbolNode then node.unescaped.to_sym.inspect
          when Prism::StringNode then node.unescaped.inspect
          when Prism::KeywordHashNode, Prism::HashNode
            parts = node.elements.map do |pair|
              return nil unless pair.is_a?(Prism::AssocNode) && key_name(pair)

              value = value(pair.value)
              return nil unless value

              "#{key_name(pair)}: #{value}"
            end
            node.is_a?(Prism::HashNode) ? "{ #{parts.join(", ")} }" : parts.join(", ")
          end
        end

        def value(node)
          case node
          when Prism::ArrayNode
            return node.slice if node.elements.empty?

            inner = node.elements.map { |e| element(e) }
            inner.include?(nil) ? nil : "[[#{inner.join(", ")}]]"
          when Prism::HashNode then node.slice
          end
        end
      end
    end
  end
end
