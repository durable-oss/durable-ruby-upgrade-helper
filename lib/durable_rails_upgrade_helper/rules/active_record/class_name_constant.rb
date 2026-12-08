# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActiveRecord
      # Associations take class_name as a string.
      class ClassNameConstant < Rule
        deprecated "5.1", changelog: "activerecord: Deprecate passing a class to the class_name because it eagerloads more classes than necessary"
        removed "5.2", changelog: "activerecord: Remove deprecated support to passing a class to :class_name on associations"
        summary "Pass class_name as a string, not a class."
        autocorrect :safe

        ASSOCIATIONS = %i[belongs_to has_one has_many has_and_belongs_to_many].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless ASSOCIATIONS.include?(node.name) && node.receiver.nil?

          value = find_pair(keyword_hash(node), "class_name")&.value
          name = constant_name(value)
          return unless name

          add_offense(value, message: "Passing a class to `class_name:` was removed in Rails 5.2; " \
                                      "use `\"#{name}\"`.") do |c|
            c.replace(value, name.inspect)
          end
        end
      end
    end
  end
end
