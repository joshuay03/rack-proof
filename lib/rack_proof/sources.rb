# frozen_string_literal: true

module RackProof
  # The pinned normative texts in sources/, and a check that a quotation is in
  # them word for word.
  #
  # A quotation matches if, after whitespace is collapsed, it occurs in the
  # cited section of the cited document. For RFCs a section is identified by
  # its number; for the Rack specification by its heading. Line wrapping, page
  # furniture and RDoc markup are the only differences tolerated.
  module Sources
    DIR = File.expand_path("../../sources", __dir__)
    FILES = {
      "RFC 9110" => "rfc9110.txt",
      "RFC 9112" => "rfc9112.txt",
      "RFC 3875" => "rfc3875.txt",
      "Rack SPEC" => "rack-3.2.9-SPEC.rdoc"
    }.freeze

    class UnknownDocument < StandardError; end

    module_function

    def documents = FILES.keys

    # Is +text+ a verbatim passage of +section+ of +document+?
    def quoted?(document, section, text)
      body = sections(document)[section]
      !body.nil? && body.include?(squeeze(text))
    end

    # The sections of +document+ in which +text+ occurs verbatim.
    def locate(document, text)
      needle = squeeze(text)
      sections(document).select { |_, body| body.include?(needle) }.keys
    end

    # Section identifier => text of that section, whitespace collapsed.
    def sections(document)
      @sections ||= {}
      @sections[document] ||= begin
        file = FILES[document] or raise UnknownDocument, "no pinned source for #{document.inspect}"
        text = File.read(File.join(DIR, file), encoding: "UTF-8")
        document == "Rack SPEC" ? rdoc_sections(text) : rfc_sections(text)
      end
    end

    def squeeze(text)
      text.gsub(/\s+/, " ").strip
    end

    # RFC plain text: a section starts at a line such as "5.1.  Field Line
    # Parsing" in the first column. Page headers and footers of paginated
    # RFCs are dropped, and words hyphenated across a line break are rejoined.
    def rfc_sections(text)
      current = nil
      lines = Hash.new { |hash, key| hash[key] = [] }
      text.each_line(chomp: true) do |line|
        line = line.delete("\f")
        next if line.match?(/\[Page \d+\]\s*\z/) || line.match?(/\ARFC \d+ .* \d{4}\s*\z/)

        if (heading = line.match(/\A(\d+(?:\.\d+)*)\.\s{2}\S/))
          current = heading[1]
        elsif current
          lines[current] << line
        end
      end
      lines.transform_values { |body| squeeze(body.join("\n").gsub(/(\w)-\n\s*/, '\1-')) }
    end

    # RDoc: a section starts at a heading line; <tt>, +word+ and {text}[url]
    # markup is removed.
    def rdoc_sections(text)
      current = nil
      lines = Hash.new { |hash, key| hash[key] = [] }
      text.each_line(chomp: true) do |line|
        plain = line.gsub(%r{</?tt>}, "").gsub(/\+(\w+)\+/, '\1').gsub(/\{([^}]*)\}\[[^\]]*\]/, '\1')
        if (heading = plain.match(/\A=+\s+(.*\S)\s*\z/))
          current = heading[1]
        elsif current
          lines[current] << plain.sub(/\A\s*\*\s+/, "")
        end
      end
      lines.transform_values { |body| squeeze(body.join("\n")) }
    end
  end
end
