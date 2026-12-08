# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActionController
      # +respond_with+ and class-level +respond_to+ moved to the responders gem in Rails 4.2.
      class RespondWith < Rule
        deprecated "4.2"
        removed "4.2"
        changelog(
          "5.0 actionpack: Remove respond_to/respond_with placeholder methods, this functionality has been extracted to the responders gem"
        )
        summary "respond_with and class-level respond_to need the responders gem."
        # Elsewhere respond_to(:x) is usually Object#respond_to? or RSpec's matcher.
        files "**/app/controllers/**/*.rb"

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.receiver.nil?
          return if locked_gem?("responders")

          if node.name == :respond_with
            add_offense(node.message_loc, message: "`respond_with` moved to the responders gem in Rails 4.2; " \
                                                   "add it to the Gemfile or use `respond_to do |format|`.")
          elsif node.name == :respond_to && node.block.nil? && !arguments(node).empty? &&
                arguments(node).all? { |a| a.is_a?(Prism::SymbolNode) }
            add_offense(node.message_loc, message: "Class-level `respond_to` moved to the responders gem in Rails 4.2.")
          end
        end
      end
    end
  end
end
