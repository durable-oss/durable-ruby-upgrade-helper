# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Routing
      # Since Rails 6.0, resources/resource raise ArgumentError when the
      # +param:+ option contains a colon, as in <tt>param: "name/:sneaky"</tt>,
      # which used to smuggle extra dynamic segments into member routes.
      class ResourceParamColon < Rule
        deprecated "6.0"
        removed "6.0", changelog: "actionpack: Raise an ArgumentError if a resource custom param contains a colon (:)"
        summary "A resources param: option may not contain a colon; Rails 6.0 raises ArgumentError."
        files "**/config/routes.rb", "**/config/routes/**/*.rb"

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless %i[resources resource].include?(node.name) && node.receiver.nil?

          param = find_pair(keyword_hash(node), "param")&.value
          return unless param && colon?(param)

          add_offense(param, message: "`param: #{param.slice}` contains a colon, which raises ArgumentError from " \
                                      "Rails 6.0; use a plain param name and declare extra segments with " \
                                      "`member` routes or a nested `scope`.")
        end

        private

        def colon?(node)
          case node
          when Prism::StringNode, Prism::SymbolNode then node.unescaped.include?(":")
          when Prism::InterpolatedStringNode, Prism::InterpolatedSymbolNode
            node.parts.any? { |part| part.is_a?(Prism::StringNode) && part.unescaped.include?(":") }
          else false
          end
        end
      end
    end
  end
end
