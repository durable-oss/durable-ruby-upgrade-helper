# frozen_string_literal: true

require_relative "../support/method_renames"

module DurableRubyUpgradeHelper
  module Rules
    module ActiveRecord
      # Active Record methods that were renamed or moved.
      class RenamedMethods < Support::MethodRenames
        summary "Use the current names of renamed Active Record methods."
        changelog(
          "4.0 activerecord: Model.scoped is deprecated in favour of Model.all",
          "4.0 activerecord: Rename Relation#uniq to Relation#distinct",
          "4.1 activerecord: Removed deprecated method scoped",
          "5.0 activerecord: Deprecate Relation#uniq use Relation#distinct instead",
          "5.1 activerecord: Remove deprecated #uniq, #uniq!, and #uniq_value",
          "5.2 activerecord: Deprecate set_state method in TransactionState",
          "5.2 activerecord: Deprecate insert_fixtures; use insert_fixtures_set (no CHANGELOG entry)",
          "5.2 activerecord: Deprecate SQLite3Adapter#valid_alter_table_type? (no CHANGELOG entry)",
          "5.2 activerecord: Deprecate ActiveRecord::Migrator.migrations_path= (no CHANGELOG entry)",
          "5.2 activerecord: Deprecate expand_hash_conditions_for_aggregates without replacement",
          "6.0 activerecord: Deprecate methods in ActiveRecord::ConnectionAdapters::DatabaseLimits " \
          "(no CHANGELOG entry)",
          "6.0 activerecord: Remove deprecated #set_state from the transaction object",
          "6.0 activerecord: Remove deprecated #insert_fixtures from the database adapters",
          "6.0 activerecord: Remove deprecated ActiveRecord::ConnectionAdapters::SQLite3Adapter#valid_alter_table_type?",
          "6.0 activerecord: Remove deprecated ActiveRecord::Migrator.migrations_path=",
          "6.0 activerecord: Remove deprecated expand_hash_conditions_for_aggregates",
          "6.1 activerecord: The connection_config method has been deprecated, please use connection_db_config instead",
          "6.1 activerecord: Remove deprecated methods from ActiveRecord::ConnectionAdapters::DatabaseLimits",
          "6.0 activerecord: Deprecate AbstractAdapter#supports_multi_insert? (no CHANGELOG entry)",
          "6.1 activerecord: Remove deprecated ActiveRecord::ConnectionAdapters::AbstractAdapter#supports_multi_insert?",
          "6.0 activerecord: Deprecate AbstractAdapter#supports_foreign_keys_in_create? (no CHANGELOG entry)",
          "6.1 activerecord: Remove deprecated AbstractAdapter#supports_foreign_keys_in_create?",
          "6.0 activerecord: Deprecate PostgreSQLAdapter#supports_ranges? (no CHANGELOG entry)",
          "6.1 activerecord: Remove deprecated ActiveRecord::ConnectionAdapters::PostgreSQLAdapter#supports_ranges?",
          "6.0 activerecord: Deprecate passing migrations_paths to assume_migrated_upto_version (no CHANGELOG entry)",
          "6.1 activerecord: Remove deprecated migrations_path argument in assume_migrated_upto_version",
          "6.0 activerecord: Deprecate ActiveRecord::Result#to_hash in favor of ActiveRecord::Result#to_a",
          "6.1 activerecord: Remove deprecated ActiveRecord::Result#to_hash method",
          "6.1 activerecord: Deprecate map! and collect! on ActiveRecord::Result",
          "6.1 activerecord: Deprecate in_clause_length and allowed_index_name_length in DatabaseLimits",
          "6.1 activerecord: Deprecate spec_name in favor of name on database configurations",
          "7.0 activerecord: Remove deprecated ActiveRecord::Base.connection_config",
          "7.0 activerecord: Remove deprecated ActiveRecord::Result#map! and ActiveRecord::Result#collect!",
          "7.0 activerecord: Remove deprecated ActiveRecord::Connection#in_clause_length and allowed_index_name_length",
          "7.0 activerecord: Remove deprecated DatabaseConfig#spec_name and the :spec_name option of configs_for",
          "7.1 activerecord: Calling Base.clear_all_connections!, ... is deprecated. Please call these methods on the connection handler directly",
          "7.1 activerecord: Deprecate check_pending! in favor of check_all_pending!",
          "7.2 activerecord: Remove deprecated ActiveRecord::Base.clear_active_connections!",
          "7.2 activerecord: Remove deprecated ActiveRecord::Migration.check_pending! method"
        )

        rename :scoped, "all", receiver: :model, args: 0, deprecated: "4.0", removed: "4.1"
        # Since 5.1 relation.uniq loads the records and dedupes them in Ruby, so
        # the code still runs; distinct moves that into SQL, which can change
        # counts and selected columns.
        UNIQ_HINT = "use `distinct` (since 5.1 `uniq` loads every record and dedupes in Ruby; " \
                    "`distinct` does it in SQL, so check counts and selects)"
        rename :uniq, "distinct", receiver: :relation, deprecated: "5.0", removed: "5.1", fix: :unsafe, hint: UNIQ_HINT
        rename :uniq!, "distinct!", receiver: :relation, deprecated: "5.0", removed: "5.1", fix: :unsafe,
                                    hint: UNIQ_HINT
        # The hash is frozen and its keys are symbols; code that mutates it breaks.
        rename :connection_config, "connection_db_config.configuration_hash", receiver: :model, args: 0,
                                                                              deprecated: "6.1", removed: "7.0", fix: :unsafe
        # TransactionState#set_state(:rolledback / :committed / nil); other
        # arguments are left alone, since state machines define set_state too.
        TRANSACTION_STATES = { "rolledback" => "rollback!", "committed" => "commit!", nil => "nullify!" }.freeze
        TRANSACTION_STATE = lambda do |node|
          arg = node.arguments&.arguments&.first
          (arg.is_a?(Prism::SymbolNode) && TRANSACTION_STATES.key?(arg.unescaped)) || arg.is_a?(Prism::NilNode)
        end
        # state.set_state(:committed) => state.commit!
        # @param node [Prism::CallNode]
        # @return [String]
        def self.transaction_state(node)
          arg = node.arguments.arguments.first
          method = TRANSACTION_STATES[arg.is_a?(Prism::NilNode) ? nil : arg.unescaped]
          node.receiver ? "#{node.receiver.slice}#{node.call_operator_loc.slice}#{method}" : method
        end
        rename :set_state, ->(node) { transaction_state(node) }, receiver: :any, args: 1, match: TRANSACTION_STATE,
                                                                 deprecated: "5.2", removed: "6.0"
        rename :insert_fixtures, receiver: :any, args: 2, deprecated: "5.2", removed: "6.0",
                                 hint: "use `insert_fixtures_set({ table_name => rows })`, which also wraps the " \
                                       "inserts in a transaction with referential integrity disabled"
        rename :valid_alter_table_type?, receiver: :any, deprecated: "5.2", removed: "6.0",
                                         hint: "there is no public replacement; Rails rebuilds the table itself " \
                                               "when SQLite cannot ALTER a column type"
        rename :migrations_path=, ->(node) { "#{node.receiver.slice}.migrations_paths = [#{node.arguments.arguments.first.slice}]" },
               receiver: "ActiveRecord::Migrator", args: 1, deprecated: "5.2", removed: "6.0"
        rename :expand_hash_conditions_for_aggregates, receiver: :any, args: 1, deprecated: "5.2", removed: "6.0",
                                                       hint: "it has no replacement; `where` expands `composed_of` " \
                                                             "attributes itself"
        # A call with an explicit receiver (a connection), never a bare name.
        EXPLICIT = ->(receiver) { !receiver.nil? }
        %i[column_name_length table_name_length].each do |name|
          rename name, "max_identifier_length", receiver: EXPLICIT, args: 0, deprecated: "6.0", removed: "6.1"
        end
        # The rest were constants in AbstractAdapter, never overridden.
        { columns_per_table: 1024, indexes_per_table: 16, columns_per_multicolumn_index: 16,
          sql_query_length: 1_048_575, joins_per_query: 256 }.each do |name, value|
          rename name, receiver: EXPLICIT, args: 0, deprecated: "6.0", removed: "6.1",
                       hint: "it has no replacement and always returned #{value}"
        end
        # Every adapter supported it; the method always returned true.
        rename :supports_multi_insert?, ->(_node) { "true" }, receiver: EXPLICIT, args: 0, deprecated: "6.0", removed: "6.1",
                                                              fix: :safe, hint: "it always returned true; use `true` or drop the check"
        rename :supports_foreign_keys_in_create?, "supports_foreign_keys?", receiver: EXPLICIT, args: 0,
                                                                            deprecated: "6.0", removed: "6.1"
        # PostgreSQL only, and always true there.
        rename :supports_ranges?, ->(_node) { "true" }, receiver: EXPLICIT, args: 0, deprecated: "6.0", removed: "6.1",
                                                        hint: "it always returned true on PostgreSQL; use `true` or drop the check"
        # assume_migrated_upto_version(v, paths) => assume_migrated_upto_version(v); 6.0 ignored paths.
        # @param node [Prism::CallNode]
        # @return [String]
        def self.drop_migrations_paths(node)
          receiver = node.receiver ? "#{node.receiver.slice}#{node.call_operator_loc.slice}" : ""
          "#{receiver}assume_migrated_upto_version(#{node.arguments.arguments.first.slice})"
        end
        rename :assume_migrated_upto_version, ->(node) { drop_migrations_paths(node) }, receiver: :any, args: 2,
                                                                                        deprecated: "6.0", removed: "6.1",
                                                                                        hint: "drop the migrations_paths argument"
        # connection.select_all(...) / exec_query(...), which return an ActiveRecord::Result.
        RESULT = ->(receiver) { receiver.is_a?(Prism::CallNode) && %i[select_all exec_query].include?(receiver.name) }
        rename :to_hash, "to_a", receiver: RESULT, args: 0, deprecated: "6.0", removed: "6.1"
        # Result#map!/collect! were aliases of map and never mutated.
        { map!: "map", collect!: "collect" }.each do |name, to|
          rename name, to, receiver: RESULT, deprecated: "6.1", removed: "7.0"
        end
        rename :allowed_index_name_length, "index_name_length", receiver: EXPLICIT, args: 0, deprecated: "6.1", removed: "7.0"
        rename :in_clause_length, receiver: EXPLICIT, args: 0, deprecated: "6.1", removed: "7.0",
                                  hint: "it has no replacement; Rails' adapters returned nil (no limit), and Rails no " \
                                        "longer splits IN lists itself"
        rename :spec_name, "name", receiver: EXPLICIT, args: 0, deprecated: "6.1", removed: "7.0"
        # configs_for(spec_name: "primary") => configs_for(name: "primary")
        SPEC_NAME_KEY = lambda do |node|
          node.arguments&.arguments&.any? do |arg|
            arg.is_a?(Prism::KeywordHashNode) && arg.elements.any? { |e| e.respond_to?(:key) && e.key.is_a?(Prism::SymbolNode) && e.key.unescaped == "spec_name" }
          end
        end
        rename :configs_for, ->(node) { node.slice.sub(/\bspec_name:/, "name:") }, receiver: :any, match: SPEC_NAME_KEY,
                                                                                   deprecated: "6.1", removed: "7.0",
                                                                                   hint: "use `name:` instead of `spec_name:`"
        %i[clear_active_connections! clear_reloadable_connections! clear_all_connections! flush_idle_connections!].each do |name|
          rename name, "connection_handler.#{name}", receiver: "ActiveRecord::Base", deprecated: "7.1", removed: "7.2"
        end
        # check_all_pending! checks every database, not just the current one.
        rename :check_pending!, "check_all_pending!", receiver: "ActiveRecord::Migration", args: 0,
                                                      deprecated: "7.1", removed: "7.2"
      end
    end
  end
end
