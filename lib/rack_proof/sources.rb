# frozen_string_literal: true

module RackProof
  # The pinned normative texts in sources/, a check that a quotation is in
  # them word for word, and the list of each text's normative statements.
  #
  # A quotation matches if, after whitespace is collapsed, it occurs in the
  # cited section of the cited document. For RFCs a section is identified by
  # its number (appendices by their letter); for the Rack specification by its
  # heading. Line wrapping, page furniture and RDoc markup are the only
  # differences tolerated.
  module Sources
    DIR = File.expand_path("../../sources", __dir__)

    # A pinned document. +keywords+ is how its normative statements are
    # recognized: :bcp14 for the capitalized key words of RFC 2119 and RFC
    # 8174, :lowercase for texts that predate that convention or never adopted
    # it, :none for texts with no conformance statements.
    Document = Data.define(:name, :file, :title, :date, :keywords)

    DOCUMENTS = [
      Document.new("RFC 9110", "rfc9110.txt", "HTTP Semantics", "June 2022", :bcp14),
      Document.new("RFC 9112", "rfc9112.txt", "HTTP/1.1", "June 2022", :bcp14),
      Document.new("RFC 9931", "rfc9931.txt",
                   "Security Considerations for Optimistic Protocol Transitions in HTTP/1.1", "March 2026", :bcp14),
      Document.new("RFC 1945", "rfc1945.txt", "Hypertext Transfer Protocol -- HTTP/1.0", "May 1996", :lowercase),
      Document.new("RFC 3875", "rfc3875.txt", "The Common Gateway Interface (CGI) Version 1.1", "October 2004", :bcp14),
      Document.new("RFC 3986", "rfc3986.txt", "Uniform Resource Identifier (URI): Generic Syntax", "January 2005", :lowercase),
      Document.new("RFC 6265", "rfc6265.txt", "HTTP State Management Mechanism", "April 2011", :bcp14),
      Document.new("RFC 6455", "rfc6455.txt", "The WebSocket Protocol", "December 2011", :bcp14),
      Document.new("RFC 6585", "rfc6585.txt", "Additional HTTP Status Codes", "April 2012", :bcp14),
      Document.new("RFC 8297", "rfc8297.txt", "An HTTP Status Code for Indicating Hints", "December 2017", :bcp14),
      Document.new("RFC 5234", "rfc5234.txt", "Augmented BNF for Syntax Specifications: ABNF", "January 2008", :none),
      Document.new("RFC 7405", "rfc7405.txt", "Case-Sensitive String Support in ABNF", "December 2014", :bcp14),
      Document.new("RFC 2119", "rfc2119.txt", "Key words for use in RFCs to Indicate Requirement Levels", "March 1997", :bcp14),
      Document.new("RFC 8174", "rfc8174.txt", "Ambiguity of Uppercase vs Lowercase in RFC 2119 Key Words", "May 2017", :bcp14),
      Document.new("Rack SPEC", "rack-3.2.9-SPEC.rdoc", "Rack Specification (rack 3.2.9)", "rack 3.2.9", :lowercase)
    ].freeze
    FILES = DOCUMENTS.to_h { |d| [d.name, d.file] }.freeze

    BCP14 = /\b(MUST|REQUIRED|SHALL|SHOULD|RECOMMENDED|MAY|OPTIONAL)\b/
    LOWERCASE = /\b(must|should|may|required|cannot)\b/i

    # A normative statement: the section it is in and its text.
    Passage = Data.define(:document, :section, :text)

    class UnknownDocument < StandardError; end

    module_function

    def documents = DOCUMENTS.map(&:name)

    def document(name)
      DOCUMENTS.find { |d| d.name == name } or raise UnknownDocument, "no pinned source for #{name.inspect}"
    end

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
    def sections(name)
      @sections ||= {}
      @sections[name] ||= begin
        doc = document(name)
        text = File.read(File.join(DIR, doc.file), encoding: "UTF-8").delete_prefix("﻿")
        doc.file.end_with?(".rdoc") ? rdoc_sections(text) : rfc_sections(text, keep_heading: name == "RFC 2119")
      end
    end

    # Every normative statement of +name+, in document order: each sentence
    # that uses a key word as the document's convention defines them.
    def normative_passages(name)
      @passages ||= {}
      @passages[name] ||= find_passages(name).freeze
    end

    def find_passages(name)
      pattern = { bcp14: BCP14, lowercase: LOWERCASE, none: nil }.fetch(document(name).keywords)
      return [] unless pattern

      sections(name).flat_map do |section, body|
        sentences(body).grep(pattern).map { |sentence| Passage.new(name, section, sentence) }
      end.uniq
    end

    ABBREVIATIONS = /(?:\b(?:e\.g|i\.e|etc|cf|vs|Sec|al|Ed|resp)\.|\b[A-Z]\.)\z/

    # Split collapsed text into sentences. A sentence ends at ".", "!" or "?"
    # followed by a space and a capital letter, quotation mark or bracket,
    # except after common abbreviations.
    def sentences(text)
      out = []
      current = +""
      text.split(/(?<=[.!?])\s+(?=[A-Z"(\[*])/).each do |piece|
        current << (current.empty? ? piece : " #{piece}")
        next if current.match?(ABBREVIATIONS)

        out << current
        current = +""
      end
      out << current unless current.empty?
      out
    end

    def squeeze(text)
      text.gsub(/\s+/, " ").strip
    end

    HEADING = /\A(?:Appendix\s+)?((?:\d+|[A-Z])(?:\.\d+)*)\.?\s+(\S.*)\z/

    # RFC plain text: a section starts at a numbered (or lettered) line in the
    # first column. Body text is indented, so it never matches. Page headers
    # and footers of paginated RFCs are dropped, and words hyphenated across a
    # line break are rejoined.
    def rfc_sections(text, keep_heading: false)
      current = nil
      lines = Hash.new { |hash, key| hash[key] = [] }
      text.each_line(chomp: true) do |line|
        line = line.delete("\f")
        next if line.match?(/\[Page \d+\]\s*\z/) || line.match?(/\ARFC \d+ .* \d{4}\s*\z/)

        if (heading = line.match(HEADING))
          current = heading[1]
          lines[current] << heading[2] if keep_heading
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
