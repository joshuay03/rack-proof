# frozen_string_literal: true

require "json"
require "time"
require_relative "test_helper"

# Unit tests for native HTTP observation mode (Option 3B): Lean oracle `http`
# expectations, Checker `:http` mode, Scenario#http_compatible?, and Report
# `:http` scope rendering. Starts no servers.
class HttpModeTest < Minitest::Test
  include RackProofTest

  def http_record(method: "GET", target: "/p?q", protocol: "HTTP/1.1", host: nil, fields: [["Host", "h"]], body: "")
    obs = {
      "method" => RackProof::Bytes.hex(method),
      "target" => RackProof::Bytes.hex(target),
      "protocol" => RackProof::Bytes.hex(protocol),
      "fields" => fields.map { |n, v| [RackProof::Bytes.hex(n), RackProof::Bytes.hex(v)] }
    }
    obs["host"] = RackProof::Bytes.hex(host) if host
    JSON.generate("http" => obs, "body" => RackProof::Bytes.hex(body))
  end

  def http_response(status, body = "", headers = { "content-type" => "application/json", "date" => Time.now.utc.httpdate })
    head = "HTTP/1.1 #{status} OK\r\n"
    all = headers.merge("content-length" => body.bytesize.to_s)
    all.each { |k, v| head += "#{k}: #{v}\r\n" }
    "#{head}\r\n#{body}".b
  end

  def check_http(input, raw, records, closed: true, respond: nil)
    wire = crlf(input)
    verdict = oracle.judge(wire, respond: respond)
    mandatory = ->(id) { oracle.requirements.fetch(id).level == :must }
    category_of = ->(id) { oracle.requirements.fetch(id).category }
    exchange = RackProof::Client::Exchange.new(raw: raw.b, closed: closed, reset: false, half_closed: false,
                                               aborted: false, timed_out: false, write_error: false)
    checker = RackProof::Checker.new(mandatory, input: wire, respond: respond,
                                     judge_response: oracle.method(:check_response),
                                     mode: :http, category_of: category_of, oracle: oracle)
    findings, = checker.check(verdict, exchange, records)
    findings
  end

  def test_oracle_emits_native_http_expectations_preserving_wire_field_names
    verdict = oracle.judge(crlf("GET /hello?a=1 HTTP/1.1\nHost: example.com\nX-Foo: bar\nX_Bar: baz\n\n"))
    accept = verdict.leaves.find(&:accept?)
    http = accept.http

    refute_nil http
    assert_equal ["GET"], http.method.values
    assert_equal ["HTTP/1.1"], http.protocol.values
    assert_nil http.host_override

    field_names = http.fields.map(&:key)
    assert_includes field_names, "host"
    assert_includes field_names, "x-foo"
    # Without Rack's CGI mangling, x_bar keeps its exact lowercased wire name when delivered.
    accept_with_underscore = verdict.leaves.find { |v| v.accept? && v.http.fields.any? { |f| f.key == "x_bar" } }
    refute_nil accept_with_underscore
    assert_equal ["baz"], accept_with_underscore.http.fields.find { |f| f.key == "x_bar" }.values
  end

  def test_oracle_emits_http_absent_fields_for_trailers_and_carryover
    chunked = crlf("POST / HTTP/1.1\nHost: example.com\nTransfer-Encoding: chunked\n\n5\nhello\n0\nX-Trailer: t\n\n")
    accept = oracle.judge(chunked).leaves.find(&:accept?)
    assert_includes accept.http.absent_fields, ["x-trailer", "HTTP-TRAILER-NOT-MERGED"]

    persistent = crlf("GET /one HTTP/1.1\nHost: example.com\nX-First: 1\n\nGET /two HTTP/1.1\nHost: example.com\n\n")
    first = oracle.judge(persistent)
    second = first.continuations.values.first
    assert_includes second.http.absent_fields, ["x-first", "HTTP-CONNECTION-NO-CARRYOVER"]
  end

  def test_checker_http_mode_accepts_valid_record_and_catches_http_violations
    rec = http_record(fields: [%w[Host h], %w[X-Test one]])
    assert_empty check_http("GET /p?q HTTP/1.1\nHost: h\nX-Test: one\n\n", http_response(200, rec), [rec])

    # Trailer merged into HTTP headers must be caught under HTTP-TRAILER-NOT-MERGED.
    chunked = "POST / HTTP/1.1\nHost: h\nTransfer-Encoding: chunked\n\n5\nhello\n0\nX-Trailer: t\n\n"
    merged = http_record(method: "POST", target: "/", fields: [%w[Host h], %w[X-Trailer t]], body: "hello")
    findings = check_http(chunked, http_response(200, merged), [merged])
    assert_includes findings.map(&:requirement), "HTTP-TRAILER-NOT-MERGED"
    assert(findings.none? { |f| oracle.requirements.fetch(f.requirement).category == :rack })
  end

  def test_checker_http_mode_catches_carryover_fields
    persistent = "GET /one HTTP/1.1\nHost: h\nX-First: 1\n\nGET /two HTTP/1.1\nHost: h\n\n"
    r1 = http_record(target: "/one", fields: [%w[Host h], %w[X-First 1]])
    r2_leaked = http_record(target: "/two", fields: [%w[Host h], %w[X-First 1]])
    findings = check_http(persistent, http_response(200, r1) + http_response(200, r2_leaked), [r1, r2_leaked])
    assert_includes findings.map(&:requirement), "HTTP-CONNECTION-NO-CARRYOVER"
  end

  def test_checker_http_mode_filters_out_rack_only_findings
    # Lowercase method triggers RACK-METHOD-FAITHFUL when upcased, which is a
    # Rack-category requirement and must not fail an HTTP-only server.
    upcased = http_record(method: "GET")
    findings = check_http("get /p?q HTTP/1.1\nHost: h\n\n", http_response(200, upcased), [upcased])
    assert(findings.none? { |f| oracle.requirements.fetch(f.requirement).category == :rack })
  end

  def test_scenario_http_compatibility
    plain = RackProof::Scenario.new(id: "plain", input: crlf("GET / HTTP/1.1\nHost: h\n\n"))
    assert_predicate plain, :http_compatible?

    streaming = RackProof::Scenario.new(
      id: "streaming",
      input: crlf("GET / HTTP/1.1\nHost: h\n\n"),
      respond: RackProof::Response.new(body_kind: "streaming")
    )
    refute_predicate streaming, :http_compatible?

    aborted = RackProof::Scenario.new(
      id: "aborted",
      input: crlf("GET / HTTP/1.1\nHost: h\n\n"),
      abort_after: 10
    )
    refute_predicate aborted, :http_compatible?
  end

  def test_report_http_scope_omits_rack_from_totals_and_renders_na
    scenario = RackProof::Scenario.new(id: "ok", input: crlf("GET / HTTP/1.1\nHost: h\n\n"))
    verdict = oracle.judge(scenario.input)
    result = RackProof::Result.new(scenario: scenario, verdict: verdict, status: :pass,
                                   failures: [], recommendations: [])
    report = RackProof::Report.new(results: [result], requirements: oracle.requirements,
                                   server: "node", server_version: "26.0.0 (llhttp 9.3.0)", scope: :http)

    summary = report.summary
    assert_equal "http", summary["scope"]
    assert_nil summary.dig("requirements", "categories", "rack", "total")
    http_total = summary.dig("requirements", "categories", "http", "total")
    sec_total = summary.dig("requirements", "categories", "security", "total")
    assert_equal http_total + sec_total, summary.dig("requirements", "total")

    assert_includes report.to_text, "Rack               n/a"

    md = RackProof::Report.comparison([summary], versions: { "node" => "26.0.0" }, seed: 1)
    assert_includes md, "| n/a |"

    html = RackProof::Report.comparison_html([summary], versions: { "node" => "26.0.0" }, seed: 1)
    assert_includes html, '<span class="badge na"'
  end
end
