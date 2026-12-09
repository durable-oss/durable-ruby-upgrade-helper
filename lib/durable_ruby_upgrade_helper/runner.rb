# frozen_string_literal: true

module DurableRubyUpgradeHelper
  # Finds files, inspects them, and optionally fixes them.
  #
  # @example Report only
  #   report = Runner.new(paths: ["app"]).run
  # @example Fix safe offenses and write files
  #   report = Runner.new(paths: ["."], fix: true).run
  class Runner
    # Passes per file; a fix can expose or unblock another.
    MAX_PASSES = 10
    INCLUDE_GLOB = "**/{*.rb,*.rake,*.ru,*.gemfile,*.erb,Gemfile,Rakefile}"

    # @return [Array<Class<Rule>>] the rules this run uses
    attr_reader :rules
    # @return [Versions] versions read from the project's files
    attr_reader :current

    # @param paths [Array<String>] files or directories to inspect. Inside a
    #   directory, symbolic links are skipped; a link named here is followed.
    # @param root [String] project root, for config, Gemfile.lock, and relative paths
    # @param fix [Boolean] apply automatic fixes
    # @param unsafe [Boolean] also apply fixes that may change behavior
    # @param write [Boolean] write fixed files to disk (false for --diff)
    # @param config [Config, nil] defaults to the root's .ruby-upgrade-helper.yml
    # @param registry [Registry, nil] rules to choose from; defaults to {Registry.default}
    # @param selection [Hash] options for {Selection#initialize}: +target+,
    #   +from+, +only+, +except+, +modernize+, +phases+. The config's
    #   target, from, and modernize fill in what these leave open.
    # @raise [ConfigurationError] for bad config or unknown rules
    def initialize(paths: ["."], root: Dir.pwd, fix: false, unsafe: false, write: true, config: nil, registry: nil,
                   **selection)
      @paths = paths
      @root = File.expand_path(root)
      @fix = fix
      @unsafe = unsafe
      @write = write
      @registry = registry || Registry.default
      @config = config || Config.load(root: @root, registry: @registry)
      @selection = Selection.new(**selection).under(@config)
      @current = Versions.detect(@root)
      @lockfile = File.file?(File.join(@root, "Gemfile.lock"))
      @rules = select_rules
      @inspector = Inspector.new(@rules, config: @config, selection: @selection, at: evaluated_versions)
      @lockfiles = Lockfiles.new(@root)
    end

    # @return [Report]
    # @raise [ConfigurationError] if a path does not exist; raised before any
    #   file is read or written
    def run
      missing = @paths.reject { |path| File.exist?(path) }
      raise ConfigurationError, "no such file or directory: #{missing.join(", ")}" unless missing.empty?

      results = each_file.map { |path, relative| process(path, relative) }
      Report.new(files: results, rules: rules, current: @current, at: evaluated_versions,
                 target: @selection.target, from: @selection.from, fix: @fix, write: @write)
    end

    # The versions phases are judged against, by subject: the target when
    # given, else the version the project runs (Gemfile.lock, .ruby-version);
    # a subject with neither counts as its latest release.
    # @return [Versions]
    def evaluated_versions
      @current.merge(@selection.target)
    end

    # Inspects (and fixes, if enabled) a source string without touching disk.
    #
    # @param source [String]
    # @param path [String] display path, also matched against rule file patterns
    # @return [FileResult]
    def process_source(source, path: "app/models/example.rb")
      inspect_source(source, path: path, relative_path: path.delete_prefix("/"))
    end

    private

    def select_rules
      selected = @selection.only.empty? ? @registry.all : @selection.only.map { |id| @registry.find(id) }
      selected -= @selection.except.map { |id| @registry.find(id) }
      if @selection.only.empty?
        selected = selected.select { |rule| @config.enabled?(rule) && uses_subject?(rule.subject) }
        selected = selected.reject(&:modernization?) unless @selection.modernize?
      end
      selected.select do |rule|
        limit = @selection.target.gem_version(rule.subject)
        limit.nil? || rule.gem_version <= limit
      end
    end

    # Ruby always applies. A gem (Rails included) applies when Gemfile.lock
    # has it, when there is no Gemfile.lock to tell, or when --target or
    # --from names it.
    def uses_subject?(subject)
      subject == "ruby" || !@lockfile || @current.key?(subject) ||
        @selection.target.key?(subject) || @selection.from.key?(subject)
    end

    def each_file
      return enum_for(:each_file) unless block_given?

      seen = {}
      @paths.each do |arg|
        candidates = File.directory?(arg) ? directory_files(arg) : [arg]
        candidates.each do |path|
          next if seen[path]

          seen[path] = true
          yield path, relative_path(path)
        end
      end
    end

    # Files under +dir+ that the config does not exclude. Symbolic links are
    # skipped: a link inside the project can point outside it, and --fix
    # would write through it.
    def directory_files(dir)
      Dir.glob(INCLUDE_GLOB, base: dir).sort.filter_map do |entry|
        path = clean_join(dir, entry)
        path unless File.symlink?(path) || @config.excluded?(relative_path(path))
      end
    end

    def process(path, relative)
      source = File.read(path, encoding: "UTF-8")
      return FileResult.new(path: path, error: "not valid UTF-8; skipped") unless source.valid_encoding?

      result = inspect_source(source, path: path, relative_path: relative)
      File.write(path, result.corrected_source) if @fix && @write && result.changed?
      result
    end

    # Parses, inspects, and (with fix) corrects one source string in memory.
    def inspect_source(source, path:, relative_path:)
      file = SourceFile.new(source, path: path, relative_path: relative_path, lockfiles: @lockfiles)
      return FileResult.new(path: path, original_source: source, error: syntax_error(file)) unless file.valid?

      offenses = @inspector.inspect_file(file)
      return FileResult.new(path: path, offenses: offenses, original_source: source) unless @fix

      fix_source(file, offenses)
    end

    def fix_source(file, offenses)
      current = file.source
      current_offenses = offenses
      error = nil

      MAX_PASSES.times do
        fixable = current_offenses.select { |o| o.fixable?(unsafe: @unsafe) }
        break if fixable.empty?

        candidate, = Corrector.apply(current, fixable)
        break if candidate == current

        parsed = SourceFile.new(candidate, path: file.path, relative_path: file.relative_path, lockfiles: @lockfiles)
        unless parsed.valid?
          error = "a fix produced invalid Ruby; stopped fixing this file (#{syntax_error(parsed)})"
          break
        end

        current = candidate
        current_offenses = @inspector.inspect_file(parsed)
      end

      mark_corrected(offenses, current_offenses)
      FileResult.new(path: file.path, offenses: offenses, remaining: current_offenses,
                     original_source: file.source, corrected_source: current, error: error)
    end

    # An original offense counts as corrected when it was fixable and nothing
    # matching it (same rule, same source text) survives.
    def mark_corrected(original, remaining)
      left = remaining.map(&:match_key).tally
      original.each do |offense|
        if left[offense.match_key].to_i.positive?
          left[offense.match_key] -= 1
        else
          offense.corrected = offense.fixable?(unsafe: @unsafe)
        end
      end
    end

    def syntax_error(file)
      error = file.errors.first
      what = file.erb? ? "could not parse embedded Ruby" : "syntax error"
      "#{what} at line #{error.location.start_line}: #{error.message}; skipped"
    end

    def clean_join(dir, entry)
      dir == "." ? entry : File.join(dir.chomp("/"), entry)
    end

    def relative_path(path)
      expanded = File.expand_path(path)
      if expanded.start_with?("#{@root}/")
        expanded.delete_prefix("#{@root}/")
      else
        expanded.delete_prefix("/")
      end
    end
  end
end
