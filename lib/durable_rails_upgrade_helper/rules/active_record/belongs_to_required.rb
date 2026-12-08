# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveRecord
      # belongs_to is required by default since Rails 5.0; +required:+ gave way to +optional:+.
      class BelongsToRequired < Rule
        deprecated "5.0"
        summary "belongs_to is required by default; use `optional: true` instead of `required: false`."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :belongs_to && node.receiver.nil?

          hash = keyword_hash(node)
          pair = find_pair(hash, "required")
          return unless pair

          case pair.value
          when Prism::FalseNode
            add_offense(pair, message: "Use `optional: true` instead of `required: false` (Rails 5.0+).") do |c|
              c.replace(pair, "optional: true")
            end
          when Prism::TrueNode
            add_offense(pair, message: "`required: true` is the default since Rails 5.0; remove it.") do |c|
              remove_list_element(c, [*positional_arguments(node), *hash.elements], pair)
            end
          else
            add_offense(pair, message: "Replace `required:` with `optional:` (inverted) for Rails 5.0+.")
          end
        end
      end
    end
  end
end
