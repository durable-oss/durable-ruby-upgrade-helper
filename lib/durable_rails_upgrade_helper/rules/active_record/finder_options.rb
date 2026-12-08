# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveRecord
      # +find(:all)+ and finder option hashes were removed in Rails 4.1.
      class FinderOptions < Rule
        deprecated "4.0", changelog: "activerecord: Deprecated the old-style hash based finder API"
        removed "4.1"
        summary "Use relation methods instead of find(:all) and finder option hashes."
        autocorrect :safe

        OPTION_KEYS = %w[conditions order include joins limit offset select group having readonly lock from].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          if node.name == :find && symbol_finder?(node)
            check_find(node)
          elsif %i[all first last count].include?(node.name) && node.receiver && finder_options?(keyword_hash(node))
            add_offense(node.message_loc, message: "Finder option hashes were removed in Rails 4.1; " \
                                                   "chain where/order/includes/... instead.")
          end
        end

        private

        def symbol_finder?(node)
          first = arguments(node).first
          symbol?(first) && %w[all first last].include?(first.unescaped)
        end

        def check_find(node)
          kind = arguments(node).first.unescaped
          if arguments(node).size == 1 && node.block.nil?
            add_offense(node, message: "`find(:#{kind})` was removed in Rails 4.1; use `#{kind}`.") do |c|
              c.replace(message_through_arguments(node), kind)
            end
          else
            add_offense(node, message: "`find(:#{kind}, ...)` was removed in Rails 4.1; " \
                                       "chain where/order/includes/... and call `#{kind}`.")
          end
        end

        def finder_options?(hash)
          names = pairs(hash).map { |p| key_name(p) }
          !names.empty? && names.intersect?(OPTION_KEYS)
        end
      end
    end
  end
end
