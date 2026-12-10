# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Rails
      # Old config.ru files ran the application class, +run Blog::Application+.
      # Starting the server that way was deprecated in Rails 5.2 and removed
      # in 6.0; +run Rails.application+ runs the same application instance.
      class ConfigRuApplicationClass < Rule
        deprecated "5.2", changelog: "railties: Deprecate support for using a Rails::Application subclass to " \
                                     "start Rails server"
        removed "6.0", changelog: "railties: Remove deprecated support to old config.ru that use the application " \
                                  "class as argument of run"
        summary "Use run Rails.application in config.ru instead of the application class."
        autocorrect :safe
        files "**/config.ru"

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :run && node.receiver.nil? && node.block.nil?

          args = arguments(node)
          name = args.size == 1 && constant_name(args.first)
          return unless name && (name == "Application" || name.end_with?("::Application"))

          add_offense(args.first, message: "`run #{name}` was removed in Rails 6.0; use `run Rails.application`.") do |c|
            c.replace(args.first, "Rails.application")
          end
        end
      end
    end
  end
end
