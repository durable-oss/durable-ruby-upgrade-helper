# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module Rails
      # Constants Rails renamed or removed.
      class RenamedConstants < Rule
        versions_per_offense true
        deprecated "2.3"
        changelog(
          "4.0 actionpack: Deprecated ActionController::IntegrationTest / Request / Response / Routing / ... in favour of ActionDispatch",
          "4.1 actionpack: Remove deprecated constants from Action Controller",
          "5.0 activesupport: Deprecate MissingSourceFile in favor of LoadError",
          "5.1 activesupport: Remove deprecated constant MissingSourceFile",
          "5.1 activesupport: Soft-deprecated the top-level HashWithIndifferentAccess constant"
        )
        summary "Replace constants that Rails renamed or removed."
        autocorrect :safe

        # old name => [replacement, deprecated in, removed in (nil: soft deprecation)]
        CONSTANTS = {
          "RAILS_ENV" => ["Rails.env", "2.3", "3.0"],
          "RAILS_ROOT" => ["Rails.root", "2.3", "3.0"],
          "RAILS_DEFAULT_LOGGER" => ["Rails.logger", "2.3", "3.0"],
          "ActiveRecord::Fixtures" => ["ActiveRecord::FixtureSet", "4.0", nil],
          "ActionController::Integration" => ["ActionDispatch::Integration", "4.0", "4.1"],
          "ActionController::IntegrationTest" => ["ActionDispatch::IntegrationTest", "4.0", "4.1"],
          "ActionController::PerformanceTest" => ["ActionDispatch::PerformanceTest", "4.0", "4.1"],
          "ActionController::AbstractRequest" => ["ActionDispatch::Request", "4.0", "4.1"],
          "ActionController::Request" => ["ActionDispatch::Request", "4.0", "4.1"],
          "ActionController::AbstractResponse" => ["ActionDispatch::Response", "4.0", "4.1"],
          "ActionController::Response" => ["ActionDispatch::Response", "4.0", "4.1"],
          "ActionController::Routing" => ["ActionDispatch::Routing", "4.0", "4.1"],
          "MissingSourceFile" => ["LoadError", "5.0", "5.1"],
          "HashWithIndifferentAccess" => ["ActiveSupport::HashWithIndifferentAccess", "5.1", nil]
        }.freeze

        # @param file [SourceFile]
        def initialize(file)
          super
          @definitions = {}.compare_by_identity
        end

        # @param node [Prism::ClassNode]
        # @return [void]
        def on_class(node)
          @definitions[node.constant_path] = true
        end

        # @param node [Prism::ModuleNode]
        # @return [void]
        def on_module(node)
          @definitions[node.constant_path] = true
        end

        # @param node [Prism::ConstantReadNode]
        # @return [void]
        def on_constant_read(node)
          check(node)
        end

        # @param node [Prism::ConstantPathNode]
        # @return [void]
        def on_constant_path(node)
          check(node)
        end

        private

        def check(node)
          return if @definitions[node]

          name = constant_name(node)
          replacement, deprecated, removed = CONSTANTS[name]
          return unless replacement

          status = removed ? "was removed in Rails #{removed}" : "is deprecated since Rails #{deprecated}"
          add_offense(node, message: "`#{name}` #{status}; use `#{replacement}`.",
                            deprecated_in: deprecated, removed_in: removed) do |c|
            prefix = node.slice.start_with?("::") && replacement.include?("::") ? "::" : ""
            c.replace(node, "#{prefix}#{replacement}")
          end
        end
      end
    end
  end
end
