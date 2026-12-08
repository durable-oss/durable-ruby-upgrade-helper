# frozen_string_literal: true

module DurableRailsUpgradeHelper
  # A single replacement of the bytes in +start_offset...end_offset+ with +text+.
  # Offsets are byte offsets into the source, as Prism reports them.
  Edit = Struct.new(:start_offset, :end_offset, :text) do
    # @param other [Edit]
    # @return [Boolean] whether the two edits touch the same bytes or insert at the same point
    def overlaps?(other)
      return true if start_offset == other.start_offset

      start_offset < other.end_offset && other.start_offset < end_offset
    end
  end

  # The set of edits that fixes one offense. Rules build it inside the block they
  # pass to {Rule#add_offense}. The edits are applied together or not at all.
  class Correction
    # @return [Array<Edit>]
    attr_reader :edits

    # @param source [String] the source the offsets refer to
    def initialize(source)
      @source = source
      @edits = []
    end

    # Replaces a node, location, or byte range with +text+.
    #
    # @param target [Prism::Node, Prism::Location, Range]
    # @param text [String]
    # @return [void]
    def replace(target, text)
      first, last = offsets(target)
      @edits << Edit.new(first, last, text.to_s)
    end

    # Deletes a node, location, or byte range.
    #
    # @param target [Prism::Node, Prism::Location, Range]
    # @return [void]
    def remove(target)
      replace(target, "")
    end

    # Inserts +text+ immediately before +target+.
    #
    # @param target [Prism::Node, Prism::Location, Range]
    # @param text [String]
    # @return [void]
    def insert_before(target, text)
      first, = offsets(target)
      @edits << Edit.new(first, first, text.to_s)
    end

    # Inserts +text+ immediately after +target+.
    #
    # @param target [Prism::Node, Prism::Location, Range]
    # @param text [String]
    # @return [void]
    def insert_after(target, text)
      _, last = offsets(target)
      @edits << Edit.new(last, last, text.to_s)
    end

    # Deletes the whole line(s) +target+ sits on, including the trailing newline,
    # when nothing but whitespace or a comment shares those lines. Otherwise
    # deletes only +target+.
    #
    # @param target [Prism::Node, Prism::Location, Range]
    # @return [void]
    def remove_lines(target)
      first, last = offsets(target)
      bytes = @source.b
      line_start = first.zero? ? 0 : (bytes.rindex("\n", first - 1) || -1) + 1
      newline = bytes.index("\n", last)
      line_end = newline ? newline + 1 : bytes.bytesize
      before = bytes.byteslice(line_start, first - line_start)
      after = bytes.byteslice(last, line_end - last)
      if before.strip.empty? && (after.strip.empty? || after.strip.start_with?("#"))
        @edits << Edit.new(line_start, line_end, "")
      else
        remove(target)
      end
    end

    # @return [Boolean] whether no edits were recorded
    def empty?
      @edits.empty?
    end

    private

    def offsets(target)
      case target
      when Prism::Node then [target.location.start_offset, target.location.end_offset]
      when Prism::Location then [target.start_offset, target.end_offset]
      when Range then [target.begin, target.exclude_end? ? target.end : target.end + 1]
      else raise ArgumentError, "cannot edit #{target.class}"
      end
    end
  end
end
