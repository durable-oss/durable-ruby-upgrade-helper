# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Rails
      # Settings that were renamed, with a mechanical rewrite.
      class RenamedConfiguration < Rule
        versions_per_offense true
        deprecated "4.0", changelog: "actionpack: ActionController::Base.page_cache_extension is deprecated in favour of default_static_extension"
        changelog(
          "4.2 railties: Deprecate config.serve_static_assets in favor of config.serve_static_files",
          "5.0 railties: Deprecate config.serve_static_files in favor of config.public_file_server.enabled",
          "5.0 railties: Deprecate config.static_cache_control in favor of config.public_file_server.headers",
          "5.1 railties: Remove deprecated config.serve_static_files / config.static_cache_control",
          "5.1 activerecord: The flag error_on_ignored_order_or_limit has been deprecated in favor of error_on_ignored_order",
          "5.2 activerecord: Remove deprecated configuration .error_on_ignored_order_or_limit",
          "7.0 activerecord: Deprecate partial_writes in favor of partial_inserts and partial_updates",
          "7.1 activerecord: Remove deprecated config.active_record.partial_writes"
        )
        summary "Rename configuration settings that Rails renamed."
        autocorrect :safe

        # A setting renamed in place: the message, the Rails versions that
        # deprecated and removed it, and the new name for the call's message.
        Rename = Struct.new(:message, :deprecated_in, :removed_in, :new_name)

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          if (rename = simple_rename(node))
            add_offense(node, message: rename.message, deprecated_in: rename.deprecated_in,
                              removed_in: rename.removed_in) do |c|
              c.replace(node.message_loc, rename.new_name)
            end
          elsif arguments(node).size == 1
            partial_writes(node) if setting?(node, "active_record", "partial_writes=")
            static_cache_control(node) if config_call?(node, "static_cache_control=")
          end
        end

        private

        def simple_rename(node)
          if config_call?(node, "serve_static_assets=")
            Rename.new("`config.serve_static_assets` was renamed in Rails 4.2 and is silently ignored from 5.0; " \
                       "use `config.public_file_server.enabled`.", "4.2", "5.0", "public_file_server.enabled")
          elsif node.name == :page_cache_extension= && constant_name(node.receiver) == "ActionController::Base"
            Rename.new("`page_cache_extension` was renamed `default_static_extension` in Rails 4.0.", "4.0", "4.1",
                       "default_static_extension")
          elsif config_call?(node, "serve_static_files=")
            Rename.new("`config.serve_static_files` was removed in Rails 5.1; use `config.public_file_server.enabled`.",
                       "5.0", "5.1", "public_file_server.enabled")
          elsif setting?(node, "active_record", "error_on_ignored_order_or_limit=")
            Rename.new("`error_on_ignored_order_or_limit` was removed in Rails 5.2; use `error_on_ignored_order`.",
                       "5.1", "5.2", "error_on_ignored_order")
          end
        end

        # The value moves into a Cache-Control header hash.
        def static_cache_control(node)
          value = arguments(node).first
          add_offense(node, message: "`config.static_cache_control` was removed in Rails 5.1; " \
                                     "use `config.public_file_server.headers`.", deprecated_in: "5.0", removed_in: "5.1") do |c|
            c.replace(node.message_loc, "public_file_server.headers")
            c.replace(value, "{ \"Cache-Control\" => #{value.slice} }")
          end
        end

        # config.active_record.x = v, or ActiveRecord::Base.x = v
        def setting?(node, framework, name)
          config_call?(node, framework, name) ||
            (node.name.to_s == name && constant_name(node.receiver) == "ActiveRecord::Base")
        end

        # One setting became two with the same value.
        def partial_writes(node)
          add_offense(node, message: "`partial_writes` was split into `partial_inserts` and `partial_updates` " \
                                     "in Rails 7.0 and removed in 7.1.", deprecated_in: "7.0", removed_in: "7.1") do |c|
            receiver = node.receiver.slice
            indent = file.ruby_source.byteslice(0, node.location.start_offset)[/[ \t]*\z/]
            value = arguments(node).first.slice
            c.replace(node, "#{receiver}.partial_inserts = #{value}\n#{indent}#{receiver}.partial_updates = #{value}")
          end
        end
      end
    end
  end
end
