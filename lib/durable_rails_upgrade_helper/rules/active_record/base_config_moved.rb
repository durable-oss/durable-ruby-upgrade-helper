# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveRecord
      # ActiveRecord::Base-level settings that moved to ActiveRecord in Rails 7.0.
      class BaseConfigMoved < Rule
        deprecated "7.0"
        summary "Settings such as default_timezone moved from ActiveRecord::Base to ActiveRecord."
        autocorrect :safe

        SETTINGS = %w[
          default_timezone schema_format error_on_ignored_order timestamped_migrations
          dump_schema_after_migration dump_schemas verbose_query_logs maintain_test_schema
          reading_role writing_role
        ].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless SETTINGS.include?(node.name.to_s.delete_suffix("="))
          return unless constant_name(node.receiver) == "ActiveRecord::Base"

          add_offense(node, message: "`ActiveRecord::Base.#{node.name.to_s.delete_suffix("=")}` moved to " \
                                     "`ActiveRecord.#{node.name.to_s.delete_suffix("=")}` in Rails 7.0.") do |c|
            c.replace(node.receiver, node.receiver.slice.start_with?("::") ? "::ActiveRecord" : "ActiveRecord")
          end
        end
      end
    end
  end
end
