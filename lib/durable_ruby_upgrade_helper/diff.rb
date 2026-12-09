# frozen_string_literal: true

module DurableRubyUpgradeHelper
  # Minimal unified diff, enough to preview fixes without external tools.
  module Diff
    CONTEXT = 3

    module_function

    # @param old_text [String]
    # @param new_text [String]
    # @param path [String]
    # @return [String] a unified diff, empty when the texts are equal
    def unified(old_text, new_text, path:)
      return "" if old_text == new_text

      a = old_text.lines
      b = new_text.lines
      ops = operations(a, b)
      hunks = build_hunks(ops)
      out = "--- a/#{path}\n+++ b/#{path}\n"
      hunks.each { |hunk| out << render_hunk(hunk) }
      out
    end

    # Edit script as [op, old_index, new_index, line] with op in :eq, :del, :add.
    def operations(a, b)
      prefix = 0
      prefix += 1 while prefix < a.size && prefix < b.size && a[prefix] == b[prefix]
      suffix = 0
      suffix += 1 while suffix < a.size - prefix && suffix < b.size - prefix && a[-1 - suffix] == b[-1 - suffix]

      ops = (0...prefix).map { |i| [:eq, i, i, a[i]] }
      ops.concat(middle(a[prefix...(a.size - suffix)], b[prefix...(b.size - suffix)], prefix))
      (0...suffix).reverse_each do |k|
        i = a.size - 1 - k
        j = b.size - 1 - k
        ops << [:eq, i, j, a[i]]
      end
      ops
    end

    def middle(a, b, offset)
      lengths = Array.new(a.size + 1) { Array.new(b.size + 1, 0) }
      (a.size - 1).downto(0) do |i|
        (b.size - 1).downto(0) do |j|
          lengths[i][j] = a[i] == b[j] ? lengths[i + 1][j + 1] + 1 : [lengths[i + 1][j], lengths[i][j + 1]].max
        end
      end

      ops = []
      i = j = 0
      while i < a.size || j < b.size
        if i < a.size && j < b.size && a[i] == b[j]
          ops << [:eq, offset + i, offset + j, a[i]]
          i += 1
          j += 1
        elsif i < a.size && (j >= b.size || lengths[i + 1][j] >= lengths[i][j + 1])
          ops << [:del, offset + i, offset + j, a[i]]
          i += 1
        else
          ops << [:add, offset + i, offset + j, b[j]]
          j += 1
        end
      end
      ops
    end

    def build_hunks(ops)
      changed = ops.each_index.reject { |k| ops[k][0] == :eq }
      groups = []
      changed.each do |k|
        if groups.last && k - groups.last.last <= CONTEXT * 2
          groups.last << k
        else
          groups << [k]
        end
      end
      groups.map do |group|
        first = [group.first - CONTEXT, 0].max
        last = [group.last + CONTEXT, ops.size - 1].min
        ops[first..last]
      end
    end

    def render_hunk(hunk)
      old_start = hunk.first[1] + 1
      new_start = hunk.first[2] + 1
      old_count = hunk.count { |op| op[0] != :add }
      new_count = hunk.count { |op| op[0] != :del }
      out = "@@ -#{old_start},#{old_count} +#{new_start},#{new_count} @@\n"
      hunk.each do |op, _, _, line|
        sign = { eq: " ", del: "-", add: "+" }[op]
        out << sign << line
        out << "\n\\ No newline at end of file\n" unless line.end_with?("\n")
      end
      out
    end

    private_class_method :operations, :middle, :build_hunks, :render_hunk
  end
end
