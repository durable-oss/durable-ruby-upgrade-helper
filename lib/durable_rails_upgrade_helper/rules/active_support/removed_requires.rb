# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveSupport
      # +require+ of framework files that no longer exist; these fail at boot.
      class RemovedRequires < Rule
        versions_per_offense true
        deprecated "5.0"
        summary "Remove requires of framework files that Rails deleted."
        autocorrect :safe
        changelog(
          "5.0 activesupport: Remove deprecated active_support/core_ext/big_decimal/yaml_conversions file",
          "5.1 activesupport: Remove deprecated file active_support/core_ext/time/marshal.rb",
          "5.1 activesupport: Remove deprecated file active_support/core_ext/struct.rb",
          "5.1 activesupport: Remove deprecated file active_support/core_ext/module/method_transplanting.rb",
          "5.1 activesupport: Remove deprecated file active_support/core_ext/kernel/debugger.rb",
          "5.1 railties: Remove deprecated file rails/rack/debugger",
          "6.0 activesupport: Requiring active_support/core_ext/range/include_range is now deprecated; use compare_range",
          "6.1 activesupport: Remove deprecated file active_support/core_ext/range/include_range",
          "6.1 activesupport: Remove deprecated file active_support/core_ext/hash/transform_values",
          "6.1 activesupport: Remove deprecated file active_support/core_ext/hash/compact",
          "6.1 activesupport: Remove deprecated file active_support/core_ext/array/prepend_and_append",
          "6.1 activesupport: Remove deprecated file active_support/core_ext/numeric/inquiry",
          "6.1 activesupport: Remove deprecated file active_support/core_ext/module/reachable",
          "8.0 railties: Remove deprecated file rails/console/helpers",
          "8.0 railties: Remove deprecated file rails/console/app"
        )

        # path => [replacement path or nil to delete, deprecated in, removed in]
        FILES = {
          "active_support/core_ext/big_decimal/yaml_conversions" => [nil, "5.0", "5.0"],
          "active_support/core_ext/time/marshal" => [nil, "5.0", "5.1"],
          "active_support/core_ext/struct" => [nil, "5.0", "5.1"],
          "active_support/core_ext/module/method_transplanting" => [nil, "5.0", "5.1"],
          "active_support/core_ext/kernel/debugger" => [nil, "5.0", "5.1"],
          "rails/rack/debugger" => [nil, "5.0", "5.1"],
          "active_support/core_ext/range/include_range" => ["active_support/core_ext/range/compare_range", "6.0", "6.1"],
          "active_support/core_ext/hash/transform_values" => [nil, "6.0", "6.1"],
          "active_support/core_ext/hash/compact" => [nil, "6.0", "6.1"],
          "active_support/core_ext/array/prepend_and_append" => [nil, "6.0", "6.1"],
          "active_support/core_ext/numeric/inquiry" => [nil, "6.0", "6.1"],
          "active_support/core_ext/module/reachable" => [nil, "6.0", "6.1"],
          "rails/console/helpers" => [nil, "8.0", "8.0"],
          "rails/console/app" => [nil, "8.0", "8.0"]
        }.freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :require && node.receiver.nil?

          arg = arguments(node).first
          return unless arguments(node).size == 1 && arg.is_a?(Prism::StringNode)

          path = arg.unescaped.delete_suffix(".rb")
          replacement, deprecated, removed = FILES[path]
          return unless deprecated

          versions = { deprecated_in: deprecated, removed_in: removed }
          if replacement
            add_offense(node, message: "`#{path}` was removed in Rails #{removed}; require `#{replacement}`.",
                              **versions) do |c|
              c.replace(arg.content_loc, replacement)
            end
          else
            add_offense(node, message: "`#{path}` was removed in Rails #{removed}; Ruby or Rails now provides " \
                                       "it, so delete the require.", **versions) do |c|
              c.remove_lines(node)
            end
          end
        end
      end
    end
  end
end
