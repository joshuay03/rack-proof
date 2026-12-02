# frozen_string_literal: true

require_relative "scenario"

module RackProof
  # Generates request scenarios from a seed.
  #
  # The generator builds a syntactically ordinary request and then, some of
  # the time, damages it in one of the ways real clients and attackers do. It
  # has no notion of what the right answer is: every generated input is
  # judged by the oracle. Inputs the oracle does not cover are reported as
  # unsupported, so widening the generator can never widen what counts as
  # passing.
  class Generator
    METHODS = %w[GET GET GET HEAD POST PUT DELETE OPTIONS PATCH].freeze
    PATH_CHARS = [*"a".."z", *"A".."Z", *"0".."9", "-", ".", "_", "~", "!", "$", "&", "'", "(", ")",
                  "*", "+", ",", ";", "=", ":", "@", "%41", "%2F", "%20", "%c3%a9"].freeze
    QUERY_CHARS = (PATH_CHARS + ["/", "?", "=", "&"]).freeze
    NAMES = %w[Accept User-Agent Accept-Encoding Accept-Language Cookie Referer Cache-Control
               If-None-Match X-Request-Id X-Forwarded-For Authorization Content-Type Connection
               X-A x-lower X-UPPER X.Dot X!Bang X-1].freeze
    VALUE_CHARS = [*"a".."z", *"A".."Z", *"0".."9", " ", " ", "\t", ",", ";", "=", "/", "\"", "(",
                   ")", ":", "*", "-", "\xE9".b, "\xFF".b].freeze
    OWS = ["", "", " ", " ", "  ", "\t", " \t "].freeze

    # Ways to damage or vary a request. Each returns the octets to send.
    MUTATIONS = {
      drop_host: ->(g, r) { g.render(r, fields: r[:fields].reject { |n, _| n.casecmp?("host") }) },
      duplicate_host: lambda { |g, r|
        g.render(r, fields: r[:fields] + [[%w[Host host HOST].sample(random: g.random), "other.example"]])
      },
      space_before_colon: ->(g, r) { g.damage_field(r) { |n, v| "#{n}#{[" ", "\t", "  "].sample(random: g.random)}:#{v}" } },
      no_colon: ->(g, r) { g.damage_field(r) { |n, _| n } },
      empty_name: ->(g, r) { g.damage_field(r) { |_, v| ":#{v}" } },
      bad_name: ->(g, r) { g.damage_field(r) { |n, v| "#{n}#{["(", ")", "@", "[", "/", "\"", "{"].sample(random: g.random)}x:#{v}" } },
      bad_content_length: lambda { |g, r|
        g.render(g.without_body(r), fields: g.without_body(r)[:fields] + [["Content-Length", ["abc", "-1", "1 2", "+0", "0x0", "0.0", ""].sample(random: g.random)]])
      },
      conflicting_content_length: lambda { |g, r|
        g.render(g.without_body(r), fields: g.without_body(r)[:fields] + [%w[Content-Length 0], %w[content-length 5]])
      },
      repeated_content_length: lambda { |g, r|
        extra = [[%w[Content-Length 0], %w[content-length 0]], [["Content-Length", "0, 0"]], [["Content-Length", "0,0,0"]]].sample(random: g.random)
        g.render(g.without_body(r), fields: g.without_body(r)[:fields] + extra)
      },
      control_in_target: lambda { |g, r|
        g.render(r, target: r[:target].dup.insert(g.random.rand(1..r[:target].length), ["\x00", "\x01", "\x7f", "\x1b", "\t"].sample(random: g.random)))
      },
      missing_version: ->(g, r) { g.render(r, version: nil) },
      bad_version: ->(g, r) { g.render(r, version: %w[HTTP/1.1x http/1.1 HTTP/1 HTTP/11 HTTPS/1.1 HTTP/1.1.1].sample(random: g.random)) },
      other_version: ->(g, r) { g.render(r, version: %w[HTTP/2.0 HTTP/1.2 HTTP/0.9 HTTP/3.0 HTTP/1.9].sample(random: g.random)) },
      extra_word: ->(g, r) { g.render(r, target: "#{r[:target]} extra") },
      double_space: ->(g, r) { g.render(r).sub(" ", "  ") },
      tab_separator: ->(g, r) { g.render(r).sub(" ", "\t") },
      lowercase_method: ->(g, r) { g.render(r, method: r[:method].downcase) },
      odd_method: ->(g, r) { g.render(r, method: %w[TRACE PROPFIND MKCOL G(T GE:T].sample(random: g.random)) },
      connect: ->(g, r) { g.render(r, method: "CONNECT", target: "example.com:443") },
      truncate: lambda { |g, r|
        bytes = g.render(r)
        bytes.byteslice(0, g.random.rand(0...bytes.bytesize))
      },
      bare_lf: ->(g, r) { g.render(r).gsub("\r\n", "\n") },
      one_bare_lf: ->(g, r) { g.render(g.without_body(r)).sub("\r\n", "\n") },
      bare_cr: ->(g, r) { g.damage_field(r) { |n, v| "#{n}:#{v}\rx" } },
      obs_fold: ->(g, r) { g.damage_field(r) { |n, v| "#{n}:#{v}\r\n#{[" ", "\t", "  "].sample(random: g.random)}folded" } },
      whitespace_before_fields: ->(g, r) { g.render(r).sub("\r\n", "\r\n ignored\r\n") },
      leading_crlf: ->(g, r) { "\r\n#{g.render(r)}" },
      nul_in_value: ->(g, r) { g.damage_field(r) { |n, v| "#{n}:#{v}\x00y" } },
      control_in_value: ->(g, r) { g.damage_field(r) { |n, v| "#{n}:#{v}\x01y" } },
      underscore_name: ->(g, r) { g.render(r, fields: r[:fields] + [%w[X_Under score]]) },
      underscore_collision: ->(g, r) { g.render(r, fields: r[:fields] + [%w[X-Dup real], %w[X_Dup spoofed]].shuffle(random: g.random)) },
      repeated_singleton: ->(g, r) { g.render(r, fields: r[:fields] + [%w[User-Agent one], %w[user-agent two]]) },
      expect_continue: ->(g, r) { g.render(r, fields: r[:fields] + [%w[Expect 100-continue]]) },
      expect_other: ->(g, r) { g.render(r, fields: r[:fields] + [%w[Expect something]]) },
      chunked_and_content_length: lambda { |g, r|
        c = g.with_chunked(g.without_body(r))
        g.render(c, fields: c[:fields] + [%w[Content-Length 3]])
      },
      transfer_encoding_not_chunked: lambda { |g, r|
        g.render(g.without_body(r), fields: g.without_body(r)[:fields] + [["Transfer-Encoding", ["gzip", "chunked, gzip", "identity"].sample(random: g.random)]])
      },
      transfer_coding_unknown: lambda { |g, r|
        c = g.with_chunked(g.without_body(r))
        g.render(c, fields: c[:fields].map { |n, v| n == "Transfer-Encoding" ? [n, "gzip, chunked"] : [n, v] })
      },
      chunked_in_http10: ->(g, r) { g.render(g.with_chunked(g.without_body(r)), version: "HTTP/1.0") },
      absolute_target: ->(g, r) { g.render(r, target: "#{%w[http https HTTP].sample(random: g.random)}://other.example#{r[:target]}") },
      absolute_target_empty_path: ->(g, r) { g.render(r, target: "http://other.example") },
      asterisk_target: ->(g, r) { g.render(r, method: "OPTIONS", target: "*") },
      fragment_target: ->(g, r) { g.render(r, target: "#{r[:target]}#frag") },
      bad_percent: ->(g, r) { g.render(r, target: "#{r[:target]}%zz") }
    }.freeze

    attr_reader :random

    def initialize(seed:, mutation_rate: 0.45)
      @seed = seed
      @random = Random.new(seed)
      @mutation_rate = mutation_rate
    end

    # The first +count+ scenarios for this seed. The same seed always yields
    # the same scenarios.
    def take(count)
      Array.new(count) { |i| scenario(i) }
    end

    def scenario(index)
      request = build
      mutation = @random.rand < @mutation_rate ? MUTATIONS.keys.sample(random: @random) : nil
      input = (mutation ? MUTATIONS.fetch(mutation).call(self, request) : render(request)).b
      Scenario.new(id: "generated/#{@seed}/#{index}", input: input, splits: splits(input),
                   description: mutation ? "generated request, damaged: #{mutation}" : "generated request")
    end

    def build
      target = "/#{Array.new(@random.rand(0..3)) { segment(PATH_CHARS, 1..8) }.join("/")}"
      target += "/" if @random.rand < 0.2
      target += "?#{segment(QUERY_CHARS, 0..16)}" if @random.rand < 0.5
      fields = Array.new(@random.rand(0..5)) { [NAMES.sample(random: @random), value] }
      fields.insert(@random.rand(0..fields.length), [%w[Host Host host HOST hOsT].sample(random: @random), "example.com"])
      request = { method: METHODS.sample(random: @random), target: target,
                  version: @random.rand < 0.75 ? "HTTP/1.1" : "HTTP/1.0", fields: fields, body: "".b }
      case @random.rand
      when 0...0.15 then with_content_length(request)
      when 0.15...0.27 then request[:version] == "HTTP/1.1" ? with_chunked(request) : request
      else request
      end
    end

    # The request with a body framed by Content-Length.
    def with_content_length(request)
      body = payload
      request.merge(method: %w[POST PUT PATCH].sample(random: @random), body: body,
                    fields: request[:fields] + [["Content-Length", body.bytesize.to_s]])
    end

    # The request with a chunked body.
    def with_chunked(request)
      body = payload
      wire = "".b
      until body.empty?
        piece = body.slice!(0, @random.rand(1..[body.bytesize, 9].min))
        size = piece.bytesize.to_s(16)
        size = size.upcase if @random.rand < 0.3
        wire << "#{size}#{";ext=1" if @random.rand < 0.15}\r\n".b << piece << "\r\n".b
      end
      wire << "0\r\n#{"X-Trailer: t\r\n" if @random.rand < 0.2}\r\n".b
      request.merge(method: %w[POST PUT PATCH].sample(random: @random), body: wire,
                    fields: request[:fields] + [["Transfer-Encoding", "chunked"]])
    end

    def without_body(request)
      framing = %w[content-length transfer-encoding]
      request.merge(body: "".b, fields: request[:fields].reject { |n, _| framing.include?(n.downcase) })
    end

    def render(request, **overrides)
      r = request.merge(overrides)
      line = [r[:method], r[:target], r[:version]].compact.join(" ")
      fields = r[:fields].map { |name, v| "#{name}:#{pad}#{v}#{pad}\r\n" }.join
      "#{line}\r\n#{fields}\r\n".b + r[:body]
    end

    # Render with one field line replaced by whatever the block returns.
    def damage_field(request)
      victim = @random.rand(request[:fields].length)
      lines = request[:fields].each_with_index.map do |(name, v), i|
        i == victim ? yield(name, " #{v}") : "#{name}: #{v}"
      end
      "#{[request[:method], request[:target], request[:version]].join(" ")}\r\n#{lines.map { |l| "#{l}\r\n" }.join}\r\n".b + request[:body]
    end

    private

    def segment(alphabet, length)
      Array.new(@random.rand(length)) { alphabet.sample(random: @random) }.join
    end

    def value
      segment(VALUE_CHARS, 0..12).b.sub(/\A[ \t]+/n, "").sub(/[ \t]+\z/n, "")
    end

    def pad
      OWS.sample(random: @random)
    end

    # A request body: any octets, including ones that look like framing.
    def payload
      Array.new(@random.rand(1..24)) { [@random.rand(256), 13, 10, 48, 97].sample(random: @random) }.pack("C*")
    end

    # Where to split the input across writes. Positions between a CR and its
    # LF, and around the end of the head, are favored: that is where
    # reassembly bugs live.
    def splits(input)
      return [] if input.bytesize < 2 || @random.rand < 0.35

      interesting = []
      input.each_byte.with_index { |b, i| interesting << i + 1 if b == 13 }
      Array.new(@random.rand(1..4)) do
        if !interesting.empty? && @random.rand < 0.5
          interesting.sample(random: @random)
        else
          @random.rand(1...input.bytesize)
        end
      end
    end
  end
end
