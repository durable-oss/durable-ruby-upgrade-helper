# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActiveSupport
      # The classic autoloader's ActiveSupport::Dependencies API was removed in Rails 7.0.
      # (search_for_file survives as a private helper of require_dependency, so it is not listed.)
      class DependenciesPrivateApi < Rule
        deprecated "7.0"
        removed "7.0"
        summary "Stop using ActiveSupport::Dependencies' classic-autoloader API."
        autocorrect :safe

        REMOVED = %i[load_missing_constant mechanism mechanism= autoloaded_constants
                     remove_unloadable_constants! loadable_constants_for_path qualified_const_defined? autoload_module!
                     depend_on require_or_load load? unloadable explicitly_unloadable_constants].freeze
        SIMPLE = [Prism::StringNode, Prism::SymbolNode, Prism::LocalVariableReadNode, Prism::InstanceVariableReadNode].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless constant_name(node.receiver) == "ActiveSupport::Dependencies"

          if %i[constantize safe_constantize].include?(node.name)
            arg = arguments(node).first
            add_offense(node, message: "`ActiveSupport::Dependencies.#{node.name}` was removed in Rails 7.0; " \
                                       "use `String##{node.name}`.") do |c|
              next unless arguments(node).size == 1

              text = simple?(arg) ? arg.slice : "(#{arg.slice})"
              c.replace(node, "#{text}.#{node.name}")
            end
          elsif REMOVED.include?(node.name)
            add_offense(node, message: "`ActiveSupport::Dependencies.#{node.name}` belonged to the classic " \
                                       "autoloader, removed in Rails 7.0.")
          end
        end

        private

        def simple?(node)
          SIMPLE.any? { |k| node.is_a?(k) } ||
            (node.is_a?(Prism::CallNode) && node.name.match?(/\A[a-z_]\w*[?!]?\z/) && node.opening_loc.nil?)
        end
      end
    end
  end
end
