# frozen_string_literal: true

require_relative "test_helper"
require "tempfile"
require "stringio"

# Tests of the harness's own machinery, independent of any real server.
class HarnessTest < Minitest::Test
  include RackProofTest

  Exchange = RackProof::Client::Exchange

  def exchange(status: nil, body: nil, closed: false)
    Exchange.new(raw: "", status: status, headers: {}, body: body, closed: closed, timed_out: false,
                 write_error: nil)
  end

  def checker
    RackProof::Checker.new(->(id) { oracle.requirements.fetch(id).level == :must })
  end

  def record(env)
    JSON.generate("env" => env.transform_values { |v| RackProof::Bytes.hex(v) })
  end

  def check(input, exchange, env_records)
    verdict = oracle.judge(crlf(input))
    checker.check(verdict, exchange, env_records.map { |r| JSON.parse(r) }, env_records)
  end

  GOOD_ENV = { "REQUEST_METHOD" => "GET", "SCRIPT_NAME" => "", "PATH_INFO" => "/p", "QUERY_STRING" => "q",
               "SERVER_PROTOCOL" => "HTTP/1.1", "HTTP_HOST" => "h" }.freeze
  REQUEST = "GET /p?q HTTP/1.1\nHost: h\n\n"

  def test_a_permitted_observation_has_no_findings
    good = record(GOOD_ENV)

    assert_empty check(REQUEST, exchange(status: 200, body: good), [good])
  end

  def test_an_empty_script_name_may_be_omitted
    good = record(GOOD_ENV.except("SCRIPT_NAME"))

    assert_empty check(REQUEST, exchange(status: 200, body: good), [good])
  end

  def test_a_wrong_value_is_reported_under_its_requirement
    bad = record(GOOD_ENV.merge("QUERY_STRING" => ""))
    findings = check(REQUEST, exchange(status: 200, body: bad), [bad])

    assert_equal ["RACK-ENV-QUERY-STRING"], findings.map(&:requirement)
    assert_equal "\"q\"", findings.first.expected
    assert_equal "\"\"", findings.first.observed
  end

  def test_a_missing_header_variable_is_a_recommendation_not_a_failure
    record = record(GOOD_ENV.except("HTTP_HOST"))
    findings = check(REQUEST, exchange(status: 200, body: record), [record])

    assert_equal ["RACK-ENV-HTTP-CORRESPONDENCE"], findings.map(&:requirement)
    assert_equal :should, oracle.requirements.fetch(findings.first.requirement).level
  end

  def test_an_unexpected_header_variable_is_a_recommendation
    record = record(GOOD_ENV.merge("HTTP_VERSION" => "HTTP/1.1"))
    findings = check(REQUEST, exchange(status: 200, body: record), [record])

    assert_equal ["RACK-ENV-HTTP-CORRESPONDENCE"], findings.map(&:requirement)
  end

  def test_accept_requires_exactly_one_invocation
    good = record(GOOD_ENV)

    assert_equal ["RACK-APP-INVOKED-ONCE"], check(REQUEST, exchange(status: 500), []).map(&:requirement)
    assert_equal ["RACK-APP-INVOKED-ONCE"],
                 check(REQUEST, exchange(status: 200, body: good), [good, good]).map(&:requirement)
  end

  def test_accept_requires_the_applications_response
    good = record(GOOD_ENV)

    assert_equal ["RACK-RESPONSE-DELIVERED"], check(REQUEST, exchange(status: 200, body: "other"), [good]).map(&:requirement)
    assert_equal ["RACK-RESPONSE-DELIVERED"], check(REQUEST, exchange(closed: true), [good]).map(&:requirement)
  end

  def test_reject_forbids_invocation_and_constrains_the_response
    missing_host = "GET / HTTP/1.1\n\n"

    assert_empty check(missing_host, exchange(status: 400), [])
    assert_equal 1, check(missing_host, exchange(status: 404), []).length
    assert_equal 1, check(missing_host, exchange(closed: true), []).length
    assert_equal 2, check(missing_host, exchange(status: 200), [record(GOOD_ENV)]).length
  end

  def test_policy_rejections_permit_any_error_or_a_closed_connection
    no_version = "GET /\nHost: h\n\n"

    assert_empty check(no_version, exchange(status: 400), [])
    assert_empty check(no_version, exchange(status: 505), [])
    assert_empty check(no_version, exchange(closed: true), [])
    assert_equal 1, check(no_version, exchange, []).length
  end

  def test_a_choice_is_satisfied_by_any_one_alternative
    folded = "GET /p?q HTTP/1.1\nHost: h\nX-F: a\n b\n\n"
    unfolded = record(GOOD_ENV.merge("HTTP_X_F" => "a  b"))
    joined = record(GOOD_ENV.merge("HTTP_X_F" => "ab"))

    assert_empty check(folded, exchange(status: 400), [])
    assert_empty check(folded, exchange(status: 200, body: unfolded), [unfolded])
    assert_equal ["HTTP-OBS-FOLD"], check(folded, exchange(status: 200, body: joined), [joined]).map(&:requirement)
    assert_equal ["HTTP-OBS-FOLD"], check(folded, exchange(status: 404), []).map(&:requirement)
  end

  def test_a_failed_choice_is_reported_under_the_requirement_that_was_broken
    request = "get /p?q HTTP/1.1\nHost: h\n\n"
    lowercase = GOOD_ENV.merge("REQUEST_METHOD" => "get")
    upcased = record(GOOD_ENV)
    wrong_query = record(lowercase.merge("QUERY_STRING" => ""))

    assert_equal ["RACK-METHOD-FAITHFUL"], check(request, exchange(status: 200, body: upcased), [upcased]).map(&:requirement)
    assert_equal ["RACK-ENV-QUERY-STRING"],
                 check(request, exchange(status: 200, body: wrong_query), [wrong_query]).map(&:requirement)
  end

  def test_the_request_body_must_be_the_one_sent
    request = "POST /p?q HTTP/1.1\nHost: h\nContent-Length: 3\n\n"
    verdict = oracle.judge(crlf(request) + "abc")
    env = GOOD_ENV.merge("REQUEST_METHOD" => "POST", "CONTENT_LENGTH" => "3")
    good = JSON.generate("env" => env.transform_values { |v| RackProof::Bytes.hex(v) }, "body" => RackProof::Bytes.hex("abc"))
    short = JSON.generate("env" => env.transform_values { |v| RackProof::Bytes.hex(v) }, "body" => RackProof::Bytes.hex("ab"))

    assert_empty checker.check(verdict, exchange(status: 200, body: good), [JSON.parse(good)], [good])
    assert_equal ["RACK-INPUT-BODY"],
                 checker.check(verdict, exchange(status: 200, body: short), [JSON.parse(short)], [short]).map(&:requirement)
  end

  def test_incomplete_forbids_invocation
    verdict = oracle.judge("GET / HTTP/1.1\r\nHost: h\r\n")

    assert_empty checker.check(verdict, exchange, [], [])
    findings = checker.check(verdict, exchange, [{}], ["{}"])
    assert_equal ["SEC-INCOMPLETE-HEAD"], findings.map(&:requirement)
  end

  def test_scenario_chunks_reassemble_to_the_input
    input = "GET / HTTP/1.1\r\n\r\n"
    scenario = RackProof::Scenario.new(id: "s", input: input, splits: [5, 5, 0, 99, 3])

    assert_equal [3, 5], scenario.splits
    assert_equal ["GET", " /", " HTTP/1.1\r\n\r\n"], scenario.chunks
    assert_equal input, scenario.chunks.join
  end

  def test_client_parses_responses
    client = RackProof::Client

    assert_equal [200, { "content-length" => "2" }, "ok"],
                 client.parse("HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nok", false)
    assert_equal 400, client.parse("HTTP/1.1 400 Bad Request\r\n\r\n", false).first
    assert_equal "hello", client.parse("HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n5\r\nhello\r\n0\r\n\r\n", false).last
    assert_equal 200, client.parse("HTTP/1.1 100 Continue\r\n\r\nHTTP/1.1 200 OK\r\ncontent-length: 0\r\n\r\n", false).first
    assert_nil client.parse("garbage", false).first
    assert client.complete?("HTTP/1.1 200 OK\r\nContent-Length: 5\r\n\r\n", true)
    refute client.complete?("HTTP/1.1 200 OK\r\nContent-Length: 5\r\n\r\nhel", false)
  end

  def result(scenario, failures)
    verdict = oracle.judge(scenario.input)
    RackProof::Result.new(scenario: scenario, verdict: verdict, status: failures.empty? ? :pass : :fail,
                          failures: failures, recommendations: [])
  end

  def finding(requirement)
    RackProof::Finding.new(requirement: requirement, message: "m", expected: "e", observed: "o")
  end

  def test_baseline_distinguishes_known_from_new_failures
    known = RackProof::Scenario.new(id: "known", input: "GET / HTTP/1.1\r\n\r\n")
    fresh = RackProof::Scenario.new(id: "fresh", input: "GET /x HTTP/1.1\r\n\r\n")
    Tempfile.create("baseline") do |file|
      RackProof::Baseline.write(file.path, server: "s", results: [result(known, [finding("HTTP-HOST-MISSING")])])
      baseline = RackProof::Baseline.load(file.path)

      assert_equal 1, baseline.size
      results = [result(known, [finding("HTTP-HOST-MISSING")])]
      assert_predicate report(results, baseline), :pass?
      results << result(fresh, [finding("HTTP-HOST-MISSING")])
      refute_predicate report(results, baseline), :pass?
      other = [result(known, [finding("HTTP-HOST-MISSING"), finding("RACK-ENV-PATH-INFO")])]
      refute_predicate report(other, baseline), :pass?
    end
  end

  def report(results, baseline = nil)
    RackProof::Report.new(results: results, requirements: oracle.requirements, server: "s", baseline: baseline)
  end

  def test_unsupported_scenarios_are_never_counted_as_passing
    scenario = RackProof::Scenario.new(id: "u", input: "POST / HTTP/1.1\r\nHost: h\r\nContent-Length: 5\r\n\r\nhel")
    verdict = oracle.judge(scenario.input)
    unsupported = RackProof::Result.new(scenario: scenario, verdict: verdict, status: :unsupported,
                                        failures: [], recommendations: [])
    summary = report([unsupported])

    assert_empty summary.passed
    assert_equal 1, summary.unsupported.length
    assert_match(/passed\s+0/, summary.to_text)
    assert_match(/not counted as passing/, summary.to_text)
    assert_equal 0, JSON.parse(summary.to_json).dig("counts", "passed")
  end

  def test_report_separates_the_three_categories
    scenario = RackProof::Scenario.new(id: "f", input: "GET / HTTP/1.1\r\n\r\n")
    categories = report([result(scenario, [finding("SEC-TARGET-CONTROL-OCTET")])]).categories

    assert_equal({ new: 1, known: 0 }, categories.fetch(:security))
    assert_equal({ new: 0, known: 0 }, categories.fetch(:http))
    assert_equal({ new: 0, known: 0 }, categories.fetch(:rack))
  end

  def test_shrinker_minimizes_a_failure_and_keeps_its_requirement
    server = RackProof::Server.new(RackProof::Adapters.fetch("toy:no-host-check")).start
    harness = RackProof::Harness.new(oracle: oracle, server: server)
    input = crlf("GET /some/long/path?with=query HTTP/1.1\nAccept: text/html\nX-One: 1\nX-Two: 2\n\n")
    failing = harness.run_one(RackProof::Scenario.new(id: "big", input: input, splits: [3, 30]))
    shrunk = RackProof::Shrinker.new(harness).shrink(failing)

    assert_predicate failing, :fail?
    assert_predicate shrunk, :fail?
    assert_includes shrunk.failures.map(&:requirement), "HTTP-HOST-MISSING"
    assert_operator shrunk.scenario.input.bytesize, :<=, "GET / HTTP/1.1\r\n\r\n".bytesize
    assert_empty shrunk.scenario.splits
  ensure
    server&.stop
  end

  def cli(*argv)
    out = StringIO.new
    err = StringIO.new
    [RackProof::CLI.new(argv, out: out, err: err).run, out.string, err.string]
  end

  def test_cli_exit_status
    require "rack_proof/cli"
    hex = RackProof::Bytes.hex("GET / HTTP/1.1\r\nHost: h\r\n\r\n")
    missing_host = RackProof::Bytes.hex("GET / HTTP/1.1\r\n\r\n")

    assert_equal 0, cli("run", "--server", "toy", "--input-hex", hex).first
    status, out, = cli("run", "--server", "toy:no-host-check", "--input-hex", missing_host)
    assert_equal 1, status
    assert_match(/HTTP-HOST-MISSING/, out)
    assert_match(/reproduce: bundle exec rack-proof run --server toy:no-host-check --input-hex #{missing_host}/, out)
    assert_equal 2, cli("run", "--server", "nonesuch").first
    assert_equal 2, cli("bogus").first
    assert_equal 0, cli("requirements").first
  end
end
