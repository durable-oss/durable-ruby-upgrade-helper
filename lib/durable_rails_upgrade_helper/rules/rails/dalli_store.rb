# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module Rails
      # dalli_store was removed from Dalli 3; Rails 5.2's mem_cache_store uses Dalli.
      class DalliStore < Rule
        deprecated "5.2"
        summary "Use :mem_cache_store instead of :dalli_store."
        autocorrect :safe
        files "**/config/**/*.rb"

        # @param node [Prism::SymbolNode]
        # @return [void]
        def on_symbol(node)
          return unless node.unescaped == "dalli_store" && node.opening_loc&.slice == ":"

          add_offense(node, message: "`:dalli_store` is gone from Dalli 3; use `:mem_cache_store` (Rails 5.2+).") do |c|
            c.replace(node, ":mem_cache_store")
          end
        end
      end
    end
  end
end
