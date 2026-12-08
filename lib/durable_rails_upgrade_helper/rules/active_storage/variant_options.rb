# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveStorage
      # ImageMagick-style variant options do not work with vips, the Rails 7.0 default.
      class VariantOptions < Rule
        deprecated "7.0", changelog: "activestorage: Make vips the default variant processor for new apps"
        changelog(
          "6.0 activestorage: Use the ImageProcessing gem for Active Storage variants, and deprecate the MiniMagick backend"
        )
        summary "Use image_processing macros (resize_to_limit, ...) in variants."
        autocorrect :unsafe

        METHODS = %i[variant preview representation].freeze
        GEOMETRY = /\A(?<width>\d*)x(?<height>\d*)(?<flag>[>]?)\z/

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless METHODS.include?(node.name) && node.receiver

          hash = keyword_hash(node)
          resize(find_pair(hash, "resize"))
          %w[crop monochrome resize_and_pad].each do |key|
            pair = find_pair(hash, key)
            next unless pair && !(key == "resize_and_pad" && pair.value.is_a?(Prism::ArrayNode) &&
                                  pair.value.elements.size > 2)

            add_offense(pair.key, message: "`#{key}:` with ImageMagick arguments does not carry over to vips " \
                                           "(the Rails 7.0 default); rewrite it for image_processing.")
          end
        end

        private

        def resize(pair)
          return unless pair

          geometry = pair.value.is_a?(Prism::StringNode) && GEOMETRY.match(pair.value.unescaped)
          add_offense(pair.key, message: "`resize:` is ImageMagick-specific; use `resize_to_limit:` or " \
                                         "`resize_to_fit:` (image_processing).") do |c|
            next unless geometry && !(geometry[:width].empty? && geometry[:height].empty?)

            macro = geometry[:flag] == ">" ? "resize_to_limit" : "resize_to_fit"
            dims = [geometry[:width], geometry[:height]].map { |d| d.empty? ? "nil" : d }
            c.replace(pair, "#{macro}: [#{dims.join(", ")}]")
          end
        end
      end
    end
  end
end
