# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Ruby
      # Random::DEFAULT has been the Random class itself since Ruby 3.0, and
      # was removed in 3.2.
      class RandomDefault < Rule
        subject "ruby"
        deprecated "3.0", changelog: "NEWS: Random::DEFAULT is deprecated; use Kernel.rand/Random.rand directly"
        removed "3.2", changelog: "NEWS: Removed constants: Random::DEFAULT"
        summary "Use Random instead of Random::DEFAULT."
        autocorrect :safe

        # @param node [Prism::ConstantPathNode]
        # @return [void]
        def on_constant_path(node)
          return unless constant_name(node) == "Random::DEFAULT"

          add_offense(node, message: "`Random::DEFAULT` was removed in Ruby 3.2; call `Random.rand` " \
                                     "(or `Random.new` for a separate generator).") do |c|
            c.replace(node, node.slice.start_with?("::") ? "::Random" : "Random")
          end
        end
      end
    end
  end
end
