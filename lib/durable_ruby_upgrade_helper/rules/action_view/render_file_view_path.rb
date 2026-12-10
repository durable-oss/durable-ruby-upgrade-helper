# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActionView
      # +render file:+ used to fall back to the view paths, so
      # +render file: "posts/show"+ found app/views/posts/show. Rails 6.0
      # deprecated that and 6.1 raises ArgumentError unless the path names an
      # existing file (absolute, or relative to the working directory, which
      # is Rails.root under a server).
      #
      # A relative path that does not start in a directory at the app root is
      # reported; one with no extension is rewritten to +render template:+,
      # which is what the fallback did. That fix is unsafe because a file at
      # that path relative to the working directory, if one exists, wins.
      class RenderFileViewPath < Rule
        deprecated "6.0", changelog: "actionview: render file: should be given the absolute path to a file " \
                                     "(deprecation warning, no CHANGELOG entry)"
        removed "6.1", changelog: "actionview: Remove deprecated support to passing relative paths to render file:"
        summary "render file: needs a real file path since Rails 6.1; use render template: for views."
        autocorrect :unsafe

        # Top-level directories of a Rails app; paths starting here name real files.
        ROOT_DIRS = %w[app bin config db lib log public spec storage test tmp vendor].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless %i[render render_to_string].include?(node.name) && (node.receiver.nil? || node.receiver.slice == "controller")

          pair = find_pair(keyword_hash(node) || hash_argument(node), "file")
          value = pair&.value
          return unless value.is_a?(Prism::StringNode) && view_path?(value.unescaped)

          name = value.unescaped
          add_offense(value, message: "`render file: #{value.slice}` raises from Rails 6.1 unless that file exists " \
                                      "relative to the working directory; use `template:` for a view.") do |c|
            next if File.extname(name) != ""

            c.replace(pair.key, pair.key.is_a?(Prism::SymbolNode) && pair.key.slice.end_with?(":") ? "template:" : ":template")
          end
        end

        private

        def hash_argument(node)
          arg = arguments(node).first
          arg if arg.is_a?(Prism::HashNode)
        end

        def view_path?(name)
          !name.empty? && !name.start_with?("/", "./", "../", "~") && !ROOT_DIRS.include?(name.split("/").first)
        end
      end
    end
  end
end
