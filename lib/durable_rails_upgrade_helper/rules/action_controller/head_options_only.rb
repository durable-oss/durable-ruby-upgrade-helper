# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActionController
      # +head+ with only an options hash was deprecated in Rails 5.0.
      class HeadOptionsOnly < Rule
        deprecated "5.0", changelog: "actionpack: Deprecate passing first parameter as Hash and default status code for head method"
        summary "Pass the status to head as its first argument."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :head && node.receiver.nil?

          args = arguments(node)
          return unless args.size == 1 && args.first.is_a?(Prism::KeywordHashNode)

          hash = args.first
          status = find_pair(hash, "status")
          add_offense(node, message: "`head` with only options was deprecated in Rails 5.0; pass the status first.") do |c|
            rest = hash.elements - [status]
            c.replace(hash, [status ? status.value.slice : ":ok", *rest.map(&:slice)].join(", "))
          end
        end
      end
    end
  end
end
