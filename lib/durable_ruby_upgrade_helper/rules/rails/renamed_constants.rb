# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Rails
      # Constants Rails renamed or removed.
      class RenamedConstants < Rule
        versions_per_offense true
        deprecated "2.3"
        changelog(
          "3.1 activesupport: ActiveSupport::SecureRandom is deprecated in favor of Ruby's SecureRandom",
          "3.1 activerecord: Fixtures is deprecated in favor of ActiveRecord::Fixtures",
          "4.0 activesupport: active_support.rb no longer autoloads BufferedLogger, so a bare reference raises NameError",
          "4.0 actionpack: Deprecated ActionController::IntegrationTest / Request / Response / Routing / ... in favour of ActionDispatch",
          "4.1 actionpack: Remove deprecated constants from Action Controller",
          "5.0 activesupport: Deprecate MissingSourceFile in favor of LoadError",
          "5.1 activesupport: Remove deprecated constant MissingSourceFile",
          "5.1 activesupport: Soft-deprecated the top-level HashWithIndifferentAccess constant",
          "4.0 activesupport: BufferedLogger is deprecated. Use ActiveSupport::Logger",
          "4.0 activesupport: Deprecate ActiveSupport::BasicObject in favor of ActiveSupport::ProxyObject",
          "4.0 activesupport: Remove meaningless ActiveSupport::FrozenObjectError, which was just an alias of RuntimeError",
          "4.1 activesupport: Remove deprecated BufferedLogger, use ActiveSupport::Logger instead",
          "4.1 activesupport: Remove deprecated ActiveSupport::BasicObject, use ActiveSupport::ProxyObject instead",
          "5.0 actionpack: Accessing mime types via constants like Mime::HTML is deprecated",
          "5.0 activesupport: Removed ActiveSupport::Concurrency::Latch, superseded by Concurrent::CountDownLatch",
          "5.0 railties: Remove deprecated RAILS_CACHE constant",
          "5.1 actionpack: Remove deprecated access to mime types through constants",
          "5.1 actionpack: Deprecate ActionDispatch::ParamsParser::ParseError in favor of ActionDispatch::Http::Parameters::ParseError",
          "5.1 activesupport: Remove deprecated class ActiveSupport::Concurrency::Latch",
          "5.2 actionpack: Remove deprecated ActionController::ParamsParser::ParseError",
          "6.0 actionpack: Deprecate ActionDispatch::Http::ParameterFilter in favor of ActiveSupport::ParameterFilter",
          "6.0 activesupport: Deprecate the use of LoggerSilence in favor of ActiveSupport::LoggerSilence",
          "6.1 actionpack: Remove deprecated ActionDispatch::Http::ParameterFilter",
          "6.1 activesupport: Remove deprecated LoggerSilence constant",
          "7.1 railties: Deprecate Rails::Generators::Testing::Behaviour in favor of Rails::Generators::Testing::Behavior",
          "7.2 activerecord: The constant ActiveRecord::ImmutableRelation has been deprecated",
          "7.2 activesupport: Deprecate ActiveSupport::ProxyObject in favor of Ruby's built-in BasicObject",
          "7.2 railties: Remove deprecated Rails::Generators::Testing::Behaviour",
          "8.0 activerecord: Delete the deprecated constant ActiveRecord::ImmutableRelation",
          "8.0 activesupport: Remove deprecated ActiveSupport::ProxyObject"
        )
        summary "Replace constants that Rails renamed or removed."
        autocorrect :safe

        # old name => [replacement, deprecated in, removed in (nil: soft deprecation)]
        CONSTANTS = {
          "RAILS_ENV" => ["Rails.env", "2.3", "3.0"],
          "RAILS_ROOT" => ["Rails.root", "2.3", "3.0"],
          "RAILS_DEFAULT_LOGGER" => ["Rails.logger", "2.3", "3.0"],
          "Fixtures" => ["ActiveRecord::Fixtures", "3.1", "3.2"],
          "ActiveRecord::Fixtures" => ["ActiveRecord::FixtureSet", "4.0", nil],
          "ActiveSupport::SecureRandom" => ["SecureRandom", "3.1", "3.2"],
          "ActionController::Integration" => ["ActionDispatch::Integration", "4.0", "4.1"],
          "ActionController::IntegrationTest" => ["ActionDispatch::IntegrationTest", "4.0", "4.1"],
          "ActionController::PerformanceTest" => ["ActionDispatch::PerformanceTest", "4.0", "4.1"],
          "ActionController::AbstractRequest" => ["ActionDispatch::Request", "4.0", "4.1"],
          "ActionController::Request" => ["ActionDispatch::Request", "4.0", "4.1"],
          "ActionController::AbstractResponse" => ["ActionDispatch::Response", "4.0", "4.1"],
          "ActionController::Response" => ["ActionDispatch::Response", "4.0", "4.1"],
          "ActionController::Routing" => ["ActionDispatch::Routing", "4.0", "4.1"],
          "MissingSourceFile" => ["LoadError", "5.0", "5.1"],
          "HashWithIndifferentAccess" => ["ActiveSupport::HashWithIndifferentAccess", "5.1", nil],
          "ActiveSupport::BufferedLogger" => ["ActiveSupport::Logger", "4.0", "4.0"],
          "ActiveSupport::BasicObject" => ["ActiveSupport::ProxyObject", "4.0", "4.1"],
          "ActiveSupport::FrozenObjectError" => ["RuntimeError", "4.0", "4.0"],
          "RAILS_CACHE" => ["Rails.cache", "5.0", "5.0"],
          "ActiveSupport::Concurrency::Latch" => ["Concurrent::CountDownLatch", "5.0", "5.1"],
          "ActionDispatch::ParamsParser::ParseError" => ["ActionDispatch::Http::Parameters::ParseError", "5.1", "5.2"],
          "ActionController::ParamsParser::ParseError" => ["ActionDispatch::Http::Parameters::ParseError", "5.1", "5.2"],
          "ActionDispatch::Http::ParameterFilter" => ["ActiveSupport::ParameterFilter", "6.0", "6.1"],
          "LoggerSilence" => ["ActiveSupport::LoggerSilence", "6.0", "6.1"],
          "Rails::Generators::Testing::Behaviour" => ["Rails::Generators::Testing::Behavior", "7.1", "7.2"],
          "ActiveRecord::ImmutableRelation" => ["ActiveRecord::UnmodifiableRelation", "7.2", "8.0"],
          "ActiveSupport::ProxyObject" => ["BasicObject", "7.2", "8.0"]
        }.merge(
          # Mime::HTML => Mime[:html], for the types Rails registers by default.
          %i[html text js css ics csv vcf vtt png jpeg gif bmp tiff svg mpeg mp3 ogg m4a webm mp4 otf ttf woff
             woff2 xml rss atom yaml multipart_form url_encoded_form json pdf zip gzip].to_h do |type|
            ["Mime::#{type.upcase}", ["Mime[:#{type}]", "5.0", "5.1"]]
          end
        ).freeze

        # @param file [SourceFile]
        def initialize(file)
          super
          @definitions = {}.compare_by_identity
        end

        # @param node [Prism::ClassNode]
        # @return [void]
        def on_class(node)
          @definitions[node.constant_path] = true
        end

        # @param node [Prism::ModuleNode]
        # @return [void]
        def on_module(node)
          @definitions[node.constant_path] = true
        end

        # @param node [Prism::ConstantReadNode]
        # @return [void]
        def on_constant_read(node)
          check(node)
        end

        # @param node [Prism::ConstantPathNode]
        # @return [void]
        def on_constant_path(node)
          check(node)
        end

        private

        def check(node)
          return if @definitions[node]

          name = constant_name(node)
          replacement, deprecated, removed = CONSTANTS[name]
          return unless replacement

          status = removed ? "was removed in Rails #{removed}" : "is deprecated since Rails #{deprecated}"
          add_offense(node, message: "`#{name}` #{status}; use `#{replacement}`.",
                            deprecated_in: deprecated, removed_in: removed) do |c|
            prefix = node.slice.start_with?("::") && replacement.include?("::") ? "::" : ""
            c.replace(node, "#{prefix}#{replacement}")
          end
        end
      end
    end
  end
end
