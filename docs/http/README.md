# HTTP Specification

Rack Proof models HTTP/1.0 (RFC 1945) and HTTP/1.1 (RFC 9110, RFC 9112, and supporting RFCs) directly against the **unedited, verbatim** RFC sections imported from `rfc-editor.org`.

Rather than pulling quotes out of context, individual sentences in those verbatim sections are bound directly to their stable `HTTP-*` requirement IDs and Lean formalizations in [test/varar/http_spec.steps.rb](../../test/varar/http_spec.steps.rb). Every time the test suite runs, Varar executes each bound sentence against the Lean oracle and checks that the listed Lean definitions and theorems exist and are machine-checked.

## Verbatim RFC Documents

| RFC | Title | Sections imported |
| --- | --- | --- |
| RFC 1945 | HTTP/1.0 | [§7.2](rfc1945/section-7.2.md), [§9.3](rfc1945/section-9.3.md), [§9.4](rfc1945/section-9.4.md), [§B](rfc1945/section-B.md) |
| RFC 6265 | HTTP State Management Mechanism (Cookies) | [§3](rfc6265/section-3.md) |
| RFC 6455 | The WebSocket Protocol | [§4.2.2](rfc6455/section-4.2.2.md), [§9](rfc6455/section-9.md) |
| RFC 6585 | Additional HTTP Status Codes | [§5](rfc6585/section-5.md), [§6](rfc6585/section-6.md) |
| RFC 9110 | HTTP Semantics | [§10.1.1](rfc9110/section-10.1.1.md), [§10.1.4](rfc9110/section-10.1.4.md), [§10.2.1](rfc9110/section-10.2.1.md), [§11.6.1](rfc9110/section-11.6.1.md), [§13.1.1](rfc9110/section-13.1.1.md), [§15.2](rfc9110/section-15.2.md), [§15.3.6](rfc9110/section-15.3.6.md), [§15.3.7.1](rfc9110/section-15.3.7.1.md), [§15.3.7](rfc9110/section-15.3.7.md), [§15.4.2](rfc9110/section-15.4.2.md), [§15.4.5](rfc9110/section-15.4.5.md), [§15.5.14](rfc9110/section-15.5.14.md), [§15.5.17](rfc9110/section-15.5.17.md), [§15.5.9](rfc9110/section-15.5.9.md), [§15.5](rfc9110/section-15.5.md), [§15.6.6](rfc9110/section-15.6.6.md), [§2.2](rfc9110/section-2.2.md), [§3.3](rfc9110/section-3.3.md), [§4.1](rfc9110/section-4.1.md), [§4.2.1](rfc9110/section-4.2.1.md), [§4.2.3](rfc9110/section-4.2.3.md), [§4.2.4](rfc9110/section-4.2.4.md), [§5.3](rfc9110/section-5.3.md), [§5.4](rfc9110/section-5.4.md), [§5.5](rfc9110/section-5.5.md), [§5.6.1.1](rfc9110/section-5.6.1.1.md), [§5.6.1.2](rfc9110/section-5.6.1.2.md), [§5.6.3](rfc9110/section-5.6.3.md), [§5.6.7](rfc9110/section-5.6.7.md), [§6.2](rfc9110/section-6.2.md), [§6.5.1](rfc9110/section-6.5.1.md), [§6.6.1](rfc9110/section-6.6.1.md), [§6.6.2](rfc9110/section-6.6.2.md), [§7.6.1](rfc9110/section-7.6.1.md), [§7.8](rfc9110/section-7.8.md), [§8.3](rfc9110/section-8.3.md), [§8.6](rfc9110/section-8.6.md), [§9.1](rfc9110/section-9.1.md), [§9.3.2](rfc9110/section-9.3.2.md), [§9.3.6](rfc9110/section-9.3.6.md), [§9.3.8](rfc9110/section-9.3.8.md) |
| RFC 9112 | HTTP/1.1 | [§2.2](rfc9112/section-2.2.md), [§3.2.2](rfc9112/section-3.2.2.md), [§3.2](rfc9112/section-3.2.md), [§3.3](rfc9112/section-3.3.md), [§3](rfc9112/section-3.md), [§5.1](rfc9112/section-5.1.md), [§5.2](rfc9112/section-5.2.md), [§6.1](rfc9112/section-6.1.md), [§6.2](rfc9112/section-6.2.md), [§6.3](rfc9112/section-6.3.md), [§7.1.1](rfc9112/section-7.1.1.md), [§7.1](rfc9112/section-7.1.md), [§9.3.2](rfc9112/section-9.3.2.md), [§9.3](rfc9112/section-9.3.md), [§9.5](rfc9112/section-9.5.md), [§9.6](rfc9112/section-9.6.md) |
| RFC 9931 | Security Considerations for Optimistic Protocol Transitions in HTTP/1.1 | [§8](rfc9931/section-8.md) |

