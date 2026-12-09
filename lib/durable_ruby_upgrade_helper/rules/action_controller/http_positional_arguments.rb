# frozen_string_literal: true

module DurableRubyUpgradeHelper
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
          return unless request_helper?(node)

          path, params, session = arguments(node)
          return unless positional_form?(path, params, session)
          return if session.nil? && keyword_style?(params)

          add_offense(node, message: "Positional request arguments were removed in Rails 5.1; " \
                                     "use `params:`#{" and `session:`" if session}.") do |c|
            wrap(c, params, "params")
            wrap(c, session, "session") if session
          end
        end

        private

        # +get :show, ...+ with two or three arguments and no receiver or block.
        def request_helper?(node)
          VERBS.include?(node.name) && node.receiver.nil? && node.block.nil? &&
            arguments(node).size.between?(2, 3)
        end

        # A path, a params hash, and optionally a session hash.
        def positional_form?(path, params, session)
          path_like?(path) && hash_like?(params) && (session.nil? || hash_like?(session))
        end

        # +get :show, params: { id: 1 }+ already uses the keyword form: its
        # hash holds only new-style keys, or (unbraced) any of them but format.
        def keyword_style?(params)
          keys = pairs(params).map { |p| key_name(p) }
          return true if keys.any? && (keys - NEW_STYLE_KEYS).empty?

          params.is_a?(Prism::KeywordHashNode) && keys.intersect?(NEW_STYLE_KEYS - ["format"])
        end

        def path_like?(node)
          node.is_a?(Prism::SymbolNode) || node.is_a?(Prism::StringNode) || node.is_a?(Prism::InterpolatedStringNode)
        end

        def hash_like?(node)
          node.is_a?(Prism::HashNode) || node.is_a?(Prism::KeywordHashNode)
        end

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
