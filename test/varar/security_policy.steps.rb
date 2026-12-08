# frozen_string_literal: true

require_relative "spec_rules"

# Wires each provisional requirement in docs/security.md directly to its
# stable SEC-* requirement ID, Lean formalizations/proofs, and executable
# oracle check.
module SecurityPolicySteps
  Rule = SpecRules::Rule

  def self.verify!(id) = SpecRules.verify!(RULES, id)

  RULES = [
    Rule.new(
      id: "SEC-REQUEST-LINE-SYNTAX",
      spec: "security.md#sec-request-line-syntax",
      sentences: [
        "A message whose first line is not a request line, even under the lenient whitespace parsing RFC 9112 permits, must not be delivered to the application."
      ],
      lean: [["definition", "RackProof.HTTP.parseRequestLine"], ["theorem", "RackProof.HTTP.parseRequestLine_some"], ["definition", "RackProof.Rack.lenientRequestLine"]],
      input: "GET /\r\nHost: example.com\r\n\r\n"
    ),
    Rule.new(
      id: "SEC-TARGET-CONTROL-OCTET",
      spec: "security.md#sec-target-control-octet",
      sentences: [
        "A request whose request-target contains a control octet (0x00-0x1F or 0x7F) must not be delivered to the application."
      ],
      lean: [["definition", "RackProof.Rack.decide"], ["definition", "RackProof.Rack.isControl"]],
      input: "GET /a\x01b HTTP/1.1\r\nHost: example.com\r\n\r\n"
    ),
    Rule.new(
      id: "SEC-FIELD-LINE-SYNTAX",
      spec: "security.md#sec-field-line-syntax",
      sentences: [
        "A request containing a line in the field section that has no colon, or whose field name is empty or not a token, must not be delivered to the application."
      ],
      lean: [["definition", "RackProof.HTTP.parseFieldLine"], ["theorem", "RackProof.HTTP.parseFieldLine_some"], ["definition", "RackProof.Rack.lenientFields"]],
      input: "GET / HTTP/1.1\r\nHost: example.com\r\nnot a field line\r\n\r\n"
    ),
    Rule.new(
      id: "SEC-INCOMPLETE-HEAD",
      spec: "security.md#sec-incomplete-head",
      sentences: [
        "The application must not be invoked before the complete request head, including its terminating empty line, has been received."
      ],
      lean: [["definition", "RackProof.HTTP.parseHead"], ["theorem", "RackProof.Rack.judge_prefix_incomplete"]],
      input: "GET / HTTP/1.1\r\nHost: example.com\r\n"
    ),
    Rule.new(
      id: "SEC-FIELD-NAME-UNDERSCORE",
      spec: "security.md#sec-field-name-underscore",
      sentences: [
        "A field whose name contains an underscore must not share an environment key with another field.",
        "A server rejects the request, drops the field, or, when its key collides with no other field, delivers it."
      ],
      lean: [["definition", "RackProof.Rack.decide"]],
      input: "GET / HTTP/1.1\r\nHost: example.com\r\nX-Auth-User: alice\r\nX_Auth_User: mallory\r\n\r\n"
    ),
    Rule.new(
      id: "SEC-SIZE-LIMITS",
      spec: "security.md#sec-size-limits",
      sentences: [
        "Requests within these limits are processed, not refused for their size: a request line of at most 8000 octets, field names of at most 256 octets, field lines of at most 8000 octets, at most 100 field lines totalling at most 16000 octets, and chunk extensions totalling at most 4096 octets per body.",
        "Beyond a limit a server may refuse the request with an error status.",
        "A request line longer than 1024 octets may also be refused, against the recommendation HTTP-REQUEST-LINE-8000 states."
      ],
      lean: [["definition", "RackProof.Rack.sizeRefusals"], ["definition", "RackProof.Rack.limitFieldSection"]],
      input: "POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: chunked\r\n\r\n5;ext=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\r\nhello\r\n0\r\n\r\n"
    ),
    Rule.new(
      id: "SEC-VERSION-MAJOR",
      spec: "security.md#sec-version-major",
      sentences: [
        "A request whose HTTP major version is not 1 must be refused and never delivered to the application."
      ],
      lean: [["definition", "RackProof.Rack.decide"]],
      input: "GET / HTTP/2.0\r\nHost: example.com\r\n\r\n"
    ),
    Rule.new(
      id: "SEC-OBS-FOLD",
      spec: "security.md#sec-obs-fold",
      sentences: [
        "A request containing obsolete line folding (`obs-fold`) in its header or trailer section must be rejected rather than unfolded and delivered to the application."
      ],
      lean: [["definition", "RackProof.Rack.lenientOutcome"]],
      input: "GET / HTTP/1.1\r\nHost: example.com\r\nX-Folded: one\r\n two\r\n\r\n"
    ),
    Rule.new(
      id: "SEC-FIELD-VALUE-CONTROL",
      spec: "security.md#sec-field-value-control",
      sentences: [
        "A request whose field value contains a NUL, bare CR, or other control octet (0x00-0x1F except HTAB, or 0x7F) must be rejected rather than sanitized or delivered to the application."
      ],
      lean: [["definition", "RackProof.Rack.lenientOutcome"], ["definition", "RackProof.Rack.cleanValue"]],
      input: "GET / HTTP/1.1\r\nHost: example.com\r\nX-Ctl: a\x01b\r\n\r\n"
    ),
    Rule.new(
      id: "SEC-TRANSFER-ENCODING-AND-CONTENT-LENGTH",
      spec: "security.md#sec-transfer-encoding-and-content-length",
      sentences: [
        "A request carrying both `Transfer-Encoding` and `Content-Length` must be rejected and the connection closed, never delivered to the application."
      ],
      lean: [["definition", "RackProof.Rack.decide"], ["definition", "RackProof.Rack.frame"]],
      input: "POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 3\r\nTransfer-Encoding: chunked\r\n\r\n5\r\nhello\r\n0\r\n\r\n"
    ),
    Rule.new(
      id: "SEC-CONTENT-LENGTH-LEADING-ZERO",
      spec: "security.md#sec-content-length-leading-zero",
      sentences: [
        "A request whose `Content-Length` value has a leading zero (more than one digit starting with 0, such as `00`, `05`, or `0200`) must be rejected rather than delivered to the application."
      ],
      lean: [["definition", "RackProof.Rack.hasLeadingZero"], ["definition", "RackProof.Rack.decide"]],
      input: "POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 05\r\n\r\nhello"
    ),
    Rule.new(
      id: "SEC-ABSOLUTE-URI-HOST-MISMATCH",
      spec: "security.md#sec-absolute-uri-host-mismatch",
      sentences: [
        "A request with an absolute-form request-target whose authority disagrees with its `Host` header field must be rejected rather than delivered to the application."
      ],
      lean: [["definition", "RackProof.Rack.hasAbsoluteHostMismatch"], ["definition", "RackProof.Rack.decide"]],
      input: "GET http://example.org/a HTTP/1.1\r\nHost: example.com\r\n\r\n"
    ),
    Rule.new(
      id: "SEC-METHOD-CONTENT",
      spec: "security.md#sec-method-content",
      sentences: [
        "A `GET`, `HEAD`, `OPTIONS`, or `TRACE` request carrying a non-zero `Content-Length` or a `Transfer-Encoding` header must be rejected rather than delivered to the application."
      ],
      lean: [["definition", "RackProof.Rack.methodDisallowsContent"], ["definition", "RackProof.Rack.decide"]],
      input: "GET / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 5\r\n\r\nhello"
    ),
    Rule.new(
      id: "SEC-TRAILER-FORBIDDEN",
      spec: "security.md#sec-trailer-forbidden",
      sentences: [
        "A chunked request whose trailer section contains a forbidden framing, routing, authentication, or representation field (`Content-Length`, `Transfer-Encoding`, `Host`, `Authorization`, or `Content-Type`) must be rejected rather than delivered to the application."
      ],
      lean: [["definition", "RackProof.Rack.hasForbiddenTrailer"], ["definition", "RackProof.Rack.decide"]],
      input: "POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: chunked\r\n\r\n5\r\nhello\r\n0\r\nHost: evil.example\r\n\r\n"
    ),
    Rule.new(
      id: "SEC-BODY-ERROR-NOT-COMPLETED",
      spec: "security.md#sec-body-error-not-completed",
      sentences: [
        "When the application's body raises an exception after the response head has been sent, the server must not complete the response: it sends no terminating chunk and nothing further, and closes the connection.",
        "A server that has not yet sent the head answers with a 5xx status instead."
      ],
      lean: [["definition", "RackProof.Rack.respond"], ["definition", "RackProof.Rack.afterHead"],
             ["theorem", "RackProof.Rack.afterHead_after_not_next"], ["definition", "RackProof.Rack.judgeWritten"]],
      input: "GET / HTTP/1.1\r\nHost: example.com\r\n\r\n",
      respond: 'The application returns a "each_raises" body.'
    ),
    Rule.new(
      id: "SEC-OVERSIZED-REQUEST",
      spec: "security.md#sec-oversized-request",
      sentences: [
        "A request exceeding the security policy's size limits (request line over 8000 octets, method over 64 octets, field name over 256 octets, field line over 8000 octets, more than 100 field lines, field section over 16000 octets, or chunk extensions over 4096 octets) must be rejected rather than delivered to the application."
      ],
      lean: [["definition", "RackProof.Rack.sizeRefusals"], ["definition", "RackProof.Rack.limitMethod"], ["definition", "RackProof.Rack.decide"]],
      input: "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA / HTTP/1.1\r\nHost: example.com\r\n\r\n"
    ),
    Rule.new(
      id: "SEC-STREAMING-NOT-BUFFERED",
      spec: "security.md#sec-streaming-not-buffered",
      sentences: [
        "Output the application has produced in answer to an HTTP/1.1 request must reach the client without waiting for output the application has yet to produce: each part an Enumerable Body yields, each write to a Streaming Body's stream once the application has flushed it, and each call to `rack.early_hints`."
      ],
      lean: [["definition", "RackProof.Rack.gateFacts"], ["definition", "RackProof.Rack.respond"]],
      input: "GET / HTTP/1.1\r\nHost: example.com\r\n\r\n",
      respond: "The application returns a \"gated\" body."
    ),
    Rule.new(
      id: "SEC-REQUEST-STREAMING-NOT-BUFFERED",
      spec: "security.md#sec-request-streaming-not-buffered",
      sentences: [
        "A server must deliver an HTTP/1.1 request to the application without waiting for the entire request body to arrive: the application must be able to read body octets as they arrive and to send an early final response before the client finishes sending the body."
      ],
      lean: [["definition", "RackProof.Rack.inputFacts"], ["definition", "RackProof.Rack.respond"]],
      input: "POST /upload HTTP/1.1\r\nHost: example.com\r\nContent-Length: 10\r\n\r\nfirstsecon",
      respond: 'The application reads rack.input with "gated_read".'
    ),
    Rule.new(
      id: "SEC-RESPONSE-LENGTH-MISMATCH",
      spec: "security.md#sec-response-length-mismatch",
      sentences: [
        "When the content-length the application returns is not the length of the body it returns, the server must not leave the client to misframe what follows on the connection.",
        "It answers with a 5xx of its own, corrects the framing and sends the whole body, sends exactly the declared number of octets of a longer body and nothing beyond them, or sends fewer octets than declared and then closes the connection, leaving the response incomplete."
      ],
      lean: [["definition", "RackProof.Rack.ResponseSpec.lengthMismatch"], ["definition", "RackProof.Rack.lengthMismatched"],
             ["theorem", "RackProof.Rack.lengthMismatched_connect"], ["definition", "RackProof.Rack.respond"]],
      input: "GET / HTTP/1.1\r\nHost: example.com\r\n\r\n",
      respond: "The application declares a content-length of 10 and returns 5 octets."
    ),
    Rule.new(
      id: "SEC-RESPONSE-FIELD-INJECTION",
      spec: "security.md#sec-response-field-injection",
      sentences: [
        "A response field the application returns whose name is not a token, or whose value contains CR, LF or NUL, must not reach the client as given.",
        "The server answers with a 5xx status, leaves the field out, or replaces the offending octets, and never writes a field line that the application's value smuggled in."
      ],
      lean: [["definition", "RackProof.Rack.invalidField"], ["definition", "RackProof.Rack.writable"],
             ["definition", "RackProof.Rack.injectionViolations"], ["theorem", "RackProof.Rack.responseFor_headers_no_invalid"]],
      input: "GET / HTTP/1.1\r\nHost: example.com\r\n\r\n",
      respond: "The application returns a field whose value contains a line break."
    ),
    Rule.new(
      id: "SEC-RESPONSE-STATUS-INVALID",
      spec: "security.md#sec-response-status-invalid",
      sentences: [
        "A status the application returns that is not a three-digit status code of at least 100 must not be written as a status line.",
        "The server answers with a 5xx status instead."
      ],
      lean: [["definition", "RackProof.Rack.ResponseSpec.invalidStatus"], ["definition", "RackProof.Rack.writable"]],
      input: "GET / HTTP/1.1\r\nHost: example.com\r\n\r\n",
      respond: "The application answers with status 99 and no content."
    ),
    Rule.new(
      id: "SEC-CLIENT-ABORT-STOPS-BODY",
      spec: "security.md#sec-client-abort-stops-body",
      sentences: [
        "When the client goes away before a response is complete, the server stops consuming the application's body rather than run it to its end for nobody, and still closes the body and runs the `rack.response_finished` callables."
      ],
      lean: [["definition", "RackProof.Rack.abandon"], ["definition", "RackProof.Rack.bodyFacts"]],
      input: "GET / HTTP/1.1\r\nHost: example.com\r\n\r\n",
      respond: "The application returns a \"endless\" body."
    ),
    Rule.new(
      id: "SEC-CONNECTION-ISOLATION",
      spec: "security.md#sec-connection-isolation",
      sentences: [
        "What a server delivers to the application and writes to a client on one connection is that connection's alone.",
        "While other connections are open, no request, environment value, request body or response octet of one connection may reach the application or the client of another."
      ],
      lean: [["definition", "RackProof.Rack.isolationRule"], ["definition", "RackProof.Rack.judgeConnection"]],
      input: "GET /rpc00x HTTP/1.1\r\nHost: example.com\r\nX-Rack-Proof-Connection: rpc00x\r\n\r\n"
    )
  ].each_with_object({}) { |rule, map| map[rule.id] = rule }.freeze
end

by_sentence = Hash.new { |h, k| h[k] = [] }
SecurityPolicySteps::RULES.each_value do |rule|
  rule.sentences.each { |sentence| by_sentence[sentence] << rule.id }
end

steps(-> { {} }) do
  by_sentence.each do |sentence, ids|
    sensor(SpecRules.escape_cucumber(sentence)) do |_state|
      ids.each { |id| SecurityPolicySteps.verify!(id) }
      nil
    end
  end
end
