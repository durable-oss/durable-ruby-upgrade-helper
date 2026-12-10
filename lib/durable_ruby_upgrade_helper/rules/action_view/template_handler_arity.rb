# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActionView
      # Template handlers take +(template, source)+ since Rails 6.0; 6.0
      # wrapped one-argument handlers with a deprecation warning and 6.1 calls
      # every handler with two arguments, so a one-argument handler raises
      # ArgumentError. The source is also available as +template.source+, so
      # adding a +source+ parameter keeps the body working.
      #
      # Lambdas and blocks given to +register_template_handler+ are checked,
      # and so is +call+ in classes and modules named +*Handler+, since a
      # handler registered by constant is usually defined elsewhere. The fix is
      # unsafe because a local named +source+ in the body would be shadowed.
      class TemplateHandlerArity < Rule
        deprecated "6.0", changelog: "actionview: Single arity template handlers are deprecated " \
                                     "(deprecation warning, no CHANGELOG entry)"
        removed "6.1", changelog: "actionview: Remove support to template handlers that don't accept two arguments"
        summary "Template handlers must accept (template, source) since Rails 6.1."
        autocorrect :unsafe

        MESSAGE = "Template handlers are called with `(template, source)` from Rails 6.1; add a `source` parameter."

        # @param file [SourceFile]
        def initialize(file)
          super
          @handler_bodies = []
        end

        # @param node [Prism::ClassNode]
        # @return [void]
        def on_class(node)
          record_handler(node)
        end

        # @param node [Prism::ModuleNode]
        # @return [void]
        def on_module(node)
          record_handler(node)
        end

        # +def call(template)+ / +def self.call(template)+ in a handler.
        # @param node [Prism::DefNode]
        # @return [void]
        def on_def(node)
          return unless node.name == :call && @handler_bodies.any? { |r| r.cover?(node.location.start_offset) }

          check_parameters(node.parameters, node.name_loc)
        end

        # +register_template_handler :ext, ->(template) { ... }+
        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :register_template_handler

          handler = arguments(node).last
          case handler
          when Prism::LambdaNode then check_parameters(handler.parameters&.parameters, handler.operator_loc)
          when Prism::CallNode
            if %i[lambda proc].include?(handler.name) || handler.slice.start_with?("Proc.new")
              block = handler.block
              check_parameters(block.parameters&.parameters, handler.message_loc) if block.is_a?(Prism::BlockNode)
            end
          end
        end

        private

        def record_handler(node)
          name = constant_name(node.constant_path)
          @handler_bodies << (node.location.start_offset...node.location.end_offset) if name&.end_with?("Handler")
        end

        def check_parameters(params, location)
          # No parameter list (or numbered/it parameters): not a one-argument handler we can fix.
          return if params.nil? || params.rest

          count = params.requireds.size + params.optionals.size
          return unless count == 1

          add_offense(location, message: MESSAGE) do |c|
            last = (params.requireds + params.optionals).last
            c.insert_after(last, ", source")
          end
        end
      end
    end
  end
end
