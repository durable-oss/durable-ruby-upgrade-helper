# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActiveRecord
      # +read_attribute(:id)+ and +write_attribute(:id, value)+ used to reach
      # the primary key whatever its name. Rails 7.1 deprecated that on the
      # read side and 7.2 made +:id+ mean the +id+ column; Rails 8.2
      # deprecates the write side the same way. +self[:id]+ and
      # +self[:id] = value+ go through the same methods.
      #
      # The fix rewrites to +id+ / +self.id = value+. That keeps the old
      # meaning for a model whose primary key is a single column with a custom
      # name, and changes nothing when the key is +id+. A composite primary
      # key is different: +#id+ returns an array there, while +:id+ already
      # meant the +id+ column, so the fix is unsafe.
      class IdAttributeAccess < Rule
        versions_per_offense true
        deprecated "7.1", changelog: "activerecord: Deprecate read_attribute(:id) returning the primary key " \
                                     "if the primary key is not :id"
        removed "7.2", changelog: "activerecord: Remove deprecated support to ActiveRecord::Base#read_attribute(:id) " \
                                  "to return the custom primary key value"
        changelog "8.2 activerecord: Deprecate write_attribute(:id, value) writing to the primary key"
        summary "Use id / self.id = value instead of read_attribute(:id) / write_attribute(:id, value)."
        autocorrect :unsafe

        # @param file [SourceFile]
        def initialize(file)
          super
          @statements = {}
        end

        # Records the direct children of statement lists, where an assignment
        # can stand without parentheses.
        # @param node [Prism::StatementsNode]
        # @return [void]
        def on_statements(node)
          node.body.each { |child| @statements[child.location.start_offset] = child }
        end

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          case node.name
          when :read_attribute then read(node) if id_key?(arguments(node), 1)
          when :write_attribute then write(node) if id_key?(arguments(node), 2)
          when :[] then read(node) if self_receiver?(node) && id_key?(arguments(node), 1)
          when :[]= then write(node) if self_receiver?(node) && id_key?(arguments(node), 2)
          end
        end

        private

        def id_key?(args, size)
          args.size == size && node_is_id?(args.first)
        end

        def node_is_id?(node)
          symbol?(node, :id) || (node.is_a?(Prism::StringNode) && node.unescaped == "id")
        end

        def self_receiver?(node)
          node.receiver.is_a?(Prism::SelfNode)
        end

        def read(node)
          add_offense(node, message: "Since Rails 7.2, `#{node.slice}` reads the `id` column, not the primary key; " \
                                     "use `#id`.",
                            deprecated_in: "7.1", removed_in: "7.2") do |c|
            next if node.block

            c.replace(node, node.receiver && !self_receiver?(node) ? "#{node.receiver.slice}.id" : "id")
          end
        end

        def write(node)
          add_offense(node, message: "`#{node.slice}` writing the primary key is deprecated in Rails 8.2; use `#id=`.",
                            deprecated_in: "8.2", removed_in: "9.0") do |c|
            next if node.block

            receiver = node.receiver && !self_receiver?(node) ? node.receiver.slice : "self"
            assignment = "#{receiver}.id = #{arguments(node).last.slice}"
            statement = @statements[node.location.start_offset].equal?(node)
            c.replace(node, statement ? assignment : "(#{assignment})")
          end
        end
      end
    end
  end
end
