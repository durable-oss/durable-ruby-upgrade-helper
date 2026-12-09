# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Ruby
      # File.exists? and Dir.exists? were removed in Ruby 3.2.
      class FileExists < Rule
        subject "ruby"
        deprecated "3.2"
        removed "3.2", changelog: "NEWS: Removed methods: Dir.exists?, File.exists?"
        summary "Use File.exist?/Dir.exist? instead of exists?."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          receiver = constant_name(node.receiver)&.delete_prefix("::")
          return unless node.name == :exists? && %w[File Dir FileTest].include?(receiver)

          add_offense(node.message_loc, message: "`#{receiver}.exists?` was removed in Ruby 3.2; use `exist?`.") do |c|
            c.replace(node.message_loc, "exist?")
          end
        end
      end
    end
  end
end
