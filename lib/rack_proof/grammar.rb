# frozen_string_literal: true

require_relative "scenario"

module RackProof
  # Structural ABNF / predicate-driven negative and boundary scenario generator.
  #
  # Instead of hand-picking ad-hoc negative examples (which can easily test
  # multi-digit major versions while forgetting multi-digit minor versions, or
  # empty ports while forgetting non-digit ports), each HTTP/1.x and Rack
  # grammar production is described structurally with character classes,
  # repetition bounds, delimiters, optional groups, alternations, and case
  # sensitivity.
  #
  # Negative and boundary inputs are derived mechanically from that structure:
  #   - wrong character classes (e.g., alpha in DIGIT, non-tchar in token)
  #   - arity and boundary violations (empty, extra delimiter, multi-digit
  #     where a single DIGIT is required, 64-bit / 32-bit numeric overflow)
  #   - case variants (uppercase / lowercase / mixed-case on both
  #     case-insensitive and case-sensitive literals)
  #   - leading, trailing, and interior garbage (e.g., "2abc" for 1*DIGIT)
  #
  # Like RackProof::Generator, this module never decides whether a derived
  # input is valid or invalid: every scenario is judged solely by the Lean
  # oracle.
  module Grammar
    # One structurally derived string value from a grammar node.
    Derivation = Data.define(:label, :category, :value)

    # An ABNF character class with canonical valid sample, representative
    # invalid octets outside the class, and optional boundary octets inside it.
    CharClass = Data.define(:name, :canonical, :invalid, :boundary, :case_sensitive) do
      def initialize(name:, canonical:, invalid:, boundary: [], case_sensitive: true)
        super(name: name.to_sym, canonical: canonical.b, invalid: invalid.map(&:b).freeze,
              boundary: boundary.map(&:b).freeze, case_sensitive: case_sensitive)
      end

      def sample(count = 1)
        return "".b if count <= 0

        (canonical * count).b
      end

      def mutations(prefix = name)
        out = []
        invalid.each_with_index do |bad, i|
          out << Derivation.new(label: "#{prefix}_wrong_class_#{i}", category: :wrong_char_class, value: bad)
        end
        boundary.each_with_index do |edge, i|
          next if edge == canonical

          out << Derivation.new(label: "#{prefix}_boundary_#{i}", category: :boundary, value: edge)
        end
        out
      end
    end

    # Fixed literal string or delimiter in a grammar production.
    Literal = Data.define(:text, :case_sensitive, :delimiter, :wrong_delimiter) do
      def initialize(text:, case_sensitive: true, delimiter: false, wrong_delimiter: nil)
        super(text: text.b, case_sensitive: case_sensitive, delimiter: delimiter,
              wrong_delimiter: wrong_delimiter&.b)
      end

      def canonical = text

      def mutations(prefix = "lit")
        out = []
        if delimiter
          out << Derivation.new(label: "#{prefix}_missing_delim", category: :delimiter, value: "".b)
          out << Derivation.new(label: "#{prefix}_double_delim", category: :delimiter, value: (text * 2).b)
          if wrong_delimiter
            out << Derivation.new(label: "#{prefix}_wrong_delim", category: :delimiter, value: wrong_delimiter)
          end
        else
          out.concat(case_variants(prefix))
          out << Derivation.new(label: "#{prefix}_empty", category: :arity, value: "".b) unless text.empty?
          if text.bytesize > 1
            out << Derivation.new(label: "#{prefix}_truncated", category: :boundary,
                                  value: text.byteslice(0, text.bytesize - 1))
          end
          out << Derivation.new(label: "#{prefix}_trailing_garbage", category: :garbage, value: "#{text}x".b)
        end
        out
      end

      private

      def case_variants(prefix)
        return [] unless text.match?(/[A-Za-z]/n)

        variants = []
        up = text.upcase
        down = text.downcase
        mixed = text.each_byte.with_index.map { |b, i| i.even? ? b.chr.upcase : b.chr.downcase }.join.b
        variants << Derivation.new(label: "#{prefix}_upper", category: :case_variant, value: up) if up != text
        variants << Derivation.new(label: "#{prefix}_lower", category: :case_variant, value: down) if down != text
        if mixed != text && mixed != up && mixed != down
          variants << Derivation.new(label: "#{prefix}_mixed", category: :case_variant, value: mixed)
        end
        variants
      end
    end

    # ABNF repetition `min*max element` (e.g., `1*1 DIGIT`, `1*DIGIT`, `*DIGIT`).
    Repeat = Data.define(:element, :min, :max, :canonical_value, :overflow, :case_variants_samples) do
      def initialize(element:, min: 0, max: nil, canonical_value: nil, overflow: nil, case_variants_samples: nil)
        default_count = [min, 1].max
        canon = (canonical_value || element.sample(default_count)).b
        super(element: element, min: min, max: max, canonical_value: canon,
              overflow: overflow&.map(&:b)&.freeze,
              case_variants_samples: case_variants_samples&.map(&:b)&.freeze)
      end

      def canonical = canonical_value

      def mutations(prefix = element.name)
        out = []

        # Arity / boundary: empty or underflow.
        if min.positive?
          out << Derivation.new(label: "#{prefix}_empty", category: :arity, value: "".b)
          if min > 1
            out << Derivation.new(label: "#{prefix}_underflow", category: :arity,
                                  value: element.sample(min - 1))
          end
        else
          out << Derivation.new(label: "#{prefix}_empty_boundary", category: :boundary, value: "".b)
        end

        # Arity: max + 1 overflow (for bounded repetitions like single DIGIT or 1*4 HEXDIG).
        if max
          if max == 1 && element.name == :digit
            out << Derivation.new(label: "#{prefix}_multi_leading_zero", category: :arity, value: "0#{canonical}".b)
            out << Derivation.new(label: "#{prefix}_multi_trailing_zero", category: :arity, value: "#{canonical}0".b)
          else
            out << Derivation.new(label: "#{prefix}_above_max", category: :arity,
                                  value: element.sample(max + 1))
          end
        end

        # Numeric / length overflow boundaries (e.g. 2^31, 2^64).
        overflow&.each_with_index do |val, i|
          out << Derivation.new(label: "#{prefix}_overflow_#{i}", category: :overflow, value: val)
        end

        # Character-class violations: pure, trailing garbage, leading garbage, interior.
        bad_primary = element.invalid.first
        if bad_primary
          pure_bad = bad_primary == "a".b && (max.nil? || max > 1) ? "abc".b : bad_primary
          out << Derivation.new(label: "#{prefix}_wrong_class", category: :wrong_char_class, value: pure_bad)
          out << Derivation.new(label: "#{prefix}_trailing_garbage", category: :garbage,
                                value: "#{canonical}#{pure_bad}".b)
          out << Derivation.new(label: "#{prefix}_leading_garbage", category: :garbage,
                                value: "#{pure_bad}#{canonical}".b)
          out << Derivation.new(label: "#{prefix}_interior_wrong", category: :wrong_char_class,
                                value: "#{canonical}#{bad_primary}#{canonical}".b)
        end

        element.invalid.drop(1).each_with_index do |bad, i|
          out << Derivation.new(label: "#{prefix}_bad_char_#{i + 1}", category: :wrong_char_class,
                                value: "#{canonical}#{bad}".b)
        end

        # Boundary characters inside the valid class.
        element.boundary.each_with_index do |edge, i|
          next if edge == canonical

          out << Derivation.new(label: "#{prefix}_boundary_#{i}", category: :boundary, value: edge)
        end

        # Explicit case variants on repetitions (e.g., uppercase hex digits or mixed-case token).
        case_variants_samples&.each_with_index do |cv, i|
          next if cv == canonical

          out << Derivation.new(label: "#{prefix}_case_#{i}", category: :case_variant, value: cv)
        end

        out
      end
    end

    # Ordered sequence of named parts `[[:name, node], ...]`.
    # Every part is systematically mutated in isolation while all sibling parts
    # stay at their canonical form, preventing asymmetric coverage gaps (such
    # as testing major version overflow without minor version overflow).
    Seq = Data.define(:parts, :extra_suffix, :whole_garbage) do
      def initialize(parts:, extra_suffix: nil, whole_garbage: true)
        normalized = parts.map.with_index do |entry, i|
          entry.is_a?(Array) ? [entry[0].to_s, entry[1]] : ["p#{i}", entry]
        end.freeze
        super(parts: normalized, extra_suffix: extra_suffix&.b, whole_garbage: whole_garbage)
      end

      def canonical
        parts.map { |_, node| node.canonical }.join.b
      end

      def mutations(prefix = nil)
        out = []
        base = parts.map { |_, node| node.canonical }

        parts.each_with_index do |(part_name, node), idx|
          part_prefix = prefix ? "#{prefix}_#{part_name}" : part_name
          node.mutations(part_prefix).each do |m|
            assembled = base.each_with_index.map { |v, i| i == idx ? m.value : v }.join.b
            out << Derivation.new(label: m.label, category: m.category, value: assembled)
          end
        end

        if extra_suffix
          tag = prefix ? "#{prefix}_extra_delim" : "extra_delim"
          out << Derivation.new(label: tag, category: :delimiter, value: "#{canonical}#{extra_suffix}".b)
        end

        if whole_garbage
          tag = prefix ? "#{prefix}_" : ""
          out << Derivation.new(label: "#{tag}trailing_garbage", category: :garbage, value: "#{canonical}x".b)
          out << Derivation.new(label: "#{tag}leading_garbage", category: :garbage, value: "x#{canonical}".b)
        end

        out
      end
    end

    # Optional group `[ part ]` (e.g., `[ ":" port ]` or `[ chunk-ext ]`).
    Opt = Data.define(:part, :canonical_present, :duplicate_sample) do
      def initialize(part:, canonical_present: false, duplicate_sample: nil)
        super(part: part, canonical_present: canonical_present, duplicate_sample: duplicate_sample&.b)
      end

      def canonical
        canonical_present ? part.canonical : "".b
      end

      def mutations(prefix = "opt")
        out = []
        out << Derivation.new(label: "#{prefix}_omitted", category: :boundary, value: "".b) if canonical_present
        out << Derivation.new(label: "#{prefix}_present", category: :boundary, value: part.canonical) unless canonical_present
        out.concat(part.mutations(prefix))
        dup_val = duplicate_sample || "#{part.canonical}#{part.canonical}".b
        out << Derivation.new(label: "#{prefix}_duplicated", category: :delimiter, value: dup_val)
        out
      end
    end

    # Alternation `branch1 / branch2 / ...`.
    Alt = Data.define(:branches) do
      def initialize(branches:)
        normalized = branches.map.with_index do |entry, i|
          entry.is_a?(Array) ? [entry[0].to_s, entry[1]] : ["alt#{i}", entry]
        end.freeze
        super(branches: normalized)
      end

      def canonical
        branches.first[1].canonical
      end

      def mutations(prefix = nil)
        out = []
        branches.each_with_index do |(name, node), i|
          branch_prefix = prefix ? "#{prefix}_#{name}" : name
          out << Derivation.new(label: "#{branch_prefix}_canonical", category: :boundary, value: node.canonical) if i.positive?
          out.concat(node.mutations(branch_prefix))
        end
        out
      end
    end

    # RFC 9110 `#element` comma-delimited list production.
    DelimitedList = Data.define(:element, :sep, :space, :min, :second_sample) do
      def initialize(element:, sep: ",", space: " ", min: 1, second_sample: nil)
        super(element: element, sep: sep.b, space: space.b, min: min, second_sample: second_sample&.b)
      end

      def canonical
        element.canonical
      end

      def mutations(prefix = "list")
        c = element.canonical
        out = []
        out << Derivation.new(label: "#{prefix}_empty", category: :arity, value: "".b) if min.positive?
        out << Derivation.new(label: "#{prefix}_only_sep", category: :delimiter, value: sep)
        out << Derivation.new(label: "#{prefix}_leading_empty", category: :delimiter, value: "#{sep}#{space}#{c}".b)
        out << Derivation.new(label: "#{prefix}_trailing_empty", category: :delimiter, value: "#{c}#{sep}#{space}".b)
        out << Derivation.new(label: "#{prefix}_duplicate", category: :arity, value: "#{c}#{sep}#{space}#{c}".b)
        if second_sample
          out << Derivation.new(label: "#{prefix}_distinct_second", category: :boundary,
                                value: "#{c}#{sep}#{space}#{second_sample}".b)
        end
        element.mutations(prefix).each do |m|
          out << m
        end
        out
      end
    end

    # A named grammar production bound to a request/response wrapper that turns
    # each derived value into one or more RackProof::Scenario objects.
    Production = Data.define(:name, :abnf, :rule, :builder) do
      def derivations
        seen = {}
        rule.mutations(name.to_s).each_with_object([]) do |d, acc|
          next if seen.key?(d.value)

          seen[d.value] = true
          acc << d
        end
      end

      def scenarios
        derivations.flat_map do |d|
          Array(builder.call(d))
        end
      end
    end

    # --- Standard RFC character classes ---

    DIGIT = CharClass.new(
      name: :digit,
      canonical: "1",
      invalid: ["a", "-", "+", " ", "\x01"],
      boundary: %w[0 9]
    )

    HEXDIG = CharClass.new(
      name: :hexdig,
      canonical: "5",
      invalid: ["g", "-", " ", "\x01"],
      boundary: %w[0 a A f F],
      case_sensitive: false
    )

    TCHAR = CharClass.new(
      name: :tchar,
      canonical: "X-Tok",
      invalid: ["(", " ", ":", "/", "\x00", "\x7f"],
      boundary: %w[X!Bang X~Tilde X_Under]
    )

    REG_NAME_CHAR = CharClass.new(
      name: :reg_name,
      canonical: "example.com",
      invalid: [" ", "/", "@", "[", "\x00"],
      boundary: %w[localhost a]
    )

    PCHAR = CharClass.new(
      name: :pchar,
      canonical: "path",
      invalid: [" ", "#", "\x00", "\x7f"],
      boundary: %w[a%20b a.b]
    )

    # --- Combinator constructors ---

    def self.lit(text, case_sensitive: true, delimiter: false, wrong_delimiter: nil)
      Literal.new(text: text, case_sensitive: case_sensitive, delimiter: delimiter,
                  wrong_delimiter: wrong_delimiter)
    end

    def self.rep(element, min: 0, max: nil, canonical: nil, overflow: nil, case_variants: nil)
      Repeat.new(element: element, min: min, max: max, canonical_value: canonical,
                 overflow: overflow, case_variants_samples: case_variants)
    end

    def self.seq(parts, extra_suffix: nil, whole_garbage: true)
      Seq.new(parts: parts, extra_suffix: extra_suffix, whole_garbage: whole_garbage)
    end

    def self.opt(part, canonical_present: false, duplicate_sample: nil)
      Opt.new(part: part, canonical_present: canonical_present, duplicate_sample: duplicate_sample)
    end

    def self.alt(branches)
      Alt.new(branches: branches)
    end

    def self.list(element, sep: ",", space: " ", min: 1, second_sample: nil)
      DelimitedList.new(element: element, sep: sep, space: space, min: min, second_sample: second_sample)
    end

    # --- Grammar productions ---

    def self.build_productions
      [
        # 1. HTTP-version = "HTTP/" DIGIT "." DIGIT (RFC 9112 §2.3)
        Production.new(
          name: :http_version,
          abnf: 'HTTP-version = "HTTP/" DIGIT "." DIGIT',
          rule: seq(
            [
              [:name, lit("HTTP/", case_sensitive: true)],
              [:major, rep(DIGIT, min: 1, max: 1, canonical: "1")],
              [:dot, lit(".", delimiter: true, wrong_delimiter: ",")],
              [:minor, rep(DIGIT, min: 1, max: 1, canonical: "1")]
            ],
            extra_suffix: ".1"
          ),
          builder: lambda do |d|
            Scenario.new(
              id: "grammar/http_version/#{d.label}",
              input: "GET / #{d.value}\r\nHost: example.com\r\n\r\n".b,
              description: "grammar http_version (#{d.category}): #{d.value.inspect}"
            )
          end
        ),

        # 2. method = token = 1*tchar (RFC 9110 §9.1, case-sensitive)
        Production.new(
          name: :method,
          abnf: "method = 1*tchar",
          rule: seq(
            [
              [:token, rep(
                TCHAR,
                min: 1,
                canonical: "GET",
                case_variants: %w[get Get gEt]
              )]
            ],
            whole_garbage: false
          ),
          builder: lambda do |d|
            Scenario.new(
              id: "grammar/method/#{d.label}",
              input: "#{d.value} / HTTP/1.1\r\nHost: example.com\r\n\r\n".b,
              description: "grammar method (#{d.category}): #{d.value.inspect}"
            )
          end
        ),

        # 3. Host = uri-host [ ":" port ], port = *DIGIT (RFC 9110 §7.2, RFC 3986 §3.2.2)
        Production.new(
          name: :host,
          abnf: 'Host = ( IP-literal / reg-name ) [ ":" *DIGIT ]',
          rule: alt([
            [:reg, seq(
              [
                [:host, rep(REG_NAME_CHAR, min: 0, canonical: "example.com")],
                [:port_opt, opt(
                  seq(
                    [
                      [:colon, lit(":", delimiter: true, wrong_delimiter: ";")],
                      [:port, rep(DIGIT, min: 0, canonical: "80", overflow: ["65536", "99999999"])]
                    ],
                    whole_garbage: false
                  ),
                  canonical_present: false,
                  duplicate_sample: ":80:90"
                )]
              ],
              whole_garbage: false
            )],
            [:ipv6, seq(
              [
                [:open, lit("[", delimiter: true)],
                [:addr, lit("::1", case_sensitive: false)],
                [:close, lit("]", delimiter: true)],
                [:port_opt, opt(
                  seq(
                    [
                      [:colon, lit(":", delimiter: true)],
                      [:port, rep(DIGIT, min: 0, canonical: "8080")]
                    ],
                    whole_garbage: false
                  ),
                  canonical_present: false,
                  duplicate_sample: ":80:90"
                )]
              ],
              whole_garbage: false
            )],
            [:empty_host_empty_port, lit(":", case_sensitive: true)]
          ]),
          builder: lambda do |d|
            Scenario.new(
              id: "grammar/host/#{d.label}",
              input: "GET / HTTP/1.1\r\nHost: #{d.value}\r\n\r\n".b,
              description: "grammar host (#{d.category}): #{d.value.inspect}"
            )
          end
        ),

        # 4. Content-Length = 1*DIGIT (RFC 9110 §8.6) with comma-list checks (RFC 9112 §6.3)
        Production.new(
          name: :content_length,
          abnf: "Content-Length = 1*DIGIT",
          rule: list(
            rep(
              DIGIT,
              min: 1,
              canonical: "2",
              overflow: ["18446744073709551621", "2147483648"]
            ),
            sep: ",",
            space: " ",
            min: 1,
            second_sample: "5"
          ),
          builder: lambda do |d|
            Scenario.new(
              id: "grammar/content_length/#{d.label}",
              input: "POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: #{d.value}\r\n\r\nhi".b,
              description: "grammar content_length (#{d.category}): #{d.value.inspect}"
            )
          end
        ),

        # 5. Transfer-Encoding = 1#transfer-coding (RFC 9112 §6.1 / RFC 9110 §10.1.4)
        Production.new(
          name: :transfer_encoding,
          abnf: 'Transfer-Encoding = 1#( token *( OWS ";" OWS token "=" ( token / quoted-string ) ) )',
          rule: list(
            seq(
              [
                [:coding, lit("chunked", case_sensitive: false)],
                [:param, opt(
                  seq(
                    [
                      [:semi, lit(";", delimiter: true)],
                      [:pname, rep(TCHAR, min: 1, canonical: "a")],
                      [:eq, lit("=", delimiter: true)],
                      [:pval, alt([
                        [:tok, rep(TCHAR, min: 1, canonical: "b")],
                        [:qstr, seq(
                          [
                            [:qopen, lit('"', delimiter: true)],
                            [:qbody, lit("v", case_sensitive: true)],
                            [:qclose, lit('"', delimiter: true)]
                          ],
                          whole_garbage: false
                        )]
                      ])]
                    ],
                    whole_garbage: false
                  ),
                  canonical_present: false
                )]
              ],
              whole_garbage: true
            ),
            sep: ",",
            space: " ",
            min: 1,
            second_sample: "gzip"
          ),
          builder: lambda do |d|
            Scenario.new(
              id: "grammar/transfer_encoding/#{d.label}",
              input: "POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: #{d.value}\r\n\r\n0\r\n\r\n".b,
              description: "grammar transfer_encoding (#{d.category}): #{d.value.inspect}"
            )
          end
        ),

        # 6. Expect = 1#expectation (RFC 9110 §10.1.1, case-insensitive "100-continue")
        # Also exercises Expect combined with malformed Content-Length and Transfer-Encoding.
        Production.new(
          name: :expect,
          abnf: 'Expect = 1#( "100-continue" )',
          rule: list(
            lit("100-continue", case_sensitive: false),
            sep: ",",
            space: " ",
            min: 1,
            second_sample: "other-expectation"
          ),
          builder: lambda do |d|
            scenarios = [
              Scenario.new(
                id: "grammar/expect/#{d.label}",
                input: "POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 2\r\nExpect: #{d.value}\r\n\r\nhi".b,
                description: "grammar expect (#{d.category}): #{d.value.inspect}"
              )
            ]
            # For case variants of 100-continue, also combine with invalid framing headers.
            if d.value.casecmp?("100-continue") && d.category == :case_variant && d.label.end_with?("_upper")
              scenarios << Scenario.new(
                id: "grammar/expect/#{d.label}_bad_cl",
                input: "POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 2abc\r\nExpect: #{d.value}\r\n\r\nhi".b,
                description: "grammar expect (#{d.category} + invalid Content-Length): #{d.value.inspect}"
              )
              scenarios << Scenario.new(
                id: "grammar/expect/#{d.label}_bad_te",
                input: "POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: gzip\r\nExpect: #{d.value}\r\n\r\n0\r\n\r\n".b,
                description: "grammar expect (#{d.category} + invalid Transfer-Encoding): #{d.value.inspect}"
              )
            end
            scenarios
          end
        ),

        # 7. field-name = token = 1*tchar (RFC 9110 §5.1) + Rack CGI underscore collisions
        Production.new(
          name: :field_name,
          abnf: "field-name = 1*tchar",
          rule: alt([
            [:token, rep(TCHAR, min: 1, canonical: "X-Custom")],
            [:reserved_ct, lit("Content_Type", case_sensitive: false)],
            [:reserved_cl, lit("Content_Length", case_sensitive: false)],
            [:reserved_te, lit("Transfer_Encoding", case_sensitive: false)]
          ]),
          builder: lambda do |d|
            Scenario.new(
              id: "grammar/field_name/#{d.label}",
              input: "GET / HTTP/1.1\r\nHost: example.com\r\n#{d.value}: val\r\n\r\n".b,
              description: "grammar field_name (#{d.category}): #{d.value.inspect}"
            )
          end
        ),

        # 8. chunk-size-line = 1*HEXDIG [ chunk-ext ] (RFC 9112 §7.1)
        Production.new(
          name: :chunk_size,
          abnf: 'chunk-size-line = 1*HEXDIG *( BWS ";" BWS token [ BWS "=" BWS ( token / quoted-string ) ] )',
          rule: seq(
            [
              [:size, rep(
                HEXDIG,
                min: 1,
                canonical: "5",
                overflow: ["100000005", "10000000000000000"],
                case_variants: %w[a A]
              )],
              [:ext, opt(
                seq(
                  [
                    [:semi, lit(";", delimiter: true)],
                    [:ename, rep(TCHAR, min: 1, canonical: "ext")],
                    [:eq_val, opt(
                      seq(
                        [
                          [:eq, lit("=", delimiter: true)],
                          [:eval, alt([
                            [:tok, rep(TCHAR, min: 1, canonical: "1")],
                            [:qstr, seq(
                              [
                                [:qopen, lit('"', delimiter: true)],
                                [:qbody, lit("v", case_sensitive: true)],
                                [:qclose, lit('"', delimiter: true)]
                              ],
                              whole_garbage: false
                            )]
                          ])]
                        ],
                        whole_garbage: false
                      ),
                      canonical_present: false
                    )]
                  ],
                  whole_garbage: false
                ),
                canonical_present: false
              )]
            ],
            whole_garbage: false
          ),
          builder: lambda do |d|
            # Supply matching payload bytes for valid small hex sizes (e.g. 0, 5, a, A, f, F)
            # so valid boundary chunk-size lines decode cleanly while malformed sizes fail fast.
            body_wire =
              if d.value.match?(/\A[0-9a-fA-F]{1,2}(?:;|\z)/n)
                hex_digits = d.value[/\A[0-9a-fA-F]+/n]
                len = hex_digits.to_i(16)
                if len.zero?
                  "#{d.value}\r\n\r\n".b
                else
                  "#{d.value}\r\n#{"x" * len}\r\n0\r\n\r\n".b
                end
              else
                "#{d.value}\r\nhello\r\n0\r\n\r\n".b
              end
            Scenario.new(
              id: "grammar/chunk_size/#{d.label}",
              input: "POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: chunked\r\n\r\n".b + body_wire,
              description: "grammar chunk_size (#{d.category}): #{d.value.inspect}"
            )
          end
        ),

        # 9. request-target (RFC 9112 §3.2): origin-form, absolute-form, authority-form, asterisk-form
        Production.new(
          name: :request_target,
          abnf: "request-target = origin-form / absolute-form / authority-form / asterisk-form",
          rule: alt([
            [:origin, seq(
              [
                [:slash, lit("/", delimiter: true, wrong_delimiter: "\\")],
                [:seg, rep(PCHAR, min: 0, canonical: "path")],
                [:pct, opt(
                  seq(
                    [
                      [:percent, lit("%", delimiter: true)],
                      [:h1, rep(HEXDIG, min: 1, max: 1, canonical: "4")],
                      [:h2, rep(HEXDIG, min: 1, max: 1, canonical: "1")]
                    ],
                    whole_garbage: false
                  ),
                  canonical_present: false
                )],
                [:query, opt(
                  seq(
                    [
                      [:qmark, lit("?", delimiter: true)],
                      [:qval, rep(PCHAR, min: 0, canonical: "k=v")]
                    ],
                    whole_garbage: false
                  ),
                  canonical_present: false
                )]
              ],
              whole_garbage: false
            )],
            [:absolute, seq(
              [
                [:scheme, lit("http", case_sensitive: false)],
                [:sep, lit("://", delimiter: true)],
                [:userinfo, opt(
                  seq(
                    [
                      [:user, lit("u", case_sensitive: true)],
                      [:at, lit("@", delimiter: true)]
                    ],
                    whole_garbage: false
                  ),
                  canonical_present: false,
                  duplicate_sample: "a@b@"
                )],
                [:host, rep(REG_NAME_CHAR, min: 1, canonical: "example.com")],
                [:path, lit("/abs", case_sensitive: true)]
              ],
              whole_garbage: false
            )],
            [:connect_authority, seq(
              [
                [:host, rep(REG_NAME_CHAR, min: 1, canonical: "example.com")],
                [:colon, lit(":", delimiter: true)],
                [:port, rep(DIGIT, min: 1, canonical: "443", overflow: ["0", "65536"])]
              ],
              extra_suffix: ":90",
              whole_garbage: false
            )],
            [:asterisk, lit("*", case_sensitive: true)]
          ]),
          builder: lambda do |d|
            method = d.label.include?("_connect_authority_") ? "CONNECT" : "GET"
            Scenario.new(
              id: "grammar/request_target/#{d.label}",
              input: "#{method} #{d.value} HTTP/1.1\r\nHost: example.com\r\n\r\n".b,
              description: "grammar request_target (#{d.category}): #{method} #{d.value.inspect}"
            )
          end
        )
      ].freeze
    end

    PRODUCTIONS = build_productions

    # Every production indexed by name.
    def self.production(name)
      PRODUCTIONS.find { |p| p.name == name.to_sym } ||
        raise(KeyError, "unknown grammar production: #{name.inspect}")
    end

    # The full deterministic catalog of ABNF-derived negative and boundary
    # scenarios across all registered productions.
    def self.scenarios
      @scenarios ||= PRODUCTIONS.flat_map(&:scenarios).freeze
    end

    # All scenarios derived from a single production.
    def self.scenarios_for(name)
      production(name).scenarios
    end
  end
end
