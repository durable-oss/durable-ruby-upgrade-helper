# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActionController
      # The instance method +fragment_cache_key(key)+ was deprecated in Rails
      # 5.2 and removed in 6.0 in favor of +combined_fragment_cache_key+. The
      # class-level macro of the same name, which adds a controller-wide key
      # prefix, is still supported and is not flagged.
      class FragmentCacheKey < Rule
        deprecated "5.2", changelog: "actionpack: Deprecate calling fragment_cache_key directly; " \
                                     "fragment accessors use combined_fragment_cache_key"
        removed "6.0", changelog: "actionpack: Remove deprecated fragment_cache_key helper in favor of " \
                                  "combined_fragment_cache_key"
        summary "Use combined_fragment_cache_key instead of the fragment_cache_key instance method."
        autocorrect :unsafe

        # @param file [SourceFile]
        def initialize(file)
          super
          @instance_bodies = []
        end

        # Records instance method bodies, where fragment_cache_key is the
        # removed instance method rather than the class-level macro.
        # @param node [Prism::DefNode]
        # @return [void]
        def on_def(node)
          @instance_bodies << (node.location.start_offset...node.location.end_offset) if node.receiver.nil?
        end

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :fragment_cache_key && node.block.nil? && arguments(node).size == 1
          return unless node.receiver || file.template? || in_instance_method?(node)

          add_offense(node.message_loc, message: "`fragment_cache_key` was removed in Rails 6.0; use " \
                                                 "`combined_fragment_cache_key`, which returns an array " \
                                                 "([:views, ...]) instead of a \"views/...\" string.") do |c|
            c.replace(node.message_loc, "combined_fragment_cache_key")
          end
        end

        private

        def in_instance_method?(node)
          offset = node.location.start_offset
          @instance_bodies.any? { |range| range.cover?(offset) }
        end
      end
    end
  end
end
