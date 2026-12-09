# frozen_string_literal: true

module DurableRubyUpgradeHelper
  class Rule
    # Questions rules ask about Prism nodes: a call's arguments, a hash's
    # pairs, a constant's name, a receiver chain. Private to rules.
    module NodeQueries
      private

      # Positional and keyword arguments of a call, in source order.
      def arguments(node)
        node.arguments&.arguments || []
      end

      # The trailing keyword hash (+foo(a, b: 1)+) of a call, if any.
      def keyword_hash(node)
        last = arguments(node).last
        last if last.is_a?(Prism::KeywordHashNode)
      end

      # Arguments that are not part of the trailing keyword hash.
      def positional_arguments(node)
        args = arguments(node)
        args.last.is_a?(Prism::KeywordHashNode) ? args[0..-2] : args
      end

      # Symbol or string key of a hash pair as a String, or nil.
      def key_name(assoc)
        return unless assoc.is_a?(Prism::AssocNode)

        key = assoc.key
        key.unescaped if key.is_a?(Prism::SymbolNode) || key.is_a?(Prism::StringNode)
      end

      # Hash pairs of a keyword hash or hash literal.
      def pairs(hash)
        return [] unless hash.is_a?(Prism::KeywordHashNode) || hash.is_a?(Prism::HashNode)

        hash.elements.grep(Prism::AssocNode)
      end

      def find_pair(hash, name)
        pairs(hash).find { |pair| key_name(pair) == name }
      end

      # The last argument when it is an options hash, braced or not.
      def options_hash(node)
        last = arguments(node).last
        last if last.is_a?(Prism::KeywordHashNode) || last.is_a?(Prism::HashNode)
      end

      def symbol?(node, name = nil)
        node.is_a?(Prism::SymbolNode) && (name.nil? || node.unescaped == name.to_s)
      end

      # "ActiveRecord::Base" for a constant read or path, else nil.
      def constant_name(node)
        case node
        when Prism::ConstantReadNode then node.name.to_s
        when Prism::ConstantPathNode then node.full_name.delete_prefix("::")
        end
      rescue Prism::ConstantPathNode::DynamicPartsInConstantPathError
        nil
      end

      # Names along a receiver chain, outermost last:
      # +Rails.application.config.x = 1+ gives ["Rails", "application", "config", "x="].
      def call_chain(node)
        names = []
        current = node
        while current.is_a?(Prism::CallNode)
          names.unshift(current.name.to_s)
          current = current.receiver
        end
        name = constant_name(current)
        names.unshift(name) if name
        names
      end

      # Whether +node+ is +config.<path...>+ (or +Rails.application.config.<path...>+).
      def config_call?(node, *path)
        chain = call_chain(node)
        chain.last(path.size + 1) == ["config", *path]
      end

      # Text from the start of a call's message to the end of its arguments,
      # i.e. the part to replace when rewriting +recv.foo(a)+ to +recv.bar(b)+.
      def message_through_arguments(node)
        last = node.closing_loc || node.arguments&.location || node.message_loc
        node.message_loc.start_offset...last.end_offset
      end
    end
  end
end
