# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveRecord
      # Migrations name their Rails version since 5.0; unversioned ones fail from 5.1.
      class MigrationVersion < Rule
        deprecated "5.0", changelog: "activerecord: Version the API presented to migration classes"
        removed "5.1"
        summary "Migrations must inherit from ActiveRecord::Migration[x.y]."
        autocorrect :safe
        files "**/db/migrate/**/*.rb", "**/db/*_migrate/**/*.rb"

        # @param node [Prism::ClassNode]
        # @return [void]
        def on_class(node)
          return unless constant_name(node.superclass) == "ActiveRecord::Migration"

          add_offense(node.superclass, message: "Unversioned migrations fail from Rails 5.1; " \
                                                "use ActiveRecord::Migration[4.2] for migrations written before 5.0.") do |c|
            c.replace(node.superclass, "#{node.superclass.slice}[4.2]")
          end
        end
      end
    end
  end
end
