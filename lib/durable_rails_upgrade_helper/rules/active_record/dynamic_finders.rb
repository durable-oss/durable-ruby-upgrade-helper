# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveRecord
      # Dynamic finders other than find_by_* were removed in Rails 4.1.
      class DynamicFinders < Rule
        deprecated "4.0", changelog: "activerecord: Deprecated most of the 'dynamic finder' methods. All dynamic methods except for find_by_... and find_by_...! are deprecated"
        removed "4.1"
        summary "Replace removed dynamic finders (find_all_by_*, scoped_by_*, find_or_create_by_*, ...)."
        autocorrect :safe

        PATTERN = /\A(?<kind>find_all_by|find_last_by|scoped_by|find_or_create_by|find_or_initialize_by)_(?<attrs>\w+?)(?<bang>!)?\z/
        TEMPLATES = {
          "find_all_by" => "where(%s)",
          "find_last_by" => "where(%s).last",
          "scoped_by" => "where(%s)",
          "find_or_create_by" => "find_or_create_by%<bang>s(%s)",
          "find_or_initialize_by" => "find_or_initialize_by(%s)"
        }.freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          match = PATTERN.match(node.name.to_s)
          return unless match && node.message_loc
          return if match[:bang] && match[:kind] != "find_or_create_by"

          attrs = match[:attrs].split("_and_")
          args = arguments(node)
          simple = args.size == attrs.size && node.block.nil? &&
                   args.none? { |a| a.is_a?(Prism::KeywordHashNode) || a.is_a?(Prism::SplatNode) }

          add_offense(node.message_loc, message: "`#{node.name}` was removed in Rails 4.1.") do |c|
            next unless simple

            conditions = attrs.zip(args).map { |attr, arg| "#{attr}: #{arg.slice}" }.join(", ")
            template = TEMPLATES.fetch(match[:kind]).sub("%<bang>s", match[:bang].to_s)
            c.replace(message_through_arguments(node), format(template, conditions))
          end
        end
      end
    end
  end
end
