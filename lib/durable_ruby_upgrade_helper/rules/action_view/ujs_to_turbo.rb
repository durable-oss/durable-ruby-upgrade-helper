# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActionView
      # Rails 7.0 apps use Turbo instead of rails-ujs by default.
      class UjsToTurbo < Rule
        deprecated "7.0"
        summary "Use Turbo data attributes instead of rails-ujs ones."
        category :modernization
        autocorrect :unsafe

        LINK_HELPERS = %i[link_to link_to_if link_to_unless].freeze
        SUBMIT_HELPERS = %i[submit_tag submit button_tag].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          hash = options_hash(node)
          return unless hash

          if LINK_HELPERS.include?(node.name)
            link_method(node, hash)
            rename_data_key(hash, "confirm", "turbo_confirm")
            rename_attribute(hash, "data-method", "data-turbo-method")
            rename_attribute(hash, "data-confirm", "data-turbo-confirm")
          elsif node.name == :button_to
            button_confirm(hash)
            rename_data_key(hash, "disable_with", "turbo_submits_with")
          elsif SUBMIT_HELPERS.include?(node.name)
            rename_data_key(hash, "disable_with", "turbo_submits_with")
            rename_attribute(hash, "data-disable-with", "data-turbo-submits-with")
          end
        end

        private

        # "data-confirm" => ... written as a string attribute name.
        def rename_attribute(hash, old_name, new_name)
          pair = pairs(hash).find { |p| p.key.is_a?(Prism::StringNode) && p.key.unescaped == old_name }
          return unless pair

          add_offense(pair.key, message: "Under Turbo, use `#{new_name}` instead of `#{old_name}`.") do |c|
            c.replace(pair.key.content_loc, new_name)
          end
        end

        def link_method(_node, hash)
          pair = find_pair(hash, "method")
          return unless pair

          add_offense(pair, message: "Under Turbo, `method:` on links needs `data: { turbo_method: ... }` " \
                                     "(rails-ujs is not loaded by default since Rails 7.0).") do |c|
            move_into_data(c, hash, [[pair, "turbo_method"]])
          end
        end

        # button_to renders a form, and Turbo reads data-turbo-confirm from the
        # form, not the button: data: { confirm: } becomes form: { data: { turbo_confirm: } }.
        # An existing form: option is left for a person to merge.
        def button_confirm(hash)
          data = find_pair(hash, "data")
          pair = data && data.value.is_a?(Prism::HashNode) && find_pair(data.value, "confirm")
          return unless pair

          add_offense(pair.key, message: "Under Turbo, `button_to` takes `form: { data: { turbo_confirm: ... } }`; " \
                                         "the confirmation belongs on the form, not the button.") do |c|
            next if find_pair(hash, "form")

            form = "form: { data: { turbo_confirm: #{pair.value.slice} } }"
            if data.value.elements.size == 1
              c.replace(data, form)
            else
              remove_list_element(c, data.value.elements, pair)
              c.insert_after(hash.elements.last, ", #{form}")
            end
          end
        end

        def rename_data_key(hash, old_key, new_key)
          data = find_pair(hash, "data")
          pair = data && find_pair(data.value, old_key)
          return unless pair

          add_offense(pair.key, message: "Under Turbo, use `data: { #{new_key}: ... }` instead of `#{old_key}:`.") do |c|
            rename_key(c, pair, new_key)
          end
        end
      end
    end
  end
end
