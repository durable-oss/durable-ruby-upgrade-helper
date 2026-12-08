# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveRecord
      # On Ruby 3 a braced options hash after an association name is taken as the scope.
      class AssociationOptionsHash < Rule
        deprecated "6.0"
        summary "Pass association options as keywords, not a braced hash."
        autocorrect :safe

        ASSOCIATIONS = %i[belongs_to has_one has_many has_and_belongs_to_many].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless ASSOCIATIONS.include?(node.name) && node.receiver.nil?

          args = arguments(node)
          hash = args.last
          return unless args.size.between?(2, 3) && hash.is_a?(Prism::HashNode)

          add_offense(hash, message: "On Ruby 3 a braced hash here is passed as the scope and raises; drop the braces.") do |c|
            if hash.elements.empty?
              remove_list_element(c, args, hash)
            else
              c.replace(hash, hash.elements.map(&:slice).join(", "))
            end
          end
        end
      end
    end
  end
end
