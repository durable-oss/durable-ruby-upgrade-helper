# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Ruby
      # ObjectSpace._id2ref is deprecated in Ruby 4.0.
      class ObjectSpaceId2ref < Rule
        subject "ruby"
        deprecated "4.0", changelog: "NEWS: ObjectSpace._id2ref is deprecated"
        summary "Keep references in an ObjectSpace::WeakMap instead of looking objects up by id."

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :_id2ref && constant_name(node.receiver) == "ObjectSpace"

          add_offense(node.message_loc, message: "`ObjectSpace._id2ref` is deprecated in Ruby 4.0; keep the " \
                                                 "objects in an `ObjectSpace::WeakMap` or `WeakKeyMap` instead.")
        end
      end
    end
  end
end
