# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveRecord
      # after_create_commit and friends replaced after_commit on: in Rails 5.0.
      class AfterCommitOn < Rule
        deprecated "5.0"
        summary "Use after_create_commit etc. instead of after_commit on:."
        category :modernization
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :after_commit && node.receiver.nil?

          hash = keyword_hash(node)
          pair = find_pair(hash, "on")
          return unless pair

          events = event_names(pair.value)
          callback, version =
            if events&.size == 1 && %w[create update destroy].include?(events.first)
              ["after_#{events.first}_commit", "5.0"]
            elsif events&.sort == %w[create update]
              ["after_save_commit", "6.0"]
            end
          return unless callback

          add_offense(node.message_loc, message: "Use `#{callback}` (Rails #{version}+).", deprecated_in: version) do |c|
            c.replace(node.message_loc, callback)
            remove_list_element(c, arguments(node)[0..-2] + hash.elements, pair)
          end
        end

        private

        def event_names(value)
          values = value.is_a?(Prism::ArrayNode) ? value.elements : [value]
          return unless values.all? { |v| v.is_a?(Prism::SymbolNode) }

          values.map(&:unescaped)
        end
      end
    end
  end
end
