# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module Support
      # Shared logic for "inherit from the app's abstract base class" rules.
      # Subclasses set +framework_class+, +app_class+, and +directory+.
      class InheritApplicationBase < Rule
        abstract!

        class << self
          # @return [String] e.g. "ActiveRecord::Base"
          attr_accessor :framework_class
          # @return [String] e.g. "ApplicationRecord"
          attr_accessor :app_class
          # @return [String] e.g. "app/models"
          attr_accessor :directory
        end

        # @param node [Prism::ClassNode]
        # @return [void]
        def on_class(node)
          klass = self.class
          return unless constant_name(node.superclass) == klass.framework_class
          return if constant_name(node.constant_path) == klass.app_class

          base = base_class_path
          message = "Inherit from #{klass.app_class} (Rails 5.0+)"
          if base && File.exist?(base)
            add_offense(node.superclass, message: "#{message}.") { |c| c.replace(node.superclass, klass.app_class) }
          else
            add_offense(node.superclass, message: "#{message}; create #{klass.directory}/#{file_name} first.")
          end
        end

        private

        def file_name
          "#{self.class.app_class.gsub(/(?<!^)([A-Z])/, '_\1').downcase}.rb"
        end

        def base_class_path
          marker = "#{self.class.directory}/"
          index = file.path.rindex(marker)
          return unless index

          "#{file.path[0, index]}#{marker}#{file_name}"
        end
      end
    end
  end
end
