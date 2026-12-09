# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Ruby
      # The TRUE, FALSE, and NIL constants were obsoleted in Ruby 2.4 and
      # removed in 3.0.
      class BooleanConstants < Rule
        subject "ruby"
        deprecated "2.4", changelog: "NEWS: TRUE / FALSE / NIL: These constants are now obsoleted"
        removed "3.0", changelog: "NEWS: TRUE/FALSE/NIL constants are no longer defined"
        summary "Use true/false/nil instead of TRUE/FALSE/NIL."
        autocorrect :safe

        LITERALS = { TRUE: "true", FALSE: "false", NIL: "nil" }.freeze

        # @param node [Prism::ConstantReadNode]
        # @return [void]
        def on_constant_read(node)
          literal = LITERALS[node.name]
          return unless literal && !defines?(node.name)

          add_offense(node, message: "`#{node.name}` was removed in Ruby 3.0; use `#{literal}`.") do |c|
            c.replace(node, literal)
          end
        end

        private

        # A file that assigns the constant itself is using its own definition.
        def defines?(name)
          file.source.match?(/^\s*#{name}\s*=[^=~]/)
        end
      end
    end
  end
end
