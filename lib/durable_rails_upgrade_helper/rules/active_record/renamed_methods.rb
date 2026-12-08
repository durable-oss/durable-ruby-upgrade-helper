# frozen_string_literal: true

require_relative "../support/method_renames"

module DurableRailsUpgradeHelper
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
          "6.1 activerecord: The connection_config method has been deprecated, please use connection_db_config instead",
          "7.0 activerecord: Remove deprecated ActiveRecord::Base.connection_config",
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
