# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module Rails
      # Rails 7.1 generators use config.enable_reloading, the inverse of cache_classes.
      class EnableReloading < Rule
        deprecated "7.1"
        summary "Use config.enable_reloading instead of config.cache_classes."
        category :modernization
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless config_call?(node, "cache_classes=")

          value = arguments(node).first
          inverse = { Prism::TrueNode => "false", Prism::FalseNode => "true" }[value.class]
          return unless inverse

          add_offense(node, message: "Rails 7.1 replaced `config.cache_classes` with its inverse, " \
                                     "`config.enable_reloading`.") do |c|
            c.replace(node.message_loc, "enable_reloading")
            c.replace(value, inverse)
          end
        end
      end
    end
  end
end
