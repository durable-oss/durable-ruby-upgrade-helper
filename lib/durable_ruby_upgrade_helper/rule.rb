# frozen_string_literal: true

require_relative "rule/node_queries"
require_relative "rule/edits"

module DurableRubyUpgradeHelper
  # Base class for upgrade rules. One class holds everything about one
  # outdated pattern:
  #
  # - its subject: what its versions are versions of; "rails" by default, or
  #   "ruby", or the name of a gem (see {.subject});
  # - its lifecycle: {.deprecated} and {.removed} record the versions of the
  #   subject (and CHANGELOG or NEWS headlines) where the pattern was
  #   deprecated and removed; each offense is then a deprecation or a removal
  #   depending on the version the project is checked against (see
  #   {Lifecycle#phase});
  # - detection: +on_<type>+ handlers, where +<type>+ is a Prism node type
  #   without its +_node+ suffix (+on_call+, +on_class+, ...), that call
  #   {#add_offense};
  # - the fix: the block given to {#add_offense}, which fills a {Correction}.
  #
  # Rules live one per file under +rules/<department>/<rule>.rb+ and define
  # +Rules::<Department>::<Rule>+; the id "Department/Rule" comes from that
  # constant path. {Registry} requires the files by glob and registers every
  # rule class it finds in the {Rules} namespace.
  #
  # @example rules/active_record/update_attributes.rb
  #   module DurableRubyUpgradeHelper
  #     module Rules
  #       module ActiveRecord
  #         class UpdateAttributes < Rule
  #           summary "Use update instead of update_attributes."
  #           deprecated "6.0", changelog: "activerecord: Deprecate update_attributes/!"
  #           removed "6.1", changelog: "activerecord: Remove deprecated update_attributes"
  #           autocorrect :unsafe
  #
  #           def on_call(node)
  #             return unless node.name == :update_attributes
  #
  #             add_offense(node.message_loc) { |fix| fix.replace(node.message_loc, "update") }
  #           end
  #         end
  #       end
  #     end
  #   end
  class Rule
    include NodeQueries
    include Edits

    DEFAULT_FILES = ["**/*.rb", "**/*.rake", "**/*.ru", "**/Gemfile", "**/*.gemfile", "**/Rakefile", "**/*.erb",
                     "**/*.builder", "**/fixtures/**/*.yml"].freeze
    PATTERN_FLAGS = File::FNM_PATHNAME | File::FNM_EXTGLOB | File::FNM_DOTMATCH

    class << self
      # Gets the rule's identifier, "Department/Name". By default it comes from
      # the constant path +Rules::Department::Name+; pass a value to override.
      # @param value [String, nil]
      # @return [String, nil] nil for classes outside a department module
      def rule_id(value = nil)
        return @rule_id = value if value

        @rule_id ||= derived_rule_id
      end

      # Marks a class as a shared base that the registry must not register.
      # @return [void]
      def abstract!
        @abstract = true
      end

      # @return [Boolean]
      def abstract?
        @abstract == true
      end

      # Gets or sets what the rule's versions are versions of: "rails" (the
      # default), "ruby", or a gem name such as "devise". A rule for a gem
      # runs only when the project's Gemfile.lock has the gem, or when there
      # is no Gemfile.lock. Set on a shared base class, it applies to subclasses.
      # @param name [String, nil]
      # @return [String]
      def subject(name = nil)
        return @subject = name.to_s.downcase if name

        @subject || inherited_setting(:subject) || "rails"
      end

      # Records the version that deprecated the pattern (for
      # modernization rules: introduced the newer idiom). Without arguments,
      # returns that version.
      # @param version [String, nil]
      # @param changelog [String, nil] the CHANGELOG headline, "component: text"
      # @return [String, nil]
      def deprecated(version = nil, changelog: nil)
        return @deprecated_in unless version

        @deprecated_in = version
        add_changelog(version, changelog)
      end

      # Records the version that removed the pattern or changed what it
      # means. Without arguments, returns that version (nil: still works).
      # @param version [String, nil]
      # @param changelog [String, nil] the CHANGELOG headline, "component: text"
      # @return [String, nil]
      def removed(version = nil, changelog: nil)
        return @removed_in unless version

        @removed_in = version
        add_changelog(version, changelog)
      end

      # @return [String, nil] version that deprecated the pattern
      attr_reader :deprecated_in

      # @return [String, nil] version that removed the pattern
      attr_reader :removed_in

      # @return [Lifecycle]
      def lifecycle
        Lifecycle.new(deprecated_in: deprecated_in, removed_in: removed_in, subject: subject)
      end

      # Marks a rule whose offenses carry their own deprecation/removal versions
      # (one rule covering several settings or constants).
      # @return [Boolean]
      def versions_per_offense(value = nil)
        return @versions_per_offense = value unless value.nil?

        @versions_per_offense.nil? ? !!inherited_setting(:versions_per_offense) : @versions_per_offense
      end

      # Adds or returns the CHANGELOG (or NEWS) entries this rule is based on, as
      # "version component: headline" strings. {.deprecated} and {.removed}
      # add theirs; use this for further entries.
      # @param entries [Array<String>]
      # @return [Array<String>]
      def changelog(*entries)
        @changelog ||= []
        @changelog.concat(entries)
        @changelog.uniq.sort_by { |e| Gem::Version.new(e[/\A[\d.]+/] || "0") }
      end

      # Gets or sets the one-line description, also the default offense message.
      # @param value [String, nil]
      # @return [String, nil]
      def summary(value = nil)
        value ? @summary = value : @summary
      end

      # Gets or sets how the rule fixes code: +:safe+, +:unsafe+ (may change
      # behavior; needs --fix-unsafe), or +:none+ (report only).
      # @param value [Symbol, nil]
      # @return [Symbol]
      def autocorrect(value = nil)
        value ? @autocorrect = value : (@autocorrect || inherited_setting(:autocorrect) || :none)
      end

      # Gets or sets the glob patterns, relative to the project root, of files the rule inspects.
      # @param patterns [Array<String>]
      # @return [Array<String>]
      def files(*patterns)
        patterns.empty? ? (@files || inherited_setting(:files) || DEFAULT_FILES) : @files = patterns.flatten
      end

      # Gets or sets the rule's category: +:deprecation+ (the default) for code
      # that a release of its subject deprecates, removes, or changes the meaning
      # of; +:modernization+ for code that still works but has a newer idiom.
      # Modernization rules run only with --modernize or when named with --only.
      # @param value [Symbol, nil]
      # @return [Symbol]
      def category(value = nil)
        value ? @category = value : (@category || inherited_setting(:category) || :deprecation)
      end

      # @return [Boolean] whether the rule is opt-in
      def modernization?
        category == :modernization
      end

      # @return [Boolean] whether the rule's fixes are safe
      def safe?
        autocorrect == :safe
      end

      # @return [Boolean] whether the rule can fix anything at all
      def correctable?
        autocorrect != :none
      end

      # @param relative_path [String]
      # @return [Boolean] whether the rule applies to the file
      def applies_to?(relative_path)
        files.any? { |pattern| File.fnmatch?(pattern, relative_path, PATTERN_FLAGS) }
      end

      # @return [Gem::Version] the version that deprecated the pattern
      def gem_version
        Gem::Version.new(deprecated_in || "0")
      end

      # @return [Array<Symbol>] node types this rule handles, e.g. [:call_node]
      def node_types
        @node_types ||= public_instance_methods.grep(/\Aon_/).map { |m| :"#{m.to_s.delete_prefix("on_")}_node" }
      end

      private

      # A setting made on a shared base class applies to its subclasses.
      def inherited_setting(name)
        superclass.public_send(name) if superclass < Rule
      end

      def add_changelog(version, headline)
        changelog("#{version} #{headline}") if headline
        version
      end

      # Rules::ActiveRecord::UpdateAttributes => "ActiveRecord/UpdateAttributes"
      def derived_rule_id
        parts = name.to_s.split("::")
        index = parts.index("Rules")
        return unless index && parts.size == index + 3

        parts.last(2).join("/")
      end
    end

    # @return [SourceFile]
    attr_reader :file
    # @return [Array<Offense>]
    attr_reader :offenses

    # @param file [SourceFile]
    def initialize(file)
      @file = file
      @offenses = []
    end

    # Records an offense at +target+. When a block is given and the rule is
    # correctable, the block receives a {Correction}.
    #
    # @param target [Prism::Node, Prism::Location]
    # @param message [String]
    # @param deprecated_in [String, nil] overrides the rule's version for this offense
    # @param removed_in [String, nil] overrides the rule's removal version for this offense
    # @param safe [Boolean, nil] overrides whether this offense's fix is safe
    # @yieldparam correction [Correction]
    # @return [Offense, nil] nil when silenced by a disable comment
    def add_offense(target, message: self.class.summary, deprecated_in: nil, removed_in: nil, safe: nil)
      location = target.is_a?(Prism::Location) ? target : target.location
      return if file.disabled?(self.class.rule_id, location.start_line)

      correction = nil
      if block_given? && self.class.correctable?
        correction = Correction.new(file.ruby_source)
        yield correction
        correction = nil if correction.empty?
      end

      offense = Offense.new(rule: self.class, location: offense_location(location), message: message,
                            lifecycle: offense_lifecycle(deprecated_in, removed_in), correction: correction,
                            safe: safe)
      @offenses << offense
      offense
    end

    private

    def offense_location(location)
      first_line = location.slice.lines.first.to_s.chomp.force_encoding(file.source.encoding)
      Offense::Location.new(path: file.path, line: location.start_line, column: location.start_column + 1,
                            length: [first_line.length, 1].max, snippet: location.slice,
                            source_line: file.line(location.start_line))
    end

    # A per-offense deprecation version replaces the rule's removal version
    # too: a rule covering several settings removes each in its own release.
    def offense_lifecycle(deprecated_in, removed_in)
      return self.class.lifecycle if deprecated_in.nil? && removed_in.nil?

      removed_in ||= self.class.removed_in unless deprecated_in
      Lifecycle.new(deprecated_in: deprecated_in || self.class.deprecated_in, removed_in: removed_in,
                    subject: self.class.subject)
    end

    # Whether the nearest Gemfile.lock at or above the file, within the
    # project, locks +name+: e.g. an extracted gem (responders) that keeps
    # the old API working.
    # @param name [String]
    # @return [Boolean]
    def locked_gem?(name)
      file.locked_gem?(name)
    end
  end
end
