# frozen_string_literal: true

# Merges per-version triage files (JSON arrays of changelog entries with a
# verdict) into docs/CHANGELOG_COVERAGE.md.
#
#   ruby script/changelog_coverage.rb triage-*.json > docs/CHANGELOG_COVERAGE.md
require "json"

entries = ARGV.flat_map { |path| JSON.parse(File.read(path)) }
version = ->(v) { Gem::Version.new(v) }

# Join a deprecation with its later removal when they describe the same pattern.
def key(entry)
  (entry["pattern"] || entry["summary"]).downcase.gsub(/[^a-z0-9_.:#]+/, " ").strip[0, 48]
end

out = +"# Rails CHANGELOG coverage\n\n"
out << "Every Rails CHANGELOG entry from 4.0 to 8.1 that mentions a deprecation or\n"
out << "removal, sorted by whether a rule covers it. Entries were filtered by keyword\n"
out << "and triaged by hand (with model help); verdicts can be wrong, so check the\n"
out << "CHANGELOG before writing a rule.\n\n"
out << "| Rails | Entries | Covered | Partial | Candidate | Not detectable |\n|---|---|---|---|---|---|\n"
entries.group_by { |e| e["version"] }.sort_by { |v, _| version.call(v) }.each do |v, group|
  counts = group.map { |e| e["verdict"] }.tally
  out << "| #{v} | #{group.size} | #{counts["covered"].to_i} | #{counts["partial"].to_i} | " \
         "#{counts["candidate"].to_i} | #{counts["not_detectable"].to_i} |\n"
end
totals = entries.map { |e| e["verdict"] }.tally
out << "| all | #{entries.size} | #{totals["covered"].to_i} | #{totals["partial"].to_i} | " \
       "#{totals["candidate"].to_i} | #{totals["not_detectable"].to_i} |\n"

out << "\n## Covered\n\n"
entries.select { |e| e["verdict"] == "covered" }.group_by { |e| e["rule"] }.sort.each do |rule, group|
  out << "- `#{rule}`: " << group.map { |e| "#{e["version"]} #{e["component"]} (#{e["kind"]})" }.uniq.join(", ") << "\n"
end

out << "\n## Partly covered\n\n"
entries.select { |e| e["verdict"] == "partial" }.sort_by { |e| version.call(e["version"]) }.each do |e|
  out << "- **#{e["version"]} #{e["component"]}** `#{e["rule"]}`: #{e["summary"]}. Missing: `#{e["pattern"]}`"
  out << " → `#{e["replacement"]}`" if e["replacement"]
  out << "\n"
end

candidates = entries.select { |e| e["verdict"] == "candidate" }
groups = candidates.group_by { |e| key(e) }.values.map do |group|
  deprecated = group.select { |e| e["kind"] == "deprecation" }.map { |e| e["version"] }.min_by(&version)
  removed = group.select { |e| e["kind"] == "removal" }.map { |e| e["version"] }.min_by(&version)
  first = group.min_by { |e| version.call(e["version"]) }
  best = group.find { |e| e["replacement"] } || first
  { first: first["version"], deprecated: deprecated, removed: removed, entry: best,
    audience: group.map { |e| e["audience"] }.include?("app") ? "app" : "plugin",
    confidence: group.map { |e| e["confidence"] }.min_by { |c| %w[high medium low].index(c) || 3 } }
end

%w[app plugin].each do |audience|
  list = groups.select { |g| g[:audience] == audience }
  title = audience == "app" ? "Candidates: application code" : "Candidates: plugin and library code"
  out << "\n## #{title} (#{list.size})\n"
  list.group_by { |g| g[:first] }.sort_by { |v, _| version.call(v) }.each do |v, group|
    out << "\n### Rails #{v}\n\n| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |\n"
    out << "|---|---|---|---|---|---|---|\n"
    group.sort_by { |g| %w[high medium low].index(g[:confidence]) || 3 }.each do |g|
      e = g[:entry]
      cell = ->(text) { text.to_s.gsub("|", "\\|").gsub("\n", " ") }
      out << "| `#{cell.call(e["pattern"])}` | #{"`#{cell.call(e["replacement"])}`" if e["replacement"]} | " \
             "#{g[:deprecated]} | #{g[:removed]} | #{e["autofix"]} | #{g[:confidence]} | #{cell.call(e["note"])} |\n"
    end
  end
end

puts out
