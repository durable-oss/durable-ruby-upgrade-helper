# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActiveRecord
      # ActiveRecord::Base-level settings that moved to ActiveRecord in Rails
      # 7.0; 7.1 removed the deprecated ActiveRecord::Base accessors. Settings
      # that Rails later removed outright (legacy_connection_handling, ...)
      # are left to Rails/RemovedConfiguration.
      class BaseConfigMoved < Rule
        deprecated "7.0", changelog: "activerecord: Define deprecated delegators for the cattr that were moved " \
                                     "out of AR::Base (commit c3f43075a3)"
        removed "7.1", changelog: "activerecord: Remove deprecated ActiveRecord::Base config accessors"
        summary "Settings such as default_timezone moved from ActiveRecord::Base to ActiveRecord."
        autocorrect :safe

        SETTINGS = %w[
          default_timezone schema_format error_on_ignored_order timestamped_migrations
          dump_schema_after_migration dump_schemas verbose_query_logs maintain_test_schema
          reading_role writing_role index_nested_attribute_errors queues application_record_class
          action_on_strict_loading_violation
        ].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          name = node.name.to_s.delete_suffix("=")
          return unless SETTINGS.include?(name)
          return unless constant_name(node.receiver) == "ActiveRecord::Base"

          add_offense(node, message: "`ActiveRecord::Base.#{name}` moved to `ActiveRecord.#{name}` in Rails 7.0; " \
                                     "the old accessor was removed in 7.1.") do |c|
            c.replace(node.receiver, node.receiver.slice.start_with?("::") ? "::ActiveRecord" : "ActiveRecord")
          end
        end
      end
    end
  end
end
