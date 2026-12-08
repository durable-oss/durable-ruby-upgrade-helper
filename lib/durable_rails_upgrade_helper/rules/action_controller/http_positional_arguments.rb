# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActionController
      # Positional arguments to controller and integration test request helpers
      # were deprecated in Rails 5.0 and removed in 5.1.
      class HttpPositionalArguments < Rule
        deprecated "5.0"
        removed "5.1", changelog: "actionpack: Remove deprecated support to non-keyword arguments in ActionDispatch::IntegrationTest#process, #get, #post, ..."
        summary "Pass request parameters to test helpers as `params:`."
        autocorrect :safe
        files "**/test/**/*.rb", "**/spec/**/*.rb"

        VERBS = %i[get post put patch delete head].freeze
        NEW_STYLE_KEYS = %w[params session flash headers env body xhr as format].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless VERBS.include?(node.name) && node.receiver.nil? && node.block.nil?

          args = arguments(node)
          return unless args.size.between?(2, 3)

          path, params, session = args
          return unless path.is_a?(Prism::SymbolNode) || path.is_a?(Prism::StringNode) ||
                        path.is_a?(Prism::InterpolatedStringNode)
          return unless params.is_a?(Prism::HashNode) || params.is_a?(Prism::KeywordHashNode)
          return if session && !session.is_a?(Prism::HashNode) && !session.is_a?(Prism::KeywordHashNode)

          keys = pairs(params).map { |p| key_name(p) }
          return if session.nil? && keys.any? && (keys - NEW_STYLE_KEYS).empty?
          return if session.nil? && params.is_a?(Prism::KeywordHashNode) && keys.intersect?(NEW_STYLE_KEYS - ["format"])

          add_offense(node, message: "Positional request arguments were removed in Rails 5.1; " \
                                     "use `params:`#{" and `session:`" if session}.") do |c|
            wrap(c, params, "params")
            wrap(c, session, "session") if session
          end
        end

        private

        def wrap(correction, hash, key)
          if hash.is_a?(Prism::KeywordHashNode)
            correction.replace(hash, "#{key}: { #{hash.slice} }")
          else
            correction.insert_before(hash, "#{key}: ")
          end
        end
      end
    end
  end
end
