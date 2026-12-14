# frozen_string_literal: true

module DurableRubyUpgradeHelper
  # A parsed Ruby file or template plus what rules need to know about it:
  # the Gemfile.lock that governs it and its disable comments. Parsing and
  # the ERB transform come from DurableRubyCodeEdit::Document.
  class SourceFile < DurableRubyCodeEdit::Document
    DISABLE_PATTERN = %r{ruby-upgrade-helper:disable(?:\s+(?<rules>[\w/]+(?:\s*,\s*[\w/]+)*))?}

    # @return [String] path relative to the project root, used for rule file patterns
    attr_reader :relative_path

    # @param source [String]
    # @param path [String]
    # @param relative_path [String]
    # @param lockfiles [Lockfiles] lockfile lookups shared across a run;
    #   defaults to lookups bounded by the current directory
    def initialize(source, path: "(string)", relative_path: path, lockfiles: nil)
      @relative_path = relative_path
      @lockfiles = lockfiles
      super(source, path: path)
    end

    # @return [Boolean] whether the file is an ERB template; fixture YAML
    #   counts, since Rails runs it through ERB
    def erb?
      super || path.match?(%r{(\A|/)fixtures/.*\.yml\z})
    end

    # @return [String, nil] the Gemfile.lock governing this file: the nearest
    #   one in its directory or a parent, within the project root
    def lockfile
      lockfiles.lockfile_for(path)
    end

    # @return [Boolean] whether Bundler governs this file (a Gemfile.lock, or
    #   a Gemfile not yet bundled)
    def bundler?
      lockfiles.bundled?(path)
    end

    # @param name [String] a gem name
    # @return [Boolean] whether {#lockfile} locks +name+ (with no lockfile:
    #   whether the Gemfile or a gemspec declares it)
    def locked_gem?(name)
      lockfiles.locked?(path, name)
    end

    # Whether a trailing +# ruby-upgrade-helper:disable [RuleId, ...]+ comment
    # on +line+ silences +rule_id+.
    #
    # @param rule_id [String]
    # @param line [Integer]
    # @return [Boolean]
    def disabled?(rule_id, line)
      rules = disabled_lines[line]
      return false unless rules

      rules == :all || rules.include?(rule_id)
    end

    private

    def lockfiles
      @lockfiles ||= Lockfiles.new(Dir.pwd)
    end

    def disabled_lines
      @disabled_lines ||= begin
        comments =
          if erb?
            source.lines.each_with_index.map { |text, i| [i + 1, text] }
          else
            result.comments.map { |c| [c.location.start_line, c.location.slice] }
          end
        comments.each_with_object({}) do |(line, text), map|
          match = DISABLE_PATTERN.match(text)
          next unless match

          map[line] = match[:rules] ? match[:rules].split(/[\s,]+/).reject(&:empty?) : :all
        end
      end
    end
  end
end
