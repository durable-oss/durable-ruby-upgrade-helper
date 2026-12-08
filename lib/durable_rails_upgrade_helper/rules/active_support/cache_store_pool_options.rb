# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveSupport
      # Cache stores take pool: { size:, timeout: } instead of
      # pool_size: / pool_timeout:.
      class CacheStorePoolOptions < Rule
        deprecated "7.1", changelog: "activesupport: Deprecated :pool_size and :pool_timeout options for configuring connection pooling in cache stores"
        removed "7.2", changelog: "activesupport: Remove deprecated :pool_size and :pool_timeout options for the cache storage"
        summary "Use pool: { size:, timeout: } for cache store pooling."
        autocorrect :safe

        OLD_KEYS = { "pool_size" => "size", "pool_timeout" => "timeout" }.freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless %i[cache_store= lookup_store].include?(node.name)

          hashes(node).each { |hash| check(hash) }
        end

        private

        # config.cache_store = :redis_cache_store, { ... } passes an array.
        def hashes(node)
          arguments(node).flat_map { |arg| arg.is_a?(Prism::ArrayNode) ? arg.elements : [arg] }
                         .select { |arg| arg.is_a?(Prism::HashNode) || arg.is_a?(Prism::KeywordHashNode) }
        end

        def check(hash)
          old = pairs(hash).select { |pair| OLD_KEYS.key?(key_name(pair)) }
          return if old.empty?
          return if find_pair(hash, "pool")

          add_offense(old.first, message: "`pool_size:` / `pool_timeout:` were removed in Rails 7.2; " \
                                          "use `pool: { size:, timeout: }`.") do |c|
            inner = old.map { |pair| "#{OLD_KEYS.fetch(key_name(pair))}: #{pair.value.slice}" }.join(", ")
            key = old.first.key.slice.end_with?(":") ? "pool: " : ":pool => "
            replacement = "#{key}{ #{inner} }"
            if old.size == 1
              c.replace(old.first, replacement)
            else
              kept = pairs(hash) - old
              c.replace(hash.elements.first.location.start_offset...hash.elements.last.location.end_offset,
                        (kept.map(&:slice) << replacement).join(", "))
            end
          end
        end
      end
    end
  end
end
