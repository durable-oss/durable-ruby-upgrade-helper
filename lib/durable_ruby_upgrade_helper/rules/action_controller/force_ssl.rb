# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActionController
      # The controller-level +force_ssl+ macro was deprecated in Rails 6.0 and
      # removed in 6.1 in favor of +config.force_ssl+. There is no automatic
      # fix: the config setting covers the whole application, so a controller
      # that used +only:+, +except:+ or +if:+ needs a decision about scope.
      class ForceSsl < Rule
        deprecated "6.0", changelog: "actionpack: Controller level force_ssl has been deprecated in favor of " \
                                     "config.force_ssl"
        removed "6.1", changelog: "actionpack: Remove deprecated force_ssl at the controller level"
        summary "Replace the controller-level force_ssl with config.force_ssl = true."
        files "**/app/controllers/**/*.rb"

        # @param file [SourceFile]
        def initialize(file)
          super
          @method_bodies = []
        end

        # @param node [Prism::DefNode]
        # @return [void]
        def on_def(node)
          @method_bodies << (node.location.start_offset...node.location.end_offset)
        end

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :force_ssl && node.receiver.nil?
          return if @method_bodies.any? { |range| range.cover?(node.location.start_offset) }

          add_offense(node, message: message(node))
        end

        private

        def message(node)
          text = "Controller-level `force_ssl` was removed in Rails 6.1; set `config.force_ssl = true` in " \
                 "config/environments/production.rb."
          return text unless keyword_hash(node)

          "#{text} It applies to every request, so the `only:`/`except:`/`if:` scoping here does not carry over; " \
            "exclude paths with `config.ssl_options = { redirect: { exclude: ->(request) { ... } } }`."
        end
      end
    end
  end
end
