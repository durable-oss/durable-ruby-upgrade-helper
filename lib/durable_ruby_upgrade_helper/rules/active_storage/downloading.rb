# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActiveStorage
      # ActiveStorage::Downloading, which gave a class with a +blob+ method
      # +download_blob_to_tempfile+, was deprecated in Rails 6.0 in favor of
      # +ActiveStorage::Blob#open+ and removed in 6.1.
      #
      # +download_blob_to_tempfile { |file| ... }+ becomes
      # +blob.open { |file| ... }+ (same default temp directory) and the
      # +include+ is deleted. Both fixes are unsafe: +Blob#open+ also verifies
      # the checksum, and the include can only go once no call needs it.
      class Downloading < Rule
        deprecated "6.0", changelog: "activestorage: Deprecate ActiveStorage::Downloading in favor of " \
                                     "ActiveStorage::Blob#open"
        removed "6.1", changelog: "activestorage: Remove deprecated ActiveStorage::Downloading"
        summary "Use blob.open instead of ActiveStorage::Downloading, removed in Rails 6.1."
        autocorrect :unsafe

        MODULE = "ActiveStorage::Downloading"

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          if node.name == :include && node.receiver.nil? && arguments(node).any? { |a| constant_name(a) == MODULE }
            include_offense(node)
          elsif node.name == :download_blob_to_tempfile && node.receiver.nil? && node.arguments.nil? &&
                node.block.is_a?(Prism::BlockNode)
            add_offense(node.message_loc, message: "`download_blob_to_tempfile` was removed with " \
                                                   "ActiveStorage::Downloading in Rails 6.1; use `blob.open`.") do |c|
              c.replace(node.message_loc, "blob.open")
            end
          end
        end

        private

        def include_offense(node)
          add_offense(node, message: "`#{MODULE}` was removed in Rails 6.1; use `blob.open { |file| ... }` and " \
                                     "delete the include.") do |c|
            c.remove_lines(node) if arguments(node).size == 1
          end
        end
      end
    end
  end
end
