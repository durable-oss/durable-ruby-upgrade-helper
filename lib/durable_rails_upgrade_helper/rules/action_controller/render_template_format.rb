# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActionController
      # Template names with a format extension were deprecated in Rails 6.1 and removed in 7.0.
      class RenderTemplateFormat < Rule
        deprecated "6.1"
        removed "7.0"
        summary "Pass formats: instead of a format extension in render template:/partial:."
        autocorrect :safe

        WITH_FORMAT = %r{\A(?<base>(?:[^./]+/)*[^./]+)\.(?<format>[a-z0-9]+)\z}
        WITH_HANDLER = %r{\A(?:[^./]+/)*[^./]+\.[a-z0-9]+\.[a-z0-9]+\z}

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :render && node.receiver.nil?

          hash = keyword_hash(node)
          return if find_pair(hash, "formats")

          %w[template partial].each do |key|
            pair = find_pair(hash, key)
            next unless pair&.value.is_a?(Prism::StringNode)

            check(pair, hash)
          end
        end

        private

        def check(pair, hash)
          name = pair.value.unescaped
          if (match = WITH_FORMAT.match(name))
            add_offense(pair.value, message: "Template names with a format extension were removed in Rails 7.0; " \
                                             "use `formats: [:#{match[:format]}]`.") do |c|
              c.replace(pair.value.content_loc, match[:base])
              c.insert_after(hash.elements.last, ", formats: [:#{match[:format]}]")
            end
          elsif WITH_HANDLER.match?(name)
            add_offense(pair.value, message: "Template names with extensions were removed in Rails 7.0; drop the " \
                                             "handler and pass `formats:`/`handlers:`.")
          end
        end
      end
    end
  end
end
