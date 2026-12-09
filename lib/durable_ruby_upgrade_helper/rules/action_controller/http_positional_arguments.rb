# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActionController
      # Positional arguments to controller and integration test request helpers
      # were deprecated in Rails 5.0 and removed in 5.1. Functional tests take
      # (action, params, session); integration tests take (path, params,
      # headers), so the third argument becomes +session:+ or +headers:+.
      class HttpPositionalArguments < Rule
        deprecated "5.0"
        removed "5.1", changelog: "actionpack: Remove deprecated support to non-keyword arguments in ActionDispatch::IntegrationTest#process, #get, #post, ..."
        summary "Pass request parameters to test helpers as `params:`."
        autocorrect :safe
        files "**/test/**/*.rb", "**/spec/**/*.rb"

        VERBS = %i[get post put patch delete head].freeze
        NEW_STYLE_KEYS = %w[params session flash headers env body xhr as format].freeze
        INTEGRATION_DIRS = %r{(\A|/)(test/integration|spec/(requests|integration|features))/}
        INTEGRATION_BASES = %w[ActionDispatch::IntegrationTest ActionController::IntegrationTest].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless request_helper?(node)

          path, params, third = arguments(node)
          integration = integration_test?(path)
          return unless positional_form?(path, params, third, integration)
          return if third.nil? && keyword_style?(params)

          third_key = integration ? "headers" : "session"
          add_offense(node, message: message(params, third, third_key)) do |c|
            params.is_a?(Prism::NilNode) ? remove_list_element(c, arguments(node), params) : wrap(c, params, "params")
            wrap(c, third, third_key) if third
          end
        end

        private

        def message(params, third, third_key)
          keys = [("`params:`" unless params.is_a?(Prism::NilNode)), ("`#{third_key}:`" if third)].compact
          "Positional request arguments were removed in Rails 5.1; use #{keys.join(" and ")}."
        end

        # +get :show, ...+ with two or three arguments and no receiver or block.
        def request_helper?(node)
          VERBS.include?(node.name) && node.receiver.nil? && node.block.nil? &&
            arguments(node).size.between?(2, 3)
        end

        # A path, a params hash (or nil), and optionally a session or headers hash.
        def positional_form?(path, params, third, integration)
          return false unless path_like?(path, integration)
          return false unless hash_like?(params) || (params.is_a?(Prism::NilNode) && third)

          third.nil? || hash_like?(third)
        end

        # An integration test: by its directory, its class, or a "/path" argument.
        def integration_test?(path)
          return true if file.relative_path.to_s.match?(INTEGRATION_DIRS)
          return true if path.is_a?(Prism::StringNode) && path.unescaped.start_with?("/", "http")

          @integration_class = integration_class? if @integration_class.nil?
          @integration_class
        end

        def integration_class?(node = file.ast)
          return true if node.is_a?(Prism::ClassNode) && INTEGRATION_BASES.include?(constant_name(node.superclass))

          node.compact_child_nodes.any? { |child| integration_class?(child) }
        end

        # +get :show, params: { id: 1 }+ already uses the keyword form: its
        # hash holds only new-style keys, or (unbraced) any of them but format.
        def keyword_style?(params)
          keys = pairs(params).map { |p| key_name(p) }
          return true if keys.any? && (keys - NEW_STYLE_KEYS).empty?

          params.is_a?(Prism::KeywordHashNode) && keys.intersect?(NEW_STYLE_KEYS - ["format"])
        end

        # Functional tests name an action; integration tests take any path
        # expression (+posts_path+, +"/posts/#{id}"+).
        def path_like?(node, integration)
          return !hash_like?(node) && !node.is_a?(Prism::NilNode) if integration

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
