# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Rails
      # Through Rails 6.0, +config.i18n.fallbacks+ set to a hash, an empty
      # array, or an array that starts with a hash put +I18n.default_locale+
      # first among the fallbacks (6.0 warned about it). Rails 6.1 stopped
      # doing that silently. +config.i18n.fallbacks = true+ is unaffected.
      #
      # The fix writes the default locale in, keeping the old lookups. It is
      # unsafe because Rails read the default locale after all configuration
      # ran: if +config.i18n.default_locale+ is set later, +I18n.default_locale+
      # at this point is still :en.
      class I18nFallbacksDefaultLocale < Rule
        deprecated "6.0", changelog: "railties: Using I18n fallbacks with an empty defaults sets the defaults to " \
                                     "include the default_locale (deprecation warning, no CHANGELOG entry)"
        removed "6.1", changelog: "activesupport: Remove deprecated fallback to I18n.default_local when " \
                                  "config.i18n.fallbacks is empty"
        summary "config.i18n.fallbacks no longer adds I18n.default_locale on its own; list it explicitly."
        autocorrect :unsafe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :fallbacks= && config_call?(node, "i18n", "fallbacks=")

          value = arguments(node).first
          replacement = replacement(value)
          return unless replacement

          add_offense(value, message: "From Rails 6.1, `config.i18n.fallbacks = #{value.slice}` no longer falls back " \
                                      "to `I18n.default_locale`; list it first to keep the old lookups.") do |c|
            c.replace(value, replacement)
          end
        end

        private

        def replacement(value)
          case value
          when Prism::HashNode then "[I18n.default_locale, #{value.slice}]"
          when Prism::ArrayNode
            first = value.elements.first
            if first.nil? then "[I18n.default_locale]"
            elsif first.is_a?(Prism::HashNode) || first.is_a?(Prism::KeywordHashNode)
              value.slice.sub("[", "[I18n.default_locale, ")
            end
          end
        end
      end
    end
  end
end
