# frozen_string_literal: true

module DurableRubyUpgradeHelper
  # A parsed Ruby file plus the information rules need about it.
  class SourceFile
    DISABLE_PATTERN = %r{ruby-upgrade-helper:disable(?:\s+(?<rules>[\w/]+(?:\s*,\s*[\w/]+)*))?}

    # @return [String] path on disk (may not exist for in-memory sources)
    attr_reader :path
    # @return [String] path relative to the project root, used for rule file patterns
    attr_reader :relative_path
    # @return [String] the file's contents
    attr_reader :source
    # @return [String] what Prism parsed: +source+ itself, or for ERB the
    #   embedded Ruby at the same offsets
    attr_reader :ruby_source
    # @return [Prism::ParseResult]
    attr_reader :result

    # @param source [String]
    # @param path [String]
    # @param relative_path [String]
    # @param lockfiles [Lockfiles] lockfile lookups shared across a run;
    #   defaults to lookups bounded by the current directory
    def initialize(source, path: "(string)", relative_path: path, lockfiles: nil)
      @source = source
      @path = path
      @relative_path = relative_path
      @lockfiles = lockfiles
      @ruby_source = erb? ? Erb.to_ruby(source) : source
      @result = parse
      @lines = source.lines
    end

    # @return [Boolean] whether the file is an ERB template; fixture YAML
    #   counts, since Rails runs it through ERB
    def erb?
      path.end_with?(".erb") || path.match?(%r{(\A|/)fixtures/.*\.yml\z})
    end

    # @return [Boolean] whether the file is a view template (ERB or Builder),
    #   compiled into a method body, where +yield+ is legal
    def template?
      erb? || path.end_with?(".builder")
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

    # @return [Boolean] whether Prism parsed the file without errors
    def valid?
      errors.empty?
    end

    # Parse errors, ignoring +yield+ at the top level of a template.
    # @return [Array<Prism::ParseError>]
    def errors
      template? ? result.errors.reject { |e| e.type == :invalid_yield } : result.errors
    end

    # @return [Prism::ProgramNode]
    def ast
      result.value
    end

    # @param number [Integer] 1-based line number
    # @return [String] the line without its newline
    def line(number)
      (@lines[number - 1] || "").chomp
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

    # Yields every node in the tree, depth first, in source order.
    #
    # @yieldparam node [Prism::Node]
    # @return [void]
    def each_node
      stack = [ast]
      until stack.empty?
        node = stack.pop
        yield node
        stack.concat(node.compact_child_nodes.reverse)
      end
    end

    private

    def lockfiles
      @lockfiles ||= Lockfiles.new(Dir.pwd)
    end

    # Templates are scripts in a method body: +yield+ is legal there.
    def parse
      return Prism.parse(@ruby_source, filepath: path) unless template?

      Prism.parse(@ruby_source, filepath: path, partial_script: true)
    rescue ArgumentError
      Prism.parse(@ruby_source, filepath: path)
    end

    def disabled_lines
      @disabled_lines ||= begin
        comments =
          if erb?
            @lines.each_with_index.map { |text, i| [i + 1, text] }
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
