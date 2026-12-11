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

    # Ways to damage or vary a single request. Each returns the octets to send.
    MUTATIONS = {
      drop_host: ->(g, r) { g.render(r, fields: r[:fields].reject { |n, _| n.casecmp?("host") }) },
      duplicate_host: lambda { |g, r|
        g.render(r, fields: r[:fields] + [[%w[Host host HOST].sample(random: g.random), "other.example"]])
      },
      ipv6_host: lambda { |g, r|
        host = %w[[::1]:8080 [::ffff:192.0.2.1] [::ffff:192.0.2.1]:8080].sample(random: g.random)
        g.render(g.replace_host(r, host))
      },
      ipvfuture_host: ->(g, r) { g.render(g.replace_host(r, "[v1.fe80::a+en1]")) },
      invalid_ipv6_host: lambda { |g, r|
        host = %w[[1::2::3] [1:2:3:4:5:6:7:8:9] [::1]:abc].sample(random: g.random)
        g.render(g.replace_host(r, host))
      },
      space_before_colon: ->(g, r) { g.damage_field(r) { |n, v| "#{n}#{[" ", "\t", "  "].sample(random: g.random)}:#{v}" } },
      no_colon: ->(g, r) { g.damage_field(r) { |n, _| n } },
      empty_name: ->(g, r) { g.damage_field(r) { |_, v| ":#{v}" } },
      bad_name: ->(g, r) { g.damage_field(r) { |n, v| "#{n}#{["(", ")", "@", "[", "/", "\"", "{"].sample(random: g.random)}x:#{v}" } },
      bad_content_length: lambda { |g, r|
        base = g.without_body(r)
        g.render(base, fields: base[:fields] + [["Content-Length", ["abc", "-1", "1 2", "+0", "0x0", "0.0", ""].sample(random: g.random)]])
      },
      conflicting_content_length: lambda { |g, r|
        base = g.without_body(r)
        g.render(base, fields: base[:fields] + [%w[Content-Length 0], %w[content-length 5]])
      },
      repeated_content_length: lambda { |g, r|
        base = g.without_body(r)
        extra = [[%w[Content-Length 0], %w[content-length 0]], [["Content-Length", "0, 0"]], [["Content-Length", "0,0,0"]]].sample(random: g.random)
        g.render(base, fields: base[:fields] + extra)
      },
      content_length_leading_zero: lambda { |g, r|
        base = g.without_body(r)
        cl, body = [%w[05 hello], ["00", ""]].sample(random: g.random)
        g.render(base, method: %w[POST PUT PATCH].sample(random: g.random),
                       fields: base[:fields] + [["Content-Length", cl]], body: body.b)
      },
      content_length_overflow: lambda { |g, r|
        base = g.without_body(r)
        g.render(base, method: "POST", version: "HTTP/1.1",
                       fields: base[:fields] + [["Content-Length", "18446744073709551621"]], body: "hello".b)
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
      connect: ->(g, r) { g.render(g.without_body(r), method: "CONNECT", target: "example.com:443") },
      connect_bad_port: lambda { |g, r|
        target = %w[example.com: example.com:abc example.com].sample(random: g.random)
        g.render(g.without_body(r), method: "CONNECT", target: target, version: "HTTP/1.1")
      },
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
      repeated_cookie: ->(g, r) { g.render(r, fields: r[:fields] + [%w[Cookie a=1], %w[cookie b=2]]) },
      expect_continue: ->(g, r) { g.render(r, fields: r[:fields] + [%w[Expect 100-continue]]) },
      expect_other: ->(g, r) { g.render(r, fields: r[:fields] + [%w[Expect something]]) },
      chunked_and_content_length: lambda { |g, r|
        c = g.with_chunked(g.without_body(r))
        g.render(c, version: "HTTP/1.1", fields: c[:fields] + [%w[Content-Length 3]])
      },
      transfer_encoding_not_chunked: lambda { |g, r|
        base = g.without_body(r)
        g.render(base, fields: base[:fields] + [["Transfer-Encoding", ["gzip", "chunked, gzip", "identity"].sample(random: g.random)]])
      },
      transfer_coding_unknown: lambda { |g, r|
        c = g.with_chunked(g.without_body(r))
        g.render(c, version: "HTTP/1.1", fields: c[:fields].map { |n, v| n == "Transfer-Encoding" ? [n, "gzip, chunked"] : [n, v] })
      },
      chunked_in_http10: ->(g, r) { g.render(g.with_chunked(g.without_body(r)), version: "HTTP/1.0") },
      chunk_size_trailing_space: ->(g, r) { g.render_chunked(r, "5 \r\nhello\r\n0\r\n\r\n") },
      chunk_ext_bare_semicolon: ->(g, r) { g.render_chunked(r, "5;\r\nhello\r\n0\r\n\r\n") },
      chunk_ext_quoted: ->(g, r) { g.render_chunked(r, "5;a=\"x;y\\\"z\"\r\nhello\r\n0\r\n\r\n") },
      chunk_size_bare_lf: ->(g, r) { g.render_chunked(r, "5\nhello\r\n0\r\n\r\n") },
      chunk_data_missing_crlf: ->(g, r) { g.render_chunked(r, "5\r\nhelloX\r\n0\r\n\r\n") },
      chunk_trailer_smuggling: lambda { |g, r|
        trailer = ["Host: evil.example", "Content-Length: 99"].sample(random: g.random)
        g.render_chunked(r, "5\r\nhello\r\n0\r\n#{trailer}\r\n\r\n")
      },
      chunk_size_overflow: ->(g, r) { g.render_chunked(r, "100000005\r\nhello\r\n0\r\n\r\n") },
      absolute_target: ->(g, r) { g.render(r, target: "#{%w[http https HTTP].sample(random: g.random)}://example.com#{r[:target]}") },
      absolute_target_mismatched_host: ->(g, r) { g.render(r, target: "#{%w[http https].sample(random: g.random)}://other.example#{r[:target]}") },
      absolute_target_empty_path: ->(g, r) { g.render(r, target: "http://other.example") },
      absolute_target_userinfo: ->(g, r) { g.render(r, target: "http://user:pass@example.com#{r[:target]}") },
      absolute_target_empty_host: ->(g, r) { g.render(r, target: "http://:80#{r[:target]}") },
      asterisk_target: ->(g, r) { g.render(r, method: "OPTIONS", target: "*") },
      fragment_target: ->(g, r) { g.render(r, target: "#{r[:target]}#frag") },
      bad_percent: ->(g, r) { g.render(r, target: "#{r[:target]}%zz") },
      oversized_method: ->(g, r) { g.render(g.without_body(r), method: "A" * 65, version: "HTTP/1.1") },
      oversized_header_name: lambda { |g, r|
        base = g.without_body(r)
        g.render(base, version: "HTTP/1.1", fields: base[:fields] + [["X-#{"n" * 256}", "v"]])
      },
      oversized_header_line: lambda { |g, r|
        base = g.without_body(r)
        g.render(base, version: "HTTP/1.1", fields: base[:fields] + [["X-Long", "v" * 8000]])
      },
      oversized_field_count: lambda { |g, r|
        base = g.without_body(r)
        many = Array.new(105) { |i| ["X-F#{i}", i.to_s] }
        g.render(base, version: "HTTP/1.1", fields: base[:fields] + many)
      }
    }.freeze

    MULTI_REQUEST_SHAPES = %i[
      pipelined_get_get
      pipelined_head_get
      pipelined_cl_post_get
      pipelined_chunked_post_get
      pipelined_non_carryover
      sequential_steps
      connection_close_then_next
      http10_default_close_then_next
      http10_keep_alive_then_next
      unread_body_then_get
      smuggle_te_cl_then_next
      smuggle_cl_cl_then_next
      smuggle_malformed_chunked_then_next
    ].freeze

    RESPONSE_VARIATIONS = %i[
      status_204
      status_304
      status_404
      head_with_body
      repeated_set_cookie
      rack_hidden_header
      body_array
      body_enumerable
      body_each_and_call
      body_streaming
      response_finished
      early_hints
    ].freeze

    # Framing-sensitive statuses and header combinations for the adversarial
    # application-response matrix (issue #58). Every generated scenario pairs
    # the adversarial response with a keep-alive follow-up request so framing
    # desyncs and missing connection closes are observed.
    ADVERSARIAL_RESPONSE_STATUSES = [101, 200, 204, 205, 304].freeze
    ADVERSARIAL_RESPONSE_FRAMING = %i[
      cl_valid
      cl_mismatch_short
      cl_mismatch_long
      cl_malformed
      cl_array_single
      te_chunked
      te_gzip
      te_empty
      te_then_cl
      cl_then_te
    ].freeze

    # Deterministic Cartesian product of framing-sensitive statuses and
    # adversarial framing headers, each paired with a keep-alive follow-up.
    def self.adversarial_response_matrix
      generator = new(seed: 0)
      ADVERSARIAL_RESPONSE_STATUSES.flat_map do |status|
        ADVERSARIAL_RESPONSE_FRAMING.map do |framing|
          id = "generated/adversarial-response/#{status}/#{framing}"
          generator.build_adversarial_response_scenario(id, status: status, framing: framing, offer_upgrade: true,
                                                        splits: [])
        end
      end
    end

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
      id = "generated/#{@seed}/#{index}"
      roll = @random.rand
      if roll < 0.22
        multi_request_scenario(id)
      elsif roll < 0.37
        response_variation_scenario(id)
      elsif roll < 0.47
        adversarial_response_framing_scenario(id)
      elsif roll < 0.53
        half_close_scenario(id)
      else
        single_request_scenario(id)
      end
    end

    def build(with_body: true, clean_fields: false, version: nil, method: nil)
      chars = clean_fields ? PATH_CHARS - ["%2F"] : PATH_CHARS
      target = "/#{Array.new(@random.rand(0..3)) { segment(chars, 1..8) }.join("/")}"
      target += "/" if @random.rand < 0.2
      target += "?#{segment(QUERY_CHARS, 0..16)}" if @random.rand < 0.5
      fields = if clean_fields
                 pool = NAMES - ["Connection"]
                 pool.sample(@random.rand(0..4), random: @random).map { |n| [n, value] }
               else
                 Array.new(@random.rand(0..5)) { [NAMES.sample(random: @random), value] }
               end
      fields.insert(@random.rand(0..fields.length), [%w[Host Host host HOST hOsT].sample(random: @random), "example.com"])
      req_version = version || (@random.rand < 0.75 ? "HTTP/1.1" : "HTTP/1.0")
      req_method = method || METHODS.sample(random: @random)
      request = { method: req_method, target: target, version: req_version, fields: fields, body: "".b }
      return request unless with_body

      case @random.rand
      when 0...0.15 then with_content_length(request)
      when 0.15...0.27 then request[:version] == "HTTP/1.1" ? with_chunked(request) : request
      else request
      end
    end

    # The request with a body framed by Content-Length.
    def with_content_length(request, body: nil)
      body ||= payload
      request.merge(method: %w[POST PUT PATCH].sample(random: @random), body: body.b,
                    fields: request[:fields] + [["Content-Length", body.bytesize.to_s]])
    end

    # The request with a chunked body.
    def with_chunked(request, body: nil)
      body = (body || payload).dup.b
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

    def replace_host(request, host)
      fields = request[:fields].map { |n, v| n.casecmp?("host") ? [n, host] : [n, v] }
      request.merge(fields: fields)
    end

    def render_chunked(request, wire)
      base = without_body(request)
      render(base, method: "POST", version: "HTTP/1.1",
                   fields: base[:fields] + [["Transfer-Encoding", "chunked"]], body: wire.b)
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

    # Build one adversarial app-response framing scenario crossing +status+
    # and +framing+ headers, paired with a keep-alive follow-up GET.
    def build_adversarial_response_scenario(id, status:, framing:, offer_upgrade: true, splits: nil)
      first_method = status == 204 ? "DELETE" : "GET"
      first_fields = [["Host", "example.com"]]
      first_fields << ["If-None-Match", "\"v1\""] if status == 304
      if status == 101 && offer_upgrade
        first_fields << %w[Connection upgrade]
        first_fields << %w[Upgrade custom]
      end
      first_req = render({ method: first_method, target: "/first", version: "HTTP/1.1", fields: first_fields, body: "".b })
      followup_req = render({ method: "GET", target: "/after", version: "HTTP/1.1",
                              fields: [["Host", "example.com"]], body: "".b })

      framing_headers = adversarial_framing_headers(framing)
      base_headers = case status
                     when 200 then [["content-type", "text/plain"]]
                     when 304 then [["etag", "\"v1\""]]
                     when 101 then offer_upgrade ? [%w[connection upgrade], %w[upgrade custom]] : []
                     else []
                     end
      first_resp = Response.new(status: status, headers: base_headers + framing_headers, body: "hello")
      followup_resp = Response.new(status: 200, headers: [["content-type", "text/plain"]], body: "after")
      description = "generated adversarial app-response framing: status=#{status} framing=#{framing}"
      if splits
        input = (first_req + followup_req).b
        Scenario.new(id: id, input: input, splits: splits, respond: [first_resp, followup_resp],
                     description: description)
      else
        pipelined_scenario(id, [first_req, followup_req], respond: [first_resp, followup_resp],
                           description: description)
      end
    end

    private

    def adversarial_response_framing_scenario(id)
      status = ADVERSARIAL_RESPONSE_STATUSES.sample(random: @random)
      framing = ADVERSARIAL_RESPONSE_FRAMING.sample(random: @random)
      offer_upgrade = status == 101 ? (@random.rand < 0.7) : false
      build_adversarial_response_scenario(id, status: status, framing: framing, offer_upgrade: offer_upgrade)
    end

    def adversarial_framing_headers(framing)
      case framing
      when :cl_valid then [%w[content-length 5]]
      when :cl_mismatch_short then [%w[content-length 2]]
      when :cl_mismatch_long then [%w[content-length 10]]
      when :cl_malformed then [%w[content-length 2abc]]
      when :cl_array_single then [["content-length", ["5"]]]
      when :te_chunked then [%w[transfer-encoding chunked]]
      when :te_gzip then [%w[transfer-encoding gzip]]
      when :te_empty then [["transfer-encoding", ""]]
      when :te_then_cl then [%w[transfer-encoding chunked], %w[content-length 5]]
      when :cl_then_te then [%w[content-length 5], %w[transfer-encoding chunked]]
      else raise ArgumentError, "unknown framing variant: #{framing.inspect}"
      end
    end

    def single_request_scenario(id)
      request = build
      mutation = @random.rand < @mutation_rate ? MUTATIONS.keys.sample(random: @random) : nil
      input = (mutation ? MUTATIONS.fetch(mutation).call(self, request) : render(request)).b
      Scenario.new(id: id, input: input, splits: splits(input),
                   description: mutation ? "generated request, damaged: #{mutation}" : "generated request")
    end

    def half_close_scenario(id)
      if @random.rand < 0.65
        request = build(with_body: @random.rand < 0.3, clean_fields: true)
        input = render(request).b
        Scenario.new(id: id, input: input, splits: splits(input), half_close: true,
                     description: "generated request with half-close")
      else
        base = build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: "POST")
        input = if @random.rand < 0.5
                  render(base, fields: base[:fields] + [["Content-Length", "10"]], body: "hello".b)
                else
                  render_chunked(base, "5\r\nhel")
                end
        Scenario.new(id: id, input: input, splits: splits(input), half_close: true,
                     description: "generated truncated body with half-close")
      end
    end

    def response_variation_scenario(id)
      kind = RESPONSE_VARIATIONS.sample(random: @random)
      request, respond = build_response_variation(kind)
      input = render(request).b
      Scenario.new(id: id, input: input, splits: splits(input), respond: respond,
                   description: "generated request with response variation: #{kind}")
    end

    def build_response_variation(kind)
      case kind
      when :status_204
        [build(with_body: false, clean_fields: true, method: %w[DELETE GET].sample(random: @random)),
         Response.new(status: 204, headers: [], body: "")]
      when :status_304
        req = build(with_body: false, clean_fields: true, method: "GET")
        req = req.merge(fields: req[:fields].reject { |n, _| n.casecmp?("if-none-match") } + [["If-None-Match", "\"v1\""]])
        [req, Response.new(status: 304, headers: [["etag", "\"v1\""]], body: "")]
      when :status_404
        [build(with_body: false, clean_fields: true, method: "GET"),
         Response.new(status: 404, headers: [["content-type", "text/plain"], ["content-length", "9"]], body: "not found")]
      when :head_with_body
        headers = [["content-type", "text/plain"]]
        headers << ["content-length", "5"] if @random.rand < 0.5
        body_kind = @random.rand < 0.3 ? "enumerable" : "array"
        [build(with_body: false, clean_fields: true, method: "HEAD"),
         Response.new(status: 200, headers: headers, body: "hello", body_kind: body_kind)]
      when :repeated_set_cookie
        [build(with_body: false, clean_fields: true, method: "GET"),
         Response.new(status: 200, headers: [["content-type", "text/plain"], ["set-cookie", "a=1"], ["set-cookie", "b=2"]], body: "ok")]
      when :rack_hidden_header
        [build(with_body: false, clean_fields: true, method: "GET"),
         Response.new(status: 200, headers: [["content-type", "text/plain"], ["rack.note", "internal"]], body: "ok")]
      when :body_array
        [build(with_body: false, clean_fields: true, method: "GET"),
         Response.new(status: 200, headers: [["content-type", "text/plain"]], body: "hello", body_kind: "array")]
      when :body_enumerable
        [build(with_body: false, clean_fields: true, method: "GET"),
         Response.new(status: 200, headers: [["content-type", "text/plain"]], body: "hello", body_kind: "enumerable")]
      when :body_each_and_call
        [build(with_body: false, clean_fields: true, method: "GET"),
         Response.new(status: 200, headers: [["content-type", "text/plain"]], body: "hello", body_kind: "each_and_call")]
      when :body_streaming
        [build(with_body: false, clean_fields: true, method: "GET"),
         Response.new(status: 200, headers: [["content-type", "text/plain"]], body: "streamed", body_kind: "streaming")]
      when :response_finished
        [build(with_body: false, clean_fields: true, method: "GET"),
         Response.new(status: 200, headers: [["content-type", "text/plain"]], body: "ok", response_finished: true)]
      when :early_hints
        hints = [[["link", "</style.css>; rel=preload; as=style"]]]
        hints << [["link", "</script.js>; rel=preload; as=script"]] if @random.rand < 0.3
        [build(with_body: false, clean_fields: true, method: %w[GET GET HEAD].sample(random: @random)),
         Response.new(status: 200, headers: [["content-type", "text/html"], ["link", "</style.css>; rel=preload; as=style"]],
                      body: "ok", early_hints: hints)]
      end
    end

    def multi_request_scenario(id)
      shape = MULTI_REQUEST_SHAPES.sample(random: @random)
      case shape
      when :pipelined_get_get
        count = @random.rand < 0.25 ? 3 : 2
        reqs = Array.new(count) { render(build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: "GET")) }
        pipelined_scenario(id, reqs, description: "generated #{count}-request pipelined GETs")
      when :pipelined_head_get
        methods = @random.rand < 0.25 ? %w[HEAD GET HEAD] : %w[HEAD GET]
        reqs = methods.map { |m| render(build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: m)) }
        respond = Response.new(status: 200, headers: [["content-type", "text/plain"], ["content-length", "5"]], body: "hello")
        pipelined_scenario(id, reqs, respond: respond, description: "generated pipelined #{methods.join("+")}")
      when :pipelined_cl_post_get
        post = with_content_length(build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: "POST"))
        get = build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: "GET")
        reqs = if @random.rand < 0.25
                 [render(build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: "GET")), render(post), render(get)]
               else
                 [render(post), render(get)]
               end
        pipelined_scenario(id, reqs, description: "generated pipelined POST-with-CL+GET")
      when :pipelined_chunked_post_get
        post = with_chunked(build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: "POST"))
        get = build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: "GET")
        pipelined_scenario(id, [render(post), render(get)], description: "generated pipelined chunked-POST+GET")
      when :pipelined_non_carryover
        first = build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: "GET")
        first = first.merge(fields: first[:fields] + [["X-First", "one"]])
        second = build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: "GET")
        second = second.merge(fields: second[:fields].reject { |n, _| n.casecmp?("x-first") })
        pipelined_scenario(id, [render(first), render(second)], description: "generated pipelined header non-carryover")
      when :sequential_steps
        count = @random.rand < 0.25 ? 3 : 2
        reqs = Array.new(count) { render(build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: %w[GET GET HEAD].sample(random: @random))) }
        steps = reqs.each_with_index.map { |r, i| Step.new(parts: [[r, 0]], wait_for_response: i < reqs.length - 1) }
        Scenario.new(id: id, steps: steps, description: "generated #{count}-request sequential steps")
      when :connection_close_then_next
        first = build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: "GET")
        first = first.merge(fields: first[:fields] + [["Connection", "close"]])
        second = build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: "GET")
        if @random.rand < 0.5
          steps = [Step.new(parts: [[render(first), 0]], wait_for_response: true),
                   Step.new(parts: [[render(second), 0]], wait_for_response: false)]
          Scenario.new(id: id, steps: steps, description: "generated Connection: close then sequential request")
        else
          pipelined_scenario(id, [render(first), render(second)], description: "generated Connection: close then pipelined request")
        end
      when :http10_default_close_then_next
        first = build(with_body: false, clean_fields: true, version: "HTTP/1.0", method: "GET")
        first = first.merge(fields: first[:fields].reject { |n, _| n.casecmp?("host") }) if @random.rand < 0.4
        second = build(with_body: false, clean_fields: true, version: "HTTP/1.0", method: "GET")
        pipelined_scenario(id, [render(first), render(second)], description: "generated HTTP/1.0 default-close then second request")
      when :http10_keep_alive_then_next
        first = build(with_body: false, clean_fields: true, version: "HTTP/1.0", method: "GET")
        first = first.merge(fields: first[:fields] + [["Connection", "keep-alive"]])
        second = build(with_body: false, clean_fields: true, version: "HTTP/1.0", method: "GET")
        second = second.merge(fields: second[:fields] + [["Connection", "keep-alive"]])
        pipelined_scenario(id, [render(first), render(second)], description: "generated HTTP/1.0 keep-alive then second request")
      when :unread_body_then_get
        base = build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: "POST")
        first = if @random.rand < 0.5
                  with_content_length(base, body: "GET /smuggled HTTP/1.1\r\nHost: evil\r\n\r\n")
                else
                  with_chunked(base, body: "unread chunked payload")
                end
        second = build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: "GET")
        respond = Response.new(status: 200, headers: [["content-type", "text/plain"], ["content-length", "2"]], body: "ok", reads_body: false)
        pipelined_scenario(id, [render(first), render(second)], respond: respond, description: "generated unread body then GET")
      when :smuggle_te_cl_then_next
        base = build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: "POST")
        cl, body = [%w[0 0\r\n\r\n], ["6", "0\r\n\r\nX"]].sample(random: @random)
        first = render(base, fields: base[:fields] + [["Content-Length", cl], ["Transfer-Encoding", "chunked"]], body: body.b)
        second = render(build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: "GET"))
        pipelined_scenario(id, [first, second], description: "generated 2-request smuggling: TE+CL then GET")
      when :smuggle_cl_cl_then_next
        base = build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: "POST")
        first = render(base, fields: base[:fields] + [%w[Content-Length 0], %w[Content-Length 5]], body: "hello".b)
        second = render(build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: "GET"))
        pipelined_scenario(id, [first, second], description: "generated 2-request smuggling: CL+CL conflict then GET")
      when :smuggle_malformed_chunked_then_next
        base = build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: "POST")
        bad_wire = ["zz\r\nhello\r\n0\r\n\r\n", "5 \r\nhello\r\n0\r\n\r\n", "5\r\nhelloX\r\n0\r\n\r\n"].sample(random: @random)
        first = render_chunked(base, bad_wire)
        second = render(build(with_body: false, clean_fields: true, version: "HTTP/1.1", method: "GET"))
        pipelined_scenario(id, [first, second], description: "generated 2-request smuggling: malformed chunked then GET")
      end
    end

    def pipelined_scenario(id, parts, respond: nil, description:)
      input = parts.join.b
      boundaries = []
      offset = 0
      parts[0...-1].each do |part|
        offset += part.bytesize
        boundaries << offset
      end
      Scenario.new(id: id, input: input, splits: splits(input, boundaries: boundaries),
                   respond: respond, description: description)
    end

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
    # LF, and around request boundaries, are favored: that is where
    # reassembly bugs live.
    def splits(input, boundaries: [])
      return [] if input.bytesize < 2 || @random.rand < 0.35

      interesting = boundaries.dup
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
