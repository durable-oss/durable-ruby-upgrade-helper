# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Ruby
      # SortedSet left the set library in Ruby 3.0; it lives on in the
      # sorted_set gem. From 3.0 to 3.4 the constant autoloads the gem if it
      # is installed; from 4.0 the code must also require "sorted_set".
      class SortedSet < Rule
        subject "ruby"
        deprecated "3.0"
        removed "3.0", changelog: "NEWS: SortedSet has been removed for dependency and performance reasons"
        summary "SortedSet needs the sorted_set gem since Ruby 3.0."

        # @param node [Prism::ConstantReadNode]
        # @return [void]
        def on_constant_read(node)
          check(node) if node.name == :SortedSet
        end

        # @param node [Prism::ConstantPathNode]
        # @return [void]
        def on_constant_path(node)
          check(node) if node.parent.nil? && node.name == :SortedSet
        end

        private

        def check(node)
          if locked_gem?("sorted_set")
            return if requires_sorted_set?

            add_offense(node, message: "From Ruby 4.0 `SortedSet` is no longer autoloaded; add " \
                                       "`require \"sorted_set\"`.", deprecated_in: "4.0", removed_in: "4.0")
          else
            add_offense(node, message: "`SortedSet` was removed from Ruby 3.0; add the `sorted_set` gem to the " \
                                       "Gemfile and `require \"sorted_set\"`, or use a `Set` and sort when reading.")
          end
        end

        def requires_sorted_set?
          file.source.match?(/\brequire\s*\(?\s*["']sorted_set["']/)
        end
      end
    end
  end
end
