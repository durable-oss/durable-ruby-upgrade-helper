# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActiveRecord
      # Dirty tracking inside after-callbacks changed meaning in Rails 5.1.
      class DirtyInAfterCallbacks < Rule
        deprecated "5.1"
        removed "5.2"
        summary "Use saved_change_to_* and friends inside after callbacks."
        autocorrect :unsafe
        files "**/app/models/**/*.rb"

        CALLBACKS = %i[after_create after_update after_save after_commit after_create_commit after_update_commit
                       after_save_commit].freeze
        FIXED = {
          "changes" => "saved_changes",
          "changed?" => "saved_changes?",
          "changed" => "saved_changes.keys",
          "changed_attributes" => "saved_changes.transform_values(&:first)"
        }.freeze
        PATTERNS = [
          [/\A(\w+)_changed\?\z/, '\1', "saved_change_to_%s?"],
          [/\A(\w+)_change\z/, '\1', "saved_change_to_%s"],
          [/\A(\w+)_was\z/, '\1', "%s_before_last_save"]
        ].freeze

        # @param node [Prism::ClassNode]
        # @return [void]
        def on_class(node)
          statements = node.body&.body || []
          names = []
          bodies = []
          statements.each do |statement|
            unless statement.is_a?(Prism::CallNode) && statement.receiver.nil? && CALLBACKS.include?(statement.name)
              next
            end

            arguments(statement).each { |arg| collect(arg, names, bodies) }
            bodies << statement.block if statement.block
          end
          statements.each do |statement|
            bodies << statement.body if statement.is_a?(Prism::DefNode) && statement.receiver.nil? &&
                                        names.include?(statement.name.to_s)
          end
          bodies.compact.each { |body| scan(body) }
        end

        private

        def collect(arg, names, bodies)
          case arg
          when Prism::SymbolNode then names << arg.unescaped
          when Prism::LambdaNode then bodies << arg.body
          when Prism::KeywordHashNode
            pairs(arg).each { |pair| collect(pair.value, names, bodies) if %w[if unless].include?(key_name(pair)) }
          when Prism::ArrayNode then arg.elements.each { |e| collect(e, names, bodies) }
          end
        end

        def scan(node)
          return if node.is_a?(Prism::DefNode)

          check(node) if node.is_a?(Prism::CallNode)
          node.compact_child_nodes.each { |child| scan(child) }
        end

        def check(node)
          return unless node.receiver.nil? || node.receiver.is_a?(Prism::SelfNode)
          return if node.block || node.name.to_s.start_with?("saved_change", "will_save")

          name = node.name.to_s
          replacement = FIXED[name] if node.arguments.nil?
          replacement ||= PATTERNS.each do |pattern, group, template|
            match = pattern.match(name)
            break format(template, name.sub(pattern, group)) if match
          end
          return unless replacement.is_a?(String)

          add_offense(node.message_loc, message: "Inside after callbacks `#{name}` describes the next save since " \
                                                 "Rails 5.1; use `#{replacement}`.") do |c|
            c.replace(node.message_loc, replacement)
          end
        end
      end
    end
  end
end
