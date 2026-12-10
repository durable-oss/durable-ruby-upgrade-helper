# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActionView
      # Layouts given as an absolute path (+layout "/srv/app/x"+,
      # +render layout: Rails.root.join(...)+) were deprecated in Rails 6.0
      # and raise ArgumentError from 6.1. Layouts are looked up in the view
      # paths by name, such as "admin" for app/views/layouts/admin.
      class LayoutAbsolutePath < Rule
        deprecated "6.0", changelog: "actionview: Deprecate render layout with an absolute path (no CHANGELOG entry)"
        removed "6.1", changelog: "actionview: Remove deprecated support to passing absolute paths to render template:"
        summary "Layouts must be named relative to the view paths since Rails 6.1, not by absolute path."

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.receiver.nil?

          value = case node.name
                  when :layout then arguments(node).first
                  when :render, :render_to_string then find_pair(keyword_hash(node), "layout")&.value
                  end
          return unless absolute?(value)

          add_offense(value, message: "Layouts by absolute path (`#{value.slice}`) raise from Rails 6.1; put the " \
                                      "layout under a view path and name it, e.g. `\"admin\"` for " \
                                      "app/views/layouts/admin.html.erb.")
        end

        private

        def absolute?(node)
          case node
          when Prism::StringNode then node.unescaped.start_with?("/")
          when Prism::InterpolatedStringNode then node.parts.first.is_a?(Prism::StringNode) && node.parts.first.unescaped.start_with?("/")
          when Prism::CallNode then node.slice.start_with?("Rails.root", "File.join(Rails.root", "File.expand_path(")
          else false
          end
        end
      end
    end
  end
end
