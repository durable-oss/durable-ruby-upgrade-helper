# frozen_string_literal: true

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
    DEFAULT_FILES = ["**/*.rb", "**/*.rake", "**/*.ru", "**/Gemfile", "**/*.gemfile", "**/Rakefile", "**/*.erb"].freeze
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

      first_line = location.slice.lines.first.to_s.chomp.force_encoding(file.source.encoding)
      offense = Offense.new(
        rule: self.class, path: file.path,
        line: location.start_line, column: location.start_column + 1,
        length: [first_line.length, 1].max, message: message,
        snippet: location.slice, source_line: file.line(location.start_line),
        correction: correction,
        deprecated_in: deprecated_in || self.class.deprecated_in,
        removed_in: deprecated_in ? removed_in : (removed_in || self.class.removed_in),
        safe: safe
      )
      @offenses << offense
      offense
    end

    private

    # Positional and keyword arguments of a call, in source order.
    def arguments(node)
      node.arguments&.arguments || []
    end

    # The trailing keyword hash (+foo(a, b: 1)+) of a call, if any.
    def keyword_hash(node)
      last = arguments(node).last
      last if last.is_a?(Prism::KeywordHashNode)
    end

    # Arguments that are not part of the trailing keyword hash.
    def positional_arguments(node)
      args = arguments(node)
      args.last.is_a?(Prism::KeywordHashNode) ? args[0..-2] : args
    end

    # Symbol or string key of a hash pair as a String, or nil.
    def key_name(assoc)
      return unless assoc.is_a?(Prism::AssocNode)

      key = assoc.key
      key.unescaped if key.is_a?(Prism::SymbolNode) || key.is_a?(Prism::StringNode)
    end

    # Hash pairs of a keyword hash or hash literal.
    def pairs(hash)
      return [] unless hash.is_a?(Prism::KeywordHashNode) || hash.is_a?(Prism::HashNode)

      hash.elements.grep(Prism::AssocNode)
    end

    def find_pair(hash, name)
      pairs(hash).find { |pair| key_name(pair) == name }
    end

    # Rewrites a symbol key, keeping its style (+key:+, +:key =>+, +"key":+).
    def rename_key(correction, assoc, new_name)
      key = assoc.key
      text = key.slice
      replacement =
        if text.start_with?(":") then ":#{new_name}"
        elsif text.end_with?(":") then "#{new_name}:"
        else new_name
        end
      correction.replace(key, replacement)
    end

    # Removes one element of a comma-separated list along with its separator.
    def remove_list_element(correction, siblings, element)
      index = siblings.index(element)
      if index.positive?
        correction.remove(siblings[index - 1].location.end_offset...element.location.end_offset)
      elsif siblings.size > 1
        correction.remove(element.location.start_offset...siblings[1].location.start_offset)
      else
        correction.remove(element)
      end
    end

    # Removes several elements of one comma-separated list in a single edit set.
    # Adjacent removals would otherwise produce overlapping edits.
    def remove_list_elements(correction, siblings, elements)
      return remove_list_element(correction, siblings, elements.first) if elements.size == 1

      kept = siblings - elements
      span = siblings.first.location.start_offset...siblings.last.location.end_offset
      correction.replace(span, kept.map(&:slice).join(", "))
    end

    # Moves +moves+ ([[pair, new_key], ...]) from an options hash into its
    # +data:+ hash, creating +data: { ... }+ when there is none.
    # Returns false (and edits nothing) when +data:+ is not a hash literal.
    def move_into_data(correction, hash, moves)
      moved_text = moves.map { |pair, key| "#{key}: #{pair.value.slice}" }.join(", ")
      data = find_pair(hash, "data")
      moved = moves.map(&:first)

      if data.nil?
        if moved.size == 1
          correction.replace(moved.first, "data: { #{moved_text} }")
        else
          kept = hash.elements - moved
          span = hash.elements.first.location.start_offset...hash.elements.last.location.end_offset
          correction.replace(span, [*kept.map(&:slice), "data: { #{moved_text} }"].join(", "))
        end
        return true
      end
      return false unless data.value.is_a?(Prism::HashNode)

      remove_list_elements(correction, hash.elements, moved)
      inner = data.value.elements
      if inner.empty?
        correction.replace(data.value, "{ #{moved_text} }")
      else
        correction.insert_before(inner.first, "#{moved_text}, ")
      end
      true
    end

    # The last argument when it is an options hash, braced or not.
    def options_hash(node)
      last = arguments(node).last
      last if last.is_a?(Prism::KeywordHashNode) || last.is_a?(Prism::HashNode)
    end

    def symbol?(node, name = nil)
      node.is_a?(Prism::SymbolNode) && (name.nil? || node.unescaped == name.to_s)
    end

    # "ActiveRecord::Base" for a constant read or path, else nil.
    def constant_name(node)
      case node
      when Prism::ConstantReadNode then node.name.to_s
      when Prism::ConstantPathNode then node.full_name.delete_prefix("::")
      end
    rescue Prism::ConstantPathNode::DynamicPartsInConstantPathError
      nil
    end

    # Names along a receiver chain, outermost last:
    # +Rails.application.config.x = 1+ gives ["Rails", "application", "config", "x="].
    def call_chain(node)
      names = []
      current = node
      while current.is_a?(Prism::CallNode)
        names.unshift(current.name.to_s)
        current = current.receiver
      end
      name = constant_name(current)
      names.unshift(name) if name
      names
    end

    # Whether +node+ is +config.<path...>+ (or +Rails.application.config.<path...>+).
    def config_call?(node, *path)
      chain = call_chain(node)
      chain.last(path.size + 1) == ["config", *path]
    end

    # Whether the nearest Gemfile.lock above the file locks +name+, e.g. an
    # extracted gem (responders) that keeps the old API working.
    # @param name [String]
    # @return [Boolean]
    def locked_gem?(name)
      lockfile = Rule.lockfile_for(File.dirname(File.expand_path(file.path)))
      !lockfile.nil? && Rule.locked_gems(lockfile).include?(name)
    end

    class << self
      # @api private
      # @return [String, nil] nearest Gemfile.lock at or above +dir+
      def lockfile_for(dir)
        @lockfiles ||= {}
        return @lockfiles[dir] if @lockfiles.key?(dir)

        candidate = File.join(dir, "Gemfile.lock")
        parent = File.dirname(dir)
        @lockfiles[dir] = if File.file?(candidate)
                            candidate
                          else
                            (parent == dir ? nil : lockfile_for(parent))
                          end
      end

      # @api private
      # @return [Set<String>] gem names in a lockfile's specs
      def locked_gems(lockfile)
        @locked_gems ||= {}
        @locked_gems[lockfile] ||= File.foreach(lockfile).filter_map { |line| line[/\A {4}([\w.-]+) \(/, 1] }.to_set
      end
    end

    # Text from the start of a call's message to the end of its arguments,
    # i.e. the part to replace when rewriting +recv.foo(a)+ to +recv.bar(b)+.
    def message_through_arguments(node)
      last = node.closing_loc || node.arguments&.location || node.message_loc
      node.message_loc.start_offset...last.end_offset
    end
  end
end
