# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module Bundler
      # Gems that newer Rails made unnecessary or that block upgrading.
      class ObsoleteGems < Rule
        deprecated "5.0"
        summary "Remove gems that Rails absorbed or that block upgrades."
        autocorrect :safe
        files "**/Gemfile", "**/*.gemfile", "**/gems.rb"

        # name => [message, deletable]
        GEMS = {
          "quiet_assets" => ["is built into Rails 5.0 as `config.assets.quiet`; remove it.", true],
          "rails_12factor" => ["is unnecessary from Rails 5.0; set RAILS_LOG_TO_STDOUT and RAILS_SERVE_STATIC_FILES " \
                               "instead, then remove it.", false],
          "protected_attributes" => ["does not support Rails 5; move to strong parameters.", false],
          "activerecord-deprecated_finders" => ["does not support Rails 5; rewrite the finders " \
                                                "(see ActiveRecord/DynamicFinders).", false],
          "rails-observers" => ["is unmaintained; replace observers with callbacks or service objects.", false]
        }.freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :gem && node.receiver.nil?

          name = arguments(node).first
          return unless name.is_a?(Prism::StringNode)

          message, deletable = GEMS[name.unescaped]
          return unless message

          add_offense(node, message: "`#{name.unescaped}` #{message}") do |c|
            c.remove_lines(node) if deletable
          end
        end
      end
    end
  end
end
