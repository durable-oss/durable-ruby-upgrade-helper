# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActionController
      # +render text:+ was deprecated in Rails 5.0 and removed in 5.1.
      class RenderText < Rule
        deprecated "5.0"
        removed "5.1", changelog: "actionpack: Remove deprecated support to :text in render"
        summary "Use `render plain:` (or `html:`) instead of `render text:`."
        autocorrect :unsafe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :render && node.receiver.nil?

          pair = find_pair(keyword_hash(node), "text")
          return unless pair

          add_offense(pair.key, message: "`render text:` was removed in Rails 5.1; use `render plain:` " \
                                         "(text/plain) or `render html:` (text/html).") do |c|
            rename_key(c, pair, "plain")
          end
        end
      end
    end
  end
end
