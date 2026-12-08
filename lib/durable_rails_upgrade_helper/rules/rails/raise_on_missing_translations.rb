# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module Rails
      # config.action_view.raise_on_missing_translations moved to config.i18n in Rails 7.1.
      class RaiseOnMissingTranslations < Rule
        deprecated "6.1", changelog: "actionview: Deprecate config.action_view.raise_on_missing_translations in favor of config.i18n.raise_on_missing_translations"
        removed "7.0", changelog: "actionpack: Remove deprecated Rails.config.action_view.raise_on_missing_translations"
        summary "Use config.i18n.raise_on_missing_translations."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless config_call?(node, "action_view", "raise_on_missing_translations=")

          view = node.receiver
          add_offense(node, message: "`config.action_view.raise_on_missing_translations` was deprecated in Rails 7.1; " \
                                     "use `config.i18n.raise_on_missing_translations`.") do |c|
            c.replace(view.message_loc, "i18n")
          end
        end
      end
    end
  end
end
