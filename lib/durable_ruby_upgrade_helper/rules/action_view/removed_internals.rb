# frozen_string_literal: true

require_relative "../support/method_renames"

module DurableRubyUpgradeHelper
  module Rules
    module ActionView
      # Template lookup APIs that Rails 6.0 deprecated and 6.1 removed. They
      # are mostly used by gems that render outside a request (PDF, mail and
      # component libraries). Template#formats, #variants, #refresh,
      # #updated_at and #virtual_path= are left out: their names are too
      # common to tell a Template receiver from a model.
      class RemovedInternals < Support::MethodRenames
        summary "Replace Action View lookup APIs removed in Rails 6.1."
        changelog(
          "6.1 actionview: Remove deprecated find_all_anywhere from ActionView::Resolver",
          "6.1 actionview: Remove deprecated find_file from ActionView::PathSet and ActionView::ViewPaths",
          "6.1 actionview: Remove deprecated rendered_format from ActionView::LookupContext",
          "6.1 actionview: Remove deprecated support to calling ActionView::ViewPaths#with_fallback with a block",
          "6.1 actionview: Remove deprecated pattern argument in ActionView::Template::PathResolver",
          "6.1 actionview: Remove deprecated updated_at argument required on ActionView::Template#initialize",
          "6.1 actionview: Make locals argument required on ActionView::Template#initialize"
        )

        LOOKUP = ->(receiver) { receiver&.slice&.match?(/lookup_context|view_paths/) }
        WITH_BLOCK = ->(node) { node.block.is_a?(Prism::BlockNode) }
        RESOLVER = ->(receiver) { receiver&.slice&.match?(/(?:\A|::)(?:Optimized)?FileSystemResolver\z/) }
        PATH_RESOLVER = ->(receiver) { receiver&.slice&.match?(/(?:\A|::)PathResolver\z/) }
        # ActionView::Template.new without locals:, or with updated_at:.
        TEMPLATE_ARGS = lambda do |node|
          hashes = (node.arguments ? node.arguments.arguments : []).grep(Prism::KeywordHashNode)
          keys = hashes.flat_map { |hash| hash.elements.grep(Prism::AssocNode).map { |e| e.key.slice.delete_suffix(":") } }
          !keys.include?("locals") || keys.include?("updated_at")
        end

        rename :find_all_anywhere, receiver: :any, deprecated: "6.0", removed: "6.1",
                                   hint: "use `find_all`; files outside the view paths are no longer returned"
        rename :find_file, receiver: LOOKUP, deprecated: "6.0", removed: "6.1", hint: "use `find` (`find_template`)"
        %i[rendered_format rendered_format=].each do |name|
          rename name, receiver: LOOKUP, deprecated: "6.0", removed: "6.1",
                       hint: "use the controller's `rendered_format`, or `formats.first` on the lookup context"
        end
        rename :with_fallbacks, receiver: :any, match: WITH_BLOCK, deprecated: "6.0", removed: "6.1",
                                hint: "call methods on the lookup context `with_fallbacks` returns instead of " \
                                      "passing a block"
        rename :new, receiver: RESOLVER, args: 2, deprecated: "6.0", removed: "6.1",
                     hint: "a custom path pattern is no longer supported; implement a Resolver subclass"
        rename :new, receiver: PATH_RESOLVER, args: 1, deprecated: "6.0", removed: "6.1",
                     hint: "a custom path pattern is no longer supported; implement a Resolver subclass"
        rename :new, receiver: "ActionView::Template", match: TEMPLATE_ARGS, deprecated: "6.0", removed: "6.1",
                     hint: "pass `locals:` (an array of local names) and drop `updated_at:`"
      end
    end
  end
end
