# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveRecord
      # Positional class/coder arguments to +serialize+ were deprecated in Rails 7.1, removed in 7.2.
      class SerializeCoder < Rule
        deprecated "7.1"
        removed "7.2", changelog: "activerecord: Remove deprecated support to passing coder and class as second argument to serialize"
        summary "Pass serialize's coder or class as `coder:` or `type:`."
        autocorrect :safe

        CODERS = %w[JSON YAML Marshal ActiveSupport::JSON].freeze
        TYPES = %w[Hash Array String OpenStruct ActiveSupport::HashWithIndifferentAccess HashWithIndifferentAccess].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :serialize && node.receiver.nil?

          second = positional_arguments(node)[1]
          return unless second

          name = constant_name(second)
          key = if CODERS.include?(name) then "coder"
                elsif TYPES.include?(name) then "type"
                end
          add_offense(second, message: "Positional arguments to `serialize` were removed in Rails 7.2; " \
                                       "use `coder:` for a coder or `type:` for a class.") do |c|
            c.insert_before(second, "#{key}: ") if key
          end
        end
      end
    end
  end
end
