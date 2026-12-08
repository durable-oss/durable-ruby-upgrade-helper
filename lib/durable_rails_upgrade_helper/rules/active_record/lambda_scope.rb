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
          return unless %i[scope default_scope].include?(node.name) && node.receiver.nil?

          body = arguments(node)[node.name == :scope ? 1 : 0]
          return unless body.is_a?(Prism::CallNode) && body.block.nil?
          return if %i[lambda proc].include?(body.name) || body.name == :new
          return if node.name == :default_scope && arguments(node).size != 1

          add_offense(body, message: "Scope bodies must be callable since Rails 4.0; wrap in `-> { }`.") do |c|
            c.replace(body, "-> { #{body.slice} }")
          end
        end
      end
    end
  end
end
