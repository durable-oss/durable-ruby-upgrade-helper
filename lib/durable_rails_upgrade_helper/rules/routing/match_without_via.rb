# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module Routing
      # Routes declared with match must name their HTTP verbs since Rails 4.0.
      class MatchWithoutVia < Rule
        deprecated "4.0"
        removed "4.0"
        summary "Use get/post/... or match ..., via: instead of a bare match."
        autocorrect :unsafe
        files "**/config/routes.rb", "**/config/routes/**/*.rb"

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :match && node.receiver.nil?
          return if find_pair(keyword_hash(node), "via") || arguments(node).empty?

          add_offense(node.message_loc, message: "`match` without `via:` raises from Rails 4.0; use `get` or add " \
                                                 "`via: [...]`. The fix assumes GET.") do |c|
            c.replace(node.message_loc, "get")
          end
        end
      end
    end
  end
end
