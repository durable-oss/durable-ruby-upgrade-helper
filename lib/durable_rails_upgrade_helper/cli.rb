# frozen_string_literal: true

require "optparse"

module DurableRailsUpgradeHelper
  # Command-line entry point.
  #
  # Mode comes from flags: --scan reports offenses, --fix corrects them, and
  # both together do both. With neither, it scans.
  class CLI
    EXIT_CLEAN = 0
    EXIT_OFFENSES = 1
    EXIT_ERROR = 2

    # @param argv [Array<String>]
    # @param out [IO]
    # @param err [IO]
    # @return [Integer] exit status
    def self.start(argv = ARGV, out: $stdout, err: $stderr)
      new(out: out, err: err).run(argv)
    end

    # @param out [IO]
    # @param err [IO]
    def initialize(out: $stdout, err: $stderr)
      @out = out
      @err = err
      @options = { scan: false, fix: false, unsafe: false, diff: false, format: "text",
                   only: [], except: [], color: out.respond_to?(:tty?) && out.tty? }
    end

    # @param argv [Array<String>]
    # @return [Integer] exit status: 0 clean, 1 offenses remain, 2 error
    def run(argv)
      paths = parser.parse(argv)
      return EXIT_CLEAN if @done

      paths = ["."] if paths.empty?
      root = @options[:root] || (paths.size == 1 && File.directory?(paths.first) ? paths.first : Dir.pwd)
      config = Config.load(root: File.expand_path(root), path: @options[:config])
      Registry.load(*@options[:requires]) if @options[:requires]
      return list_rules(config) if @options[:list]

      runner = Runner.new(
        paths: paths, root: root, config: config,
        fix: @options[:fix], unsafe: @options[:unsafe], write: !@options[:diff],
        target: @options[:target], only: @options[:only], except: @options[:except],
        modernize: @options[:modernize], from: @options[:from], phases: phases
      )
      report = runner.run
      output(report)
      report.clean? ? EXIT_CLEAN : EXIT_OFFENSES
    rescue OptionParser::ParseError, Error => e
      @err.puts "rails-upgrade-helper: #{e.message}"
      EXIT_ERROR
    end

    private

    def output(report)
      if @options[:diff]
        report.changed_files.each do |file|
          @out.print Diff.unified(file.original_source, file.corrected_source, path: file.path)
        end
      end

      formatter = Formatters.fetch(@options[:format])
      target_io = @options[:diff] && @options[:format] == "text" ? @err : @out
      list = @options[:scan] || !@options[:fix]
      formatter.new(target_io, color: @options[:color] && !@options[:diff], list_offenses: list).render(report)
    end

    # --removals and --deprecations pick phases; neither or both means all.
    def phases
      selected = []
      selected << :removed if @options[:removals]
      selected.push(:deprecated, :upcoming) if @options[:deprecations]
      selected.empty? || selected.size == Lifecycle::PHASES.size ? Lifecycle::PHASES : selected
    end

    def list_rules(config)
      rules = Runner.new(paths: [], config: config, target: @options[:target], modernize: @options[:modernize],
                         only: @options[:only], except: @options[:except]).rules
      width = rules.map { |r| r.rule_id.size }.max.to_i
      rules.group_by(&:gem_version).sort.each do |version, group|
        @out.puts "Rails #{version}"
        group.each do |rule|
          fix = { safe: "fix", unsafe: "unsafe fix", none: "report" }.fetch(rule.autocorrect)
          @out.puts format("  %-#{width}s  %-12s  %-10s  %s", rule.rule_id, status(rule), fix, rule.summary)
        end
      end
      EXIT_CLEAN
    end

    def status(rule)
      return "modernize" if rule.modernization?
      return "per setting" if rule.versions_per_offense

      rule.removed_in ? "removed #{rule.removed_in}" : "deprecated"
    end

    def parser
      OptionParser.new do |o|
        o.banner = "Usage: rails-upgrade-helper [options] [PATH...]"
        o.separator ""
        o.separator "Finds Rails code that newer Rails versions deprecate or remove, and fixes what it can."
        o.separator "With neither --scan nor --fix, it scans. Give both to report every offense and fix them."
        o.separator "Each rule knows when Rails deprecated and removed its pattern, so every offense is a"
        o.separator "removal, a deprecation, or upcoming; --removals / --deprecations narrow the run to one kind."
        o.separator ""
        o.separator "Mode:"
        o.on("-s", "--scan", "Report offenses") { @options[:scan] = true }
        o.on("-f", "--fix", "Apply safe fixes and write files") { @options[:fix] = true }
        o.on("-F", "--fix-unsafe", "Also apply fixes that may change behavior (implies --fix)") do
          @options[:fix] = true
          @options[:unsafe] = true
        end
        o.on("-d", "--diff", "Print fixes as a diff instead of writing files (implies --fix)") do
          @options[:fix] = true
          @options[:diff] = true
        end
        o.separator ""
        o.separator "Phases (judged against --target, else the Rails version in Gemfile.lock):"
        o.on("-R", "--removals", "Only code that is broken at that version (removed APIs)") { @options[:removals] = true }
        o.on("-D", "--deprecations", "Only code that still runs but is deprecated (or will be)") do
          @options[:deprecations] = true
        end
        o.separator ""
        o.separator "Selection:"
        o.on("--from VERSION", "Rails version the app runs today; skip what it already removed") do |v|
          @options[:from] = v
        end
        o.on("-t", "--target VERSION", "Only rules for Rails versions up to VERSION, e.g. 7.1") { |v| @options[:target] = v }
        o.on("-m", "--modernize", "Also run rules for code that works but has a newer idiom") do
          @options[:modernize] = true
        end
        o.on("--only RULES", Array, "Run only these rules (comma-separated)") { |v| @options[:only].concat(v) }
        o.on("--except RULES", Array, "Skip these rules (comma-separated)") { |v| @options[:except].concat(v) }
        o.on("-r", "--require GLOB", "Load extra rule files (repeatable)") do |v|
          (@options[:requires] ||= []) << v
        end
        o.on("-c", "--config FILE", "Config file (default: ROOT/#{Config::FILE_NAME})") { |v| @options[:config] = v }
        o.on("--root DIR", "Project root (default: the single directory given, else the current one)") do |v|
          @options[:root] = v
        end
        o.separator ""
        o.separator "Output:"
        o.on("--format FORMAT", %w[text json], "text (default) or json") { |v| @options[:format] = v }
        o.on("--[no-]color", "Colorize text output (default: when stdout is a terminal)") { |v| @options[:color] = v }
        o.on("-l", "--list-rules", "List rules and exit") { @options[:list] = true }
        o.on("-v", "--version", "Print the version and exit") do
          @out.puts VERSION
          @done = true
        end
        o.on("-h", "--help", "Print this help and exit") do
          @out.puts o
          @done = true
        end
      end
    end
  end
end
