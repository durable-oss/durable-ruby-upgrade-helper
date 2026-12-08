# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActionController
      # +render nothing: true+ was deprecated in Rails 5.0 and removed in 5.1.
      class RenderNothing < Rule
        deprecated "5.0", changelog: "actionpack: Deprecate :nothing option for render method"
        removed "5.1", changelog: "actionpack: Remove deprecated support to :nothing in render"
        summary "Use `head` instead of `render nothing: true`."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :render && node.receiver.nil?

          hash = keyword_hash(node)
          nothing = find_pair(hash, "nothing")
          return unless nothing

          add_offense(node, message: "`render nothing: true` was removed in Rails 5.1; use `head`.") do |c|
            names = pairs(hash).map { |p| key_name(p) }
            next unless nothing.value.is_a?(Prism::TrueNode) && node.block.nil?
            next unless positional_arguments(node).empty? && hash.elements.size == pairs(hash).size
            next unless (names - %w[nothing status]).empty?

            status = find_pair(hash, "status")&.value&.slice || ":ok"
            c.replace(node, "head #{status}")
          end
        end
      end
    end
  end
end
