# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Ruby
      # Kernel#open and IO's class methods used to start a subprocess when the
      # path began with "|". Ruby 3.3 deprecated it and 4.0 removed it: the
      # string is now an ordinary file name.
      class OpenPipe < Rule
        subject "ruby"
        deprecated "3.3", changelog: "NEWS: Subprocess creation/forking via the following file open methods " \
                                     "is deprecated"
        removed "4.0", changelog: "NEWS: process creation by Kernel#open and IO class methods with a leading " \
                                  "`|`, was removed"
        summary "Use IO.popen or Open3 instead of opening \"|command\"."
        autocorrect :unsafe

        IO_METHODS = %i[read binread foreach readlines write].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          label = opener(node)
          return unless label

          path = arguments(node).first
          bar = pipe_offset(path)
          return unless bar

          add_offense(node.message_loc, message: "`#{label}(\"|...\")` stopped running commands in Ruby 4.0; " \
                                                 "use `IO.popen` or `Open3`.") do |c|
            next unless label.end_with?("open")

            c.replace(node.receiver ? node.receiver.location.start_offset...node.message_loc.end_offset : node.message_loc,
                      "IO.popen")
            c.remove(bar...(bar + 1))
          end
        end

        private

        def opener(node)
          receiver = constant_name(node.receiver)
          if node.name == :open
            return "open" if node.receiver.nil?

            "#{receiver}.open" if %w[Kernel URI].include?(receiver)
          elsif IO_METHODS.include?(node.name) && receiver == "IO"
            "IO.#{node.name}"
          end
        end

        # Offset of the leading "|" of a string literal, or nil.
        def pipe_offset(node)
          first =
            case node
            when Prism::StringNode then node
            when Prism::InterpolatedStringNode then node.parts.first
            end
          return unless first.is_a?(Prism::StringNode) && first.unescaped.start_with?("|")

          start = (first.content_loc || first.location).start_offset
          start if file.ruby_source.byteslice(start, 1) == "|"
        end
      end
    end
  end
end
