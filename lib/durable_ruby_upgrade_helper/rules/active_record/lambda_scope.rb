# frozen_string_literal: true

module DurableRubyUpgradeHelper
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
          return option_hash_scope(node, body) if body.is_a?(Prism::KeywordHashNode) || body.is_a?(Prism::HashNode)
          return unless body.is_a?(Prism::CallNode) && body.block.nil?
          return if %i[lambda proc].include?(body.name) || body.name == :new
          return if node.name == :default_scope && arguments(node).size != 1

          add_offense(body, message: "Scope bodies must be callable since Rails 4.0; wrap in `-> { }`.") do |c|
            c.replace(body, "-> { #{body.slice} }")
          end
        end

        private

        # default_scope :order => "x"  => default_scope { order("x") }
        # scope :recent, :limit => 5   => scope :recent, -> { limit(5) }
        #
        # A block on +scope+ is a Rails 3 extension block, which Rails 4
        # still takes after the lambda, so it stays. A block on
        # +default_scope+ is left for a person: the fix replaces the rest of
        # the call.
        def option_hash_scope(node, hash)
          chain = FinderOptions.relation_chain(hash)
          add_offense(hash, message: "Scope option hashes were removed in Rails 4.1; " \
                                     "use a relation chain in a block or lambda.") do |c|
            next unless chain

            if node.name == :scope
              c.replace(hash, "-> { #{chain} }")
            elsif node.block.nil?
              c.replace(node.message_loc.end_offset...node.location.end_offset, " { #{chain} }")
            end
          end
        end
      end
    end
  end
end
