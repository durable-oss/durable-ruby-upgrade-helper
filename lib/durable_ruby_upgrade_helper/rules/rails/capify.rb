# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Rails
      # The +capify!+ generator action, used in application templates, was
      # deprecated in Rails 5.2 and removed in 6.0. It ran Capistrano 2's
      # +capify .+ in the app root, which +run "capify ."+ still does.
      # Capistrano 3 has no +capify+; it uses +cap install+.
      class Capify < Rule
        deprecated "5.2", changelog: "railties: Deprecate capify! method in generators and templates"
        removed "6.0", changelog: "railties: Remove deprecated capify!"
        summary "Replace the removed capify! template action with run \"capify .\" (or \"cap install\")."
        autocorrect :safe

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :capify! && node.receiver.nil? && node.arguments.nil? && node.block.nil?

          add_offense(node, message: "`capify!` was removed in Rails 6.0; use `run \"capify .\"`, or " \
                                     "`run \"cap install\"` for Capistrano 3.") do |c|
            c.replace(node, 'run "capify ."')
          end
        end
      end
    end
  end
end
