# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActiveRecord
      # Before Rails 6.0 (and 5.2.3), a value that a column type cast to nil,
      # such as "" for a date, time, integer or uuid column, matched NULL:
      # +where(deleted_at: "")+ ran +deleted_at IS NULL+. Since then such a
      # value matches no rows. There was no deprecation.
      #
      # Without the schema the column type is unknown, so only a literal ""
      # under a key named like an id, timestamp, date or uuid column is
      # reported, and there is no fix: on a string column "" still matches ''.
      class WhereBlankStringAsNull < Rule
        deprecated "6.0"
        removed "6.0", changelog: "activerecord: Don't allow where with invalid value matches to nil values " \
                                  "(also in 5.2.3)"
        summary "where(column: \"\") no longer matches NULL on date, time, integer or uuid columns; use nil."

        # Finder methods whose hash argument becomes a where clause.
        FINDERS = %i[where rewhere find_by find_by! exists? find_or_create_by find_or_create_by!
                     find_or_initialize_by].freeze
        # Column names whose type casts "" to nil: ids, timestamps, dates, uuids.
        NON_STRING_KEY = /\A(?:id|uuid|guid|.+_(?:id|at|on|date|time|uuid))\z/

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless FINDERS.include?(node.name) && (hash = keyword_hash(node) || hash_argument(node))

          pairs(hash).each do |pair|
            key = key_name(pair)
            next unless key&.match?(NON_STRING_KEY) && blank_string?(pair.value)

            add_offense(pair.value, message: "`#{key}: \"\"` matches no rows from Rails 6.0 (and 5.2.3) if " \
                                             "`#{key}` is not a string column; it used to match NULL. Use " \
                                             "`#{key}: nil`.")
          end
        end

        private

        def hash_argument(node)
          arg = arguments(node).first
          arg if arg.is_a?(Prism::HashNode)
        end

        def blank_string?(node)
          node.is_a?(Prism::StringNode) && node.unescaped.empty?
        end
      end
    end
  end
end
