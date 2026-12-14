# frozen_string_literal: true

class RubyRulesTest < Minitest::Test
  def test_rules_track_ruby_versions
    rule = DurableRubyUpgradeHelper::Registry.find("Ruby/Taint")
    assert_equal "ruby", rule.subject
    assert_equal "Ruby 2.7, removed in 3.2", rule.lifecycle.to_s
  end

  def test_taint
    assert_fix "Taint", "s = input.dup.taint\n", "s = input.dup\n"
    assert_fix "Taint", "x&.untaint\n", "x\n"
    assert_fix "Taint", "user.trust\n", "user.trust\n"
    assert_fix "Taint", "user.trust\n", "user\n", unsafe: true
    assert_fix "Taint", "ok unless @str.tainted?\n", "ok unless false\n", unsafe: true
    assert_no_fix "Taint", "fetch(x).tainted?\n"
    assert_no_offense "Taint", "taint(x)\nuser.trust(level)\n"
    # A bare call is reported; deleting the statement is left to a person.
    assert_no_fix "Taint", "taint\n"
  end

  def test_safe_level
    assert_equal 2, offenses_for("SafeLevel", "$SAFE = 1\nputs $SAFE\n").size
    assert_equal 2, offenses_for("SafeLevel", "$SAFE += 1\n$SAFE ||= 1\n").size
    assert_no_offense "SafeLevel", "$SAFE_MODE = 1\n"
  end

  def test_random_default
    assert_fix "RandomDefault", "Random::DEFAULT.rand(10)\n", "Random.rand(10)\n"
    assert_fix "RandomDefault", "::Random::DEFAULT.bytes(4)\n", "::Random.bytes(4)\n"
    assert_no_offense "RandomDefault", "Random.rand\nMyRandom::DEFAULT\n"
  end

  def test_boolean_constants
    assert_fix "BooleanConstants", "x = TRUE\ny = NIL\n", "x = true\ny = nil\n"
    assert_no_offense "BooleanConstants", "TRUE = 1\nx = TRUE\n"
    assert_no_offense "BooleanConstants", "Config::TRUE\n"
  end

  def test_sorted_set
    Dir.mktmpdir do |dir|
      assert_equal 1, offenses_for("SortedSet", "s = SortedSet.new\n", path: "#{dir}/a.rb").size
    end
    Dir.mktmpdir do |dir|
      File.write("#{dir}/Gemfile.lock", "GEM\n  specs:\n    sorted_set (1.0.3)\n")
      offense = offenses_for("SortedSet", "s = ::SortedSet.new\n", path: "#{dir}/b.rb", root: dir).first
      assert_equal "4.0", offense.removed_in
      assert_no_offense "SortedSet", "require \"sorted_set\"\nSortedSet.new\n", path: "#{dir}/c.rb", root: dir
    end
  end

  def test_proc_without_block
    offenses = offenses_for("ProcWithoutBlock", "def a = proc\ndef b = Proc.new\ndef c = lambda\n")
    assert_equal %w[3.0 3.0 2.7], offenses.map(&:removed_in)
    assert_no_offense "ProcWithoutBlock", "proc { 1 }\nProc.new(&b)\nlambda { }\nproc = 1\nx.proc\nSet.new\n"
  end

  def test_lambda_block_argument
    assert_fix "LambdaBlockArgument", "def m(&block) = lambda(&block).call\n", "def m(&block) = block.call\n"
    assert_no_fix "LambdaBlockArgument", "def m(&) = lambda(&)\n"
    assert_no_offense "LambdaBlockArgument", "lambda(&:upcase)\nlambda(&method(:puts))\nlambda { }\n"
    assert_fix "LambdaBlockArgument", "handler = lambda &block\n", "handler = block\n"
    assert_fix "LambdaBlockArgument", "Kernel.lambda(&block)\n", "block\n"
    assert_no_offense "LambdaBlockArgument", "dsl.lambda(&block)\n"
  end

  def test_open_pipe
    assert_fix "OpenPipe", "open(\"|ls\") { |io| io.read }\n", "IO.popen(\"ls\") { |io| io.read }\n", unsafe: true
    assert_fix "OpenPipe", "Kernel.open(\"|git log \#{ref}\")\n", "IO.popen(\"git log \#{ref}\")\n",
               unsafe: true
    assert_no_fix "OpenPipe", "IO.read(\"|date\")\n"
    assert_no_offense "OpenPipe", "open(\"a|b\")\nFile.read(\"|x\")\nopen(path)\n"
    # File.open never spawned a process.
    assert_no_offense "OpenPipe", "File.open(\"|x\")\n"
  end

  def test_extracted_libraries
    Dir.mktmpdir do |dir|
      # Without a Gemfile.lock, only libraries Ruby no longer ships count.
      offenses = offenses_for("ExtractedLibraries", "require \"webrick\"\nrequire \"csv\"\n", path: "#{dir}/a.rb")
      assert_equal(["webrick"], offenses.map { |o| o.snippet[/"(.+)"/, 1] })
    end
    Dir.mktmpdir do |dir|
      File.write("#{dir}/Gemfile.lock", "GEM\n  specs:\n    csv (3.3.0)\n")
      source = "require \"csv\"\nrequire \"base64\"\nrequire \"net/smtp\"\nrequire \"kconv\"\n" \
               "require \"rdoc/task\"\nrequire \"cgi/escape\"\nrequire \"json\"\n"
      offenses = offenses_for("ExtractedLibraries", source, path: "#{dir}/app/b.rb", root: dir)
      assert_equal([%w[3.3 3.4], %w[3.1 3.1], %w[3.3 3.4], %w[3.4 4.0]],
                   offenses.map { |o| [o.deprecated_in, o.removed_in] })
      assert_includes offenses.first.message, "gem \"base64\""
      assert_includes offenses[2].message, "gem \"nkf\""
    end
    Dir.mktmpdir do |dir|
      offenses = offenses_for("ExtractedLibraries", "require \"cgi\"\n", path: "#{dir}/a.rb")
      assert_includes offenses.first.message, "`require \"cgi/escape\"` is enough"
      assert_no_offense "ExtractedLibraries", "require lib\nrequire \"webrick\", \"x\"\n", path: "#{dir}/b.rb"
    end
  end

  def test_psych_positional_arguments
    assert_fix "PsychPositionalArguments", "YAML.safe_load(s, [Date], [], true, \"f.yml\")\n",
               "YAML.safe_load(s, permitted_classes: [Date], permitted_symbols: [], aliases: true, " \
               "filename: \"f.yml\")\n"
    assert_fix "PsychPositionalArguments", "Psych.safe_load(s, [Symbol], symbolize_names: true)\n",
               "Psych.safe_load(s, permitted_classes: [Symbol], symbolize_names: true)\n"
    assert_fix "PsychPositionalArguments", "YAML.load(s, path)\n", "YAML.load(s, filename: path)\n"
    assert_no_offense "PsychPositionalArguments", "YAML.safe_load(s, permitted_classes: [Date])\nYAML.load(s)\n"
    assert_no_offense "PsychPositionalArguments", "YAML.safe_load(s, *options)\n"
  end

  def test_erb_positional_arguments
    assert_fix "ErbPositionalArguments", "ERB.new(str, nil, \"-\")\n", "ERB.new(str, trim_mode: \"-\")\n"
    assert_fix "ErbPositionalArguments", "ERB.new(str, 0, \"%<>\", \"@out\")\n",
               "ERB.new(str, trim_mode: \"%<>\", eoutvar: \"@out\")\n"
    assert_fix "ErbPositionalArguments", "ERB.new(str, nil)\n", "ERB.new(str)\n"
    assert_no_offense "ErbPositionalArguments", "ERB.new(str, trim_mode: \"-\")\nERB.new(str)\n"
    assert_no_offense "ErbPositionalArguments", "ERB.new(str, *args)\n"
  end

  def test_object_space_id2ref
    assert_equal 1, offenses_for("ObjectSpaceId2ref", "ObjectSpace._id2ref(id)\n").size
  end
end
