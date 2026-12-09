# frozen_string_literal: true

require "json"
require_relative "bytes"
require_relative "client"
require_relative "probe_app"

module RackProof
  # One way in which an observation is not permitted by the oracle's verdict.
  Finding = Data.define(:requirement, :message, :expected, :observed)

  # Compares what happened on a connection with what the oracle permits.
  #
  # Every comparison here is mechanical: is an observed value one the oracle
  # listed, is a status in the set it allows, did an invocation or a response
  # happen where it says one must or must not. Which behaviors are permitted,
  # and under which requirement, is decided in Lean.
  #
  # A verdict is a tree: alternatives the standards permit, and for each way a
  # request may be handled, what may follow on the connection. The checker
  # walks every path through it against what was observed and keeps the best:
  # one without a failed mandatory requirement if there is one, otherwise the
  # path that fails fewest.
  class Checker
    # Where a path has got to: the invocation records not yet accounted for,
    # and the position in the response stream.
    State = Data.define(:records, :pos)
    # +mismatch+ marks a path through a refusal that a "should"-level
    # requirement only permits, where the server visibly did something else.
    Path = Data.define(:findings, :state, :unsupported, :mismatch) do
      def initialize(findings:, state:, unsupported:, mismatch: false) = super
    end

    # +mandatory+ answers whether a requirement identifier is "must"-level.
    # +input+ is every octet the client sent, +respond+ the response the
    # application was told to give (nil for its default).
    # +judge_response+, when given, judges the octets a server wrote for one
    # request (Oracle#check_response); without it only what the verdict
    # expects of a response is checked.
    def initialize(mandatory, input: "".b, respond: nil, judge_response: nil, mode: :rack, category_of: nil)
      @mandatory = mandatory
      @input = input.b
      @respond = respond
      @judge_response = judge_response
      @mode = mode
      @category_of = category_of
      @written = {}
      @written_findings = {}.compare_by_identity
      @responses = {}
    end

    # +records+ are the probe application's log lines for this scenario, in
    # order. Returns [findings, unsupported?].
    def check(verdict, exchange, records)
      @exchange = exchange
      state = State.new(records: records.map { |r| [JSON.parse(r), r] }, pos: 0)
      paths = node(verdict, 0, state)
      best = choose(paths)
      findings = best.findings + connection_findings(verdict)
      findings = filter_findings(findings) if @mode == :http
      [findings, best.unsupported]
    end

    private

    def rack_only?(requirement)
      @mode == :http && @category_of && @category_of.call(requirement) == :rack
    end

    def filter_findings(findings)
      findings.reject { |f| rack_only?(f.requirement) }
    end

    def satisfied?(path) = path.findings.none? { |f| @mandatory.call(f.requirement) && !rack_only?(f.requirement) }

    def choose(paths)
      supported = paths.reject(&:unsupported)
      return paths.first || Path.new(findings: [], state: nil, unsupported: true) if supported.empty?

      # A permission the server did not take is no reading of what it did:
      # failing to match it breaks no recommendation.
      taken = supported.reject(&:mismatch)
      supported = taken unless taken.empty?

      # A server conforms if any reading the verdict permits passes, so a
      # passing reading always wins. Among the rest, whether the application
      # was invoked is a plain fact about which branch the server took, so a
      # reading that calls an observed invocation one that should not have
      # happened loses to one that takes it as a delivery.
      # How the response was written does not tell which branch the server
      # took, so those findings do not count here.
      supported.min_by do |p|
        branch = p.findings.reject { |f| @written_findings.key?(f) || rack_only?(f.requirement) }
        mandatory = branch.count { |f| @mandatory.call(f.requirement) }
        invoked = p.findings.count { |f| !@written_findings.key?(f) && f.message.match?(/\Athe application (was invoked|completed)/) }
        [mandatory.zero? ? 0 : 1, invoked, mandatory, branch.length]
      end
    end

    # Every path through the outcome of the request starting at +offset+.
    def node(verdict, offset, state)
      case verdict.kind
      when :choice
        verdict.alternatives.flat_map { |alternative| node(with_continuations(alternative, verdict), offset, state) }
      when :discouraged
        mandatory = @mandatory.call(verdict.requirement)
        node(with_continuations(verdict.outcome, verdict), offset, state).map do |path|
          note = Finding.new(requirement: verdict.requirement,
                             message: mandatory ? "the server took an RFC-permitted course forbidden by security policy (#{verdict.detail})" : "the server took a permitted course a recommendation advises against (#{verdict.detail})",
                             expected: mandatory ? "refusal" : "the recommended behavior",
                             observed: mandatory ? "delivery" : "the discouraged behavior")
          path.with(findings: path.findings + [note])
        end
      when :accept then accept(verdict, offset, state)
      when :reject then reject(verdict, offset, state)
      when :incomplete then [incomplete(verdict, offset, state)]
      when :unsupported then [Path.new(findings: [], state: state, unsupported: true)]
      else raise ArgumentError, "unknown verdict #{verdict.kind}"
      end
    end

    # Alternatives share the continuations of the request they belong to.
    def with_continuations(child, parent)
      raw = child.raw.merge("continuations" => parent.raw.fetch("continuations", []))
      Oracle::Verdict.from(raw)
    end

    def accept(verdict, offset, state)
      record, raw_record = state.records.first
      unless record
        # Whatever the server wrote instead is still judged as written.
        response, pos = parse(state.pos, head: head_kind(verdict.request.method))
        own = response ? written(offset, state.pos, response.complete ? pos : @exchange.raw.bytesize, own: true) : []
        return [Path.new(findings: [Finding.new(requirement: verdict.invoke_requirement,
                                                message: "the application was not invoked",
                                                expected: "one invocation", observed: describe_stream(state.pos))] + own,
                         state: state, unsupported: false)]
      end

      findings = environment(verdict, record)
      if verdict.expected_response.content == :abandoned
        # The client left before the response ended: only what the
        # application observed is judged, and nothing follows.
        return after(verdict, verdict.after, offset,
                     State.new(records: state.records.drop(1), pos: @exchange.raw.bytesize), findings)
      end
      response, pos = parse(state.pos, head: head_kind(verdict.request.method))
      @responses[offset] = response
      @current_respond = respond_for(verdict)
      @request_offset = offset
      @head_end = offset + verdict.raw.fetch("head_length", 0)
      @response_start = state.pos
      findings.concat(response_findings(verdict, response, raw_record, pos))
      # What a hijacking application writes is its own, not the server's.
      if response && verdict.expected_response.content != :verbatim
        findings.concat(written(offset, state.pos, response.complete ? pos : @exchange.raw.bytesize,
                                own: verdict.expected_response.content == :server_error))
      end
      after(verdict, verdict.after, offset, State.new(records: state.records.drop(1), pos: pos), findings)
    end

    # An invocation logged while a rejected request is pending may be for that
    # request (a violation) or for a later one on the connection; both
    # readings are tried.
    def reject(verdict, offset, state)
      response, pos = parse(state.pos, head: @input.byteslice(offset..).to_s.start_with?("HEAD "))
      @responses[offset] = response
      permitted, expected = permitted_rejection(verdict, response)
      findings = response ? written(offset, state.pos, response.complete ? pos : @exchange.raw.bytesize, own: true).dup : []
      if (announce = verdict.raw["announce_close"]) && response&.complete && !response.connection_options.include?("close")
        findings << Finding.new(requirement: announce, message: "the response does not carry the close connection option",
                                expected: "Connection: close", observed: response.header("connection").join(", ").then { |v| v.empty? ? "(absent)" : v })
      end
      unless permitted
        findings << Finding.new(requirement: verdict.requirement,
                                message: "the response is not permitted (#{verdict.detail})",
                                expected: expected, observed: describe(response))
      end
      permission = !@mandatory.call(verdict.requirement)
      paths = after(verdict, verdict.after, offset, State.new(records: state.records, pos: pos), findings)
      paths = paths.map { |p| p.with(mismatch: true) } if permission && !permitted
      return paths if state.records.empty?

      invoked = Finding.new(requirement: verdict.requirement, message: "the application was invoked",
                            expected: "no invocation (#{verdict.detail})", observed: "an invocation")
      invoked_paths = after(verdict, verdict.after, offset, State.new(records: state.records.drop(1), pos: pos),
                            findings + [invoked])
      invoked_paths = invoked_paths.map { |p| p.with(mismatch: true) } if permission
      # An invocation can be for a later request only if octets follow the
      # refused head; otherwise it was for the refused request itself.
      return invoked_paths unless verdict.after&.kind == :next || octets_after_head?(offset)

      invoked_paths + paths
    end

    # Whether the input holds anything after the end of the head that starts
    # at +offset+ (its first empty line).
    def octets_after_head?(offset)
      rest = @input.byteslice(offset..).to_s
      ends = [rest.index("\r\n\r\n")&.+(4), rest.index("\n\n")&.+(2)].compact
      !ends.empty? && ends.min < rest.bytesize
    end

    def permitted_rejection(verdict, response)
      status = response&.status
      closed = @exchange.closed
      case verdict.response
      when "status-400" then [status == 400, "a 400 response"]
      when "error-or-close" then [(status && status >= 400) || (!status && closed), "a 4xx or 5xx response, or the connection closed"]
      when "client-error" then [(status && status.between?(400, 499)) || (!status && closed), "a 4xx response, or the connection closed"]
      when "any-response" then [!status.nil?, "a response"]
      when "statuses" then [verdict.statuses.include?(status), "a response with status #{verdict.statuses.join(" or ")}"]
      else raise ArgumentError, "unknown response constraint #{verdict.response.inspect}"
      end
    end

    def incomplete(verdict, offset, state)
      findings = []
      if (requirement = verdict.raw["close_on_eof"]) && @exchange.half_closed && !@exchange.closed
        findings << Finding.new(requirement: requirement, message: "the connection was not closed after the client closed its side",
                                expected: "the server considers the request incomplete and closes", observed: "it stayed open")
      end
      unless state.records.empty?
        findings << Finding.new(requirement: verdict.requirement,
                                message: "the application completed #{times(state.records.length)} before the request was complete",
                                expected: "no completed invocation", observed: "an invocation")
      end
      pos = state.pos
      while pos < @exchange.raw.bytesize
        from = pos
        response, pos = parse(pos, head: false)
        break unless response

        # The server's answer to an incomplete request is its own, and is
        # judged as written like any other. Octets with no status line are
        # no answer (content left over from an earlier response, say), and
        # are reported below instead.
        if response.status
          findings.concat(written(offset, from, response.complete ? pos : @exchange.raw.bytesize, own: true))
        end
        next if response.status && response.status >= 400

        findings << Finding.new(requirement: verdict.requirement,
                                message: "a response other than an error arrived before the request was complete",
                                expected: "no response, or an error status", observed: describe(response))
        break
      end
      Path.new(findings: findings, state: state, unsupported: false)
    end

    # What happens on the connection after a request, as +after+ permits.
    def after(verdict, after, offset, state, findings)
      findings = findings + close_option_findings(after, offset, state)
      case after&.kind
      when :next
        continuation = verdict.continuations[after.offset - 0]
        if state.records.empty? && state.pos >= @exchange.raw.bytesize && @exchange.closed
          # The server closed: permitted, but a further request goes unanswered.
          [Path.new(findings: findings + early_close(after, offset, continuation), state: state, unsupported: false)]
        elsif continuation
          node(continuation, offset + after.offset, state).map { |p| p.with(findings: findings + p.findings) }
        else
          [Path.new(findings: findings + leftovers(state, nil), state: state, unsupported: false)]
        end
      when :close, :stop
        extra = leftovers(state, after.requirement)
        if state.pos < @exchange.raw.bytesize && (further = parse(state.pos, head: false).first)
          extra << Finding.new(requirement: after.requirement, message: "a further response was sent",
                               expected: "nothing more on the connection", observed: describe(further))
        end
        # Closing is required, or for a "should"-level stop recommended.
        if !@exchange.closed && (after.kind == :close || !@mandatory.call(after.requirement))
          extra << Finding.new(requirement: after.requirement, message: "the connection was not closed",
                               expected: "the server closes the connection after its response", observed: "it stayed open")
        end
        [Path.new(findings: findings + extra, state: state, unsupported: false)]
      else
        [Path.new(findings: findings, state: state, unsupported: false)]
      end
    end

    # A response with the close option must be the last on the connection.
    def close_option_findings(after, offset, state)
      response = @responses[offset]
      return [] unless after&.close_option && response&.complete && response.connection_options.include?("close")

      findings = []
      if !state.records.empty? || (state.pos < @exchange.raw.bytesize && parse(state.pos, head: false).first)
        findings << Finding.new(requirement: after.close_option, message: "the server went on after a response with the close option",
                                expected: "nothing more on the connection", observed: "a further invocation or response")
      end
      unless @exchange.closed
        findings << Finding.new(requirement: after.close_option, message: "the connection was not closed after a response with the close option",
                                expected: "the server closes the connection", observed: "it stayed open")
      end
      findings
    end

    # The server closed before a further request the client sent.
    def early_close(after, offset, continuation)
      return [] unless after.may_close && continuation&.leaves&.any? { |l| l.accept? || l.reject? }

      findings = [Finding.new(requirement: after.may_close, message: "the server closed the connection before answering a later request",
                              expected: "a persistent connection", observed: "closed")]
      response = @responses[offset]
      if after.close_announced && response&.complete && !response.connection_options.include?("close")
        findings << Finding.new(requirement: after.close_announced, message: "the response before the close does not announce it",
                                expected: "Connection: close", observed: response.header("connection").join(", ").then { |v| v.empty? ? "(absent)" : v })
      end
      findings
    end

    # Rules about the connection as a whole.
    def connection_findings(verdict)
      findings = []
      if (requirement = verdict.raw["client_close"]) && @exchange.half_closed && !@exchange.closed
        findings << Finding.new(requirement: requirement, message: "the connection stayed open after the client closed its side",
                                expected: "the server closes once it has answered", observed: "it stayed open")
      end
      if (requirement = verdict.raw["reset"]) && @exchange.reset
        findings << Finding.new(requirement: requirement, message: "the server reset the connection",
                                expected: "a close in stages, which cannot lose the response",
                                observed: last_response_incomplete? ? "a reset that cut a response short" : "a reset")
      end
      findings
    end

    def last_response_incomplete?
      pos = 0
      last = nil
      while pos < @exchange.raw.bytesize
        response, pos = parse(pos, head: false)
        break unless response

        last = response
        break unless response.complete
      end
      last.nil? || !last.complete
    end

    # Invocations, and for a required close any responses, that nothing permits.
    def leftovers(state, requirement)
      return [] if state.records.empty?

      [Finding.new(requirement: requirement || "RACK-APP-INVOKED-ONCE",
                   message: "the application was invoked #{times(state.records.length)} for octets that are not a request it may deliver",
                   expected: "no further invocation", observed: "#{state.records.length} more")]
    end

    def environment(verdict, record)
      return http_observation(verdict, record) if @mode == :http && record.key?("http")

      env = record.fetch("env").transform_values { |hex| Bytes.unhex(hex) }
      facts = record.fetch("facts", {}).transform_values { |hex| Bytes.unhex(hex) }
      findings = expected_values(verdict.env, env) + expected_values(verdict.facts, facts)
      verdict.absent.each do |key, requirement|
        next unless env.key?(key)

        findings << Finding.new(requirement: requirement, message: "#{key} must not be present",
                                expected: "(absent)", observed: quote(env[key]))
      end
      known = verdict.http_keys + verdict.absent.map(&:first)
      (env.keys.select { |k| k.start_with?("HTTP_") } - known).sort.each do |key|
        findings << Finding.new(requirement: verdict.http_keys_requirement,
                                message: "#{key} does not correspond to a request header field",
                                expected: "(absent)", observed: quote(env[key]))
      end
      body = Bytes.unhex(record.fetch("body", ""))
      unless body == verdict.body
        findings << Finding.new(requirement: verdict.body_requirement,
                                message: "the request body is not the one sent",
                                expected: quote(verdict.body), observed: quote(body))
      end
      findings
    end

    # Check a native HTTP-only probe record against the oracle's HTTP
    # expectations (without Rack's CGI environment mapping).
    def http_observation(verdict, record)
      http_expect = verdict.http
      return [] unless http_expect

      obs = record.fetch("http")
      observed_method = obs["method"] && Bytes.unhex(obs["method"])
      observed_protocol = obs["protocol"] && Bytes.unhex(obs["protocol"])
      observed_host = obs["host"] && Bytes.unhex(obs["host"])

      grouped = Hash.new { |h, k| h[k] = [] }
      obs.fetch("fields", []).each do |name_hex, value_hex|
        name = Bytes.unhex(name_hex).downcase
        grouped[name] << Bytes.unhex(value_hex)
      end
      combined = grouped.transform_keys(&:itself).to_h do |name, values|
        [name, name == "cookie".b ? values.join("; ".b) : values.join(", ".b)]
      end
      combined["host".b] = observed_host if observed_host && !combined.key?("host".b)

      findings = []
      findings.concat(expected_values([http_expect.method], { "method" => observed_method }))
      findings.concat(expected_values([http_expect.protocol], { "protocol" => observed_protocol }))
      if http_expect.host_override
        host_val = observed_host || combined["host".b]
        findings.concat(expected_values([http_expect.host_override], host_val ? { "host" => host_val } : {}))
      end
      field_values = combined.dup
      field_values["host".b] = observed_host if observed_host
      findings.concat(expected_values(http_expect.fields, field_values))

      http_expect.absent_fields.each do |name, requirement|
        next unless combined.key?(name)

        findings << Finding.new(requirement: requirement, message: "field #{name} must not be present",
                                expected: "(absent)", observed: quote(combined[name]))
      end

      body = Bytes.unhex(record.fetch("body", ""))
      unless body == verdict.body
        findings << Finding.new(requirement: verdict.body_requirement,
                                message: "the request body is not the one sent",
                                expected: quote(verdict.body), observed: quote(body))
      end
      findings
    end

    # Each observed value must be one the oracle permits.
    def expected_values(expectations, observed_values)
      expectations.filter_map do |expectation|
        observed = observed_values[expectation.key]
        next if observed && expectation.permits?(observed)
        next if observed.nil? && expectation.presence == :optional

        # An absent key breaks the requirement that says it must (or should)
        # be there, when the oracle names one; a wrong value breaks the
        # expectation's own requirement.
        absent_requirement = observed.nil? && expectation.presence_requirement
        expected_str = expectation.values.map { |v| v.start_with?("a value matching") ? v : quote(v) }.join(" or ")
        Finding.new(
          requirement: absent_requirement || expectation.requirement,
          message: observed ? "#{expectation.key} is not a permitted value" : "#{expectation.key} is absent",
          expected: expected_str.empty? ? "(absent)" : expected_str,
          observed: observed ? quote(observed) : "(absent)"
        )
      end
    end

    def response_findings(verdict, response, raw_record, pos)
      expect = verdict.expected_response
      requirement = verdict.response_requirement
      if expect.content == :cut_short && %w[each_raises call_raises].include?(respond_for(verdict)&.body_kind)
        return cut_short_findings(verdict, expect, response)
      end

      # A response cut short is incomplete by design: only one that never
      # started, or cannot be read, is missing.
      cut_short = expect.content == :cut_short && response && response.status && !response.malformed
      unless response&.complete || cut_short
        req = if expect.expect_continue && response&.interim&.any? { |i| i.status == 100 } && !@exchange.closed
                expect.expect_continue
              else
                requirement
              end
        return [Finding.new(requirement: req, message: response&.malformed ? "the response is malformed" : "no complete response arrived",
                            expected: "a response with status #{expect.status}", observed: describe(response))]
      end

      findings = []
      if expect.content == :server_error
        unless response.status.between?(500, 599)
          findings << Finding.new(requirement: requirement, message: "the response status is not a 5xx server error",
                                  expected: "5xx", observed: response.status.to_s)
        end
      elsif response.status != expect.status
        findings << Finding.new(requirement: requirement, message: "the response status is not the application's",
                                expected: expect.status.to_s, observed: response.status.to_s)
      end
      respond = respond_for(verdict)
      application_body = respond&.body || raw_record
      if expect.content == :verbatim
        octets = ProbeApp.hijack_octets(respond.status, respond.headers.to_h, application_body)
        unless @exchange.raw.byteslice(@response_start, octets.bytesize + 1) == octets
          findings << Finding.new(requirement: expect.content_requirement, message: "the client did not receive exactly what the application wrote",
                                  expected: quote(octets), observed: quote(@exchange.raw.byteslice(@response_start..).to_s))
        end
        return findings
      end
      if expect.content == :tunnel && respond&.body_kind == "websocket_echo" && respond.body && !respond.body.empty?
        head_end = @exchange.raw.index("\r\n\r\n".b, @response_start)
        tunnel_octets = head_end ? @exchange.raw.byteslice((head_end + 4)..).to_s : "".b
        unless tunnel_octets == respond.body
          findings << Finding.new(requirement: expect.content_requirement,
                                  message: "the client did not receive the expected WebSocket frame after 101",
                                  expected: quote(respond.body), observed: quote(tunnel_octets))
        end
      end
      if expect.content_prefix
        surplus = application_body.byteslice(expect.content_prefix..).to_s
        application_body = application_body.byteslice(0, expect.content_prefix)
      end
      if expect.content == :cut_short && expect.content_prefix
        # A longer body abandoned before the declared length: some start of it.
        unless !response.complete && application_body.start_with?(response.body)
          findings << Finding.new(requirement: expect.content_requirement,
                                  message: "the response is not an incomplete start of the application's body",
                                  expected: "fewer than #{expect.content_prefix} octets of #{quote(application_body)}",
                                  observed: quote(response.body))
        end
      elsif %i[application cut_short].include?(expect.content) && response.body != application_body
        findings << Finding.new(requirement: expect.content_requirement, message: "the response body is not the application's",
                                expected: quote(application_body), observed: quote(response.body))
      end
      # Beyond the declared length nothing of the body may follow, even if
      # it would read as a response.
      if expect.content_prefix && expect.content != :cut_short &&
         (trailing_content?(pos) || (!surplus.empty? && @exchange.raw.byteslice(pos, surplus.bytesize) == surplus))
        findings << Finding.new(requirement: expect.content_requirement,
                                message: "octets of the application's body follow the content its Content-Length declared",
                                expected: "nothing but the next response", observed: quote(@exchange.raw.byteslice(pos, 40)))
      end
      if expect.content == :none && trailing_content?(pos)
        findings << Finding.new(requirement: expect.content_requirement, message: "the response carries content",
                                expected: "no content", observed: quote(@exchange.raw.byteslice(pos, 40)))
      end
      joinable = expect.joinable_headers
      expect.headers.each do |name, value|
        is_joinable = joinable.include?(name)
        next if header_delivered?(response, name, value, joinable: is_joinable)

        req = is_joinable ? (expect.multi_header_requirement || expect.headers_requirement) : expect.headers_requirement
        findings << Finding.new(requirement: req,
                                message: "the response lacks the application's #{name} field",
                                expected: "#{name}: #{Bytes.show(value)}",
                                observed: response.header(name).map { |v| Bytes.show(v) }.join(", ").then { |v| v.empty? ? "(absent)" : v })
      end
      if expect.early_hints_requirement && !expect.early_hints.empty?
        early = response.interim.select { |i| i.status == 103 }
        unless early.empty?
          missing_global = false
          expect.early_hints.flatten(1).each do |name, value|
            next if early.any? { |i| header_delivered?(i, name, value, joinable: true) }

            missing_global = true
            got = early.flat_map { |i| i.header(name) }.map { |v| Bytes.show(v) }.join(", ")
            findings << Finding.new(requirement: expect.early_hints_requirement,
                                    message: "the 103 (Early Hints) response lacks the hinted #{name} field",
                                    expected: "#{name}: #{Bytes.show(value)}",
                                    observed: got.empty? ? "(absent)" : got)
          end
          if !missing_global && early.length == expect.early_hints.length
            early.zip(expect.early_hints).each do |interim_resp, fields|
              fields.each do |name, value|
                next if header_delivered?(interim_resp, name, value, joinable: true)

                got = interim_resp.header(name).map { |v| Bytes.show(v) }.join(", ")
                findings << Finding.new(requirement: expect.early_hints_requirement,
                                        message: "a 103 (Early Hints) response lacks its hinted #{name} field",
                                        expected: "#{name}: #{Bytes.show(value)}",
                                        observed: got.empty? ? "(absent)" : got)
              end
            end
          end
        end
      end
      expect.forbidden.each do |name, req|
        next unless response.header?(name)

        findings << Finding.new(requirement: req, message: "the response carries #{name}",
                                expected: "no #{name} field", observed: response.header(name).join(", "))
      end
      if expect.length_of_application_body && response.header?("content-length") &&
         response.header("content-length").first.to_i != application_body.bytesize
        findings << Finding.new(requirement: expect.length_of_application_body,
                                message: "the Content-Length is not the length of the application's body",
                                expected: application_body.bytesize.to_s, observed: response.header("content-length").first)
      end
      if expect.no_interim && !response.interim.empty?
        findings << Finding.new(requirement: expect.no_interim, message: "a 1xx response was sent",
                                expected: "no 1xx response", observed: response.interim.map(&:status).join(", "))
      end
      if expect.announce_close && !response.connection_options.include?("close")
        findings << Finding.new(requirement: expect.announce_close, message: "the response does not carry the close connection option",
                                expected: "Connection: close", observed: response.header("connection").join(", ").then { |v| v.empty? ? "(absent)" : v })
      end
      if (must = expect.content_length_must_be) && response.header?("content-length") &&
         response.header("content-length").first.to_i != must.fetch("value")
        findings << Finding.new(requirement: must.fetch("requirement"),
                                message: "the Content-Length is not the length of the content of the 200 to the same request",
                                expected: must.fetch("value").to_s, observed: response.header("content-length").first)
      end
      if (same = expect.same_validators_as) && (earlier = @responses[same.fetch("offset")])&.complete
        missing = same.fetch("fields").select { |n| earlier.header?(n) && !response.header?(n) }
        unless missing.empty?
          findings << Finding.new(requirement: same.fetch("requirement"),
                                  message: "the #{response.status} lacks fields the 200 to the same request carried",
                                  expected: missing.join(", "), observed: "(absent)")
        end
      end
      if (same = expect.same_fields_as) && (earlier = @responses[same.fetch("offset")])&.complete
        except = same.fetch("except")
        names = ->(r) { r.headers.map { |n, _| n.downcase }.uniq.reject { |n| except.include?(n) }.sort }
        unless names.call(earlier) == names.call(response)
          findings << Finding.new(requirement: same.fetch("requirement"),
                                  message: "the HEAD response does not carry the fields the GET response did",
                                  expected: names.call(earlier).join(", "), observed: names.call(response).join(", "))
        end
      end
      if expect.expect_continue && (wait = @exchange.waits.find { |sent, _| sent == @head_end })
        findings.concat(expect_continue_findings(verdict, expect, response, wait.last))
      end
      if expect.early_response && (wait = @exchange.waits.find { |sent, _| sent < @request_offset + verdict.consumed })
        findings.concat(early_response_findings(verdict, expect, wait.last))
      end
      if response.version != "HTTP/1.1"
        findings << Finding.new(requirement: expect.version_requirement, message: "the response version is not HTTP/1.1",
                                expected: "HTTP/1.1", observed: response.version)
      end
      findings
    end

    # The application's body raised once the head was sent. What arrived must
    # be the start of the application's response and no more, and must not
    # pass for a whole response: content framed by chunks or a Content-Length
    # is left short of its end. Content delimited by the close alone cannot
    # show the failure, so there the start followed by the close is all there
    # is to see.
    def cut_short_findings(verdict, expect, response)
      requirement = expect.content_requirement
      unless response&.status
        return [Finding.new(requirement: requirement,
                            message: response&.malformed ? "the response is malformed" : "no response arrived",
                            expected: "the start of a response with status #{expect.status}, left incomplete",
                            observed: describe(response))]
      end

      findings = []
      if response.status != expect.status
        findings << Finding.new(requirement: requirement, message: "the response status is not the application's",
                                expected: expect.status.to_s, observed: response.status.to_s)
      end
      produced = respond_for(verdict)&.body || "".b
      unless produced.start_with?(response.body)
        findings << Finding.new(requirement: requirement,
                                message: "the content is not the start of what the body produced before it raised",
                                expected: quote(produced), observed: quote(response.body))
      end
      delimited = response.header?("transfer-encoding") || response.header?("content-length")
      if response.complete && delimited
        findings << Finding.new(requirement: requirement,
                                message: "the response was completed although the body raised an exception",
                                expected: "a response left incomplete, then the connection closed",
                                observed: "a complete response with status #{response.status}")
      end
      expect.headers.each do |name, value|
        next if header_delivered?(response, name, value, joinable: expect.joinable_headers.include?(name))

        findings << Finding.new(requirement: expect.headers_requirement,
                                message: "the response lacks the application's #{name} field",
                                expected: "#{name}: #{Bytes.show(value)}",
                                observed: response.header(name).map { |v| Bytes.show(v) }.join(", ").then { |v| v.empty? ? "(absent)" : v })
      end
      if response.version != "HTTP/1.1"
        findings << Finding.new(requirement: expect.version_requirement, message: "the response version is not HTTP/1.1",
                                expected: "HTTP/1.1", observed: response.version)
      end
      findings
    end

    # Whether +resp+ carries header +name+ with +value+, either on its own
    # field line or (when +joinable+ is permitted by the oracle) as a member
    # of a comma-separated field line.
    def header_delivered?(resp, name, value, joinable:)
      values = resp.header(name)
      return true if values.include?(value)
      return false unless joinable

      values.any? do |line|
        line.split(",").map { |part| part.sub(/\A[ \t]+/n, "").sub(/[ \t]+\z/n, "") }.include?(value)
      end
    end

    # Verify what the server sent while the client held the body back for
    # Expect: 100-continue (RFC 9110 §10.1.1): either a 100 (Continue) interim
    # response or an immediate final status code.
    def expect_continue_findings(verdict, expect, response, received)
      raw = received.is_a?(String) ? received : (received ? "HTTP/1.1 100 Continue\r\n\r\n".b : "".b)
      if raw.empty?
        return [Finding.new(requirement: expect.expect_continue,
                            message: "the server waited for the content before answering Expect: 100-continue",
                            expected: "100 (Continue) or a final response before the content", observed: "nothing")]
      end

      parsed, = ResponseParser.parse(raw, 0, head: head_kind(verdict.request.method), closed: @exchange.closed)
      return [] if parsed&.interim&.any? { |i| i.status == 100 }

      if parsed&.complete && parsed.status && parsed.status >= 200
        next_verdict = verdict.after&.kind == :next && verdict.continuations[verdict.after.offset]
        has_next_request = next_verdict&.leaves&.any? { |l| l.accept? || l.reject? }
        if @exchange.closed && !response.connection_options.include?("close") &&
           expect.expect_continue_close_announced && !has_next_request
          return [Finding.new(requirement: expect.expect_continue_close_announced,
                              message: "the early final response before the request content does not announce that the connection will close",
                              expected: "Connection: close",
                              observed: response.header("connection").join(", ").then { |v| v.empty? ? "(absent)" : v })]
        end
        return []
      end

      observed = if parsed && !parsed.interim.empty?
                   "interim response with status #{parsed.interim.map(&:status).join(", ")}"
                 else
                   describe(parsed)
                 end
      [Finding.new(requirement: expect.expect_continue,
                   message: "the server answered Expect: 100-continue with neither 100 (Continue) nor a final response before the content",
                   expected: "100 (Continue) or a final response before the content", observed: observed)]
    end

    # Verify that the server delivered an early final response before the
    # client finished sending the request body.
    def early_response_findings(verdict, expect, received)
      parsed, = ResponseParser.parse(received, 0, head: head_kind(verdict.request.method), closed: @exchange.closed)
      return [] if parsed&.complete && parsed.status && parsed.status >= 200

      [Finding.new(requirement: expect.early_response,
                   message: "the server waited for the rest of the request body before sending the application's early final response",
                   expected: "a final response with status #{expect.status} before the rest of the body was sent",
                   observed: received.empty? ? "nothing" : describe(parsed))]
    end

    # Octets after a response that cannot carry content, other than the start
    # of another response.
    def trailing_content?(pos)
      rest = @exchange.raw.byteslice(pos..).to_s
      !rest.empty? && !rest.start_with?("HTTP/")
    end

    def head_kind(method)
      { "HEAD" => true, "CONNECT" => :connect }.fetch(method, false)
    end

    # Rules for a response as written, for the response between +from+ and
    # +to+ in the stream, answering the request at +offset+ of the input.
    def written(offset, from, to, own:)
      return [] unless @judge_response && to > from

      # Frozen, since paths share it: each adds its own findings to a copy.
      @written[[offset, from, to, own]] ||= @judge_response.call(
        request: @input.byteslice(offset..).to_s, message: @exchange.raw.byteslice(from, to - from),
        own: own, closed: @exchange.closed && to >= @exchange.raw.bytesize,
        from: @exchange.from, to: @exchange.to, respond: own ? nil : @current_respond
      ).each { |f| @written_findings[f] = true }.freeze
    end

    # The response the application gave this request: one for all, or the
    # verdict's turn in a list.
    def respond_for(verdict)
      return @respond unless @respond.is_a?(Array)

      @respond.fetch([verdict.raw.fetch("respond_index", 0), @respond.length - 1].min)
    end

    def parse(pos, head:)
      ResponseParser.parse(@exchange.raw, pos, head: head, closed: @exchange.closed)
    end

    def times(count)
      count == 1 ? "once" : "#{count} times"
    end

    def quote(bytes)
      "\"#{Bytes.show(bytes.to_s)}\""
    end

    def describe(response)
      if response.nil? then @exchange.closed ? "connection closed without a response" : "no response within the time limit"
      elsif response.malformed then "a malformed response (#{response.malformed})"
      elsif !response.complete then "an incomplete response"
      else "response with status #{response.status}"
      end
    end

    def describe_stream(pos)
      response, = parse(pos, head: false)
      describe(response)
    end
  end
end
