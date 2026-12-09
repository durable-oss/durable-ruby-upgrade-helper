# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Ruby
      # URI.escape and friends were removed in Ruby 3.0.
      class UriEscape < Rule
        subject "ruby"
        deprecated "3.0"
        removed "3.0", changelog: "NEWS: URI.escape and URI.unescape have been removed"
        summary "URI.escape/encode/unescape/decode were removed in Ruby 3.0."

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless %i[escape encode unescape decode].include?(node.name)
          return unless constant_name(node.receiver)&.delete_prefix("::") == "URI"

          add_offense(node.message_loc, message: "`URI.#{node.name}` was removed in Ruby 3.0; " \
                                                 "use `ERB::Util.url_encode`, `CGI.escape`, or " \
                                                 "`URI.encode_www_form_component` (and their decode counterparts).")
        end
      end
    end
  end
end
