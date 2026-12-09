# frozen_string_literal: true

module DurableRubyUpgradeHelper
  # Finds files, inspects them, and works out their fixes in memory. It
  # writes nothing: pass the {Report} to {Writer.write} for that.
  #
  # @example Report only
  #   report = Runner.new(paths: ["app"]).run
  # @example Fix safe offenses and write files
  #   report = Runner.new(paths: ["."], fix: :safe).run
  #   Writer.write(report)
  class Runner
    # Passes per file; a fix can expose or unblock another.
    MAX_PASSES = 10
    # Ruby files, templates, and fixture YAML (which Rails runs through ERB).
    INCLUDE_GLOB = ["**/{*.rb,*.rake,*.ru,*.gemfile,*.erb,*.builder,Gemfile,Rakefile}", "**/fixtures/**/*.yml"].freeze
    # Which fixes a run applies: none, only safe ones, or safe and unsafe ones.
    FIX_LEVELS = %i[none safe unsafe].freeze

    # @return [Array<Class<Rule>>] the rules this run uses
    attr_reader :rules
    # @return [Versions] versions read from the project's files
    attr_reader :current

    # @param paths [Array<String>] files or directories to inspect. Inside a
    #   directory, symbolic links are skipped; a link named here is followed.
    # @param root [String] project root, for config, Gemfile.lock, and relative paths
    # @param fix [Symbol] one of {FIX_LEVELS}
    # @param config [Config, nil] defaults to the root's .ruby-upgrade-helper.yml
    # @param registry [Registry, nil] rules to choose from; defaults to {Registry.default}
    # @param selection [Hash] options for {Selection#initialize}: +target+,
    #   +from+, +only+, +except+, +modernize+, +phases+. The config's
    #   target, from, and modernize fill in what these leave open.
    # @raise [ConfigurationError] for bad config or unknown rules
    # @raise [ArgumentError] for an unknown fix level
    def initialize(paths: ["."], root: Dir.pwd, fix: :none, config: nil, registry: nil, **selection)
      raise ArgumentError, "fix: must be one of #{FIX_LEVELS.join(", ")}, not #{fix.inspect}" unless FIX_LEVELS.include?(fix)

      @paths = paths
      @root = File.expand_path(root)
      @fix = fix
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
    # @raise [ConfigurationError] if a path does not exist
    def run
      missing = @paths.reject { |path| File.exist?(path) }
      raise ConfigurationError, "no such file or directory: #{missing.join(", ")}" unless missing.empty?

      results = each_file.map { |path, relative| process(path, relative) }
      versions = Report::VersionContext.new(current: @current, target: @selection.target, from: @selection.from,
                                            at: evaluated_versions)
      Report.new(files: results, rules: rules, versions: versions, fix: @fix)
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
    # @raise [RuleError] if a rule raises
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
      Dir.glob(INCLUDE_GLOB, base: dir).uniq.sort.filter_map do |entry|
        path = clean_join(dir, entry)
        path unless File.symlink?(path) || @config.excluded?(relative_path(path))
      end
    end

    def process(path, relative)
      source = File.read(path, encoding: "UTF-8")
      return FileResult.new(path: path, error: "not valid UTF-8; skipped") unless source.valid_encoding?

      inspect_source(source, path: path, relative_path: relative)
    rescue RuleError => e
      FileResult.new(path: path, original_source: source, rule_error: e)
    end

    # Parses, inspects, and (when fixing) corrects one source string in memory.
    def inspect_source(source, path:, relative_path:)
      file = SourceFile.new(source, path: path, relative_path: relative_path, lockfiles: @lockfiles)
      return FileResult.new(path: path, original_source: source, error: syntax_error(file)) unless file.valid?

      offenses = @inspector.inspect_file(file)
      return FileResult.new(path: path, offenses: offenses, original_source: source) if @fix == :none

      fix_source(file, offenses)
    end

    def fix_source(file, offenses)
      current = file.source
      current_offenses = offenses
      error = nil

      MAX_PASSES.times do
        fixable = current_offenses.select { |o| o.fixable?(@fix) }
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

      fixes = FileResult::Fixes.new(remaining: current_offenses, corrected: corrected_offenses(offenses, current_offenses),
                                    corrected_source: current)
      FileResult.new(path: file.path, offenses: offenses, original_source: file.source, fixes: fixes, error: error)
    end

    # An original offense counts as corrected when it was fixable and nothing
    # matching it (same rule, same source text) survives.
    def corrected_offenses(original, remaining)
      left = remaining.map(&:match_key).tally
      original.select do |offense|
        if left[offense.match_key].to_i.positive?
          left[offense.match_key] -= 1
          false
        else
          offense.fixable?(@fix)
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
