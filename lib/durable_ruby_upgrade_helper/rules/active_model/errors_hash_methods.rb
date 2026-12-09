# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActiveModel
      # Treating errors as a hash was deprecated in Rails 6.1.
      class ErrorsHashMethods < Rule
        deprecated "6.1", changelog: "activemodel: Encapsulate each validation error as an Error object"
        removed "7.0", changelog: "activemodel: Remove deprecated support to delete errors from ActiveModel::Errors#messages"
        summary "Use the ActiveModel::Errors API instead of hash methods."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          if errors_call?(node.receiver) && node.name == :each && two_argument_block?(node.block)
            pairwise_each(node)
          elsif errors_call?(node.receiver) && (node.arguments.nil? || node.name == :slice!)
            hash_method(node)
          elsif (target = mutated_hash(node))
            add_offense(node, message: "Changing `errors.#{target}` has no effect since Rails 7.0; " \
                                       "use `errors.add` / `errors.delete`.")
          elsif node.name == :delete && node.receiver.is_a?(Prism::CallNode) && node.receiver.name == :messages &&
                errors_call?(node.receiver.receiver)
            add_offense(node, message: "Deleting through errors.messages was deprecated in Rails 6.1; " \
                                       "use `errors.delete`.") do |c|
              c.replace(node.receiver, node.receiver.receiver.slice)
            end
          end
        end

        private

        def errors_call?(node)
          node.is_a?(Prism::CallNode) && node.name == :errors && node.arguments.nil?
        end

        def two_argument_block?(block)
          return false unless block.is_a?(Prism::BlockNode) && block.parameters.is_a?(Prism::BlockParametersNode)

          params = block.parameters.parameters
          params && params.requireds.size == 2 && params.optionals.empty? && params.rest.nil?
        end

        # Keep the |attribute, message| block; feed it pairs.
        def pairwise_each(node)
          add_offense(node.message_loc, message: "`errors.each` with a two-argument block was deprecated in " \
                                                 "Rails 6.1 and yields Error objects since 7.0.") do |c|
            c.replace(node.message_loc, "map { |error| [error.attribute, error.message] }.each")
          end
        end

        MUTATORS = %i[<< push concat clear delete unshift insert replace].freeze
        private_constant :MUTATORS

        # errors.messages[:a] = x, errors.messages[:a] << x, errors.details[:a].clear, ...
        # @return [Symbol, nil] :messages or :details
        def mutated_hash(node)
          if node.name == :[]=
            hash = node.receiver
          elsif MUTATORS.include?(node.name) && node.receiver.is_a?(Prism::CallNode) && node.receiver.name == :[]
            hash = node.receiver.receiver
          end
          return unless hash.is_a?(Prism::CallNode) && %i[messages details].include?(hash.name)
          return unless errors_call?(hash.receiver)

          hash.name
        end

        def hash_method(node)
          case node.name
          when :keys
            add_offense(node.message_loc, message: "`errors.keys` was deprecated in Rails 6.1; use " \
                                                   "`errors.attribute_names`.") do |c|
              c.replace(node.message_loc, "attribute_names")
            end
          when :to_h
            add_offense(node.message_loc, message: "`errors.to_h` was deprecated in Rails 6.1; use `errors.to_hash`.") do |c|
              c.replace(node.message_loc, "to_hash")
            end
          when :values
            add_offense(node.message_loc, message: "`errors.values` was deprecated in Rails 6.1; use " \
                                                   "`errors.map(&:message)` or `errors.messages.values`.")
          when :slice!
            add_offense(node.message_loc, message: "`errors.slice!` was deprecated in Rails 6.1.")
          when :to_xml
            add_offense(node.message_loc, message: "`errors.to_xml` was deprecated in Rails 6.1 and removed in 7.0.")
          end
        end
      end
    end
  end
end
