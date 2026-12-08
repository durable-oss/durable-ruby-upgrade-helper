# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveJob
      # +wait: :exponentially_longer+ always computed a polynomial backoff; the
      # name changed to say so. Same formula, so the fix is safe.
      class RetryOnExponentiallyLonger < Rule
        deprecated "7.1", changelog: "activejob: wait: :exponentially_longer is waiting polynomially longer; use wait: :polynomially_longer"
        removed "7.2", changelog: "activejob: Remove deprecated :exponentially_longer value for the :wait in retry_on"
        summary "Use wait: :polynomially_longer in retry_on."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :retry_on && node.receiver.nil?

          value = find_pair(keyword_hash(node), "wait")&.value
          return unless symbol?(value, :exponentially_longer)

          add_offense(value, message: "`wait: :exponentially_longer` was removed in Rails 7.2; " \
                                      "use `:polynomially_longer` (same backoff).") do |c|
            c.replace(value, ":polynomially_longer")
          end
        end
      end
    end
  end
end
