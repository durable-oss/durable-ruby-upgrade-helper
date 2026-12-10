# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActiveStorage
      # +variant(combine_options: { ... })+ was deprecated in Rails 6.0, when
      # the image_processing transformer started running every operation in a
      # single command anyway, and removed in 6.1. 6.0 spliced the nested
      # operations into the top level, which the fix does too, so a literal
      # hash is unwrapped; anything else is reported.
      class CombineOptions < Rule
        deprecated "6.0", changelog: "activestorage: ImageProcessing transformer doesn't support :combine_options " \
                                     "(deprecation warning, no CHANGELOG entry)"
        removed "6.1", changelog: "activestorage: Remove deprecated support to pass :combine_options operations to " \
                                  "ActiveStorage::Transformers::ImageProcessing"
        summary "Move combine_options: operations to the top level of the variant; Rails 6.1 removed it."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless %i[variant preview representation].include?(node.name)

          hash = keyword_hash(node)
          pair = find_pair(hash, "combine_options")
          return unless pair

          add_offense(pair, message: "`combine_options:` was removed in Rails 6.1; pass its operations directly " \
                                     "to `#{node.name}`.") do |c|
            next unless pair.value.is_a?(Prism::HashNode) && !pair.value.elements.empty?

            c.replace(pair, pair.value.elements.map(&:slice).join(", "))
          end
        end
      end
    end
  end
end
