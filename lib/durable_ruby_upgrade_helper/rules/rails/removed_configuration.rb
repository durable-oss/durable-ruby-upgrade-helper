# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Rails
      # Settings that Rails deprecated and then removed.
      #
      # Deleting a setting is safe once Rails ignores it, or when the app sets
      # it to the value Rails now always uses. Otherwise deleting it changes
      # behavior, so the offense is reported without a fix.
      class RemovedConfiguration < Rule
        versions_per_offense true
        deprecated "4.0"
        changelog(
          "4.1 railties: Remove deprecated config.whiny_nils option",
          "4.1 railties: Removed deprecated threadsafe! from Rails Config",
          "5.0 activerecord: Remove deprecated ActiveRecord::Base.disable_implicit_join_references=",
          "5.1 activerecord: Remove deprecated #raise_in_transactional_callbacks configuration",
          "5.1 actionpack: Deprecate config.action_controller.raise_on_unfiltered_parameters",
          "6.0 railties: Remove deprecated config.secret_token",
          "6.1 actionview: Remove deprecated config.action_view/ActionView::Template finalize_compiled_template_methods",
          "6.1 activestorage: Remove deprecated config.active_storage.queue",
          "6.1 activerecord: Remove deprecated config.active_record.sqlite3.represent_boolean_as_integer",
          "7.0 actionpack: Remove deprecated ActionDispatch::Response.return_only_media_type_on_content_type",
          "7.0 activejob: Remove deprecated :return_false_on_aborted_enqueue option",
          "7.0 activerecord: Remove deprecated ActiveRecord::Base.allow_unsafe_raw_sql",
          "7.0 activesupport: Remove deprecated config.active_support.use_sha1_digests",
          "7.0 actionpack: Deprecate config.action_controller.urlsafe_csrf_tokens",
          "7.0 activejob: Deprecated config.active_job.skip_after_callbacks_if_terminated",
          "7.1 activerecord: Remove ActiveRecord.legacy_connection_handling",
          "7.2 actionpack: Remove deprecated config.action_dispatch.return_only_request_media_type_on_content_type",
          "7.2 actionmailer: Remove deprecated config.action_mailer.preview_path",
          "7.2 activerecord: Remove deprecated config.active_record.suppress_multiple_database_warning",
          "7.2 activestorage: Remove deprecated config.active_storage.replace_on_assign_to_many",
          "7.2 activestorage: Remove deprecated config.active_storage.silence_invalid_content_types_warning",
          "7.2 activesupport: Remove deprecated config.active_support.use_rfc4122_namespaced_uuids",
          "7.2 activesupport: Remove deprecated config.active_support.remove_deprecated_time_with_zone_name",
          "7.2 activesupport: Remove deprecated config.active_support.disable_to_s_conversion",
          "7.2 railties: Remove deprecated Rails.config.enable_dependency_loading",
          "8.0 actionpack: Remove config.action_controller.allow_deprecated_parameters_hash_equality",
          "8.0 activejob: Remove deprecated config.active_job.use_big_decimal_serializer",
          "8.0 activerecord: Remove deprecated config.active_record.commit_transaction_on_non_local_return",
          "8.0 activerecord: Remove deprecated config.active_record.allow_deprecated_singular_associations_name",
          "8.0 activerecord: Remove deprecated config.active_record.warn_on_records_fetched_greater_than",
          "8.0 activerecord: Remove deprecated config.active_record.sqlite3_deprecated_warning",
          "8.0 railties: Remove deprecated config.read_encrypted_secrets",
          "8.1 actionpack: Deprecate config.action_dispatch.ignore_leading_brackets"
        )
        summary "Delete configuration settings that Rails removed."
        autocorrect :safe

        # A removed setting.
        #
        # - +path+: the setting under +config+, e.g. %w[active_record identity_map=]
        # - +removed+: nil while the setting is only deprecated
        # - +delete_when+: :any if deleting the line never changes behavior,
        #   otherwise the literal values (as source) Rails now always behaves as
        # - +hint+: what to do instead, for settings that cannot just be deleted
        # - +receivers+: classes that also expose the setting, e.g. ActiveRecord::Base
        Setting = Struct.new(:path, :deprecated, :removed, :delete_when, :hint, :receivers, keyword_init: true) do
          # @return [String] the setting as written in an app, e.g. "config.whiny_nils"
          def name
            "config.#{path.join(".").delete_suffix("=")}"
          end
        end

        SETTINGS = [
          { path: %w[whiny_nils=], deprecated: "4.0", removed: "4.1" },
          { path: %w[threadsafe!], deprecated: "4.0", removed: "4.1", hint: "set `config.eager_load = true` (and `config.cache_classes = true`) instead" },
          { path: %w[active_record identity_map=], deprecated: "4.0", removed: "4.0" },
          { path: %w[active_record whitelist_attributes=], deprecated: "4.0", removed: "4.0" },
          { path: %w[active_record mass_assignment_sanitizer=], deprecated: "4.0", removed: "4.0" },
          { path: %w[active_record auto_explain_threshold_in_seconds=], deprecated: "4.0", removed: "4.1" },
          { path: %w[action_dispatch best_standards_support=], deprecated: "4.0", removed: "4.0" },
          { path: %w[assets compress=], deprecated: "4.0", removed: "4.0",
            hint: "set `config.assets.js_compressor` / `css_compressor` instead" },
          { path: %w[active_record disable_implicit_join_references=], deprecated: "4.0", removed: "5.0",
            receivers: ["ActiveRecord::Base"] },
          { path: %w[active_record raise_in_transactional_callbacks=], deprecated: "5.0", removed: "5.1",
            receivers: ["ActiveRecord::Base"] },
          { path: %w[action_controller raise_on_unfiltered_parameters=], deprecated: "5.1", removed: nil },
          { path: %w[secret_token=], deprecated: "5.2", removed: "6.0" },
          { path: %w[action_view finalize_compiled_template_methods=], deprecated: "6.0", removed: "6.1", receivers: ["ActionView::Template"] },
          { path: %w[active_storage queue=], deprecated: "6.0", removed: "6.1",
            hint: "use `config.active_storage.queues.analysis` and `config.active_storage.queues.purge`" },
          { path: %w[active_record sqlite3 represent_boolean_as_integer=], deprecated: "6.0", removed: "6.1", delete_when: %w[true],
            hint: "6.1 stores SQLite booleans as 1/0, so first convert 't'/'f' rows (`where(\"col = 't'\").update_all(col: 1)`, 'f' to 0), then delete it" },
          { path: %w[action_dispatch return_only_media_type_on_content_type=], deprecated: "6.1", removed: "7.0",
            delete_when: %w[false], receivers: ["ActionDispatch::Response"] },
          { path: %w[active_job return_false_on_aborted_enqueue=], deprecated: "6.1", removed: "7.0",
            delete_when: %w[true] },
          { path: %w[active_record allow_unsafe_raw_sql=], deprecated: "6.1", removed: "7.0",
            delete_when: %w[:disabled], receivers: ["ActiveRecord::Base"],
            hint: "wrap raw SQL in `Arel.sql(...)` where needed, then delete it" },
          { path: %w[active_support use_sha1_digests=], deprecated: "6.1", removed: "7.0", delete_when: %w[false] },
          { path: %w[autoloader=], deprecated: "6.1", removed: "7.0",
            hint: "switch to Zeitwerk (run `bin/rails zeitwerk:check`) and delete the setting" },
          { path: %w[action_controller urlsafe_csrf_tokens=], deprecated: "7.0", removed: nil, delete_when: %w[true] },
          { path: %w[active_job skip_after_callbacks_if_terminated=], deprecated: "7.0", removed: nil,
            delete_when: %w[true] },
          { path: %w[active_record legacy_connection_handling=], deprecated: "7.0", removed: "7.1",
            delete_when: %w[false], receivers: %w[ActiveRecord ActiveRecord::Base],
            hint: "move to the new connection handling (see the Rails 6.1 upgrade guide), then delete it" },
          { path: %w[action_mailer preview_path=], deprecated: "7.1", removed: "7.2",
            hint: "use `config.action_mailer.preview_paths << path` (note: that keeps the default path too)" },
          { path: %w[active_record suppress_multiple_database_warning=], deprecated: "7.1", removed: "7.2" },
          { path: %w[active_storage replace_on_assign_to_many=], deprecated: "7.0", removed: "7.2",
            delete_when: %w[true] },
          { path: %w[active_storage silence_invalid_content_types_warning=], deprecated: "7.0", removed: "7.2" },
          { path: %w[action_dispatch return_only_request_media_type_on_content_type=], deprecated: "7.1",
            removed: "7.2", delete_when: %w[false] },
          { path: %w[active_support use_rfc4122_namespaced_uuids=], deprecated: "7.1", removed: "7.2",
            delete_when: %w[true] },
          { path: %w[active_support remove_deprecated_time_with_zone_name=], deprecated: "7.1", removed: "7.2",
            delete_when: %w[true] },
          { path: %w[active_support disable_to_s_conversion=], deprecated: "7.1", removed: "7.2", delete_when: %w[true] },
          { path: %w[enable_dependency_loading=], deprecated: "7.1", removed: "7.2" },
          { path: %w[action_controller allow_deprecated_parameters_hash_equality=], deprecated: "7.2", removed: "8.0",
            delete_when: %w[false] },
          { path: %w[active_job use_big_decimal_serializer=], deprecated: "7.2", removed: "8.0", delete_when: %w[true] },
          { path: %w[active_record commit_transaction_on_non_local_return=], deprecated: "7.2", removed: "8.0",
            delete_when: %w[true] },
          { path: %w[active_record allow_deprecated_singular_associations_name=], deprecated: "7.2", removed: "8.0",
            delete_when: %w[false] },
          { path: %w[active_record warn_on_records_fetched_greater_than=], deprecated: "7.2", removed: "8.0",
            receivers: ["ActiveRecord::Base"],
            hint: "subscribe to `sql.active_record` and check `payload[:row_count]` if you still want the warning" },
          { path: %w[active_record sqlite3_deprecated_warning=], deprecated: "8.0", removed: "8.0" },
          { path: %w[read_encrypted_secrets=], deprecated: "8.0", removed: "8.0" },
          { path: %w[action_dispatch ignore_leading_brackets=], deprecated: "8.1", removed: nil }
        ].map { |row| Setting.new(delete_when: :any, **row).freeze }.freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          setting = SETTINGS.find { |s| matches?(node, s) }
          return unless setting

          if setting.path.last == "use_sha1_digests=" && arguments(node).first.is_a?(Prism::TrueNode)
            return sha1_digests(node, versions(setting))
          end

          status = setting.removed ? "was removed in Rails #{setting.removed}" : "is deprecated since Rails #{setting.deprecated}"
          value = arguments(node).first&.slice
          if deletable?(setting, value)
            add_offense(node, message: "`#{setting.name}` #{status}; delete it.", **versions(setting)) do |c|
              c.remove_lines(node)
            end
          elsif setting.hint
            add_offense(node, message: "`#{setting.name}` #{status}; #{setting.hint}.", **versions(setting))
          else
            new_value = setting.delete_when.join(" / ")
            add_offense(node, message: "`#{setting.name}` #{status}, and Rails now always behaves as if it were " \
                                       "`#{new_value}`; deleting `= #{value}` changes behavior, so check the code " \
                                       "that depends on it first.", **versions(setting))
          end
        end

        private

        def matches?(node, setting)
          return true if config_call?(node, *setting.path)
          return false unless setting.receivers && node.name.to_s == setting.path.last

          setting.receivers.include?(constant_name(node.receiver))
        end

        def deletable?(setting, value)
          return false if setting.hint && setting.delete_when == :any

          setting.delete_when == :any || setting.delete_when.include?(value)
        end

        def versions(setting)
          { deprecated_in: setting.deprecated, removed_in: setting.removed }
        end

        # Deleting `use_sha1_digests = true` would switch digests to SHA256 and
        # change ETags and cache keys; keep SHA1 with the replacement setting.
        def sha1_digests(node, versions)
          add_offense(node, message: "`config.active_support.use_sha1_digests` was removed in Rails 7.0; " \
                                     "use `config.active_support.hash_digest_class = ::Digest::SHA1`.", **versions) do |c|
            c.replace(node.message_loc, "hash_digest_class")
            c.replace(arguments(node).first, "::Digest::SHA1")
          end
        end
      end
    end
  end
end
