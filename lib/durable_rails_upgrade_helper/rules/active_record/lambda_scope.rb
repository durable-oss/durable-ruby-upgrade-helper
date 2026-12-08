# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveRecord
      # Scopes take a callable since Rails 4.0.
      class LambdaScope < Rule
        deprecated "4.0", changelog: "activerecord: Deprecate eager-evaluated scopes"
        removed "4.1", changelog: "activerecord: Remove deprecated scope use without passing a callable object"
        summary "Scope bodies must be callable; wrap them in a lambda."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :scope && node.receiver.nil?

          body = arguments(node)[1]
          return unless body.is_a?(Prism::CallNode) && body.block.nil?
          return if %i[lambda proc].include?(body.name) || body.name == :new

          add_offense(body, message: "Scope bodies must be callable since Rails 4.0; wrap in `-> { }`.") do |c|
            c.replace(body, "-> { #{body.slice} }")
          end
        end
      end
    end
  end
end
