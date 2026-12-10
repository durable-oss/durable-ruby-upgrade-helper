# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Support
      # Base for rules made of renamed or removed methods. A subclass lists
      # them with {.rename}; each entry carries its own deprecation and
      # removal versions and a constraint on the receiver, because many old
      # names (+uniq+, +parent+, +success?+) are common on unrelated objects.
      #
      # @example
      #   class RenamedMethods < Support::MethodRenames
      #     rename :scoped, "all", receiver: :model, args: 0, deprecated: "4.0", removed: "4.1"
      #   end
      class MethodRenames < Rule
        abstract!
        versions_per_offense true
        autocorrect :safe

        # One renamed method.
        #
        # - +to+: text replacing the method name (and, with +args: 0+, the
        #   empty argument list); a Proc receives the call node and returns
        #   text replacing the whole call; nil means report only
        # - +receiver+: see {MethodRenames#receiver_matches?}
        # - +args+: required argument count, nil for any
        # - +fix+: :safe, :unsafe, or :none
        # - +match+: optional Proc given the call node; the entry applies only
        #   when it returns true (for checks on the arguments)
        Entry = Struct.new(:from, :to, :receiver, :args, :deprecated, :removed, :fix, :hint, :match,
                           keyword_init: true)

        # Relation methods; a call to one of these yields a relation.
        RELATION_METHODS = %i[
          where not rewhere joins left_joins left_outer_joins includes eager_load preload references order
          reorder group having limit offset distinct unscope unscoped all none readonly lock from merge
          select extending
        ].freeze

        class << self
          # Declares a renamed or removed method.
          # @param from [Symbol] old method name
          # @param to [String, Proc, nil] replacement (see {Entry})
          # @param receiver [Symbol, String, Array<String>] receiver constraint
          # @param deprecated [String] Rails version that deprecated it
          # @param removed [String, nil] Rails version that removed it
          # @param args [Integer, nil] required argument count
          # @param fix [Symbol] :safe, :unsafe, or :none
          # @param hint [String, nil] advice for the message, for report-only entries
          # @param match [Proc, nil] extra condition on the call node
          # @return [void]
          # A declaration DSL: each keyword is one Entry field.
          def rename(from, to = nil, receiver:, deprecated:, removed: nil, args: nil, fix: nil, hint: nil, match: nil) # rubocop:disable Metrics/ParameterLists
            fix ||= to ? :safe : :none
            entries << Entry.new(from: from, to: to, receiver: receiver, args: args, deprecated: deprecated,
                                 removed: removed, fix: fix, hint: hint, match: match).freeze
          end

          # @return [Array<Entry>]
          def entries
            @entries ||= []
          end

          # @return [String, nil] the earliest deprecation among the entries
          def deprecated_in
            super || entries.map(&:deprecated).min_by { |v| Gem::Version.new(v) }
          end
        end

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          entry = self.class.entries.find { |e| e.from == node.name && applies?(e, node) }
          report(entry, node) if entry
        end

        private

        def applies?(entry, node)
          return false if entry.args && arguments(node).size != entry.args
          return false if entry.args == 0 && node.block.is_a?(Prism::BlockArgumentNode)
          return false if entry.match && !entry.match.call(node)

          receiver_matches?(entry.receiver, node.receiver)
        end

        # Receiver constraints:
        # - :implicit     no receiver
        # - :model        no receiver, or a CamelCase constant (a class)
        # - :class_like   a CamelCase constant, or +x.class+
        # - :relation     a relation-returning call (where, order, ...) or a model constant
        # - :response     +response+ or +@response+ (test responses)
        # - :any          anything, including no receiver
        # - "A::B" / [...] one of these exact constant names
        # - a Proc        called with the receiver node (or nil); true to match
        def receiver_matches?(constraint, receiver)
          case constraint
          when :any then true
          when Proc then constraint.call(receiver)
          when :implicit then receiver.nil?
          when :model then receiver.nil? || class_constant?(receiver)
          when :class_like then class_constant?(receiver) || (receiver.is_a?(Prism::CallNode) && receiver.name == :class)
          when :relation then relation?(receiver)
          when :response then response?(receiver)
          else Array(constraint).include?(constant_name(receiver))
          end
        end

        # +response+ or +@response+ in a test.
        def response?(node)
          (node.is_a?(Prism::InstanceVariableReadNode) && node.name == :@response) ||
            (node.is_a?(Prism::CallNode) && node.name == :response && node.receiver.nil?)
        end

        def class_constant?(node)
          name = constant_name(node)
          !name.nil? && name.split("::").last.match?(/\A[A-Z][a-z]/)
        end

        # A relation chain: Post.where(...), or where/joins/select(:col)/...
        # called on anything (an association, a scope, a variable), since
        # only Active Record has those. merge and a bare select also belong to
        # Hash or Enumerable, so they count only on a relation.
        def relation?(node)
          return class_constant?(node) unless node.is_a?(Prism::CallNode)
          return false if node.block # select { }, where.not.each { }, ...
          return false unless RELATION_METHODS.include?(node.name)

          shared = node.name == :merge || (node.name == :select && node.arguments.nil?)
          !shared || node.receiver.nil? || relation?(node.receiver)
        end

        def report(entry, node)
          versions = { deprecated_in: entry.deprecated, removed_in: entry.removed }
          old = "`#{entry.from}`"
          status = entry.removed ? "was removed in Rails #{entry.removed}" : "is deprecated since Rails #{entry.deprecated}"
          advice = entry.hint || (entry.to.is_a?(String) ? "use `#{entry.to}`" : "rewrite it")
          message = "#{old} #{status}; #{advice}."
          if entry.fix == :none || entry.to.nil?
            add_offense(node.message_loc, message: message, **versions)
          else
            add_offense(node.message_loc, message: message, safe: entry.fix == :safe, **versions) do |c|
              rewrite(c, entry, node)
            end
          end
        end

        def rewrite(correction, entry, node)
          if entry.to.is_a?(Proc)
            replacement = entry.to.call(node)
            correction.replace(node, replacement) if replacement
          elsif entry.args == 0 && (node.opening_loc || node.arguments)
            correction.replace(message_through_arguments(node), entry.to)
          else
            correction.replace(node.message_loc, entry.to)
          end
        end
      end
    end
  end
end
