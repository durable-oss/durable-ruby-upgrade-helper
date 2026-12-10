# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActiveRecord
      # Rails 5.2 deprecated raw SQL in +order+, +reorder+, +pluck+ and +pick+
      # unless it is wrapped in +Arel.sql+, and 6.1 raises
      # ActiveRecord::UnknownAttributeReference for it. Plain column names,
      # +table.column+, +ASC+/+DESC+/+NULLS FIRST+, and one-argument function
      # calls are still accepted; the patterns below are the union of what
      # Rails 6.1's PostgreSQL, MySQL and SQLite adapters accept.
      #
      # A string literal is wrapped in +Arel.sql(...)+, which is what 6.0 did
      # with it. An interpolated string is only reported: it may carry request
      # input, so it has to be checked before it is marked as safe SQL.
      class UnsafeRawSql < Rule
        deprecated "5.2", changelog: "activerecord: Deprecate raw SQL in Relation methods unless wrapped in Arel.sql " \
                                     "(Dangerous query method warning)"
        removed "6.1", changelog: "activerecord: Remove deprecated support for using unsafe raw SQL in " \
                                  "ActiveRecord::Relation methods"
        summary "Wrap raw SQL in order/reorder/pluck/pick with Arel.sql; Rails 6.1 raises for it."
        autocorrect :safe

        IDENT = /(?:\w+|"\w+"|`\w+`)/
        COLUMN = /(?:#{IDENT}\.)?#{IDENT}(?:::\w+)?/
        TERM = /(?:#{COLUMN}|\w+\((?:|#{COLUMN})\)(?:::\w+)?)/
        PLAIN_ITEM = /#{TERM}(?:(?:\s+AS)?\s+#{IDENT})?/i
        ORDER_ITEM = /#{TERM}(?:\s+ASC|\s+DESC)?(?:\s+NULLS\s+(?:FIRST|LAST))?/i
        # Rails 6.1's column_name_matcher and column_name_with_order_matcher.
        MATCHERS = {
          plain: /\A#{PLAIN_ITEM}(?:\s*,\s*#{PLAIN_ITEM})*\z/i,
          order: /\A#{ORDER_ITEM}(?:\s*,\s*#{ORDER_ITEM})*\z/i
        }.freeze
        METHODS = { order: :order, reorder: :order, pluck: :plain, pick: :plain }.freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          kind = METHODS[node.name]
          return unless kind

          strings(arguments(node)).each { |arg| check(node, arg, MATCHERS.fetch(kind)) }
        end

        private

        def strings(args)
          args.flat_map { |arg| arg.is_a?(Prism::ArrayNode) ? arg.elements : [arg] }
              .select { |arg| arg.is_a?(Prism::StringNode) || arg.is_a?(Prism::InterpolatedStringNode) }
        end

        def check(node, arg, matcher)
          if arg.is_a?(Prism::StringNode)
            return if matcher.match?(arg.unescaped.strip)

            add_offense(arg, message: "`#{node.name}(#{arg.slice})` raises UnknownAttributeReference from Rails 6.1; " \
                                      "wrap it in `Arel.sql`.") do |c|
              c.replace(arg, "Arel.sql(#{arg.slice})")
            end
          else
            add_offense(arg, message: "From Rails 6.1, `#{node.name}` raises UnknownAttributeReference unless " \
                                      "`#{arg.slice}` evaluates to plain column names; if it is SQL, check that no " \
                                      "request input reaches it, then wrap it in `Arel.sql`.")
          end
        end
      end
    end
  end
end
