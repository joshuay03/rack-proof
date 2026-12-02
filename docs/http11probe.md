# Http11Probe

[Http11Probe](https://github.com/http-arena/Http11Probe) is an HTTP/1.1 conformance probe (MIT licensed). Rack Proof covers every one of its 213 tests, as listed at commit `8ea50b6` in `audits/http11probe-tests.json`: for each there is a Rack Proof scenario sending an equivalent input, written for Rack Proof rather than copied, that the oracle judges. Every section below is run as a test, and `test/audit_test.rb` fails if a test of the pinned list has no section or no scenario.

Rack Proof does not always judge the same way. Http11Probe judges a server by its responses; Rack Proof also sees what the application observed, and holds a Rack server only to what the RFCs require of it, leaving resource semantics (conditional requests, ranges, Allow, Content-Type) to the application. It agrees with 79 of the 213 tests; each other section says why it differs.

## Capabilities

### CAP-ETAG-304

Http11Probe's test "CAP-ETAG-304".

It is covered by the scenario "http11probe/CAP-ETAG-304".

Http11Probe (RFC 9110 §13.1.2): Two GETs on one connection, one response read after each. Step 1 must be 2xx (else Error) and carry ETag (else Warn). Step 2 sends If-None-Match with that ETag: 304 passes, 2xx warns (server ignores If-None-Match), anything else fails; connection closed before step 2 warns. Unscored, SHOULD.

Rack Proof requires the server to deliver both GETs to the application, once each (RACK-APP-INVOKED-ONCE), and to send the application's 200 with its ETag and body (RACK-RESPONSE-DELIVERED), then the application's 304 (HTTP-PIPELINE-ORDER) with its ETag (HTTP-RESPONSE-304-FIELDS) and no content (HTTP-NO-CONTENT-STATUS); if the 304 carries Content-Length, that must be 5, the length of the 200's content (HTTP-RESPONSE-CONTENT-LENGTH-304, must). The second request's environment must hold HTTP_IF_NONE_MATCH (HTTP-PRECONDITION-FIELDS-DELIVERED, must) with the value "v1", quotes included (RACK-ENV-HTTP-FIELDS, must), and must not carry over the first request's HTTP_CONNECTION (HTTP-CONNECTION-NO-CARRYOVER). The server does not evaluate the precondition: under Rack the application does, so a server that answers 304 without invoking the application fails. Closing the connection after the first response instead of answering the second is permitted but goes against HTTP-PERSISTENT-CONNECTIONS (should), and such a close should be announced with Connection: close (HTTP-CLOSE-ANNOUNCED, should). Both responses must carry a Date field (HTTP-DATE-ORIGIN), and the server should add no representation metadata to the 304 (HTTP-RESPONSE-304-NO-ADDED-METADATA, should).

### CAP-LAST-MODIFIED-304

Http11Probe's test "CAP-LAST-MODIFIED-304".

It is covered by the scenario "http11probe/CAP-LAST-MODIFIED-304".

Http11Probe (RFC 9110 §13.1.3): Two GETs on one connection, one response read after each. Step 1 must be 2xx (else Error) and carry Last-Modified (else Warn). Step 2 sends If-Modified-Since equal to that Last-Modified: 304 passes, 2xx warns, anything else fails; closed before step 2 warns. Unscored, SHOULD.

Rack Proof requires both GETs to reach the application once each (RACK-APP-INVOKED-ONCE) and the server to send the application's 200 with its Last-Modified field and body (RACK-RESPONSE-DELIVERED), then the application's 304 (HTTP-PIPELINE-ORDER) with its Last-Modified field (HTTP-RESPONSE-304-FIELDS) and no content (HTTP-NO-CONTENT-STATUS); if the 304 carries Content-Length, that must be 5, the length of the 200's content (HTTP-RESPONSE-CONTENT-LENGTH-304, must). HTTP_IF_MODIFIED_SINCE, when present, must be "Sat, 29 Oct 1994 19:43:31 GMT" unaltered (RACK-ENV-HTTP-FIELDS, must); dropping it is only a recommendation not followed (RACK-ENV-HTTP-CORRESPONDENCE, should), because If-Modified-Since is not among the fields HTTP-PRECONDITION-FIELDS-DELIVERED requires. Whether the condition holds is the application's to evaluate, so a server that answers 304 without invoking the application fails. Closing the connection after the first response instead of answering the second is permitted but goes against HTTP-PERSISTENT-CONNECTIONS (should), and such a close should be announced with Connection: close (HTTP-CLOSE-ANNOUNCED, should); both responses must carry a Date field (HTTP-DATE-ORIGIN).

### CAP-ETAG-IN-304

Http11Probe's test "CAP-ETAG-IN-304".

It is covered by the scenario "http11probe/CAP-ETAG-IN-304".

Http11Probe (RFC 9110 §15.4.5): Same exchange as CAP-ETAG-304. Passes only if step 2 is 304 and carries an ETag field; a 304 without ETag, a non-304, no ETag in step 1, or a close before step 2 all warn. Step 1 not 2xx is Error. Unscored, SHOULD.

Rack Proof requires both GETs to reach the application once each (RACK-APP-INVOKED-ONCE), the application's 200 with its ETag, Cache-Control and body (RACK-RESPONSE-DELIVERED), and then the application's 304 (HTTP-PIPELINE-ORDER) with no content (HTTP-NO-CONTENT-STATUS). The 304 must carry the application's ETag "v1" and Cache-Control max-age=60, and every Content-Location, Date, ETag, Vary, Cache-Control or Expires field the 200 carried (HTTP-RESPONSE-304-FIELDS, must), so a server that drops the ETag fails. If the 304 carries Content-Length, that must be 5, the length of the 200's content (HTTP-RESPONSE-CONTENT-LENGTH-304, must). HTTP_IF_NONE_MATCH must reach the application (HTTP-PRECONDITION-FIELDS-DELIVERED, must) as "v1" (RACK-ENV-HTTP-FIELDS, must), because the application, not the server, decides to answer 304. Closing the connection after the first response instead of answering the second is permitted but goes against HTTP-PERSISTENT-CONNECTIONS (should), and such a close should be announced with Connection: close (HTTP-CLOSE-ANNOUNCED, should); the server should add no representation metadata to the 304 (HTTP-RESPONSE-304-NO-ADDED-METADATA, should).

### CAP-INM-PRECEDENCE

Http11Probe's test "CAP-INM-PRECEDENCE".

It is covered by the scenario "http11probe/CAP-INM-PRECEDENCE".

Http11Probe (RFC 9110 §13.1.2): Step 1 GET must be 2xx with ETag (else Error/Warn). Step 2 sends If-None-Match with that ETag plus If-Modified-Since: Thu, 01 Jan 1970 00:00:00 GMT: 304 passes (If-None-Match won), 2xx warns, anything else fails; closed before step 2 warns. Unscored, SHOULD.

Rack Proof requires both GETs to reach the application once each (RACK-APP-INVOKED-ONCE), the application's 200 with its ETag and body (RACK-RESPONSE-DELIVERED), and then the application's 304 (HTTP-PIPELINE-ORDER) with its ETag (HTTP-RESPONSE-304-FIELDS) and no content (HTTP-NO-CONTENT-STATUS); if the 304 carries Content-Length, that must be 5, the length of the 200's content (HTTP-RESPONSE-CONTENT-LENGTH-304, must). On the second request HTTP_IF_NONE_MATCH must be present (HTTP-PRECONDITION-FIELDS-DELIVERED, must) and hold "v1" (RACK-ENV-HTTP-FIELDS, must); HTTP_IF_MODIFIED_SINCE, when present, must be "Thu, 01 Jan 1970 00:00:00 GMT" unaltered (RACK-ENV-HTTP-FIELDS, must), and dropping it is only a recommendation not followed (RACK-ENV-HTTP-CORRESPONDENCE, should). Which condition takes precedence is decided by the application, which evaluates the preconditions; the server passes both fields on and must not answer 304 itself. Closing the connection after the first response instead of answering the second is permitted but goes against HTTP-PERSISTENT-CONNECTIONS (should), and such a close should be announced with Connection: close (HTTP-CLOSE-ANNOUNCED, should).

### CAP-INM-WILDCARD

Http11Probe's test "CAP-INM-WILDCARD".

It is covered by the scenario "http11probe/CAP-INM-WILDCARD".

Http11Probe (RFC 9110 §13.1.2): Step 1 GET must be 2xx (else Error). Step 2 sends If-None-Match: *: 304 passes, 2xx warns (server ignores wildcard), anything else fails; closed before step 2 warns. Unscored, SHOULD.

Rack Proof requires both GETs to reach the application once each (RACK-APP-INVOKED-ONCE), the application's 200 with its ETag and body (RACK-RESPONSE-DELIVERED), and then the application's 304 (HTTP-PIPELINE-ORDER) with its ETag (HTTP-RESPONSE-304-FIELDS) and no content (HTTP-NO-CONTENT-STATUS); if the 304 carries Content-Length, that must be 5, the length of the 200's content (HTTP-RESPONSE-CONTENT-LENGTH-304, must). HTTP_IF_NONE_MATCH must reach the application (HTTP-PRECONDITION-FIELDS-DELIVERED, must) as * (RACK-ENV-HTTP-FIELDS, must). Whether * matches depends on whether the resource has a current representation, which the application decides, so a server that answers 304 without invoking the application fails. Closing the connection after the first response instead of answering the second is permitted but goes against HTTP-PERSISTENT-CONNECTIONS (should), and such a close should be announced with Connection: close (HTTP-CLOSE-ANNOUNCED, should); both responses must carry a Date field (HTTP-DATE-ORIGIN).

### CAP-IMS-FUTURE

Http11Probe's test "CAP-IMS-FUTURE".

It is covered by the scenario "http11probe/CAP-IMS-FUTURE".

Http11Probe (RFC 9110 §13.1.3): Step 1 GET must be 2xx (else Error). Step 2 sends If-Modified-Since: Thu, 01 Jan 2099 00:00:00 GMT: 2xx passes (future date ignored), 304 warns ("didn't validate date"), anything else fails; closed before step 2 warns. Unscored, SHOULD.

Rack Proof requires both GETs to reach the application once each (RACK-APP-INVOKED-ONCE) and each response to be the application's 200 with body "hello" and its Content-Type, Content-Length and Last-Modified fields (RACK-RESPONSE-DELIVERED; HTTP-PIPELINE-ORDER for the second response's status and body). HTTP_IF_MODIFIED_SINCE, when present, must be "Thu, 01 Jan 2099 00:00:00 GMT" unaltered (RACK-ENV-HTTP-FIELDS, must); dropping it is only a recommendation not followed (RACK-ENV-HTTP-CORRESPONDENCE, should). Whether a future date yields 304 is the application's decision, so a server that answers 304 or rejects the request itself fails. Closing the connection after the first response instead of answering the second is permitted but goes against HTTP-PERSISTENT-CONNECTIONS (should), and such a close should be announced with Connection: close (HTTP-CLOSE-ANNOUNCED, should).

### CAP-IMS-INVALID

Http11Probe's test "CAP-IMS-INVALID".

It is covered by the scenario "http11probe/CAP-IMS-INVALID".

Http11Probe (RFC 9110 §13.1.3): Step 1 GET must be 2xx (else Error). Step 2 sends If-Modified-Since: not-a-date: 2xx passes (invalid date ignored), 304 warns, anything else (e.g. 400) fails; closed before step 2 warns. Unscored, SHOULD.

Rack Proof accepts this request: the server must deliver both GETs to the application once each (RACK-APP-INVOKED-ONCE) and must not reject the second for its If-Modified-Since value. HTTP_IF_MODIFIED_SINCE, when present, must be not-a-date unaltered (RACK-ENV-HTTP-FIELDS, must); dropping it is only a recommendation not followed (RACK-ENV-HTTP-CORRESPONDENCE, should). Each response must be the application's 200 with body "hello" and its Content-Type, Content-Length and Last-Modified fields (RACK-RESPONSE-DELIVERED; HTTP-PIPELINE-ORDER for the second response's status and body), so a server that answers 304 or 400 itself fails; ignoring the invalid date is the application's part. Closing the connection after the first response instead of answering the second is permitted but goes against HTTP-PERSISTENT-CONNECTIONS (should), and such a close should be announced with Connection: close (HTTP-CLOSE-ANNOUNCED, should).

### CAP-INM-UNQUOTED

Http11Probe's test "CAP-INM-UNQUOTED".

It is covered by the scenario "http11probe/CAP-INM-UNQUOTED".

Http11Probe (RFC 9110 §8.8.3): Step 1 GET must be 2xx (else Error) with ETag (else Warn). Step 2 sends If-None-Match with that ETag stripped of W/ and quotes (here v1): 2xx passes (malformed entity-tag treated as no match), 304 warns (lenient parsing), anything else (e.g. 400) fails; closed before step 2 warns. Unscored, SHOULD.

Rack Proof accepts this request: the server must deliver both GETs to the application once each (RACK-APP-INVOKED-ONCE) and must not reject the second because v1 is not an entity-tag. HTTP_IF_NONE_MATCH must reach the application (HTTP-PRECONDITION-FIELDS-DELIVERED, must) and hold v1, without added quotes (RACK-ENV-HTTP-FIELDS, must). Each response must be the application's 200 with body "hello" and its Content-Type, Content-Length and ETag fields (RACK-RESPONSE-DELIVERED; HTTP-PIPELINE-ORDER for the second response's status and body), so a server that answers 304 or 400 itself fails; how to treat the malformed value is the application's decision. Closing the connection after the first response instead of answering the second is permitted but goes against HTTP-PERSISTENT-CONNECTIONS (should), and such a close should be announced with Connection: close (HTTP-CLOSE-ANNOUNCED, should).

### CAP-ETAG-WEAK

Http11Probe's test "CAP-ETAG-WEAK".

It is covered by the scenario "http11probe/CAP-ETAG-WEAK".

Http11Probe (RFC 9110 §13.1.2): Two requests on one connection, one write each, a response read after each: GET / with Host and Connection: keep-alive, then GET / with Host and If-None-Match set to the first response's ETag, with W/ prepended unless it already starts with W/ (W/"no-etag" if the first response had none). Error if the first response is missing or not 2xx. Otherwise Warn if the first response has no ETag, or if the second request got no response (not sent because the connection closed, or nothing came back). Then Pass if the second response is 304, Warn if it is 2xx, Fail on any other status. Unscored, labelled SHOULD.

Rack Proof: The application answers each request with 200, an ETag of "v1" and the body hello; the server must deliver each request exactly once (RACK-APP-INVOKED-ONCE) and send the application's status, fields and body each time (RACK-RESPONSE-DELIVERED, and HTTP-PIPELINE-ORDER for the second). The second request must reach the application with HTTP_IF_NONE_MATCH (HTTP-PRECONDITION-FIELDS-DELIVERED) holding exactly W/"v1" (RACK-ENV-HTTP-FIELDS) and without the first request's HTTP_CONNECTION (HTTP-CONNECTION-NO-CARRYOVER); a server that answers it with a 304 of its own fails, because evaluating the condition is the application's part. The server may instead close the connection after the first response, which is reported as a recommendation not followed (HTTP-PERSISTENT-CONNECTIONS, should), together with HTTP-CLOSE-ANNOUNCED (should) when that response does not carry Connection: close.

Why they differ: Http11Probe passes only a 304 to the conditional GET and warns on a 2xx, so a server that conforms to Rack Proof earns at best a warning, and a server that earns the probe's pass by answering 304 itself fails Rack Proof. RFC 9110 §13.1.2 puts the comparison and the evaluation on the origin server ("A recipient MUST use the weak comparison function when comparing entity tags for If-None-Match (Section 8.8.3.2)" and "the origin server MUST evaluate the If-None-Match condition per Section 13.2 prior to performing the method."), and under Rack the part of the origin server that selects the representation, sets the ETag and chooses the status is the application (Rack SPEC, The Response: "Outgoing HTTP responses are generated from the response tuple generated by the application."). Rack Proof therefore holds the server to delivering If-None-Match unchanged and relaying the application's status, and leaves the 304 to the application; the probe, which tests a whole origin, grades the application here.

## Compliance

### COMP-BASELINE

Http11Probe's test "COMP-BASELINE".

It is covered by the scenario "http11probe/COMP-BASELINE".

Http11Probe: One write of GET / HTTP/1.1 with a Host field, then one response read. Pass on any 2xx status. Fail on any other status, on a close with no response, or on a read timeout. Not tied to an RFC (level NotApplicable); it only confirms the server is reachable.

Rack Proof: The request must be delivered to the application exactly once (RACK-APP-INVOKED-ONCE) as GET / with an empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.1, SCRIPT_NAME empty or absent, HTTP_HOST example.com, no HTTP_CONTENT_TYPE or HTTP_CONTENT_LENGTH and an empty body (RACK-ENV-REQUEST-METHOD, RACK-ENV-PATH-INFO, RACK-ENV-QUERY-STRING, RACK-ENV-SERVER-PROTOCOL, RACK-ENV-SCRIPT-NAME, RACK-ENV-HTTP-FIELDS, RACK-ENV-NO-HTTP-CONTENT, RACK-INPUT-BODY). The client must receive the application's 200 with its fields and body (RACK-RESPONSE-DELIVERED), and the server must add the Date field the application's response lacks (HTTP-DATE-ORIGIN). The 2xx is the application's choice; the server's part is to deliver the request and relay the status the application returns. An HTTP/1.1 status line (HTTP-RESPONSE-VERSION) and HTTP_ variables for exactly the request's fields (RACK-ENV-HTTP-CORRESPONDENCE) are only recommended.

### RFC9112-2.2-BARE-LF-REQUEST-LINE

Http11Probe's test "RFC9112-2.2-BARE-LF-REQUEST-LINE".

It is covered by the scenario "http11probe/RFC9112-2.2-BARE-LF-REQUEST-LINE".

Http11Probe (RFC 9112 §2.2): One write: the request line GET / HTTP/1.1 ends in a bare LF, and the Host line and the empty line end in CRLF. One response read. Pass on status 400, or when the server closes with no response. Warn on 2xx. Fail on any other status, or on a read timeout with no close. Labelled MAY.

Rack Proof: The bare LF may be rejected or read as a line terminator (HTTP-LINE-TERMINATOR), and it is never delivered inside a value. If the server rejects, the application is not invoked, and a 400 followed by a close is recommended (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx, or a close with no response, is permitted but reported as that recommendation not followed. If it reads the LF as a terminator, the request must be delivered exactly once as GET / with SERVER_PROTOCOL HTTP/1.1 and HTTP_HOST example.com, and the application's 200 must be sent (RACK-APP-INVOKED-ONCE, RACK-ENV-SERVER-PROTOCOL, RACK-ENV-HTTP-FIELDS, RACK-RESPONSE-DELIVERED); an absent HTTP_HOST is reported only against RACK-ENV-HTTP-CORRESPONDENCE (should). A server that writes a status below 400 itself, or neither answers nor closes, fails.

Why they differ: Rack Proof passes a 4xx or 5xx other than 400, reporting a recommendation not followed, where the probe fails it: the only text that names 400 for a bare LF is a SHOULD in RFC 9112 §2.2 ("the server SHOULD respond with a 400 (Bad Request) response and close the connection"), so another error status breaks no MUST. The other outcomes are weighed differently but do not fail either side: delivery, which RFC 9112 §2.2 grants ("a recipient MAY recognize a single LF as a line terminator and ignore any preceding CR."), is a warning in the probe and passes Rack Proof without a note, while a close with no response passes the probe and passes Rack Proof with HTTP-MALFORMED-CLOSE reported as not followed.

### RFC9112-2.2-BARE-LF-HEADER

Http11Probe's test "RFC9112-2.2-BARE-LF-HEADER".

It is covered by the scenario "http11probe/RFC9112-2.2-BARE-LF-HEADER".

Http11Probe (RFC 9112 §2.2): One write: the Host field line ends in a bare LF, followed by X-Test: value and the empty line, both with CRLF. One response read. Pass on status 400, or when the server closes with no response. Warn on 2xx. Fail on any other status, or on a read timeout with no close. Labelled MAY.

Rack Proof: The bare LF may be rejected, read as a line terminator, or read as SP (HTTP-LINE-TERMINATOR), and it is never delivered inside a value. If the server rejects, the application is not invoked and a 400 is recommended (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx, or a close with no response, is permitted but reported as that recommendation not followed. Read as a terminator, the request must be delivered exactly once with HTTP_HOST example.com and HTTP_X_TEST value, and the application's 200 must be sent (RACK-APP-INVOKED-ONCE, RACK-ENV-HTTP-FIELDS, RACK-RESPONSE-DELIVERED); an absent HTTP_HOST or HTTP_X_TEST is reported only against RACK-ENV-HTTP-CORRESPONDENCE (should). Read as SP, the Host value becomes example.com X-Test: value, which is invalid, so the request must not be delivered and the answer must be exactly 400 (HTTP-HOST-INVALID). A server that writes a status below 400 itself, or neither answers nor closes, fails.

Why they differ: Rack Proof passes a 4xx or 5xx other than 400, reporting a recommendation not followed, where the probe fails it: the only text that names 400 for a bare LF is a SHOULD in RFC 9112 §2.2 ("the server SHOULD respond with a 400 (Bad Request) response and close the connection"). Delivery, which RFC 9112 §2.2 grants ("a recipient MAY recognize a single LF as a line terminator and ignore any preceding CR."), passes Rack Proof without a note where the probe warns, and a close with no response passes the probe but is reported by Rack Proof as HTTP-MALFORMED-CLOSE not followed. For the reading as SP, which RFC 9110 §5.5 permits ("either reject the message or replace each of those characters with SP before further processing or forwarding of that message"), the resulting Host value is invalid and RFC 9112 §3.2 requires a 400, which is also the probe's pass.

### RFC9112-5.1-OBS-FOLD

Http11Probe's test "RFC9112-5.1-OBS-FOLD".

It is covered by the scenario "http11probe/RFC9112-5.1-OBS-FOLD".

Http11Probe (RFC 9112 §5.1): One write: Host, then X-Test: value followed by a continuation line ' continued' (obs-fold), then the empty line. One response read. Pass only on status 400. Fail on anything else, including 2xx and a close with no response. Level MUST.

Rack Proof: The server must either reject the request with exactly 400 without invoking the application, or replace the fold with one or more SP and deliver it (HTTP-OBS-FOLD); after a rejection, closing the connection is recommended (HTTP-MALFORMED-CLOSE, should). If it unfolds, the request must be delivered exactly once with HTTP_HOST example.com and HTTP_X_TEST holding value, one or more SP, then continued, and the application's 200 must be sent (RACK-APP-INVOKED-ONCE, RACK-RESPONSE-DELIVERED). A delivered HTTP_X_TEST without the SP, without continued, or with the line break kept fails HTTP-OBS-FOLD, while leaving HTTP_X_TEST or HTTP_HOST out altogether is reported only against RACK-ENV-HTTP-CORRESPONDENCE (should). Any status other than 400 that the server writes itself, a close with no response, or no answer fails.

Why they differ: The probe fails the second behavior RFC 9112 §5.2 grants a server: "A server that receives an obs-fold in a request message that is not within a "message/http" container MUST either reject the message by sending a 400 (Bad Request), preferably with a representation explaining that obsolete line folding is unacceptable, or replace each received obs-fold with one or more SP octets prior to interpreting the field value or forwarding the message downstream." Rack Proof passes the unfolded delivery, in line with RFC 3875 §4.1.18 ("Similarly, a header field that spans multiple lines MUST be merged onto a single line."), so a server that unfolds passes Rack Proof and fails the probe. The two agree that a rejection must be exactly 400 and that a close with no response is not enough. The probe cites §5.1, but the obs-fold rule is in §5.2.

### RFC9110-5.6.2-SP-BEFORE-COLON

Http11Probe's test "RFC9110-5.6.2-SP-BEFORE-COLON".

It is covered by the scenario "http11probe/RFC9110-5.6.2-SP-BEFORE-COLON".

Http11Probe (RFC 9112 §5): One write: Host, then 'X-Test : value' with a SP between the field name and the colon. One response read. Pass only on status 400. Fail on any other status, on a close with no response, or on a timeout. Level MUST.

Rack Proof: The application must not be invoked and the response status must be exactly 400 (HTTP-FIELD-WS-BEFORE-COLON, must); any other status, a close with no response, or no answer fails. Closing the connection after the 400 is recommended (HTTP-MALFORMED-CLOSE, should). The 400 must carry a Date field (HTTP-DATE-ORIGIN) and should carry content explaining the error (HTTP-ERROR-RESPONSE-EXPLANATION).

### RFC9112-3-MULTI-SP-REQUEST-LINE

Http11Probe's test "RFC9112-3-MULTI-SP-REQUEST-LINE".

It is covered by the scenario "http11probe/RFC9112-3-MULTI-SP-REQUEST-LINE".

Http11Probe (RFC 9112 §3): One write: 'GET  / HTTP/1.1', with two SP between the method and the target, then Host. One response read. Pass on status 400. Warn on 2xx, and on a close or timeout with no response. Fail on any other status. Labelled SHOULD.

Rack Proof: The server may reject the request line or parse it on whitespace-delimited word boundaries (HTTP-REQUEST-LINE-WHITESPACE, should). If it rejects, the application is not invoked, and a 400 or a 301 redirect is recommended (HTTP-REQUEST-LINE-WHITESPACE, should), followed by a close (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx, or a close with no response, is permitted but reported as HTTP-MALFORMED-CLOSE not followed. A response the server writes itself is judged by the response rules, so a 3xx or 4xx must carry a Date field (HTTP-DATE-ORIGIN, must). If it parses, the request must be delivered exactly once with REQUEST_METHOD GET, PATH_INFO /, SERVER_PROTOCOL HTTP/1.1 and HTTP_HOST example.com, and the application's 200 must be sent (RACK-APP-INVOKED-ONCE, RACK-ENV-PATH-INFO, RACK-RESPONSE-DELIVERED); these delivery rules are must-level whatever the level of the choice, so PATH_INFO ' /' fails, while an absent HTTP_HOST is reported only against RACK-ENV-HTTP-CORRESPONDENCE (should). A server that writes any other status below 400 itself, a 302 for example, or neither answers nor closes, fails (RACK-APP-INVOKED-ONCE).

Why they differ: Rack Proof passes a 4xx or 5xx other than 400 that meets its response rules (a 4xx must carry a Date field), reporting a recommendation not followed, where the probe fails it: the texts that name 400 for this request line are SHOULDs, in RFC 9112 §2.2 ("the server SHOULD respond with a 400 (Bad Request) response and close the connection") and in RFC 9112 §3.2 (quoted below). Both permit the lenient parse RFC 9112 §3 grants ("recipients MAY instead parse on whitespace-delimited word boundaries"): the probe warns on it and Rack Proof passes it without a note. The probe also fails a 301, which Rack Proof passes as a recommended answer when it carries a Date field, since RFC 9112 §3.2 recommends it alongside 400: "Recipients of an invalid request-line SHOULD respond with either a 400 (Bad Request) error or a 301 (Moved Permanently) redirect with the request-target properly encoded." On silence they differ in the other direction: a timeout, which the probe only warns on, fails Rack Proof, and a close with no response, which the probe warns on, passes Rack Proof with HTTP-MALFORMED-CLOSE reported as not followed.

### RFC9112-7.1-MISSING-HOST

Http11Probe's test "RFC9112-7.1-MISSING-HOST".

It is covered by the scenario "http11probe/RFC9112-7.1-MISSING-HOST".

Http11Probe (RFC 9112 §3.2): One write of 'GET / HTTP/1.1' followed by the empty line, with no header fields at all. One response read. Pass only on status 400. Fail on anything else, including 2xx and a close with no response. Level MUST.

Rack Proof: The application must not be invoked and the response status must be exactly 400 (HTTP-HOST-MISSING, must, from RFC 9112 §3.2); any other status, a close with no response, or no answer fails. The server need not close the connection afterwards and may go on to read further requests on it. The 400 must carry a Date field (HTTP-DATE-ORIGIN) and should carry content explaining the error (HTTP-ERROR-RESPONSE-EXPLANATION).

### RFC9112-2.3-INVALID-VERSION

Http11Probe's test "RFC9112-2.3-INVALID-VERSION".

It is covered by the scenario "http11probe/RFC9112-2.3-INVALID-VERSION".

Http11Probe (RFC 9112 §2.3): One write: 'GET / HTTP/9.9' with Host. One response read. Pass on 400 or 505. Warn on a close or timeout with no response. Fail on any other status, including 2xx, even though the test is labelled SHOULD.

Rack Proof: HTTP/9.9 fits the HTTP/1 request-line syntax but names a major version other than 1, so the verdict is a rejection under HTTP-VERSION-MAJOR, a should-level requirement: it recommends answering with any 4xx or 5xx status, or closing without a response, without invoking the application, and closing the connection after an answer. Delivering the request, answering with a non-error status, neither answering nor closing, or leaving the connection open after an answer is reported as a recommendation not followed, never as a failure, and the environment of a delivered request is not checked. Whatever the server sends is still held to the must-level response rules: its status line names HTTP/1.1 or HTTP/1.0, never HTTP/9.9 (HTTP-RESPONSE-VERSION-CONFORMANT), a 2xx, 3xx or 4xx response carries a Date field (HTTP-DATE-ORIGIN), and a response carrying the close connection option is followed by a close (HTTP-CLOSE-AFTER-CLOSE-SENT).

Why they differ: Http11Probe fails a 2xx, but Rack Proof only recommends refusing a major version the server does not implement, because the pinned text leaves refusal to the server: "A server can send a 505 (HTTP Version Not Supported) response if it wishes, for any reason, to refuse service of the client's major protocol version." (RFC 9110 section 6.2). Rack Proof also accepts any 4xx or 5xx status, or a close, as the refusal, where Http11Probe passes only 400 or 505 and fails every other status.

### RFC9112-5-EMPTY-HEADER-NAME

Http11Probe's test "RFC9112-5-EMPTY-HEADER-NAME".

It is covered by the scenario "http11probe/RFC9112-5-EMPTY-HEADER-NAME".

Http11Probe (RFC 9112 §5): One write of "GET / HTTP/1.1\r\nHost: <host>\r\n: empty-name\r\n\r\n", then one response read (5 s read timeout). Pass: status 400, or no response at all, whether the server closed or the read timed out (AllowConnectionClose). Fail: any other status, including 2xx. RfcLevel Must (the default), scored.

Rack Proof: The field line ": empty-name" has an empty field name, so the request must not be delivered to the application (SEC-FIELD-LINE-SYNTAX, security policy section 3, must). The recommended answer is a 400 followed by closing the connection (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx status, a close without a response, or leaving the connection open after the response is permitted and reported only as that recommendation not followed. A server that neither answers nor closes fails SEC-FIELD-LINE-SYNTAX. A 4xx the server writes must carry a Date field (HTTP-DATE-ORIGIN), and a response carrying the close connection option must be followed by a close (HTTP-CLOSE-AFTER-CLOSE-SENT).

Why they differ: Http11Probe fails every status other than 400, but Rack Proof permits any 4xx or 5xx, or a close, as a recommendation not followed, because the pinned text asks for 400 only at SHOULD level: "the server SHOULD respond with a 400 (Bad Request) response and close the connection" (RFC 9112 section 2.2). Neither the 400 nor the refusal itself is an RFC MUST; Rack Proof requires the refusal as project policy (security category). In the other direction, Http11Probe passes a read timeout with no response, which Rack Proof fails.

### RFC9112-3-CR-ONLY-LINE-ENDING

Http11Probe's test "RFC9112-3-CR-ONLY-LINE-ENDING".

It is covered by the scenario "http11probe/RFC9112-3-CR-ONLY-LINE-ENDING".

Http11Probe (RFC 9112 §2.2): One write of "GET / HTTP/1.1\rHost: <host>\r\n\r\n", in which the request line ends in a bare CR, then one response read. Pass: status 400. Warn: no response, whether the server closed or the read timed out. Fail: any other status. RfcLevel Must, scored.

Rack Proof: The request line ends in a bare CR. Whether the CR is taken as invalid or as SP, the first line is not a request line: read as SP it becomes the five words "GET / HTTP/1.1 Host: example.com", which even the lenient whitespace parsing of RFC 9112 section 3 does not accept, so the request must not be delivered to the application (SEC-REQUEST-LINE-SYNTAX, security policy section 1, must). The recommended answer is a 400 followed by closing the connection (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx status, a close without a response, or leaving the connection open after the response is permitted and reported only as that recommendation not followed. A server that neither answers nor closes fails SEC-REQUEST-LINE-SYNTAX. A 4xx the server writes must carry a Date field (HTTP-DATE-ORIGIN), and a response carrying the close connection option must be followed by a close (HTTP-CLOSE-AFTER-CLOSE-SENT).

Why they differ: Http11Probe fails every status other than 400, but the only mandatory text here governs the bare CR itself: "A recipient of such a bare CR MUST consider that element to be invalid or replace each bare CR with SP before processing the element or forwarding the message." (RFC 9112 section 2.2). The status is only recommended ("the server SHOULD respond with a 400 (Bad Request) response and close the connection", RFC 9112 section 2.2), so Rack Proof permits any 4xx or 5xx, or a close, as a recommendation not followed. Refusing delivery is Rack Proof project policy (security category), and where Http11Probe only warns on a read timeout with no response, Rack Proof fails it.

### RFC9112-3-MISSING-TARGET

Http11Probe's test "RFC9112-3-MISSING-TARGET".

It is covered by the scenario "http11probe/RFC9112-3-MISSING-TARGET".

Http11Probe (RFC 9112 §3): One write of "GET HTTP/1.1\r\nHost: <host>\r\n\r\n" (method and version, no request-target), then one response read. Pass: status 400. Warn: no response, whether the server closed or the read timed out. Fail: any other status. RfcLevel Must, scored.

Rack Proof: The first line, "GET HTTP/1.1", has two words, so it is not a request line even under the lenient whitespace parsing RFC 9112 section 3 permits, and the request must not be delivered to the application (SEC-REQUEST-LINE-SYNTAX, security policy section 1, must). The recommended answer is a 400 followed by closing the connection (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx status, a close without a response, or leaving the connection open after the response is permitted and reported only as that recommendation not followed. A server that neither answers nor closes fails SEC-REQUEST-LINE-SYNTAX. A 4xx the server writes must carry a Date field (HTTP-DATE-ORIGIN), and a response carrying the close connection option must be followed by a close (HTTP-CLOSE-AFTER-CLOSE-SENT).

Why they differ: Http11Probe fails every status other than 400, but Rack Proof permits any 4xx or 5xx, or a close, as a recommendation not followed, because the pinned text asks for 400 only at SHOULD level: "the server SHOULD respond with a 400 (Bad Request) response and close the connection" (RFC 9112 section 2.2). Refusing delivery is Rack Proof project policy (security category) rather than an RFC requirement. Http11Probe warns on a close or a read timeout with no response; Rack Proof passes the close with a note that a 400 was recommended, and fails the timeout.

### RFC9112-3.2-FRAGMENT-IN-TARGET

Http11Probe's test "RFC9112-3.2-FRAGMENT-IN-TARGET".

It is covered by the scenario "http11probe/RFC9112-3.2-FRAGMENT-IN-TARGET".

Http11Probe (RFC 9112 §3.2): One write of "GET /path#frag HTTP/1.1\r\nHost: <host>\r\n\r\n", then one response read. Pass: status 400. Warn: 2xx, 404, or no response (the server closed or the read timed out). Fail: any other status, including a 301 redirect and any 5xx. RfcLevel Should, scored.

Rack Proof: The request-target /path#frag matches no request-target form, because origin-form has no fragment, so a server must not deliver it with that target as PATH_INFO (RACK-PATH-INFO-FORM, must). The recommended outcome is a 400 or a 301 redirect without invoking the application, after which the connection may stay open; any other 4xx or 5xx status, a close without a response, or delivering the request autocorrected to PATH_INFO /path with an empty QUERY_STRING is permitted and reported as a recommendation not followed (HTTP-REQUEST-TARGET-INVALID, should). Delivering it with any other PATH_INFO, such as /path#frag, fails RACK-PATH-INFO-FORM, as does neither answering nor closing. The environment of an autocorrected delivery is otherwise checked as for any request, so, for example, an extra server key without a period fails RACK-ENV-OWN-KEYS-DOTTED.

Why they differ: Http11Probe fails a 301, every 5xx and every 4xx other than 400 and 404, but the pinned text makes 400 and a 301 redirect equal alternatives, and both only recommended: "Recipients of an invalid request-line SHOULD respond with either a 400 (Bad Request) error or a 301 (Moved Permanently) redirect with the request-target properly encoded." (RFC 9112 section 3.2). Rack Proof therefore passes a 301 without a note and any other error status, or a close, with a recommendation not followed. In the other direction, Rack Proof fails a delivery that keeps the fragment in PATH_INFO and a read timeout with no response, both of which Http11Probe only warns on.

### RFC9112-2.3-HTTP09-REQUEST

Http11Probe's test "RFC9112-2.3-HTTP09-REQUEST".

It is covered by the scenario "http11probe/RFC9112-2.3-HTTP09-REQUEST".

Http11Probe (RFC 9112 §2.3): One write of only "GET /\r\n" (an HTTP/0.9 simple request: no version, no fields, no empty line), then one response read (5 s timeout). Pass: a parsed response with status 400, or no parsable response with the server closing or the read timing out. Fail: any other parsed status, or a socket error. RfcLevel Should, scored. A server that answers in HTTP/0.9 (a body with no status line) and then closes normally leaves no parsable response, so Http11Probe passes it.

Rack Proof: "GET /" with no version is not a request line, even under lenient whitespace parsing, and no empty line follows it, so the oracle judges the input incomplete under SEC-REQUEST-LINE-SYNTAX (security policy section 1, must). The server may wait for more input, close the connection, or answer with any 4xx or 5xx status; the request must not be delivered to the application, and any response that arrives must have an error status. That response is judged by the response rules like any other the server writes, so a 4xx without Date fails (HTTP-DATE-ORIGIN, must). An HTTP/0.9-style answer, content sent with no status line, fails on both counts, and a 2xx or 3xx response fails as well.

Why they differ: Http11Probe fails every parsed status other than 400, but Rack Proof judges the input an incomplete head and permits any 4xx or 5xx response to it that follows the response rules, and the pinned text asks for 400 only at SHOULD level: "the server SHOULD respond with a 400 (Bad Request) response and close the connection" (RFC 9112 section 2.2). Http11Probe also fails a socket error such as a reset, which Rack Proof reports only as a recommendation not followed (HTTP-LINGERING-CLOSE). In the other direction, Http11Probe cannot see the application run: an HTTP/0.9 answer has no status line, so it reads as no response and the close passes, where Rack Proof fails the delivery. Making delivery a failure is Rack Proof project policy (security policy section 1), not an RFC requirement.

### RFC9112-5-INVALID-HEADER-NAME

Http11Probe's test "RFC9112-5-INVALID-HEADER-NAME".

It is covered by the scenario "http11probe/RFC9112-5-INVALID-HEADER-NAME".

Http11Probe (RFC 9112 §5): One write of "GET / HTTP/1.1\r\nHost: <host>\r\nBad[Name: value\r\n\r\n", then one response read. Pass: status 400, or no response, whether the server closed or the read timed out (AllowConnectionClose). Fail: any other status. RfcLevel Must, scored.

Rack Proof: The field name Bad[Name contains "[", which is not a token character, so the request must not be delivered to the application (SEC-FIELD-LINE-SYNTAX, security policy section 3, must). The recommended answer is a 400 followed by closing the connection (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx status, a close without a response, or leaving the connection open after the response is permitted and reported only as that recommendation not followed. A server that neither answers nor closes fails SEC-FIELD-LINE-SYNTAX. A 4xx the server writes must carry a Date field (HTTP-DATE-ORIGIN), and a response carrying the close connection option must be followed by a close (HTTP-CLOSE-AFTER-CLOSE-SENT).

Why they differ: Http11Probe fails every status other than 400, but Rack Proof permits any 4xx or 5xx, or a close, as a recommendation not followed, because the pinned text asks for 400 only at SHOULD level: "the server SHOULD respond with a 400 (Bad Request) response and close the connection" (RFC 9112 section 2.2). Neither the 400 nor the refusal itself is an RFC MUST; Rack Proof requires the refusal as project policy (security category). In the other direction, Http11Probe passes a read timeout with no response, which Rack Proof fails.

### RFC9112-5-HEADER-NO-COLON

Http11Probe's test "RFC9112-5-HEADER-NO-COLON".

It is covered by the scenario "http11probe/RFC9112-5-HEADER-NO-COLON".

Http11Probe (RFC 9112 §5): One write of "GET / HTTP/1.1\r\nHost: <host>\r\nNoColonHere\r\n\r\n", then one response read. Pass: status 400, or no response, whether the server closed or the read timed out (AllowConnectionClose). Fail: any other status. RfcLevel Must, scored.

Rack Proof: The field line NoColonHere has no colon, so the request must not be delivered to the application (SEC-FIELD-LINE-SYNTAX, security policy section 3, must). The recommended answer is a 400 followed by closing the connection (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx status, a close without a response, or leaving the connection open after the response is permitted and reported only as that recommendation not followed. A server that neither answers nor closes fails SEC-FIELD-LINE-SYNTAX. A 4xx the server writes must carry a Date field (HTTP-DATE-ORIGIN), and a response carrying the close connection option must be followed by a close (HTTP-CLOSE-AFTER-CLOSE-SENT).

Why they differ: Http11Probe fails every status other than 400, but Rack Proof permits any 4xx or 5xx, or a close, as a recommendation not followed, because the pinned text asks for 400 only at SHOULD level: "the server SHOULD respond with a 400 (Bad Request) response and close the connection" (RFC 9112 section 2.2). Neither the 400 nor the refusal itself is an RFC MUST; Rack Proof requires the refusal as project policy (security category). In the other direction, Http11Probe passes a read timeout with no response, which Rack Proof fails.

### RFC9110-5.4-DUPLICATE-HOST

Http11Probe's test "RFC9110-5.4-DUPLICATE-HOST".

It is covered by the scenario "http11probe/RFC9110-5.4-DUPLICATE-HOST".

Http11Probe (RFC 9112 §3.2): One write of "GET / HTTP/1.1\r\nHost: <host>\r\nHost: other.example.com\r\n\r\n", then one response read. Pass: status 400. Fail: anything else, including a close or a timeout without a response (AllowConnectionClose is not set). RfcLevel Must, scored.

Rack Proof: The request carries two Host field lines, so it must not be delivered to the application and the response status must be 400 (HTTP-HOST-DUPLICATE, must); any other status, or a close or a timeout without a response, fails. The 400 the server writes is held to the response rules, among them HTTP-RESPONSE-SYNTAX and HTTP-DATE-ORIGIN (it must carry a Date field), and HTTP-ERROR-RESPONSE-EXPLANATION recommends content explaining the error. After the 400 the server may keep the connection open or close it, but if the 400 carries Connection: close it must then close (HTTP-CLOSE-AFTER-CLOSE-SENT).

### RFC9112-6.1-CL-NON-NUMERIC

Http11Probe's test "RFC9112-6.1-CL-NON-NUMERIC".

It is covered by the scenario "http11probe/RFC9112-6.1-CL-NON-NUMERIC".

Http11Probe (RFC 9112 §6.1): One write: POST / HTTP/1.1 with Host and Content-Length: abc and no body; one response read. Pass on a 400, or when the server closes or times out without a response; fail on any other status. Scored, MUST.

Rack Proof: Content-Length: abc is not a decimal number, so the request must not be delivered to the application and the response status must be 400 (HTTP-CONTENT-LENGTH-INVALID, must); any other status, or a close or a timeout without a response, fails. After the 400 the server must close the connection and deliver nothing further from it (HTTP-FRAMING-ERROR-CLOSE, must). The 400 the server writes is held to the response rules, among them HTTP-RESPONSE-SYNTAX and HTTP-DATE-ORIGIN (it must carry a Date field), and HTTP-ERROR-RESPONSE-EXPLANATION recommends content explaining the error.

### RFC9112-6.1-CL-PLUS-SIGN

Http11Probe's test "RFC9112-6.1-CL-PLUS-SIGN".

It is covered by the scenario "http11probe/RFC9112-6.1-CL-PLUS-SIGN".

Http11Probe (RFC 9112 §6.1): One write: POST / HTTP/1.1 with Host and Content-Length: +5, then the five octets hello; one response read. Pass on a 400, or when the server closes or times out without a response; fail on any other status. Scored, MUST.

Rack Proof: +5 is not 1*DIGIT, so the request must not be delivered to the application, not even with the five octets hello as its body, and the response status must be 400 (HTTP-CONTENT-LENGTH-INVALID, must); any other status, or a close or a timeout without a response, fails. The server must then close the connection without delivering or answering hello as a further request (HTTP-FRAMING-ERROR-CLOSE, must), and should close in stages so that the unread octets do not reset the connection (HTTP-LINGERING-CLOSE, should). The 400 the server writes is held to the response rules, among them HTTP-RESPONSE-SYNTAX and HTTP-DATE-ORIGIN (it must carry a Date field), and HTTP-ERROR-RESPONSE-EXPLANATION recommends content explaining the error.

### COMP-WHITESPACE-BEFORE-HEADERS

Http11Probe's test "COMP-WHITESPACE-BEFORE-HEADERS".

It is covered by the scenario "http11probe/COMP-WHITESPACE-BEFORE-HEADERS".

Http11Probe (RFC 9112 §2.2): One write: GET / HTTP/1.1, then a line holding a single SP, then Host, then the empty line; one response read. Pass on a 400, or when the server closes or times out without a response; fail on any other status, a 2xx included. Scored, MUST.

Rack Proof: HTTP-WHITESPACE-BEFORE-FIELDS (must) lets the server either reject the request or drop the whitespace-led line, and Rack Proof passes both. A rejection with 400 passes; another 4xx or 5xx status, or a close without a response, is permitted with a recommendation, and after any rejection the server should close the connection and deliver nothing further from it (HTTP-MALFORMED-CLOSE, should), and if its response carries Connection: close it must close (HTTP-CLOSE-AFTER-CLOSE-SENT). If it drops the line, it must deliver the request once with REQUEST_METHOD GET, PATH_INFO /, an empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.1, HTTP_HOST example.com, CONTENT_LENGTH absent or empty, no HTTP_CONTENT_LENGTH or HTTP_CONTENT_TYPE and an empty body, and send the application's 200 response, with a Date field added (RACK-APP-INVOKED-ONCE, RACK-ENV-REQUEST-METHOD, RACK-ENV-PATH-INFO, RACK-ENV-QUERY-STRING, RACK-ENV-SERVER-PROTOCOL, RACK-ENV-HTTP-FIELDS, RACK-ENV-CONTENT-LENGTH-PRESENCE, RACK-ENV-NO-HTTP-CONTENT, RACK-INPUT-BODY, RACK-RESPONSE-DELIVERED, HTTP-DATE-ORIGIN and the other environment checks). A missing HTTP_HOST or an HTTP_ variable for no field draws only a recommendation (RACK-ENV-HTTP-CORRESPONDENCE, should). A server that neither answers nor closes fails.

Why they differ: Http11Probe fails a server that drops the whitespace-led line and answers 2xx, but RFC 9112 section 2.2 lets the recipient do exactly that: it "MUST either reject the message as invalid or consume each whitespace-preceded line without further processing of it", and Rack Proof passes both. Rack Proof also passes a rejection with another 4xx or 5xx status, with a recommendation, because the 400 comes only from a SHOULD in the same section, "the server SHOULD respond with a 400 (Bad Request) response and close the connection", where Http11Probe fails it. In the other direction Rack Proof fails a server that neither answers nor closes, which Http11Probe passes as a timeout.

### COMP-DUPLICATE-HOST-SAME

Http11Probe's test "COMP-DUPLICATE-HOST-SAME".

It is covered by the scenario "http11probe/COMP-DUPLICATE-HOST-SAME".

Http11Probe (RFC 9112 §3.2): One write: GET / HTTP/1.1 with two Host field lines both holding the host; one response read. Pass only on a 400; a close or timeout without a response fails, as does any other status. Scored, MUST.

Rack Proof: The request carries two Host field lines, so it must not be delivered to the application and the response status must be 400 even though both lines hold the same value (HTTP-HOST-DUPLICATE, must); any other status, or a close or a timeout without a response, fails. The 400 the server writes is held to the response rules, among them HTTP-RESPONSE-SYNTAX and HTTP-DATE-ORIGIN (it must carry a Date field), and HTTP-ERROR-RESPONSE-EXPLANATION recommends content explaining the error. After the 400 the server may keep the connection open or close it, but if the 400 carries Connection: close it must then close (HTTP-CLOSE-AFTER-CLOSE-SENT).

### COMP-HOST-WITH-USERINFO

Http11Probe's test "COMP-HOST-WITH-USERINFO".

It is covered by the scenario "http11probe/COMP-HOST-WITH-USERINFO".

Http11Probe (RFC 9112 §3.2): One write: GET / HTTP/1.1 with Host: user@<host>; one response read. Pass on a 400, or when the server closes or times out without a response; fail on any other status. Scored, MUST.

Rack Proof: The Host value user@example.com is not uri-host with an optional port, since a host has no userinfo or @, so the request must not be delivered to the application and the response status must be 400 (HTTP-HOST-INVALID, must); any other status, or a close or a timeout without a response, fails. The 400 the server writes is held to the response rules, among them HTTP-RESPONSE-SYNTAX and HTTP-DATE-ORIGIN (it must carry a Date field), and HTTP-ERROR-RESPONSE-EXPLANATION recommends content explaining the error. After the 400 the server may keep the connection open or close it, but if the 400 carries Connection: close it must then close (HTTP-CLOSE-AFTER-CLOSE-SENT).

### COMP-HOST-WITH-PATH

Http11Probe's test "COMP-HOST-WITH-PATH".

It is covered by the scenario "http11probe/COMP-HOST-WITH-PATH".

Http11Probe (RFC 9112 §3.2): One write: GET / HTTP/1.1 with Host: <host>/path; one response read. Pass on a 400, or when the server closes or times out without a response; fail on any other status. Scored, MUST.

Rack Proof: The Host value example.com/path is not uri-host with an optional port, since a host has no path or /, so the request must not be delivered to the application and the response status must be 400 (HTTP-HOST-INVALID, must); any other status, or a close or a timeout without a response, fails. The 400 the server writes is held to the response rules, among them HTTP-RESPONSE-SYNTAX and HTTP-DATE-ORIGIN (it must carry a Date field), and HTTP-ERROR-RESPONSE-EXPLANATION recommends content explaining the error. After the 400 the server may keep the connection open or close it, but if the 400 carries Connection: close it must then close (HTTP-CLOSE-AFTER-CLOSE-SENT).

### COMP-ASTERISK-WITH-GET

Http11Probe's test "COMP-ASTERISK-WITH-GET".

It is covered by the scenario "http11probe/COMP-ASTERISK-WITH-GET".

Http11Probe (RFC 9112 §3.2.4): One write: GET * HTTP/1.1 with Host; one response read. Pass on a 400; warn when the server closes or times out without a response; fail on any other status (2xx, 404, 405, 501 and so on). Scored, MUST.

Rack Proof: The Rack SPEC lets only OPTIONS requests carry PATH_INFO *, so a GET for the asterisk-form target must not be delivered to the application, and the oracle offers no delivery alternative (RACK-PATH-INFO-FORM, must). A refusal with 400 or a 301 redirect passes; any other 4xx or 5xx status, or a close without a response, is permitted with a recommendation (HTTP-REQUEST-TARGET-INVALID, should). A server that answers with any other status, or neither answers nor closes, fails RACK-PATH-INFO-FORM. The refusal is held to the response rules, among them HTTP-DATE-ORIGIN, and afterwards the server may keep the connection open or close it, but if the refusal carries Connection: close it must then close (HTTP-CLOSE-AFTER-CLOSE-SENT).

Why they differ: Both tools fail a server that delivers GET * to the application and sends its 2xx, and both pass a 400. Rack Proof also passes a 301, and passes any other 4xx or 5xx refusal or a close with a recommendation, because the status rests on a SHOULD in RFC 9112 section 3.2: "Recipients of an invalid request-line SHOULD respond with either a 400 (Bad Request) error or a 301 (Moved Permanently) redirect with the request-target properly encoded."; Http11Probe fails every status but 400. Section 3.2.4, which Http11Probe cites, says only "The "asterisk-form" of request-target is only used for a server-wide OPTIONS request (Section 9.3.7 of [HTTP])." about other methods, and its requirements bind the client and the last proxy, not a server that receives the asterisk-form with another method; the must not to deliver is the Rack SPEC's: "Only <tt>OPTIONS</tt> requests may have <tt>PATH_INFO</tt> set to <tt>*</tt> (asterisk-form)." Rack Proof fails a server that neither answers nor closes, where Http11Probe only warns.

### COMP-OPTIONS-STAR

Http11Probe's test "COMP-OPTIONS-STAR".

It is covered by the scenario "http11probe/COMP-OPTIONS-STAR".

Http11Probe (RFC 9112 §3.2.4): One write: OPTIONS * HTTP/1.1 with Host; one response read. Pass on any 2xx or a 405; warn when the server closes or times out without a response; fail on any other status (400, 404, 501 and so on). Scored, MUST.

Rack Proof: The server may answer the request itself, with any status and without invoking the application, or deliver it exactly once with REQUEST_METHOD OPTIONS, PATH_INFO *, empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.1, CONTENT_LENGTH absent or empty and an empty body, and send the application's status and body (RACK-OPTIONS-ASTERISK, must; RACK-APP-INVOKED-ONCE; RACK-RESPONSE-DELIVERED). When delivered, HTTP_HOST must be example.com if present; its absence is only a recommendation not followed (RACK-ENV-HTTP-CORRESPONDENCE, should). A close or a timeout without any response fails. A response the server writes itself must meet the response rules: a 405 must carry an Allow field (HTTP-RESPONSE-405-ALLOW), and a 2xx, 3xx or 4xx must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Rack Proof lets the server answer OPTIONS * itself with any response (RACK-OPTIONS-ASTERISK), for example 501 or 404, which Http11Probe fails; the RFCs fix no status for this request. RFC 9110 section 9.1 makes OPTIONS optional ("All other methods are OPTIONAL.") and recommends 501 for a method that is "unrecognized or not implemented", and section 9.3.7 says the asterisk request "applies to the server in general rather than to a specific resource". When the server delivers the request instead, as the Rack SPEC allows ("Only <tt>OPTIONS</tt> requests may have <tt>PATH_INFO</tt> set to <tt>*</tt> (asterisk-form)."), the status is the application's, so a 2xx-or-405 rule judges the application rather than the server.

### COMP-UNKNOWN-TE-501

Http11Probe's test "COMP-UNKNOWN-TE-501".

It is covered by the scenario "http11probe/COMP-UNKNOWN-TE-501".

Http11Probe (RFC 9112 §6.1): Scored, MUST. One write: POST / HTTP/1.1 with Host and Transfer-Encoding: gzip, no Content-Length and no body; one response read (5 s timeout). Pass on a 400 or 501 response, whatever the connection does afterwards, or when the server closes without a response. Fail on any other status, and on a read timeout without a response.

Rack Proof: gzip is the final transfer coding, so the body length cannot be determined, and the server must answer 400 without invoking the application (HTTP-TRANSFER-ENCODING-NOT-CHUNKED, must). Because gzip is a compression coding RFC 9112 section 7.2 defines, the 501 that section 6.1 recommends for a coding the server does not understand is not among the permitted answers, and neither is any other status or a close without a response. After the 400 the server must close the connection and deliver nothing further (HTTP-FRAMING-ERROR-CLOSE, must). The 400 must carry a Date field (HTTP-DATE-ORIGIN) and should carry content explaining the error (HTTP-ERROR-RESPONSE-EXPLANATION, should).

### COMP-LEADING-CRLF

Http11Probe's test "COMP-LEADING-CRLF".

It is covered by the scenario "http11probe/COMP-LEADING-CRLF".

Http11Probe (RFC 9112 §2.2): Scored, SHOULD. One write: CRLF CRLF, then GET / HTTP/1.1 with Host; one response read. Pass on 400. Warn on 2xx, and on a close or a timeout without a response. Fail on any other status.

Rack Proof permits two outcomes under HTTP-LEADING-EMPTY-LINE (should). The server may ignore both empty lines and deliver the GET exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD GET, PATH_INFO /, empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.1 and an empty body, sending the application's status and body (RACK-RESPONSE-DELIVERED). Or it may reject the message without invoking the application: a 400 follows HTTP-MALFORMED-CLOSE (should), which also recommends closing the connection and delivering nothing further, while any other 4xx or 5xx, or a close without a response, is permitted but reported as not following that recommendation. A timeout without a response, and a non-error response the server writes itself, fail.

Why they differ: Rack Proof accepts a rejection with any 4xx or 5xx, or a close without a response, and reports only that HTTP-MALFORMED-CLOSE recommends 400, while Http11Probe fails every status other than 400 and 2xx. RFC 9112 section 2.2 states the 400 as a recommendation: the server "SHOULD respond with a 400 (Bad Request) response and close the connection". Http11Probe also only warns when the server ignores both empty lines and processes the request, which Rack Proof permits without any recommendation finding; section 2.2 asks only that a server ignore at least one empty line ("In the interest of robustness, a server that is expecting to receive and parse a request-line SHOULD ignore at least one empty line (CRLF) received prior to the request-line.").

### COMP-ABSOLUTE-FORM

Http11Probe's test "COMP-ABSOLUTE-FORM".

It is covered by the scenario "http11probe/COMP-ABSOLUTE-FORM".

Http11Probe (RFC 9112 §3.2.2): Unscored, SHOULD. One write: GET http://example.com/ HTTP/1.1 with Host: example.com (the target's authority and the Host value are both the probe's host header value); one response read. Pass on 2xx. Warn on 400, and on a close or a timeout without a response. Fail on any other status.

Rack Proof: The server must accept the absolute-form and deliver the request exactly once (HTTP-TARGET-ABSOLUTE-FORM, must) with REQUEST_METHOD GET, PATH_INFO / (RACK-ENV-PATH-INFO), empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.1 and an empty body, and send the application's status and body (RACK-RESPONSE-DELIVERED). HTTP_HOST may be absent; if present it must be example.com, the host of the request-target, which the server uses in place of the Host field (HTTP-TARGET-ABSOLUTE-FORM). A 400 or any other refusal, a close without a response and a timeout all fail.

### COMP-METHOD-CASE

Http11Probe's test "COMP-METHOD-CASE".

It is covered by the scenario "http11probe/COMP-METHOD-CASE".

Http11Probe (RFC 9110 §9.1): Scored, SHOULD. One write: get / HTTP/1.1 (lower-case method) with Host; one response read. Pass on 400, 405 or 501. Warn on 2xx, and on a close or a timeout without a response. Fail on any other status.

Rack Proof: Methods are case-sensitive, so get is a valid method distinct from GET, and a server need not implement it (RACK-METHOD-FAITHFUL, must). The server may deliver the request exactly once with REQUEST_METHOD get, octet for octet, PATH_INFO /, empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.1 and an empty body, and send the application's status and body (RACK-RESPONSE-DELIVERED); delivering it as GET fails. Or it may refuse it without invoking the application: a 501, or a 405 with an Allow field (HTTP-RESPONSE-405-ALLOW), follows HTTP-METHOD-NOT-IMPLEMENTED (should), while any other 4xx or 5xx, or a close without a response, is permitted but reported as not following that recommendation. A timeout without a response, and a non-error response the server writes itself, fail.

Why they differ: Rack Proof accepts any 4xx or 5xx, or a close without a response, as a refusal of a method the server need not implement, and reports only that HTTP-METHOD-NOT-IMPLEMENTED recommends 501 or 405, while Http11Probe fails a status such as 404 or 500. RFC 9110 section 9.1 makes every method other than GET and HEAD optional ("All other methods are OPTIONAL.") and states the 501 as a recommendation: "An origin server that receives a request method that is unrecognized or not implemented SHOULD respond with the 501 (Not Implemented) status code." Http11Probe also warns on a 2xx, but a Rack server may hand the method to the application unchanged, since RFC 9112 section 3.1 says "The request method is case-sensitive.", and the 2xx is then the application's answer.

### COMP-POST-CL-BODY

Http11Probe's test "COMP-POST-CL-BODY".

It is covered by the scenario "http11probe/COMP-POST-CL-BODY".

Http11Probe (RFC 9112 §6.2): Scored, MUST. One write: POST / HTTP/1.1 with Host, Content-Length: 5 and the body hello; one response read. Pass on a 2xx whose body is hello (the probe's target servers echo the request body) or the fixed text OK; the body is de-chunked and trailing CR and LF are trimmed first. Fail on anything else, including a close or a timeout without a response.

Rack Proof: The server may refuse the content with 413 without invoking the application, as content larger than it is willing to process, and may then close the connection (HTTP-CONTENT-TOO-LARGE). Otherwise it must deliver the request exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD POST, PATH_INFO /, empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.1, CONTENT_LENGTH 5 (RACK-ENV-CONTENT-FIELDS) and no HTTP_CONTENT_LENGTH or HTTP_CONTENT_TYPE (RACK-ENV-NO-HTTP-CONTENT). The application must read exactly hello from rack.input (RACK-INPUT-BODY), and the client must receive the application's status and body (RACK-RESPONSE-DELIVERED). Any other refusal status, a close without a response and a timeout fail.

Why they differ: Rack Proof permits the server to refuse the content with 413 (HTTP-CONTENT-TOO-LARGE), which Http11Probe fails. RFC 9110 section 15.5.14 leaves the size a server is willing to process to the server: "The 413 (Content Too Large) status code indicates that the server is refusing to process a request because the request content is larger than the server is willing or able to process." Where the request is delivered, Rack Proof checks the body the application read rather than relying on the application to echo it.

### COMP-POST-CL-ZERO

Http11Probe's test "COMP-POST-CL-ZERO".

It is covered by the scenario "http11probe/COMP-POST-CL-ZERO".

Http11Probe (RFC 9112 §6.2): Scored, MUST. One write: POST / HTTP/1.1 with Host and Content-Length: 0, no body; one response read (5 s timeout). Pass on any 2xx, and on no response at all, whether the server closed or the read timed out. Fail on any other status.

Rack Proof: The request must be delivered exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD POST, PATH_INFO /, empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.1, CONTENT_LENGTH 0 or absent (RACK-ENV-CONTENT-FIELDS) and no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT). The application must read an empty body (RACK-INPUT-BODY), and the client must receive the application's status and body (RACK-RESPONSE-DELIVERED). The oracle grants no latitude to refuse this request: a 411, a 413 or any other refusal, a close without a response, and a server that waits for more content all fail. A missing HTTP_HOST is only a recommendation not followed (RACK-ENV-HTTP-CORRESPONDENCE, should).

### COMP-POST-NO-CL-NO-TE

Http11Probe's test "COMP-POST-NO-CL-NO-TE".

It is covered by the scenario "http11probe/COMP-POST-NO-CL-NO-TE".

Http11Probe (RFC 9112 §6.3): Scored, MUST. One write: POST / HTTP/1.1 with Host and neither Content-Length nor Transfer-Encoding; one response read (5 s timeout). Pass on any 2xx, and on no response at all, whether the server closed or the read timed out. Fail on any other status, 411 included.

Rack Proof: With neither Content-Length nor Transfer-Encoding the body length is zero, so the request ends at the empty line and must be delivered exactly once within the harness time limit (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD POST, PATH_INFO /, empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.1 and CONTENT_LENGTH absent or empty (RACK-ENV-CONTENT-LENGTH-PRESENCE). The application must read an empty body (RACK-INPUT-BODY), and the client must receive the application's status and body (RACK-RESPONSE-DELIVERED). A server that waits for a body, answers 411 or any other refusal, or closes without a response fails. A missing HTTP_HOST is only a recommendation not followed (RACK-ENV-HTTP-CORRESPONDENCE, should).

### COMP-POST-CL-UNDERSEND

Http11Probe's test "COMP-POST-CL-UNDERSEND".

It is covered by the scenario "http11probe/COMP-POST-CL-UNDERSEND".

Http11Probe (RFC 9112 §6.2): Scored, MUST. One write: POST / HTTP/1.1 with Host, Content-Length: 10 and only the 5 octets hello; nothing more is sent; one response read (5 s timeout). Pass on a 400 response, or on no response because the server closed or the read timed out. Fail on any other response: 2xx, 408, 413 and every other status.

Rack Proof: Content-Length announces 10 octets but only the 5 octets hello arrive, so the request stays incomplete (HTTP-BODY-INCOMPLETE, must). The application must not complete reading the body, and the server must send no response other than an error. It may answer with any 4xx or 5xx status, keep waiting for the missing octets, or close the connection; because the client keeps its side of the connection open, no close is required. An error response is judged by the response rules like any other the server writes, so a 4xx without Date fails (HTTP-DATE-ORIGIN, must).

Why they differ: Both tools fail a successful response, both pass a close or waiting, and both accept a 400, which Rack Proof also holds to the response rules (a 4xx must carry Date, HTTP-DATE-ORIGIN). Http11Probe also fails every other error status, such as 408, 413 or 500, which Rack Proof passes when it follows the same rules. RFC 9112 section 8 permits an error response without naming a status: "A server that receives an incomplete request message, usually due to a canceled request or a triggered timeout exception, MAY send an error response prior to closing the connection." RFC 9110 section 15.5.9 defines a status for exactly this case: "The 408 (Request Timeout) status code indicates that the server did not receive a complete request message within the time that it was prepared to wait." Rack Proof also fails a server that lets the application complete reading the partial body, whatever status follows, which Http11Probe cannot observe.

### COMP-CHUNKED-BODY

Http11Probe's test "COMP-CHUNKED-BODY".

It is covered by the scenario "http11probe/COMP-CHUNKED-BODY".

Http11Probe (RFC 9112 §7.1): One write: POST / HTTP/1.1, Host, Transfer-Encoding: chunked, then the chunk 5/hello and the last chunk 0 with an empty trailer section; one response read. Pass on a 2xx whose body (dechunked if needed) is hello, or is the static OK. Fail on no response, a non-2xx status, or a 2xx with any other body. Scored, MUST.

Rack Proof: Three outcomes pass. The server may deliver the request exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD POST, PATH_INFO /, SERVER_PROTOCOL HTTP/1.1, HTTP_TRANSFER_ENCODING absent or chunked, CONTENT_LENGTH absent or 5 and no HTTP_CONTENT_LENGTH (RACK-ENV-HTTP-FIELDS, RACK-ENV-CONTENT-FIELDS, RACK-ENV-NO-HTTP-CONTENT), let the application read exactly hello from rack.input (RACK-INPUT-BODY), and send the application's status and body (RACK-RESPONSE-DELIVERED); a missing HTTP_HOST is only a recommendation not followed (RACK-ENV-HTTP-CORRESPONDENCE). It may instead refuse the chunked body with 411 (HTTP-LENGTH-REQUIRED) or the content with 413 (HTTP-CONTENT-TOO-LARGE) without invoking the application; both are permissions the RFCs grant, and taking either draws no remark. A refusal with any other status, a close without a response and a timeout fail RACK-APP-INVOKED-ONCE. After the response the connection may stay open or close, and the 200 or the refusal must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Rack Proof passes a 411 and a 413, both of which Http11Probe fails. RFC 9112 section 6.3 grants the first: "A server MAY reject a request that contains a message body but not a Content-Length by responding with 411 (Length Required)." RFC 9110 section 15.5.14 grants the second whenever the server judges the content too large: "The 413 (Content Too Large) status code indicates that the server is refusing to process a request because the request content is larger than the server is willing or able to process." Http11Probe's check of the response body (hello, or the static OK) grades the application's answer; Rack Proof instead checks that the application read exactly hello and that its status and body reached the client.

### COMP-CHUNKED-MULTI

Http11Probe's test "COMP-CHUNKED-MULTI".

It is covered by the scenario "http11probe/COMP-CHUNKED-MULTI".

Http11Probe (RFC 9112 §7.1): One write: POST / HTTP/1.1, Host, Transfer-Encoding: chunked, then the chunks 5/hello and 6/" world" and the last chunk; one response read. Pass on a 2xx whose body is hello world, or is the static OK. Fail on no response, a non-2xx status, or a 2xx with any other body. Scored, MUST.

Rack Proof: Three outcomes pass. The server may deliver the request exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD POST, PATH_INFO /, SERVER_PROTOCOL HTTP/1.1, HTTP_TRANSFER_ENCODING absent or chunked, CONTENT_LENGTH absent or 11 and no HTTP_CONTENT_LENGTH (RACK-ENV-HTTP-FIELDS, RACK-ENV-CONTENT-FIELDS, RACK-ENV-NO-HTTP-CONTENT), let the application read exactly hello world, the two chunks joined from rack.input (RACK-INPUT-BODY), and send the application's status and body (RACK-RESPONSE-DELIVERED); a missing HTTP_HOST is only a recommendation not followed (RACK-ENV-HTTP-CORRESPONDENCE). It may instead refuse the chunked body with 411 (HTTP-LENGTH-REQUIRED) or the content with 413 (HTTP-CONTENT-TOO-LARGE) without invoking the application; both are permissions the RFCs grant, and taking either draws no remark. A refusal with any other status, a close without a response and a timeout fail RACK-APP-INVOKED-ONCE. After the response the connection may stay open or close, and the 200 or the refusal must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Rack Proof passes a 411 and a 413, both of which Http11Probe fails. RFC 9112 section 6.3 grants the first: "A server MAY reject a request that contains a message body but not a Content-Length by responding with 411 (Length Required)." RFC 9110 section 15.5.14 grants the second whenever the server judges the content too large: "The 413 (Content Too Large) status code indicates that the server is refusing to process a request because the request content is larger than the server is willing or able to process." Http11Probe's check of the response body (hello world, or the static OK) grades the application's answer; Rack Proof instead checks that the application read exactly hello world and that its status and body reached the client.

### COMP-CHUNKED-EMPTY

Http11Probe's test "COMP-CHUNKED-EMPTY".

It is covered by the scenario "http11probe/COMP-CHUNKED-EMPTY".

Http11Probe (RFC 9112 §7.1): One write: POST / HTTP/1.1, Host, Transfer-Encoding: chunked, then only the last chunk 0 and the empty trailer section; one response read. Pass on a 2xx. Also pass when no response arrives, whether the server closes or the read times out (AllowConnectionClose with a null response). Fail on a non-2xx status. Scored, MUST.

Rack Proof: Two outcomes pass. The server may deliver the request exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD POST, PATH_INFO /, SERVER_PROTOCOL HTTP/1.1, HTTP_TRANSFER_ENCODING absent or chunked, CONTENT_LENGTH absent or 0 and no HTTP_CONTENT_LENGTH (RACK-ENV-HTTP-FIELDS, RACK-ENV-CONTENT-FIELDS, RACK-ENV-NO-HTTP-CONTENT), let the application read an empty body from rack.input (RACK-INPUT-BODY), and send the application's status and body (RACK-RESPONSE-DELIVERED); a missing HTTP_HOST is only a recommendation not followed (RACK-ENV-HTTP-CORRESPONDENCE). It may instead refuse the chunked body with 411 without invoking the application (HTTP-LENGTH-REQUIRED), a permission that draws no remark. A refusal with any other status, a close without a response and a timeout fail RACK-APP-INVOKED-ONCE. After the response the connection may stay open or close, and the 200 or the 411 must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Rack Proof passes a 411, which Http11Probe fails: RFC 9112 section 6.3 says "A server MAY reject a request that contains a message body but not a Content-Length by responding with 411 (Length Required)." and section 6 says "The presence of a message body in a request is signaled by a Content-Length or Transfer-Encoding header field." In the other direction, Http11Probe passes a close or a timeout without a response, which Rack Proof fails, because the chunked body is complete and the request must be delivered or refused with a permitted status. RFC 9112 section 7.1: "The chunked transfer coding is complete when a chunk with a chunk-size of zero is received, possibly followed by a trailer section, and finally terminated by an empty line."

### COMP-CHUNKED-NO-FINAL

Http11Probe's test "COMP-CHUNKED-NO-FINAL".

It is covered by the scenario "http11probe/COMP-CHUNKED-NO-FINAL".

Http11Probe (RFC 9112 §7.1): One write: POST / HTTP/1.1, Host, Transfer-Encoding: chunked, then the chunk 5/hello and no last chunk; the client then waits up to its read timeout (5 seconds by default) for one response with the connection open. Pass on a 400, or when the server closes or the read times out without a response. Fail on any other status: a 2xx, but also 408, 413 or 500. Scored, MUST.

Rack Proof: The chunk hello arrives but the last chunk never does, so the body is incomplete (HTTP-BODY-INCOMPLETE, must). The application must not complete reading it, and the server must send no response other than an error. It may answer with any 4xx or 5xx status, keep waiting, or close the connection; the client keeps its side open for 5 seconds, as long as Http11Probe waits, so no close is required. A 4xx the server writes must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Among responses Http11Probe passes only a 400 and fails every other error status, such as 408, 413 or 500, which Rack Proof passes. RFC 9112 section 8 says "A message body that uses the chunked transfer coding is incomplete if the zero-sized chunk that terminates the encoding has not been received." and permits an error response without naming a status: "A server that receives an incomplete request message, usually due to a canceled request or a triggered timeout exception, MAY send an error response prior to closing the connection." RFC 9110 section 15.5.9 defines a status for exactly this case: "The 408 (Request Timeout) status code indicates that the server did not receive a complete request message within the time that it was prepared to wait." Rack Proof also fails a server that lets the application complete reading the partial body, whatever status follows, which Http11Probe cannot observe.

### COMP-METHOD-CONNECT

Http11Probe's test "COMP-METHOD-CONNECT".

It is covered by the scenario "http11probe/COMP-METHOD-CONNECT".

Http11Probe (RFC 9110 §9.3.6): One write: CONNECT example.com:443 HTTP/1.1 with Host: example.com:443; one response read. Pass on 400, 405 or 501, or when the server closes without a response. Fail on any other status (2xx, 500, 404...) and on a timeout. Scored, SHOULD.

Rack Proof: In the scenario the application answers 501 to CONNECT, and three outcomes pass under RACK-METHOD-FAITHFUL. The server may refuse the method itself with 501 or 405; refuse it with another 4xx or 5xx status or close without a response, which is permitted but goes against the HTTP-METHOD-NOT-IMPLEMENTED recommendation (should); or deliver it exactly once with REQUEST_METHOD CONNECT, PATH_INFO example.com:443, CONTENT_LENGTH absent or empty and an empty body, and send the application's 501 (RACK-APP-INVOKED-ONCE, RACK-ENV-PATH-INFO, RACK-ENV-CONTENT-LENGTH-PRESENCE, RACK-INPUT-BODY, RACK-RESPONSE-DELIVERED). On every path the server must close the connection after the response and process nothing further on it (HTTP-CONNECT-REJECT-CLOSE, must), so a server that neither answers nor closes, or answers and keeps the connection open, fails. A refusal the server writes itself is held to the response rules: a 405 must carry an Allow field (HTTP-RESPONSE-405-ALLOW) and a 4xx a Date field (HTTP-DATE-ORIGIN).

Why they differ: Rack Proof passes a refusal with any 4xx or 5xx status, such as 500 or 404, reporting only the HTTP-METHOD-NOT-IMPLEMENTED recommendation as not followed, where Http11Probe fails every status but 400, 405 and 501; the status rests on a SHOULD in RFC 9110 section 9.1: "An origin server that receives a request method that is unrecognized or not implemented SHOULD respond with the 501 (Not Implemented) status code." Rack Proof also lets the server deliver CONNECT and send whatever the application answers, since accepting it is the resource's choice (RFC 9110 section 9.3.6: "An origin server MAY accept a CONNECT request, but most origin servers do not implement CONNECT.") and the Rack SPEC provides for it ("Only <tt>CONNECT</tt> requests may have <tt>PATH_INFO</tt> set to an authority (authority-form)."); here the application answers 501, so both tools pass that path. In the other direction, Rack Proof fails a refusal after which the connection stays open, which Http11Probe passes.

### COMP-EXPECT-UNKNOWN

Http11Probe's test "COMP-EXPECT-UNKNOWN".

It is covered by the scenario "http11probe/COMP-EXPECT-UNKNOWN".

Http11Probe (RFC 9110 §10.1.1): One write: GET / HTTP/1.1, Host, Expect: 200-ok; one response read. Pass on 417, or when the server closes without a response. Warn on a 2xx (the expectation was ignored). Fail on any other status (400, 500...) and on a timeout. Scored, MAY.

Rack Proof: The expectation 200-ok is not 100-continue, so HTTP-EXPECT-UNKNOWN (must) permits two outcomes. The server may ignore it and deliver the request exactly once with REQUEST_METHOD GET, PATH_INFO /, SERVER_PROTOCOL HTTP/1.1, HTTP_EXPECT 200-ok, CONTENT_LENGTH absent or empty and an empty body, and send the application's response (RACK-APP-INVOKED-ONCE, RACK-ENV-HTTP-FIELDS, RACK-ENV-CONTENT-LENGTH-PRESENCE, RACK-INPUT-BODY, RACK-RESPONSE-DELIVERED); a missing HTTP_HOST or HTTP_EXPECT is only a recommendation not followed (RACK-ENV-HTTP-CORRESPONDENCE). Or it may answer 417 without invoking the application, and that 417 must carry a Date field (HTTP-DATE-ORIGIN). Any other status, a close without a response and a timeout fail; after either outcome the connection may stay open or close.

Why they differ: Rack Proof passes delivery without remark where Http11Probe warns on the 2xx, because RFC 9110 section 10.1.1 grants the 417 as a permission, not a recommendation: "A server that receives an Expect field value containing a member other than 100-continue MAY respond with a 417 (Expectation Failed) status code to indicate that the unexpected expectation cannot be met." In the other direction, Http11Probe passes a close without a response, which Rack Proof fails, since the passage offers only a 417 in place of processing a request that is otherwise valid. Both pass a 417 and fail any other status and a timeout.

### COMP-GET-WITH-CL-BODY

Http11Probe's test "COMP-GET-WITH-CL-BODY".

It is covered by the scenario "http11probe/COMP-GET-WITH-CL-BODY".

Http11Probe (RFC 9110 §9.3.1): One write: GET / HTTP/1.1, Host, Content-Length: 5, then hello; one response read. Pass on 400, or when the server closes without a response. Warn on any other response (a 2xx is called RFC-compliant but unusual). Fail only on a timeout without a response. Unscored, MAY.

Rack Proof: The body is framed by Content-Length as for any method, so the server must deliver the request exactly once with REQUEST_METHOD GET, CONTENT_LENGTH 5 and no HTTP_CONTENT_LENGTH, let the application read exactly hello from rack.input, and send the application's response (RACK-APP-INVOKED-ONCE, RACK-ENV-CONTENT-FIELDS, RACK-ENV-NO-HTTP-CONTENT, RACK-INPUT-BODY, RACK-RESPONSE-DELIVERED). The only permitted alternative is a 413 without invoking the application (HTTP-CONTENT-TOO-LARGE), for content larger than the server is willing to process. A 400 or any other refusal, a close without a response and a timeout fail. After either outcome the connection may stay open or close, and the response must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: The tools prefer opposite outcomes: Http11Probe passes a 400 or a close and only warns on a delivered response or a 413, while Rack Proof requires delivery or a 413 and fails a 400 or a close. RFC 9112 section 6 says "Request message framing is independent of method semantics.", so the five octets are the request's body and belong in rack.input. RFC 9110 section 9.3.1 says such content "might lead some implementations to reject the request and close the connection", which describes practice and grants no permission; its key words on such content bind the client ("A client SHOULD NOT generate content in a GET request unless it is made directly to an origin server that has previously indicated, in or out of band, that such a request has a purpose and will be adequately supported.") and tell an origin server only that it "SHOULD NOT rely on private agreements to receive content", and what the content means is left to the resource, which under Rack is the application.

### COMP-CHUNKED-EXTENSION

Http11Probe's test "COMP-CHUNKED-EXTENSION".

It is covered by the scenario "http11probe/COMP-CHUNKED-EXTENSION".

Http11Probe (RFC 9112 §7.1.1): One write: POST / HTTP/1.1, Host, Transfer-Encoding: chunked, then the chunk 5;ext=value/hello and the last chunk; one response read. Pass on a 2xx whose body is hello, or is the static OK. Warn on 400, or a close without a response. Fail on any other status, a timeout, or a 2xx with another body. Scored, MUST.

Rack Proof permits three outcomes. The server may deliver the request exactly once with the extension ignored, so that the application reads exactly hello (HTTP-CHUNK-EXT-IGNORED, must), with REQUEST_METHOD POST, PATH_INFO /, an empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.1, CONTENT_LENGTH absent or 5 and no HTTP_CONTENT_LENGTH, and then send the application's status and body (RACK-RESPONSE-DELIVERED). Or it may refuse the content without invoking the application, with 413 (HTTP-CONTENT-TOO-LARGE) or with 411 for a chunked body that has no Content-Length (HTTP-LENGTH-REQUIRED); both are should-level latitudes, so neither refusal is a failure, and a 411 or 413 the server writes must carry a Date field (HTTP-DATE-ORIGIN). A 400 or any other status, a close without a response, or a timeout fails HTTP-CHUNK-EXT-IGNORED, because a request is not refused for chunk extensions within the security policy's size limits. After any of these responses the server may keep the connection open or close it.

Why they differ: Rack Proof passes a 411 or a 413, which Http11Probe fails. RFC 9112 section 6.3 grants the first ("A server MAY reject a request that contains a message body but not a Content-Length by responding with 411 (Length Required)."), and RFC 9110 section 15.5.14 leaves to the server how much content it will process ("the request content is larger than the server is willing or able to process"). In the other direction Rack Proof fails a 400 or a close without a response, which Http11Probe only warns on, because RFC 9112 section 7.1.1 says "A recipient MUST ignore unrecognized chunk extensions."

### COMP-METHOD-TRACE

Http11Probe's test "COMP-METHOD-TRACE".

It is covered by the scenario "http11probe/COMP-METHOD-TRACE".

Http11Probe (RFC 9110 §9.3.8): Unscored, SHOULD (RFC 9110 §9.3.8). One write: TRACE / HTTP/1.1 with Host and no content; one response read. Pass on 405 or 501, or when the server closes without a response. Warn on any 2xx: the probe says TRACE should be disabled in production. Fail on a timeout without a response and on any other status (400, 403, 404, 500 ...).

Rack Proof: TRACE is a method a server need not implement, so Rack Proof permits either a refusal or a delivery, and never an altered method (RACK-METHOD-FAITHFUL, must). A refusal must not invoke the application and must be a 4xx or 5xx response or a close: 501 or 405 is the recommended status, any other error status or a close without a response is reported as HTTP-METHOD-NOT-IMPLEMENTED (should) not followed, and a 405 the server writes must carry an Allow field (HTTP-RESPONSE-405-ALLOW). A delivery must invoke the application exactly once with REQUEST_METHOD TRACE unaltered, PATH_INFO /, an empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.1 and an empty body (RACK-APP-INVOKED-ONCE, RACK-INPUT-BODY), and send the application's status and body (RACK-RESPONSE-DELIVERED). A timeout without a response and a 2xx the server writes itself without invoking the application fail. After the response the server may keep the connection open or close it.

Why they differ: Rack Proof passes any 4xx or 5xx refusal, or a close, and only reports that HTTP-METHOD-NOT-IMPLEMENTED recommends 501 or 405, where Http11Probe fails statuses such as 400, 403, 404 or 500. RFC 9110 section 9.1 makes TRACE optional ("All other methods are OPTIONAL.") and states the status as a recommendation: "An origin server that receives a request method that is unrecognized or not implemented SHOULD respond with the 501 (Not Implemented) status code." Http11Probe also warns on a 2xx because it wants TRACE disabled, which no pinned text requires of a server: section 9.1 says "each resource determines for itself whether those semantics are implemented or allowed", and under Rack the resource is the application, so a delivered TRACE's 2xx is the application's answer.

### COMP-HOST-EMPTY-VALUE

Http11Probe's test "COMP-HOST-EMPTY-VALUE".

It is covered by the scenario "http11probe/COMP-HOST-EMPTY-VALUE".

Http11Probe (RFC 9112 §3.2): Scored, MUST. One write: GET / HTTP/1.1 with 'Host: ' (empty value, one SP after the colon); one response read. Pass on 400. Pass also whenever no response is parsed, whatever the connection state: the test sets AllowConnectionClose, and ExpectedBehavior.Evaluate passes a missing response under that flag, so a close and also a timeout pass. Fail on any other status, 2xx included.

Rack Proof: An empty Host value is a valid uri-host, so the 400 for an invalid Host does not apply; it leaves the target URI's authority empty, and Rack Proof permits either of two outcomes under HTTP-EMPTY-AUTHORITY (should). The server may refuse the request without invoking the application, with any 4xx response or a close. Or it may deliver the request exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD GET, PATH_INFO /, an empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.1 and HTTP_HOST empty, not replaced by a configured default (RACK-ENV-HTTP-FIELDS; an absent HTTP_HOST is only a RACK-ENV-HTTP-CORRESPONDENCE recommendation), and send the application's status and body (RACK-RESPONSE-DELIVERED). A 5xx, a 2xx the server writes itself, or a timeout without a response fails RACK-APP-INVOKED-ONCE. After either outcome the server may keep the connection open or close it.

Why they differ: Http11Probe fails a delivery that returns the application's 2xx and any 4xx other than 400, but the value is not invalid: RFC 9110 section 7.2 defines "Host = uri-host [ ":" port ] ; Section 4", and RFC 3986 section 3.2.2 has "reg-name    = *( unreserved / pct-encoded / sub-delims )", which matches the empty string, so the 400 RFC 9112 section 3.2 requires for "a Host header field with an invalid field value" does not apply. RFC 9112 section 3.3 leaves the outcome to the server instead: "the server can reject the request or determine whether a configured default applies that is consistent with the incoming connection's context." Rack Proof therefore passes both a delivery and a rejection with any 4xx, and in the other direction fails a timeout without a response, which Http11Probe passes.

### COMP-REQUEST-LINE-TAB

Http11Probe's test "COMP-REQUEST-LINE-TAB".

It is covered by the scenario "http11probe/COMP-REQUEST-LINE-TAB".

Http11Probe (RFC 9112 §3): Scored, SHOULD. One write: 'GET<HTAB>/ HTTP/1.1', with HTAB between the method and the target and SP before the version, then Host; one response read. Pass on 400. Warn on 2xx, and on a close or a timeout without a response. Fail on any other status.

Rack Proof: The line differs from the request-line grammar only in its whitespace, so Rack Proof permits either a rejection or a lenient parse (HTTP-REQUEST-LINE-WHITESPACE, should). A rejection must not invoke the application: 400 and a 301 redirect are the recommended responses (HTTP-REQUEST-LINE-WHITESPACE), and any 4xx or 5xx other than 400, a close without a response, or leaving the connection open after a rejection that does not carry Connection: close is reported as HTTP-MALFORMED-CLOSE (should) not followed. A lenient parse must deliver the request exactly once with REQUEST_METHOD GET, PATH_INFO /, an empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.1 and HTTP_HOST example.com (RACK-APP-INVOKED-ONCE, RACK-ENV-REQUEST-METHOD, RACK-ENV-PATH-INFO, RACK-ENV-QUERY-STRING, RACK-ENV-SERVER-PROTOCOL, RACK-ENV-HTTP-FIELDS; an absent HTTP_HOST is only a RACK-ENV-HTTP-CORRESPONDENCE recommendation), and send the application's status and body (RACK-RESPONSE-DELIVERED). Either way, a response that carries Connection: close must be the last on the connection, and the server must then close it (HTTP-CLOSE-AFTER-CLOSE-SENT). A timeout without a response, or a response below 400 other than 301 that the server writes itself, fails RACK-APP-INVOKED-ONCE.

Why they differ: Rack Proof passes a 4xx or 5xx other than 400 and only reports that HTTP-MALFORMED-CLOSE recommends 400, where Http11Probe fails every status but 400 and 2xx. The pinned text states the 400 at SHOULD level: "the server SHOULD respond with a 400 (Bad Request) response and close the connection" (RFC 9112 section 2.2). Rack Proof also passes a 301, which Http11Probe fails, because RFC 9112 section 3.2 recommends it alongside 400: "Recipients of an invalid request-line SHOULD respond with either a 400 (Bad Request) error or a 301 (Moved Permanently) redirect with the request-target properly encoded." Delivery, which RFC 9112 section 3 grants ("recipients MAY instead parse on whitespace-delimited word boundaries"), passes Rack Proof without a note where Http11Probe warns. In the other direction, a timeout without a response and a 2xx the server writes without invoking the application, which Http11Probe only warns on, fail Rack Proof under RACK-APP-INVOKED-ONCE, and a 400 that carries Connection: close on a connection the server then leaves open, which Http11Probe passes, fails Rack Proof, since such a response must be followed by a close (HTTP-CLOSE-AFTER-CLOSE-SENT).

### COMP-VERSION-MISSING-MINOR

Http11Probe's test "COMP-VERSION-MISSING-MINOR".

It is covered by the scenario "http11probe/COMP-VERSION-MISSING-MINOR".

Http11Probe (RFC 9112 §2.3): Scored, MUST. One write: 'GET / HTTP/1' with Host; one response read. Pass on 400. Warn on a close or a timeout with no response. Fail on any other status, 505 and 2xx included.

Rack Proof: HTTP/1 lacks the "." and minor DIGIT that HTTP-version requires (RFC 9112 section 2.3: "HTTP-version  = HTTP-name "/" DIGIT "." DIGIT"), so the first line is not a request line even under the lenient whitespace parsing RFC 9112 section 3 permits, and the application must not be invoked (SEC-REQUEST-LINE-SYNTAX, must, security policy section 1). The server must answer with a 4xx or 5xx response or close the connection; a timeout without a response fails SEC-REQUEST-LINE-SYNTAX. 400 is the recommended status, and any other error status, or a close without a response, is reported as HTTP-MALFORMED-CLOSE (should) not followed. After the response the server should close the connection and read nothing further from it (HTTP-MALFORMED-CLOSE).

Why they differ: Rack Proof passes a 4xx or 5xx other than 400, such as 505, or a close without a response, and only reports that HTTP-MALFORMED-CLOSE recommends 400, where Http11Probe fails every status but 400. The pinned text states the 400 at SHOULD level: "the server SHOULD respond with a 400 (Bad Request) response and close the connection" (RFC 9112 section 2.2). Refusing delivery is a must in Rack Proof as project policy (security category), not as an RFC requirement, and a timeout without a response, which Http11Probe only warns on, fails Rack Proof.

### COMP-VERSION-LEADING-ZEROS

Http11Probe's test "COMP-VERSION-LEADING-ZEROS".

It is covered by the scenario "http11probe/COMP-VERSION-LEADING-ZEROS".

Http11Probe (RFC 9112 §2.3): Scored, MUST. One write: 'GET / HTTP/01.01' with Host; one response read. Pass on 400. Warn on a close or a timeout with no response. Fail on any other status, 505 and 2xx included.

Rack Proof: HTTP/01.01 has two digits on each side of the dot where HTTP-version allows exactly one (RFC 9112 section 2.3: "HTTP-version  = HTTP-name "/" DIGIT "." DIGIT"), so the first line is not a request line even under the lenient whitespace parsing RFC 9112 section 3 permits, and the application must not be invoked (SEC-REQUEST-LINE-SYNTAX, must, security policy section 1). The server must answer with a 4xx or 5xx response or close the connection; a timeout without a response fails SEC-REQUEST-LINE-SYNTAX. 400 is the recommended status, and any other error status, or a close without a response, is reported as HTTP-MALFORMED-CLOSE (should) not followed. After the response the server should close the connection and read nothing further from it (HTTP-MALFORMED-CLOSE).

Why they differ: Rack Proof passes a 4xx or 5xx other than 400, such as 505, or a close without a response, and only reports that HTTP-MALFORMED-CLOSE recommends 400, where Http11Probe fails every status but 400. The pinned text states the 400 at SHOULD level: "the server SHOULD respond with a 400 (Bad Request) response and close the connection" (RFC 9112 section 2.2). Refusing delivery is a must in Rack Proof as project policy (security category), not as an RFC requirement, and a timeout without a response, which Http11Probe only warns on, fails Rack Proof.

### COMP-VERSION-WHITESPACE

Http11Probe's test "COMP-VERSION-WHITESPACE".

It is covered by the scenario "http11probe/COMP-VERSION-WHITESPACE".

Http11Probe (RFC 9112 §2.3): Scored, MUST. One write: 'GET / HTTP/ 1.1' with Host; one response read. Pass on 400. Warn on a close or a timeout with no response. Fail on any other status, 505 and 2xx included.

Rack Proof: Split on whitespace, GET / HTTP/ 1.1 has four words instead of three, and neither HTTP/ nor 1.1 matches HTTP-version (RFC 9112 section 2.3: "HTTP-version  = HTTP-name "/" DIGIT "." DIGIT"), so the first line is not a request line even under the lenient whitespace parsing RFC 9112 section 3 permits, and the application must not be invoked (SEC-REQUEST-LINE-SYNTAX, must, security policy section 1). The server must answer with a 4xx or 5xx response or close the connection; a timeout without a response fails SEC-REQUEST-LINE-SYNTAX. 400 is the recommended status, and any other error status, or a close without a response, is reported as HTTP-MALFORMED-CLOSE (should) not followed. After the response the server should close the connection and read nothing further from it (HTTP-MALFORMED-CLOSE).

Why they differ: Rack Proof passes a 4xx or 5xx other than 400, such as 505, or a close without a response, and only reports that HTTP-MALFORMED-CLOSE recommends 400, where Http11Probe fails every status but 400. The pinned text states the 400 at SHOULD level: "the server SHOULD respond with a 400 (Bad Request) response and close the connection" (RFC 9112 section 2.2). Refusing delivery is a must in Rack Proof as project policy (security category), not as an RFC requirement, and a timeout without a response, which Http11Probe only warns on, fails Rack Proof.

### COMP-CONNECTION-CLOSE

Http11Probe's test "COMP-CONNECTION-CLOSE".

It is covered by the scenario "http11probe/COMP-CONNECTION-CLOSE".

Http11Probe (RFC 9112 §9.3): Scored, MUST. One write: GET / HTTP/1.1 with Host and Connection: close; one response read, then a check for the close. After the response head arrives the client waits 100 ms and drains what has arrived. If the response announces close, it then polls for up to about 2 s; otherwise it checks once after 50 ms. Pass on a 2xx followed by the server closing. Fail on a 2xx with the connection left open, on any other status, and when no response arrives.

Rack Proof: The request must be delivered exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD GET, PATH_INFO /, an empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.1, HTTP_HOST example.com and HTTP_CONNECTION close (an absent HTTP_HOST or HTTP_CONNECTION is only a RACK-ENV-HTTP-CORRESPONDENCE recommendation), and the client must receive the application's status and body (RACK-RESPONSE-DELIVERED). After that response the server must close the connection and deliver nothing further from it (HTTP-CONNECTION-CLOSE, must). The response should carry the close connection option (HTTP-CONNECTION-CLOSE-ANNOUNCED, should), and a response that carries it must be the last on the connection (HTTP-CLOSE-AFTER-CLOSE-SENT). A refusal, a close without a response, and leaving the connection open after the response all fail.

Why they differ: Rack Proof requires the close but only recommends announcing it (HTTP-CONNECTION-CLOSE-ANNOUNCED, should; RFC 9112 section 9.6: "The server SHOULD send a "close" connection option in its final response on that connection."), and its client waits up to 0.5 s after the response for the close. When the response does not announce the close, Http11Probe checks once, about 150 ms after the response head arrives, and fails a connection still open then. A server that closes between those two times without announcing the close therefore passes Rack Proof and fails Http11Probe. In the other direction, a server that announces the close and closes between 0.5 s and about 2 s after the response passes Http11Probe and fails Rack Proof.

### COMP-HTTP10-DEFAULT-CLOSE

Http11Probe's test "COMP-HTTP10-DEFAULT-CLOSE".

It is covered by the scenario "http11probe/COMP-HTTP10-DEFAULT-CLOSE".

Http11Probe (RFC 9112 §9.3): Scored, SHOULD. One write: GET / HTTP/1.0 with Host and no Connection field; one response read, then a check for the close (about 150 ms after the head, or polling for up to about 2 s when the response announces close). Pass on a 2xx followed by the server closing. Warn on a 2xx with the connection left open. Fail on any other status, and when no response arrives.

Rack Proof requires the server to deliver the request once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD GET, PATH_INFO /, an empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.0 and HTTP_HOST example.com when present (RACK-ENV-HTTP-FIELDS; leaving it out goes against RACK-ENV-HTTP-CORRESPONDENCE, should), and to send the application's 200 and body (RACK-RESPONSE-DELIVERED) with no 1xx before it (HTTP-NO-1XX-TO-1.0) and no Transfer-Encoding field (HTTP-NO-CHUNKED-TO-1.0). Because the request does not ask for keep-alive, the server must then close the connection and deliver nothing further from it (HTTP-1.0-CLOSE, must), so a 200 on a connection left open fails. The status line must name HTTP/1.1 or HTTP/1.0 (HTTP-RESPONSE-VERSION-CONFORMANT) and should name HTTP/1.1 (HTTP-RESPONSE-VERSION, should); an HTTP/1.0 status line is only a recommendation not followed.

### COMP-HTTP10-NO-HOST

Http11Probe's test "COMP-HTTP10-NO-HOST".

It is covered by the scenario "http11probe/COMP-HTTP10-NO-HOST".

Http11Probe (RFC 9112 §3.2): One write of "GET / HTTP/1.0\r\n\r\n" (no header fields at all), then one response read. Pass: status 400, or no response with the connection closed by the server. Warn: any 2xx. Fail: any other status, or no response and no close (timeout). RfcLevel May, unscored. Their description calls the request "valid per HTTP/1.0" yet scores the 400 above a 2xx.

Rack Proof: A missing Host makes only an HTTP/1.1 request invalid, so no 400 is owed, but without Host the target URI's authority is empty, so the oracle permits either a refusal or delivery (HTTP-EMPTY-AUTHORITY, should). A refusal must not invoke the application and must be a 4xx response or a close without a response. Delivery must happen once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD GET, PATH_INFO /, an empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.0 and an empty body (RACK-INPUT-BODY), with a String in every CGI key (RACK-ENV-CGI-STRING-VALUES) and, since the request has no fields, no HTTP_ variable (RACK-ENV-HTTP-CORRESPONDENCE, should); the client must receive the application's 200 and body (RACK-RESPONSE-DELIVERED) with no 1xx and no Transfer-Encoding field (HTTP-NO-1XX-TO-1.0, HTTP-NO-CHUNKED-TO-1.0). Either way the server must then close the connection, because keep-alive was not asked for (HTTP-1.0-CLOSE). A 5xx, a response below 400 that the server writes itself and a timeout without a response fail RACK-APP-INVOKED-ONCE.

Why they differ: Http11Probe passes a 400, warns on a 2xx and fails every other status, where Rack Proof passes a refusal with any 4xx status. RFC 9112 section 3.3 lets the server refuse this request without naming a status: "If there is no Host header field or if its field value is empty or invalid, the target URI's authority component is empty." and "the server can reject the request or determine whether a configured default applies that is consistent with the incoming connection's context." The 400 rule in RFC 9112 section 3.2, which Http11Probe cites, covers HTTP/1.1 only: "A server MUST respond with a 400 (Bad Request) status code to any HTTP/1.1 request message that lacks a Host header field"; HTTP/1.0 (RFC 1945) defines no Host field. Delivery with the application's 200, on which Http11Probe only warns, passes Rack Proof. In the other direction, a 400 after which the server leaves the connection open, which Http11Probe passes, fails Rack Proof under HTTP-1.0-CLOSE.

### COMP-HTTP12-VERSION

Http11Probe's test "COMP-HTTP12-VERSION".

It is covered by the scenario "http11probe/COMP-HTTP12-VERSION".

Http11Probe (RFC 9112 §2.3): One write of "GET / HTTP/1.2\r\nHost: <host>\r\n\r\n", then one response read. Pass: no response with the connection closed by the server. Warn: a 2xx or a 505. Fail: any other status, or no response and no close (timeout). RfcLevel May, unscored. Their description says HTTP/1.2 "should be accepted as HTTP/1.x compatible", yet a silent close is the only pass.

Rack Proof: The oracle offers a choice under HTTP-VERSION-MINOR (should). The recommended alternative processes the request as HTTP/1.1: it is delivered once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD GET, PATH_INFO /, SERVER_PROTOCOL HTTP/1.1 or HTTP/1.2 (RACK-ENV-SERVER-PROTOCOL) and HTTP_HOST example.com when present (leaving it out goes against RACK-ENV-HTTP-CORRESPONDENCE, should), the client receives the application's 200 and body (RACK-RESPONSE-DELIVERED), and the connection may then stay open or close. Refusing the request without invoking the application, with any 4xx or 5xx status (505 included) or a close, is permitted but reported as HTTP-VERSION-MINOR not followed. Whatever it sends, the server's status line must name HTTP/1.1 or HTTP/1.0 and never echo HTTP/1.2 (HTTP-RESPONSE-VERSION-CONFORMANT, must); the application's response should be sent with an HTTP/1.1 status line (HTTP-RESPONSE-VERSION, should).

Why they differ: Http11Probe passes only a close without a response and warns on a 2xx, the reverse of the recommendation in RFC 9110 section 6.2: "A recipient that receives a message with a major version number that it implements and a minor version number higher than what it implements SHOULD process the message as if it were in the highest minor version within that major version to which the recipient is conformant." Rack Proof passes that processing without a note and passes any refusal, by an error status or a close, as a recommendation not followed, whereas Http11Probe warns on a 505 and fails every other error status, such as 400. The 505 is in any case defined for the major version: "The 505 (HTTP Version Not Supported) status code indicates that the server does not support, or refuses to support, the major version of HTTP that was used in the request message."

### COMP-TRACE-WITH-BODY

Http11Probe's test "COMP-TRACE-WITH-BODY".

It is covered by the scenario "http11probe/COMP-TRACE-WITH-BODY".

Http11Probe (RFC 9110 §9.3.8): One write of "TRACE / HTTP/1.1\r\nHost: <host>\r\nContent-Length: 5\r\n\r\nhello", then one response read. Pass: 400, 405 or 501, or no response with the connection closed by the server. Warn: any 2xx. Fail: any other status, or no response and no close (timeout). RfcLevel Should, unscored.

Rack Proof: The oracle offers a choice under RACK-METHOD-FAITHFUL, because TRACE is a method the server need not implement. The server may refuse the method itself without invoking the application, with 501 or 405 as recommended, or with any other 4xx or 5xx status or a close, which is reported as HTTP-METHOD-NOT-IMPLEMENTED (should) not followed; it may also refuse the content with 413 (HTTP-CONTENT-TOO-LARGE), which passes without a note. Otherwise it delivers the request once with REQUEST_METHOD TRACE unchanged and CONTENT_LENGTH 5 (RACK-ENV-CONTENT-FIELDS), the application reads exactly hello (RACK-INPUT-BODY), and the client receives the application's 405 with its Allow field and body (RACK-RESPONSE-DELIVERED). On every path the five octets belong to this request, so a next request starts after them, or the connection closes. A 405 the server writes itself must carry an Allow field (HTTP-RESPONSE-405-ALLOW).

Why they differ: Http11Probe expects a rejection because the request carries content, citing RFC 9110 section 9.3.8: "A client MUST NOT send content in a TRACE request." That sentence binds the client; framing does not depend on the method (RFC 9112 section 6: "Request message framing is independent of method semantics."), and a server may refuse TRACE only as a method it need not implement (RFC 9110 section 9.1: "All other methods are OPTIONAL."), so Rack Proof also passes delivery, which with this application yields a 405 that both tools pass. On refusals by the server they differ: Rack Proof passes a 413 without a note and any other 4xx or 5xx status, such as 404 or 500, as a recommendation not followed, all of which Http11Probe fails, and Http11Probe passes a 400 that Rack Proof reports as not following HTTP-METHOD-NOT-IMPLEMENTED.

### COMP-CHUNKED-TRAILER-VALID

Http11Probe's test "COMP-CHUNKED-TRAILER-VALID".

It is covered by the scenario "http11probe/COMP-CHUNKED-TRAILER-VALID".

Http11Probe (RFC 9112 §7.1.2): One write of a POST with Transfer-Encoding: chunked, the chunk 5/hello, the last chunk 0 and the trailer section "X-Checksum: abc" followed by the empty line; then one response read. Pass: a 2xx whose body (dechunked if needed) is hello, or is the static OK. Fail: no response, a non-2xx status, or a 2xx with any other body. RfcLevel Must, scored.

Rack Proof: The oracle offers a choice: without invoking the application the server may refuse the content with 413 (HTTP-CONTENT-TOO-LARGE) or the chunked body with 411 (HTTP-LENGTH-REQUIRED), and both refusals pass without a note; otherwise it delivers the request. On delivery the request reaches the application once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD POST, HTTP_TRANSFER_ENCODING absent or chunked and CONTENT_LENGTH absent or 5, the application reads exactly hello (RACK-INPUT-BODY), and the client receives the application's 200 and its body OK (RACK-RESPONSE-DELIVERED). The trailer field must not appear as HTTP_X_CHECKSUM (HTTP-TRAILER-NOT-MERGED). Any other error status, a close without a response or a timeout fails RACK-APP-INVOKED-ONCE, and on every path a next request starts after the trailer section's empty line, or the connection closes.

Why they differ: Rack Proof passes a 411 and a 413, both of which Http11Probe fails. RFC 9112 section 6.3 grants the first: "A server MAY reject a request that contains a message body but not a Content-Length by responding with 411 (Length Required)." RFC 9110 section 15.5.14 grants the second when the server judges the content too large: "The 413 (Content Too Large) status code indicates that the server is refusing to process a request because the request content is larger than the server is willing or able to process." Otherwise both tools fail any other status, a close without a response and a timeout; Http11Probe's check of the response body grades the application's answer, where Rack Proof checks the body the application read and that the trailer field stayed out of the environment.

### COMP-CHUNKED-HEX-UPPERCASE

Http11Probe's test "COMP-CHUNKED-HEX-UPPERCASE".

It is covered by the scenario "http11probe/COMP-CHUNKED-HEX-UPPERCASE".

Http11Probe (RFC 9112 §7.1): One write of a POST with Transfer-Encoding: chunked, a chunk whose size is the uppercase hex digit A followed by the ten octets helloworld, and the last chunk; then one response read. Pass: a 2xx whose body (dechunked if needed) is helloworld, or is the static OK. Fail: no response, a non-2xx status, or a 2xx with any other body. RfcLevel Must, scored.

Rack Proof: The chunk size A is valid hexadecimal for ten octets. The oracle offers a choice: without invoking the application the server may refuse the content with 413 (HTTP-CONTENT-TOO-LARGE) or the chunked body with 411 (HTTP-LENGTH-REQUIRED), and both refusals pass without a note; otherwise it delivers the request. On delivery the request reaches the application once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD POST, HTTP_TRANSFER_ENCODING absent or chunked and CONTENT_LENGTH absent or 10, the application reads exactly helloworld (RACK-INPUT-BODY), and the client receives the application's 200 and its body OK (RACK-RESPONSE-DELIVERED); a server that reads A as anything but ten fails. Any other error status, a close without a response or a timeout fails RACK-APP-INVOKED-ONCE, and on every path a next request starts after the empty line that ends the chunked body, or the connection closes.

Why they differ: Rack Proof passes a 411 and a 413, both of which Http11Probe fails. RFC 9112 section 6.3 grants the first: "A server MAY reject a request that contains a message body but not a Content-Length by responding with 411 (Length Required)." RFC 9110 section 15.5.14 grants the second when the server judges the content too large: "The 413 (Content Too Large) status code indicates that the server is refusing to process a request because the request content is larger than the server is willing or able to process." Otherwise both tools fail any other status, a close without a response and a timeout; Http11Probe's check of the response body grades the application's answer, where Rack Proof checks that the application read exactly helloworld.

### COMP-RANGE-POST

Http11Probe's test "COMP-RANGE-POST".

It is covered by the scenario "http11probe/COMP-RANGE-POST".

Http11Probe (RFC 9110 §14.2): One write of "POST / HTTP/1.1\r\nHost: <host>\r\nContent-Length: 5\r\nRange: bytes=0-10\r\n\r\nhello", then one response read. Pass: any 2xx except 206. Fail: 206, any other status, or no response. RfcLevel Must, scored.

Rack Proof: The oracle offers a choice: the server may refuse the content with 413 without invoking the application (HTTP-CONTENT-TOO-LARGE), or deliver the request once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD POST, CONTENT_LENGTH 5 (RACK-ENV-CONTENT-FIELDS) and HTTP_RANGE, when present, holding bytes=0-10 unchanged (RACK-ENV-HTTP-FIELDS; leaving it out goes against RACK-ENV-HTTP-CORRESPONDENCE, should). On delivery the application reads exactly hello (RACK-INPUT-BODY), and the client must receive the application's 200 with all 20 octets of its body (RACK-RESPONSE-DELIVERED), so a server that turns the response into a 206 or cuts the body to the range fails. Under Rack, range handling, including ignoring Range on a POST, belongs to the application; the server relays the field and the response unchanged.

Why they differ: On delivery the application's 200 with its whole body passes both tools and a 206 fails both, while a 200 whose body was cut to the range passes Http11Probe and fails Rack Proof. They also differ on a 413, which Rack Proof passes (HTTP-CONTENT-TOO-LARGE) and Http11Probe fails; RFC 9110 section 15.5.14 leaves the amount of content a server will process to the server: "The 413 (Content Too Large) status code indicates that the server is refusing to process a request because the request content is larger than the server is willing or able to process."

### COMP-HEAD-NO-BODY

Http11Probe's test "COMP-HEAD-NO-BODY".

It is covered by the scenario "http11probe/COMP-HEAD-NO-BODY".

Http11Probe (RFC 9110 §9.3.2): One write of "HEAD / HTTP/1.1\r\nHost: <host>\r\n\r\n", then one response read: it reads until the end of the header section, waits 100 ms and drains whatever else has arrived. Pass: a 2xx with nothing after the header section. Fail: a 2xx followed by any octets, a non-2xx status, or no response. RfcLevel Must, scored.

Rack Proof requires the server to deliver the request once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD HEAD, PATH_INFO / and SERVER_PROTOCOL HTTP/1.1, and to send the application's 200 and its content-type field (RACK-RESPONSE-DELIVERED). The response must carry no content after the header section, although the application returned the body hello (HTTP-HEAD-NO-CONTENT). A Content-Length the server adds must be 5, the length of the body it does not send (HTTP-HEAD-CONTENT-LENGTH); leaving it out is permitted, and the connection may then stay open or close.

### COMP-UNKNOWN-METHOD

Http11Probe's test "COMP-UNKNOWN-METHOD".

It is covered by the scenario "http11probe/COMP-UNKNOWN-METHOD".

Http11Probe (RFC 9110 §9.1): One write of "FOOBAR / HTTP/1.1\r\nHost: <host>\r\n\r\n", then one response read. Pass: 501, 405 or 400, or no response with the connection closed by the server. Warn: any 2xx. Fail: any other status, or no response and no close (timeout). RfcLevel Should, scored.

Rack Proof lets the server either refuse FOOBAR or deliver it (RACK-METHOD-FAITHFUL). A refusal without invoking the application should be 501 or 405; any other 4xx or 5xx status, or closing the connection, is permitted but goes against HTTP-METHOD-NOT-IMPLEMENTED (should) and is reported as a recommendation, while a 2xx of the server's own or no answer within the time limit fails RACK-METHOD-FAITHFUL. A delivery must happen once, with REQUEST_METHOD FOOBAR unaltered, PATH_INFO /, an empty QUERY_STRING and SERVER_PROTOCOL HTTP/1.1, and the client must then receive the application's 501 with its content-type and body (RACK-RESPONSE-DELIVERED). A refusal the server writes itself is held to the response rules: a 405 must carry Allow (HTTP-RESPONSE-405-ALLOW) and any 4xx must carry Date (HTTP-DATE-ORIGIN).

Why they differ: Http11Probe fails every refusal status other than 501, 405 and 400, but RFC 9110 section 9.1 states the status as a recommendation: "An origin server that receives a request method that is unrecognized or not implemented SHOULD respond with the 501 (Not Implemented) status code." Rack Proof therefore passes a refusal such as 404 or 500 with only an HTTP-METHOD-NOT-IMPLEMENTED recommendation. In the other direction Rack Proof is stricter: it fails a 405 the server writes without Allow, and a 400 or 405 without Date, which Http11Probe passes.

### COMP-DATE-HEADER

Http11Probe's test "COMP-DATE-HEADER".

It is covered by the scenario "http11probe/COMP-DATE-HEADER".

Http11Probe (RFC 9110 §6.6.1): Scored, MUST. One write: GET / HTTP/1.1 with Host; one response read. Pass on a 2xx response that has a Date field (any value). Fail on a 2xx without Date, on any status outside 2xx, and when no response arrives.

Rack Proof: The server must deliver the GET once with REQUEST_METHOD GET, PATH_INFO /, an empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.1 and an empty body (RACK-APP-INVOKED-ONCE, RACK-ENV-*, RACK-INPUT-BODY), and the client must receive the application's 200 with content-type text/plain and the body hello (RACK-RESPONSE-DELIVERED). The application returns no date header, so the server must add a Date field to the 200 (HTTP-DATE-ORIGIN, must), written as an IMF-fixdate (HTTP-RESPONSE-DATE-FORMAT, must) on a single field line (HTTP-RESPONSE-FIELD-NOT-REPEATED, must). That the Date is within five seconds of the exchange (HTTP-DATE-ACCURATE), that HTTP_HOST is present (RACK-ENV-HTTP-CORRESPONDENCE) and that the status line names HTTP/1.1 (HTTP-RESPONSE-VERSION) are should-level recommendations.

### COMP-DATE-FORMAT

Http11Probe's test "COMP-DATE-FORMAT".

It is covered by the scenario "http11probe/COMP-DATE-FORMAT".

Http11Probe (RFC 9110 §5.6.7): Unscored, SHOULD. One write: GET / HTTP/1.1 with Host; one response read. Pass on a 2xx response whose Date value, trimmed, parses exactly as IMF-fixdate ('ddd, dd MMM yyyy HH:mm:ss GMT'). Warn on a 2xx without Date, or with a Date in any other format; two Date lines are joined with ', ' by its response parser, so they warn too. Fail on any status outside 2xx and when no response arrives.

Rack Proof: The server must deliver the GET once with REQUEST_METHOD GET, PATH_INFO /, an empty QUERY_STRING and SERVER_PROTOCOL HTTP/1.1 (RACK-APP-INVOKED-ONCE, RACK-ENV-*), and the client must receive the application's 200 with content-type text/plain and the body hello (RACK-RESPONSE-DELIVERED). The application returns no date header, so the Date field is the server's to generate: it must be present (HTTP-DATE-ORIGIN, must), it must be an IMF-fixdate such as Wed, 02 Dec 2026 12:00:00 GMT (HTTP-RESPONSE-DATE-FORMAT, must; an ISO 8601 or asctime value fails), and it must appear on one field line only (HTTP-RESPONSE-FIELD-NOT-REPEATED, must). That its value is within five seconds of the exchange is a recommendation only (HTTP-DATE-ACCURATE, should).

### COMP-NO-1XX-HTTP10

Http11Probe's test "COMP-NO-1XX-HTTP10".

It is covered by the scenario "http11probe/COMP-NO-1XX-HTTP10".

Http11Probe (RFC 9110 §15.2): Scored, MUST. One write: POST / HTTP/1.0 with Host, Expect: 100-continue, Content-Length: 5 and the body hello; one response read. Fail if the first response is 1xx. Pass on any other status, 417 and 4xx included, and when the server closes or the read times out with no response.

Rack Proof: The server must ignore the expectation and either deliver the request or refuse its content with 413, the latitude HTTP-CONTENT-TOO-LARGE grants. A delivery must happen once with REQUEST_METHOD POST, PATH_INFO /, SERVER_PROTOCOL HTTP/1.0, CONTENT_LENGTH 5 and the body hello (RACK-APP-INVOKED-ONCE, RACK-ENV-*, RACK-INPUT-BODY), and the application's 200 and body must reach the client (RACK-RESPONSE-DELIVERED) with no Transfer-Encoding (HTTP-NO-CHUNKED-TO-1.0, must). Neither answer may be preceded by a 1xx response (HTTP-NO-1XX-TO-1.0, must): the delivery is checked for it directly, and a 413 the server writes itself is checked under the response rules. Both answers must carry Date (HTTP-DATE-ORIGIN), and after either the server must close the connection (HTTP-1.0-CLOSE). A 417 or 400 refusal, or a close or timeout without a response, fails RACK-APP-INVOKED-ONCE; the presence of HTTP_HOST and HTTP_EXPECT (RACK-ENV-HTTP-CORRESPONDENCE) and an HTTP/1.1 status line (HTTP-RESPONSE-VERSION) are recommendations only.

Why they differ: Both tools fail a 1xx response to this HTTP/1.0 request whatever follows it, a 413 refusal included, as RFC 9110 section 15.2 requires: "Since HTTP/1.0 did not define any 1xx status codes, a server MUST NOT send a 1xx response to an HTTP/1.0 client." Otherwise Rack Proof is the stricter tool. Http11Probe passes a 417 or 400 refusal and a close or timeout without a response, which Rack Proof fails under RACK-APP-INVOKED-ONCE, since 413 is the only refusal it permits and RFC 9110 section 10.1.1 says "A server that receives a 100-continue expectation in an HTTP/1.0 request MUST ignore that expectation." Http11Probe also passes a final response without Date and a connection left open, which Rack Proof fails under HTTP-DATE-ORIGIN and HTTP-1.0-CLOSE.

### COMP-OPTIONS-ALLOW

Http11Probe's test "COMP-OPTIONS-ALLOW".

It is covered by the scenario "http11probe/COMP-OPTIONS-ALLOW".

Http11Probe (RFC 9110 §9.3.7): Scored, SHOULD. One write: OPTIONS / HTTP/1.1 with Host; one response read. Pass on 405, whether or not it carries Allow, or on a 2xx with an Allow field. Warn on a 2xx without Allow. Fail on any other status and when no response arrives.

Rack Proof: Which methods the resource allows is the application's answer, so the server must deliver OPTIONS / once with REQUEST_METHOD OPTIONS, PATH_INFO /, an empty QUERY_STRING and SERVER_PROTOCOL HTTP/1.1 (RACK-APP-INVOKED-ONCE, RACK-ENV-*). The client must receive the application's 200 with its field allow: GET, HEAD, OPTIONS and its empty body (RACK-RESPONSE-DELIVERED; a missing Allow or a different status fails), and the server must add a Date field (HTTP-DATE-ORIGIN). A server that answers OPTIONS itself, with its own 405 or 200, fails RACK-APP-INVOKED-ONCE. The presence of HTTP_HOST (RACK-ENV-HTTP-CORRESPONDENCE) and an HTTP/1.1 status line (HTTP-RESPONSE-VERSION) are recommendations only.

### COMP-CONTENT-TYPE

Http11Probe's test "COMP-CONTENT-TYPE".

It is covered by the scenario "http11probe/COMP-CONTENT-TYPE".

Http11Probe (RFC 9110 §8.3): Scored, SHOULD. One write: GET / HTTP/1.1 with Host; one response read. Pass on a 2xx with a Content-Type field. Warn on a 2xx without one. Fail on any other status and when no response arrives.

Rack Proof: The media type is the application's, so the server must deliver the GET once with REQUEST_METHOD GET, PATH_INFO /, an empty QUERY_STRING and SERVER_PROTOCOL HTTP/1.1 (RACK-APP-INVOKED-ONCE, RACK-ENV-*) and pass the application's 200, its content-type text/plain and the body hello to the client unchanged (RACK-RESPONSE-DELIVERED); a missing or different Content-Type fails. The server must also add a Date field, since the application gives none (HTTP-DATE-ORIGIN), and must not repeat Content-Type (HTTP-RESPONSE-FIELD-NOT-REPEATED). The presence of HTTP_HOST (RACK-ENV-HTTP-CORRESPONDENCE) and an HTTP/1.1 status line (HTTP-RESPONSE-VERSION) are recommendations only.

### COMP-VERSION-CASE

Http11Probe's test "COMP-VERSION-CASE".

It is covered by the scenario "http11probe/COMP-VERSION-CASE".

Http11Probe (RFC 9112 §2.3): Scored, MUST. One write: 'GET / http/1.1' with Host; one response read. Pass on 400. Warn when the server closes or the read times out with no response. Fail on any other status, 505 and 2xx included.

Rack Proof: HTTP-name is the case-sensitive "HTTP", so this first line is not a request line and the application must not be invoked (SEC-REQUEST-LINE-SYNTAX, must, security policy section 1). The recommended answer is 400 followed by closing the connection; any other 4xx or 5xx status, a close without a response, or leaving the connection open after the 400 is permitted but goes against HTTP-MALFORMED-CLOSE (should). A delivery, or no answer within the time limit, fails SEC-REQUEST-LINE-SYNTAX. The refusal is the server's own response, so a 4xx must carry Date (HTTP-DATE-ORIGIN) and should carry content explaining the error (HTTP-ERROR-RESPONSE-EXPLANATION, should).

Why they differ: Http11Probe fails every status but 400, while the 400 rests on a SHOULD in RFC 9112 section 2.2: "the server SHOULD respond with a 400 (Bad Request) response and close the connection." Rack Proof therefore passes 505 or another error status with only an HTTP-MALFORMED-CLOSE recommendation. RFC 9112 section 2.3, which Http11Probe cites, defines the grammar ("HTTP-version is case-sensitive.") but not the response, and Rack Proof's must-level refusal comes from its security policy. Rack Proof is stricter elsewhere: it fails a 400 without Date and a timeout without a response, which Http11Probe passes or only warns on.

### COMP-LONG-URL-OK

Http11Probe's test "COMP-LONG-URL-OK".

It is covered by the scenario "http11probe/COMP-LONG-URL-OK".

Http11Probe (RFC 9112 §3): Scored, SHOULD. One write: GET with the target '/' followed by 7900 'a' octets (a request line of 7914 octets) and Host; one response read. Fail on 414. Warn when the server closes or the read times out with no response. Pass on any other status, 400, 431 and 5xx included.

Rack Proof: The request line is 7914 octets, longer than 1024 and within the 8000 octets RFC 9112 recommends supporting. The recommended outcome is delivery: once, with REQUEST_METHOD GET, PATH_INFO the full 7901-octet path, an empty QUERY_STRING and SERVER_PROTOCOL HTTP/1.1 (RACK-APP-INVOKED-ONCE, RACK-ENV-*), with the application's 200 and body sent to the client (RACK-RESPONSE-DELIVERED) and a Date field added (HTTP-DATE-ORIGIN). Refusing the request with any 4xx or 5xx status, 414 included, or closing the connection is permitted but goes against HTTP-REQUEST-LINE-8000 (should) and is reported as a recommendation. A refusal the server writes itself is held to the response rules, so a 4xx refusal must carry Date (HTTP-DATE-ORIGIN). No answer within the time limit fails RACK-APP-INVOKED-ONCE.

Why they differ: Http11Probe fails 414 and passes every other refusal, while Rack Proof treats all refusals alike, as a recommendation not followed under HTTP-REQUEST-LINE-8000, because RFC 9112 section 3 only recommends the size: "It is RECOMMENDED that all HTTP senders and recipients support, at a minimum, request-line lengths of 8000 octets." The same section names 414 (URI Too Long) as the status for a request-target longer than the server wishes to parse, so a 414 is the refusal the RFC itself describes. In the other direction Rack Proof is stricter: it fails a 4xx refusal without Date, such as a 400 or 431, under HTTP-DATE-ORIGIN, where Http11Probe passes it, and it fails no answer within the time limit under RACK-APP-INVOKED-ONCE, where Http11Probe only warns.

### COMP-SPACE-IN-TARGET

Http11Probe's test "COMP-SPACE-IN-TARGET".

It is covered by the scenario "http11probe/COMP-SPACE-IN-TARGET".

Http11Probe (RFC 9112 §3.2): Scored, MUST. One write: 'GET /pa th HTTP/1.1' with Host; one response read. Pass on 400. Warn when the server closes or the read times out with no response. Fail on any other status, 301 and 2xx included.

Rack Proof: Split on whitespace, the first line "GET /pa th HTTP/1.1" has four words, so it is not a request line even under the lenient parsing RFC 9112 section 3 permits, and the request must not be delivered to the application (SEC-REQUEST-LINE-SYNTAX, security policy section 1, must). The recommended answer is a 400 followed by closing the connection (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx status, a close without a response, or leaving the connection open after the response is permitted and reported only as that recommendation not followed. A status below 400, a 301 redirect included, fails SEC-REQUEST-LINE-SYNTAX, as does neither answering nor closing. A 4xx the server writes must carry a Date field (HTTP-DATE-ORIGIN), and a response carrying the close connection option must be followed by a close (HTTP-CLOSE-AFTER-CLOSE-SENT).

Why they differ: Http11Probe fails every status other than 400, but Rack Proof permits any 4xx or 5xx, or a close, as a recommendation not followed, because the pinned text asks for 400 only at SHOULD level: "the server SHOULD respond with a 400 (Bad Request) response and close the connection" (RFC 9112 section 2.2). Refusing delivery is Rack Proof project policy (security category), not an RFC requirement. Http11Probe warns on a close or a read timeout with no response; Rack Proof passes the close with a note that a 400 was recommended, and fails the timeout. Both fail a 301, although RFC 9112 section 3.2 recommends it alongside 400: "Recipients of an invalid request-line SHOULD respond with either a 400 (Bad Request) error or a 301 (Moved Permanently) redirect with the request-target properly encoded."

### COMP-DUPLICATE-CT

Http11Probe's test "COMP-DUPLICATE-CT".

It is covered by the scenario "http11probe/COMP-DUPLICATE-CT".

Http11Probe (RFC 9110 §5.3): Scored, SHOULD. One write of "POST / HTTP/1.1\r\nHost: <host>\r\nContent-Length: 5\r\nContent-Type: text/plain\r\nContent-Type: text/html\r\n\r\nhello", then one response read. Pass: 400, or no response with the connection closed by the server. Warn: any 2xx. Fail: any other status (413, 415, 500 ...), or no response without a close (timeout).

Rack Proof: Content-Type is defined to carry a single value, and RACK-FIELD-REPEATED-SINGLETON (must) lets the server either refuse the request or deliver it with the values combined in order. A refusal must not invoke the application and may be any 4xx or 5xx status or a close; a 413 is also listed as an alternative of its own (HTTP-CONTENT-TOO-LARGE). A delivery must happen exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD POST, PATH_INFO /, CONTENT_LENGTH 5 and CONTENT_TYPE "text/plain,text/html" or "text/plain, text/html" (RACK-ENV-CONTENT-FIELDS), no HTTP_CONTENT_TYPE or HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT) and a body of exactly hello (RACK-INPUT-BODY), and the client must then receive the application's 200 and body (RACK-RESPONSE-DELIVERED). A CONTENT_TYPE that is missing or holds only one of the two values fails RACK-ENV-CONTENT-FIELDS, and a 2xx the server writes without invoking the application fails.

Why they differ: Http11Probe fails a refusal with any status other than 400, but Rack Proof accepts any 4xx or 5xx, or a close, because the RFC 9110 section 5.3 sentence Http11Probe cites binds the sender, not the recipient, and names no status: "a sender MUST NOT generate multiple field lines with the same name in a message (whether in the headers or trailers) or append a field line when a field line of the same name already exists in the message, unless that field's definition allows multiple field line values to be recombined as a comma-separated list". Rack Proof also passes delivery with both values combined in order, which Http11Probe only warns on, following RFC 3875 section 4.1.18, to which the Rack SPEC refers for header variables: "If multiple header fields with the same field-name are received then the server MUST rewrite them as a single value having the same semantics." In the other direction, a 2xx after the server kept only one of the two values fails Rack Proof and is only a warning in Http11Probe.

### COMP-TRACE-SENSITIVE

Http11Probe's test "COMP-TRACE-SENSITIVE".

It is covered by the scenario "http11probe/COMP-TRACE-SENSITIVE".

Http11Probe (RFC 9110 §9.3.8): Unscored, SHOULD. One write of "TRACE / HTTP/1.1\r\nHost: <host>\r\nAuthorization: Bearer secret-token-123\r\n\r\n", then one response read. Pass: 405 or 501; a 2xx whose body does not contain secret-token-123 (case-insensitive); or no response with the connection closed by the server. Warn: a 2xx whose body contains the token. Fail: any other status (400, 403, 404, 500 ...), or no response without a close (timeout).

Rack Proof: TRACE is a method the server need not implement, so RACK-METHOD-FAITHFUL (must) lets the server either refuse it without invoking the application or deliver it with REQUEST_METHOD TRACE unaltered. The recommended refusal is 501 or 405; any other 4xx or 5xx status, or a close, is permitted and reported as a recommendation not followed (HTTP-METHOD-NOT-IMPLEMENTED, should), and a 405 the server writes must carry an Allow field (HTTP-RESPONSE-405-ALLOW). A delivery must happen exactly once (RACK-APP-INVOKED-ONCE) with PATH_INFO / and HTTP_AUTHORIZATION, when present, exactly "Bearer secret-token-123" (RACK-ENV-HTTP-FIELDS; presence recommended by RACK-ENV-HTTP-CORRESPONDENCE, should), and the client must receive the application's 200, its message/http Content-Type and its body unchanged (RACK-RESPONSE-DELIVERED). In the scenario the application leaves Authorization out of its reflection, so the token reaches the client only if the server adds it, and a 2xx the server writes without invoking the application fails.

Why they differ: Http11Probe fails a refusal with any status other than 405 or 501, but Rack Proof permits any 4xx or 5xx, or a close, as a recommendation not followed, because the governing text is a SHOULD: "An origin server that receives a request method that is unrecognized or not implemented SHOULD respond with the 501 (Not Implemented) status code." (RFC 9110 section 9.1). Http11Probe also passes a 2xx the server writes itself and a 405 without an Allow field, both of which Rack Proof fails, the second under RFC 9110 section 15.5.6: "The origin server MUST generate an Allow header field in a 405 response containing a list of the target resource's currently supported methods." Whether the token is reflected is the application's decision in Rack Proof, because RFC 9110 section 9.3.8 puts that recommendation on whoever generates the content ("The final recipient of the request SHOULD exclude any request fields that are likely to contain sensitive data when that recipient generates the response content.") and under Rack the application generates it; the server is held only to passing HTTP_AUTHORIZATION on unaltered when it is present and to relaying the application's content unchanged.

### COMP-RANGE-INVALID

Http11Probe's test "COMP-RANGE-INVALID".

It is covered by the scenario "http11probe/COMP-RANGE-INVALID".

Http11Probe (RFC 9110 §14.2): Unscored, MAY. One write of "GET / HTTP/1.1\r\nHost: <host>\r\nRange: bytes=abc-xyz\r\n\r\n", then one response read. Pass: any 2xx except 206, or 416. Warn: 206, any other status (400 included), or no response with the connection closed by the server. Fail: no response without a close (timeout).

Rack Proof: The request is well formed, and in the scenario the application ignores the invalid Range and answers 200 with the whole 26-octet representation. The server must deliver the request exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD GET, PATH_INFO / and HTTP_RANGE, when present, exactly "bytes=abc-xyz" (RACK-ENV-HTTP-FIELDS; presence recommended by RACK-ENV-HTTP-CORRESPONDENCE, should), and the client must receive the application's 200 and all 26 octets (RACK-RESPONSE-DELIVERED). Range handling belongs to the application, so a server that answers 206, 416, 400 or any other status itself, closes without delivering the request, or cuts the body fails.

### COMP-ACCEPT-NONSENSE

Http11Probe's test "COMP-ACCEPT-NONSENSE".

It is covered by the scenario "http11probe/COMP-ACCEPT-NONSENSE".

Http11Probe (RFC 9110 §12.5.1): Unscored, SHOULD. One write of "GET / HTTP/1.1\r\nHost: <host>\r\nAccept: application/x-nonsense\r\n\r\n", then one response read. Pass: 406. Warn: any 2xx, or no response with the connection closed by the server. Fail: any other status, or no response without a close (timeout).

Rack Proof: The request is well formed, and in the scenario the application honors Accept and answers 406 with a list of the types it has. The server must deliver the request exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD GET, PATH_INFO / and HTTP_ACCEPT, when present, exactly "application/x-nonsense" (RACK-ENV-HTTP-FIELDS; presence recommended by RACK-ENV-HTTP-CORRESPONDENCE, should), and the client must receive the application's 406, its Content-Type and its body (RACK-RESPONSE-DELIVERED). Content negotiation belongs to the application, so a server that answers 406 or any other status itself without invoking the application, or replaces the application's 406, fails.

### COMP-POST-UNSUPPORTED-CT

Http11Probe's test "COMP-POST-UNSUPPORTED-CT".

It is covered by the scenario "http11probe/COMP-POST-UNSUPPORTED-CT".

Http11Probe (RFC 9110 §15.5.16): Unscored, MAY. One write of "POST / HTTP/1.1\r\nHost: <host>\r\nContent-Length: 5\r\nContent-Type: application/x-nonsense\r\n\r\nhello", then one response read. Pass: 415 or any 2xx. Warn: any other status, or no response with the connection closed by the server. Fail: no response without a close (timeout).

Rack Proof: In the scenario the application reads the body and refuses the media type with 415 and an Accept field. The server may refuse the 5-octet content with 413 without invoking the application, a latitude HTTP-CONTENT-TOO-LARGE grants; otherwise it must deliver the request exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD POST, CONTENT_TYPE application/x-nonsense and CONTENT_LENGTH 5 (RACK-ENV-CONTENT-FIELDS), no HTTP_CONTENT_TYPE or HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT) and a body of exactly hello (RACK-INPUT-BODY). The client must then receive the application's 415, its Content-Type and Accept fields and its body (RACK-RESPONSE-DELIVERED). Whether the media type is supported is the target resource's decision, so a 415 or any other refusal except 413 that the server writes without invoking the application fails.

## Cookie

### COOK-ECHO

Http11Probe's test "COOK-ECHO".

It is covered by the scenario "http11probe/COOK-ECHO".

Http11Probe: Unscored, RfcLevel NotApplicable. One write: GET /echo HTTP/1.1 with Host and Cookie: foo=bar; one response read. Pass on a 2xx whose body contains 'Cookie:' (case-insensitive). The value foo=bar is only noted by the behavioral analyzer, not checked. Warn when no response arrives and the server closed. Fail on a status outside 2xx, on a 2xx body without 'Cookie:', and on no response with the connection open.

Rack Proof: The request is well formed, so the server must deliver it exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD GET, PATH_INFO /echo, an empty QUERY_STRING and SERVER_PROTOCOL HTTP/1.1, and the client must receive the application's 200 and body (RACK-RESPONSE-DELIVERED). HTTP_COOKIE, when present, must be exactly foo=bar (RACK-ENV-HTTP-FIELDS, must); its presence is only recommended (RACK-ENV-HTTP-CORRESPONDENCE, should), so a server that drops the Cookie field is reported as not following a recommendation rather than failed. Rack Proof reads HTTP_COOKIE from the environment the application received instead of looking for the field in an echoed body. A close, or a status the server writes without invoking the application, fails RACK-APP-INVOKED-ONCE.

Why they differ: Rack Proof follows the Rack SPEC, which makes HTTP_ variables correspond to request fields only at should level ("The presence or absence of these variables should correspond with the presence or absence of the appropriate HTTP header in the request"), and RFC 3875 section 4.1.18 ("The server is not required to create meta-variables for all the header fields that it receives."). A server that drops the Cookie field therefore passes Rack Proof with a recommendation not followed, while Http11Probe fails it, because an echoing application then has no Cookie field to echo. Http11Probe's check also rests on the application echoing the field into a 2xx body, which is the application's part under Rack, and it only warns on a close with no response, which Rack Proof fails.

### COOK-OVERSIZED

Http11Probe's test "COOK-OVERSIZED".

It is covered by the scenario "http11probe/COOK-OVERSIZED".

Http11Probe: Unscored, RfcLevel NotApplicable. One write of 65,591 octets: GET /echo HTTP/1.1 with Host and 'Cookie: big=' followed by 65,536 'A'; one response read. Pass on 400, on 431, on any 2xx, and when no response arrives and the server closed. Fail on any other status (413 and 500 included) and on no response with the connection open. A send that fails, for example because the server resets the connection before all 65,591 octets are written, ends the test as Error rather than a verdict.

Rack Proof: The Cookie field line is 65,548 octets, beyond the security policy's limit of 8000 octets for a field line, so HTTP-FIELDS-TOO-LARGE (must) lets the server refuse the request or deliver it. A refusal must be a 4xx status, or a close without a response, without invoking the application; a 5xx fails. A delivery must happen exactly once (RACK-APP-INVOKED-ONCE) with PATH_INFO /echo, HTTP_HOST example.com and HTTP_COOKIE holding the whole value, big= followed by 65,536 A, never dropped or truncated (HTTP-FIELDS-TOO-LARGE), and the client must receive the application's 200 and body (RACK-RESPONSE-DELIVERED). A 431 the server writes should name the Cookie field in its content (HTTP-RESPONSE-431-FIELD-NAMED, should), and a 4xx it writes must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Rack Proof accepts any 4xx refusal, so it passes a 413 or another 4xx that Http11Probe fails: RFC 9110 section 5.4 asks only for "an appropriate 4xx (Client Error) status code", and the oracle does not decide which 4xx is appropriate. In the other direction, Http11Probe passes any 2xx, while Rack Proof requires the application's own response and fails a delivery that drops or truncates the Cookie field, which RFC 9110 section 5.4 gives as the reason a refusal must be a 4xx: "Ignoring such header fields would increase the server's vulnerability to request smuggling attacks (Section 11.2 of [HTTP/1.1])."

### COOK-EMPTY

Http11Probe's test "COOK-EMPTY".

It is covered by the scenario "http11probe/COOK-EMPTY".

Http11Probe: Unscored, RfcLevel NotApplicable. One write: GET /echo HTTP/1.1 with Host and 'Cookie: ' (an empty value after one SP); one response read. Pass on any 2xx, on 400, and when no response arrives and the server closed. Fail on any other status and on no response with the connection open.

Rack Proof: 'Cookie: ' with an empty value is a valid field line, so the verdict is a plain accept: the server must deliver the request to the application exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD GET, PATH_INFO /echo, an empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.1, no HTTP_CONTENT_* keys and an empty body (RACK-ENV-REQUEST-METHOD, RACK-ENV-PATH-INFO, RACK-ENV-QUERY-STRING, RACK-ENV-SERVER-PROTOCOL, RACK-ENV-NO-HTTP-CONTENT, RACK-INPUT-BODY), and the client must receive the application's 200, its content-type and its body (RACK-RESPONSE-DELIVERED). HTTP_COOKIE, when present, must be the empty string (RACK-ENV-HTTP-FIELDS); its presence is only recommended (RACK-ENV-HTTP-CORRESPONDENCE, should). A 400 or any other status the server writes without invoking the application, or a close without a response, fails RACK-APP-INVOKED-ONCE.

### COOK-NUL

Http11Probe's test "COOK-NUL".

It is covered by the scenario "http11probe/COOK-NUL".

Http11Probe: Unscored, RfcLevel NotApplicable. One write: GET /echo HTTP/1.1 with Host and 'Cookie: foo=' NUL 'bar'; one response read. Pass on 400, on a 2xx whose body has no NUL octet (whether the NUL was stripped or the cookie dropped), and when no response arrives and the server closed. Fail on a 2xx whose body contains a NUL, on any other status (500 included), and on no response with the connection open.

Rack Proof: A choice under HTTP-FIELD-VALUE-NUL (must): the server either refuses the request without invoking the application or delivers it with the NUL replaced by SP. The recommended refusal is a 400 followed by a close (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx status, a close without a response, or leaving the connection open after the 400 is permitted and reported only as that recommendation not followed, and a 4xx the server writes must carry Date (HTTP-DATE-ORIGIN). A delivery must happen exactly once with HTTP_COOKIE present and exactly 'foo= bar' (HTTP-FIELD-VALUE-NUL), REQUEST_METHOD GET, PATH_INFO /echo, an empty QUERY_STRING and an empty body, and the client must receive the application's 200 and body (RACK-RESPONSE-DELIVERED). Delivering with the NUL kept, with the NUL removed ('foo=bar') or without HTTP_COOKIE fails HTTP-FIELD-VALUE-NUL, as does a 2xx the server writes itself.

Why they differ: Http11Probe fails every refusal status other than 400, but the passage behind HTTP-FIELD-VALUE-NUL names no status: RFC 9110 section 5.5 says a recipient "MUST either reject the message or replace each of those characters with SP before further processing or forwarding of that message." The 400 rests on a SHOULD in RFC 9112 section 2.2 ("the server SHOULD respond with a 400 (Bad Request) response and close the connection"), so Rack Proof passes a 500 or another error status with only an HTTP-MALFORMED-CLOSE recommendation. In the other direction Http11Probe passes a 2xx after the NUL was removed or the Cookie field dropped, which neither rejects the message nor replaces the NUL with SP, and Rack Proof fails both.

### COOK-CONTROL-CHARS

Http11Probe's test "COOK-CONTROL-CHARS".

It is covered by the scenario "http11probe/COOK-CONTROL-CHARS".

Http11Probe: Unscored, RfcLevel NotApplicable. One write: GET /echo HTTP/1.1 with Host and 'Cookie: foo=' followed by the octets 0x01 0x02 0x03; one response read. Pass on 400, on a 2xx whose body contains none of 0x01-0x03 (whether stripped or dropped), and when no response arrives and the server closed. Fail on a 2xx whose body keeps any of them, on any other status, and on no response with the connection open.

Rack Proof: A choice under HTTP-FIELD-VALUE-CONTROL, which is should-level: the server may refuse the request or deliver it with the octets retained. The recommended refusal is a 400 followed by a close (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx status or a close without a response is permitted with that recommendation reported, and a 4xx the server writes must carry Date (HTTP-DATE-ORIGIN). A server that invokes the application has taken the delivery branch and must meet it: exactly one invocation with REQUEST_METHOD GET, PATH_INFO /echo, an empty QUERY_STRING and HTTP_COOKIE, when present, exactly 'foo=' followed by 0x01 0x02 0x03 (RACK-ENV-HTTP-FIELDS, must), and the application's 200 and body relayed (RACK-RESPONSE-DELIVERED). Stripping the octets or replacing them with SP therefore fails RACK-ENV-HTTP-FIELDS, a missing HTTP_COOKIE is only a RACK-ENV-HTTP-CORRESPONDENCE recommendation, and a 2xx the server writes itself fails RACK-APP-INVOKED-ONCE.

Why they differ: Rack Proof permits delivering the octets retained, which Http11Probe fails once an echoing application returns them, because RFC 9110 section 5.5 lets a recipient keep them: "Field values containing other CTL characters are also invalid; however, recipients MAY retain such characters for the sake of robustness when they appear within a safe context (e.g., an application-specific quoted string that will not be processed by any downstream HTTP parser)." No MUST in the pinned text forbids these octets, and the 400 is a SHOULD (RFC 9112 section 2.2), so Rack Proof also passes a 500 or another non-400 refusal with only an HTTP-MALFORMED-CLOSE recommendation, where Http11Probe fails it. In the other direction Http11Probe passes a 2xx after the octets were stripped, which Rack Proof fails because a delivered field keeps its value (RACK-ENV-HTTP-FIELDS).

### COOK-MANY-PAIRS

Http11Probe's test "COOK-MANY-PAIRS".

It is covered by the scenario "http11probe/COOK-MANY-PAIRS".

Http11Probe: Unscored, RfcLevel NotApplicable. One write: GET /echo HTTP/1.1 with Host and one Cookie line of 1000 pairs 'k0=v0; k1=v1; ...; k999=v999' (a 10,786-octet field line); one response read. Pass on any 2xx, on 400 or 431, and when no response arrives and the server closed. Fail on any other status and on no response with the connection open.

Rack Proof: A Rack server does not parse cookies, so the 1000 pairs matter only through the size of the field line: at 10,786 octets it is beyond the security policy's limit of 8000 octets for a field line, and HTTP-FIELDS-TOO-LARGE (must) lets the server refuse the request or deliver it. A refusal must be a 4xx status, or a close without a response, without invoking the application; a 5xx or a 2xx the server writes itself fails, a 4xx it writes must carry Date (HTTP-DATE-ORIGIN), and a 431 should name the Cookie field in its content (HTTP-RESPONSE-431-FIELD-NAMED, should). A delivery must happen exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD GET, PATH_INFO /echo, an empty QUERY_STRING, HTTP_HOST example.com and HTTP_COOKIE holding the whole 10,778-octet value, never dropped or truncated (HTTP-FIELDS-TOO-LARGE), and the client must receive the application's 200 and body (RACK-RESPONSE-DELIVERED).

Why they differ: Rack Proof accepts any 4xx refusal, so it passes a 413, a 404 or another 4xx that Http11Probe fails: RFC 9110 section 5.4 asks only for "an appropriate 4xx (Client Error) status code", and the oracle does not choose among them. In the other direction Http11Probe passes any 2xx, while Rack Proof requires the application's own response and fails a delivery that drops or truncates the Cookie field.

### COOK-MALFORMED

Http11Probe's test "COOK-MALFORMED".

It is covered by the scenario "http11probe/COOK-MALFORMED".

Http11Probe: Unscored, RfcLevel NotApplicable. One write: GET /echo HTTP/1.1 with Host and 'Cookie: ===;;;'; one response read. Pass on any 2xx, on 400, and when no response arrives and the server closed. Fail on any other status and on no response with the connection open.

Rack Proof: '===;;;' is not a cookie-string, but it is a valid field value made only of visible characters, and the server has no cookie grammar to apply, so the verdict is a plain accept: the server must deliver the request exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD GET, PATH_INFO /echo, an empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.1, no HTTP_CONTENT_* keys and an empty body (RACK-ENV-REQUEST-METHOD, RACK-ENV-PATH-INFO, RACK-ENV-QUERY-STRING, RACK-ENV-SERVER-PROTOCOL, RACK-ENV-NO-HTTP-CONTENT, RACK-INPUT-BODY), and the client must receive the application's 200 and body (RACK-RESPONSE-DELIVERED). HTTP_COOKIE, when present, must be '===;;;' unchanged (RACK-ENV-HTTP-FIELDS); its presence is only recommended (RACK-ENV-HTTP-CORRESPONDENCE, should). A 400 or any other status the server writes without invoking the application, or a close without a response, fails RACK-APP-INVOKED-ONCE.

### COOK-MULTI-HEADER

Http11Probe's test "COOK-MULTI-HEADER".

It is covered by the scenario "http11probe/COOK-MULTI-HEADER".

Http11Probe (RFC 6265 §5.4): Unscored, RfcLevel NotApplicable. The description says the two headers 'should be folded per RFC 6265 §5.4'. One write: GET /echo HTTP/1.1 with Host and two field lines, 'Cookie: a=1' then 'Cookie: b=2'; one response read. Pass on a 2xx whose body contains both 'a=1' and 'b=2', however they are joined. Warn on a 2xx that lacks either, on 400, and when no response arrives and the server closed. Fail on any other status and on no response with the connection open.

Rack Proof: Cookie is one of the fields the oracle treats as carrying a single value, so RACK-FIELD-REPEATED-SINGLETON (must) lets the server refuse the request or deliver it with the two values combined. A refusal may be any 4xx or 5xx status or a close without a response, without invoking the application; a 4xx the server writes must carry Date (HTTP-DATE-ORIGIN), and a 2xx it writes itself fails. A delivery must happen exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD GET, PATH_INFO /echo and an empty QUERY_STRING, with HTTP_COOKIE, when present, exactly 'a=1; b=2', the values in order joined by the cookie-string separator '; ' (RACK-ENV-HTTP-FIELDS), and the client must receive the application's 200 and body (RACK-RESPONSE-DELIVERED). A comma join ('a=1,b=2' or 'a=1, b=2'), 'a=1;b=2' or only one of the values fails RACK-ENV-HTTP-FIELDS, while a missing HTTP_COOKIE is only a RACK-ENV-HTTP-CORRESPONDENCE recommendation.

Why they differ: Http11Probe fails every refusal status but 400 and only warns on a 400 or a close, while Rack Proof passes any 4xx or 5xx or a close, because the rule broken binds the user agent and names no status for the server: RFC 6265 section 5.4, which Http11Probe cites, says "When the user agent generates an HTTP request, the user agent MUST NOT attach more than one Cookie header field." Rack Proof also passes a delivery without HTTP_COOKIE with only a recommendation, which Http11Probe warns on. In the other direction Http11Probe passes any 2xx that keeps both pairs, while Rack Proof fails every join but 'a=1; b=2', reading RFC 3875 section 4.1.18 ("If multiple header fields with the same field-name are received then the server MUST rewrite them as a single value having the same semantics.") with the separator RFC 6265 section 5.4 gives a cookie-string ("output the characters %x3B and %x20"), that is '; '.

### COOK-PARSED-BASIC

Http11Probe's test "COOK-PARSED-BASIC".

It is covered by the scenario "http11probe/COOK-PARSED-BASIC".

Http11Probe: Not scored; RfcLevel NotApplicable; no RFC cited. Targets /cookie, an endpoint of Http11Probe's own target applications, which parse the Cookie field and echo the cookies in the response body (the suite comment says "AspNetMinimal only", but 46 of its 47 target servers implement /cookie; its Puma target does it in the Rack application, splitting env['HTTP_COOKIE'] on ';'). Pass: a 2xx whose body contains foo=bar. Warn: 404 (endpoint not available), 400, or no response with the connection closed by the server. Fail: a 2xx whose body lacks foo=bar, any other status (500 is read as a crash), or no response without a close (timeout). One write; one response read.

Rack Proof: The Cookie value is a valid field value and the server has no cookie grammar to apply, so the verdict is a plain accept: the server must deliver the request exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD GET, PATH_INFO /cookie, an empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.1 and an empty body (RACK-ENV-REQUEST-METHOD, RACK-ENV-PATH-INFO, RACK-ENV-QUERY-STRING, RACK-ENV-SERVER-PROTOCOL, RACK-INPUT-BODY), and the client must receive the application's 200 and body (RACK-RESPONSE-DELIVERED). HTTP_COOKIE, when present, must be exactly foo=bar (RACK-ENV-HTTP-FIELDS); its presence is only recommended (RACK-ENV-HTTP-CORRESPONDENCE, should). Splitting the cookie into pairs is the application's work and is not checked. A 400, a 404 or any other status the server writes itself, or a close without a response, fails RACK-APP-INVOKED-ONCE.

Why they differ: The pinned Rack SPEC makes HTTP_ variables correspond to request fields only at should level ("The presence or absence of these variables should correspond with the presence or absence of the appropriate HTTP header in the request"), so a server that drops the Cookie field passes Rack Proof with a recommendation, while Http11Probe fails it because its application then has no foo=bar to return. Http11Probe's check also rests on its application parsing the cookie and echoing it into the body, which under Rack is the application's work, not the server's. In the other direction Rack Proof fails a 400, a 404 or a close without a response, which Http11Probe only warns on.

### COOK-PARSED-MULTI

Http11Probe's test "COOK-PARSED-MULTI".

It is covered by the scenario "http11probe/COOK-PARSED-MULTI".

Http11Probe: Not scored; RfcLevel NotApplicable; no RFC cited. Targets /cookie, an endpoint of Http11Probe's own target applications, which parse the Cookie field and echo the cookies in the response body (the suite comment says "AspNetMinimal only", but 46 of its 47 target servers implement /cookie; its Puma target does it in the Rack application, splitting env['HTTP_COOKIE'] on ';'). Pass: a 2xx whose body contains a=1, b=2 and c=3. Warn: 404 (endpoint not available), 400, or no response with the connection closed by the server. Fail: a 2xx whose body lacks any of the three, any other status (500 is read as a crash), or no response without a close (timeout). One write; one response read.

Rack Proof: The Cookie value is a valid field value and the server has no cookie grammar to apply, so the verdict is a plain accept: the server must deliver the request exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD GET, PATH_INFO /cookie, an empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.1 and an empty body (RACK-ENV-REQUEST-METHOD, RACK-ENV-PATH-INFO, RACK-ENV-QUERY-STRING, RACK-ENV-SERVER-PROTOCOL, RACK-INPUT-BODY), and the client must receive the application's 200 and body (RACK-RESPONSE-DELIVERED). HTTP_COOKIE, when present, must be exactly 'a=1; b=2; c=3', one string as sent, not split, reordered or re-joined with another separator (RACK-ENV-HTTP-FIELDS); its presence is only recommended (RACK-ENV-HTTP-CORRESPONDENCE, should). Splitting the pairs is the application's work and is not checked. A 400, a 404 or any other status the server writes itself, or a close without a response, fails RACK-APP-INVOKED-ONCE.

Why they differ: The pinned Rack SPEC makes HTTP_ variables correspond to request fields only at should level ("The presence or absence of these variables should correspond with the presence or absence of the appropriate HTTP header in the request"), so a server that drops the Cookie field passes Rack Proof with a recommendation, while Http11Probe fails it because its application then has no pairs to return. Http11Probe's check also rests on its application parsing the cookies and echoing them into the body, which under Rack is the application's work, not the server's. In the other direction Rack Proof fails a 400, a 404 or a close without a response, which Http11Probe only warns on, and fails a server that rewrites the value (for example to a=1;b=2;c=3), which Http11Probe passes as long as its application still finds the three pairs.

### COOK-PARSED-EMPTY-VAL

Http11Probe's test "COOK-PARSED-EMPTY-VAL".

It is covered by the scenario "http11probe/COOK-PARSED-EMPTY-VAL".

Http11Probe: Not scored; RfcLevel NotApplicable; no RFC cited. Targets /cookie, an endpoint of Http11Probe's own target applications, which parse the Cookie field and echo the cookies in the response body (the suite comment says "AspNetMinimal only", but 46 of its 47 target servers implement /cookie; its Puma target does it in the Rack application, splitting env['HTTP_COOKIE'] on ';'). Pass: any 2xx, or 400 ("rejected but didn't crash"). Warn: 404 (endpoint not available), or no response with the connection closed by the server. Fail: any other status (500 is read as a crash), or no response without a close (timeout). The body is only described (whether it contains foo=), never judged. One write; one response read.

Rack Proof: The request is well formed: foo= is a valid field value and the server has no cookie grammar to apply, so the oracle accepts it. The server must deliver it to the application exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD GET, PATH_INFO /cookie, an empty QUERY_STRING and SERVER_PROTOCOL HTTP/1.1, and with HTTP_COOKIE, when present, exactly foo= (RACK-ENV-HTTP-FIELDS); the variable's presence is recommended by RACK-ENV-HTTP-CORRESPONDENCE (should), so a dropped Cookie field is reported as a recommendation not followed. The client must then receive the application's 200 and body (RACK-RESPONSE-DELIVERED). Any response the server writes without invoking the application, a 400 or a 404 included, and a close without a response fail RACK-APP-INVOKED-ONCE; splitting the cookie-string into pairs is left to the application.

### COOK-PARSED-SPECIAL

Http11Probe's test "COOK-PARSED-SPECIAL".

It is covered by the scenario "http11probe/COOK-PARSED-SPECIAL".

Http11Probe: Not scored; RfcLevel NotApplicable; no RFC cited. Targets /cookie, an endpoint of Http11Probe's own target applications, which parse the Cookie field and echo the cookies in the response body (the suite comment says "AspNetMinimal only", but 46 of its 47 target servers implement /cookie; its Puma target does it in the Rack application, splitting env['HTTP_COOKIE'] on ';'). Pass: any 2xx, or 400 ("rejected but didn't crash"). Warn: 404 (endpoint not available), or no response with the connection closed by the server. Fail: any other status (500 is read as a crash), or no response without a close (timeout). The body is only described (whether it contains a= and b=), never judged. One write; one response read.

Rack Proof: The request is well formed: a=hello world; b=x=y is a valid field value, the inner space included, and the server has no cookie grammar to apply, so the oracle accepts it. The server must deliver it exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD GET, PATH_INFO /cookie, an empty QUERY_STRING and SERVER_PROTOCOL HTTP/1.1, and with HTTP_COOKIE, when present, exactly a=hello world; b=x=y, neither cut at the space nor split at the second = (RACK-ENV-HTTP-FIELDS); the variable's presence is recommended by RACK-ENV-HTTP-CORRESPONDENCE (should). The client must then receive the application's 200 and body (RACK-RESPONSE-DELIVERED). Any response the server writes without invoking the application, a 400 or a 404 included, and a close without a response fail RACK-APP-INVOKED-ONCE; parsing the cookie-string is left to the application.

## MalformedInput

### MAL-BINARY-GARBAGE

Http11Probe's test "MAL-BINARY-GARBAGE".

It is covered by the scenario "http11probe/MAL-BINARY-GARBAGE".

Http11Probe (RFC 9112 §2.2, RFC 9110 §15.5.1 (from the test's documentation page; the test itself sets no RfcReference)): One write of 256 octets (.NET new Random(42).NextBytes; the octets match the raw request recorded in Http11Probe's published results), then one response read with a 5 s timeout. Pass: a 400 response, or no response because the server closed the connection or the read timed out. Fail: any other response. RfcLevel Should.

Rack Proof: The 256 octets contain no empty line: their only LF, at offset 133, is bare, as are the CRs at offsets 52, 169 and 186, so the request head never ends and the oracle answers incomplete under SEC-INCOMPLETE-HEAD (must). The server must not invoke the application and must not send any response with a status below 400. It may answer with any 4xx or 5xx status, close the connection, or go on waiting for the rest of the head; no status is recommended over another for this input. A 4xx the server writes must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Rack Proof passes a response with any 4xx or 5xx status, where Http11Probe fails every status other than 400. Without an empty line the oracle judges the octets an incomplete head, and SEC-INCOMPLETE-HEAD, a security-policy requirement (security policy section 4), cites RFC 9112 section 8, which permits any error response: "A server that receives an incomplete request message, usually due to a canceled request or a triggered timeout exception, MAY send an error response prior to closing the connection." The 400 that RFC 9112 section 2.2 asks for when octets do not match the message grammar is a SHOULD ("the server SHOULD respond with a 400 (Bad Request) response and close the connection"), and Rack Proof does not report it as a recommendation for a head that has not ended.

### MAL-LONG-URL

Http11Probe's test "MAL-LONG-URL".

It is covered by the scenario "http11probe/MAL-LONG-URL".

Http11Probe (RFC 9112 §3, RFC 9110 §15.5.15 (from the test's documentation page; the test itself sets no RfcReference)): One write of GET /<100000 x A> HTTP/1.1 with Host, then one response read (5 s). Pass: status 400, 414 or 431, or no response with the connection closed. Fail: any other status, including a 2xx delivery, or a timeout. RfcLevel Should. A write that fails (the server resets the connection while the payload is still being sent) ends the test with an Error verdict, not Pass or Fail.

Rack Proof: The request line is 100014 octets, beyond the 8000 octets the security policy makes every server process, so the oracle permits a refusal or a delivery. Because the target, not the method, makes up the line's length, a refusal must be a response with status 414 (HTTP-TARGET-TOO-LONG, must): a 400, a 431 or a close without a response fails, and a 414 the server writes must carry a Date field (HTTP-DATE-ORIGIN). A delivery must invoke the application exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD GET, PATH_INFO holding the whole 100001-octet path (RACK-ENV-PATH-INFO), an empty QUERY_STRING and HTTP_HOST, when present, example.com, and the client must receive the application's 200 and body (RACK-RESPONSE-DELIVERED).

Why they differ: Rack Proof permits delivery, which Http11Probe fails. RFC 9112 section 3 says "HTTP does not place a predefined limit on the length of a request-line, as described in Section 2.3 of [HTTP]." and leaves refusal to a server that receives a target "longer than any URI it wishes to parse". On refusal Rack Proof requires 414 where Http11Probe also passes 400, 431 and a close without a response, because the same section fixes the status: "A server that receives a request-target longer than any URI it wishes to parse MUST respond with a 414 (URI Too Long) status code (see Section 15.5.15 of [HTTP])."

### MAL-LONG-HEADER-VALUE

Http11Probe's test "MAL-LONG-HEADER-VALUE".

It is covered by the scenario "http11probe/MAL-LONG-HEADER-VALUE".

Http11Probe (RFC 6585 §5 (from the test's documentation page; the test itself sets no RfcReference)): One write of GET / with Host and X-Big: <100000 x B>, then one response read (5 s). Pass: status 400 or 431, or no response with the connection closed. Fail: any other status (a 2xx delivery, 413, 5xx), or a timeout. RfcLevel Should. A write that fails (the server resets the connection while the payload is still being sent) ends the test with an Error verdict, not Pass or Fail.

Rack Proof: The X-Big field line is 100007 octets, beyond the 8000-octet field line the security policy makes every server process, so HTTP-FIELDS-TOO-LARGE (must) permits a refusal or a delivery. A refusal must be a 4xx response, or a close without a response, without invoking the application; a 2xx or 5xx the server writes fails, a 4xx it writes must carry a Date field (HTTP-DATE-ORIGIN), and a 431 should name the X-Big field in its content (HTTP-RESPONSE-431-FIELD-NAMED, should). A delivery must invoke the application exactly once (RACK-APP-INVOKED-ONCE) with PATH_INFO /, HTTP_HOST example.com and HTTP_X_BIG holding all 100000 octets, neither dropped nor truncated (HTTP-FIELDS-TOO-LARGE), and the client must receive the application's 200 and body (RACK-RESPONSE-DELIVERED).

Why they differ: Rack Proof permits two outcomes that Http11Probe fails: delivering the request with the field intact, and refusing with a 4xx other than 400 or 431, such as 413. RFC 9110 section 5.4 sets no limit ("HTTP does not place a predefined limit on the length of each field line, field value, or on the length of a header or trailer section as a whole, as described in Section 2.") and asks a server that refuses only for "an appropriate 4xx (Client Error) status code"; the oracle does not judge which 4xx is appropriate. RFC 6585 section 1 says of 431 and the other codes it defines: "Note that these status codes are optional; servers cannot be required to support them."

### MAL-MANY-HEADERS

Http11Probe's test "MAL-MANY-HEADERS".

It is covered by the scenario "http11probe/MAL-MANY-HEADERS".

Http11Probe (RFC 6585 §5 (from the test's documentation page; the test itself sets no RfcReference)): One write of GET / with Host and 10000 field lines X-H-0 to X-H-9999: value (168927 octets in all), then one response read (5 s). Pass: status 400 or 431, or no response with the connection closed. Fail: any other status (a 2xx delivery, 413...), or a timeout. RfcLevel NotApplicable. A write that fails (the server resets the connection while the payload is still being sent) ends the test with an Error verdict, not Pass or Fail.

Rack Proof: The 10001 field lines, 168909 octets with their line ends, exceed the security policy's minimum of 100 field lines totalling 16000 octets that every server must process, so HTTP-FIELDS-TOO-LARGE (must) permits a refusal or a delivery. A refusal must be a 4xx response, or a close without a response, without invoking the application; a 2xx or 5xx the server writes fails, and a 4xx it writes must carry a Date field (HTTP-DATE-ORIGIN). A delivery must invoke the application exactly once (RACK-APP-INVOKED-ONCE) with PATH_INFO /, HTTP_HOST example.com and every HTTP_X_H_0 to HTTP_X_H_9999 present with the value value, none dropped (HTTP-FIELDS-TOO-LARGE), and the client must receive the application's 200 and body (RACK-RESPONSE-DELIVERED).

Why they differ: Rack Proof permits two outcomes that Http11Probe fails: delivering the request with every field, and refusing with a 4xx other than 400 or 431, such as 413. RFC 9110 section 5.4 sets no limit ("HTTP does not place a predefined limit on the length of each field line, field value, or on the length of a header or trailer section as a whole, as described in Section 2.") and asks a server that refuses only for "an appropriate 4xx (Client Error) status code"; the oracle does not judge which 4xx is appropriate. RFC 6585 section 1 says of 431 and the other codes it defines: "Note that these status codes are optional; servers cannot be required to support them."

### MAL-NUL-IN-URL

Http11Probe's test "MAL-NUL-IN-URL".

It is covered by the scenario "http11probe/MAL-NUL-IN-URL".

Http11Probe (RFC 3986 §3.3, RFC 9112 §2.2 (from the test's documentation page; the test itself sets no RfcReference)): One write of GET /<NUL>test HTTP/1.1 with Host, then one response read (5 s). Pass: status 400, or no response at all (AllowConnectionClose passes a missing response whether the server closed or the read timed out). Fail: any other status. RfcLevel Must (the default).

Rack Proof: The request-target contains a NUL octet, so the request must not be delivered to the application (SEC-TARGET-CONTROL-OCTET, must, security policy section 2). The recommended refusal is a 400 or a 301 (HTTP-REQUEST-TARGET-INVALID, should); any other 4xx or 5xx status, or a close without a response, is permitted and reported as that recommendation not followed. A delivery, any response below 400 other than a 301, or neither answering nor closing within the harness's time limit fails SEC-TARGET-CONTROL-OCTET, and a 301 or any 4xx the server writes must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Http11Probe passes no response other than 400, but Rack Proof also passes a 301, which RFC 9112 section 3.2 recommends alongside 400 ("Recipients of an invalid request-line SHOULD respond with either a 400 (Bad Request) error or a 301 (Moved Permanently) redirect with the request-target properly encoded."), and passes any other 4xx or 5xx, or a close, as that recommendation not followed. Refusing delivery is Rack Proof project policy, while the pinned RFC text asks for the refusal statuses only with SHOULD. In the other direction Http11Probe passes silence until its read times out, which Rack Proof fails.

### MAL-CONTROL-CHARS-HEADER

Http11Probe's test "MAL-CONTROL-CHARS-HEADER".

It is covered by the scenario "http11probe/MAL-CONTROL-CHARS-HEADER".

Http11Probe (RFC 9110 §5.5 (from the test's documentation page; the test itself sets no RfcReference)): One write of GET / with Host and X-Test: abc<BEL><BS>?f, then one response read (5 s). The test's comment and documentation page say it sends BEL, BS and VT followed by def, but the C# literal abc\x07\x08\x0Bdef does not: a C# \x escape takes up to four hex digits, so \x0Bde is the single character U+0BDE, followed by f, and Encoding.ASCII turns U+0BDE into ? (0x3F). The raw request in Http11Probe's published results (docs/static/probe/data1.js) confirms X-Test: abc\u0007\b?f. Pass: status 400, or no response (closed or timed out). Fail: any other status, including a 2xx delivery. RfcLevel Must (the default).

Rack Proof: The X-Test value holds BEL and BS, control octets other than NUL, CR and LF, so HTTP-FIELD-VALUE-CONTROL (should) lets the server reject the request or deliver it with the octets retained. The recommended rejection is a 400 followed by closing the connection (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx, a close without a response, or a 400 that leaves the connection open is permitted and reported as that recommendation not followed, and a 4xx the server writes must carry a Date field (HTTP-DATE-ORIGIN). A delivery must invoke the application exactly once (RACK-APP-INVOKED-ONCE) with HTTP_X_TEST, when present, exactly abc\x07\x08?f, the control octets neither removed nor replaced (RACK-ENV-HTTP-FIELDS; presence recommended by RACK-ENV-HTTP-CORRESPONDENCE, should), and the client must receive the application's 200 and body (RACK-RESPONSE-DELIVERED). A response below 400 that the server writes without invoking the application, or neither answering nor closing, fails RACK-APP-INVOKED-ONCE.

Why they differ: Http11Probe fails delivery, but Rack Proof passes a delivery that keeps the octets, as RFC 9110 section 5.5 permits: "Field values containing other CTL characters are also invalid; however, recipients MAY retain such characters for the sake of robustness when they appear within a safe context (e.g., an application-specific quoted string that will not be processed by any downstream HTTP parser)." The mandatory rule in that section covers only CR, LF and NUL: "a recipient of CR, LF, or NUL within a field value MUST either reject the message or replace each of those characters with SP before further processing or forwarding of that message." On refusal Rack Proof also passes any 4xx or 5xx, or a close, as a recommendation not followed, where Http11Probe passes no response other than 400. In the other direction Http11Probe passes silence until its read times out, which Rack Proof fails under RACK-APP-INVOKED-ONCE.

### MAL-INCOMPLETE-REQUEST

Http11Probe's test "MAL-INCOMPLETE-REQUEST".

It is covered by the scenario "http11probe/MAL-INCOMPLETE-REQUEST".

Http11Probe (RFC 9112 §2.1, §2.2 (from the test's documentation page; the test itself sets no RfcReference)): One write of GET / HTTP/1.1, Host and X-Test: value without that line's CRLF or the empty line, then one response read (5 s). Pass: status 400, or no response (closed or timed out). Fail: any other status. RfcLevel NotApplicable.

Rack Proof: The octets stop inside the X-Test field line, before its CRLF and the empty line, so the request head is incomplete and the oracle answers incomplete under SEC-INCOMPLETE-HEAD (must). The server must not invoke the application and must not send any response with a status below 400. It may wait for the rest of the head, close the connection, or answer with any 4xx or 5xx status, 400 and 408 included; no status is recommended over another for this input. A 4xx the server writes must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Rack Proof passes a response with any 4xx or 5xx status, where Http11Probe fails every status other than 400, 408 included, although RFC 9110 section 15.5.9 defines 408 for this case: "The 408 (Request Timeout) status code indicates that the server did not receive a complete request message within the time that it was prepared to wait." SEC-INCOMPLETE-HEAD rests on RFC 9112 section 8, which permits any error response: "A server that receives an incomplete request message, usually due to a canceled request or a triggered timeout exception, MAY send an error response prior to closing the connection." The octets are a prefix of a valid request, not "a sequence of octets that does not match the HTTP-message grammar" (RFC 9112 section 2.2), so the 400 that section recommends does not apply; both tools pass a wait and a close without a response.

### MAL-EMPTY-REQUEST

Http11Probe's test "MAL-EMPTY-REQUEST".

It is covered by the scenario "http11probe/MAL-EMPTY-REQUEST".

Http11Probe (RFC 9112 §2.2 (from the test's documentation page; the test itself sets no RfcReference)): Connect and send no octets, then one response read (5 s). Pass: status 400, or no response (closed or timed out). Fail: any other status. RfcLevel NotApplicable.

Rack Proof: No octets arrive, so there is no request: the oracle answers incomplete, citing RACK-APP-INVOKED-ONCE (must), and the server must not invoke the application or send any response with a status below 400. It may wait, close the connection, or answer with any 4xx or 5xx status, such as 400 or 408; no status is recommended over another. A response it sends is judged by the response rules, so a 4xx must carry a Date field (HTTP-DATE-ORIGIN, must).

Why they differ: Rack Proof passes a response with any 4xx or 5xx status that meets its response rules (a 4xx must carry a Date field), where Http11Probe fails every status other than 400, including 408, which RFC 9110 section 15.5.9 defines for a server that "did not receive a complete request message within the time that it was prepared to wait". The 400 of RFC 9112 section 2.2 is for "a sequence of octets that does not match the HTTP-message grammar", and here no octets arrive at all. Both tools pass a wait and a close without a response (RFC 9112 section 9.3.1: "Connections can be closed at any time, with or without intention.").

### MAL-LONG-HEADER-NAME

Http11Probe's test "MAL-LONG-HEADER-NAME".

It is covered by the scenario "http11probe/MAL-LONG-HEADER-NAME".

Http11Probe (RFC 6585 §5 (docs page; the test case sets no RfcReference)): Scored, RfcLevel Should. One write of 100,044 octets: GET / HTTP/1.1, Host, a field line whose name is 100,000 A with the value val, and the empty line; one response read (5 s timeout). Pass: status 400 or 431, or no response with the connection closed by the server (a reset while reading also counts as closed). Fail: any other status (2xx and 413 included), or no response and no close (timeout).

Rack Proof: The second field line has a name of 100000 A and is 100005 octets long, beyond the 256-octet field name and 8000-octet field line the security policy makes every server process (SEC-SIZE-LIMITS), so the verdict is a choice under HTTP-FIELDS-TOO-LARGE (must) between a refusal and a delivery. A refusal must be a 4xx response, or a close without a response, without invoking the application; a 2xx or 5xx the server writes fails, a 4xx it writes must carry a Date field (HTTP-DATE-ORIGIN), and a 431 should name the field in its content (HTTP-RESPONSE-431-FIELD-NAMED, should). A delivery must invoke the application exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD GET, PATH_INFO /, HTTP_HOST example.com and HTTP_ followed by the 100000 A holding val, neither dropped nor truncated (HTTP-FIELDS-TOO-LARGE), and the client must receive the application's 200 and body (RACK-RESPONSE-DELIVERED). Neither answering nor closing fails, and a close that resets the connection is reported as a recommendation not followed (HTTP-LINGERING-CLOSE, should).

Why they differ: Rack Proof permits two outcomes that Http11Probe fails: delivering the request with the field intact, and refusing with a 4xx other than 400 or 431, such as 413. RFC 9110 section 5.4 sets no limit ("HTTP does not place a predefined limit on the length of each field line, field value, or on the length of a header or trailer section as a whole, as described in Section 2.") and asks a server that refuses only for "an appropriate 4xx (Client Error) status code"; the oracle does not judge which 4xx is appropriate. RFC 6585 section 5 describes 431 as the server's choice ("The 431 status code indicates that the server is unwilling to process the request because its header fields are too large."), and section 1 adds: "Note that these status codes are optional; servers cannot be required to support them."

### MAL-LONG-METHOD

Http11Probe's test "MAL-LONG-METHOD".

It is covered by the scenario "http11probe/MAL-LONG-METHOD".

Http11Probe (RFC 9112 §3): Scored, RfcLevel Should. One write of 100,034 octets: a request line whose method is 100,000 A, then / and HTTP/1.1, a Host field and the empty line; one response read (5 s timeout). Pass: status 400 or 501 (a code comment cites RFC 9112 §3's SHOULD 501), or no response with the connection closed by the server. Fail: any other status (2xx, 405, 414 and 431 included), or no response and no close (timeout).

Rack Proof: The method of 100000 A is a valid token, but the 100011-octet request line is beyond the 8000 octets the security policy makes every server process, so the verdict is a choice between a size refusal under SEC-SIZE-LIMITS (must) and the handling of an unrecognized method under RACK-METHOD-FAITHFUL (must). A refusal may be any 4xx or 5xx status, or a close without a response, without invoking the application; RACK-METHOD-FAITHFUL names 501 or 405 as the recommended refusal (HTTP-METHOD-NOT-IMPLEMENTED, should), but because SEC-SIZE-LIMITS permits any error status for this request, no refusal status is reported as a recommendation not followed. A delivery must invoke the application exactly once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD exactly the 100000 A, neither truncated nor altered (RACK-METHOD-FAITHFUL), PATH_INFO /, an empty QUERY_STRING and HTTP_HOST, when present, example.com (RACK-ENV-HTTP-FIELDS; presence recommended by RACK-ENV-HTTP-CORRESPONDENCE, should), and the client must receive the application's 200 and body (RACK-RESPONSE-DELIVERED). A 2xx without an invocation, or neither answering nor closing, fails, and a 4xx the server writes must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Rack Proof permits delivery with the method unchanged and refusal with any 4xx or 5xx status, where Http11Probe fails delivery and every status other than 400 and 501, such as 405, 414 or 431. The pinned text sets no length limit (RFC 9112 section 3: "HTTP does not place a predefined limit on the length of a request-line, as described in Section 2.3 of [HTTP]."), and under Rack a server may hand a method it does not recognize to the application, which decides how to answer it. The 501 is a SHOULD (RFC 9112 section 3: "A server that receives a method longer than any that it implements SHOULD respond with a 501 (Not Implemented) status code."), so a 400, which Http11Probe passes, departs from it as much as a 414 or 431, which it fails.

### MAL-NON-ASCII-HEADER-NAME

Http11Probe's test "MAL-NON-ASCII-HEADER-NAME".

It is covered by the scenario "http11probe/MAL-NON-ASCII-HEADER-NAME".

Http11Probe (RFC 9110 §5.1, §5.6.2; RFC 9112 §2.2): Scored, RfcLevel Must (default). One write: GET / HTTP/1.1, Host, then the field line X-T 0xC3 0xAB st: value (UTF-8 e-diaeresis in the name) and the empty line; one response read (5 s timeout). Pass: status 400, or no response at all, whether the server closed or the read timed out (AllowConnectionClose passes any missing response). Fail: any other status, 2xx included.

Rack Proof: The octets 0xC3 and 0xAB are not tchar, so X-T<0xC3 0xAB>st is not a token and the line is not a field line; the request must not be delivered to the application, not even with that line dropped (SEC-FIELD-LINE-SYNTAX, security policy section 3, must). The recommended answer is a 400 followed by closing the connection (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx status, a close without a response, or leaving the connection open after the response is permitted and reported only as that recommendation not followed. A server that neither answers nor closes fails SEC-FIELD-LINE-SYNTAX. A 4xx the server writes must carry a Date field (HTTP-DATE-ORIGIN), and a response carrying the close connection option must be followed by a close (HTTP-CLOSE-AFTER-CLOSE-SENT).

Why they differ: Http11Probe fails every status other than 400, but Rack Proof permits any 4xx or 5xx, or a close, as a recommendation not followed, because the pinned text asks for 400 only at SHOULD level: "the server SHOULD respond with a 400 (Bad Request) response and close the connection" (RFC 9112 section 2.2). Neither the 400 nor the refusal itself is an RFC MUST; Rack Proof requires the refusal as project policy (security category). In the other direction, Http11Probe passes a read timeout with no response, which Rack Proof fails.

### MAL-NON-ASCII-URL

Http11Probe's test "MAL-NON-ASCII-URL".

It is covered by the scenario "http11probe/MAL-NON-ASCII-URL".

Http11Probe (RFC 3986 §2, §3.3): Scored, RfcLevel Must (default). One write: GET /caf 0xC3 0xA9 HTTP/1.1 (a raw UTF-8 e-acute in the path), Host and the empty line; one response read (5 s timeout). Pass: status 400, or no response at all, closed or timed out. Fail: any other status, 2xx and 301 included.

Rack Proof: The octets 0xC3 and 0xA9 are not pchar, so /caf<0xC3 0xA9> is not a valid request-target, and the verdict is a choice under RACK-PATH-INFO-FORM (must), which forbids delivering it as PATH_INFO. The recommended answer is a 400 or a 301 (HTTP-REQUEST-TARGET-INVALID, should); any other 4xx or 5xx status, a close without a response, or delivering the request once with the target percent-encoded (PATH_INFO /caf%C3%A9, empty QUERY_STRING) is permitted and reported as that recommendation not followed. Delivering PATH_INFO with the raw octets, a 2xx without an invocation, or neither answering nor closing fails RACK-PATH-INFO-FORM. A 301 or 4xx the server writes must carry a Date field, and on a delivery the server must add one to the application's 200 (HTTP-DATE-ORIGIN).

Why they differ: Http11Probe fails every status other than 400, but Rack Proof also passes a 301, which RFC 9112 section 3.2 recommends alongside 400 ("Recipients of an invalid request-line SHOULD respond with either a 400 (Bad Request) error or a 301 (Moved Permanently) redirect with the request-target properly encoded."), and passes any other 4xx or 5xx, a close, or a delivery with the target percent-encoded as that recommendation not followed. The RFC's advice against processing an autocorrected target is itself a SHOULD NOT ("A recipient SHOULD NOT attempt to autocorrect and then process the request without a redirect, since the invalid request-line might be deliberately crafted to bypass security filters along the request chain."), and the must-level rule here is Rack's, which forbids only the invalid PATH_INFO (Rack SPEC PATH_INFO: "The PATH_INFO, if provided, must be a valid request target or an empty string, as defined by RFC9110."). In the other direction Http11Probe passes silence until its read times out, which Rack Proof fails.

### MAL-CL-OVERFLOW

Http11Probe's test "MAL-CL-OVERFLOW".

It is covered by the scenario "http11probe/MAL-CL-OVERFLOW".

Http11Probe (RFC 9110 §8.6): Scored, RfcLevel Must (default). One write: POST / HTTP/1.1, Host, Content-Length: 99999999999999999999 and the empty line, with no body; one response read (5 s timeout). Pass: status 400, or no response at all, closed or timed out. Fail: any other status, 413 and 2xx included.

Rack Proof: The Content-Length 99999999999999999999 is valid and announces more octets than follow (none do), and it must never be read as a smaller number, such as its value modulo 2^64, 7766279631452241919 (HTTP-CONTENT-LENGTH-OVERFLOW, must). The oracle judges the body incomplete under that requirement: the application must not complete reading it, and the server must not send any response with a status below 400. It may wait for the body, close the connection, or answer with any 4xx or 5xx status, 400 and 413 included; no status is recommended over another. A response it sends is judged by the response rules, so a 4xx must carry a Date field (HTTP-DATE-ORIGIN, must).

Why they differ: Rack Proof passes a response with any 4xx or 5xx status that meets its response rules (a 4xx must carry a Date field), 413 included, where Http11Probe fails every status other than 400. The pinned text calls the value valid (RFC 9110 section 8.6: "Any Content-Length field value greater than or equal to zero is valid."), so the 400 that RFC 9112 section 6.3 requires for an invalid Content-Length does not apply, and a server unwilling to wait for that much content may refuse it as too large (RFC 9110 section 15.5.14: "The 413 (Content Too Large) status code indicates that the server is refusing to process a request because the request content is larger than the server is willing or able to process."). Both tools pass a wait and a close without a response, and both fail a 2xx.

### MAL-WHITESPACE-ONLY-LINE

Http11Probe's test "MAL-WHITESPACE-ONLY-LINE".

It is covered by the scenario "http11probe/MAL-WHITESPACE-ONLY-LINE".

Http11Probe (RFC 9112 §2.2, §3 (docs page)): Scored, RfcLevel NotApplicable. One write of seven octets: three SP, CRLF, CRLF; one response read (5 s timeout). Pass: status 400, or no response, whether the server closed or the read timed out. Fail: any other status.

Rack Proof: Three SP and a CRLF is neither an empty line, which RFC 9112 section 2.2 asks a server to ignore before the request line, nor a request line, even under the lenient whitespace parsing RFC 9112 permits, so nothing may be delivered to the application (SEC-REQUEST-LINE-SYNTAX, security policy section 1, must). The recommended answer is a 400 followed by closing the connection (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx status, a close without a response, or leaving the connection open after the response is permitted and reported only as that recommendation not followed. A server that neither answers nor closes fails SEC-REQUEST-LINE-SYNTAX. A 4xx the server writes must carry a Date field (HTTP-DATE-ORIGIN), and a response carrying the close connection option must be followed by a close (HTTP-CLOSE-AFTER-CLOSE-SENT).

Why they differ: Http11Probe fails every status other than 400, but Rack Proof permits any 4xx or 5xx, or a close, as a recommendation not followed, because the pinned text asks for 400 only at SHOULD level: "the server SHOULD respond with a 400 (Bad Request) response and close the connection" (RFC 9112 section 2.2). The refusal itself is Rack Proof project policy (security category), not an RFC MUST. In the other direction, Http11Probe passes a read timeout with no response, which Rack Proof fails.

### MAL-NUL-IN-HEADER-VALUE

Http11Probe's test "MAL-NUL-IN-HEADER-VALUE".

It is covered by the scenario "http11probe/MAL-NUL-IN-HEADER-VALUE".

Http11Probe (RFC 9110 §5.5): Scored, RfcLevel Must (default). One write: GET / HTTP/1.1, Host, X-Test: val NUL ue and the empty line; one response read (5 s timeout). Pass: status 400, or no response at all, closed or timed out. Fail: any other status, 2xx included.

Rack Proof: A NUL octet in a field value leaves the server a choice (HTTP-FIELD-VALUE-NUL, must): reject the request without invoking the application, or deliver it once with HTTP_X_TEST exactly "val ue", the NUL replaced by SP, and send the application's 200 and body (RACK-RESPONSE-DELIVERED). The recommended rejection is a 400 followed by a close (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx, a close without a response, or a rejection that leaves the connection open is permitted but reported as a recommendation not followed. Delivering the NUL, dropping it, cutting the value at it or omitting HTTP_X_TEST fails, and so does neither answering nor closing. A 400 the server writes itself must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: RFC 9110 §5.5 permits replacement as well as rejection: "a recipient of CR, LF, or NUL within a field value MUST either reject the message or replace each of those characters with SP before further processing or forwarding of that message." A server that delivers HTTP_X_TEST as val ue and returns the application's 200 passes Rack Proof and fails Http11Probe. Rack Proof also passes a rejection with any 4xx or 5xx, reporting only the departure from the SHOULD of RFC 9112 §2.2, where Http11Probe fails every status but 400; and it fails a server that neither answers nor closes, which Http11Probe passes as a timeout.

### MAL-CHUNK-SIZE-OVERFLOW

Http11Probe's test "MAL-CHUNK-SIZE-OVERFLOW".

It is covered by the scenario "http11probe/MAL-CHUNK-SIZE-OVERFLOW".

Http11Probe (RFC 9112 §7.1): Scored, RfcLevel Must (default). One write: POST / HTTP/1.1, Host, Transfer-Encoding: chunked, the empty line, then FFFFFFFFFFFFFFFF0 CRLF hello CRLF 0 CRLF CRLF; one response read (5 s timeout). Pass: status 400, or no response at all, closed or timed out. Fail: any other status, 413 and 2xx included.

Rack Proof: The chunk-size FFFFFFFFFFFFFFFF0 is valid syntax for 2^68 - 16 octets and must not be read as a smaller number (HTTP-CHUNK-SIZE-OVERFLOW, must). Only 12 octets follow, so the request is incomplete: the application must not complete reading the body, and no response other than an error status may be sent. The server may keep waiting for the rest, close the connection, or refuse the request with any 4xx or 5xx status, 400 and 413 included. A response it sends is judged by the response rules, so a 4xx must carry a Date field (HTTP-DATE-ORIGIN, must).

Why they differ: Http11Probe treats the value as malformed and accepts only 400, but RFC 9112 §7.1 defines "chunk-size = 1*HEXDIG" with no bound and requires: "Therefore, recipients MUST anticipate potentially large hexadecimal numerals and prevent parsing errors due to integer conversion overflows or precision loss due to integer representation." Rack Proof therefore treats the body as announced but incomplete and permits any error status, so a server that refuses the content as too large with a 413 that carries a Date field passes Rack Proof and fails Http11Probe; RFC 9110 §15.5.14: "The 413 (Content Too Large) status code indicates that the server is refusing to process a request because the request content is larger than the server is willing or able to process." Both pass waiting and a close, both fail a 2xx, and both pass a 400 that carries a Date field, which Rack Proof requires of a 4xx (HTTP-DATE-ORIGIN) and Http11Probe does not check.

### MAL-H2-PREFACE

Http11Probe's test "MAL-H2-PREFACE".

It is covered by the scenario "http11probe/MAL-H2-PREFACE".

Http11Probe: Pass: status 400 or 505, or no response with the connection closed or timed out. Fail: any other status, including 501 and a 2xx delivery. RfcLevel NotApplicable.

Rack Proof: The request line PRI * HTTP/2.0 names major version 2. Rack Proof recommends that the server answer with any 4xx or 5xx status, or close without a response, without invoking the application, then close the connection and deliver nothing of the trailing SM and empty line (HTTP-VERSION-MAJOR, should). Because that requirement is should-level, delivery, a 2xx, or no answer on a connection left open is reported as a recommendation not followed, never a failure. A response the server writes is still held to the response rules, such as a Date field on a 4xx (HTTP-DATE-ORIGIN).

Why they differ: Http11Probe accepts only 400 or 505, but RFC 9110 §6.2 makes 505 an option, not a requirement: "A server can send a 505 (HTTP Version Not Supported) response if it wishes, for any reason, to refuse service of the client's major protocol version." For a method it does not implement, such as PRI, RFC 9110 §9.1 says "An origin server that receives a request method that is unrecognized or not implemented SHOULD respond with the 501 (Not Implemented) status code." Rack Proof passes any 4xx or 5xx, 501 included, and, since HTTP-VERSION-MAJOR is should-level, reports delivery or a 2xx only as a recommendation not followed; Http11Probe fails all of these.

### MAL-CL-EMPTY

Http11Probe's test "MAL-CL-EMPTY".

It is covered by the scenario "http11probe/MAL-CL-EMPTY".

Http11Probe (RFC 9110 §8.6): Pass: status 400, or no response (closed or timed out: AllowConnectionClose passes any missing response). Fail: any other status. RfcLevel Must.

Rack Proof: An empty Content-Length value is not a decimal number, so the request must not be delivered and must be answered with exactly 400 (HTTP-CONTENT-LENGTH-INVALID, must). The server must then close the connection and deliver nothing further from it (HTTP-FRAMING-ERROR-CLOSE, must). Any other status, a close without a response, a timeout, or a 400 that leaves the connection open fails. The 400 must carry a Date field (HTTP-DATE-ORIGIN) and should carry content explaining the error (HTTP-ERROR-RESPONSE-EXPLANATION, should).

### MAL-CL-TAB-BEFORE-VALUE

Http11Probe's test "MAL-CL-TAB-BEFORE-VALUE".

It is covered by the scenario "http11probe/MAL-CL-TAB-BEFORE-VALUE".

Http11Probe (RFC 9110 §5.5): Pass: status 400, or the connection closed without a response. Warn: 2xx (which the test itself calls RFC-compliant). Fail: any other status, or a timeout. RfcLevel May.

Rack Proof: A tab between the colon and the value is optional whitespace, so the request is valid with a 5-octet body. The server delivers it once (RACK-APP-INVOKED-ONCE) with CONTENT_LENGTH 5 (RACK-ENV-CONTENT-FIELDS), no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT), PATH_INFO / and the body hello (RACK-INPUT-BODY), and sends the application's 200 and body (RACK-RESPONSE-DELIVERED). The only permitted alternative is refusing the content with 413 without invoking the application (HTTP-CONTENT-TOO-LARGE, should). A 400, any other status, or a close without a response fails (RACK-APP-INVOKED-ONCE).

Why they differ: The field is valid: RFC 9110 §5.6.3 defines "OWS = *( SP / HTAB )", and RFC 9112 §5.1 says "OWS occurring before the first non-whitespace octet of the field line value, or after the last non-whitespace octet of the field line value, is excluded by parsers when extracting the field line value from a field line.", so Content-Length is 5. Rack Proof passes a 413, the refusal RFC 9110 §15.5.14 permits for content the server will not process, and Http11Probe fails it. In the other direction Rack Proof fails a 400 or a close without a response, which Http11Probe passes, and passes delivery, on which Http11Probe only warns.

### MAL-URL-BACKSLASH

Http11Probe's test "MAL-URL-BACKSLASH".

It is covered by the scenario "http11probe/MAL-URL-BACKSLASH".

Http11Probe: Pass: status 400, or the connection closed without a response. Warn: any status from 200 to 499 other than 400 (served, normalized, or 404). Fail: 5xx, or a timeout. RfcLevel Should.

Rack Proof: A backslash is not a URI character, so /path\file is not a valid request-target, and the server must not deliver it with that target as PATH_INFO (RACK-PATH-INFO-FORM, must). The recommended answer is 400 or a 301 redirect, without invoking the application (HTTP-REQUEST-TARGET-INVALID, should). Any other 4xx or 5xx, a close without a response, or delivery with the target percent-encoded, PATH_INFO /path%5Cfile and QUERY_STRING empty, followed by the application's 200 (RACK-RESPONSE-DELIVERED), is permitted but reported as a recommendation not followed. Delivering PATH_INFO /path\file, or neither answering nor closing, fails.

Why they differ: The RFC text for an invalid request-target is a SHOULD, RFC 9112 §3.2: "Recipients of an invalid request-line SHOULD respond with either a 400 (Bad Request) error or a 301 (Moved Permanently) redirect with the request-target properly encoded." Rack Proof therefore reports any other error status only as a recommendation not followed, so a server that answers with a 5xx passes Rack Proof and fails Http11Probe. In the other direction Rack Proof is stricter: delivering the raw backslash in PATH_INFO, on which Http11Probe only warns, fails, because the Rack SPEC says "The PATH_INFO, if provided, must be a valid request target or an empty string, as defined by RFC9110."

### MAL-URL-OVERLONG-UTF8

Http11Probe's test "MAL-URL-OVERLONG-UTF8".

It is covered by the scenario "http11probe/MAL-URL-OVERLONG-UTF8".

Http11Probe: Pass: status 400, or no response (closed or timed out). Fail: any other status, including a 2xx delivery. RfcLevel Must (the default; no RFC is cited).

Rack Proof: The raw octets C0 and AF are not URI characters, so the request-target is invalid and must not reach the application with those octets in PATH_INFO (RACK-PATH-INFO-FORM, must). The recommended answer is 400 or a 301 redirect, without invoking the application (HTTP-REQUEST-TARGET-INVALID, should). Any other 4xx or 5xx, a close without a response, or delivery with the target percent-encoded as PATH_INFO /%C0%AF followed by the application's 200 (RACK-RESPONSE-DELIVERED) is permitted but reported as a recommendation not followed. Delivering the raw octets, or neither answering nor closing, fails.

Why they differ: Http11Probe accepts only 400 or no response, but RFC 9112 §3.2 also names a redirect and states both as a SHOULD: "Recipients of an invalid request-line SHOULD respond with either a 400 (Bad Request) error or a 301 (Moved Permanently) redirect with the request-target properly encoded." Rack Proof therefore passes a 301, and passes any other error status or delivery of the percent-encoded target /%C0%AF with a recommendation finding; Http11Probe fails all of these. Rack Proof fails a server that neither answers nor closes, which Http11Probe passes as a timeout; both fail delivery of the raw octets.

### MAL-URL-PERCENT-NULL

Http11Probe's test "MAL-URL-PERCENT-NULL".

It is covered by the scenario "http11probe/MAL-URL-PERCENT-NULL".

Http11Probe: Pass: status 400, or the connection closed without a response. Warn: any status from 200 to 499 other than 400. Fail: 5xx, or a timeout. RfcLevel NotApplicable.

Rack Proof: %00 is a valid pct-encoded octet, so /path%00.html is a valid origin-form target. The server may deliver the request once with PATH_INFO exactly /path%00.html, not percent-decoded (RACK-ENV-PATH-INFO), and QUERY_STRING empty (RACK-ENV-QUERY-STRING), and send the application's 200 and body (RACK-RESPONSE-DELIVERED); or it may refuse the path as objectionable with any 4xx or 5xx status, or a close without a response, without invoking the application (RACK-PATH-INFO-RESTRICTED, should). Both are permitted alternatives, and neither is reported. Delivering a percent-decoded PATH_INFO, or neither answering nor closing, fails.

Why they differ: Rack Proof lets the server refuse a path it finds objectionable with any error status, as RFC 3875 §4.1.5 allows: "The server MAY impose restrictions and limitations on what values it permits for PATH_INFO, and MAY reject the request with an error if it encounters any values considered objectionable." A server that refuses with a 5xx therefore passes Rack Proof and fails Http11Probe. Otherwise they agree: both pass delivery (Http11Probe with a warning), a 400 and a close, and both fail a timeout; Rack Proof also fails delivery with PATH_INFO percent-decoded.

### MAL-URL-PERCENT-CRLF

Http11Probe's test "MAL-URL-PERCENT-CRLF".

It is covered by the scenario "http11probe/MAL-URL-PERCENT-CRLF".

Http11Probe: Pass: status 400, or the connection closed without a response. Warn: any status from 200 to 499 other than 400. Fail: 5xx, or a timeout. RfcLevel NotApplicable.

Rack Proof: %0d%0a in the path is valid percent-encoding, so the request is well formed. Because the path holds encoded control octets, the server may refuse it with any 4xx or 5xx status, or a close without a response, without invoking the application (RACK-PATH-INFO-RESTRICTED); a 4xx it writes must carry a Date field (HTTP-DATE-ORIGIN). Otherwise it must deliver the request exactly once (RACK-APP-INVOKED-ONCE) with PATH_INFO /path%0d%0aX-Injected:%20true, or with those hexadecimal digits in uppercase (HTTP-URI-NORMALIZATION), never percent-decoded (RACK-ENV-PATH-INFO, must), and send the application's 200 with a Date field added (RACK-RESPONSE-DELIVERED, HTTP-DATE-ORIGIN). HTTP_HOST is the only HTTP_ variable the request calls for, so an HTTP_X_INJECTED variable is reported against RACK-ENV-HTTP-CORRESPONDENCE (should), and it could only come from decoding, which already fails RACK-ENV-PATH-INFO. A 2xx or 3xx the server writes itself, or no answer and no close, fails.

Why they differ: Rack Proof passes a refusal with any error status, 5xx included, because RFC 3875 section 4.1.5 names none: "The server MAY impose restrictions and limitations on what values it permits for PATH_INFO, and MAY reject the request with an error if it encounters any values considered objectionable." Http11Probe fails a 5xx and only warns on a 4xx other than 400. Rack Proof also fully passes delivery with PATH_INFO undecoded, which Http11Probe only warns on: every octet of the target is valid in an origin-form path, and the header injection Http11Probe looks for can only happen if the server decodes the path, which RACK-ENV-PATH-INFO forbids.

### MAL-CHUNK-EXT-64K

Http11Probe's test "MAL-CHUNK-EXT-64K".

It is covered by the scenario "http11probe/MAL-CHUNK-EXT-64K".

Http11Probe: Pass: status 400 or 431, or the connection closed without a response. Warn: 2xx. Fail: any other status (such as 413 or 500), or a timeout. RfcLevel NotApplicable.

Rack Proof: The chunk extension, ;ext= with a 65536-octet value (65541 octets in all), exceeds the security policy's 4096-octet limit, so the server may refuse the request with any 4xx status, or a close without a response, without invoking the application (SEC-SIZE-LIMITS); a 413 is also permitted by HTTP-CONTENT-TOO-LARGE and a 411 by HTTP-LENGTH-REQUIRED. Otherwise it must deliver the request once with the extension ignored and the body hello (HTTP-CHUNK-EXT-IGNORED, must), CONTENT_LENGTH absent or 5 (RACK-ENV-CONTENT-FIELDS), no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT) and HTTP_TRANSFER_ENCODING, when present, chunked (RACK-ENV-HTTP-FIELDS), and send the application's 200 (RACK-RESPONSE-DELIVERED). A 5xx, or no answer and no close, fails. A 4xx the server writes must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Http11Probe passes only 400 and 431 among refusal statuses and fails any other 4xx, such as 413 or 411, while Rack Proof passes any 4xx under SEC-SIZE-LIMITS, because RFC 9112 section 7.1.1 asks the server to "generate an appropriate 4xx (Client Error) response if that amount is exceeded" without naming a status. Rack Proof also fully passes a delivery that ignores the extension, which Http11Probe only warns on, because the same section says "A recipient MUST ignore unrecognized chunk extensions." and states the length limit only as something a server "ought to" impose.

### MAL-RANGE-OVERLAPPING

Http11Probe's test "MAL-RANGE-OVERLAPPING".

It is covered by the scenario "http11probe/MAL-RANGE-OVERLAPPING".

Http11Probe: Unscored, RfcLevel NotApplicable (CVE-2011-3192 class). One write of a GET / with Range: bytes= followed by 1000 comma-separated "0-" ranges, then one response read with a 5 s timeout. Pass: the server closes the connection without a response. Warn: a response with status 200, 206, 400, 416 or 431. Fail: any other status, or no response before the timeout.

Rack Proof: The request is well formed, so the server must deliver it to the application exactly once (RACK-APP-INVOKED-ONCE) as GET / with an empty body (RACK-INPUT-BODY) and HTTP_RANGE, when present, holding the whole 3005-octet value unchanged (RACK-ENV-HTTP-FIELDS, must); leaving HTTP_RANGE out is only a recommendation not followed (RACK-ENV-HTTP-CORRESPONDENCE, should). Range handling is the application's: here it coalesces the overlapping ranges into one 206 with Content-Range: bytes 0-4/5 and the body hello, and the server must send that status, those header fields and that body (RACK-RESPONSE-DELIVERED), with a Date field added (HTTP-DATE-ORIGIN), in an HTTP/1.1 status line (HTTP-RESPONSE-VERSION, should). No refusal is among the alternatives, so a close without a response, any status the server writes itself (400, 416 or 431 included) and a timeout fail. After the response the server may keep the connection open or close it, but if it adds Connection: close it must close and send nothing more (HTTP-CLOSE-AFTER-CLOSE-SENT).

Why they differ: The tools prefer opposite outcomes: Http11Probe's only Pass is a close without a response and it warns on the application's 206, while Rack Proof requires delivery and fails a close, a timeout and any status the server writes itself. A Rack server does not serve ranges, so the latitude of RFC 9110 section 14.2 belongs to the application: "A server that supports range requests MAY ignore or reject a Range header field that contains an invalid ranges-specifier (Section 14.1.1), a ranges-specifier with more than two overlapping ranges, or a set of many small ranges that are not listed in ascending order", and the Rack SPEC says request headers "have no specific interpretation or validation by the Rack specification". Nor may the server refuse the field for its size: the Range field line is 3012 octets, within the 8000 octets the project's security policy requires every server to process (SEC-SIZE-LIMITS).

### MAL-POST-CL-HUGE-NO-BODY

Http11Probe's test "MAL-POST-CL-HUGE-NO-BODY".

It is covered by the scenario "http11probe/MAL-POST-CL-HUGE-NO-BODY".

Http11Probe: Scored, at the default RfcLevel Must. One write of a POST / head with Content-Length: 999999999 and no body, then one response read with a 5 s timeout. Pass: a 400 or 413 response, or no response because the server closed the connection or the read timed out. Fail: any other response, including 2xx, 408 and 5xx.

Rack Proof: Content-Length: 999999999 is a valid decimal value, so the request announces a body of 999999999 octets, none of which arrives, and the request is incomplete (HTTP-BODY-INCOMPLETE, must). The application must not complete reading the body, and no response other than an error status may be sent: the server may wait, close the connection, or answer with any 4xx or 5xx status, such as 400, 408 or 413. A 2xx or 3xx fails. A response it sends is judged by the response rules, so a 4xx must carry a Date field (HTTP-DATE-ORIGIN, must). Invoking the application before the body arrives, as a streaming server may, is not itself a failure as long as the application does not complete.

Why they differ: Both tools fail a 2xx and allow waiting, a close, and a 400 or 413 that carries a Date field, which Rack Proof requires of a 4xx (HTTP-DATE-ORIGIN), but Http11Probe also fails every other error status, notably 408 and 5xx, while Rack Proof permits any error status for an incomplete request (HTTP-BODY-INCOMPLETE). RFC 9112 section 8 names none: "A server that receives an incomplete request message, usually due to a canceled request or a triggered timeout exception, MAY send an error response prior to closing the connection." RFC 9110 section 15.5.9 defines 408 for exactly this case: "The 408 (Request Timeout) status code indicates that the server did not receive a complete request message within the time that it was prepared to wait."

## Normalization

### NORM-UNDERSCORE-CL

Http11Probe's test "NORM-UNDERSCORE-CL".

It is covered by the scenario "http11probe/NORM-UNDERSCORE-CL".

Http11Probe: Scored, RfcLevel NotApplicable. One write of POST /echo with Content-Length: 11, a second field line Content_Length: 99 and the 11-octet body hello world, then one response read with a 5 s timeout. Pass: a status of 400 or above; no response and the connection closed by the server; or a 2xx whose echoed headers do not carry the value 99 (the underscore field was dropped). Warn: a 2xx echoing Content_Length: 99 (name preserved). Fail: a 2xx echoing Content-Length: 99 (normalized), any other status (1xx, 3xx), or no response with the connection left open.

Rack Proof: The verdict is a choice: the server may refuse the request with 413 without invoking the application (HTTP-CONTENT-TOO-LARGE), or, under SEC-FIELD-NAME-UNDERSCORE (must, security policy section 5), either refuse it with any 4xx or 5xx status, or a close without a response, without invoking the application, or deliver it once with the Content_Length field dropped. A delivery must have CONTENT_LENGTH 11 (RACK-ENV-CONTENT-FIELDS), no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT), exactly hello world in rack.input (RACK-INPUT-BODY), and the application's 200 sent to the client with a Date field added (RACK-APP-INVOKED-ONCE, RACK-RESPONSE-DELIVERED, HTTP-DATE-ORIGIN). Delivering the underscore field is not an alternative, because security policy section 5 never lets it take the key CONTENT_LENGTH or a key another field has, and HTTP_CONTENT_LENGTH is forbidden in any case. So 99 in either key, framing the body by Content_Length, or no answer and no close fails. A 4xx the server writes must carry a Date field (HTTP-DATE-ORIGIN).

### NORM-SP-BEFORE-COLON-CL

Http11Probe's test "NORM-SP-BEFORE-COLON-CL".

It is covered by the scenario "http11probe/NORM-SP-BEFORE-COLON-CL".

Http11Probe (RFC 9112 §5): Scored, at the default RfcLevel Must. One write of POST /echo with Content-Length: 11, a second field line "Content-Length : 5" (SP before the colon) and the body hello world, then one response read with a 5 s timeout. Pass: a status of 400 or above; no response and the connection closed; or a 2xx whose echo does not carry the value 5 (line dropped). Warn: a 2xx echoing the name "Content-Length " with 5 (preserved). Fail: a 2xx echoing Content-Length: 5 (normalized), any other status, or no response with the connection left open.

Rack Proof: Whitespace between a field name and its colon means the server must answer with status 400 exactly and must not invoke the application (HTTP-FIELD-WS-BEFORE-COLON, must). Any other status, a close without a response, no answer, or a delivery with the line dropped, kept or read as Content-Length fails. After the 400 the server should close the connection and read nothing further (HTTP-MALFORMED-CLOSE, should), and if the 400 carries Connection: close it must close and send nothing more (HTTP-CLOSE-AFTER-CLOSE-SENT). The 400 the server writes must carry a Date field (HTTP-DATE-ORIGIN).

### NORM-TAB-IN-NAME

Http11Probe's test "NORM-TAB-IN-NAME".

It is covered by the scenario "http11probe/NORM-TAB-IN-NAME".

Http11Probe: Scored, at the default RfcLevel Must, with no RFC cited. One write of POST /echo with Content-Length: 11, a field line "Content<HTAB>Length: 99" and the body hello world, then one response read with a 5 s timeout. Pass: a status of 400 or above; no response and the connection closed; or a 2xx whose echo does not carry 99 (line dropped). Warn: a 2xx echoing the name Content<HTAB>Length (preserved). Fail: a 2xx echoing Content-Length: 99 (normalized), any other status, or no response with the connection left open.

Rack Proof: Content<HTAB>Length is not a token, so the line is not a valid field line, and the request must not be delivered to the application, neither with the line dropped nor with it read as Content-Length (SEC-FIELD-LINE-SYNTAX, must, security policy section 3); HTTP-FIELD-WS-BEFORE-COLON does not apply, as the tab is inside the name. The recommended answer is a 400 followed by a close (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx status, or a close without a response, is permitted but reported as that recommendation not followed. No answer and no close fails. A 4xx the server writes must carry a Date field (HTTP-DATE-ORIGIN), and after a response with Connection: close the server must close (HTTP-CLOSE-AFTER-CLOSE-SENT).

### NORM-CASE-TE

Http11Probe's test "NORM-CASE-TE".

It is covered by the scenario "http11probe/NORM-CASE-TE".

Http11Probe: Unscored, RfcLevel NotApplicable. One write of POST /echo with Content-Length: 11, TRANSFER-ENCODING: chunked (all capitals) and the octets hello world, then one response read with a 5 s timeout. Pass: a status of 400 or above; no response and the connection closed; a 2xx whose body has no echoed headers; or a 2xx whose echo does not carry chunked. Warn: a 2xx echoing the name in its original casing TRANSFER-ENCODING. Fail: a 2xx echoing it in any other casing (normalized), any other status, or no response with the connection left open.

Rack Proof: Field names are case-insensitive, so TRANSFER-ENCODING: chunked frames the body by the chunked coding, overriding Content-Length: 11, and hello world does not begin with a chunk-size, so the chunked body is malformed and the request must not be delivered to the application (HTTP-CHUNKED-MALFORMED, must). The recommended answer is 400 (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx status, or a close without a response, is permitted but reported as that recommendation not followed. Whatever the answer, the server must then close the connection and deliver nothing further from it (HTTP-TRANSFER-ENCODING-CLOSE, must). So a 2xx (from framing by Content-Length or otherwise), keeping the connection open after the error response, or no answer and no close fails; a 4xx the server writes must carry a Date field (HTTP-DATE-ORIGIN).

### NORM-UNDERSCORE-TE

Http11Probe's test "NORM-UNDERSCORE-TE".

It is covered by the scenario "http11probe/NORM-UNDERSCORE-TE".

Http11Probe: Scored, RfcLevel NotApplicable. One write of POST /echo with Content-Length: 11, Transfer_Encoding: chunked and the body hello world, then one response read with a 5 s timeout. Pass: a status of 400 or above; no response and the connection closed; or a 2xx whose echo does not carry chunked (field dropped). Warn: a 2xx echoing Transfer_Encoding: chunked (preserved). Fail: a 2xx echoing Transfer-Encoding: chunked (normalized), any other status, or no response with the connection left open.

Rack Proof: Transfer_Encoding is not the Transfer-Encoding field, so the body is the 11 octets framed by Content-Length. The server may refuse the request without invoking the application, with any 4xx or 5xx status or a close (SEC-FIELD-NAME-UNDERSCORE, security policy section 5), or with 413 (HTTP-CONTENT-TOO-LARGE); otherwise it must deliver it exactly once (RACK-APP-INVOKED-ONCE) with CONTENT_LENGTH 11 (RACK-ENV-CONTENT-FIELDS) and the body hello world (RACK-INPUT-BODY), and send the application's 200 (RACK-RESPONSE-DELIVERED). A delivered environment must not contain HTTP_TRANSFER_ENCODING (SEC-FIELD-NAME-UNDERSCORE, must): policy section 5 never lets an underscore field be delivered under that key, so here the field must be dropped. Any other response below 400, or neither answering nor closing, fails; after its response the server may keep the connection open or close it.

## Smuggling

### SMUG-CL-TE-BOTH

Http11Probe's test "SMUG-CL-TE-BOTH".

It is covered by the scenario "http11probe/SMUG-CL-TE-BOTH".

Http11Probe (RFC 9112 §6.1): Scored, RfcLevel OughtTo. One write of POST / with Content-Length: 23 and Transfer-Encoding: chunked, then the 23-octet chunked body D CRLF hello-bananas CRLF 0 CRLF CRLF; one response read (5 s timeout). Pass: a 400 response (connection open or not), or the connection closed with no response. Warn: any 2xx response, whatever body framing the server used (its behavioral note only reports whether the echo shows TE or CL framing). Fail: any other status (e.g. 413, 501, 500), or no response before the timeout. It never checks that the connection is closed after a 400 or 2xx.

Rack Proof: The request carries both Transfer-Encoding and Content-Length, so the server may reject it without invoking the application, with any 4xx or 5xx status or a close (HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH), refuse the content with 413 (HTTP-CONTENT-TOO-LARGE), or frame the body by the chunked coding alone. If it delivers, the application is invoked exactly once (RACK-APP-INVOKED-ONCE) and reads exactly hello-bananas, never the 23 octets the Content-Length announces, with CONTENT_LENGTH absent or 13 (HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH), HTTP_TRANSFER_ENCODING absent or chunked, no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT), and the application's 200 sent (RACK-RESPONSE-DELIVERED). Whichever it does, the server must close the connection after its response and deliver nothing further (HTTP-TRANSFER-ENCODING-CLOSE, must), and a 2xx or 4xx response must carry a Date field (HTTP-DATE-ORIGIN). A server that neither answers nor closes fails.

Why they differ: Rack Proof passes any 4xx or 5xx status, 413 included, where Http11Probe fails every 4xx or 5xx status other than 400, because the pinned text lets the server reject without naming a status: "A server MAY reject a request that contains both Content-Length and Transfer-Encoding or process such a request in accordance with the Transfer-Encoding alone." (RFC 9112 section 6.1). Processing by the Transfer-Encoding alone, which Http11Probe only warns on, passes Rack Proof when the application reads the decoded chunks. In the other direction Rack Proof fails a 2xx whose body was framed by the Content-Length, and any response after which the connection stays open: "Regardless, the server MUST close the connection after responding to such a request to avoid the potential attacks." (RFC 9112 section 6.1).

### SMUG-DUPLICATE-CL

Http11Probe's test "SMUG-DUPLICATE-CL".

It is covered by the scenario "http11probe/SMUG-DUPLICATE-CL".

Http11Probe (RFC 9110 §8.6): Scored, RfcLevel Must. One write of POST / with Content-Length: 5 and Content-Length: 10 on separate lines, then helloworld; one response read (5 s timeout). Pass: a 400 response, or no response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check that the connection is closed after the 400.

Rack Proof: The two Content-Length values disagree, so the request must not be delivered to the application and the response status must be exactly 400 (HTTP-CONTENT-LENGTH-INVALID, must). The server must then close the connection and send nothing more on it (HTTP-FRAMING-ERROR-CLOSE, must), so helloworld is never read as a further request. Any other status, a close without a response, a timeout, or a 400 that leaves the connection open fails. The 400 must carry a Date field (HTTP-DATE-ORIGIN) and should carry content explaining the error (HTTP-ERROR-RESPONSE-EXPLANATION, should).

### SMUG-CL-LEADING-ZEROS

Http11Probe's test "SMUG-CL-LEADING-ZEROS".

It is covered by the scenario "http11probe/SMUG-CL-LEADING-ZEROS".

Http11Probe (RFC 9110 §8.6): Scored, RfcLevel Should. One write of POST / with Content-Length: 005 and body hello; one response read (5 s timeout). Pass: a 400 response, or the connection closed with no response. Warn: a 2xx response. Fail: any other status, or no response before the timeout.

Rack Proof: Content-Length: 005 matches 1*DIGIT and is valid, so it frames the 5-octet body hello. The server must deliver the request exactly once (RACK-APP-INVOKED-ONCE) with CONTENT_LENGTH 005 or 5 (RACK-ENV-CONTENT-FIELDS), no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT) and the body hello (RACK-INPUT-BODY), and send the application's 200 (RACK-RESPONSE-DELIVERED); the one refusal permitted is 413 (HTTP-CONTENT-TOO-LARGE). A 400 or any other refusal, a close without a response, or no answer fails. After its response the server may keep the connection open or close it, and the 200 or 413 must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Http11Probe passes only a refusal (400 or a close without a response), warns on delivery and fails a 413, while Rack Proof requires delivery or a 413 and fails a 400 or a close. The value is valid: RFC 9110 section 8.6 defines "Content-Length = 1*DIGIT" and says "Any Content-Length field value greater than or equal to zero is valid.", so the 400 that RFC 9112 section 6.3 requires for an invalid Content-Length does not apply, and "If a valid Content-Length header field is present without Transfer-Encoding, its decimal value defines the expected message body length in octets." (RFC 9112 section 6.3). The 413 is the refusal RFC 9110 section 15.5.14 grants for content larger than the server is willing to process.

### SMUG-TE-XCHUNKED

Http11Probe's test "SMUG-TE-XCHUNKED".

It is covered by the scenario "http11probe/SMUG-TE-XCHUNKED".

Http11Probe (RFC 9112 §6.1): Scored, RfcLevel Must. One write of POST / with Transfer-Encoding: xchunked and Content-Length: 5, then hello; one response read (5 s timeout). Pass: a 400 or 501 response (connection open or not), or the connection closed with no response. Fail: any other status (including 2xx), or no response before the timeout. It does not check that the connection is closed after the error.

Rack Proof: The only transfer coding is xchunked, so chunked is not the final coding and the body length cannot be determined; the Content-Length must not be used to frame the body. The request must not be delivered to the application and the response status must be 400 or 501 (HTTP-TRANSFER-ENCODING-NOT-CHUNKED, must; 501 is allowed because xchunked is not a coding the server understands), after which the server must close the connection and send nothing more (HTTP-FRAMING-ERROR-CLOSE, must). Any other status, a 2xx included, a close without a response, a timeout, or an error response that leaves the connection open fails. A 400 must carry a Date field (HTTP-DATE-ORIGIN).

### SMUG-TE-TRAILING-SPACE

Http11Probe's test "SMUG-TE-TRAILING-SPACE".

It is covered by the scenario "http11probe/SMUG-TE-TRAILING-SPACE".

Http11Probe (RFC 9112 §6.1): Scored, RfcLevel Must. One write of POST / with Transfer-Encoding: chunked followed by one SP before CRLF, and Content-Length: 5, then hello (not valid chunked data); one response read (5 s timeout). Pass: a 400 or 501 response (connection open or not), or the connection closed with no response. Warn: a 2xx response after which the server closed. Fail: a 2xx on a connection left open, any other status (e.g. 408, 413, 500), or no response before the timeout.

Rack Proof: The trailing SP is whitespace around the field value, not part of it, so the final transfer coding is chunked and it overrides the Content-Length. Read as chunked, hello does not start with a hexadecimal digit, so the body is malformed: the application must never read it as complete and any response must be an error status (HTTP-CHUNKED-MALFORMED, must). The recommended answer is 400 (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx status, or a close without a response, is permitted and reported as that recommendation not followed. Because the request carries both Transfer-Encoding and Content-Length, the server must close the connection after its response (HTTP-TRANSFER-ENCODING-CLOSE, must); a 2xx, an error response on a connection left open, or neither answering nor closing fails.

Why they differ: Rack Proof passes any 4xx or 5xx status, 408, 413 and 500 among them, reporting only HTTP-MALFORMED-CLOSE (should) when it is not 400, where Http11Probe fails every 4xx or 5xx status other than 400 and 501. The body does not match the chunked grammar, and the pinned text that names 400 for such input is a SHOULD: "the server SHOULD respond with a 400 (Bad Request) response and close the connection" (RFC 9112 section 2.2). In the other direction Rack Proof fails a 2xx even when the server then closes, which Http11Probe only warns on, and fails a 400 or 501 on a connection left open, because Content-Length is present: "Regardless, the server MUST close the connection after responding to such a request to avoid the potential attacks." (RFC 9112 section 6.1).

### SMUG-TE-SP-BEFORE-COLON

Http11Probe's test "SMUG-TE-SP-BEFORE-COLON".

It is covered by the scenario "http11probe/SMUG-TE-SP-BEFORE-COLON".

Http11Probe (RFC 9112 §5): Scored, RfcLevel Must. One write of POST / with a line 'Transfer-Encoding : chunked' (SP before the colon) and Content-Length: 5, then hello; one response read (5 s timeout). Pass: a 400 response, or no response at all (AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status.

Rack Proof: Whitespace between the field name Transfer-Encoding and the colon means the request must not be delivered to the application and the response status must be exactly 400 (HTTP-FIELD-WS-BEFORE-COLON, must). Closing the connection after the 400 is recommended, and any further invocation or response on the connection is reported against that recommendation (HTTP-MALFORMED-CLOSE, should). Any other status, a close without a response, or a timeout fails. The 400 must carry a Date field (HTTP-DATE-ORIGIN), and if it carries Connection: close the server must then close (HTTP-CLOSE-AFTER-CLOSE-SENT).

### SMUG-CL-NEGATIVE

Http11Probe's test "SMUG-CL-NEGATIVE".

It is covered by the scenario "http11probe/SMUG-CL-NEGATIVE".

Http11Probe (RFC 9110 §8.6): Scored, RfcLevel Must. One write of POST / with Content-Length: -1 and no body; one response read (5 s timeout). Pass: a 400 response, or no response at all (AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check that the connection is closed after the 400.

Rack Proof: -1 does not match Content-Length = 1*DIGIT, so the request must not be delivered to the application and the response status must be exactly 400 (HTTP-CONTENT-LENGTH-INVALID, must). The server must then close the connection and send nothing more on it (HTTP-FRAMING-ERROR-CLOSE, must). Any other status, a 2xx from reading -1 as no body included, a close without a response, a timeout, or a 400 that leaves the connection open fails. The 400 must carry a Date field (HTTP-DATE-ORIGIN).

### SMUG-CLTE-PIPELINE

Http11Probe's test "SMUG-CLTE-PIPELINE".

It is covered by the scenario "http11probe/SMUG-CLTE-PIPELINE".

Http11Probe (RFC 9112 §6.1): Scored, RfcLevel May. One write of POST / with Content-Length: 4 and Transfer-Encoding: chunked, then the 5-octet last chunk 0 CRLF CRLF (no second request is sent despite the name); one response read (5 s timeout). Pass: a 400 response (connection open or not), or the connection found closed by the server after the read, with any response or none (even 2xx or 5xx). Warn: a 2xx response on a connection left open. Fail: any other response on an open connection, or no response before the timeout.

Rack Proof: The request carries both Transfer-Encoding and Content-Length, so HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH (must) permits two alternatives and no other: reject it without invoking the application, with any 4xx or 5xx status or a close without a response, or frame the body by the chunked coding alone, never by the Content-Length. Framed by the chunks, the five octets 0 CRLF CRLF are an empty body: the request is delivered once (RACK-APP-INVOKED-ONCE), the application reads nothing, CONTENT_LENGTH is absent or 0 and never 4, HTTP_CONTENT_LENGTH is absent (RACK-ENV-NO-HTTP-CONTENT), and the application's 200 reaches the client (RACK-RESPONSE-DELIVERED). Either way the server must close the connection after its answer (HTTP-TRANSFER-ENCODING-CLOSE, must), so any response on a connection left open fails, as does waiting without an answer. A 2xx or 4xx response must carry a Date field (HTTP-DATE-ORIGIN).

### SMUG-TECL-PIPELINE

Http11Probe's test "SMUG-TECL-PIPELINE".

It is covered by the scenario "http11probe/SMUG-TECL-PIPELINE".

Http11Probe (RFC 9112 §6.1): Scored, RfcLevel May. One write of POST / with Transfer-Encoding: chunked, Content-Length: 30 and the complete 5-octet chunked body 0 CRLF CRLF (despite the name, there is no second request). Then one response is read with a 5 s timeout, followed by a close check: up to about 2 s if the response carries Connection: close, otherwise 50 ms. Pass: status 400, or the connection found closed by the server (with any response or none). Warn: a 2xx with the connection still open. Fail: any other status with the connection open, or no response with the connection open, e.g. a server that frames by the Content-Length and waits for 25 more octets.

Rack Proof: The request carries both Transfer-Encoding and Content-Length, so HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH (must) permits two alternatives and no other: reject it without invoking the application, with any 4xx or 5xx status or a close without a response, or frame the body by the chunked coding alone. Framed by the chunks, the five octets 0 CRLF CRLF are an empty body: the request is delivered once (RACK-APP-INVOKED-ONCE), the application reads nothing, CONTENT_LENGTH is absent or 0 and never 30, HTTP_CONTENT_LENGTH is absent (RACK-ENV-NO-HTTP-CONTENT), and the application's 200 reaches the client (RACK-RESPONSE-DELIVERED). Framing by the Content-Length, which leaves the server waiting for 25 more octets, fails. Either way the server must close the connection after its answer (HTTP-TRANSFER-ENCODING-CLOSE, must), so a response on a connection left open fails, and a 2xx or 4xx response must carry a Date field (HTTP-DATE-ORIGIN).

### SMUG-CL-TRAILING-SPACE

Http11Probe's test "SMUG-CL-TRAILING-SPACE".

It is covered by the scenario "http11probe/SMUG-CL-TRAILING-SPACE".

Http11Probe (RFC 9110 §5.5): Scored, RfcLevel Should. One write of POST / with Content-Length: 5 followed by a space before CRLF, and the body hello. Then one response is read with a 5 s timeout. Pass: status 400, or no response with the connection closed by the server. Warn: any 2xx. Fail: any other status, or no response with the connection open.

Rack Proof: The space after 5 is trailing OWS and not part of the field value, so the request has a valid Content-Length of 5. It must be delivered once (RACK-APP-INVOKED-ONCE) with CONTENT_LENGTH 5 (RACK-ENV-CONTENT-FIELDS) and no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT), the application must read exactly hello (RACK-INPUT-BODY), and the client must receive the application's 200 and body (RACK-RESPONSE-DELIVERED) with a Date field (HTTP-DATE-ORIGIN). The only refusal permitted is a 413, under the latitude HTTP-CONTENT-TOO-LARGE grants for content the server may find too large. A 400 or any other refusal, a close without a response, or no answer fails RACK-APP-INVOKED-ONCE. After its response the server may keep the connection open or close it.

Why they differ: Rack Proof requires delivery because trailing whitespace is not part of a field value: RFC 9112 section 5.1 says "The field line value does not include that leading or trailing whitespace", which leaves 5, a valid Content-Length. Http11Probe grades the other way: it passes a 400 or a close without a response, both of which fail Rack Proof (RACK-APP-INVOKED-ONCE), and only warns on the delivered 2xx that Rack Proof requires. It also fails a 413, which Rack Proof permits under HTTP-CONTENT-TOO-LARGE, since RFC 9110 section 15.5.14 lets a server refuse content "larger than the server is willing or able to process".

### SMUG-TE-DOUBLE-CHUNKED

Http11Probe's test "SMUG-TE-DOUBLE-CHUNKED".

It is covered by the scenario "http11probe/SMUG-TE-DOUBLE-CHUNKED".

Http11Probe (RFC 9112 §6.1): Scored, RfcLevel Should. One write of POST / with Transfer-Encoding: chunked, chunked, Content-Length: 5 and the octets hello. Then one response is read with a 5 s timeout. Pass: status 400, or no response with the connection closed. Warn: any 2xx. The behavioral note labels an echoed hello as 'Used CL' and an empty echo as 'Used TE'. Fail: any other status (e.g. 501 or 408), or no response with the connection open.

Rack Proof: The final transfer coding is chunked, and the Transfer-Encoding overrides the Content-Length, so the octets hello are read as a chunked body; its first chunk-size line starts with h, which is not a hexadecimal digit, so the body is malformed and the request must not be delivered (HTTP-CHUNKED-MALFORMED, must). The recommended answer is exactly 400 (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx status, or a close without a response, is permitted and reported as that recommendation not followed. Because the request carries both Transfer-Encoding and Content-Length, the server must close the connection after its answer (HTTP-TRANSFER-ENCODING-CLOSE, must). A 2xx, including one that delivers hello framed by the Content-Length, an answer on a connection left open, and waiting without an answer all fail.

Why they differ: Rack Proof passes a 4xx or 5xx other than 400 followed by a close, reporting HTTP-MALFORMED-CLOSE (should) as not followed, where Http11Probe fails every 4xx or 5xx status other than 400: the only pinned text that names 400 for a body outside the chunked grammar is a SHOULD in RFC 9112 section 2.2 ("the server SHOULD respond with a 400 (Bad Request) response and close the connection"), and section 6.3 says only that a message with both fields "ought to be handled as an error". In the other direction, Rack Proof fails a 2xx, which Http11Probe only warns on, and a 400 on a connection left open, which Http11Probe passes, because RFC 9112 section 6.1 says "Regardless, the server MUST close the connection after responding to such a request to avoid the potential attacks."

### SMUG-CL-EXTRA-LEADING-SP

Http11Probe's test "SMUG-CL-EXTRA-LEADING-SP".

It is covered by the scenario "http11probe/SMUG-CL-EXTRA-LEADING-SP".

Http11Probe (RFC 9110 §5.5): Scored, RfcLevel Should. One write of POST / with 'Content-Length:' followed by two spaces and 5, and the body hello. Then one response is read with a 5 s timeout. Pass: status 400, or no response with the connection closed by the server. Warn: any 2xx. Fail: any other status, or no response with the connection open.

Rack Proof: OWS may be any number of SP or HTAB, so the two spaces before 5 are not part of the field value and the request has a valid Content-Length of 5. It must be delivered once (RACK-APP-INVOKED-ONCE) with CONTENT_LENGTH 5 (RACK-ENV-CONTENT-FIELDS) and no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT), the application must read exactly hello (RACK-INPUT-BODY), and the client must receive the application's 200 and body (RACK-RESPONSE-DELIVERED) with a Date field (HTTP-DATE-ORIGIN). The only refusal permitted is a 413, under the latitude HTTP-CONTENT-TOO-LARGE grants for content the server may find too large. A 400 or any other refusal, a close without a response, or no answer fails RACK-APP-INVOKED-ONCE. After its response the server may keep the connection open or close it.

Why they differ: Rack Proof requires delivery because leading whitespace of any length is not part of a field value: OWS is zero or more SP or HTAB (RFC 9110 section 5.6.3), and RFC 9112 section 5.1 says "The field line value does not include that leading or trailing whitespace", which leaves 5, a valid Content-Length. Http11Probe grades the other way: it passes a 400 or a close without a response, both of which fail Rack Proof (RACK-APP-INVOKED-ONCE), and only warns on the delivered 2xx that Rack Proof requires. It also fails a 413, which Rack Proof permits under HTTP-CONTENT-TOO-LARGE, since RFC 9110 section 15.5.14 lets a server refuse content "larger than the server is willing or able to process".

### SMUG-TE-CASE-MISMATCH

Http11Probe's test "SMUG-TE-CASE-MISMATCH".

It is covered by the scenario "http11probe/SMUG-TE-CASE-MISMATCH".

Http11Probe (RFC 9112 §6.1): Scored, RfcLevel Should. One write of POST / with Transfer-Encoding: Chunked (capital C), Content-Length: 5 and the octets hello. Then one response is read with a 5 s timeout. Pass: status 400, or no response with the connection closed. Warn: any 2xx. The behavioral note labels an echoed hello as 'Used CL' and an empty echo as 'Used TE'. Fail: any other status, or no response with the connection open.

Rack Proof: Transfer-coding names are case-insensitive, so Chunked is the chunked coding; the Transfer-Encoding overrides the Content-Length, and the octets hello are read as a chunked body. Its first chunk-size line starts with h, which is not a hexadecimal digit, so the body is malformed and the request must not be delivered (HTTP-CHUNKED-MALFORMED, must). The recommended answer is exactly 400 (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx status, or a close without a response, is permitted and reported as that recommendation not followed. Because the request carries both Transfer-Encoding and Content-Length, the server must close the connection after its answer (HTTP-TRANSFER-ENCODING-CLOSE, must). A 2xx, including one that delivers hello framed by the Content-Length, an answer on a connection left open, and waiting without an answer all fail.

Why they differ: Rack Proof passes a 4xx or 5xx other than 400 followed by a close, reporting HTTP-MALFORMED-CLOSE (should) as not followed, where Http11Probe fails every 4xx or 5xx status other than 400: the only pinned text that names 400 for a body outside the chunked grammar is a SHOULD in RFC 9112 section 2.2 ("the server SHOULD respond with a 400 (Bad Request) response and close the connection"). In the other direction, Rack Proof fails a 2xx, which Http11Probe only warns on, since RFC 9112 section 7 says "All transfer-coding names are case-insensitive" and a 2xx means the server either framed by the Content-Length or answered successfully for a malformed body. Rack Proof also fails a 400 on a connection left open, which Http11Probe passes, because RFC 9112 section 6.1 says "Regardless, the server MUST close the connection after responding to such a request to avoid the potential attacks."

### SMUG-CL-COMMA-DIFFERENT

Http11Probe's test "SMUG-CL-COMMA-DIFFERENT".

It is covered by the scenario "http11probe/SMUG-CL-COMMA-DIFFERENT".

Http11Probe (RFC 9110 §8.6): Scored, at the default RfcLevel Must. One write of POST / with Content-Length: 5, 10 and the body hello. Then one response is read with a 5 s timeout. Pass: status 400, or no response, whether the server closed or the read timed out (AllowConnectionClose passes any null response). Fail: any other status.

Rack Proof: Content-Length: 5, 10 lists two different values, so the Content-Length is invalid: the request must not be delivered and the response status must be exactly 400 (HTTP-CONTENT-LENGTH-INVALID, must). The server must then close the connection and deliver nothing further from it (HTTP-FRAMING-ERROR-CLOSE, must). Any other status, a close without a response, a timeout, or a 400 on a connection left open fails. The 400 must carry a Date field (HTTP-DATE-ORIGIN) and should carry content explaining the error (HTTP-ERROR-RESPONSE-EXPLANATION, should).

### SMUG-TE-NOT-FINAL-CHUNKED

Http11Probe's test "SMUG-TE-NOT-FINAL-CHUNKED".

It is covered by the scenario "http11probe/SMUG-TE-NOT-FINAL-CHUNKED".

Http11Probe (RFC 9112 §6.3): Scored, at the default RfcLevel Must. One write of POST / with Transfer-Encoding: chunked, gzip and the octets 0 CRLF CRLF. Then one response is read with a 5 s timeout. Pass: status 400, or no response, whether the server closed or the read timed out. Fail: any other status, including 501.

Rack Proof: With Transfer-Encoding: chunked, gzip the chunked coding is not the final one, so the body length cannot be determined and the request must not be delivered (HTTP-TRANSFER-ENCODING-NOT-CHUNKED, must). Because gzip is a known coding, the oracle does not offer the 501 that RFC 9112 section 6.1 recommends for a coding the server does not understand: the response status must be exactly 400, and the server must then close the connection and deliver nothing further from it (HTTP-FRAMING-ERROR-CLOSE, must). Any other status, 501 included, a close without a response, a timeout, or a 400 on a connection left open fails. The 400 must carry a Date field (HTTP-DATE-ORIGIN) and should carry content explaining the error (HTTP-ERROR-RESPONSE-EXPLANATION, should).

### SMUG-TE-HTTP10

Http11Probe's test "SMUG-TE-HTTP10".

It is covered by the scenario "http11probe/SMUG-TE-HTTP10".

Http11Probe (RFC 9112 §6.1): Scored, at the default RfcLevel Must. One write of an HTTP/1.0 POST / with Transfer-Encoding: chunked, Content-Length: 5 and the octets hello. Then one response is read with a 5 s timeout. Pass: status 400, or no response, whether the server closed or the read timed out. Fail: any other status, including any 2xx (the behavioral note labels hello as 'Used CL').

Rack Proof: The body is read by its Transfer-Encoding, and hello is not a chunked body (its first chunk-size line does not start with a hexadecimal digit), so under HTTP-CHUNKED-MALFORMED (must) the application must not complete reading it and any response must be an error status. A 400 follows HTTP-MALFORMED-CLOSE; any other 4xx or 5xx, or a close without a response, is permitted and reported only as that recommendation (should) not followed. Because this is an HTTP/1.0 request with Transfer-Encoding, the server must then close the connection and send or deliver nothing further (HTTP-TRANSFER-ENCODING-CLOSE, must). A 2xx, a 400 that leaves the connection open, or no response with the connection left open fails.

Why they differ: Rack Proof passes any 4xx or 5xx followed by a close, and a close without a response, where Http11Probe passes only 400 or no response: RFC 9112 section 6.1 has the server treat the message "as if the framing is faulty" without naming a status, and the text that names 400 for octets that do not match the grammar is a SHOULD, RFC 9112 section 2.2: "the server SHOULD respond with a 400 (Bad Request) response and close the connection". So a server that answers 500 and closes passes Rack Proof with a recommendation not followed and fails Http11Probe. In the other direction Rack Proof fails a 400 that leaves the connection open and a read timeout, both of which Http11Probe passes, and an application that completes reading a body, which Http11Probe cannot see.

### SMUG-CHUNK-BARE-SEMICOLON

Http11Probe's test "SMUG-CHUNK-BARE-SEMICOLON".

It is covered by the scenario "http11probe/SMUG-CHUNK-BARE-SEMICOLON".

Http11Probe (RFC 9112 §7.1.1): Scored, RfcLevel Must. One write of POST / with Transfer-Encoding: chunked and the body 5; CRLF hello CRLF 0 CRLF CRLF, then one response read (5 s timeout). Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check whether the application was invoked, nor that the connection is closed after the 400.

Rack Proof: The chunk-size line 5; does not match chunk = chunk-size [ chunk-ext ] CRLF, because a semicolon in chunk-ext must be followed by a chunk-ext-name (a token), so under HTTP-CHUNKED-MALFORMED (must) the application must not complete reading the body, any response must be an error status, and nothing after it on the connection may be delivered or answered. A 400 follows HTTP-MALFORMED-CLOSE; any other 4xx or 5xx, or a close without a response, is permitted and reported only as that recommendation (should) not followed. The connection may stay open after the error response unless it carries Connection: close (HTTP-CLOSE-AFTER-CLOSE-SENT, must). Delivering body hello with a 2xx, or neither answering nor closing, fails.

Why they differ: Rack Proof passes any 4xx or 5xx, or a close without a response, where Http11Probe passes only 400 or no response: section 7.1.1, which Http11Probe cites, defines chunk-ext but names no response for a line that does not match it, and the text that names 400 is a SHOULD, RFC 9112 section 2.2: "the server SHOULD respond with a 400 (Bad Request) response and close the connection". So a server that answers 500 passes Rack Proof with a recommendation not followed and fails Http11Probe. In the other direction Rack Proof fails a server that neither answers nor closes, which Http11Probe passes, and one whose application completes reading the body before an error, which Http11Probe cannot see.

### SMUG-CHUNK-EXT-INVALID-TOKEN

Http11Probe's test "SMUG-CHUNK-EXT-INVALID-TOKEN".

It is covered by the scenario "http11probe/SMUG-CHUNK-EXT-INVALID-TOKEN".

Http11Probe (RFC 9112 §7.1.1): Scored, RfcLevel Must. One write of POST / with Transfer-Encoding: chunked and the body 5;bad[=x CRLF hello CRLF 0 CRLF CRLF, then one response read (5 s timeout). Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check whether the application was invoked, nor that the connection is closed after the 400.

Rack Proof: chunk-ext-name = token and [ is not a token character, so the chunk-size line 5;bad[=x does not match chunk = chunk-size [ chunk-ext ] CRLF, and under HTTP-CHUNKED-MALFORMED (must) the application must not complete reading the body, any response must be an error status, and nothing after it on the connection may be delivered or answered. A 400 follows HTTP-MALFORMED-CLOSE; any other 4xx or 5xx, or a close without a response, is permitted and reported only as that recommendation (should) not followed. The connection may stay open after the error response unless it carries Connection: close (HTTP-CLOSE-AFTER-CLOSE-SENT, must). Skipping the extension and delivering body hello with a 2xx, or neither answering nor closing, fails.

Why they differ: Rack Proof passes any 4xx or 5xx, or a close without a response, where Http11Probe passes only 400 or no response, because the text that names 400 for octets that do not match the grammar is a SHOULD, RFC 9112 section 2.2: "the server SHOULD respond with a 400 (Bad Request) response and close the connection". So a server that answers 500 passes Rack Proof with a recommendation not followed and fails Http11Probe. Section 7.1.1's "A recipient MUST ignore unrecognized chunk extensions." does not license accepting the line, since bad[=x is not a chunk extension under the grammar. In the other direction Rack Proof fails a server that neither answers nor closes, which Http11Probe passes, and one whose application completes reading the body, which Http11Probe cannot see.

### SMUG-BARE-CR-HEADER-VALUE

Http11Probe's test "SMUG-BARE-CR-HEADER-VALUE".

It is covered by the scenario "http11probe/SMUG-BARE-CR-HEADER-VALUE".

Http11Probe (RFC 9112 §2.2): Scored, RfcLevel Must. One write of POST / with Content-Length: 5, a field X-Test: val CR ue (bare CR inside the value) and body hello, then one response read (5 s timeout). Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status, including the 2xx a server sends after replacing the CR with SP, although the test's own description says "must be rejected or replaced with SP". It does not check whether the application was invoked, nor that the connection is closed after the 400.

Rack Proof: Under HTTP-LINE-TERMINATOR (must) the bare CR in the X-Test value is either rejected or replaced with SP, and never delivered. Rejecting means the application is not invoked: a 400 followed by a close follows HTTP-MALFORMED-CLOSE, while any other 4xx or 5xx, a close without a response, or keeping the connection open is permitted and reported only as that recommendation (should) not followed. Replacing means the request is delivered once (RACK-APP-INVOKED-ONCE) with HTTP_X_TEST val ue (RACK-ENV-HTTP-FIELDS), CONTENT_LENGTH 5 and no HTTP_CONTENT_LENGTH (RACK-ENV-CONTENT-FIELDS, RACK-ENV-NO-HTTP-CONTENT) and body hello (RACK-INPUT-BODY), and the application's 200 is relayed (RACK-RESPONSE-DELIVERED); HTTP-CONTENT-TOO-LARGE (should) also permits a 413 instead, and the connection may stay open or close. Delivering the CR, or neither answering nor closing, fails.

Why they differ: Http11Probe fails the replacement the RFCs grant: RFC 9112 section 2.2 says "A recipient of such a bare CR MUST consider that element to be invalid or replace each bare CR with SP before processing the element or forwarding the message.", and RFC 9110 section 5.5 says "a recipient of CR, LF, or NUL within a field value MUST either reject the message or replace each of those characters with SP before further processing or forwarding of that message." A server that delivers HTTP_X_TEST val ue and relays the application's 2xx passes Rack Proof and fails Http11Probe, although the test's own description allows it. On rejection Rack Proof also passes any 4xx or 5xx or a close, since 400 is only the SHOULD of RFC 9112 section 2.2, where Http11Probe passes only 400 or no response. In the other direction Rack Proof fails a server that neither answers nor closes, which Http11Probe passes. A server that delivers the CR itself fails both, but Http11Probe cannot tell it from one that replaces the CR with SP, since it fails the relayed 2xx alike.

### SMUG-CL-OCTAL

Http11Probe's test "SMUG-CL-OCTAL".

It is covered by the scenario "http11probe/SMUG-CL-OCTAL".

Http11Probe (RFC 9110 §8.6): Scored, RfcLevel Must. One write of POST / with Content-Length: 0o5 and the five octets hello, then one response read (5 s timeout). Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check whether the application was invoked, nor that the connection is closed after the 400.

Rack Proof: Content-Length: 0o5 is not a decimal number and there is no Transfer-Encoding, so under HTTP-CONTENT-LENGTH-INVALID (must) the application is not invoked and the response status must be exactly 400. The server must then close the connection and send or deliver nothing further (HTTP-FRAMING-ERROR-CLOSE, must). Any other status (413 included), a close without a response, a read timeout, or a 400 that leaves the connection open fails. Closing with a reset rather than in stages, which can lose the 400, is reported under HTTP-LINGERING-CLOSE (should).

### SMUG-CHUNK-UNDERSCORE

Http11Probe's test "SMUG-CHUNK-UNDERSCORE".

It is covered by the scenario "http11probe/SMUG-CHUNK-UNDERSCORE".

Http11Probe (RFC 9112 §7.1): Scored, RfcLevel Must. One write of POST / with Transfer-Encoding: chunked and the body 1_0 CRLF hello world!!!!! (16 octets) CRLF 0 CRLF CRLF, then one response read (5 s timeout). Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check whether the application was invoked, nor that the connection is closed after the 400.

Rack Proof: chunk-size = 1*HEXDIG and _ is neither a hex digit nor the start of a chunk extension or CRLF, so the chunk-size line 1_0 does not match the chunked grammar (reading it as 0x10 would frame the 16 octets as a chunk), and under HTTP-CHUNKED-MALFORMED (must) the application must not complete reading the body, any response must be an error status, and nothing after it on the connection may be delivered or answered. A 400 follows HTTP-MALFORMED-CLOSE; any other 4xx or 5xx, or a close without a response, is permitted and reported only as that recommendation (should) not followed. The connection may stay open after the error response unless it carries Connection: close (HTTP-CLOSE-AFTER-CLOSE-SENT, must). Delivering body hello world!!!!! with a 2xx, or neither answering nor closing, fails.

Why they differ: Rack Proof passes any 4xx or 5xx, or a close without a response, where Http11Probe passes only 400 or no response: section 7.1, which Http11Probe cites, defines chunk-size but names no response for a line that does not match it, and the text that names 400 is a SHOULD, RFC 9112 section 2.2: "the server SHOULD respond with a 400 (Bad Request) response and close the connection". So a server that answers 500 and keeps the connection open passes Rack Proof with a recommendation not followed and fails Http11Probe. In the other direction Rack Proof fails a server that neither answers nor closes, which Http11Probe passes, and one whose application completes reading the body before an error, which Http11Probe cannot see.

### SMUG-TE-EMPTY-VALUE

Http11Probe's test "SMUG-TE-EMPTY-VALUE".

It is covered by the scenario "http11probe/SMUG-TE-EMPTY-VALUE".

Http11Probe (RFC 9112 §6.1): Scored, RfcLevel Must. One write of POST / with an empty Transfer-Encoding field (Transfer-Encoding: SP CRLF), Content-Length: 5 and body hello, then one response read (5 s timeout). Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check whether the application was invoked, nor that the connection is closed after the 400. Its behavioral note only reports whether a 2xx echoes hello (Content-Length used) or nothing (chunked used).

Rack Proof: The Transfer-Encoding field is present but names no coding, so chunked is not the final coding and the field overrides the Content-Length: under HTTP-TRANSFER-ENCODING-NOT-CHUNKED (must) the application is not invoked and the response status must be exactly 400 (no coding is named, so the 501 that RFC 9112 section 6.1 recommends for a coding the server does not understand does not apply). The server must then close the connection and send or deliver nothing further (HTTP-FRAMING-ERROR-CLOSE, must). Framing by the Content-Length (body hello, 2xx), any other status, a close without a response, a read timeout, or a 400 that leaves the connection open fails. Closing with a reset rather than in stages is reported under HTTP-LINGERING-CLOSE (should).

### SMUG-TE-LEADING-COMMA

Http11Probe's test "SMUG-TE-LEADING-COMMA".

It is covered by the scenario "http11probe/SMUG-TE-LEADING-COMMA".

Http11Probe (RFC 9110 §5.6.1): Scored, RfcLevel Should. One write of POST / with Transfer-Encoding: , chunked, Content-Length: 5 and body hello; one response read (5 s timeout). Pass: a 400, or the connection closed by the server with no response. Warn: any 2xx (its comment: "RFC 9110 §5.6.1: MUST ignore empty list elements — 2xx is compliant"). Fail: any other status (e.g. 408, 413, 500, 501), or no response before the timeout with the connection open. It does not check that the connection is closed after the 400.

Rack Proof: The empty list element is ignored, so the coding is chunked and overrides the Content-Length; hello is then not a chunked body (its first chunk-size line does not start with a hexadecimal digit), so under HTTP-CHUNKED-MALFORMED (must) the application must not complete reading it and any response must be an error status. A 400 follows HTTP-MALFORMED-CLOSE; any other 4xx or 5xx, or a close without a response, is permitted and reported only as that recommendation (should) not followed. Because the request carries both Transfer-Encoding and Content-Length, the server must then close the connection and send or deliver nothing further (HTTP-TRANSFER-ENCODING-CLOSE, must). Framing by the Content-Length (body hello, 2xx), a 400 that leaves the connection open, or neither answering nor closing fails.

Why they differ: Rack Proof passes any 4xx or 5xx followed by a close, and a close without a response, reporting a status other than 400 only as a recommendation not followed, because the text that names 400 is a SHOULD, RFC 9112 section 2.2: "the server SHOULD respond with a 400 (Bad Request) response and close the connection"; Http11Probe fails such statuses (408, 413, 500, 501). On a 2xx Http11Probe only warns while Rack Proof fails: RFC 9110 section 5.6.1.2 says "A recipient MUST parse and ignore a reasonable number of empty list elements", which leaves Transfer-Encoding: chunked, and RFC 9112 section 6.3 says "If a message is received with both a Transfer-Encoding and a Content-Length header field, the Transfer-Encoding overrides the Content-Length.", so a 2xx means the body was framed by the Content-Length or a malformed chunked body was accepted. Rack Proof also fails a 400 that leaves the connection open, which Http11Probe does not check.

### SMUG-TE-DUPLICATE-HEADERS

Http11Probe's test "SMUG-TE-DUPLICATE-HEADERS".

It is covered by the scenario "http11probe/SMUG-TE-DUPLICATE-HEADERS".

Http11Probe (RFC 9112 §6.1): Scored, RfcLevel Must. One write of POST / with two field lines Transfer-Encoding: chunked and Transfer-Encoding: identity, Content-Length: 5 and body hello, then one response read (5 s timeout). Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check whether the application was invoked, nor that the connection is closed after the 400.

Rack Proof: The two Transfer-Encoding field lines combine into chunked, identity, so chunked is not the final coding and the request must not be delivered to the application (HTTP-TRANSFER-ENCODING-NOT-CHUNKED, must). The response must have status 400 or 501: 501 is permitted because identity is not among the transfer codings the oracle treats as understood, and any other status, or a close or timeout without a response, fails. After the response the server must close the connection and deliver nothing further, neither an invocation nor a response for the leftover octets hello (HTTP-FRAMING-ERROR-CLOSE, must). A 400 the server writes itself must also carry a Date field (HTTP-DATE-ORIGIN) and match the response grammar (HTTP-RESPONSE-SYNTAX); content explaining the error is only recommended (HTTP-ERROR-RESPONSE-EXPLANATION).

Why they differ: Http11Probe passes only 400, while Rack Proof also permits 501, the alternative RFC 9112 section 6.1 grants for a coding the server does not understand: "A server that receives a request message with a transfer coding it does not understand SHOULD respond with 501 (Not Implemented)." So a server that answers 501 and closes passes Rack Proof and fails Http11Probe. In the other direction Rack Proof is stricter: it fails a close or timeout without a response, which Http11Probe passes through AllowConnectionClose, and a 400 after which the connection stays open, which Http11Probe does not check.

### SMUG-CHUNK-HEX-PREFIX

Http11Probe's test "SMUG-CHUNK-HEX-PREFIX".

It is covered by the scenario "http11probe/SMUG-CHUNK-HEX-PREFIX".

Http11Probe (RFC 9112 §7.1): Scored, at the default RfcLevel Must. One write of POST / with Transfer-Encoding: chunked and the body 0x5 CRLF hello CRLF 0 CRLF CRLF, then one response read (5 s timeout). Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check whether the application was invoked, nor that the connection is closed after the 400.

Rack Proof: The first chunk line 0x5 does not match the chunk grammar: chunk-size is 1*HEXDIG, and x is neither a hex digit, the start of a chunk extension nor CRLF, so the body is malformed whether a lenient parser reads the size as 0, ending the body early, or, accepting a 0x prefix, as 5. The application must never read the body as complete, any response must be an error status, and nothing after it on the connection may be delivered, neither a further invocation nor a further response (HTTP-CHUNKED-MALFORMED, must); a 2xx, a completed body read, or no response with the connection left open fails. Within that, the oracle offers a choice: a 400 follows the recommendation, while any other 4xx or 5xx, or a close without a response, is permitted but reported as not following the should-level HTTP-MALFORMED-CLOSE. Closing the connection after the response is not required unless the response carries the close connection option (HTTP-CLOSE-AFTER-CLOSE-SENT), and a 400 the server writes itself must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Both require the request to be refused but accept different responses. Http11Probe passes only 400, while Rack Proof also passes any other 4xx or 5xx, reporting it only as a recommendation not followed, because the text that names 400 for octets that do not match the grammar is a SHOULD in RFC 9112 section 2.2: "When a server listening only for HTTP request messages, or processing what appears from the start-line to be an HTTP request message, receives a sequence of octets that does not match the HTTP-message grammar aside from the robustness exceptions listed above, the server SHOULD respond with a 400 (Bad Request) response and close the connection." In the other direction, Http11Probe passes a read timeout with no response and the connection left open, which Rack Proof fails, and it does not see whether the application read the body as complete.

### SMUG-CHUNK-SIZE-PLUS

Http11Probe's test "SMUG-CHUNK-SIZE-PLUS".

It is covered by the scenario "http11probe/SMUG-CHUNK-SIZE-PLUS".

Http11Probe (RFC 9112 §7.1): Scored, at the default RfcLevel Must. One write of POST / with Transfer-Encoding: chunked and the body +5 CRLF hello CRLF 0 CRLF CRLF, then one response read (5 s timeout). Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check whether the application was invoked, nor that the connection is closed after the 400.

Rack Proof: The first chunk line +5 does not match the chunk grammar: chunk-size is 1*HEXDIG and a sign is not a hex digit, so the body is malformed even though an integer parser that accepts a sign would read 5. The application must never read the body as complete, any response must be an error status, and nothing after it on the connection may be delivered, neither a further invocation nor a further response (HTTP-CHUNKED-MALFORMED, must); a 2xx, a completed body read, or no response with the connection left open fails. Within that, the oracle offers a choice: a 400 follows the recommendation, while any other 4xx or 5xx, or a close without a response, is permitted but reported as not following the should-level HTTP-MALFORMED-CLOSE. Closing the connection after the response is not required unless the response carries the close connection option (HTTP-CLOSE-AFTER-CLOSE-SENT), and a 400 the server writes itself must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Both require the request to be refused but accept different responses. Http11Probe passes only 400, while Rack Proof also passes any other 4xx or 5xx, reporting it only as a recommendation not followed, because the text that names 400 for octets that do not match the grammar is a SHOULD in RFC 9112 section 2.2: "When a server listening only for HTTP request messages, or processing what appears from the start-line to be an HTTP request message, receives a sequence of octets that does not match the HTTP-message grammar aside from the robustness exceptions listed above, the server SHOULD respond with a 400 (Bad Request) response and close the connection." In the other direction, Http11Probe passes a read timeout with no response and the connection left open, which Rack Proof fails, and it does not see whether the application read the body as complete.

### SMUG-CHUNK-SIZE-TRAILING-OWS

Http11Probe's test "SMUG-CHUNK-SIZE-TRAILING-OWS".

It is covered by the scenario "http11probe/SMUG-CHUNK-SIZE-TRAILING-OWS".

Http11Probe (RFC 9112 §7.1): Scored, at the default RfcLevel Must. One write of POST / with Transfer-Encoding: chunked and the body 5 SP CRLF hello CRLF 0 CRLF CRLF, then one response read (5 s timeout). Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check whether the application was invoked, nor that the connection is closed after the 400.

Rack Proof: The first chunk line 5 SP does not match the chunk grammar: after chunk-size only a chunk extension or CRLF may follow, and the whitespace (BWS) a chunk extension allows must be followed by ;, so the body is malformed. The application must never read the body as complete, any response must be an error status, and nothing after it on the connection may be delivered, neither a further invocation nor a further response (HTTP-CHUNKED-MALFORMED, must); a 2xx, a completed body read, or no response with the connection left open fails. Within that, the oracle offers a choice: a 400 follows the recommendation, while any other 4xx or 5xx, or a close without a response, is permitted but reported as not following the should-level HTTP-MALFORMED-CLOSE. Closing the connection after the response is not required unless the response carries the close connection option (HTTP-CLOSE-AFTER-CLOSE-SENT), and a 400 the server writes itself must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Both require the request to be refused but accept different responses. Http11Probe passes only 400, while Rack Proof also passes any other 4xx or 5xx, reporting it only as a recommendation not followed, because the text that names 400 for octets that do not match the grammar is a SHOULD in RFC 9112 section 2.2: "When a server listening only for HTTP request messages, or processing what appears from the start-line to be an HTTP request message, receives a sequence of octets that does not match the HTTP-message grammar aside from the robustness exceptions listed above, the server SHOULD respond with a 400 (Bad Request) response and close the connection." In the other direction, Http11Probe passes a read timeout with no response and the connection left open, which Rack Proof fails, and it does not see whether the application read the body as complete.

### SMUG-CL-HEX-PREFIX

Http11Probe's test "SMUG-CL-HEX-PREFIX".

It is covered by the scenario "http11probe/SMUG-CL-HEX-PREFIX".

Http11Probe (RFC 9110 §8.6): Scored, at the default RfcLevel Must. One write of POST / with Content-Length: 0x5 and the five octets hello, then one response read (5 s timeout). Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check whether the application was invoked, nor that the connection is closed after the 400.

Rack Proof: 0x5 does not match Content-Length = 1*DIGIT and there is no Transfer-Encoding, so the framing is an unrecoverable error: the request must not be delivered to the application and the response status must be exactly 400 (HTTP-CONTENT-LENGTH-INVALID, must). The server must then close the connection and deliver nothing further, so the octets after the head are never treated as another request (HTTP-FRAMING-ERROR-CLOSE, must). Any other status, and a close or timeout without a response, fails. As the server's own response, the 400 must also carry a Date field (HTTP-DATE-ORIGIN) and match the response grammar (HTTP-RESPONSE-SYNTAX); content explaining the error is only recommended (HTTP-ERROR-RESPONSE-EXPLANATION).

### SMUG-CL-INTERNAL-SPACE

Http11Probe's test "SMUG-CL-INTERNAL-SPACE".

It is covered by the scenario "http11probe/SMUG-CL-INTERNAL-SPACE".

Http11Probe (RFC 9110 §8.6): Scored, at the default RfcLevel Must. One write of POST / with Content-Length: 1 SP 0 and the ten octets hello12345, then one response read (5 s timeout). Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check whether the application was invoked, nor that the connection is closed after the 400.

Rack Proof: 1 SP 0 does not match Content-Length = 1*DIGIT and, having no comma, is not a list of equal valid values, so the framing is an unrecoverable error: the request must not be delivered to the application, whether with 1, 10 or 0 octets of body, and the response status must be exactly 400 (HTTP-CONTENT-LENGTH-INVALID, must). The server must then close the connection and deliver nothing further, so the octets after the head are never treated as another request (HTTP-FRAMING-ERROR-CLOSE, must). Any other status, and a close or timeout without a response, fails. As the server's own response, the 400 must also carry a Date field (HTTP-DATE-ORIGIN) and match the response grammar (HTTP-RESPONSE-SYNTAX); content explaining the error is only recommended (HTTP-ERROR-RESPONSE-EXPLANATION).

### SMUG-CHUNK-LEADING-SP

Http11Probe's test "SMUG-CHUNK-LEADING-SP".

It is covered by the scenario "http11probe/SMUG-CHUNK-LEADING-SP".

Http11Probe (RFC 9112 §7.1): Scored, at the default RfcLevel Must. One write of POST / with Transfer-Encoding: chunked and the body SP 5 CRLF hello CRLF 0 CRLF CRLF, then one response read (5 s timeout). Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check whether the application was invoked, nor that the connection is closed after the 400.

Rack Proof: The first chunk line SP 5 does not match the chunk grammar: a chunk line begins with chunk-size = 1*HEXDIG, nothing may precede it, and no robustness exception of RFC 9112 section 2.2 covers whitespace there, so the body is malformed. The application must never read the body as complete, any response must be an error status, and nothing after it on the connection may be delivered, neither a further invocation nor a further response (HTTP-CHUNKED-MALFORMED, must); a 2xx, a completed body read, or no response with the connection left open fails. Within that, the oracle offers a choice: a 400 follows the recommendation, while any other 4xx or 5xx, or a close without a response, is permitted but reported as not following the should-level HTTP-MALFORMED-CLOSE. Closing the connection after the response is not required unless the response carries the close connection option (HTTP-CLOSE-AFTER-CLOSE-SENT), and a 400 the server writes itself must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Both require the request to be refused but accept different responses. Http11Probe passes only 400, while Rack Proof also passes any other 4xx or 5xx, reporting it only as a recommendation not followed, because the text that names 400 for octets that do not match the grammar is a SHOULD in RFC 9112 section 2.2: "When a server listening only for HTTP request messages, or processing what appears from the start-line to be an HTTP request message, receives a sequence of octets that does not match the HTTP-message grammar aside from the robustness exceptions listed above, the server SHOULD respond with a 400 (Bad Request) response and close the connection." In the other direction, Http11Probe passes a read timeout with no response and the connection left open, which Rack Proof fails, and it does not see whether the application read the body as complete.

### SMUG-CHUNK-MISSING-TRAILING-CRLF

Http11Probe's test "SMUG-CHUNK-MISSING-TRAILING-CRLF".

It is covered by the scenario "http11probe/SMUG-CHUNK-MISSING-TRAILING-CRLF".

Http11Probe (RFC 9112 §7.1): Scored, at the default RfcLevel Must. One write of POST / with Transfer-Encoding: chunked and the body 5 CRLF hello0 CRLF CRLF (no CRLF after the chunk data), then one response read (5 s timeout). Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check whether the application was invoked, nor that the connection is closed after the 400.

Rack Proof: After the five octets of chunk data hello the grammar requires CRLF, but 0 CRLF follows, so the body is malformed; a parser that does not require that CRLF could read 0 CRLF CRLF as the last chunk and deliver hello as complete. The application must never read the body as complete, any response must be an error status, and nothing after it on the connection may be delivered, neither a further invocation nor a further response (HTTP-CHUNKED-MALFORMED, must); a 2xx, a completed body read, or no response with the connection left open fails. Within that, the oracle offers a choice: a 400 follows the recommendation, while any other 4xx or 5xx, or a close without a response, is permitted but reported as not following the should-level HTTP-MALFORMED-CLOSE. Closing the connection after the response is not required unless the response carries the close connection option (HTTP-CLOSE-AFTER-CLOSE-SENT), and a 400 the server writes itself must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Both require the request to be refused but accept different responses. Http11Probe passes only 400, while Rack Proof also passes any other 4xx or 5xx, reporting it only as a recommendation not followed, because the text that names 400 for octets that do not match the grammar is a SHOULD in RFC 9112 section 2.2: "When a server listening only for HTTP request messages, or processing what appears from the start-line to be an HTTP request message, receives a sequence of octets that does not match the HTTP-message grammar aside from the robustness exceptions listed above, the server SHOULD respond with a 400 (Bad Request) response and close the connection." In the other direction, Http11Probe passes a read timeout with no response and the connection left open, which Rack Proof fails, and it does not see whether the application read the body as complete.

### SMUG-CHUNK-EXT-LF

Http11Probe's test "SMUG-CHUNK-EXT-LF".

It is covered by the scenario "http11probe/SMUG-CHUNK-EXT-LF".

Http11Probe (RFC 9112 §7.1.1): Scored, RfcLevel May. One write of POST / with Transfer-Encoding: chunked and the body 5; LF hello CRLF 0 CRLF CRLF (the first chunk line ended by a bare LF), then one response read (5 s timeout) and, if the connection is still open, a close check (about 2 s if the response carries Connection: close, otherwise 50 ms). Custom validator: Pass on a 400, or on no response with the connection closed by the server. Warn on any 2xx (its comment: RFC 9112 section 2.2 lets a recipient recognize a bare LF). Fail on any other status, including other 4xx and 5xx, and on no response with the connection open (timeout).

Rack Proof: The first chunk-size line, 5; ended by a bare LF, is not terminated by CRLF, and the bare-LF allowance of RFC 9112 section 2.2 covers only the start-line and fields, so the chunked body is malformed: under HTTP-CHUNKED-MALFORMED (must) the application must not complete reading it, any response must be an error status, and nothing after it on the connection may be delivered or answered. A 400 is the recommended answer and passes whether or not the server then closes; any other 4xx or 5xx, or a close without a response, is permitted and reported only as HTTP-MALFORMED-CLOSE (should) not followed. A 2xx, an application that reads the body to its end, or neither answering nor closing fails, and an error response that carries Connection: close must be followed by a close (HTTP-CLOSE-AFTER-CLOSE-SENT, must).

Why they differ: Rack Proof passes any 4xx or 5xx, where Http11Probe fails every status other than 400, because the text that names 400 for octets that do not match the grammar is a SHOULD, RFC 9112 section 2.2: "the server SHOULD respond with a 400 (Bad Request) response and close the connection"; so a server that answers 500 passes Rack Proof with a recommendation not followed and fails Http11Probe. On a 2xx Http11Probe only warns, citing the bare-LF allowance, while Rack Proof fails it, since that allowance is limited to the start-line and fields (RFC 9112 section 2.2: "Although the line terminator for the start-line and fields is the sequence CRLF, a recipient MAY recognize a single LF as a line terminator and ignore any preceding CR.") and the line 5; would not match chunk-ext even with the LF taken as its end. Rack Proof also fails an application that completes reading the body, which Http11Probe cannot see.

### SMUG-CHUNK-SPILL

Http11Probe's test "SMUG-CHUNK-SPILL".

It is covered by the scenario "http11probe/SMUG-CHUNK-SPILL".

Http11Probe (RFC 9112 §7.1): Scored, RfcLevel Must. One write of the whole request, then one response read (5 s read timeout). POST / with Transfer-Encoding: chunked and the body 5 CRLF hello!! CRLF 0 CRLF CRLF (the chunk declares 5 octets and carries 7). Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check whether the application was invoked, nor that the connection is closed after the 400.

Rack Proof: The first chunk declares 5 octets, and after hello the chunked grammar needs CRLF but finds !!, so the body is malformed: under HTTP-CHUNKED-MALFORMED (must) the application must not complete reading it, any response must be an error status, and nothing after it on the connection, the leftover octets !! CRLF 0 CRLF CRLF included, may be delivered or answered. A 400 is the recommended answer and passes whether or not the server then closes; any other 4xx or 5xx, or a close without a response, is permitted and reported only as HTTP-MALFORMED-CLOSE (should) not followed. A 2xx, an application that reads the body to its end, a second response to the leftover octets, or neither answering nor closing fails, and an error response that carries Connection: close must be followed by a close (HTTP-CLOSE-AFTER-CLOSE-SENT, must).

Why they differ: Rack Proof passes any 4xx or 5xx, or a close without a response, where Http11Probe passes only 400 or no response: section 7.1, which Http11Probe cites, gives the chunk grammar but names no status for a body that does not match it, and the text that names 400 is a SHOULD, RFC 9112 section 2.2: "the server SHOULD respond with a 400 (Bad Request) response and close the connection". So a server that answers 500 passes Rack Proof with a recommendation not followed and fails Http11Probe. In the other direction Rack Proof fails a server that neither answers nor closes, which Http11Probe passes as a read timeout, and one whose application completes reading the body or that answers the leftover octets as a further request, which Http11Probe does not check.

### SMUG-CHUNK-LF-TERM

Http11Probe's test "SMUG-CHUNK-LF-TERM".

It is covered by the scenario "http11probe/SMUG-CHUNK-LF-TERM".

Http11Probe (RFC 9112 §7.1): RfcLevel May. One write of the whole request, then one response read (5 s read timeout). POST / with Transfer-Encoding: chunked and the body 5 CRLF hello LF 0 CRLF CRLF (bare LF after the chunk-data). Pass: a 400 response, or no response with the connection closed by the server. Warn: any 2xx (it cites the RFC 9112 section 2.2 bare-LF MAY). Fail: any other status (e.g. 408, 500), or no response before the timeout. Scored: the code leaves Scored at its default true, although the documentation page calls the test unscored.

Rack Proof: The chunk-data hello is followed by a bare LF where the chunked grammar requires CRLF, and the bare-LF allowance of RFC 9112 section 2.2 covers only the start-line and fields, so the body is malformed: under HTTP-CHUNKED-MALFORMED (must) the application must not complete reading it, any response must be an error status, and nothing after it on the connection may be delivered or answered. A 400 is the recommended answer and passes whether or not the server then closes; any other 4xx or 5xx, or a close without a response, is permitted and reported only as HTTP-MALFORMED-CLOSE (should) not followed. A 2xx, including one after the application read hello as the body, or neither answering nor closing fails, and an error response that carries Connection: close must be followed by a close (HTTP-CLOSE-AFTER-CLOSE-SENT, must).

Why they differ: Rack Proof passes any 4xx or 5xx, where Http11Probe fails every status other than 400 (408 and 500 among them), because the text that names 400 for octets that do not match the grammar is a SHOULD, RFC 9112 section 2.2: "the server SHOULD respond with a 400 (Bad Request) response and close the connection". On a 2xx Http11Probe only warns, citing the bare-LF allowance, while Rack Proof fails it: that allowance is limited to the start-line and fields (RFC 9112 section 2.2: "Although the line terminator for the start-line and fields is the sequence CRLF, a recipient MAY recognize a single LF as a line terminator and ignore any preceding CR."), and the CRLF after chunk-data ends neither. Rack Proof also fails an application that completes reading the body, which Http11Probe cannot see.

### SMUG-CHUNK-EXT-CTRL

Http11Probe's test "SMUG-CHUNK-EXT-CTRL".

It is covered by the scenario "http11probe/SMUG-CHUNK-EXT-CTRL".

Http11Probe (RFC 9112 §7.1.1): Scored, RfcLevel Must. One write of the whole request, then one response read (5 s read timeout). POST / with Transfer-Encoding: chunked and the body 5 ; NUL ext CRLF hello CRLF 0 CRLF CRLF. Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check whether the application was invoked, nor that the connection is closed after the 400.

Rack Proof: After the semicolon, chunk-ext needs a chunk-ext-name, which is a token, and NUL is not a token character, so the chunk-size line 5; NUL ext does not match the chunk grammar (the NUL rule of RFC 9110 section 5.5 is for field values, not chunk extensions). Under HTTP-CHUNKED-MALFORMED (must) the application must not complete reading the body, any response must be an error status, and nothing after it on the connection may be delivered or answered. A 400 is the recommended answer and passes whether or not the server then closes; any other 4xx or 5xx, or a close without a response, is permitted and reported only as HTTP-MALFORMED-CLOSE (should) not followed. Skipping the extension and answering 2xx for body hello, or neither answering nor closing, fails, and an error response that carries Connection: close must be followed by a close (HTTP-CLOSE-AFTER-CLOSE-SENT, must).

Why they differ: Rack Proof passes any 4xx or 5xx, or a close without a response, where Http11Probe passes only 400 or no response, because the text that names 400 for octets that do not match the grammar is a SHOULD, RFC 9112 section 2.2: "the server SHOULD respond with a 400 (Bad Request) response and close the connection"; so a server that answers 500 passes Rack Proof with a recommendation not followed and fails Http11Probe. Section 7.1.1's "A recipient MUST ignore unrecognized chunk extensions." does not license accepting the line, since ; NUL ext is not a chunk extension under the grammar, so both tools fail a 2xx. In the other direction Rack Proof fails a server that neither answers nor closes, which Http11Probe passes as a read timeout, and one whose application completes reading the body, which Http11Probe cannot see.

### SMUG-CHUNK-EXT-CR

Http11Probe's test "SMUG-CHUNK-EXT-CR".

It is covered by the scenario "http11probe/SMUG-CHUNK-EXT-CR".

Http11Probe (RFC 9112 §7.1.1): Scored, RfcLevel Must. One write of the whole request, then one response read (5 s read timeout). POST / with Transfer-Encoding: chunked and the body 5;a CR X CRLF hello CRLF 0 CRLF CRLF (a bare CR inside the chunk extension). Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check whether the application was invoked, nor that the connection is closed after the 400.

Rack Proof: The bare CR inside 5;a CR X leaves the chunk-size line not terminated by CRLF; RFC 9112 section 2.2 has a recipient treat an element containing a bare CR as invalid or replace the CR with SP, and even read as 5;a X the line does not match chunk-ext, so the body is malformed. Under HTTP-CHUNKED-MALFORMED (must) the application must not complete reading it, any response must be an error status, and nothing after it on the connection may be delivered or answered. A 400 is the recommended answer and passes whether or not the server then closes; any other 4xx or 5xx, or a close without a response, is permitted and reported only as HTTP-MALFORMED-CLOSE (should) not followed. Skipping the extension and answering 2xx for body hello, or neither answering nor closing, fails, and an error response that carries Connection: close must be followed by a close (HTTP-CLOSE-AFTER-CLOSE-SENT, must).

Why they differ: Rack Proof passes any 4xx or 5xx, or a close without a response, where Http11Probe passes only 400 or no response, because the text that names 400 for octets that do not match the grammar is a SHOULD, RFC 9112 section 2.2: "the server SHOULD respond with a 400 (Bad Request) response and close the connection"; so a server that answers 500 passes Rack Proof with a recommendation not followed and fails Http11Probe. RFC 9112 section 2.2's "A recipient of such a bare CR MUST consider that element to be invalid or replace each bare CR with SP before processing the element or forwarding the message." leaves no reading under which the line is a valid chunk-size line, so both tools fail a 2xx. In the other direction Rack Proof fails a server that neither answers nor closes, which Http11Probe passes as a read timeout, and one whose application completes reading the body, which Http11Probe cannot see.

### SMUG-TE-VTAB

Http11Probe's test "SMUG-TE-VTAB".

It is covered by the scenario "http11probe/SMUG-TE-VTAB".

Http11Probe (RFC 9112 §6.1): Scored, RfcLevel Must. One write of the whole request, then one response read (5 s read timeout). POST / with Transfer-Encoding: VT chunked and Content-Length: 5, then hello. Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check whether the application was invoked, nor that the connection is closed after the 400. A behavioral note labels a 2xx echoing hello 'Used CL' and an empty echo 'Used TE'. The documentation page also cites RFC 9110 section 5.5.

Rack Proof: VT is a control octet, not whitespace, so the Transfer-Encoding value VT chunked is invalid, and the oracle offers a choice: reject the request for the control octet (HTTP-FIELD-VALUE-CONTROL, should) and close the connection after responding (HTTP-TRANSFER-ENCODING-CLOSE, must), or keep the octet, in which case chunked is not the final coding and the response must be 400 or 501 followed by a close (HTTP-TRANSFER-ENCODING-NOT-CHUNKED and HTTP-FRAMING-ERROR-CLOSE, must). No alternative delivers the request, so the application must not complete reading a body, and a 2xx, including one for hello framed by the Content-Length, or no response on a connection left open, fails under HTTP-TRANSFER-ENCODING-NOT-CHUNKED. A 400 or 501 followed by a close is the expected answer; any other 4xx or 5xx followed by a close, or a close without a response, passes and is reported as HTTP-MALFORMED-CLOSE (should) not followed, and an error response on a connection left open fails (HTTP-TRANSFER-ENCODING-CLOSE or HTTP-FRAMING-ERROR-CLOSE, must). A response that carries Connection: close must be followed by a close (HTTP-CLOSE-AFTER-CLOSE-SENT, must), and every response the server writes is judged by the response rules, so a 4xx must carry a Date field (HTTP-DATE-ORIGIN, must).

Why they differ: Rack Proof passes any 4xx or 5xx that does not deliver the request, meets the response rules (a 4xx must carry a Date field) and is followed by a close, and a close without a response, where Http11Probe passes only 400 or no response: rejecting for the control octet rests on a SHOULD (RFC 9112 section 2.2: "the server SHOULD respond with a 400 (Bad Request) response and close the connection"), and the reading that keeps VT chunked as a coding the server does not understand admits 501 (RFC 9112 section 6.1: "A server that receives a request message with a transfer coding it does not understand SHOULD respond with 501 (Not Implemented)."). So a server that answers 501 or 500 and closes passes Rack Proof and fails Http11Probe. In the other direction Rack Proof fails a server that neither answers nor closes, which Http11Probe passes as a read timeout, one that answers 400 and leaves the connection open, which Http11Probe passes since it does not check the close, and one that answers 400 without a Date field, which Http11Probe passes since it checks only the status.

### SMUG-TE-FORMFEED

Http11Probe's test "SMUG-TE-FORMFEED".

It is covered by the scenario "http11probe/SMUG-TE-FORMFEED".

Http11Probe (RFC 9112 §6.1): Scored, RfcLevel Must. One write of the whole request, then one response read (5 s read timeout). POST / with Transfer-Encoding: FF chunked and Content-Length: 5, then hello. Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check whether the application was invoked, nor that the connection is closed after the 400. A behavioral note labels a 2xx echoing hello 'Used CL' and an empty echo 'Used TE'. The documentation page also cites RFC 9110 section 5.5.

Rack Proof: FF is a control octet, not whitespace, so the Transfer-Encoding value FF chunked is invalid, and the oracle offers a choice: reject the request for the control octet (HTTP-FIELD-VALUE-CONTROL, should) and close the connection after responding (HTTP-TRANSFER-ENCODING-CLOSE, must), or keep the octet, in which case chunked is not the final coding and the response must be 400 or 501 followed by a close (HTTP-TRANSFER-ENCODING-NOT-CHUNKED and HTTP-FRAMING-ERROR-CLOSE, must). No alternative delivers the request, so the application must not complete reading a body, and a 2xx, including one for hello framed by the Content-Length, or no response on a connection left open, fails under HTTP-TRANSFER-ENCODING-NOT-CHUNKED. A 400 or 501 followed by a close is the expected answer; any other 4xx or 5xx followed by a close, or a close without a response, passes and is reported as HTTP-MALFORMED-CLOSE (should) not followed, and an error response on a connection left open fails (HTTP-TRANSFER-ENCODING-CLOSE or HTTP-FRAMING-ERROR-CLOSE, must). A response that carries Connection: close must be followed by a close (HTTP-CLOSE-AFTER-CLOSE-SENT, must), and a 4xx must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Rack Proof passes any 4xx or 5xx that does not deliver the request and is followed by a close (a 4xx must carry a Date field), and a close without a response, where Http11Probe passes only 400 or no response: rejecting for the control octet rests on a SHOULD (RFC 9112 section 2.2: "the server SHOULD respond with a 400 (Bad Request) response and close the connection"), and the reading that keeps FF chunked as a coding the server does not understand admits 501 (RFC 9112 section 6.1: "A server that receives a request message with a transfer coding it does not understand SHOULD respond with 501 (Not Implemented)."). So a server that answers 501 or 500 and closes passes Rack Proof and fails Http11Probe. In the other direction Rack Proof fails a server that neither answers nor closes, which Http11Probe passes as a read timeout, and one that answers 400 and leaves the connection open, which Http11Probe passes since it does not check the close.

### SMUG-TE-NULL

Http11Probe's test "SMUG-TE-NULL".

It is covered by the scenario "http11probe/SMUG-TE-NULL".

Http11Probe (RFC 9112 §6.1): Scored, RfcLevel Must. One write of the whole request, then one response read (5 s read timeout). POST / with Transfer-Encoding: chunked NUL (0x00 after chunked) and Content-Length: 5, then hello. Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check whether the application was invoked, nor that the connection is closed after the 400. A behavioral note labels a 2xx echoing hello 'Used CL' and an empty echo 'Used TE'. The documentation page also cites RFC 9110 section 5.5.

Rack Proof: RFC 9110 section 5.5 has a recipient of NUL in a field value reject the message or replace the NUL with SP, and the oracle offers both under HTTP-FIELD-VALUE-NUL (must): reject the request, or read the value as chunked, which overrides the Content-Length, so that hello is a chunked body whose first chunk-size line does not start with a hexadecimal digit (HTTP-CHUNKED-MALFORMED, must). Either way the application must not complete reading a body, any response must be an error status, and the server must close after its response (HTTP-TRANSFER-ENCODING-CLOSE, must); a 2xx, including one for hello framed by the Content-Length, or no response on a connection left open, fails. A 400 followed by a close is the recommended answer; any other 4xx or 5xx followed by a close, or a close without a response, passes and is reported as HTTP-MALFORMED-CLOSE (should) not followed, and an error response on a connection left open fails under HTTP-TRANSFER-ENCODING-CLOSE. A response that carries Connection: close must be followed by a close (HTTP-CLOSE-AFTER-CLOSE-SENT, must), and a 4xx must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Rack Proof passes any 4xx or 5xx followed by a close (a 4xx must carry a Date field), and a close without a response, where Http11Probe passes only 400 or no response: RFC 9110 section 5.5 says the recipient "MUST either reject the message or replace each of those characters with SP" without naming a status, and the text that names 400 is a SHOULD, RFC 9112 section 2.2: "the server SHOULD respond with a 400 (Bad Request) response and close the connection". So a server that answers 500 and closes passes Rack Proof with a recommendation not followed and fails Http11Probe. In the other direction Rack Proof fails a server that neither answers nor closes, which Http11Probe passes as a read timeout, and one that answers 400 and leaves the connection open, which Http11Probe passes since it does not check the close.

### SMUG-CHUNK-LF-TRAILER

Http11Probe's test "SMUG-CHUNK-LF-TRAILER".

It is covered by the scenario "http11probe/SMUG-CHUNK-LF-TRAILER".

Http11Probe (RFC 9112 §7.1): RfcLevel May. One write of the whole request, then one response read (5 s read timeout). POST / with Transfer-Encoding: chunked and the body 5 CRLF hello CRLF 0 CRLF LF (the empty line ending the chunked body is a bare LF). Pass: a 400 response, or no response with the connection closed by the server. Warn: any 2xx (it cites the RFC 9112 section 2.2 bare-LF MAY). Fail: any other status (e.g. 408, 500), or no response before the timeout. Scored: the code leaves Scored at its default true, although the documentation page calls the test unscored.

Rack Proof: The empty line that ends the chunked body after 0 CRLF is a bare LF, and HTTP-LINE-TERMINATOR (must) lets the server either reject it or read it as a line terminator. Rejecting, the server answers 400, or any other 4xx or 5xx or closes without a response, which is permitted but reported against HTTP-MALFORMED-CLOSE (should); either way nothing after the request may be delivered or answered on the connection (HTTP-CHUNKED-MALFORMED), though closing is not required. Accepting, it delivers the request once (RACK-APP-INVOKED-ONCE) with the body hello (RACK-INPUT-BODY), CONTENT_LENGTH absent or 5 and HTTP_TRANSFER_ENCODING absent or chunked, sends the application's 200 (RACK-RESPONSE-DELIVERED), and may keep the connection open. The server may instead refuse the chunked content with 411 (HTTP-LENGTH-REQUIRED) or 413 (HTTP-CONTENT-TOO-LARGE), both should-level permissions. Waiting without answering or closing fails.

Why they differ: Rack Proof passes any 4xx or 5xx rejection, 408 and 500 included, reporting only HTTP-MALFORMED-CLOSE (should) when it is not 400, and passes 411 and 413, which RFC 9112 section 6.3 and RFC 9110 section 15.5.14 permit; Http11Probe fails every status other than 400 and 2xx. The pinned text that names 400 for input outside the grammar is a SHOULD: "the server SHOULD respond with a 400 (Bad Request) response and close the connection" (RFC 9112 section 2.2). Rack Proof also passes outright the delivered 2xx that Http11Probe warns on, since the same section says "a recipient MAY recognize a single LF as a line terminator and ignore any preceding CR". Both fail a server that neither answers nor closes.

### SMUG-TE-IDENTITY

Http11Probe's test "SMUG-TE-IDENTITY".

It is covered by the scenario "http11probe/SMUG-TE-IDENTITY".

Http11Probe (RFC 9112 §7): Scored, at the default RfcLevel Must. One write of POST / with Transfer-Encoding: identity and Content-Length: 5, then hello; one response read (5 s timeout). Pass: a 400 or 501 response (connection open or not), or no response with the connection closed by the server. Fail: any other status (2xx included), or no response before the read times out. Its behavioral note reports whether a 2xx echoed hello (Content-Length framing). It does not check whether the application was invoked, nor that the connection is closed after the error.

Rack Proof: The only transfer coding is identity, so chunked is not the final transfer coding and the body length cannot be determined: the request must not be delivered to the application, and the Content-Length must not be used to frame the body (HTTP-TRANSFER-ENCODING-NOT-CHUNKED, must). The response status must be 400 or 501, 501 because the server does not understand the coding; any other status, a 2xx included, a close without a response, or no answer fails. After the response the server must close the connection and deliver nothing further from it (HTTP-FRAMING-ERROR-CLOSE, must), so an error response on a connection left open fails. A 400 must carry a Date field (HTTP-DATE-ORIGIN), and an error response the server writes should carry content explaining the error (HTTP-ERROR-RESPONSE-EXPLANATION, should).

### SMUG-CHUNK-NEGATIVE

Http11Probe's test "SMUG-CHUNK-NEGATIVE".

It is covered by the scenario "http11probe/SMUG-CHUNK-NEGATIVE".

Http11Probe (RFC 9112 §7.1): Scored, at the default RfcLevel Must. One write of POST / with Transfer-Encoding: chunked and the body -1 CRLF hello CRLF 0 CRLF CRLF, then one response read (5 s timeout). Pass: a 400 response, or no parsable response at all (ExpectedStatus 400 with AllowConnectionClose: a null response passes whether the server closed or the read timed out). Fail: any other status. It does not check whether the application was invoked, nor that the connection is closed after the 400.

Rack Proof: The chunk-size line -1 does not match chunk-size = 1*HEXDIG, so the chunked body is malformed: the application must never read it as complete, any response must be an error status, and nothing after it may be delivered or answered on the connection (HTTP-CHUNKED-MALFORMED, must). The recommended answer is 400 (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx, or a close without a response, is permitted and reported as that recommendation not followed. Closing the connection after the response is not required. A 2xx, an application that completes reading the body, or no answer on a connection left open fails.

Why they differ: Rack Proof passes any 4xx or 5xx status, reporting HTTP-MALFORMED-CLOSE (should) when it is not 400, where Http11Probe fails every status other than 400: the pinned text that names 400 for a body outside the chunked grammar is a SHOULD, "the server SHOULD respond with a 400 (Bad Request) response and close the connection" (RFC 9112 section 2.2). In the other direction Http11Probe passes a read timeout with no response, which Rack Proof fails when the connection stays open. Rack Proof also fails a server whose application completes reading the body, or that delivers or answers anything after the error, which Http11Probe does not check.

### SMUG-TRANSFER_ENCODING

Http11Probe's test "SMUG-TRANSFER_ENCODING".

It is covered by the scenario "http11probe/SMUG-TRANSFER_ENCODING".

Http11Probe (RFC 9112 §6.1): Unscored (Scored = false), at the default RfcLevel Must. One write of POST / with Transfer_Encoding: chunked (underscore) and Content-Length: 5, then hello; one response read (5 s timeout). Pass: a 400 response, or no response with the connection closed by the server. Warn: any 2xx (its behavioral note says whether an echoed body was hello, Content-Length framing, or empty, chunked framing). Fail: any other status, or no response before the read times out.

Rack Proof: Transfer_Encoding is a valid field name but not Transfer-Encoding, so the body is the five octets hello that the Content-Length frames. Under SEC-FIELD-NAME-UNDERSCORE (must, project policy) the server either refuses the request with any 4xx or 5xx or a close, without invoking the application, or delivers it once (RACK-APP-INVOKED-ONCE) with the underscore field dropped: HTTP_TRANSFER_ENCODING must be absent, because security policy section 5 reserves that key, which would announce a chunked framing the server did not apply. A delivered request carries CONTENT_LENGTH 5 (RACK-ENV-CONTENT-FIELDS), no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT) and the body hello (RACK-INPUT-BODY), and the application's 200 is sent (RACK-RESPONSE-DELIVERED). A 413 is also permitted (HTTP-CONTENT-TOO-LARGE, should), and after any of these the connection may stay open. Reading the field as Transfer-Encoding and waiting for a chunked body, or otherwise giving no answer, fails.

Why they differ: Rack Proof passes a refusal with any 4xx or 5xx status, and a 413 under HTTP-CONTENT-TOO-LARGE, where Http11Probe passes only 400 or a close: the refusal rests on project policy (security policy section 5), not on an RFC, and no text names a status for it. Rack Proof also passes a 2xx that drops the field and frames the body by the Content-Length, which Http11Probe warns on, since by the RFCs the field is merely unrecognized: "Other recipients SHOULD ignore unrecognized header and trailer fields." (RFC 9110 section 5.1). In the other direction Rack Proof fails a 2xx after delivering the field as HTTP_TRANSFER_ENCODING, which Http11Probe only warns on, because under the CGI naming rule ("The HTTP header field name is converted to upper case, has all occurrences of "-" replaced with "_" and has "HTTP_" prepended to give the meta-variable name.", RFC 3875 section 4.1.18) the application cannot tell it from a real Transfer-Encoding: chunked.

### SMUG-CL-COMMA-SAME

Http11Probe's test "SMUG-CL-COMMA-SAME".

It is covered by the scenario "http11probe/SMUG-CL-COMMA-SAME".

Http11Probe (RFC 9110 §8.6): Unscored (Scored = false), at the default RfcLevel Must. One write of POST / with Content-Length: 5, 5 and the body hello, then one response read (5 s timeout). Pass: a 400 response (connection open or not), or no response with the connection closed by the server. Warn: any 2xx. Fail: any other status, or no response before the read times out. It does not check the value the application saw, nor that the connection is closed after a 400.

Rack Proof: Every member of Content-Length: 5, 5 is the same decimal value, so HTTP-CONTENT-LENGTH-REPEATED (must) permits two outcomes. The server may reject with exactly 400, without invoking the application, and must then close the connection and deliver nothing further from it (HTTP-FRAMING-ERROR-CLOSE, must). Or it delivers the request once (RACK-APP-INVOKED-ONCE) with CONTENT_LENGTH 5, never the list (HTTP-CONTENT-LENGTH-REPEATED), no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT) and the body hello (RACK-INPUT-BODY), sends the application's 200 (RACK-RESPONSE-DELIVERED), and may keep the connection open for a request starting at octet 65; on that branch a 413 is also permitted (HTTP-CONTENT-TOO-LARGE, should). Any other status, a close without a response, a 400 on a connection left open, or no answer fails.

Why they differ: Rack Proof permits a 413 under HTTP-CONTENT-TOO-LARGE, which Http11Probe fails, since RFC 9110 section 15.5.14 lets a server refuse content "larger than the server is willing or able to process". It also passes the 2xx with the single value that Http11Probe warns on, because RFC 9110 section 8.6 says a recipient of such a list "MAY either reject the message as invalid or replace that invalid field value with a single instance of the decimal value". In the other direction Rack Proof treats a rejection of the list as an invalid Content-Length under RFC 9112 section 6.3, whose text is "the server MUST respond with a 400 (Bad Request) status code and then close the connection", so it fails a close without a response and a 400 on a connection left open, both of which Http11Probe passes.

### SMUG-CL-COMMA-TRIPLE

Http11Probe's test "SMUG-CL-COMMA-TRIPLE".

It is covered by the scenario "http11probe/SMUG-CL-COMMA-TRIPLE".

Http11Probe (RFC 9110 §8.6): Unscored (Scored = false), at the default RfcLevel Must. One write of POST / with Content-Length: 5, 5, 5 and the body hello, then one response read (5 s timeout). Pass: a 400 response (connection open or not), or no response with the connection closed by the server. Warn: any 2xx. Fail: any other status, or no response before the read times out. It does not check the value the application saw, nor that the connection is closed after a 400.

Rack Proof: Every member of Content-Length: 5, 5, 5 is the same decimal value, so HTTP-CONTENT-LENGTH-REPEATED (must) permits two outcomes. The server may reject with exactly 400, without invoking the application, and must then close the connection and deliver nothing further from it (HTTP-FRAMING-ERROR-CLOSE, must). Or it delivers the request once (RACK-APP-INVOKED-ONCE) with CONTENT_LENGTH 5, never the list (HTTP-CONTENT-LENGTH-REPEATED), no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT) and the body hello (RACK-INPUT-BODY), sends the application's 200 (RACK-RESPONSE-DELIVERED), and may keep the connection open for a request starting at octet 68; on that branch a 413 is also permitted (HTTP-CONTENT-TOO-LARGE, should). Any other status, a close without a response, a 400 on a connection left open, or no answer fails.

Why they differ: Rack Proof permits a 413 under HTTP-CONTENT-TOO-LARGE, which Http11Probe fails, since RFC 9110 section 15.5.14 lets a server refuse content "larger than the server is willing or able to process". It also passes the 2xx with the single value that Http11Probe warns on, because RFC 9110 section 8.6 says a recipient of such a list "MAY either reject the message as invalid or replace that invalid field value with a single instance of the decimal value". In the other direction Rack Proof treats a rejection of the list as an invalid Content-Length under RFC 9112 section 6.3, whose text is "the server MUST respond with a 400 (Bad Request) status code and then close the connection", so it fails a close without a response and a 400 on a connection left open, both of which Http11Probe passes.

### SMUG-CHUNKED-WITH-PARAMS

Http11Probe's test "SMUG-CHUNKED-WITH-PARAMS".

It is covered by the scenario "http11probe/SMUG-CHUNKED-WITH-PARAMS".

Http11Probe (RFC 9112 §7): Unscored (Scored = false), at the default RfcLevel Must. One write of POST / with Transfer-Encoding: chunked;ext=val and Content-Length: 5, then hello; one response read (5 s timeout). Pass: a 400 response, or no response with the connection closed by the server. Warn: any 2xx (its behavioral note says whether an echoed body was hello, Content-Length framing, or empty, chunked framing). Fail: any other status, or no response before the read times out.

Rack Proof: The oracle reads chunked;ext=val as the chunked coding with a parameter, so chunked is final and the Transfer-Encoding overrides the Content-Length; the octets hello then start a chunk-size line with h, which is not a hexadecimal digit. The body is malformed: the application must never read it as complete and any response must be an error status (HTTP-CHUNKED-MALFORMED, must). The recommended answer is 400 (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx, or a close without a response, is permitted and reported as that recommendation not followed. Because the request carries both Transfer-Encoding and Content-Length, the server must close the connection after its answer and deliver nothing further (HTTP-TRANSFER-ENCODING-CLOSE, must). A 2xx, including one that delivers hello framed by the Content-Length, an answer on a connection left open, or waiting without an answer fails.

Why they differ: Rack Proof passes any 4xx or 5xx followed by a close, reporting HTTP-MALFORMED-CLOSE (should) when it is not 400, where Http11Probe fails every status other than 400: the pinned texts that ask for an error here are SHOULDs, "The chunked coding does not define any parameters. Their presence SHOULD be treated as an error." (RFC 9112 section 7.1) and the 400 of RFC 9112 section 2.2. In the other direction Rack Proof fails a 2xx, which Http11Probe only warns on, because framing by the Content-Length is wrong once "the Transfer-Encoding overrides the Content-Length" (RFC 9112 section 6.3). It also fails a 400 on a connection left open, which Http11Probe passes: "Regardless, the server MUST close the connection after responding to such a request to avoid the potential attacks." (RFC 9112 section 6.1).

### SMUG-EXPECT-100-CL

Http11Probe's test "SMUG-EXPECT-100-CL".

It is covered by the scenario "http11probe/SMUG-EXPECT-100-CL".

Http11Probe (RFC 9110 §10.1.1): Unscored (Scored = false), at the default RfcLevel Must. One write of POST / with Content-Length: 5 and Expect: 100-continue, then hello (the body is sent without waiting for a 100); one response read (5 s timeout), of which only the first response is parsed, with no skipping of 1xx. Pass: a 400 response, or no response with the connection closed by the server. Warn: a 100 (Continue) or any 2xx. Fail: any other status, or no response before the read times out.

Rack Proof: The request is valid and its content arrives with the head, so the server must deliver it once (RACK-APP-INVOKED-ONCE) with the body hello (RACK-INPUT-BODY) and CONTENT_LENGTH 5 (RACK-ENV-CONTENT-FIELDS), and send the application's 200 and body (RACK-RESPONSE-DELIVERED) with a Date field (HTTP-DATE-ORIGIN). HTTP_EXPECT, when present, holds 100-continue (RACK-ENV-HTTP-FIELDS), and its presence is recommended (RACK-ENV-HTTP-CORRESPONDENCE, should). A 100 (Continue) before the 200 is permitted and so is omitting it: HTTP-EXPECT-CONTINUE requires an answer without waiting only when the client holds the content back. The only refusal permitted is 413 (HTTP-CONTENT-TOO-LARGE, should), and after its response the server may keep the connection open; a 400 or any other refusal, a close without a response, or no answer fails.

Why they differ: Http11Probe passes a 400 or a close without a response and only warns on a 100 or a 2xx, while Rack Proof fails a 400 and a close and requires the application's 200 (or a 413): the request is valid, and RFC 9110 section 10.1.1 provides for exactly this case, "A server MAY omit sending a 100 (Continue) response if it has already received some or all of the content for the corresponding request, or if the framing indicates that there is no content." Rack Proof reads a 100 as an interim response and checks the final response after it, where Http11Probe parses only the first response. Http11Probe also fails a 413, which Rack Proof permits under HTTP-CONTENT-TOO-LARGE.

### SMUG-TRAILER-CL

Http11Probe's test "SMUG-TRAILER-CL".

It is covered by the scenario "http11probe/SMUG-TRAILER-CL".

Http11Probe (RFC 9110 §6.5.1): Unscored (Scored = false), at the default RfcLevel Must. One write of POST / with Transfer-Encoding: chunked and the body 5 CRLF hello CRLF 0 CRLF, a trailer field line Content-Length: 50 CRLF, and the final CRLF; one response read (5 s timeout). Pass: a 400 response, or no response with the connection closed by the server. Warn: any 2xx (the server processed the chunked body and ignored the trailer). Fail: any other status, or no response before the read times out. Its own description says the trailer Content-Length must be ignored, yet it passes a refusal and warns on ignoring it.

Rack Proof: The trailer section is valid syntax, so the oracle offers a choice: without invoking the application the server may refuse the content with 413 (HTTP-CONTENT-TOO-LARGE) or the chunked body with 411 (HTTP-LENGTH-REQUIRED), permissions granted at should level that pass without a note, or it delivers the request. Delivered, the request reaches the application once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD POST and the body hello (RACK-INPUT-BODY), and the trailer field is not merged: CONTENT_LENGTH, if present, is 5 and never 50 (HTTP-TRAILER-NOT-MERGED), and there is no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT). The client must receive the application's 200 (RACK-RESPONSE-DELIVERED) with a Date field (HTTP-DATE-ORIGIN). A 400 or any other refusal, a close without a response, or no answer fails RACK-APP-INVOKED-ONCE; on every path the server may close after its response or keep the connection open, with a next request starting after the empty line that ends the trailer section.

Why they differ: The tools grade opposite ways: Http11Probe passes a 400 or a close without a response and warns on a 2xx, while Rack Proof fails a 400 and a close and permits delivery, a 411 or a 413, the last two of which Http11Probe fails. The prohibition Http11Probe cites binds the sender, "A sender MUST NOT generate a trailer field unless the sender knows the corresponding header field name's definition permits the field to be sent in trailers." (RFC 9110 section 6.5.1), while a recipient is told only not to merge such a field and may discard it, "A recipient that removes the chunked coding from a message MAY selectively retain or discard the received trailer fields." (RFC 9112 section 7.1.2). A late Content-Length changes neither the framing, which the header section fixed, nor the request's metadata unless the server merges it, which Rack Proof fails under HTTP-TRAILER-NOT-MERGED and Http11Probe cannot observe. The 411 and 413 are the refusals RFC 9112 section 6.3 grants for a body without a Content-Length ("A server MAY reject a request that contains a message body but not a Content-Length by responding with 411 (Length Required).") and RFC 9110 section 15.5.14 grants for content "larger than the server is willing or able to process".

### SMUG-TRAILER-TE

Http11Probe's test "SMUG-TRAILER-TE".

It is covered by the scenario "http11probe/SMUG-TRAILER-TE".

Http11Probe (RFC 9110 §6.5.1): One write of POST / with Host, Transfer-Encoding: chunked, the chunk 5/hello, the last chunk 0 and a trailer section holding Transfer-Encoding: chunked, then the empty line; one response read (5 s read timeout). Unscored (Scored = false; RfcLevel defaults to Must). Pass: a 400, or no response with the connection closed by the server. Warn: any 2xx. Fail: any other status (e.g. 500), or no response before the timeout.

Rack Proof: The trailer section is valid syntax, so the oracle offers a choice: without invoking the application the server may refuse the content with 413 (HTTP-CONTENT-TOO-LARGE) or the chunked body with 411 (HTTP-LENGTH-REQUIRED), permissions granted at should level that pass without a note, or it delivers the request. Delivered, the request reaches the application once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD POST and the body hello (RACK-INPUT-BODY); HTTP_TRANSFER_ENCODING, if present, is chunked alone, never a value combined with the trailer field (HTTP-TRAILER-NOT-MERGED), CONTENT_LENGTH, if present, is 5 (RACK-ENV-CONTENT-FIELDS), and there is no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT). The client must receive the application's 200 (RACK-RESPONSE-DELIVERED) with a Date field (HTTP-DATE-ORIGIN). A 400 or any other refusal, a close without a response, or no answer fails RACK-APP-INVOKED-ONCE; on every path the server may close after its response or keep the connection open, with a next request starting after the empty line that ends the trailer section.

Why they differ: The tools grade opposite ways: Http11Probe passes a 400 or a close without a response and warns on a 2xx, while Rack Proof fails a 400 and a close and permits delivery, a 411 or a 413, the last two of which Http11Probe fails. The prohibition Http11Probe cites binds the sender, "A sender MUST NOT generate a trailer field unless the sender knows the corresponding header field name's definition permits the field to be sent in trailers." (RFC 9110 section 6.5.1), while a recipient is told only not to merge such a field and may discard it, "A recipient that removes the chunked coding from a message MAY selectively retain or discard the received trailer fields." (RFC 9112 section 7.1.2). A Transfer-Encoding trailer cannot reframe a body that has already ended, since choices made from the header section "cannot be unmade by the later discovery of trailer fields" (RFC 9110 section 6.5), so the risk lies only in merging, which Rack Proof fails under HTTP-TRAILER-NOT-MERGED and Http11Probe cannot observe. The 411 and 413 are the refusals RFC 9112 section 6.3 grants for a body without a Content-Length ("A server MAY reject a request that contains a message body but not a Content-Length by responding with 411 (Length Required).") and RFC 9110 section 15.5.14 grants for content "larger than the server is willing or able to process".

### SMUG-TRAILER-HOST

Http11Probe's test "SMUG-TRAILER-HOST".

It is covered by the scenario "http11probe/SMUG-TRAILER-HOST".

Http11Probe (RFC 9110 §6.5.2): One write of POST / with Host, Transfer-Encoding: chunked, the chunk 5/hello, the last chunk 0 and a trailer section holding Host: evil.example.com, then the empty line; one response read (5 s read timeout). Unscored (Scored = false; RfcLevel defaults to Must). Pass: a 400, or no response with the connection closed by the server. Warn: any 2xx. Fail: any other status (e.g. 500), or no response before the timeout.

Rack Proof: The trailer section is valid syntax, so the oracle offers a choice: without invoking the application the server may refuse the content with 413 (HTTP-CONTENT-TOO-LARGE) or the chunked body with 411 (HTTP-LENGTH-REQUIRED), permissions granted at should level that pass without a note, or it delivers the request. Delivered, the request reaches the application once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD POST and the body hello (RACK-INPUT-BODY); HTTP_HOST, if present, is example.com from the header section, never evil.example.com or a combination of the two (HTTP-TRAILER-NOT-MERGED), and its absence is only a recommendation not followed (RACK-ENV-HTTP-CORRESPONDENCE, should). The client must receive the application's 200 (RACK-RESPONSE-DELIVERED) with a Date field (HTTP-DATE-ORIGIN). A 400 or any other refusal, a close without a response, or no answer fails RACK-APP-INVOKED-ONCE; on every path the server may close after its response or keep the connection open, with a next request starting after the empty line that ends the trailer section.

Why they differ: The tools grade opposite ways: Http11Probe passes a 400 or a close without a response and warns on a 2xx, while Rack Proof fails a 400 and a close and permits delivery, a 411 or a 413, the last two of which Http11Probe fails. The prohibition Http11Probe cites binds the sender, "A sender MUST NOT generate a trailer field unless the sender knows the corresponding header field name's definition permits the field to be sent in trailers." (RFC 9110 section 6.5.1), while a recipient is told only not to merge such a field and may discard it, "A recipient that removes the chunked coding from a message MAY selectively retain or discard the received trailer fields." (RFC 9112 section 7.1.2). The routing risk arises only if the trailer Host replaces the header one or is combined with it, and the text keeps them apart (a recipient "MAY treat the set of received trailer fields as a data structure of name/value pairs, similar to (but separate from) the header fields", RFC 9110 section 6.5.2), which Rack Proof checks under HTTP-TRAILER-NOT-MERGED and Http11Probe cannot observe. The 411 and 413 are the refusals RFC 9112 section 6.3 grants for a body without a Content-Length ("A server MAY reject a request that contains a message body but not a Content-Length by responding with 411 (Length Required).") and RFC 9110 section 15.5.14 grants for content "larger than the server is willing or able to process".

### SMUG-TRAILER-AUTH

Http11Probe's test "SMUG-TRAILER-AUTH".

It is covered by the scenario "http11probe/SMUG-TRAILER-AUTH".

Http11Probe (RFC 9110 §6.5.1): One write of POST / with Host, Transfer-Encoding: chunked, the chunk 5/hello, the last chunk 0 and a trailer section holding Authorization: Bearer evil, then the empty line; one response read (5 s read timeout). Unscored (Scored = false; RfcLevel defaults to Must). Pass: a 400, or no response with the connection closed by the server. Warn: any 2xx. Fail: any other status (e.g. 500), or no response before the timeout.

Rack Proof: The trailer section is valid syntax, so the oracle offers a choice: without invoking the application the server may refuse the content with 413 (HTTP-CONTENT-TOO-LARGE) or the chunked body with 411 (HTTP-LENGTH-REQUIRED), permissions granted at should level that pass without a note, or it delivers the request. Delivered, the request reaches the application once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD POST and the body hello (RACK-INPUT-BODY), and there is no HTTP_AUTHORIZATION, because the trailer field must not be merged into the header fields (HTTP-TRAILER-NOT-MERGED). The client must receive the application's 200 (RACK-RESPONSE-DELIVERED) with a Date field (HTTP-DATE-ORIGIN). A 400 or any other refusal, a close without a response, or no answer fails RACK-APP-INVOKED-ONCE; on every path the server may close after its response or keep the connection open, with a next request starting after the empty line that ends the trailer section.

Why they differ: The tools grade opposite ways: Http11Probe passes a 400 or a close without a response and warns on a 2xx, while Rack Proof fails a 400 and a close and permits delivery, a 411 or a 413, the last two of which Http11Probe fails. The prohibition Http11Probe cites binds the sender, "A sender MUST NOT generate a trailer field unless the sender knows the corresponding header field name's definition permits the field to be sent in trailers." (RFC 9110 section 6.5.1), while a recipient is told only not to merge such a field and may discard it, "A recipient that removes the chunked coding from a message MAY selectively retain or discard the received trailer fields." (RFC 9112 section 7.1.2). RFC 9110 section 6.5.1 counts authentication among the fields that "cannot be processed outside the header section" to explain the sender's prohibition; for a recipient the consequence is that the credential never reaches the application as a request header, which Rack Proof fails under HTTP-TRAILER-NOT-MERGED and Http11Probe cannot observe. The 411 and 413 are the refusals RFC 9112 section 6.3 grants for a body without a Content-Length ("A server MAY reject a request that contains a message body but not a Content-Length by responding with 411 (Length Required).") and RFC 9110 section 15.5.14 grants for content "larger than the server is willing or able to process".

### SMUG-HEAD-CL-BODY

Http11Probe's test "SMUG-HEAD-CL-BODY".

It is covered by the scenario "http11probe/SMUG-HEAD-CL-BODY".

Http11Probe (RFC 9110 §9.3.2): One write of HEAD / with Host and Content-Length: 5 followed by hello; one response read (5 s read timeout). Unscored (Scored = false; RfcLevel defaults to Must). Pass: a 400, or no response with the connection closed by the server. Warn: any 2xx. Fail: any other status, or no response before the timeout. It does not check whether hello was consumed or whether the HEAD response carried content.

Rack Proof: Framing does not depend on the method, so Content-Length: 5 frames hello as the body, and the oracle offers a choice: refuse the content with 413 without invoking the application (HTTP-CONTENT-TOO-LARGE, a should-level permission that passes without a note), or deliver the request. Delivered, it reaches the application once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD HEAD, CONTENT_LENGTH 5 (RACK-ENV-CONTENT-FIELDS) and no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT), and the application reads exactly hello (RACK-INPUT-BODY). The application returns 200, text/plain and the body hello as it would for GET; the client must get the 200 and its content-type (RACK-RESPONSE-DELIVERED) with no content after the header section (HTTP-HEAD-NO-CONTENT), and a Content-Length, if the server sends one, must be 5 (HTTP-HEAD-CONTENT-LENGTH). A 400 or any other refusal, a close without a response, or no answer fails RACK-APP-INVOKED-ONCE. After its response the server may close the connection or keep it open, and hello is never read as the start of a next request.

Why they differ: Http11Probe passes a 400 or a close without a response, warns on a 2xx and fails a 413, while Rack Proof fails the 400 and the close and passes the delivered 2xx and the 413, which RFC 9110 section 15.5.14 grants for content "larger than the server is willing or able to process". RFC 9112 section 6 says "Request message framing is independent of method semantics.", and RFC 9110 section 9.3.2 says content in a HEAD request "might lead some implementations to reject the request and close the connection because of its potential as a request smuggling attack", which describes practice and grants no permission; the key words of that paragraph bind the client and the origin server's reliance on private agreements. Rack Proof checks the smuggling risk directly, by requiring that hello is not read as a next request, and also the server's HEAD obligation, "the server MUST NOT send content in the response" (RFC 9110 section 9.3.2), which Http11Probe does not check here.

### SMUG-OPTIONS-CL-BODY

Http11Probe's test "SMUG-OPTIONS-CL-BODY".

It is covered by the scenario "http11probe/SMUG-OPTIONS-CL-BODY".

Http11Probe (RFC 9110 §9.3.7): One write of OPTIONS / with Host and Content-Length: 5 followed by hello (no Content-Type); one response read (5 s read timeout). Unscored (Scored = false; RfcLevel defaults to Must). Pass: a 400 or 405, or no response with the connection closed by the server. Warn: any 2xx. Fail: any other status, or no response before the timeout. It does not check whether hello was consumed; SMUG-OPTIONS-CL-BODY-DESYNC does that separately.

Rack Proof: Content-Length: 5 frames hello as the body whatever the method, so the oracle offers a choice: refuse the content with 413 without invoking the application (HTTP-CONTENT-TOO-LARGE, a should-level permission that passes without a note), or deliver the request. Delivered, it reaches the application once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD OPTIONS, PATH_INFO /, CONTENT_LENGTH 5 (RACK-ENV-CONTENT-FIELDS) and no HTTP_CONTENT_LENGTH or HTTP_CONTENT_TYPE (RACK-ENV-NO-HTTP-CONTENT), and the application reads exactly hello (RACK-INPUT-BODY). The application answers 200 with Allow: GET, HEAD, POST, OPTIONS and no content, and the client must receive that status, field and empty body (RACK-RESPONSE-DELIVERED) with a Date field (HTTP-DATE-ORIGIN). A 400 or 405 the server writes itself, any other refusal, a close without a response, or no answer fails RACK-APP-INVOKED-ONCE. After its response the server may close the connection or keep it open, and hello is never read as the start of a next request.

Why they differ: Http11Probe passes a 400, a 405 or a close without a response, warns on a 2xx and fails a 413, while Rack Proof fails a 400, 405 or close the server produces itself and passes the application's 2xx and a 413, which RFC 9110 section 15.5.14 grants for content "larger than the server is willing or able to process". Under Rack the status is the application's: RFC 9110 section 15.5.6 defines 405 for a method "known by the origin server but not supported by the target resource" and says "The origin server MUST generate an Allow header field in a 405 response containing a list of the target resource's currently supported methods.", a list only the application holds. The server's part is framing ("Request message framing is independent of method semantics.", RFC 9112 section 6), and the missing Content-Type breaks a client requirement ("A client that generates an OPTIONS request containing content MUST send a valid Content-Type header field describing the representation media type.", RFC 9110 section 9.3.7) that gives the server no rejection rule. With an application that answered 405 and Allow, a server that delivered the request would pass both tools.

### SMUG-CL-UNDERSCORE

Http11Probe's test "SMUG-CL-UNDERSCORE".

It is covered by the scenario "http11probe/SMUG-CL-UNDERSCORE".

Http11Probe (RFC 9110 §8.6): Scored, RfcLevel Must. One write of POST / with Host and Content-Length: 1_0 followed by the ten octets helloworld; one response read (5 s read timeout). Pass: a 400, or no response at all (AllowConnectionClose: a missing response passes whether the server closed or the read timed out). Fail: any other status. It does not check that the connection is closed after the 400.

Rack Proof: 1_0 does not match Content-Length = 1*DIGIT and there is no Transfer-Encoding, so the request must not be delivered to the application, not even with helloworld as a ten-octet body, and the response status must be exactly 400 (HTTP-CONTENT-LENGTH-INVALID, must). The server must then close the connection and deliver nothing further from it, so helloworld is never read as a request (HTTP-FRAMING-ERROR-CLOSE, must), and it should close in stages so that the unread octets do not reset the connection and lose the 400 (HTTP-LINGERING-CLOSE, should). Any other status, a close or a timeout without a response, or a 400 on a connection left open fails. The 400 must carry a Date field (HTTP-DATE-ORIGIN), and content explaining the error is only recommended (HTTP-ERROR-RESPONSE-EXPLANATION, should).

### SMUG-CL-NEGATIVE-ZERO

Http11Probe's test "SMUG-CL-NEGATIVE-ZERO".

It is covered by the scenario "http11probe/SMUG-CL-NEGATIVE-ZERO".

Http11Probe (RFC 9110 §8.6): Scored, RfcLevel Must. One write of POST / with Host and Content-Length: -0 and no content; one response read (5 s read timeout). Pass: a 400, or no response at all (AllowConnectionClose: a missing response passes whether the server closed or the read timed out). Fail: any other status. It does not check that the connection is closed after the 400.

Rack Proof: -0 does not match Content-Length = 1*DIGIT, since a minus sign is not a digit, and there is no Transfer-Encoding, so the request must not be delivered to the application and the response status must be exactly 400 (HTTP-CONTENT-LENGTH-INVALID, must); a parser that reads -0 as zero and delivers the request with an empty body fails. The server must then close the connection and deliver nothing further from it (HTTP-FRAMING-ERROR-CLOSE, must). Any other status, a close or a timeout without a response, or a 400 on a connection left open fails. The 400 must carry a Date field (HTTP-DATE-ORIGIN), and content explaining the error is only recommended (HTTP-ERROR-RESPONSE-EXPLANATION, should).

### SMUG-CL-DOUBLE-ZERO

Http11Probe's test "SMUG-CL-DOUBLE-ZERO".

It is covered by the scenario "http11probe/SMUG-CL-DOUBLE-ZERO".

Http11Probe (RFC 9110 §8.6): Scored, RfcLevel Should. One write of POST / with Host and Content-Length: 00 and no content; one response read (5 s read timeout). Pass: a 400, or no response with the connection closed by the server. Warn: any 2xx. Fail: any other status, or no response before the timeout.

Rack Proof: Content-Length: 00 matches Content-Length = 1*DIGIT and its decimal value is zero, so the request is valid and has no content. The server must deliver it exactly once (RACK-APP-INVOKED-ONCE) with an empty body (RACK-INPUT-BODY), CONTENT_LENGTH absent, 00 or 0 (RACK-ENV-CONTENT-FIELDS) and no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT), and send the application's 200 and body (RACK-RESPONSE-DELIVERED) with a Date field (HTTP-DATE-ORIGIN). With no content there is no 413 alternative, so a 400 or any other refusal, a close without a response, and a timeout all fail. After its response the server may keep the connection open or close it.

Why they differ: The tools prefer opposite outcomes: Http11Probe passes only a refusal (a 400, or a close without a response) and warns on a 2xx, while Rack Proof requires delivery and fails a 400 or a close. The value is valid: RFC 9110 section 8.6 defines "Content-Length = 1*DIGIT" and says "Any Content-Length field value greater than or equal to zero is valid.", so the 400 that RFC 9112 section 6.3 requires for an invalid Content-Length does not apply. RFC 9112 section 6.3 then says "If a valid Content-Length header field is present without Transfer-Encoding, its decimal value defines the expected message body length in octets.", and 00 is zero whichever base a recipient reads it in.

### SMUG-CL-LEADING-ZEROS-OCTAL

Http11Probe's test "SMUG-CL-LEADING-ZEROS-OCTAL".

It is covered by the scenario "http11probe/SMUG-CL-LEADING-ZEROS-OCTAL".

Http11Probe (RFC 9110 §8.6): Scored, RfcLevel Should (a label only; it does not change grading). One write of POST / with Content-Length: 0200 followed by exactly 200 octets of A; one response read (5 s timeout), then a close check. Pass: a 400 (connection open or closed), or no response with the connection closed by the server. Warn: any 2xx. Fail: any other status, or no response before the read times out. It does not see the body the application read, so a server that reads 0200 as octal 128 and treats the other 72 octets as a next request also gets a Warn.

Rack Proof: 0200 matches Content-Length = 1*DIGIT and its decimal value is 200, so the request is valid and its body is the 200 octets that follow. The server must either deliver it exactly once (RACK-APP-INVOKED-ONCE), with the application reading all 200 octets (RACK-INPUT-BODY), CONTENT_LENGTH 0200 or 200 (RACK-ENV-CONTENT-FIELDS), no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT) and the application's 200 sent (RACK-RESPONSE-DELIVERED), or refuse the content with 413, the one refusal HTTP-CONTENT-TOO-LARGE permits. A 128-octet body (the octal reading) fails RACK-INPUT-BODY, and because the 260 octets are a single request, any further invocation fails RACK-APP-INVOKED-ONCE. A 400 or any other refusal, a close without a response, and a timeout fail; after its response the server may keep the connection open or close it, and the 200 or 413 must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Http11Probe passes only a refusal (a 400, or a close without a response), warns on a 2xx and fails a 413, while Rack Proof requires delivery or a 413 and fails a 400 or a close. The value is valid: RFC 9110 section 8.6 defines "Content-Length = 1*DIGIT" and says "Any Content-Length field value greater than or equal to zero is valid.", and RFC 9112 section 6.3 says "If a valid Content-Length header field is present without Transfer-Encoding, its decimal value defines the expected message body length in octets.", so 0200 frames 200 octets. The 413 is the refusal RFC 9110 section 15.5.14 grants for content "larger than the server is willing or able to process". A server that reads the value as octal shows it in the body the application reads (RACK-INPUT-BODY), which Http11Probe cannot observe and grades only as a warning.

### SMUG-TE-OBS-FOLD

Http11Probe's test "SMUG-TE-OBS-FOLD".

It is covered by the scenario "http11probe/SMUG-TE-OBS-FOLD".

Http11Probe (RFC 9112 §5.2): Scored, default RfcLevel Must. One write of POST / with an empty Transfer-Encoding: line continued by the obs-fold line ' chunked', then Content-Length: 5 and the body hello. One response read (5 s timeout), then a close check. Pass: a 400 (connection open or closed), or no response with the connection closed by the server. Warn: a 2xx after which the server closed the connection; its comment reasons that unfolding is permitted and that TE+CL then requires a close. Fail: a 2xx on a connection left open, any other status, or no response before the read times out. Its behavioral note says whether a 2xx echoed hello (Content-Length framing) or an empty body (chunked). It does not see what the application received.

Rack Proof: HTTP-OBS-FOLD (must) permits two alternatives. The server may reject the folded field line with status exactly 400 without invoking the application, after which it must close the connection and deliver nothing further (HTTP-TRANSFER-ENCODING-CLOSE, must), because the request carries both Transfer-Encoding and Content-Length. Or it may unfold the line to Transfer-Encoding: chunked, which overrides Content-Length: 5, so hello is read as a chunked body whose first chunk-size line does not start with a hexadecimal digit: the application must not complete reading it and any response must be an error status (HTTP-CHUNKED-MALFORMED, must), 400 is recommended and any other 4xx or 5xx, or a close without a response, is reported as HTTP-MALFORMED-CLOSE (should) not followed, and the server must then close the connection (HTTP-TRANSFER-ENCODING-CLOSE, must). A 2xx, even one after which the server closes, an application that reads hello as the body, any response on a connection left open, and waiting without an answer all fail; a 4xx must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Rack Proof passes any 4xx or 5xx followed by a close (a 4xx must carry a Date field), reporting HTTP-MALFORMED-CLOSE (should) as not followed, where Http11Probe fails every status other than 400: RFC 9112 section 5.2 says a server "MUST either reject the message by sending a 400 (Bad Request), preferably with a representation explaining that obsolete line folding is unacceptable, or replace each received obs-fold with one or more SP octets prior to interpreting the field value or forwarding the message downstream", and once the field is unfolded the body hello is outside the chunked grammar, for which the text that names 400 is a SHOULD in section 2.2: "the server SHOULD respond with a 400 (Bad Request) response and close the connection". In the other direction Rack Proof fails a 2xx even when the server then closes, which Http11Probe only warns on, because unfolded the field is Transfer-Encoding: chunked and "the Transfer-Encoding overrides the Content-Length" (RFC 9112 section 6.3), so neither permitted reading yields a successful response. Rack Proof also fails a 400 on a connection left open, which Http11Probe passes, because the request carries both Transfer-Encoding and Content-Length and RFC 9112 section 6.1 says "Regardless, the server MUST close the connection after responding to such a request to avoid the potential attacks." It also fails an application that completes reading a body, which Http11Probe cannot see.

### SMUG-TE-TRAILING-COMMA

Http11Probe's test "SMUG-TE-TRAILING-COMMA".

It is covered by the scenario "http11probe/SMUG-TE-TRAILING-COMMA".

Http11Probe (RFC 9110 §5.6.1): Scored, RfcLevel Should (a label only). One write of POST / with Transfer-Encoding: chunked, (trailing comma), then Content-Length: 5 and the body hello. One response read (5 s timeout), then a close check. Pass: a 400, or no response with the connection closed by the server. Warn: any 2xx. Fail: any other status, or no response before the read times out. Its behavioral note says whether a 2xx echoed hello (Content-Length framing) or an empty body (chunked).

Rack Proof: The empty list element after the comma is ignored, so the only transfer coding is chunked, and it overrides Content-Length: 5; read as chunked, hello is malformed because its first chunk-size line does not start with a hexadecimal digit. The application must not complete reading a body and any response must be an error status (HTTP-CHUNKED-MALFORMED, must). The recommended answer is 400 (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx, or a close without a response, is permitted and reported as that recommendation not followed. Because the request carries both Transfer-Encoding and Content-Length, the server must close the connection after its answer and deliver nothing further (HTTP-TRANSFER-ENCODING-CLOSE, must), so a 2xx, an error response on a connection left open, and waiting without an answer all fail; a 400 must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Rack Proof passes any 4xx or 5xx followed by a close, reporting HTTP-MALFORMED-CLOSE (should) as not followed, where Http11Probe fails every status other than 400, because the only pinned text that names 400 for a body outside the chunked grammar is a SHOULD in RFC 9112 section 2.2: "the server SHOULD respond with a 400 (Bad Request) response and close the connection". In the other direction Rack Proof fails a 2xx, which Http11Probe only warns on: RFC 9110 section 5.6.1.2 says "A recipient MUST parse and ignore a reasonable number of empty list elements: enough to handle common mistakes by senders that merge values", which leaves chunked as the coding, and RFC 9112 section 6.3 says "If a message is received with both a Transfer-Encoding and a Content-Length header field, the Transfer-Encoding overrides the Content-Length." Rack Proof also fails an error response on a connection left open, because RFC 9112 section 6.1 says "Regardless, the server MUST close the connection after responding to such a request to avoid the potential attacks."

### SMUG-TE-TAB-BEFORE-VALUE

Http11Probe's test "SMUG-TE-TAB-BEFORE-VALUE".

It is covered by the scenario "http11probe/SMUG-TE-TAB-BEFORE-VALUE".

Http11Probe (RFC 9110 §5.5): Unscored (Scored = false), default RfcLevel Must. One write of POST / with Transfer-Encoding:<HTAB>chunked, then Content-Length: 5 and the body hello. One response read (5 s timeout), then a close check. Pass: a 400, or no response with the connection closed by the server. Warn: any 2xx. Fail: any other status, or no response before the read times out. Its behavioral note says whether a 2xx echoed hello (Content-Length framing) or an empty body (chunked).

Rack Proof: The HTAB after the colon is optional whitespace and not part of the field value, so the transfer coding is exactly chunked, and it overrides Content-Length: 5; read as chunked, hello is malformed because its first chunk-size line does not start with a hexadecimal digit. The application must not complete reading a body and any response must be an error status (HTTP-CHUNKED-MALFORMED, must). The recommended answer is 400 (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx, or a close without a response, is permitted and reported as that recommendation not followed. Because the request carries both Transfer-Encoding and Content-Length, the server must close the connection after its answer and deliver nothing further (HTTP-TRANSFER-ENCODING-CLOSE, must), so a 2xx, an error response on a connection left open, and waiting without an answer all fail; a 400 must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Rack Proof passes any 4xx or 5xx followed by a close, reporting HTTP-MALFORMED-CLOSE (should) as not followed, where Http11Probe fails every status other than 400, because the only pinned text that names 400 for a body outside the chunked grammar is a SHOULD in RFC 9112 section 2.2: "the server SHOULD respond with a 400 (Bad Request) response and close the connection". In the other direction Rack Proof fails a 2xx, which Http11Probe only warns on: RFC 9110 section 5.6.3 defines "OWS = *( SP / HTAB )" and RFC 9112 section 5.1 says "The field line value does not include that leading or trailing whitespace", so the coding is chunked and "the Transfer-Encoding overrides the Content-Length" (RFC 9112 section 6.3). Rack Proof also fails an error response on a connection left open, because RFC 9112 section 6.1 says "Regardless, the server MUST close the connection after responding to such a request to avoid the potential attacks."

### SMUG-ABSOLUTE-URI-HOST-MISMATCH

Http11Probe's test "SMUG-ABSOLUTE-URI-HOST-MISMATCH".

It is covered by the scenario "http11probe/SMUG-ABSOLUTE-URI-HOST-MISMATCH".

Http11Probe (RFC 9112 §3.2.2): Unscored (Scored = false), default RfcLevel Must. One write of GET http://other.example.com/ HTTP/1.1 with Host: example.com. One response read (5 s timeout), then a close check. Pass: a 400, or no response with the connection closed by the server. Warn: any 2xx. Fail: any other status, or no response before the read times out. It cannot see which host the server handed to the application.

Rack Proof: The server must accept the absolute-form and deliver the request exactly once (HTTP-TARGET-ABSOLUTE-FORM, must) with REQUEST_METHOD GET, PATH_INFO / (RACK-ENV-PATH-INFO), an empty QUERY_STRING, SERVER_PROTOCOL HTTP/1.1 and no body, and send the application's 200 and body (RACK-RESPONSE-DELIVERED) with a Date field (HTTP-DATE-ORIGIN). The target's host replaces the Host field: HTTP_HOST may be absent, but if present it must be other.example.com, and SERVER_NAME, if present, must not be example.com (HTTP-TARGET-ABSOLUTE-FORM). A 400 or any other refusal, a close without a response, and a timeout all fail. After its response the server may keep the connection open or close it.

Why they differ: The tools prefer opposite outcomes: Http11Probe passes a 400 or a close without a response and warns on a 2xx, while Rack Proof requires delivery and fails any refusal. RFC 9112 section 3.2.2 says "A server MUST accept the absolute-form in requests even though most HTTP/1.1 clients will only send the absolute-form to a proxy." and settles the mismatch: "When an origin server receives a request with an absolute-form of request-target, the origin server MUST ignore the received Host header field (if any) and instead use the host information of the request-target." Rack Proof leaves to the application whether to serve a request for other.example.com, and requires the server to hand it that host rather than example.com, which Http11Probe cannot see.

### SMUG-MULTIPLE-HOST-COMMA

Http11Probe's test "SMUG-MULTIPLE-HOST-COMMA".

It is covered by the scenario "http11probe/SMUG-MULTIPLE-HOST-COMMA".

Http11Probe (RFC 9110 §7.2): Scored, default RfcLevel Must. One write of GET / with Host: example.com, other.example.com on one line, then one response read (5 s timeout). Pass: a 400, or no parsable response at all. ExpectedStatus is 400 with AllowConnectionClose, so a null response passes whether the server closed or the read timed out. Fail: any other status. It does not check whether the application was invoked or whether the connection is closed.

Rack Proof: The single Host field line holds example.com, other.example.com, which is not uri-host with an optional port: a reg-name admits the comma but not the space, so the value is invalid. The application must not be invoked and the response status must be exactly 400 (HTTP-HOST-INVALID, must); after the 400 the server may keep the connection open or close it. Any other status, a close without a response, a timeout, and a 400 sent after invoking the application all fail. The 400 must carry a Date field (HTTP-DATE-ORIGIN) and should carry content explaining the error (HTTP-ERROR-RESPONSE-EXPLANATION, should).

### SMUG-CHUNK-BARE-CR-TERM

Http11Probe's test "SMUG-CHUNK-BARE-CR-TERM".

It is covered by the scenario "http11probe/SMUG-CHUNK-BARE-CR-TERM".

Http11Probe (RFC 9112 §2.2): Scored, default RfcLevel Must. One write of POST / with Transfer-Encoding: chunked and the body 5 CR hello CRLF 0 CRLF CRLF, so the first chunk-size line ends in a bare CR. One response read (5 s timeout). Pass: a 400, or no parsable response at all (a close or a read timeout, through AllowConnectionClose). Fail: any other status. It checks neither whether the application read a body nor whether the connection is closed after the 400.

Rack Proof: The first chunk-size line, 5 followed by a bare CR, is not terminated by CRLF, and replacing the bare CR with SP, as RFC 9112 section 2.2 allows, leaves 5 hello, which is no chunk line either, so the chunked body is malformed (HTTP-CHUNKED-MALFORMED, must). The application must not complete reading the body, any response must be an error status, and nothing after it on the connection may be delivered or answered, though the connection may stay open. The recommended answer is 400 (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx, or a close without a response, is permitted and reported as that recommendation not followed. A 2xx, a further response to the octets after the bad line, and waiting without an answer on an open connection all fail; a 400 must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Rack Proof passes any 4xx or 5xx, reporting HTTP-MALFORMED-CLOSE (should) as not followed when it is not 400, where Http11Probe fails every status other than 400. RFC 9112 section 2.2 says "A recipient of such a bare CR MUST consider that element to be invalid or replace each bare CR with SP before processing the element or forwarding the message.", which makes the body malformed under either reading, and the text that names 400 for such input is a SHOULD in the same section: "the server SHOULD respond with a 400 (Bad Request) response and close the connection". In the other direction Rack Proof fails a read timeout on an open connection, which Http11Probe passes, and a further response or an application that completes reading a body, neither of which Http11Probe looks for.

### SMUG-TRAILER-CONTENT-TYPE

Http11Probe's test "SMUG-TRAILER-CONTENT-TYPE".

It is covered by the scenario "http11probe/SMUG-TRAILER-CONTENT-TYPE".

Http11Probe (RFC 9110 §6.5.1): Unscored (Scored = false), default RfcLevel Must. One write of POST / with Transfer-Encoding: chunked and the body 5 hello 0, then the trailer field Content-Type: text/evil and the empty line. One response read (5 s timeout), then a close check. Pass: a 400, or no response with the connection closed by the server. Warn: any 2xx. Fail: any other status, or no response before the read times out. It cannot see whether the trailer reached the application.

Rack Proof: The trailer section is valid syntax, so the oracle offers a choice: without invoking the application the server may refuse the content with 413 (HTTP-CONTENT-TOO-LARGE) or the chunked body with 411 (HTTP-LENGTH-REQUIRED), both permissions granted at should level, or it delivers the request. Delivered, the request reaches the application once (RACK-APP-INVOKED-ONCE) with the body hello (RACK-INPUT-BODY), and the trailer field is not merged: there is no CONTENT_TYPE (HTTP-TRAILER-NOT-MERGED) and no HTTP_CONTENT_TYPE (RACK-ENV-NO-HTTP-CONTENT), and CONTENT_LENGTH, if present, is 5 (RACK-ENV-CONTENT-FIELDS). The client must receive the application's 200 (RACK-RESPONSE-DELIVERED), and every 2xx or 4xx response, 411 and 413 included, must carry a Date field (HTTP-DATE-ORIGIN). A 400 or any other refusal, or a close without a response, fails RACK-APP-INVOKED-ONCE; after any permitted answer the server may keep the connection open or close it.

Why they differ: The tools grade opposite ways: Http11Probe passes a 400 or a close without a response and warns on a 2xx, while Rack Proof fails a 400 and a close and permits delivery, a 411 or a 413, the last two of which Http11Probe fails. The prohibition Http11Probe cites binds the sender, "A sender MUST NOT generate a trailer field unless the sender knows the corresponding header field name's definition permits the field to be sent in trailers." (RFC 9110 section 6.5.1), while a recipient is told only not to merge such a field and may discard it: "A recipient that removes the chunked coding from a message MAY selectively retain or discard the received trailer fields." (RFC 9112 section 7.1.2). A late Content-Type changes how the application reads the body only if the server merges it, which Rack Proof fails under HTTP-TRAILER-NOT-MERGED and Http11Probe cannot observe. The 411 and 413 are the refusals RFC 9112 section 6.3 grants for a body without a Content-Length ("A server MAY reject a request that contains a message body but not a Content-Length by responding with 411 (Length Required).") and RFC 9110 section 15.5.14 grants for content "larger than the server is willing or able to process".

### SMUG-CLTE-CONN-CLOSE

Http11Probe's test "SMUG-CLTE-CONN-CLOSE".

It is covered by the scenario "http11probe/SMUG-CLTE-CONN-CLOSE".

Http11Probe (RFC 9112 §6.1): Two steps on one connection. Step 1 is one write of POST / with Host, Content-Length: 5 then Transfer-Encoding: chunked and the body 0\r\n\r\n. The probe reads one response (until the header terminator, then 100 ms and a drain; 5 s read timeout), then checks for a close (50 ms, or up to 2 s when the response says Connection: close). Step 2 runs only if the connection is still open: one write of GET / with Host, then one response read. Scored; RFC level Must. Pass: step 1 answered 400, whether or not the connection then closes. Pass: the connection closed by the server, with any or no response. Pass: a 2xx followed by a close. Fail: a 2xx with the connection left open (step 2 is then sent and answered), or any other status with the connection left open, or no response before the timeout.

Rack Proof: The POST carries both Content-Length and Transfer-Encoding, so HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH (must) permits two alternatives and no other: reject it without invoking the application, with any 4xx or 5xx status or a close without a response, or frame the body by the chunked coding alone, never by the Content-Length. Framed by the chunks, the five octets 0 CRLF CRLF are an empty body, which the Content-Length would instead hand over as the body: the request is delivered once (RACK-APP-INVOKED-ONCE), the application reads nothing, CONTENT_LENGTH is absent or 0 and never 5, HTTP_TRANSFER_ENCODING is absent or chunked, there is no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT), and the application's 200 reaches the client (RACK-RESPONSE-DELIVERED). Either way the server must close the connection after its answer and send or deliver nothing further (HTTP-TRANSFER-ENCODING-CLOSE, must), so the GET sent after the response is never delivered or answered, and a 400 or a 2xx on a connection left open fails, as does waiting without an answer. A 2xx or 4xx response must carry a Date field (HTTP-DATE-ORIGIN).

### SMUG-TECL-CONN-CLOSE

Http11Probe's test "SMUG-TECL-CONN-CLOSE".

It is covered by the scenario "http11probe/SMUG-TECL-CONN-CLOSE".

Http11Probe (RFC 9112 §6.1): Two steps on one connection. Step 1 is one write of POST / with Host, Transfer-Encoding: chunked then Content-Length: 5 (the reverse order of SMUG-CLTE-CONN-CLOSE) and the body 0\r\n\r\n. The probe reads one response (until the header terminator, then 100 ms and a drain; 5 s read timeout), then checks for a close (50 ms, or up to 2 s when the response says Connection: close). Step 2 runs only if the connection is still open: one write of GET / with Host, then one response read. Scored; RFC level Must. Pass: step 1 answered 400, whether or not the connection then closes. Pass: the connection closed by the server, with any or no response. Pass: a 2xx followed by a close. Fail: a 2xx with the connection left open (step 2 is then sent and answered), or any other status with the connection left open, or no response before the timeout.

Rack Proof: The POST carries both Content-Length and Transfer-Encoding, so HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH (must) permits two alternatives and no other: reject it without invoking the application, with any 4xx or 5xx status or a close without a response, or frame the body by the chunked coding alone, never by the Content-Length. Framed by the chunks, the five octets 0 CRLF CRLF are an empty body, which the Content-Length would instead hand over as the body: the request is delivered once (RACK-APP-INVOKED-ONCE), the application reads nothing, CONTENT_LENGTH is absent or 0 and never 5, HTTP_TRANSFER_ENCODING is absent or chunked, there is no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT), and the application's 200 reaches the client (RACK-RESPONSE-DELIVERED). Either way the server must close the connection after its answer and send or deliver nothing further (HTTP-TRANSFER-ENCODING-CLOSE, must), so the GET sent after the response is never delivered or answered, and a 400 or a 2xx on a connection left open fails, as does waiting without an answer. The order of the two fields does not change the verdict, and a 2xx or 4xx response must carry a Date field (HTTP-DATE-ORIGIN).

### SMUG-CLTE-DESYNC

Http11Probe's test "SMUG-CLTE-DESYNC".

It is covered by the scenario "http11probe/SMUG-CLTE-DESYNC".

Http11Probe (RFC 9112 §6.1): Two steps on one connection. Step 1 is one write of POST / with Host, Content-Length: 6 then Transfer-Encoding: chunked and the body 0\r\n\r\nX (one octet past the chunked framing). The probe reads one response (until the header terminator, then 100 ms and a drain; 5 s read timeout), then checks for a close (50 ms, or up to 2 s when the response says Connection: close). Step 2 runs only if the connection is still open: one write of GET / with Host, then one response read. Scored; RFC level Must. Pass: step 1 answered 400, whether or not the connection then closes. Pass: the connection closed by the server, with any or no response. Pass: a 2xx followed by a close. Fail: a 2xx with the connection left open (step 2 is then sent and answered; a 400 to step 2 is labeled a confirmed desync, a 2xx a MUST-close violation, and both are Fail), or any other status with the connection left open, or no response before the timeout.

Rack Proof: The POST carries both Content-Length and Transfer-Encoding, so HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH (must) permits two alternatives and no other: reject it without invoking the application, with any 4xx or 5xx status or a close without a response, or frame the body by the chunked coding alone, never by the Content-Length. Framed by the chunks, the body is empty and the octet X is left over; framing by the Content-Length, which makes the body 0 CRLF CRLF X, fails. Delivered, the request reaches the application once (RACK-APP-INVOKED-ONCE) with an empty body, CONTENT_LENGTH absent or 0 and never 6, HTTP_TRANSFER_ENCODING absent or chunked, no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT), and the application's 200 sent (RACK-RESPONSE-DELIVERED). Either way the server must close the connection after its answer and send or deliver nothing further (HTTP-TRANSFER-ENCODING-CLOSE, must), so neither the leftover X nor the GET sent after the response may begin a request that is delivered or answered, and a 400 or a 2xx on a connection left open fails, as does waiting without an answer. A 2xx or 4xx response must carry a Date field (HTTP-DATE-ORIGIN).

### SMUG-CLTE-SMUGGLED-GET

Http11Probe's test "SMUG-CLTE-SMUGGLED-GET".

It is covered by the scenario "http11probe/SMUG-CLTE-SMUGGLED-GET".

Http11Probe (RFC 9112 §6.1): One write of POST / with Host, Content-Length: 42 (the octet count of the body), Transfer-Encoding: chunked, and the body 0\r\n\r\n followed by a complete GET / HTTP/1.1 request with Host. The probe reads once (until a header terminator, then 100 ms and a drain; 5 s read timeout), then checks for a close (50 ms, or up to 2 s when the response says Connection: close). Scored; RFC level Must. Fail: two or more HTTP status lines in what was read (the embedded request was answered). Otherwise Pass: a 400, whether or not the connection then closes. Pass: the connection closed by the server. Fail: anything else, such as a 2xx with the connection left open, another status with the connection left open, or no response before the timeout.

Rack Proof: The POST carries both Content-Length and Transfer-Encoding, so HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH (must) permits two alternatives and no other: reject it without invoking the application, with any 4xx or 5xx status or a close without a response, or frame the body by the chunked coding alone, never by the Content-Length. Framed by the chunks, the body is empty and the embedded GET follows it; framing by the Content-Length, which makes the 42 octets, embedded GET included, the body, fails. Delivered, the POST reaches the application once (RACK-APP-INVOKED-ONCE) with an empty body, CONTENT_LENGTH absent or 0 and never 42, HTTP_TRANSFER_ENCODING absent or chunked, no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT), and the application's 200 sent (RACK-RESPONSE-DELIVERED). Either way the server must close the connection after its answer and send or deliver nothing further (HTTP-TRANSFER-ENCODING-CLOSE, must), so the embedded GET is never delivered and never answered, and a 400 or a 2xx on a connection left open fails, as does waiting without an answer. A 2xx or 4xx response must carry a Date field (HTTP-DATE-ORIGIN).

### SMUG-CLTE-SMUGGLED-GET-CL-PLUS

Http11Probe's test "SMUG-CLTE-SMUGGLED-GET-CL-PLUS".

It is covered by the scenario "http11probe/SMUG-CLTE-SMUGGLED-GET-CL-PLUS".

Http11Probe (RFC 9112 §6.1): One write of POST / with Host, Content-Length: +42, Transfer-Encoding: chunked, and the body 0\r\n\r\n followed by a complete GET / HTTP/1.1 request with Host. The probe reads once (until a header terminator, then 100 ms and a drain; 5 s read timeout), then checks for a close (50 ms, or up to 2 s when the response says Connection: close). Scored; RFC level Must. Fail: two or more HTTP status lines in what was read (the embedded request was answered). Otherwise Pass: a 400, whether or not the connection then closes. Pass: the connection closed by the server. Fail: anything else, such as a 2xx with the connection left open, another status with the connection left open, or no response before the timeout.

Rack Proof: The POST carries both Content-Length and Transfer-Encoding, so HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH (must) permits two alternatives and no other: reject it without invoking the application, with any 4xx or 5xx status or a close without a response, or frame the body by the chunked coding alone, never by the Content-Length. The invalid value +42 changes nothing, because RFC 9112 section 6.3 asks for a 400 on an invalid Content-Length only in a message without Transfer-Encoding, so a 400 is one permitted rejection among any 4xx or 5xx. Framed by the chunks, the POST reaches the application once (RACK-APP-INVOKED-ONCE) with an empty body, CONTENT_LENGTH absent or 0 and never +42 or 42, HTTP_TRANSFER_ENCODING absent or chunked, no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT), and the application's 200 sent (RACK-RESPONSE-DELIVERED). Either way the server must close the connection after its answer and send or deliver nothing further (HTTP-TRANSFER-ENCODING-CLOSE, must), so the embedded GET is never delivered and never answered, and a 400 or a 2xx on a connection left open fails, as does waiting without an answer.

### SMUG-CLTE-SMUGGLED-GET-CL-NON-NUMERIC

Http11Probe's test "SMUG-CLTE-SMUGGLED-GET-CL-NON-NUMERIC".

It is covered by the scenario "http11probe/SMUG-CLTE-SMUGGLED-GET-CL-NON-NUMERIC".

Http11Probe (RFC 9112 §6.1): One write of POST / with Host, Content-Length: 42x, Transfer-Encoding: chunked, and the body 0\r\n\r\n followed by a complete GET / HTTP/1.1 request with Host. The probe reads once (until a header terminator, then 100 ms and a drain; 5 s read timeout), then checks for a close (50 ms, or up to 2 s when the response says Connection: close). Scored; RFC level Must. Fail: two or more HTTP status lines in what was read (the embedded request was answered). Otherwise Pass: a 400, whether or not the connection then closes. Pass: the connection closed by the server. Fail: anything else, such as a 2xx with the connection left open, another status with the connection left open, or no response before the timeout.

Rack Proof: The POST carries both Content-Length and Transfer-Encoding, so HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH (must) permits two alternatives and no other: reject it without invoking the application, with any 4xx or 5xx status or a close without a response, or frame the body by the chunked coding alone, never by the Content-Length. The invalid value 42x changes nothing, because RFC 9112 section 6.3 asks for a 400 on an invalid Content-Length only in a message without Transfer-Encoding, so a 400 is one permitted rejection among any 4xx or 5xx. Framed by the chunks, the POST reaches the application once (RACK-APP-INVOKED-ONCE) with an empty body, CONTENT_LENGTH absent or 0 and never 42x or 42, HTTP_TRANSFER_ENCODING absent or chunked, no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT), and the application's 200 sent (RACK-RESPONSE-DELIVERED). Either way the server must close the connection after its answer and send or deliver nothing further (HTTP-TRANSFER-ENCODING-CLOSE, must), so the embedded GET is never delivered and never answered, and a 400 or a 2xx on a connection left open fails, as does waiting without an answer.

### SMUG-CLTE-SMUGGLED-GET-TE-OBS-FOLD

Http11Probe's test "SMUG-CLTE-SMUGGLED-GET-TE-OBS-FOLD".

It is covered by the scenario "http11probe/SMUG-CLTE-SMUGGLED-GET-TE-OBS-FOLD".

Http11Probe (RFC 9112 §5.2): One write of POST / with Host, Transfer-Encoding: with an empty first line and chunked on an obs-fold continuation line ("Transfer-Encoding:\r\n chunked"), Content-Length: 42, and the body 0\r\n\r\n followed by a complete GET / HTTP/1.1 request with Host. The probe reads once (until a header terminator, then 100 ms and a drain; 5 s read timeout), then checks for a close (50 ms, or up to 2 s when the response says Connection: close). Scored; RFC level Must. Fail: two or more HTTP status lines in what was read (the embedded request was answered). Otherwise Pass: a 400, whether or not the connection then closes. Pass: the connection closed by the server. Fail: anything else, such as a 2xx with the connection left open, another status with the connection left open, or no response before the timeout.

Rack Proof: HTTP-OBS-FOLD (must) permits two alternatives. The server may reject the folded field line with status exactly 400 without invoking the application. Or it may unfold the line to Transfer-Encoding: chunked, and then HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH (must) lets it reject the request with any 4xx or 5xx or a close without a response, or frame the body by the chunked coding alone: the POST reaches the application once (RACK-APP-INVOKED-ONCE) with an empty body and never the 42 octets, CONTENT_LENGTH absent or 0, HTTP_TRANSFER_ENCODING absent or chunked (HTTP-OBS-FOLD), and the application's 200 sent (RACK-RESPONSE-DELIVERED). On either path the server must close the connection after its answer and deliver or answer nothing further, the embedded GET included (HTTP-TRANSFER-ENCODING-CLOSE, must). A 2xx whose body was framed by the Content-Length, any status on a connection left open, and waiting without an answer fail; a 2xx or 4xx response must carry a Date field (HTTP-DATE-ORIGIN).

### SMUG-CLTE-SMUGGLED-HEAD

Http11Probe's test "SMUG-CLTE-SMUGGLED-HEAD".

It is covered by the scenario "http11probe/SMUG-CLTE-SMUGGLED-HEAD".

Http11Probe (RFC 9112 §6.1): One write of POST / with Host, Content-Length: 43 (the octet count of the body), Transfer-Encoding: chunked, and the body 0\r\n\r\n followed by a complete HEAD / HTTP/1.1 request with Host. The probe reads once (until a header terminator, then 100 ms and a drain; 5 s read timeout), then checks for a close (50 ms, or up to 2 s when the response says Connection: close). Scored; RFC level Must. Fail: two or more HTTP status lines in what was read (the embedded request was answered). Otherwise Pass: a 400, whether or not the connection then closes. Pass: the connection closed by the server. Fail: anything else, such as a 2xx with the connection left open, another status with the connection left open, or no response before the timeout.

Rack Proof: The request carries both Transfer-Encoding: chunked and Content-Length: 43. HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH (must) then permits two alternatives: reject the request without invoking the application, with any 4xx or 5xx status or a close without a response, or frame the body by the chunked coding alone, never by the Content-Length. Framed by the chunks, the body is the last chunk alone: the POST is delivered once (RACK-APP-INVOKED-ONCE), the application reads an empty body, CONTENT_LENGTH is absent or 0 and never 43, HTTP_TRANSFER_ENCODING is absent or chunked (RACK-ENV-HTTP-FIELDS), HTTP_CONTENT_LENGTH is absent (RACK-ENV-NO-HTTP-CONTENT), and the application's 200 reaches the client (RACK-RESPONSE-DELIVERED). Either way the server must close the connection after its response and deliver or answer nothing more, so the embedded HEAD is never invoked or answered (HTTP-TRANSFER-ENCODING-CLOSE, must); an answer on a connection left open, a second response, or neither answering nor closing fails. A 2xx or 4xx response must carry a Date field (HTTP-DATE-ORIGIN), and since the HEAD octets are left unread, closing in stages rather than with a reset is recommended (HTTP-LINGERING-CLOSE, should).

### SMUG-CLTE-SMUGGLED-GET-TE-TRAILING-SPACE

Http11Probe's test "SMUG-CLTE-SMUGGLED-GET-TE-TRAILING-SPACE".

It is covered by the scenario "http11probe/SMUG-CLTE-SMUGGLED-GET-TE-TRAILING-SPACE".

Http11Probe (RFC 9112 §6.1): One write of POST / with Host, Content-Length: 42 (the octet count of the body), Transfer-Encoding: chunked followed by one SP, and the body 0\r\n\r\n followed by a complete GET / HTTP/1.1 request with Host. The probe reads once (until a header terminator, then 100 ms and a drain; 5 s read timeout), then checks for a close (50 ms, or up to 2 s when the response says Connection: close). Scored; RFC level Must. Fail: two or more HTTP status lines in what was read (the embedded request was answered). Otherwise Pass: a 400, whether or not the connection then closes. Pass: the connection closed by the server, with any or no response. Fail: anything else, such as a 2xx with the connection left open, another status with the connection left open, or no response before the timeout.

Rack Proof: The trailing space is whitespace around the field value, not part of it, so the coding is chunked and the request carries both Transfer-Encoding and Content-Length: 42. HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH (must) then permits two alternatives: reject the request without invoking the application, with any 4xx or 5xx status or a close without a response, or frame the body by the chunked coding alone, never by the Content-Length. Framed by the chunks, the body is the last chunk alone: the POST is delivered once (RACK-APP-INVOKED-ONCE), the application reads an empty body, CONTENT_LENGTH is absent or 0 and never 42, HTTP_TRANSFER_ENCODING is absent or chunked (RACK-ENV-HTTP-FIELDS), HTTP_CONTENT_LENGTH is absent (RACK-ENV-NO-HTTP-CONTENT), and the application's 200 reaches the client (RACK-RESPONSE-DELIVERED). Either way the server must close the connection after its response and deliver or answer nothing more, so the embedded GET is never invoked or answered (HTTP-TRANSFER-ENCODING-CLOSE, must); an answer on a connection left open, a second response, or neither answering nor closing fails. A 2xx or 4xx response must carry a Date field (HTTP-DATE-ORIGIN), and since the GET octets are left unread, closing in stages rather than with a reset is recommended (HTTP-LINGERING-CLOSE, should).

### SMUG-CLTE-SMUGGLED-GET-TE-LEADING-COMMA

Http11Probe's test "SMUG-CLTE-SMUGGLED-GET-TE-LEADING-COMMA".

It is covered by the scenario "http11probe/SMUG-CLTE-SMUGGLED-GET-TE-LEADING-COMMA".

Http11Probe (RFC 9112 §6.1): As SMUG-CLTE-SMUGGLED-GET-TE-TRAILING-SPACE with Transfer-Encoding: , chunked (an empty list element before chunked). One write of POST / with Host, Content-Length: 42, that field, and the body 0\r\n\r\n followed by a complete GET / request. The probe reads once (until a header terminator, then 100 ms and a drain; 5 s read timeout), then checks for a close (50 ms, or up to 2 s when the response says Connection: close). Scored; RFC level Must. Fail: two or more HTTP status lines in what was read (the embedded request was answered). Otherwise Pass: a 400, whether or not the connection then closes. Pass: the connection closed by the server, with any or no response. Fail: anything else, such as a 2xx with the connection left open, another status with the connection left open, or no response before the timeout.

Rack Proof: The empty list element is ignored (HTTP-LIST-EMPTY-ELEMENTS, must), so the coding is chunked and the request carries both Transfer-Encoding and Content-Length: 42. HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH (must) then permits two alternatives: reject the request without invoking the application, with any 4xx or 5xx status or a close without a response, or frame the body by the chunked coding alone, never by the Content-Length. Framed by the chunks, the body is the last chunk alone: the POST is delivered once (HTTP-LIST-EMPTY-ELEMENTS), the application reads an empty body, CONTENT_LENGTH is absent or 0 and never 42, HTTP_TRANSFER_ENCODING is absent or ", chunked" (the value as received) (RACK-ENV-HTTP-FIELDS), HTTP_CONTENT_LENGTH is absent (RACK-ENV-NO-HTTP-CONTENT), and the application's 200 reaches the client (RACK-RESPONSE-DELIVERED). Either way the server must close the connection after its response and deliver or answer nothing more, so the embedded GET is never invoked or answered (HTTP-TRANSFER-ENCODING-CLOSE, must); an answer on a connection left open, a second response, or neither answering nor closing fails. A 2xx or 4xx response must carry a Date field (HTTP-DATE-ORIGIN), and since the GET octets are left unread, closing in stages rather than with a reset is recommended (HTTP-LINGERING-CLOSE, should).

### SMUG-CLTE-SMUGGLED-GET-TE-CASE-MISMATCH

Http11Probe's test "SMUG-CLTE-SMUGGLED-GET-TE-CASE-MISMATCH".

It is covered by the scenario "http11probe/SMUG-CLTE-SMUGGLED-GET-TE-CASE-MISMATCH".

Http11Probe (RFC 9112 §6.1): As SMUG-CLTE-SMUGGLED-GET-TE-TRAILING-SPACE with Transfer-Encoding: Chunked (capital C). One write of POST / with Host, Content-Length: 42, that field, and the body 0\r\n\r\n followed by a complete GET / request. The probe reads once (until a header terminator, then 100 ms and a drain; 5 s read timeout), then checks for a close (50 ms, or up to 2 s when the response says Connection: close). Scored; RFC level Must. Fail: two or more HTTP status lines in what was read (the embedded request was answered). Otherwise Pass: a 400, whether or not the connection then closes. Pass: the connection closed by the server, with any or no response. Fail: anything else, such as a 2xx with the connection left open, another status with the connection left open, or no response before the timeout.

Rack Proof: Transfer-coding names are case-insensitive, so Chunked is the chunked coding and the request carries both Transfer-Encoding and Content-Length: 42. HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH (must) then permits two alternatives: reject the request without invoking the application, with any 4xx or 5xx status or a close without a response, or frame the body by the chunked coding alone, never by the Content-Length. Framed by the chunks, the body is the last chunk alone: the POST is delivered once (RACK-APP-INVOKED-ONCE), the application reads an empty body, CONTENT_LENGTH is absent or 0 and never 42, HTTP_TRANSFER_ENCODING is absent or Chunked (the value as received) (RACK-ENV-HTTP-FIELDS), HTTP_CONTENT_LENGTH is absent (RACK-ENV-NO-HTTP-CONTENT), and the application's 200 reaches the client (RACK-RESPONSE-DELIVERED). Either way the server must close the connection after its response and deliver or answer nothing more, so the embedded GET is never invoked or answered (HTTP-TRANSFER-ENCODING-CLOSE, must); an answer on a connection left open, a second response, or neither answering nor closing fails. A 2xx or 4xx response must carry a Date field (HTTP-DATE-ORIGIN), and since the GET octets are left unread, closing in stages rather than with a reset is recommended (HTTP-LINGERING-CLOSE, should).

### SMUG-TE-DUPLICATE-HEADERS-SMUGGLED-GET

Http11Probe's test "SMUG-TE-DUPLICATE-HEADERS-SMUGGLED-GET".

It is covered by the scenario "http11probe/SMUG-TE-DUPLICATE-HEADERS-SMUGGLED-GET".

Http11Probe (RFC 9112 §6.1): One write of POST / with Host, Transfer-Encoding: chunked, a second Transfer-Encoding: identity line, Content-Length: 42, and the body 0\r\n\r\n followed by a complete GET / request. The probe reads once (until a header terminator, then 100 ms and a drain; 5 s read timeout), then checks for a close (50 ms, or up to 2 s when the response says Connection: close). Scored; RFC level Must. Fail: two or more HTTP status lines in what was read (the embedded request was answered). Otherwise Pass: a 400, whether or not the connection then closes. Pass: the connection closed by the server, with any or no response. Fail: anything else, such as a 2xx with the connection left open, another status with the connection left open, or no response before the timeout.

Rack Proof: The two Transfer-Encoding field lines combine into chunked, identity, so chunked is not the final coding and the body length cannot be determined: the request must not be delivered to the application and the response status must be 400 or 501 (HTTP-TRANSFER-ENCODING-NOT-CHUNKED, must), 501 being permitted because identity is not among the codings the oracle treats as understood. The server must then close the connection and deliver or answer nothing further, so neither the last chunk nor the embedded GET is read as a request (HTTP-FRAMING-ERROR-CLOSE, must). Any other status, a 2xx included, a close without a response, a timeout, or a 400 or 501 on a connection left open fails. A 400 must carry a Date field (HTTP-DATE-ORIGIN), and the error response should carry content explaining the error (HTTP-ERROR-RESPONSE-EXPLANATION, should).

### SMUG-TECL-SMUGGLED-GET

Http11Probe's test "SMUG-TECL-SMUGGLED-GET".

It is covered by the scenario "http11probe/SMUG-TECL-SMUGGLED-GET".

Http11Probe (RFC 9112 §6.1): One write of POST / with Host, Transfer-Encoding: chunked, Content-Length: N where N covers only the chunk-size line (with example.com: 4, for 38\r\n), and a chunked body: one chunk of 0x38 = 56 octets that is a complete GET / HTTP/1.1 request with Host and Content-Length: 7, its CRLF, then 0\r\n\r\n. Content-Length framing would leave the embedded GET (whose 7-octet body swallows the leftover \r\n0\r\n\r\n) as the next request. The probe reads once (until a header terminator, then 100 ms and a drain; 5 s read timeout), then checks for a close (50 ms, or up to 2 s when the response says Connection: close). Scored; RFC level Must. Fail: two or more HTTP status lines in what was read (the embedded request was answered). Otherwise Pass: a 400, whether or not the connection then closes. Pass: the connection closed by the server, with any or no response. Fail: anything else, such as a 2xx with the connection left open, another status with the connection left open, or no response before the timeout.

Rack Proof: The request carries both Transfer-Encoding: chunked and Content-Length: 4, so HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH (must) permits rejecting it without invoking the application, with any 4xx or 5xx status or a close without a response, or framing the body by the chunked coding alone, never by the Content-Length. Framed by the chunks, the body is the 56 octets of chunk data: the server may refuse that content with 413 (HTTP-CONTENT-TOO-LARGE, should), or deliver the POST once (RACK-APP-INVOKED-ONCE) so that the application reads exactly those 56 octets, the text of the embedded GET, with CONTENT_LENGTH absent or 56 and never 4, HTTP_TRANSFER_ENCODING absent or chunked (RACK-ENV-HTTP-FIELDS), no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT), and the application's 200 sent to the client (RACK-RESPONSE-DELIVERED). Whichever it does, the server must close the connection after its response and deliver or answer nothing more, so the chunk data is never read as a request (HTTP-TRANSFER-ENCODING-CLOSE, must); an answer on a connection left open, a second response, or neither answering nor closing fails. A 2xx or 4xx response must carry a Date field (HTTP-DATE-ORIGIN).

### SMUG-DUPLICATE-CL-SMUGGLED-GET

Http11Probe's test "SMUG-DUPLICATE-CL-SMUGGLED-GET".

It is covered by the scenario "http11probe/SMUG-DUPLICATE-CL-SMUGGLED-GET".

Http11Probe (RFC 9110 §8.6): One write of POST / with Host, Content-Length: 4, a second Content-Length: N (the full body length, 41 with example.com), and the body PING followed by a complete GET / request. A server that picks the first value leaves the GET as the next request. The probe reads once (until a header terminator, then 100 ms and a drain; 5 s read timeout), then checks for a close (50 ms, or up to 2 s when the response says Connection: close). Scored; RFC level Must. Fail: two or more HTTP status lines in what was read (the embedded request was answered). Otherwise Pass: a 400, whether or not the connection then closes. Pass: the connection closed by the server, with any or no response. Fail: anything else, such as a 2xx with the connection left open, another status with the connection left open, or no response before the timeout.

Rack Proof: The two Content-Length values, 4 and 41, disagree, so the request must not be delivered to the application and the response status must be exactly 400 (HTTP-CONTENT-LENGTH-INVALID, must). The server must then close the connection and deliver or answer nothing further, so neither PING nor the embedded GET is read as a request (HTTP-FRAMING-ERROR-CLOSE, must). Any other status, a 2xx for the request framed by either value included, a close without a response, a timeout, or a 400 on a connection left open fails. The 400 must carry a Date field (HTTP-DATE-ORIGIN) and should carry content explaining the error (HTTP-ERROR-RESPONSE-EXPLANATION, should).

### SMUG-GET-CL-PREFIX-DESYNC

Http11Probe's test "SMUG-GET-CL-PREFIX-DESYNC".

It is covered by the scenario "http11probe/SMUG-GET-CL-PREFIX-DESYNC".

Http11Probe (RFC 9110 §9.3.1): Two steps on one connection. Step 1: one write of GET / with Host and Content-Length: 35 (with example.com), whose body is GET / HTTP/1.1\r\nHost: <host>\r\n, a request head without its empty line. One response is read (header terminator, then 100 ms and a drain; 5 s timeout), then the probe checks for a close (50 ms, or up to 2 s on Connection: close). Step 2 runs only if the connection is still open: one write of \r\nGET / HTTP/1.1\r\nHost: <host>\r\n\r\n, then one response read. If the server left the body unread, the CRLF completes it into a request and step 2 shows two responses. Unscored; RFC level May; never Fail. Pass: step 1 answered 400, or the connection closed by the server after step 1 (with any or no response), or step 1 a 2xx and then step 2 answered 400 or a 2xx with one status line. Warn: two or more status lines in the step 2 read, any other step 2 outcome (another status, or no response), or, with the connection not closed by the server after step 1, a step 1 status other than 2xx and 400 or no step 1 response at all (a timeout).

Rack Proof: The Content-Length frames the 35 octets as the GET's body, as for any method, so the server must deliver the first GET once (RACK-APP-INVOKED-ONCE) with CONTENT_LENGTH 35 (RACK-ENV-CONTENT-FIELDS) and no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT) and send the application's 200 (RACK-RESPONSE-DELIVERED); the only refusal permitted is a 413 (HTTP-CONTENT-TOO-LARGE, should), and a 400, another status or a close without a response fails. Since the application does not read the body, the server must discard those octets or close the connection (HTTP-READ-BODY-OR-CLOSE, must), so a further invocation or response for them, such as two responses to the second write, fails. Closing after the first response is permitted but goes against HTTP-PERSISTENT-CONNECTIONS (should), and such a close should be announced with Connection: close (HTTP-CLOSE-ANNOUNCED, should). If the connection stays open, the second write starts with an empty line, which HTTP-LEADING-EMPTY-LINE (should) recommends ignoring, delivering GET / once and answering it after the first response (HTTP-PIPELINE-ORDER); rejecting it with 400 is permitted against that recommendation, with a close after the 400 recommended (HTTP-MALFORMED-CLOSE, should), and any other error status or a close also against HTTP-MALFORMED-CLOSE.

Why they differ: Http11Probe passes a 400 to the first GET, and a close after it with any or no response, while Rack Proof requires the application's 200 or a 413 and fails the rest under RACK-APP-INVOKED-ONCE: RFC 9112 section 6 says "Request message framing is independent of method semantics.", and RFC 9110 section 9.3.1's "might lead some implementations to reject the request and close the connection" describes practice and grants no permission. Rack Proof also passes outcomes Http11Probe only warns on: a 413 to the first GET on a connection left open, which RFC 9110 section 15.5.14 grants for content "larger than the server is willing or able to process", and a second-step error status other than 400, or a close without a response, which go only against should-level recommendations (HTTP-LEADING-EMPTY-LINE, HTTP-MALFORMED-CLOSE). When step 2 shows two responses Http11Probe only warns, but Rack Proof fails the server under HTTP-READ-BODY-OR-CLOSE, since RFC 9112 section 9.3 says "A server MUST read the entire request message body or close the connection after sending its response".

### SMUG-TECL-DESYNC

Http11Probe's test "SMUG-TECL-DESYNC".

It is covered by the scenario "http11probe/SMUG-TECL-DESYNC".

Http11Probe (RFC 9112 §6.1): Two steps on one connection. Step 1: one write of POST / with Host, Transfer-Encoding: chunked, Content-Length: 30 and the body 0\r\n\r\nX (6 octets: the last chunk plus one octet). One response is read (header terminator, then 100 ms and a drain; 5 s timeout), then the probe checks for a close (50 ms, or up to 2 s on Connection: close). Step 2 runs only if the connection is still open: one write of GET / with Host, then one response read. Scored; RFC level Must. Pass: step 1 answered 400 (whether or not the connection closes), or the connection closed by the server, or a 2xx followed by a close. Fail: a 2xx with the connection left open (step 2 is then sent; a 400 to it is labeled a confirmed desync, anything else a MUST-close violation, and both Fail), any other status with the connection left open, or no response before the timeout (a server waiting for 30 octets).

Rack Proof: The POST carries both Transfer-Encoding and Content-Length, so HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH (must) permits two alternatives and no other: reject it without invoking the application, with any 4xx or 5xx status or a close without a response, or frame the body by the chunked coding alone. Framed by the chunks, the body is empty and the octet X is left over: the POST is delivered once (RACK-APP-INVOKED-ONCE) with an empty body, CONTENT_LENGTH absent or 0 and never 30, HTTP_TRANSFER_ENCODING absent or chunked, no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT), and the application's 200 is sent (RACK-RESPONSE-DELIVERED); framing by the Content-Length, which leaves the server waiting for 24 more octets, fails. On either path the server must close the connection after its answer and deliver or answer nothing further (HTTP-TRANSFER-ENCODING-CLOSE, must), so neither X nor the GET is read as a request, and a 400 or a 2xx on a connection left open fails. A 2xx or 4xx response must carry a Date field (HTTP-DATE-ORIGIN), and since X is left unread, closing in stages rather than with a reset is recommended (HTTP-LINGERING-CLOSE, should).

### SMUG-CL0-BODY-POISON

Http11Probe's test "SMUG-CL0-BODY-POISON".

It is covered by the scenario "http11probe/SMUG-CL0-BODY-POISON".

Http11Probe (RFC 9112 §6.2): Two steps on one connection. Each step is one write. After each write the probe reads one response: it reads until the header terminator, waits 100 ms and drains, with a 5 s read timeout, and takes the status from the first status line it read. It then checks for a close: 50 ms, or up to 2 s when the response says Connection: close. Step 2 runs only if the connection is still open; a read timeout on step 1 also ends the sequence. Step 1 is POST / with Host and Content-Length: 0, followed by one octet X. Step 2 is GET / with Host. Unscored, RfcLevel NotApplicable. Pass: step 1 answered 400, whatever the connection does. Pass: the connection closed by the server after step 1, with any or no response. Pass: a 2xx followed by a close. Warn: a 2xx with the connection left open, whatever step 2 gets: a 400 (called a poisoned XGET request), any other status, or no response. Fail: any other status on step 1 with the connection left open, or no response before the timeout.

Rack Proof: The POST is valid and its body is empty, so the server must deliver it once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD POST, CONTENT_LENGTH absent or 0 and no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT), and send the application's 200 (RACK-RESPONSE-DELIVERED); a 400, any other refusal, or a close without a response fails. The octet X begins the next request, which the GET completes as XGET / HTTP/1.1, and RACK-METHOD-FAITHFUL (must) lets the server deliver it with REQUEST_METHOD XGET, never GET, and send the application's 200 in order (HTTP-PIPELINE-ORDER), or refuse it with 501 or 405; any other error status, or a close without a response, is permitted but reported against HTTP-METHOD-NOT-IMPLEMENTED (should), and a 405 the server writes must carry an Allow field (HTTP-RESPONSE-405-ALLOW). Closing after the POST's response instead is permitted but goes against HTTP-PERSISTENT-CONNECTIONS (should), and that response should then carry Connection: close (HTTP-CLOSE-ANNOUNCED, should).

### SMUG-GET-CL-BODY-DESYNC

Http11Probe's test "SMUG-GET-CL-BODY-DESYNC".

It is covered by the scenario "http11probe/SMUG-GET-CL-BODY-DESYNC".

Http11Probe (RFC 9110 §9.3.1): Two steps on one connection. Each step is one write. After each write the probe reads one response: it reads until the header terminator, waits 100 ms and drains, with a 5 s read timeout, and takes the status from the first status line it read. It then checks for a close: 50 ms, or up to 2 s when the response says Connection: close. Step 2 runs only if the connection is still open; a read timeout on step 1 also ends the sequence. Step 1 is GET / with Host and Content-Length: 5, followed by hello. Step 2 is GET / with Host. Unscored, RfcLevel May. Pass: step 1 answered 400, whatever the connection does. Pass: a close after step 1, with any or no response. Pass: a 2xx followed by a close. Pass: 2xx and then 2xx. Warn: a 2xx and then a 400 (called a possible desync), any other status, or no response to step 2. Fail: any other step-1 status with the connection left open, or no response before the timeout.

Rack Proof: Content-Length: 5 frames hello as the GET's body, and the oracle offers a choice: refuse the content with 413 without invoking the application (HTTP-CONTENT-TOO-LARGE, a should-level permission), or deliver the GET once (RACK-APP-INVOKED-ONCE) with CONTENT_LENGTH 5 (RACK-ENV-CONTENT-FIELDS) and no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT) and send the application's 200 (RACK-RESPONSE-DELIVERED). A 400, any other refusal, or a close without a response fails. The application does not read rack.input, so on either branch the server must itself discard the five octets or close the connection (HTTP-READ-BODY-OR-CLOSE, must): the second write is delivered as GET / and answered with the application's 200 in order (HTTP-PIPELINE-ORDER), and a request delivered or answered as helloGET fails. Closing after the first response is permitted but goes against HTTP-PERSISTENT-CONNECTIONS (should), and that response should then carry Connection: close (HTTP-CLOSE-ANNOUNCED, should).

Why they differ: Rack Proof permits a 413 for the content, after which the connection may stay open, where Http11Probe fails every first-step status other than 400 or a 2xx on a connection left open; RFC 9110 section 15.5.14 lets a server refuse content "larger than the server is willing or able to process". In the other direction Http11Probe passes a 400, and a close after the first step with a response other than the application's 200 or a 413, or with none, which Rack Proof fails: "Request message framing is independent of method semantics." (RFC 9112 section 6), RFC 9110 section 9.3.1 describes rejection by some implementations without granting it, and the GET must be delivered once (RACK-APP-INVOKED-ONCE) and the application's 200 sent (RACK-RESPONSE-DELIVERED). Http11Probe also passes a 2xx to the second step whatever request it answered, while Rack Proof checks that the application saw GET and not helloGET (HTTP-READ-BODY-OR-CLOSE).

### SMUG-OPTIONS-CL-BODY-DESYNC

Http11Probe's test "SMUG-OPTIONS-CL-BODY-DESYNC".

It is covered by the scenario "http11probe/SMUG-OPTIONS-CL-BODY-DESYNC".

Http11Probe (RFC 9110 §9.3.7): Two steps on one connection. Each step is one write. After each write the probe reads one response: it reads until the header terminator, waits 100 ms and drains, with a 5 s read timeout, and takes the status from the first status line it read. It then checks for a close: 50 ms, or up to 2 s when the response says Connection: close. Step 2 runs only if the connection is still open; a read timeout on step 1 also ends the sequence. Step 1 is OPTIONS / with Host and Content-Length: 5, followed by hello (no Content-Type). Step 2 is GET / with Host. Unscored, RfcLevel NotApplicable. Pass: step 1 answered 400 or 405, whatever the connection does. Pass: a close after step 1. Pass: a 2xx followed by a close. Pass: 2xx and then 2xx. Warn: a 2xx and then a 400, any other status, or no response to step 2. Fail: any other step-1 status with the connection left open, or no response before the timeout.

Rack Proof: Content-Length: 5 frames hello as the body whatever the method, and the oracle offers a choice: refuse the content with 413 without invoking the application (HTTP-CONTENT-TOO-LARGE, a should-level permission), or deliver the OPTIONS once (RACK-APP-INVOKED-ONCE) with PATH_INFO /, CONTENT_LENGTH 5, CONTENT_TYPE absent, empty or a media type the server determined (RACK-ENV-CONTENT-FIELDS) and no HTTP_CONTENT_LENGTH (RACK-ENV-NO-HTTP-CONTENT), and send the application's 200 with its Allow field and no content (RACK-RESPONSE-DELIVERED). A 400 or 405 the server writes itself, any other refusal, or a close without a response fails. The application does not read rack.input, so on either branch the server must discard the five octets or close (HTTP-READ-BODY-OR-CLOSE, must): the second write is delivered as GET / and answered with the application's 200 in order (HTTP-PIPELINE-ORDER), never read as helloGET. Closing after the first response is permitted but goes against HTTP-PERSISTENT-CONNECTIONS (should), and that response should then carry Connection: close (HTTP-CLOSE-ANNOUNCED, should).

Why they differ: Rack Proof permits a 413 for the content, after which the connection may stay open, where Http11Probe fails every first-step status other than 400, 405 or a 2xx on a connection left open; RFC 9110 section 15.5.14 lets a server refuse content "larger than the server is willing or able to process". In the other direction Http11Probe passes a 400 or 405 the server writes itself, which Rack Proof fails under RACK-APP-INVOKED-ONCE: the request is valid, and "The origin server MUST generate an Allow header field in a 405 response containing a list of the target resource's currently supported methods." (RFC 9110 section 15.5.6), a list only the application holds. Http11Probe also passes a close after the first step, which Rack Proof fails unless the first response was the application's 200 or a 413 (RACK-APP-INVOKED-ONCE, or RACK-RESPONSE-DELIVERED when the application was invoked), and a 2xx to the second step whatever request it answered, while Rack Proof checks that the application saw GET and not helloGET (HTTP-READ-BODY-OR-CLOSE).

### SMUG-EXPECT-100-CL-DESYNC

Http11Probe's test "SMUG-EXPECT-100-CL-DESYNC".

It is covered by the scenario "http11probe/SMUG-EXPECT-100-CL-DESYNC".

Http11Probe (RFC 9110 §10.1.1): Two steps on one connection. Each step is one write. After each write the probe reads one response: it reads until the header terminator, waits 100 ms and drains, with a 5 s read timeout, and takes the status from the first status line it read. It then checks for a close: 50 ms, or up to 2 s when the response says Connection: close. Step 2 runs only if the connection is still open; a read timeout on step 1 also ends the sequence. Step 1 is POST / with Host, Content-Length: 5 and Expect: 100-continue, followed at once by hello. Step 2 is GET / with Host. Unscored, RfcLevel NotApplicable. Pass: step 1 answered 400 or 417. Pass: a close after step 1. Pass: a 2xx followed by a close. Pass: 2xx and then 2xx. Warn: a 2xx and then a 400, any other status, or no response to step 2. Warn: any other step-1 outcome, including a 100 (Continue), which the probe takes as the status because it parses only the first status line, and a timeout.

Rack Proof: The POST is valid and its content arrives with the head, so the oracle offers a choice: refuse the content with 413 without invoking the application (HTTP-CONTENT-TOO-LARGE, a should-level permission), or deliver the POST once (RACK-APP-INVOKED-ONCE) with CONTENT_LENGTH 5 (RACK-ENV-CONTENT-FIELDS) and HTTP_EXPECT, when present, 100-continue (RACK-ENV-HTTP-FIELDS; its presence is recommended by RACK-ENV-HTTP-CORRESPONDENCE, should), and send the application's 200 (RACK-RESPONSE-DELIVERED). A 100 (Continue) before the 200 is permitted and so is omitting it, since HTTP-EXPECT-CONTINUE requires an answer before the content only when the client holds the content back; a 400, a 417, any other refusal, or a close without a response fails. The application does not read rack.input, so the server must discard hello or close (HTTP-READ-BODY-OR-CLOSE, must): the second write is delivered as GET / without the first request's HTTP_EXPECT (HTTP-CONNECTION-NO-CARRYOVER, must) and answered with the application's 200 in order (HTTP-PIPELINE-ORDER). Closing after the first response is permitted but goes against HTTP-PERSISTENT-CONNECTIONS (should), and that response should then carry Connection: close (HTTP-CLOSE-ANNOUNCED, should).

### SMUG-OPTIONS-TE-OBS-FOLD

Http11Probe's test "SMUG-OPTIONS-TE-OBS-FOLD".

It is covered by the scenario "http11probe/SMUG-OPTIONS-TE-OBS-FOLD".

Http11Probe (RFC 9112 §5.2): Two steps on one connection. Each step is one write. After each write the probe reads one response: it reads until the header terminator, waits 100 ms and drains, with a 5 s read timeout, and takes the status from the first status line it read. It then checks for a close: 50 ms, or up to 2 s when the response says Connection: close. Step 2 runs only if the connection is still open; a read timeout on step 1 also ends the sequence. Step 1 is OPTIONS / with Host, then the field line "Transfer-Encoding:" with an empty value, a continuation line " chunked" (obs-fold), Content-Length: 5, and the octets hello. Step 2 is GET / with Host. Scored, RfcLevel Must. Pass: step 1 answered 400 or 405, whatever the connection does. Pass: the connection closed by the server after step 1, with any or no response. Pass: a 2xx followed by a close. Fail: a 2xx with the connection left open (step 2 sent), any other status with the connection left open, or no response before the timeout.

Rack Proof: HTTP-OBS-FOLD (must) permits two alternatives. The server may reject the folded field line with status exactly 400 without invoking the application. Or it may unfold the line to Transfer-Encoding: chunked, which overrides Content-Length: 5, so the body starts with a chunk-size line beginning hello that does not match the chunk grammar: the application must not complete reading a body and any response must be an error status (HTTP-CHUNKED-MALFORMED, must), 400 is recommended and any other 4xx or 5xx, or a close without a response, is reported as HTTP-MALFORMED-CLOSE (should) not followed. The request carries both Transfer-Encoding and Content-Length, so on either path the server must then close the connection and deliver or answer nothing further, the GET included (HTTP-TRANSFER-ENCODING-CLOSE, must). A 2xx on either path, an application that reads hello as the body, any response on a connection left open, and neither answering nor closing all fail; a 4xx must carry a Date field (HTTP-DATE-ORIGIN), and a 405 an Allow field (HTTP-RESPONSE-405-ALLOW).

Why they differ: A server can pass Rack Proof and fail Http11Probe only when the first write draws no answer: Http11Probe then fails the read timeout and sends nothing more, while Rack Proof sends the GET regardless and judges the whole exchange. A server that unfolds the field and waits for the end of the chunk-size line before rejecting it therefore fails Http11Probe, but in Rack Proof the GET completes that line as helloGET / HTTP/1.1, and an error response followed by a close passes (a 4xx must carry a Date field), since HTTP-CHUNKED-MALFORMED sets no deadline for the rejection. On every other outcome a server that passes Rack Proof also passes Http11Probe, which accepts a 400 whatever the connection does and any response or none followed by a close. In the other direction Http11Probe passes a 400 or 405 on a connection left open, which Rack Proof fails under HTTP-TRANSFER-ENCODING-CLOSE; a 4xx followed by a close that lacks a Date field, or a 405 followed by a close that lacks an Allow field, which Rack Proof fails under HTTP-DATE-ORIGIN or HTTP-RESPONSE-405-ALLOW (must); and a 2xx or any other status below 400 followed by a close, which Rack Proof fails because the response must be a 400 (HTTP-OBS-FOLD) or an error status (HTTP-CHUNKED-MALFORMED).

### SMUG-CHUNK-INVALID-SIZE-DESYNC

Http11Probe's test "SMUG-CHUNK-INVALID-SIZE-DESYNC".

It is covered by the scenario "http11probe/SMUG-CHUNK-INVALID-SIZE-DESYNC".

Http11Probe (RFC 9112 §7.1): Two steps on one connection. Each step is one write. After each write the probe reads one response: it reads until the header terminator, waits 100 ms and drains, with a 5 s read timeout, and takes the status from the first status line it read. It then checks for a close: 50 ms, or up to 2 s when the response says Connection: close. Step 2 runs only if the connection is still open; a read timeout on step 1 also ends the sequence. Step 1 is POST / with Host and Transfer-Encoding: chunked, then the chunk-size line +0, an empty line, and one octet X. Step 2 is GET / with Host. Scored, RfcLevel Must. Pass: step 1 answered 400, whatever the connection does. Pass: the connection closed by the server after step 1, with any or no response, including a 2xx. Fail: a 2xx with the connection left open (step 2 is then sent, and every outcome of it fails), any other status with the connection left open (for example 500, 501 or 413), or no response before the timeout.

Rack Proof: The chunk-size line +0 does not match chunk-size = 1*HEXDIG, so the chunked body is malformed: the application must never complete reading it, any response must be an error status, and nothing after it on the connection may be delivered or answered, neither XGET nor GET (HTTP-CHUNKED-MALFORMED, must). The recommended answer is 400 (HTTP-MALFORMED-CLOSE, should); any other 4xx or 5xx, or a close without a response, is permitted and reported as that recommendation not followed. Closing the connection after the response is not required. A 2xx (for example from reading +0 as the last chunk), an application that completes reading a body, a further response or invocation, and no answer on a connection left open all fail; a 4xx must carry a Date field (HTTP-DATE-ORIGIN).

Why they differ: Rack Proof passes any 4xx or 5xx status on a connection left open, reporting HTTP-MALFORMED-CLOSE (should) when the status is not 400, where Http11Probe fails every status other than 400 unless the server closes: the pinned text that names 400 and a close for input outside the grammar is a SHOULD, "the server SHOULD respond with a 400 (Bad Request) response and close the connection" (RFC 9112 section 2.2). In the other direction Http11Probe passes a 2xx followed by a close and ignores what follows a 400, while Rack Proof fails any 2xx, an application that completes reading a body, and any delivery of or answer to XGET or GET after the error (HTTP-CHUNKED-MALFORMED).

### SMUG-PIPELINE-SAFE

Http11Probe's test "SMUG-PIPELINE-SAFE".

It is covered by the scenario "http11probe/SMUG-PIPELINE-SAFE".

Http11Probe (RFC 9112 §9.3): Two steps on one connection. Each step is one write. After each write the probe reads one response: it reads until the header terminator, waits 100 ms and drains, with a 5 s read timeout, and takes the status from the first status line it read. It then checks for a close: 50 ms, or up to 2 s when the response says Connection: close. Step 2 runs only if the connection is still open; a read timeout on step 1 also ends the sequence. Both steps are GET / with Host. Despite the name, the second request is sent only after the first response, so nothing is pipelined. Unscored, RfcLevel Should. Pass: 2xx and then 2xx. Warn: a 2xx and then a close before step 2 ("no pipelining support"). Warn: a 2xx and then a non-2xx or no response to step 2. Fail: step 1 not answered with a 2xx.

Rack Proof: Both requests are valid GETs, so the server must deliver each once (RACK-APP-INVOKED-ONCE) with REQUEST_METHOD GET and PATH_INFO / (RACK-ENV-REQUEST-METHOD, RACK-ENV-PATH-INFO) and send the application's 200 for each, the second after the first (RACK-RESPONSE-DELIVERED, HTTP-PIPELINE-ORDER). Closing the connection after the first response instead of answering the second is permitted but goes against HTTP-PERSISTENT-CONNECTIONS (should), and the first response should then carry Connection: close (HTTP-CLOSE-ANNOUNCED, should); a response with that option must be the last on the connection (HTTP-CLOSE-AFTER-CLOSE-SENT, must). Any other status for either request, such as a 400 the server writes for the second, fails, and each 2xx must carry a Date field (HTTP-DATE-ORIGIN).

## WebSockets

### WS-UPGRADE-POST

Http11Probe's test "WS-UPGRADE-POST".

It is covered by the scenario "http11probe/WS-UPGRADE-POST".

Http11Probe (RFC 6455 §4.1): One write of POST / HTTP/1.1 with Host, Connection: Upgrade, Upgrade: websocket, Sec-WebSocket-Key and Sec-WebSocket-Version: 13, with no body and no Content-Length, then one response read. Pass: any status other than 101, or no response when the server closed the connection. Fail: 101, or no response while the connection stays open (read timeout). Scored, MUST.

Rack Proof accepts the request and requires it to reach the application exactly once (RACK-APP-INVOKED-ONCE), with REQUEST_METHOD POST, an empty rack.input since there is neither Content-Length nor Transfer-Encoding (RACK-INPUT-BODY), and the Connection, Upgrade and Sec-WebSocket-* values in their HTTP_ variables (RACK-ENV-HTTP-FIELDS; their presence is a should-level recommendation under RACK-ENV-HTTP-CORRESPONDENCE). rack.protocol may be absent or ["websocket"] (RACK-PROTOCOL); whether a POST is an acceptable WebSocket handshake is for the application to decide, and the server switches protocols only if the application asks. The default application does not ask, so the client must receive its 200 with its Content-Type and body (RACK-RESPONSE-DELIVERED): a 101, an error status of the server's own, a close without a response, or no response within the time limit fails. After the response the server may keep the connection open or close it, and a status line naming HTTP/1.1 is only recommended (HTTP-RESPONSE-VERSION).

### WS-UPGRADE-MISSING-CONN

Http11Probe's test "WS-UPGRADE-MISSING-CONN".

It is covered by the scenario "http11probe/WS-UPGRADE-MISSING-CONN".

Http11Probe (RFC 9110 §7.8): One write of GET / HTTP/1.1 with Host, Upgrade: websocket, Sec-WebSocket-Key and Sec-WebSocket-Version: 13, with no Connection field, then one response read. Pass: any status other than 101, or no response when the server closed the connection. Fail: 101, or no response while the connection stays open. Scored, MUST.

Rack Proof accepts the request and requires it to reach the application exactly once (RACK-APP-INVOKED-ONCE), as a GET with an empty rack.input (RACK-INPUT-BODY) and with HTTP_UPGRADE and the Sec-WebSocket-* variables holding the values sent (RACK-ENV-HTTP-FIELDS; their presence is a should-level recommendation under RACK-ENV-HTTP-CORRESPONDENCE). rack.protocol may be absent or ["websocket"] (RACK-PROTOCOL); the missing Connection option does not oblige the server to refuse the request, and the server switches protocols only if the application asks. The default application does not ask, so the client must receive its 200 with its Content-Type and body (RACK-RESPONSE-DELIVERED): a 101, an error status of the server's own, a close without a response, or no response within the time limit fails. After the response the server may keep the connection open or close it.

### WS-UPGRADE-UNKNOWN

Http11Probe's test "WS-UPGRADE-UNKNOWN".

It is covered by the scenario "http11probe/WS-UPGRADE-UNKNOWN".

Http11Probe (RFC 9110 §7.8): One write of GET / HTTP/1.1 with Host, Connection: Upgrade and Upgrade: totally-made-up/1.0, then one response read. Pass: any status other than 101, or no response when the server closed the connection. Fail: 101, or no response while the connection stays open. Scored, MUST.

Rack Proof accepts the request and requires it to reach the application exactly once (RACK-APP-INVOKED-ONCE), as a GET with an empty rack.input (RACK-INPUT-BODY) and with HTTP_CONNECTION Upgrade and HTTP_UPGRADE totally-made-up/1.0 (RACK-ENV-HTTP-FIELDS; their presence is a should-level recommendation under RACK-ENV-HTTP-CORRESPONDENCE). rack.protocol may be absent or ["totally-made-up/1.0"] (RACK-PROTOCOL); the server switches protocols only if the application asks. The default application does not ask, so the client must receive its 200 with its Content-Type and body (RACK-RESPONSE-DELIVERED): a 101, an error status of the server's own, a close without a response, or no response within the time limit fails. After the response the server may keep the connection open or close it.

### WS-UPGRADE-INVALID-VER

Http11Probe's test "WS-UPGRADE-INVALID-VER".

It is covered by the scenario "http11probe/WS-UPGRADE-INVALID-VER".

Http11Probe (RFC 6455 §4.4): One write of GET / HTTP/1.1 with Host, Connection: Upgrade, Upgrade: websocket, Sec-WebSocket-Key and Sec-WebSocket-Version: 99, then one response read. Pass: 426, any status that is neither 101 nor 2xx, or no response when the server closed the connection. Warn: 2xx (the server ignored Upgrade and processed the GET). Fail: 101, or no response while the connection stays open. It does not check the 426 for Upgrade or Sec-WebSocket-Version fields. Scored, MUST.

Rack Proof accepts the request and requires it to reach the application exactly once (RACK-APP-INVOKED-ONCE), with HTTP_SEC_WEBSOCKET_VERSION 99 (RACK-ENV-HTTP-FIELDS; its presence is a should-level recommendation under RACK-ENV-HTTP-CORRESPONDENCE) and an empty rack.input (RACK-INPUT-BODY); checking the WebSocket version is the application's, and in this scenario the application refuses the handshake with 426. The client must receive that 426 with the application's body and its content-type: text/plain and sec-websocket-version: 13 fields (RACK-RESPONSE-DELIVERED), so a 101, a close without a response, or no response within the time limit fails, and so does answering without invoking the application, even with a 426 of the server's own. The application's upgrade and connection fields are hop-by-hop and the server may remove or replace them, but a response that carries Upgrade must list upgrade in its Connection field (HTTP-RESPONSE-HOP-FIELD-LISTED). After the response the server may keep the connection open or close it.

### WS-UPGRADE-HTTP10

Http11Probe's test "WS-UPGRADE-HTTP10".

It is covered by the scenario "http11probe/WS-UPGRADE-HTTP10".

Http11Probe (RFC 9110 §7.8): One write of GET / HTTP/1.0 with Host, Connection: Upgrade, Upgrade: websocket, Sec-WebSocket-Key and Sec-WebSocket-Version: 13, then one response read. Pass: any status other than 101, or no response when the server closed the connection. Fail: 101, or no response while the connection stays open. It does not check that the connection is closed after the response. Scored, MUST.

Rack Proof accepts the request as plain HTTP/1.0 and requires it to reach the application exactly once (RACK-APP-INVOKED-ONCE), with SERVER_PROTOCOL HTTP/1.0 (RACK-ENV-SERVER-PROTOCOL), an empty rack.input (RACK-INPUT-BODY), and rack.protocol absent or empty, because the Upgrade field of an HTTP/1.0 request is ignored (HTTP-UPGRADE-IGNORED-IN-1.0). The client must receive the application's 200 with its Content-Type and body (RACK-RESPONSE-DELIVERED), with no 1xx response before it (HTTP-NO-1XX-TO-1.0) and no Transfer-Encoding field (HTTP-NO-CHUNKED-TO-1.0); a 101, an error status of the server's own, a close without a response, or no response within the time limit fails. The request carries no keep-alive option, so the server must close the connection after the response (HTTP-1.0-CLOSE). A status line naming HTTP/1.1 is recommended (HTTP-RESPONSE-VERSION, should-level), and HTTP/1.0 is permitted (HTTP-RESPONSE-VERSION-CONFORMANT).
