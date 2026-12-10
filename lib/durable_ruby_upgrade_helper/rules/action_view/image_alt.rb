# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActionView
      # The +image_alt+ helper, which guessed alt text from an image's file
      # name, was deprecated in Rails 5.2 and removed in 6.0.
      class ImageAlt < Rule
        deprecated "5.2", changelog: "actionview: Deprecate image_alt; alt text must be set explicitly " \
                                     "(no CHANGELOG entry)"
        removed "6.0", changelog: "actionview: Remove deprecated image_alt helper"
        summary "image_alt was removed; write the alt text explicitly."

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :image_alt && arguments(node).size == 1
          return unless node.receiver.nil? || %w[helpers helper view_context].include?(node.receiver.slice)

          add_offense(node, message: "`image_alt` was removed in Rails 6.0; write the alt text for the image " \
                                     "(it turned \"my_photo-1.png\" into \"My photo 1\").")
        end
      end
    end
  end
end
