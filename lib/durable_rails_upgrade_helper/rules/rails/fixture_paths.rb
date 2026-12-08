# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module Rails
      # fixture_path was deprecated in Rails 7.1 and removed in 7.2.
      class FixturePaths < Rule
        deprecated "7.1", changelog: "activerecord: Introduce TestFixtures#fixture_paths"
        removed "7.2", changelog: "activerecord: Remove deprecated TestFixtures.fixture_path"
        summary "Use fixture_paths (an array) instead of fixture_path."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :fixture_path= && arguments(node).size == 1

          value = arguments(node).first
          add_offense(node, message: "`fixture_path=` was removed in Rails 7.2; use `fixture_paths = [...]`.") do |c|
            c.replace(node.message_loc, "fixture_paths")
            c.replace(value, "[#{value.slice}]") unless value.is_a?(Prism::ArrayNode)
          end
        end
      end
    end
  end
end
