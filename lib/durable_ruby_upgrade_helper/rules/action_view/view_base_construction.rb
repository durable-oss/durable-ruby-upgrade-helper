# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActionView
      # Rails 6.0 deprecated building a bare ActionView::Base: instances must
      # come from a class with +compiled_method_container+ (such as
      # +with_empty_template_cache+), the constructor takes a LookupContext
      # rather than view paths, and its +formats+ argument went away. Rails
      # 6.1 enforces all three: +ActionView::Base.new(...)+ and
      # +ActionView::Base.with_view_paths(...)+ raise when rendering.
      #
      # Calls on ActionView::Base are rewritten to go through
      # +with_empty_template_cache+, which is what 6.0 fell back to. Subclasses
      # that do not define +compiled_method_container+ and calls passing
      # +formats+ are reported without a fix.
      class ViewBaseConstruction < Rule
        deprecated "6.0", changelog: "actionview: ActionView::Base instances should be constructed with a lookup " \
                                     "context, assignments, and a controller (deprecation warning, no CHANGELOG entry)"
        removed "6.1", changelog: "actionview: Require that ActionView::Base subclasses implement " \
                                  "#compiled_method_container"
        changelog "6.1 actionview: Remove deprecated support to pass an object that is not a " \
                  "ActionView::LookupContext as the first argument in ActionView::Base#initialize",
                  "6.1 actionview: Remove deprecated format argument ActionView::Base#initialize"
        summary "Build views with ActionView::Base.with_empty_template_cache; Rails 6.1 requires it."
        autocorrect :safe

        BASE = "ActionView::Base"
        CACHED = "#{BASE}.with_empty_template_cache".freeze
        FACTORIES = %i[with_view_paths with_context empty].freeze

        # @param file [SourceFile]
        def initialize(file)
          super
          @containers = []
        end

        # Subclasses of ActionView::Base need compiled_method_container.
        # @param node [Prism::ClassNode]
        # @return [void]
        def on_class(node)
          return unless constant_name(node.superclass) == BASE
          return if node.body&.slice&.match?(/def\s+(?:self\.)?compiled_method_container\b/)

          add_offense(node.constant_path, message: "Subclasses of ActionView::Base must define " \
                                                   "`compiled_method_container` from Rails 6.1, or be built with " \
                                                   "`#{node.constant_path.slice}.with_empty_template_cache`.")
        end

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless constant_name(node.receiver) == BASE

          if node.name == :new
            construct(node)
          elsif FACTORIES.include?(node.name)
            add_offense(node, message: "`#{BASE}.#{node.name}` builds a bare ActionView::Base, which raises from " \
                                       "Rails 6.1; call it on `#{CACHED}`.") do |c|
              c.replace(node.receiver, CACHED)
            end
          end
        end

        private

        def construct(node)
          args = arguments(node)
          if args.size > 3
            return add_offense(node, message: "`#{BASE}.new` lost its formats argument in Rails 6.1; build the " \
                                              "view with `#{CACHED}.new(lookup_context, assigns, controller)` and " \
                                              "set formats on the lookup context.")
          end

          add_offense(node, message: "`#{BASE}.new` raises from Rails 6.1; use `#{CACHED}`.") do |c|
            c.replace(node, replacement(args))
          end
        end

        def replacement(args)
          return "#{CACHED}.empty" if args.empty?

          texts = args.map(&:slice)
          return "#{CACHED}.with_view_paths(#{texts.join(", ")})" unless lookup_context?(args.first)

          texts << "{}" if texts.size < 2
          texts << "nil" if texts.size < 3
          "#{CACHED}.new(#{texts.join(", ")})"
        end

        def lookup_context?(node)
          node.slice.match?(/lookup_context\b/) || node.slice.start_with?("ActionView::LookupContext.new")
        end
      end
    end
  end
end
