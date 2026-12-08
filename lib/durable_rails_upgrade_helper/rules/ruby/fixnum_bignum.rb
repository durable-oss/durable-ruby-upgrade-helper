# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module Ruby
      # Fixnum and Bignum were removed in Ruby 3.2.
      class FixnumBignum < Rule
        deprecated "8.0"
        removed "8.0"
        summary "Use Integer instead of Fixnum/Bignum."
        autocorrect :safe

        # @param node [Prism::ConstantReadNode]
        # @return [void]
        def on_constant_read(node)
          return unless %i[Fixnum Bignum].include?(node.name)

          add_offense(node, message: "`#{node.name}` was removed in Ruby 3.2 (Rails 8.0 requires 3.2); " \
                                     "use `Integer`.") do |c|
            c.replace(node, "Integer")
          end
        end
      end
    end
  end
end
