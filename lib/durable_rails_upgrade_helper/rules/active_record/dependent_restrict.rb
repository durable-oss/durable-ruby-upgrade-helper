# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveRecord
      # dependent: :restrict was removed in Rails 4.0.
      class DependentRestrict < Rule
        deprecated "4.0"
        removed "4.1", changelog: "activerecord: Removed support for deprecated option :restrict for :dependent in associations"
        summary "Use dependent: :restrict_with_exception (or :restrict_with_error)."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless %i[has_many has_one].include?(node.name) && node.receiver.nil?

          pair = find_pair(keyword_hash(node), "dependent")
          return unless pair && symbol?(pair.value, :restrict)

          add_offense(pair.value, message: "`dependent: :restrict` was removed in Rails 4.0; " \
                                           "use `:restrict_with_exception` or `:restrict_with_error`.") do |c|
            c.replace(pair.value, ":restrict_with_exception")
          end
        end
      end
    end
  end
end
