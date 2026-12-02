# frozen_string_literal: true

require "varar/core"

module RackProofTest
  # varar-core 0.8.1 converts between UTF-16 offsets and code-point indexes by
  # walking the source from its first character on every call, so parsing a
  # page costs time quadratic in its length: docs/inventory/rfc-9110.md alone
  # took minutes. These replacements give the same answers from an index built
  # once per source: the UTF-16 offset before each character, and where each
  # newline is. test/varar_offsets_test.rb checks that they agree with the
  # originals. Remove this once Varar indexes offsets itself.
  module VararOffsets
    Index = Data.define(:prefix, :newlines) do
      # The number of characters before the first one at or past +u16+.
      def chars_before(u16)
        (0...(prefix.length - 1)).bsearch { |i| prefix[i] >= u16 } || (prefix.length - 1)
      end
    end

    @cache = {}

    module_function

    def index(source)
      @cache.clear if @cache.size > 64
      @cache[source] ||= begin
        prefix = [0]
        newlines = []
        source.each_char.with_index do |ch, i|
          prefix << (prefix.last + (ch.ord > 0xFFFF ? 2 : 1))
          newlines << i if ch == "\n"
        end
        Index.new(prefix: prefix.freeze, newlines: newlines.freeze)
      end
    end

    def cp_index_for_utf16(source, u16)
      index(source).chars_before(u16)
    end

    def line_col(source, offset_u16)
      idx = index(source)
      consumed = idx.chars_before(offset_u16)
      lines = idx.newlines.bsearch_index { |i| i >= consumed } || idx.newlines.length
      line_start = lines.zero? ? 0 : idx.newlines[lines - 1] + 1
      [lines + 1, idx.prefix[consumed] - idx.prefix[line_start] + 1]
    end
  end

  if Varar::Core::VERSION == "0.8.1"
    Varar::Core::Offsets.singleton_class.prepend(Module.new do
      def cp_index_for_utf16(source, u16) = VararOffsets.cp_index_for_utf16(source, u16)
      def line_col(source, offset_u16) = VararOffsets.line_col(source, offset_u16)
    end)
  end
end
