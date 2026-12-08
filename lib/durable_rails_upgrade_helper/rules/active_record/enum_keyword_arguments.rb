# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveRecord
      # Keyword-style +enum status: [...]+ was deprecated in Rails 7.2 and removed in 8.0.
      class EnumKeywordArguments < Rule
        deprecated "7.2", changelog: "activerecord: Deprecate defining an enum with keyword arguments"
        removed "8.0", changelog: "activerecord: Remove deprecated support for defining enum with keyword arguments"
        summary "Define enums with a positional name: `enum :status, {...}`."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :enum && node.receiver.nil? && node.block.nil?

          args = arguments(node)
          return unless args.size == 1 && args.first.is_a?(Prism::KeywordHashNode)

          elements = args.first.elements
          return unless elements.all? { |e| e.is_a?(Prism::AssocNode) && e.key.is_a?(Prism::SymbolNode) }

          options, definitions = elements.partition { |e| key_name(e).start_with?("_") }
          return if definitions.empty?

          add_offense(node, message: "Keyword-style `enum` was removed in Rails 8.0; use `enum :name, values`.") do |c|
            option_text = options.map { |o| "#{key_name(o).delete_prefix("_")}: #{o.value.slice}" }
            indent = " " * node.location.start_column
            calls = definitions.map do |d|
              ["enum :#{key_name(d)}", d.value.slice, *option_text].join(", ")
            end
            c.replace(node, calls.join("\n#{indent}"))
          end
        end
      end
    end
  end
end