## Requirement & Proof Index

| Requirement ID | Spec section | Lean formalization & proofs |
| --- | --- | --- |
| `HTTP-1.0-RESPONSE-EMPTY-CONTENT-LENGTH` | [RFC 1945 §7.2 — Entity Body](rfc1945/section-7.2.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-RESPONSE-304-NO-ADDED-METADATA` | [RFC 1945 §9.3 — Redirection 3xx](rfc1945/section-9.3.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-LINGERING-CLOSE` | [RFC 1945 §9.4 — Client Error 4xx](rfc1945/section-9.4.md) | `RackProof.Rack.resetRule` |
| `HTTP-1.0-REQUEST-LINE-TOLERANT` | [RFC 1945 §B — Tolerant Applications](rfc1945/section-B.md) | `RackProof.Rack.lenientOutcome` |
| `HTTP-SET-COOKIE-NOT-FOLDED` | [RFC 6265 §3 — Overview](rfc6265/section-3.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-WEBSOCKET-SUBPROTOCOL-NOT-ADDED` | [RFC 6455 §4.2.2 — Sending the Server's Opening Handshake](rfc6455/section-4.2.2.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-WEBSOCKET-EXTENSIONS-REQUESTED` | [RFC 6455 §9 — Extensions](rfc6455/section-9.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-RESPONSE-431-FIELD-NAMED` | [RFC 6585 §5 — 431 Request Header Fields Too Large](rfc6585/section-5.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-RESPONSE-511-NOT-GENERATED` | [RFC 6585 §6 — 511 Network Authentication Required](rfc6585/section-6.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-RESPONSE-ROLE-ELEMENTS` | [RFC 9110 §2.2 — Requirements Notation](rfc9110/section-2.2.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-RESPONSE-SYNTAX` | [RFC 9110 §2.2 — Requirements Notation](rfc9110/section-2.2.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-CONNECTION-NO-CARRYOVER` | [RFC 9110 §3.3 — Connections, Clients, and Servers](rfc9110/section-3.3.md) | `RackProof.Rack.noCarryover`, `RackProof.Rack.judgeConnectionGo` |
| `HTTP-REQUEST-LINE-8000` | [RFC 9110 §4.1 — URI References](rfc9110/section-4.1.md) | `RackProof.Rack.decide` |
| `HTTP-URI-EMPTY-HOST` | [RFC 9110 §4.2.1 — http URI Scheme](rfc9110/section-4.2.1.md) | `RackProof.Rack.hasEmptyHost`, `RackProof.Rack.decide` |
| `HTTP-URI-NORMALIZATION` | [RFC 9110 §4.2.3 — http(s) Normalization and Comparison](rfc9110/section-4.2.3.md) | `RackProof.Rack.pathVariants`, `RackProof.Rack.queryVariants`, `RackProof.Rack.removeDotSegments` |
| `HTTP-TARGET-USERINFO` | [RFC 9110 §4.2.4 — Deprecation of userinfo in http(s) URIs](rfc9110/section-4.2.4.md) | `RackProof.Rack.hasUserinfo`, `RackProof.Rack.decide` |
| `HTTP-RESPONSE-FIELD-NOT-REPEATED` | [RFC 9110 §5.3 — Field Order](rfc9110/section-5.3.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-FIELDS-TOO-LARGE` | [RFC 9110 §5.4 — Field Limits](rfc9110/section-5.4.md) | `RackProof.Rack.sizeRefusals` |
| `HTTP-FIELD-VALUE-CONTROL` | [RFC 9110 §5.5 — Field Values](rfc9110/section-5.5.md) | `RackProof.Rack.cleanValue` |
| `HTTP-FIELD-VALUE-NUL` | [RFC 9110 §5.5 — Field Values](rfc9110/section-5.5.md) | `RackProof.Rack.cleanValue` |
| `HTTP-RESPONSE-LIST-NO-EMPTY-ELEMENT` | [RFC 9110 §5.6.1.1 — Sender Requirements](rfc9110/section-5.6.1.1.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-LIST-EMPTY-ELEMENTS` | [RFC 9110 §5.6.1.2 — Recipient Requirements](rfc9110/section-5.6.1.2.md) | `RackProof.Rack.decide`, `RackProof.Rack.frame` |
| `HTTP-FIELD-WHITESPACE-NORMALIZED` | [RFC 9110 §5.6.3 — Whitespace](rfc9110/section-5.6.3.md) | `RackProof.Rack.normalizedPattern`, `RackProof.Rack.expectations` |
| `HTTP-RESPONSE-COMMON-FORM` | [RFC 9110 §5.6.3 — Whitespace](rfc9110/section-5.6.3.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-RESPONSE-DATE-FORMAT` | [RFC 9110 §5.6.7 — Date/Time Formats](rfc9110/section-5.6.7.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-RESPONSE-VERSION` | [RFC 9110 §6.2 — Control Data](rfc9110/section-6.2.md) | `RackProof.Rack.responseFor` |
| `HTTP-RESPONSE-VERSION-CONFORMANT` | [RFC 9110 §6.2 — Control Data](rfc9110/section-6.2.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-VERSION-MINOR` | [RFC 9110 §6.2 — Control Data](rfc9110/section-6.2.md) | `RackProof.Rack.decide` |
| `HTTP-RESPONSE-TRAILER-FIELDS` | [RFC 9110 §6.5.1 — Limitations on Use of Trailers](rfc9110/section-6.5.1.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-TRAILER-NOT-MERGED` | [RFC 9110 §6.5.1 — Limitations on Use of Trailers](rfc9110/section-6.5.1.md) | `RackProof.HTTP.trailerSection`, `RackProof.Rack.expectations` |
| `HTTP-DATE-ACCURATE` | [RFC 9110 §6.6.1 — Date](rfc9110/section-6.6.1.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-DATE-ORIGIN` | [RFC 9110 §6.6.1 — Date](rfc9110/section-6.6.1.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-RESPONSE-TRAILER-DECLARED` | [RFC 9110 §6.6.2 — Trailer](rfc9110/section-6.6.2.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-RESPONSE-CONNECTION-OPTION-HOP-ONLY` | [RFC 9110 §7.6.1 — Connection](rfc9110/section-7.6.1.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-RESPONSE-HOP-FIELD-LISTED` | [RFC 9110 §7.6.1 — Connection](rfc9110/section-7.6.1.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-UPGRADE-101-HEADER` | [RFC 9110 §7.8 — Upgrade](rfc9110/section-7.8.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-UPGRADE-426` | [RFC 9110 §7.8 — Upgrade](rfc9110/section-7.8.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-UPGRADE-EXPECT-CONTINUE` | [RFC 9110 §7.8 — Upgrade](rfc9110/section-7.8.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-UPGRADE-IGNORED-IN-1.0` | [RFC 9110 §7.8 — Upgrade](rfc9110/section-7.8.md) | `RackProof.Rack.environmentFacts` |
| `HTTP-UPGRADE-ONLY-OFFERED` | [RFC 9110 §7.8 — Upgrade](rfc9110/section-7.8.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-RESPONSE-CONTENT-TYPE` | [RFC 9110 §8.3 — Content-Type](rfc9110/section-8.3.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-CONTENT-LENGTH-OVERFLOW` | [RFC 9110 §8.6 — Content-Length](rfc9110/section-8.6.md) | `RackProof.Rack.frame`, `RackProof.Rack.decimal?` |
| `HTTP-CONTENT-LENGTH-REPEATED` | [RFC 9110 §8.6 — Content-Length](rfc9110/section-8.6.md) | `RackProof.Rack.frame` |
| `HTTP-HEAD-CONTENT-LENGTH` | [RFC 9110 §8.6 — Content-Length](rfc9110/section-8.6.md) | `RackProof.Rack.responseFor` |
| `HTTP-RESPONSE-CONTENT-LENGTH-304` | [RFC 9110 §8.6 — Content-Length](rfc9110/section-8.6.md) | `RackProof.Rack.responseFor` |
| `HTTP-RESPONSE-CONTENT-LENGTH-KNOWN` | [RFC 9110 §8.6 — Content-Length](rfc9110/section-8.6.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-METHOD-NOT-IMPLEMENTED` | [RFC 9110 §9.1 — Overview](rfc9110/section-9.1.md) | `RackProof.Rack.decide` |
| `HTTP-HEAD-NO-CONTENT` | [RFC 9110 §9.3.2 — HEAD](rfc9110/section-9.3.2.md) | `RackProof.Rack.responseFor` |
| `HTTP-HEAD-SAME-FIELDS` | [RFC 9110 §9.3.2 — HEAD](rfc9110/section-9.3.2.md) | `RackProof.Rack.sameFields`, `RackProof.Rack.judgeConnectionGo` |
| `HTTP-CONNECT-PORT` | [RFC 9110 §9.3.6 — CONNECT](rfc9110/section-9.3.6.md) | `RackProof.Rack.decide` |
| `HTTP-CONNECT-RESPONSE` | [RFC 9110 §9.3.6 — CONNECT](rfc9110/section-9.3.6.md) | `RackProof.Rack.responseFor`, `RackProof.Rack.respond` |
| `HTTP-TRACE-LOOPBACK` | [RFC 9110 §9.3.8 — TRACE](rfc9110/section-9.3.8.md) | `RackProof.Rack.decide`, `RackProof.Rack.judgeWritten` |
| `HTTP-CLOSE-ANNOUNCED` | [RFC 9110 §10.1.1 — Expect](rfc9110/section-10.1.1.md) | `RackProof.Rack.afterRules` |
| `HTTP-EXPECT-CONTINUE` | [RFC 9110 §10.1.1 — Expect](rfc9110/section-10.1.1.md) | `RackProof.Rack.respond` |
| `HTTP-EXPECT-UNKNOWN` | [RFC 9110 §10.1.1 — Expect](rfc9110/section-10.1.1.md) | `RackProof.Rack.decide` |
| `HTTP-RESPONSE-TE-NEGOTIATED` | [RFC 9110 §10.1.4 — TE](rfc9110/section-10.1.4.md) | `RackProof.Rack.teAccepts`, `RackProof.Rack.judgeWritten` |
| `HTTP-RESPONSE-405-ALLOW` | [RFC 9110 §10.2.1 — Allow](rfc9110/section-10.2.1.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-RESPONSE-401-CHALLENGE` | [RFC 9110 §11.6.1 — WWW-Authenticate](rfc9110/section-11.6.1.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-PRECONDITION-FIELDS-DELIVERED` | [RFC 9110 §13.1.1 — If-Match](rfc9110/section-13.1.1.md) | `RackProof.Rack.preconditionFields`, `RackProof.Rack.expectations` |
| `HTTP-NO-1XX-TO-1.0` | [RFC 9110 §15.2 — Informational 1xx](rfc9110/section-15.2.md) | `RackProof.Rack.responseFor`, `RackProof.Rack.judgeWritten` |
| `HTTP-RESPONSE-205-NO-CONTENT` | [RFC 9110 §15.3.6 — 205 Reset Content](rfc9110/section-15.3.6.md) | `RackProof.Rack.responseFor`, `RackProof.Rack.judgeWritten` |
| `HTTP-RESPONSE-206-FIELDS` | [RFC 9110 §15.3.7 — 206 Partial Content](rfc9110/section-15.3.7.md) | `RackProof.Rack.partialContent`, `RackProof.Rack.responseFor` |
| `HTTP-RESPONSE-206-CONTENT-RANGE` | [RFC 9110 §15.3.7.1 — Single Part](rfc9110/section-15.3.7.1.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-RESPONSE-301-LOCATION` | [RFC 9110 §15.4.2 — 301 Moved Permanently](rfc9110/section-15.4.2.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-RESPONSE-304-FIELDS` | [RFC 9110 §15.4.5 — 304 Not Modified](rfc9110/section-15.4.5.md) | `RackProof.Rack.responseFor` |
| `HTTP-ERROR-RESPONSE-EXPLANATION` | [RFC 9110 §15.5 — Client Error 4xx](rfc9110/section-15.5.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-RESPONSE-408-CLOSE` | [RFC 9110 §15.5.9 — 408 Request Timeout](rfc9110/section-15.5.9.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-CONTENT-TOO-LARGE` | [RFC 9110 §15.5.14 — 413 Content Too Large](rfc9110/section-15.5.14.md) | `RackProof.Rack.frame` |
| `HTTP-RESPONSE-416-CONTENT-RANGE` | [RFC 9110 §15.5.17 — 416 Range Not Satisfiable](rfc9110/section-15.5.17.md) | `RackProof.Rack.isUnsatisfiedByteRange`, `RackProof.Rack.judgeWritten` |
| `HTTP-VERSION-MAJOR` | [RFC 9110 §15.6.6 — 505 HTTP Version Not Supported](rfc9110/section-15.6.6.md) | `RackProof.Rack.decide` |
| `HTTP-LEADING-EMPTY-LINE` | [RFC 9112 §2.2 — Message Parsing](rfc9112/section-2.2.md) | `RackProof.Rack.lenientScan` |
| `HTTP-LINE-TERMINATOR` | [RFC 9112 §2.2 — Message Parsing](rfc9112/section-2.2.md) | `RackProof.HTTP.scan`, `RackProof.HTTP.scan_sound`, `RackProof.Rack.lenientScan`, `RackProof.Rack.lenientOutcome` |
| `HTTP-MALFORMED-CLOSE` | [RFC 9112 §2.2 — Message Parsing](rfc9112/section-2.2.md) | `RackProof.Rack.lenientOutcome` |
| `HTTP-WHITESPACE-BEFORE-FIELDS` | [RFC 9112 §2.2 — Message Parsing](rfc9112/section-2.2.md) | `RackProof.Rack.lenientFields` |
| `HTTP-REQUEST-LINE-WHITESPACE` | [RFC 9112 §3 — Request Line](rfc9112/section-3.md) | `RackProof.Rack.lenientRequestLine` |
| `HTTP-TARGET-TOO-LONG` | [RFC 9112 §3 — Request Line](rfc9112/section-3.md) | `RackProof.Rack.sizeRefusals` |
| `HTTP-HOST-DUPLICATE` | [RFC 9112 §3.2 — Request Target](rfc9112/section-3.2.md) | `RackProof.Rack.decide` |
| `HTTP-HOST-INVALID` | [RFC 9112 §3.2 — Request Target](rfc9112/section-3.2.md) | `RackProof.Rack.isHostValue`, `RackProof.Rack.decide` |
| `HTTP-HOST-MISSING` | [RFC 9112 §3.2 — Request Target](rfc9112/section-3.2.md) | `RackProof.Rack.decide` |
| `HTTP-REQUEST-TARGET-INVALID` | [RFC 9112 §3.2 — Request Target](rfc9112/section-3.2.md) | `RackProof.Rack.classifyTarget`, `RackProof.Rack.decide` |
| `HTTP-TARGET-ABSOLUTE-FORM` | [RFC 9112 §3.2.2 — absolute-form](rfc9112/section-3.2.2.md) | `RackProof.Rack.classifyTarget`, `RackProof.Rack.targetParts` |
| `HTTP-EMPTY-AUTHORITY` | [RFC 9112 §3.3 — Reconstructing the Target URI](rfc9112/section-3.3.md) | `RackProof.Rack.decide` |
| `HTTP-FIELD-WS-BEFORE-COLON` | [RFC 9112 §5.1 — Field Line Parsing](rfc9112/section-5.1.md) | `RackProof.HTTP.parseFieldLine`, `RackProof.HTTP.parseFieldLine_some`, `RackProof.Rack.lenientFields` |
| `HTTP-OBS-FOLD` | [RFC 9112 §5.2 — Obsolete Line Folding](rfc9112/section-5.2.md) | `RackProof.Rack.lenientFields`, `RackProof.Rack.foldedField` |
| `HTTP-NO-CHUNKED-TO-1.0` | [RFC 9112 §6.1 — Transfer-Encoding](rfc9112/section-6.1.md) | `RackProof.Rack.responseFor` |
| `HTTP-RESPONSE-CHUNKED-ONCE` | [RFC 9112 §6.1 — Transfer-Encoding](rfc9112/section-6.1.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-RESPONSE-TRANSFER-CODING-FINAL` | [RFC 9112 §6.1 — Transfer-Encoding](rfc9112/section-6.1.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-TRANSFER-CODING-UNKNOWN` | [RFC 9112 §6.1 — Transfer-Encoding](rfc9112/section-6.1.md) | `RackProof.Rack.frame` |
| `HTTP-TRANSFER-ENCODING-CLOSE` | [RFC 9112 §6.1 — Transfer-Encoding](rfc9112/section-6.1.md) | `RackProof.Rack.frame`, `RackProof.Rack.decide` |
| `HTTP-TRANSFER-ENCODING-IN-1.0` | [RFC 9112 §6.1 — Transfer-Encoding](rfc9112/section-6.1.md) | `RackProof.Rack.frame` |
| `HTTP-RESPONSE-NO-CONTENT-LENGTH-WITH-TE` | [RFC 9112 §6.2 — Content-Length](rfc9112/section-6.2.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-BODY-INCOMPLETE` | [RFC 9112 §6.3 — Message Body Length](rfc9112/section-6.3.md) | `RackProof.Rack.frame` |
| `HTTP-CONTENT-LENGTH-INVALID` | [RFC 9112 §6.3 — Message Body Length](rfc9112/section-6.3.md) | `RackProof.Rack.frame`, `RackProof.Rack.decimal?` |
| `HTTP-FRAMING-ERROR-CLOSE` | [RFC 9112 §6.3 — Message Body Length](rfc9112/section-6.3.md) | `RackProof.Rack.frame` |
| `HTTP-LENGTH-REQUIRED` | [RFC 9112 §6.3 — Message Body Length](rfc9112/section-6.3.md) | `RackProof.Rack.frame` |
| `HTTP-NO-CONTENT-STATUS` | [RFC 9112 §6.3 — Message Body Length](rfc9112/section-6.3.md) | `RackProof.Rack.responseFor`, `RackProof.Rack.isNoContentStatus` |
| `HTTP-RESPONSE-LENGTH-DELIMITED` | [RFC 9112 §6.3 — Message Body Length](rfc9112/section-6.3.md) | `RackProof.Rack.judgeWritten` |
| `HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH` | [RFC 9112 §6.3 — Message Body Length](rfc9112/section-6.3.md) | `RackProof.Rack.frame` |
| `HTTP-TRANSFER-ENCODING-NOT-CHUNKED` | [RFC 9112 §6.3 — Message Body Length](rfc9112/section-6.3.md) | `RackProof.Rack.frame` |
| `HTTP-CHUNK-SIZE-OVERFLOW` | [RFC 9112 §7.1 — Chunked Transfer Coding](rfc9112/section-7.1.md) | `RackProof.HTTP.decodeChunked` |
| `HTTP-CHUNKED-MALFORMED` | [RFC 9112 §7.1 — Chunked Transfer Coding](rfc9112/section-7.1.md) | `RackProof.HTTP.decodeChunked`, `RackProof.HTTP.chunkSizeLine`, `RackProof.HTTP.chunkExt` |
| `HTTP-CHUNKED-PARAMETERS` | [RFC 9112 §7.1 — Chunked Transfer Coding](rfc9112/section-7.1.md) | `RackProof.Rack.frame`, `RackProof.Rack.decide` |
| `HTTP-CHUNK-EXT-IGNORED` | [RFC 9112 §7.1.1 — Chunk Extensions](rfc9112/section-7.1.1.md) | `RackProof.HTTP.chunkExt`, `RackProof.Rack.frame` |
| `HTTP-1.0-CLOSE` | [RFC 9112 §9.3 — Persistence](rfc9112/section-9.3.md) | `RackProof.Rack.decide`, `RackProof.Rack.judgeConnection` |
| `HTTP-PERSISTENT-CONNECTIONS` | [RFC 9112 §9.3 — Persistence](rfc9112/section-9.3.md) | `RackProof.Rack.afterRules`, `RackProof.Rack.judgeConnectionGo` |
| `HTTP-READ-BODY-OR-CLOSE` | [RFC 9112 §9.3 — Persistence](rfc9112/section-9.3.md) | `RackProof.Rack.judgeConnectionGo`, `RackProof.Rack.relabel` |
| `HTTP-PIPELINE-ORDER` | [RFC 9112 §9.3.2 — Pipelining](rfc9112/section-9.3.2.md) | `RackProof.Rack.inOrder`, `RackProof.Rack.judgeConnection` |
| `HTTP-CLIENT-CLOSE-HONORED` | [RFC 9112 §9.5 — Failures and Timeouts](rfc9112/section-9.5.md) | `RackProof.Rack.clientCloseRule` |
| `HTTP-CLOSE-AFTER-CLOSE-SENT` | [RFC 9112 §9.6 — Tear-down](rfc9112/section-9.6.md) | `RackProof.Rack.afterRules` |
| `HTTP-CONNECTION-CLOSE` | [RFC 9112 §9.6 — Tear-down](rfc9112/section-9.6.md) | `RackProof.Rack.decide`, `RackProof.Rack.judgeConnection` |
| `HTTP-CONNECTION-CLOSE-ANNOUNCED` | [RFC 9112 §9.6 — Tear-down](rfc9112/section-9.6.md) | `RackProof.Rack.responseFor` |
| `HTTP-CONNECT-REJECT-CLOSE` | [RFC 9931 §8 — Requirements for HTTP CONNECT](rfc9931/section-8.md) | `RackProof.Rack.decide`, `RackProof.Rack.respond` |

## Scope & Boundaries

Rack Proof specifies and tests **plain-TCP HTTP/1.0 and HTTP/1.1 origin servers implementing Rack 3**: how a server parses one or more requests on a connection (under arbitrary TCP fragmentation), translates each delivered request into a Rack 3 environment and input stream, invokes the application, and frames and serializes every interim and final response it writes.

The following areas are **intentionally outside scope**:

- **HTTP clients**: client-only requirements (such as retrying requests, redirect following, or client-side header generation) are not evaluated.
- **Proxies and intermediaries**: gateway, forward-proxy, and reverse-proxy roles — including `Via`, `Max-Forwards`, `407 Proxy Authentication Required`, `502 Bad Gateway`, `504 Gateway Timeout`, and hop-by-hop forwarding rules — are excluded; origin servers are instead checked not to emit intermediary-only elements.
- **HTTP caching (RFC 9111)**: shared and private cache storage, freshness calculation, `Age`, `Cache-Control` storage directives, and cache invalidation.
- **TLS/HTTPS and SNI**: TLS handshakes, ALPN, SNI-vs-`Host` matching, and TLS closure alerts (RFC 9112 §9.7–§9.8); Rack Proof speaks plain TCP directly to the server.
- **HTTP/0.9 `Simple-Request`**: single-line requests without an HTTP version (`GET /path\r\n`) and headerless `Simple-Response` messages; modern origin servers treat them as malformed HTTP/1.x requests.
- **HTTP/2 and HTTP/3**: binary framing, HPACK/QPACK, multiplexing, QUIC, and h2c/h2 stream semantics (only the HTTP/1.1 `Upgrade` handshake mechanics are modeled).
- **Compression transfer-coding body decoding**: decompressing `gzip`, `deflate`, or `compress` transfer codings on request bodies before delivery to Rack (requests carrying a known compression transfer coding before `chunked` yield `501` or `unsupported`, never a false pass).
- **Wall-clock idle and slowloris timeouts**: RFC 9112 §9.5 imposes no required duration for server timeouts; Rack Proof tests incomplete-message framing and `408` response behavior without prescribing timeout lengths.
- **Post-handshake tunnel and WebSocket frame data**: after a `2xx` response to `CONNECT` or a `101 Switching Protocols` response, the wire protocol is no longer HTTP/1.x; Rack Proof checks only that the server stops reading HTTP requests on the connection.
- **Application-owned RFC 9110 resource semantics**: content negotiation (`Accept*`), conditional evaluation (`If-*` status selection), range slicing, authentication verification, and representation generation belong to the Rack application; Rack Proof verifies that the server faithfully passes request fields to Rack and preserves required response semantics (such as `206`, `304`, `416`, and `HEAD` rules).
