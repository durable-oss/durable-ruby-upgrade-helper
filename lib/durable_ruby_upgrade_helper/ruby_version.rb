# frozen_string_literal: true

module DurableRubyUpgradeHelper
  # Works out which Ruby a project runs from its files.
  #
  # @example
  #   RubyVersion.detect("path/to/app") # => "3.3.6"
  module RubyVersion
    # Reads Ruby from the lockfile's RUBY VERSION, .ruby-version,
    # .tool-versions, or the Gemfile's +ruby+ line, in that order.
    #
    # @param root [String] project root
    # @param lock_text [String, nil] the Gemfile.lock's contents, when the
    #   caller has already read it
    # @return [String, nil] nil when no file names a Ruby
    def self.detect(root, lock_text = nil)
      lock_text ||= read(root, "Gemfile.lock")
      lock_text.to_s[/^RUBY VERSION\n\s+ruby (\d[\d.]*)/, 1] ||
        read(root, ".ruby-version").to_s[/\A\s*(?:ruby-)?(\d+(?:\.\d+)*)/, 1] ||
        read(root, ".tool-versions").to_s[/^ruby\s+(\d+(?:\.\d+)*)/, 1] ||
        read(root, "Gemfile").to_s[/^\s*ruby\s*\(?\s*["'](?:~>\s*|>=\s*)?(\d+(?:\.\d+)*)/, 1]
    end

    def self.read(root, file)
      path = File.join(root, file)
      File.file?(path) ? File.read(path) : nil
    end
    private_class_method :read
  end
end
