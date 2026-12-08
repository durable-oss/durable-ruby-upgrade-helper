# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActionController
      # +redirect_to :back+ was deprecated in Rails 5.0 and removed in 5.1.
      class RedirectToBack < Rule
        deprecated "5.0", changelog: "actionpack: Deprecate redirect_to :back in favor of redirect_back"
        removed "5.1"
        summary "Use `redirect_back(fallback_location: ...)` instead of `redirect_to :back`."
        autocorrect :unsafe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :redirect_to && node.receiver.nil?

          first, *rest = arguments(node)
          return unless symbol?(first, :back)

          add_offense(node, message: "`redirect_to :back` was removed in Rails 5.1; use " \
                                     "`redirect_back(fallback_location: ...)`. The fix uses root_path; check it.") do |c|
            next if node.block

            extra = rest.map(&:slice)
            next unless rest.all? { |a| a.is_a?(Prism::KeywordHashNode) }

            c.replace(node, "redirect_back(#{["fallback_location: root_path", *extra].join(", ")})")
          end
        end
      end
    end
  end
end
