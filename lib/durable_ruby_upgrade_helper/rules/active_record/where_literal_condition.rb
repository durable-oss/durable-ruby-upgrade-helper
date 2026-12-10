# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActiveRecord
      # +where(1)+, +where(true)+, +where(1.5)+ and +where(:flag)+: conditions
      # that are not a String, Array or Hash. Rails 3.0 to 4.1 put them into
      # the SQL as they were (+WHERE (1)+), which SQLite and MySQL accept.
      # Rails 4.2 raises for floats, true, symbols, dates and times; Rails 5.0
      # raises +ArgumentError: Unsupported argument type+ for integers too.
      # There was no deprecation warning before either.
      #
      # Measured on every Rails runtime from 3.0 to 8.1 by the ruby-upgrade-suite
      # Rails probes (tools/rails_probes/10_where_arguments.rb).
      class WhereLiteralCondition < Rule
        deprecated "5.0"
        removed "5.0"
        changelog "4.2 activerecord: Arel visitors raise for unsupported condition types (no CHANGELOG entry)",
                  "5.0 activerecord: WhereClauseFactory raises ArgumentError for unsupported argument types " \
                  "(no CHANGELOG entry)"
        summary "Replace `where(1)` and other literal conditions; Rails 5.0 raises ArgumentError for them."
        autocorrect :safe

        # Constants that hold a nonzero Float, treated like a float literal.
        NUMERIC_CONSTANTS = %w[Math::PI Math::E].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          if node.name == :where && node.block.nil?
            check(node, node, negated: false)
          elsif node.name == :not && node.block.nil? && where_chain?(node.receiver)
            check(node, node.receiver, negated: true)
          end
        end

        private

        def where_chain?(receiver)
          receiver.is_a?(Prism::CallNode) && receiver.name == :where && receiver.arguments.nil? && receiver.block.nil?
        end

        # +call+ is the where (or where.not) call; +where+ the where call the
        # replacement starts from.
        def check(call, where, negated:)
          args = arguments(call)
          return unless args.size == 1

          arg = args.first
          name = negated ? "where.not" : "where"
          case arg
          when Prism::IntegerNode, Prism::FloatNode then numeric(call, where, arg, arg.value, name, negated)
          when Prism::ConstantPathNode
            numeric(call, where, arg, 1, name, negated) if NUMERIC_CONSTANTS.include?(constant_name(arg))
          when Prism::TrueNode then report_true(call, name, negated)
          when Prism::SymbolNode then report_symbol(call, arg, name)
          end
        end

        def numeric(call, where, arg, value, name, negated)
          float = !arg.is_a?(Prism::IntegerNode)
          matches_all = value.zero? == negated
          replacement = matches_all ? "all" : "none"
          sql = negated ? "WHERE (NOT (#{arg.slice}))" : "WHERE (#{arg.slice})"
          matched = matches_all ? "every row" : "nothing"
          version = float ? "4.2" : "5.0"
          message = "`#{name}(#{arg.slice})` was `#{sql}`, which matched #{matched} on SQLite and MySQL and " \
                    "failed on PostgreSQL. Rails #{version} raises for it; use `#{replacement}`."
          add_offense(call, message: message, deprecated_in: version, removed_in: version) do |c|
            c.replace(where.message_loc.start_offset...call.location.end_offset, replacement)
          end
        end

        def report_true(call, name, negated)
          sql = negated ? "WHERE (NOT ('t'))" : "WHERE ('t')"
          matched = negated ? "every row on SQLite and MySQL" : "nothing on SQLite and MySQL, every row on PostgreSQL"
          add_offense(call, removed_in: "4.2", deprecated_in: "4.2",
                            message: "`#{name}(true)` was `#{sql}` on Rails 3.0 to 4.1, which matched #{matched}. " \
                                     "Rails 4.2 raises for it. Use `all` or `none`, whichever the code meant.")
        end

        def report_symbol(call, arg, name)
          column = arg.unescaped
          add_offense(call, removed_in: "4.2", deprecated_in: "4.2",
                            message: "`#{name}(#{arg.slice})` quoted the symbol as the string '#{column}', not a " \
                                     "column, so it matched nothing; Rails 4.2 raises for it. If a boolean column " \
                                     "was meant, write `#{name}(#{column}: true)`.")
        end
      end
    end
  end
end
