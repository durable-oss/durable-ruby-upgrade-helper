# frozen_string_literal: true

module DurableRailsUpgradeHelper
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

    # @param paths [Array<String>] files or directories to inspect
    # @param root [String] project root, for config, Gemfile.lock, and relative paths
    # @param fix [Boolean] apply automatic fixes
    # @param unsafe [Boolean] also apply fixes that may change behavior
    # @param write [Boolean] write fixed files to disk (false for --diff)
    # @param target [String, nil] only run rules for Rails versions up to this one
    # @param only [Array<String>] run just these rules
    # @param except [Array<String>] skip these rules
    # @param from [String, nil] the Rails version the app runs today; skips
    #   patterns that version already removed
    # @param phases [Array<Symbol>] which phases to report and fix: :removed
    #   (broken at the evaluated version), :deprecated (warns), :upcoming
    # @param modernize [Boolean] also run rules for code that works but is outdated
    # @param config [Config, nil] defaults to the root's .rails-upgrade-helper.yml
    # @raise [ConfigurationError] for bad config or unknown rules
    def initialize(paths: ["."], root: Dir.pwd, fix: false, unsafe: false, write: true,
                   target: nil, only: [], except: [], modernize: false, from: nil, phases: Lifecycle::PHASES, config: nil)
      @paths = paths
      @root = File.expand_path(root)
      @fix = fix
      @unsafe = unsafe
      @write = write
      @config = config || Config.load(root: @root)
      @target = target || @config.target
      @modernize = modernize || @config.modernize
      @from = from || @config.from
      @rules = select_rules(only, except)
      @rails_version = detect_rails_version
      @inspector = Inspector.new(@rules, config: @config, target: @target, from: @from,
                                         at: evaluated_version, phases: phases)
    end

    # @return [Report]
    def run
      results = each_file.map { |path, relative| process(path, relative) }
      Report.new(files: results, rules: rules, rails_version: @rails_version, at: evaluated_version,
                 target: @target, from: @from, fix: @fix, write: @write)
    end

    # The Rails version phases are judged against: the target when given,
    # else the version in Gemfile.lock, else nil (latest).
    # @return [String, nil]
    def evaluated_version
      @target || @rails_version
    end

    # Inspects (and fixes, if enabled) a source string without touching disk.
    #
    # @param source [String]
    # @param path [String] display path, also matched against rule file patterns
    # @return [FileResult]
    def process_source(source, path: "app/models/example.rb")
      file = SourceFile.new(source, path: path, relative_path: path.delete_prefix("/"))
      return FileResult.new(path: path, original_source: source, error: syntax_error(file)) unless file.valid?

      offenses = @inspector.inspect_file(file)
      return FileResult.new(path: path, offenses: offenses, original_source: source) unless @fix

      fix_source(file, offenses)
    end

    private

    def select_rules(only, except)
      selected = only.empty? ? Registry.all : only.map { |id| Registry.find(id) }
      skipped = except.map { |id| Registry.find(id) }
      selected -= skipped
      if only.empty?
        selected = selected.select { |rule| @config.enabled?(rule) }
        selected = selected.reject(&:modernization?) unless @modernize
      end
      if @target
        limit = version(@target, "target")
        selected = selected.select { |rule| rule.gem_version <= limit }
      end
      version(@from, "from") if @from
      selected
    end

    def version(value, name)
      Gem::Version.new(value)
    rescue ArgumentError => e
      raise ConfigurationError, "invalid #{name} version #{value.inspect}: #{e.message}"
    end

    def each_file
      return enum_for(:each_file) unless block_given?

      seen = {}
      @paths.each do |arg|
        if File.directory?(arg)
          Dir.glob(INCLUDE_GLOB, base: arg).sort.each do |entry|
            path = clean_join(arg, entry)
            relative = relative_path(path)
            next if @config.excluded?(relative) || seen[path]

            seen[path] = true
            yield path, relative
          end
        elsif File.file?(arg)
          next if seen[arg]

          seen[arg] = true
          yield arg, relative_path(arg)
        else
          raise ConfigurationError, "no such file or directory: #{arg}"
        end
      end
    end

    def process(path, relative)
      source = File.read(path, encoding: "UTF-8")
      unless source.valid_encoding?
        return FileResult.new(path: path, error: "not valid UTF-8; skipped")
      end

      file = SourceFile.new(source, path: path, relative_path: relative)
      return FileResult.new(path: path, original_source: source, error: syntax_error(file)) unless file.valid?

      offenses = @inspector.inspect_file(file)
      return FileResult.new(path: path, offenses: offenses, original_source: source) unless @fix

      result = fix_source(file, offenses)
      File.write(path, result.corrected_source) if @write && result.changed?
      result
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

        parsed = SourceFile.new(candidate, path: file.path, relative_path: file.relative_path)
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

    def detect_rails_version
      lock = File.join(@root, "Gemfile.lock")
      return unless File.file?(lock)

      File.foreach(lock) do |line|
        match = line.match(/\A {4}rails \(([^)]+)\)/)
        return match[1] if match
      end
      nil
    end
  end
end
