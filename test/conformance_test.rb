# frozen_string_literal: true

require_relative "test_helper"

# The suite against servers: the unmutated toy server must pass, every mutant
# must be caught, and unmodified Puma must have no failure outside its
# recorded baseline.
class ConformanceTest < Minitest::Test
  include RackProofTest

  parallelize_me!

  SCENARIOS = (AUTHORED + GENERATED).freeze

  def test_unmutated_toy_server_conforms
    results = run_against("toy", SCENARIOS)

    assert_empty results.select(&:fail?), describe_failures(results)
    assert_operator results.count(&:pass?), :>, SCENARIOS.length / 2
  end

  # Which requirement each deliberate defect must be caught under.
  EXPECTED = {
    "ws-before-colon" => "HTTP-FIELD-WS-BEFORE-COLON",
    "no-host-check" => "HTTP-HOST-MISSING",
    "duplicate-host" => "HTTP-HOST-DUPLICATE",
    "last-field-wins" => "RACK-ENV-HTTP-FIELDS",
    "keep-trailing-ows" => "RACK-ENV-HTTP-FIELDS",
    "drop-query" => "RACK-ENV-QUERY-STRING",
    "path-includes-query" => "RACK-ENV-PATH-INFO",
    "decode-path" => "RACK-ENV-PATH-INFO",
    "http-content-length" => "RACK-ENV-NO-HTTP-CONTENT",
    "lenient-content-length" => "HTTP-CONTENT-LENGTH-INVALID",
    "protocol-always-1.1" => "RACK-ENV-SERVER-PROTOCOL",
    "eager-dispatch" => "SEC-INCOMPLETE-HEAD",
    "split-crlf" => "RACK-APP-INVOKED-ONCE",
    "control-in-target" => "SEC-TARGET-CONTROL-OCTET",
    "ignore-bad-field-line" => "SEC-FIELD-LINE-SYNTAX",
    "missing-version" => "SEC-REQUEST-LINE-SYNTAX",
    "upcase-method" => "RACK-METHOD-FAITHFUL",
    "absolute-form-raw" => "RACK-ENV-PATH-INFO",
    "reject-absolute-form" => "HTTP-TARGET-ABSOLUTE-FORM",
    "underscore-collision" => "SEC-FIELD-NAME-UNDERSCORE",
    "unfold-without-space" => "HTTP-OBS-FOLD",
    "keep-nul" => "HTTP-FIELD-VALUE-NUL",
    "short-body" => "RACK-INPUT-BODY",
    "raw-chunked-body" => "RACK-INPUT-BODY",
    "content-length-over-chunked" => "HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH",
    "ignore-transfer-coding" => "HTTP-TRANSFER-ENCODING-NOT-CHUNKED",
    "ignore-connection-close" => "HTTP-CONNECTION-CLOSE",
    "http10-keep-open" => "HTTP-1.0-CLOSE",
    "head-body" => "HTTP-HEAD-NO-CONTENT",
    "chunked-to-http10" => "HTTP-NO-CHUNKED-TO-1.0",
    "length-in-204" => "HTTP-NO-CONTENT-STATUS",
    "unread-body-desync" => "HTTP-READ-BODY-OR-CLOSE",
    "lenient-chunk-line" => "HTTP-CHUNKED-MALFORMED",
    "merge-trailers" => "HTTP-TRAILER-NOT-MERGED",
    "host-not-validated" => "HTTP-HOST-INVALID",
    "chunk-size-wrap" => "HTTP-CHUNK-SIZE-OVERFLOW",
    "truncated-body" => "HTTP-BODY-INCOMPLETE",
    "host-header-over-target" => "HTTP-TARGET-ABSOLUTE-FORM",
    "frozen-env" => "RACK-ENV-HASH",
    "no-rack-errors" => "RACK-ERRORS-INTERFACE",
    "input-eof-empty" => "RACK-INPUT-EOF",
    "text-input" => "RACK-INPUT-INTERFACE",
    "scheme-from-target" => "RACK-URL-SCHEME",
    "naive-host-split" => "RACK-SERVER-NAME",
    "protocol-string" => "RACK-PROTOCOL",
    "uncallable-hijack" => "RACK-CALLABLES",
    "connect-length" => "HTTP-CONNECT-RESPONSE",
    "deliver-asterisk" => "RACK-PATH-INFO-FORM",
    "connect-any-port" => "HTTP-CONNECT-PORT",
    "expect-400" => "HTTP-EXPECT-UNKNOWN",
    "accept-empty-host" => "HTTP-URI-EMPTY-HOST",
    "accept-https-target" => "HTTP-HTTPS-TARGET-UNSECURED",
    "strict-list" => "HTTP-LIST-EMPTY-ELEMENTS",
    "connect-keep-open" => "HTTP-CONNECT-REJECT-CLOSE",
    "carry-fields" => "HTTP-CONNECTION-NO-CARRYOVER",
    "content-length-zero" => "RACK-ENV-CONTENT-LENGTH-PRESENCE",
    "upgrade-in-1.0" => "HTTP-UPGRADE-IGNORED-IN-1.0",
    "symbol-cgi-value" => "RACK-ENV-CGI-STRING-VALUES",
    "undotted-key" => "RACK-ENV-OWN-KEYS-DOTTED",
    "bad-logger" => "RACK-ENV-LOGGER",
    "loose-ipv6" => "HTTP-HOST-INVALID",
    "deliver-userinfo" => "HTTP-TARGET-USERINFO",
    "deliver-chunked-params" => "HTTP-CHUNKED-PARAMETERS",
    "strict-http10-line" => "HTTP-1.0-REQUEST-LINE-TOLERANT",
    "unknown-coding-400" => "HTTP-TRANSFER-CODING-UNKNOWN",
    "short-request-line" => "HTTP-REQUEST-LINE-8000"
  }.freeze

  def test_every_mutation_has_an_expected_requirement
    assert_equal RackProof::ToyServer::MUTATIONS.keys.sort, EXPECTED.keys.sort
  end

  EXPECTED.each do |mutation, requirement|
    define_method("test_mutant_is_caught_#{mutation.gsub(/\W/, "_")}") do
      results = run_against("toy:#{mutation}", SCENARIOS, until_violated: requirement)
      # A recommendation the mutant ignores counts too.
      violated = results.flat_map { |r| (r.failures + r.recommendations).map(&:requirement) }.uniq

      assert_includes violated, requirement,
                      "the suite did not catch a server that #{RackProof::ToyServer::MUTATIONS.fetch(mutation)}"
    end
  end

  # Unmodified servers. Each has a baseline of known failures; anything
  # outside it fails the test, and so does a baseline that no longer matches
  # reality by more than it should.
  %w[puma falcon pitchfork].each do |server|
    define_method("test_#{server}_has_no_failures_outside_its_baseline") do
      results = run_against(server, SCENARIOS, quiet: 0.25)
      baseline = RackProof::Baseline.load(File.join(RackProof::ROOT, "baselines", "#{server}.json"))
      report = RackProof::Report.new(results: results, requirements: oracle.requirements,
                                     server: server, baseline: baseline)

      assert report.pass?, report.to_text
      assert_operator results.count(&:pass?), :>, 100
    end
  end
end
