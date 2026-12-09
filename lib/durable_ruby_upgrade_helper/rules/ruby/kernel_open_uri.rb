# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Ruby
      # open-uri stopped overriding Kernel#open in Ruby 3.0.
      class KernelOpenUri < Rule
        subject "ruby"
        deprecated "2.7", changelog: "NEWS: open-uri: Warn open-uri's \"open\" method at Kernel"
        removed "3.0", changelog: "NEWS: Requiring 'open-uri' no longer redefines Kernel#open"
        summary "Use URI.open to open URLs."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :open && node.receiver.nil?

          url = arguments(node).first
          return unless url.is_a?(Prism::StringNode) || url.is_a?(Prism::InterpolatedStringNode)
          return unless url.slice.match?(%r{\A["']https?://})

          add_offense(node.message_loc, message: "`open(url)` stopped fetching URLs in Ruby 3.0; use `URI.open`.") do |c|
            c.replace(node.message_loc, "URI.open")
          end
        end
      end
    end
  end
end
