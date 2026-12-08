# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module Rails
      # Settings that were removed and do nothing (or break boot) in newer Rails.
      class RemovedConfiguration < Rule
        versions_per_offense true
        deprecated "4.0"
        changelog(
          "4.1 railties: Remove deprecated config.whiny_nils option",
          "5.1 activerecord: Remove deprecated #raise_in_transactional_callbacks configuration",
          "6.1 activerecord: Remove deprecated config.active_record.sqlite3.represent_boolean_as_integer",
          "7.0 activesupport: Remove deprecated config.active_support.use_sha1_digests",
          "7.1 activerecord: Remove ActiveRecord.legacy_connection_handling"
        )
        summary "Delete configuration settings that Rails removed."
        autocorrect :safe

        # [path, deprecated in, removed in, hint or nil when the line can simply be deleted]
        SETTINGS = [
          [%w[whiny_nils=], "4.0", "4.1", nil],
          [%w[active_record identity_map=], "4.0", "4.0", nil],
          [%w[active_record whitelist_attributes=], "4.0", "4.0", nil],
          [%w[active_record mass_assignment_sanitizer=], "4.0", "4.0", nil],
          [%w[active_record auto_explain_threshold_in_seconds=], "4.0", "4.1", nil],
          [%w[action_dispatch best_standards_support=], "4.0", "4.0", nil],
          [%w[assets compress=], "4.0", "4.0", "set `config.assets.js_compressor` / `css_compressor` instead"],
          [%w[active_record raise_in_transactional_callbacks=], "5.0", "5.1", nil],
          [%w[active_record sqlite3 represent_boolean_as_integer=], "6.0", "6.1", nil],
          [%w[active_support use_sha1_digests=], "6.1", "7.0", nil],
          [%w[autoloader=], "6.1", "7.0", "switch to Zeitwerk (run `bin/rails zeitwerk:check`) and delete the setting"],
          [%w[active_record legacy_connection_handling=], "7.0", "7.1", nil]
        ].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          SETTINGS.each do |path, deprecated, removed, hint|
            next unless config_call?(node, *path)

            name = "config.#{path.join(".").delete_suffix("=")}"
            versions = { deprecated_in: deprecated, removed_in: removed }
            if path.last == "use_sha1_digests=" && arguments(node).first.is_a?(Prism::TrueNode)
              sha1_digests(node, versions)
            elsif hint
              add_offense(node, message: "`#{name}` was removed in Rails #{removed}; #{hint}.", **versions)
            else
              add_offense(node, message: "`#{name}` was removed in Rails #{removed}; delete it.", **versions) do |c|
                c.remove_lines(node)
              end
            end
            return
          end
        end

        private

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
