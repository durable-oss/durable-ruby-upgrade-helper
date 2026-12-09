# frozen_string_literal: true

require "optparse"

module DurableRubyUpgradeHelper
  # Command-line entry point.
  #
  # Mode comes from flags: --scan reports offenses, --fix corrects them, and
  # both together do both. With neither, it scans.
  class CLI
    EXIT_CLEAN = 0
    EXIT_OFFENSES = 1
    # Bad option, config file, rule name, or path: nothing was checked.
    EXIT_ERROR = 2
    # A bug in this tool: a rule raised, or something else failed unexpectedly.
    EXIT_BUG = 3
    BUG_REPORT_URL = "https://github.com/durable-oss/durable-ruby-upgrade-helper/issues"

    HELP_INTRO = <<~TEXT

      Finds code that newer versions of Ruby, Rails, or other gems deprecate or remove,
      and fixes what it can. With neither --scan nor --fix, it scans. Give both to report
      every offense and fix them. Each rule knows which release of its subject (Ruby, Rails,
      or a gem) deprecated and removed its pattern, so every offense is a removal, a
      deprecation, or upcoming; --removals / --deprecations narrow the run to one kind.

      VERSIONS is a comma-separated list of NAME=VERSION pairs, where NAME is ruby, rails,
      or a gem name: --target ruby=3.4,rails=7.1. Rules for a gem the project's Gemfile.lock
      lacks are skipped.

    TEXT
    HELP_EXIT_STATUS = <<~TEXT.chomp
      Exit status: 0 no offenses remain, 1 offenses remain, 2 bad option, config, rule name,
      or path, 3 a bug in this tool (a rule failed, or an internal error).
    TEXT
    private_constant :HELP_INTRO, :HELP_EXIT_STATUS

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
                   only: [], except: [], target: [], from: [], color: default_color?(out) }
    end

    # @param argv [Array<String>]
    # @return [Integer] exit status: 0 clean, 1 offenses remain, 2 bad input,
    #   3 a bug in this tool
    # @raise [StandardError] an unexpected error, re-raised under --debug
    def run(argv)
      paths = parser.parse(argv)
      return EXIT_CLEAN if @done

      paths = ["."] if paths.empty?
      root = @options[:root] || (paths.size == 1 && File.directory?(paths.first) ? paths.first : Dir.pwd)
      # Rules loaded for this run go into a copy, not the process-wide registry.
      registry = Registry.default.dup
      registry.load(*@options[:requires]) if @options[:requires]
      config = Config.load(root: File.expand_path(root), path: @options[:config], trust: @options[:trust_config],
                           registry: registry)
      runner = Runner.new(paths: paths, root: root, config: config, registry: registry, fix: fix_level,
                          **selection)
      return list_rules(runner.rules) if @options[:list]

      report = runner.run
      Writer.write(report) if writing?
      output(report)
      exit_status(report)
    rescue OptionParser::ParseError, Error => e
      @err.puts "ruby-upgrade-helper: #{input_error_message(e)}"
      EXIT_ERROR
    rescue StandardError => e
      raise if @options[:debug]

      @err.puts "ruby-upgrade-helper: internal error: #{e.class}: #{e.message}"
      @err.puts bug_report_hint
      EXIT_BUG
    end

    private

    # Color when stdout is a terminal, unless NO_COLOR is set (https://no-color.org).
    def default_color?(out)
      return false if ENV.fetch("NO_COLOR", "") != ""

      out.respond_to?(:tty?) && out.tty?
    end

    def fix_level
      return :none unless @options[:fix]

      @options[:unsafe] ? :unsafe : :safe
    end

    # --diff shows the fixes instead of writing them.
    def writing?
      @options[:fix] && !@options[:diff]
    end

    def selection
      { target: @options[:target], from: @options[:from], only: @options[:only], except: @options[:except],
        modernize: @options[:modernize], phases: phases }
    end

    def output(report)
      if @options[:diff]
        report.changed_files.each do |file|
          @out.print Diff.unified(file.original_source, file.corrected_source, path: file.path)
        end
      end

      formatter = Formatters.fetch(@options[:format])
      target_io = @options[:diff] && @options[:format] == "text" ? @err : @out
      list = @options[:scan] || !@options[:fix]
      formatter.new(target_io, color: @options[:color] && !@options[:diff], list_offenses: list,
                               written: writing?).render(report)
    end

    # A rule that raised is a bug in this tool: say so, and fail the run even
    # if the files it did inspect are clean.
    def exit_status(report)
      failed = report.rule_errors
      unless failed.empty?
        failed.each { |file| print_backtrace(file.rule_error) } if @options[:debug]
        @err.puts "ruby-upgrade-helper: skipped #{failed.size} file(s) because a rule failed."
        @err.puts bug_report_hint
        return EXIT_BUG
      end
      report.clean? ? EXIT_CLEAN : EXIT_OFFENSES
    end

    def print_backtrace(rule_error)
      @err.puts rule_error.message
      @err.puts(rule_error.cause.backtrace.map { |line| "  #{line}" }) if rule_error.cause&.backtrace
    end

    def bug_report_hint
      "This is a bug; please report it at #{BUG_REPORT_URL} with the message above " \
        "and the output of the same command run with --debug."
    end

    # OptionParser suggests a correction for some typos but not others
    # (--fxi), in its own format; give every mistyped option the same hint.
    def input_error_message(error)
      return error.message unless error.is_a?(OptionParser::InvalidOption)

      typed = error.args.first.to_s.split("=").first
      "#{error.reason}: #{error.args.join(" ")}#{Suggestion.hint(typed, option_names)}"
    end

    def option_names
      switches = parser.top.list.select { |item| item.respond_to?(:long) }
      switches.flat_map { |switch| switch.long + switch.short }
    end

    # --removals and --deprecations pick phases; neither or both means all.
    def phases
      selected = []
      selected << :removed if @options[:removals]
      selected.push(:deprecated, :upcoming) if @options[:deprecations]
      selected.empty? || selected.size == Lifecycle::PHASES.size ? Lifecycle::PHASES : selected
    end

    def list_rules(rules)
      width = rules.map { |r| r.rule_id.size }.max.to_i
      RulesDoc.groups(rules).each do |(subject, version), group|
        @out.puts "#{Versions.label(subject)} #{version}"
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
        o.banner = "Usage: ruby-upgrade-helper [options] [PATH...]"
        o.separator HELP_INTRO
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
        o.separator "Phases (judged against --target, else the versions in Gemfile.lock and .ruby-version):"
        o.on("-R", "--removals", "Only code that is broken at that version (removed APIs)") { @options[:removals] = true }
        o.on("-D", "--deprecations", "Only code that still runs but is deprecated (or will be)") do
          @options[:deprecations] = true
        end
        o.separator ""
        o.separator "Selection:"
        o.on("--from VERSIONS", "Versions the project runs today; skip what they already removed") do |v|
          @options[:from] << v
        end
        o.on("-t", "--target VERSIONS", "Versions to upgrade to; skip what is deprecated after them") do |v|
          @options[:target] << v
        end
        o.on("-m", "--modernize", "Also run rules for code that works but has a newer idiom") do
          @options[:modernize] = true
        end
        o.on("--only RULES", Array, "Run only these rules (comma-separated)") { |v| @options[:only].concat(v) }
        o.on("--except RULES", Array, "Skip these rules (comma-separated)") { |v| @options[:except].concat(v) }
        o.on("-r", "--require GLOB", "Load extra rule files (repeatable)") do |v|
          (@options[:requires] ||= []) << v
        end
        o.on("-c", "--config FILE", "Config file (default: ROOT/#{Config::FILE_NAME})") { |v| @options[:config] = v }
        o.on("--trust-config", "Let the config's require: list load Ruby files from the project") do
          @options[:trust_config] = true
        end
        o.on("--root DIR", "Project root (default: the single directory given, else the current one)") do |v|
          @options[:root] = v
        end
        o.separator ""
        o.separator "Output:"
        o.on("--format FORMAT", %w[text json], "text (default) or json") { |v| @options[:format] = v }
        o.on("--[no-]color", "Colorize text output (default: when stdout is a terminal and NO_COLOR is unset)") do |v|
          @options[:color] = v
        end
        o.on("-l", "--list-rules", "List rules and exit") { @options[:list] = true }
        o.on("-v", "--version", "Print the version and exit") do
          @out.puts VERSION
          @done = true
        end
        o.on("--debug", "Show the backtrace of an internal error, for a bug report") { @options[:debug] = true }
        o.on("-h", "--help", "Print this help and exit") do
          @out.puts o
          @done = true
        end
        o.separator ""
        o.separator HELP_EXIT_STATUS
      end
    end
  end
end
