# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveRecord
      # Migrations define up/down as instance methods since Rails 3.1.
      class MigrationClassMethods < Rule
        deprecated "3.1"
        summary "Define migration up/down as instance methods."
        category :modernization
        autocorrect :safe
        files "**/db/migrate/**/*.rb", "**/db/*_migrate/**/*.rb"

        # @param node [Prism::DefNode]
        # @return [void]
        def on_def(node)
          return unless %i[up down].include?(node.name) && node.receiver.is_a?(Prism::SelfNode)

          add_offense(node.name_loc, message: "Define `#{node.name}` as an instance method (Rails 3.1+).") do |c|
            c.remove(node.receiver.location.start_offset...node.operator_loc.end_offset)
          end
        end
      end
    end
  end
end
