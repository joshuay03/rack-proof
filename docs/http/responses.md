# HTTP Responses

Rules for outgoing HTTP responses written by the server: status-line syntax and version, `Date`, framing and `Content-Length`, `HEAD`/`204`/`304`/`1xx` restrictions, hop-by-hop fields, trailers, and status-specific headers.

| Requirement | Level | Summary |
| --- | --- | --- |
| [`HTTP-RESPONSE-SYNTAX`](#http-response-syntax) | MUST | Every response the server writes matches the response grammar: a status line HTTP-version SP 3DIGIT SP reason-phrase ... |
| [`HTTP-RESPONSE-VERSION`](#http-response-version) | SHOULD | The status line of every response names HTTP/1.1. |
| [`HTTP-RESPONSE-VERSION-CONFORMANT`](#http-response-version-conformant) | MUST | Every status line names HTTP/1.1 or HTTP/1.0, versions the server implements, never one echoed from the request such ... |
| [`HTTP-DATE-ORIGIN`](#http-date-origin) | MUST | Every 2xx, 3xx and 4xx response carries a Date field: the server adds one to the responses it writes itself and to an... |
| [`HTTP-RESPONSE-DATE-FORMAT`](#http-response-date-format) | MUST | A Date field the server generates is an IMF-fixdate: day-name, comma, SP, two-digit day, SP, month name, SP, four-dig... |
| [`HTTP-DATE-ACCURATE`](#http-date-accurate) | SHOULD | A Date field the server generates is within five seconds of the time the harness exchanged the request and response. |
| [`HTTP-HEAD-NO-CONTENT`](#http-head-no-content) | MUST | The response to a HEAD request carries no content, even when the application returns a body. Framing messages is the ... |
| [`HTTP-HEAD-CONTENT-LENGTH`](#http-head-content-length) | MUST | A Content-Length in the response to a HEAD request equals the length of the body the application returned. |
| [`HTTP-HEAD-SAME-FIELDS`](#http-head-same-fields) | SHOULD | When a GET and then a HEAD for the same target reach an application that answers both alike, the HEAD response carrie... |
| [`HTTP-NO-CONTENT-STATUS`](#http-no-content-status) | MUST | A 204 or 304 response carries no content, and a 204 response carries no Content-Length or Transfer-Encoding field. |
| [`HTTP-NO-1XX-TO-1.0`](#http-no-1xx-to-1.0) | MUST | No 1xx response is sent to an HTTP/1.0 request, even one that carries Expect: 100-continue or whose application calls... |
| [`HTTP-NO-CHUNKED-TO-1.0`](#http-no-chunked-to-1.0) | MUST | The response to an HTTP/1.0 request carries no Transfer-Encoding field. |
| [`HTTP-RESPONSE-FIELD-NOT-REPEATED`](#http-response-field-not-repeated) | MUST | No response carries more than one field line for a field whose value is not a list, such as Content-Length, Content-T... |
| [`HTTP-RESPONSE-NO-CONTENT-LENGTH-WITH-TE`](#http-response-no-content-length-with-te) | MUST | No response carries both Content-Length and Transfer-Encoding. |
| [`HTTP-RESPONSE-CHUNKED-ONCE`](#http-response-chunked-once) | MUST | The Transfer-Encoding of a response names chunked at most once. |
| [`HTTP-RESPONSE-TRANSFER-CODING-FINAL`](#http-response-transfer-coding-final) | MUST | A response whose Transfer-Encoding names a coding other than chunked either names chunked last or is ended by the ser... |
| [`HTTP-RESPONSE-LENGTH-DELIMITED`](#http-response-length-delimited) | SHOULD | A response with content to an HTTP/1.1 request is delimited by Content-Length or the chunked coding, not only by clos... |
| [`HTTP-RESPONSE-CONTENT-LENGTH-KNOWN`](#http-response-content-length-known) | SHOULD | When the application returns an Array body without content-length or transfer-encoding, the response that has content... |
| [`HTTP-1.0-RESPONSE-EMPTY-CONTENT-LENGTH`](#http-1.0-response-empty-content-length) | MUST | A response to an HTTP/1.0 request that may carry content (not to HEAD, not 1xx, 204 or 304) and carries none has Cont... |
| [`HTTP-ERROR-RESPONSE-EXPLANATION`](#http-error-response-explanation) | SHOULD | A 4xx or 5xx response the server writes itself, except to HEAD, carries content explaining the error. |
| [`HTTP-RESPONSE-CONTENT-TYPE`](#http-response-content-type) | SHOULD | A response the server writes itself with content carries a Content-Type field. |
| [`HTTP-RESPONSE-LIST-NO-EMPTY-ELEMENT`](#http-response-list-no-empty-element) | MUST | A list-valued field the server generates (Connection, Transfer-Encoding, Upgrade, Allow, Vary) has no empty element. |
| [`HTTP-RESPONSE-COMMON-FORM`](#http-response-common-form) | SHOULD | A field line the server generates, and every Set-Cookie line, is name, colon, one SP and the value with no whitespace... |
| [`HTTP-RESPONSE-HOP-FIELD-LISTED`](#http-response-hop-field-listed) | MUST | A response with a Keep-Alive, Upgrade or Proxy-Connection field lists that field's name in its Connection field. |
| [`HTTP-RESPONSE-CONNECTION-OPTION-HOP-ONLY`](#http-response-connection-option-hop-only) | MUST | The Connection field of a response names no field meant for every recipient of the content, such as Content-Type, Con... |
| [`HTTP-RESPONSE-405-ALLOW`](#http-response-405-allow) | MUST | A 405 response the server writes itself carries an Allow field. |
| [`HTTP-RESPONSE-401-CHALLENGE`](#http-response-401-challenge) | MUST | A 401 response the server writes itself carries a WWW-Authenticate field. |
| [`HTTP-RESPONSE-511-NOT-GENERATED`](#http-response-511-not-generated) | SHOULD | The server, an origin server, writes no 511 response of its own. |
| [`HTTP-RESPONSE-431-FIELD-NAMED`](#http-response-431-field-named) | SHOULD | A 431 response the server writes when exactly one field line is longer than 8000 octets names that field in its content. |
| [`HTTP-RESPONSE-ROLE-ELEMENTS`](#http-response-role-elements) | MUST | The server adds no field that only a client, an intermediary or a cache generates (Host, Expect, TE, Authorization, C... |
| [`HTTP-RESPONSE-TRAILER-FIELDS`](#http-response-trailer-fields) | MUST | The trailer section of a chunked response carries no field used for framing, routing, authentication, response contro... |
| [`HTTP-RESPONSE-TRAILER-DECLARED`](#http-response-trailer-declared) | SHOULD | A chunked response that ends with trailer fields names each of them in a Trailer field of its header section. |
| [`HTTP-RESPONSE-304-NO-ADDED-METADATA`](#http-response-304-no-added-metadata) | SHOULD | The server adds no representation metadata (Content-Type, Content-Encoding, Content-Language, Last-Modified) to a 304... |
| [`HTTP-RESPONSE-CONTENT-LENGTH-304`](#http-response-content-length-304) | MUST | A 304 response carries no Content-Length, or one equal to the length of the body the application returned, which is t... |
| [`HTTP-RESPONSE-304-FIELDS`](#http-response-304-fields) | MUST | A 304 response carries every Content-Location, Date, ETag, Vary, Cache-Control and Expires field the application retu... |

## HTTP-RESPONSE-SYNTAX

*MUST · RFC 9110 §2.2, RFC 9110 §5.6.3, RFC 9112 §2.2, RFC 9112 §4, RFC 9112 §5.2, RFC 1945 §2.2, RFC 1945 §3.6, RFC 1945 §3.6.1*

> A sender MUST NOT generate protocol elements that do not match the grammar defined by the corresponding ABNF rules.

> A sender MUST NOT generate BWS in messages.

> A sender MUST NOT generate a bare CR (a CR character not immediately followed by LF) within any protocol elements other than the content.

> A sender MUST NOT send whitespace between the start-line and the first header field.

> A server MUST send the space that separates the status-code from the reason-phrase even when the reason-phrase is absent (i.e., the status-line would end with the space).

> This specification deprecates such line folding except within the "message/http" media type (Section 10.1). obs-fold = OWS CRLF RWS ; obsolete line folding A sender MUST NOT generate a message that includes line folding (i.e., that has any field line value that contains a match to the obs-fold rule) unless the message is intended for packaging within the "message/http" media type.

> LWS = [CRLF] 1*( SP | HT ) However, folding of header lines is not expected by some applications, and should not be generated by HTTP/1.0 applications.

> These special characters must be in a quoted string to be used within a parameter value. word = token | quoted-string token = 1*<any CHAR except CTLs or tspecials> tspecials = "(" | ")" | "<" | ">" | "@" | "," | ";" | ":" | "\" | <"> | "/" | "[" | "]" | "?" | "=" | "{" | "}" | SP | HT Comments may be included in some HTTP header fields by surrounding the comment text with parentheses.

> LWS must not be generated between the type and subtype, nor between an attribute and its value.

> This flexibility regarding line breaks applies only to text media in the Entity-Body; a bare CR or LF should not be substituted for CRLF within any of the HTTP control structures (such as header fields and multipart boundaries).

Every response the server writes matches the response grammar: a status line HTTP-version SP 3DIGIT SP reason-phrase CRLF, field lines of a token name, a colon and a value of field octets, each ended by CRLF, no line folded or starting with whitespace, and chunked framing without whitespace in its chunk lines. A Content-Type the server generates is a media type with no whitespace around / or =.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-SYNTAX".

## HTTP-RESPONSE-VERSION

*SHOULD · RFC 9110 §6.2, RFC 9112 §2.3, RFC 1945 §6, RFC 3875 §4.1.16*

> A server SHOULD send a response version equal to the highest version to which the server is conformant that has a major version less than or equal to the one received in the request.

> A server MAY send an HTTP/1.0 response to an HTTP/1.1 request if it is known or suspected that the client incorrectly implements the HTTP specification and is incapable of correctly processing later version responses, such as when a client fails to parse the version number correctly or when an intermediary is known to blindly forward the HTTP-version even when it doesn't conform to the given minor version of the protocol.

> Such protocol downgrades SHOULD NOT be performed unless triggered by specific client attributes, such as when one or more of the request header fields (e.g., User-Agent) uniquely match the values sent by a client known to be in error.

> Response = Simple-Response | Full-Response Simple-Response = [ Entity-Body ] Full-Response = Status-Line ; Section 6.1 *( General-Header ; Section 4.3 | Response-Header ; Section 6.2 | Entity-Header ) ; Section 7.1 CRLF [ Entity-Body ] ; Section 7.2 A Simple-Response should only be sent in response to an HTTP/0.9 Simple-Request or if the server only supports the more limited HTTP/0.9 protocol.

> This MAY differ from the protocol version used by the server in its communication with the client.

The status line of every response names HTTP/1.1.

A server conformant to HTTP/1.1 answers an HTTP/1.0 request with HTTP/1.1 in its status line.

A client sends these octets:

```text
GET / HTTP/1.0\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-VERSION".

## HTTP-RESPONSE-VERSION-CONFORMANT

*MUST · RFC 9110 §6.2, RFC 1945 §3.1*

> A server MUST NOT send a version to which it is not conformant.

> Applications sending Full-Request or Full-Response messages, as defined by this specification, must include an HTTP-Version of "HTTP/1.0".

Every status line names HTTP/1.1 or HTTP/1.0, versions the server implements, never one echoed from the request such as HTTP/1.2 or HTTP/2.0.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-VERSION-CONFORMANT".

## HTTP-DATE-ORIGIN

*MUST · RFC 9110 §6.6.1, RFC 9110 §15.3.7, RFC 1945 §10.6*

> An origin server with a clock (as defined in Section 5.6.7) MUST generate a Date header field in all 2xx (Successful), 3xx (Redirection), and 4xx (Client Error) responses, and MAY generate a Date header field in 1xx (Informational) and 5xx (Server Error) responses.

> A server that generates a 206 response MUST generate the following header fields, in addition to those required in the subsections below, if the field would have been sent in a 200 (OK) response to the same request: Date, Cache-Control, ETag, Expires, Content-Location, and Vary.

> However, since the date--as it is believed by the origin--is important for evaluating cached responses, origin servers should always include a Date header.

Every 2xx, 3xx and 4xx response carries a Date field: the server adds one to the responses it writes itself and to an application response without one.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-DATE-ORIGIN".

## HTTP-RESPONSE-DATE-FORMAT

*MUST · RFC 9110 §5.6.7, RFC 1945 §3.3*

> When a sender generates a field that contains one or more timestamps defined as HTTP-date, the sender MUST generate those timestamps in the IMF-fixdate format.

> A sender MUST NOT generate additional whitespace in an HTTP-date beyond that specifically included as SP in the grammar.

> HTTP/1.0 clients and servers that parse the date value should accept all three formats, though they must never generate the third (asctime) format.

> All HTTP/1.0 date/time stamps must be represented in Universal Time (UT), also known as Greenwich Mean Time (GMT), without exception.

A Date field the server generates is an IMF-fixdate: day-name, comma, SP, two-digit day, SP, month name, SP, four-digit year, SP, hh:mm:ss, SP, GMT.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-DATE-FORMAT".

## HTTP-DATE-ACCURATE

*SHOULD · RFC 9110 §6.6.1, RFC 1945 §10.6*

> Date = HTTP-date An example is Date: Tue, 15 Nov 1994 08:12:31 GMT A sender that generates a Date header field SHOULD generate its field value as the best available approximation of the date and time of message generation.

> In theory, the date should represent the moment just before the entity is generated.

A Date field the server generates is within five seconds of the time the harness exchanged the request and response.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-DATE-ACCURATE".

## HTTP-HEAD-NO-CONTENT

*MUST · RFC 9110 §9.3.2, RFC 9112 §6.3, RFC 9110 §9.1, RFC 1945 §8.2, RFC 1945 §7.2, RFC 1945 §9.2, RFC 3875 §4.3.3, RFC 3875 §6.2.1, RFC 3875 §6.2.4, RFC 3875 §6.4*

> The HEAD method is identical to GET except that the server MUST NOT send content in the response.

> Any response to a HEAD request and any response with a 1xx (Informational), 204 (No Content), or 304 (Not Modified) status code is always terminated by the first empty line after the header fields, regardless of the header fields present in the message, and thus cannot contain a message body or trailer section.

> This specification defines a number of standardized methods that are commonly used in HTTP, as outlined by the following table. +=========+============================================+=========+ | Method | Description | Section | | Name | | | +=========+============================================+=========+ | GET | Transfer a current representation of the | 9.3.1 | | | target resource. | | +---------+--------------------------------------------+---------+ | HEAD | Same as GET, but do not transfer the | 9.3.2 | | | response content. | | +---------+--------------------------------------------+---------+ | POST | Perform resource-specific processing on | 9.3.3 | | | the request content. | | +---------+--------------------------------------------+---------+ | PUT | Replace all current representations of the | 9.3.4 | | | target resource with the request content. | | +---------+--------------------------------------------+---------+ | DELETE | Remove all current representations of the | 9.3.5 | | | target resource. | | +---------+--------------------------------------------+---------+ | CONNECT | Establish a tunnel to the server | 9.3.6 | | | identified by the target resource. | | +---------+--------------------------------------------+---------+ | OPTIONS | Describe the communication options for the | 9.3.7 | | | target resource. | | +---------+--------------------------------------------+---------+ | TRACE | Perform a message loop-back test along the | 9.3.8 | | | path to the target resource. | | +---------+--------------------------------------------+---------+ Table 4 All general-purpose servers MUST support the methods GET and HEAD.

> The HEAD method is identical to GET except that the server must not return any Entity-Body in the response.

> All responses to the HEAD request method must not include a body, even though the presence of entity header fields may lead one to believe they do.

> The information returned with the response is dependent on the method used in the request, as follows: GET an entity corresponding to the requested resource is sent in the response; HEAD the response must only contain the header information and no Entity-Body; POST an entity describing or containing the result of the action. 201 Created The request has been fulfilled and resulted in a new resource being created.

> If it does, then the server MUST discard the message-body when reading the response from the script.

> The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.

> The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.

> The message-body SHOULD be sent unmodified to the client, except for HEAD requests or any required transfer-codings, content-codings or charset conversions. response-body = *OCTET

The response to a HEAD request carries no content, even when the application returns a body. Framing messages is the server's job: the Rack specification leaves HEAD to the server, and an application commonly returns the body it would have returned for GET.

A client sends these octets:

```text
HEAD / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-HEAD-NO-CONTENT".

## HTTP-HEAD-CONTENT-LENGTH

*MUST · RFC 9110 §8.6*

> A server MAY send a Content-Length header field in a response to a HEAD request (Section 9.3.2); a server MUST NOT send Content-Length in such a response unless its field value equals the decimal number of octets that would have been sent in the content of a response if the same request had used the GET method.

A Content-Length in the response to a HEAD request equals the length of the body the application returned.

A client sends these octets:

```text
HEAD / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-HEAD-CONTENT-LENGTH".

## HTTP-HEAD-SAME-FIELDS

*SHOULD · RFC 9110 §9.3.2, RFC 9112 §6.1, RFC 1945 §8.2*

> The server SHOULD send the same header fields in response to a HEAD request as it would have sent if the request method had been GET.

> However, a server MAY omit header fields for which a value is determined only while generating the content.

> Transfer-Encoding MAY be sent in a response to a HEAD request or in a 304 (Not Modified) response (Section 15.4.5 of [HTTP]) to a GET request, neither of which includes a message body, to indicate that the origin server would have applied a transfer coding to the message body if the request had been an unconditional GET.

> The metainformation contained in the HTTP headers in response to a HEAD request should be identical to the information sent in response to a GET request.

When a GET and then a HEAD for the same target reach an application that answers both alike, the HEAD response carries the same field names as the GET response, except those determined while generating content (Content-Length, Transfer-Encoding) and Date.

The comparison leaves out Content-Length, Transfer-Encoding and Date, which RFC 9110 lets a HEAD response omit or which change from one response to the next.

A client sends these octets:

```text
GET /page HTTP/1.1\r\nHost: example.com\r\n\r\nHEAD /page HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-HEAD-SAME-FIELDS".

## HTTP-NO-CONTENT-STATUS

*MUST · RFC 9112 §6.3, RFC 9110 §8.6, RFC 9112 §6.1, RFC 1945 §7.2, RFC 1945 §9.3, RFC 3875 §6.2.1, RFC 3875 §6.2.4*

> Any response to a HEAD request and any response with a 1xx (Informational), 204 (No Content), or 304 (Not Modified) status code is always terminated by the first empty line after the header fields, regardless of the header fields present in the message, and thus cannot contain a message body or trailer section.

> A server MUST NOT send a Content-Length header field in any response with a status code of 1xx (Informational) or 204 (No Content).

> A server MUST NOT send a Transfer-Encoding header field in any response with a status code of 1xx (Informational) or 204 (No Content).

> All 1xx (informational), 204 (no content), and 304 (not modified) responses must not include a body.

> Note: When automatically redirecting a POST request after receiving a 302 status code, some existing user agents will erroneously change it into a GET request. 304 Not Modified If the client has performed a conditional GET request and access is allowed, but the document has not been modified since the date and time specified in the If-Modified-Since field, the server must respond with this status code and not send an Entity-Body to the client.

> The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.

> The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.

A 204 or 304 response carries no content, and a 204 response carries no Content-Length or Transfer-Encoding field.

A client sends these octets:

```text
DELETE / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The application answers with status 204 and no content.

The oracle cites "HTTP-NO-CONTENT-STATUS".

## HTTP-NO-1XX-TO-1.0

*MUST · RFC 9110 §15.2, RFC 9110 §10.1.1, RFC 9110 §7.8, RFC 1945 §7.2, RFC 3875 §6.2.1, RFC 3875 §6.2.4, RFC 2119 §5*

> Since HTTP/1.0 did not define any 1xx status codes, a server MUST NOT send a 1xx response to an HTTP/1.0 client.

> A server that receives a 100-continue expectation in an HTTP/1.0 request MUST ignore that expectation.

> A server that receives an Upgrade header field in an HTTP/1.0 request MUST ignore that Upgrade field.

> All 1xx (informational), 204 (no content), and 304 (not modified) responses must not include a body.

> The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.

> The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.

> In the same vein an implementation which does include a particular option MUST be prepared to interoperate with another implementation which does not include the option (except, of course, for the feature the option provides.)

No 1xx response is sent to an HTTP/1.0 request, even one that carries Expect: 100-continue or whose application calls rack.early_hints, and whether the server delivers the request or answers it itself.

A 103 (Early Hints), which a server writes when the application calls `rack.early_hints`, is a 1xx response like any other, so the scenario `rack/early-hints-http10` holds a server that offers early hints to sending none to an HTTP/1.0 client.

A client sends these octets:

```text
POST / HTTP/1.0\r\nExpect: 100-continue\r\nContent-Length: 2\r\n\r\nok
```

The oracle cites "HTTP-NO-1XX-TO-1.0".

## HTTP-NO-CHUNKED-TO-1.0

*MUST · RFC 9112 §6.1, RFC 3875 §6.2.1, RFC 3875 §6.2.4, RFC 2119 §5*

> A server MUST NOT send a response containing Transfer-Encoding unless the corresponding request indicates HTTP/1.1 (or later minor revisions).

> The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.

> The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.

> In the same vein an implementation which does include a particular option MUST be prepared to interoperate with another implementation which does not include the option (except, of course, for the feature the option provides.)

The response to an HTTP/1.0 request carries no Transfer-Encoding field.

A client sends these octets:

```text
GET / HTTP/1.0\r\n\r\n
```

The oracle cites "HTTP-NO-CHUNKED-TO-1.0".

## HTTP-RESPONSE-FIELD-NOT-REPEATED

*MUST · RFC 9110 §5.3, RFC 1945 §4.2, RFC 3875 §6.3.4, RFC 6455 §11.3.2, RFC 6455 §11.3.3, RFC 6455 §11.3.4*

> This means that, aside from the well-known exception noted below, a sender MUST NOT generate multiple field lines with the same name in a message (whether in the headers or trailers) or append a field line when a field line of the same name already exists in the message, unless that field's definition allows multiple field line values to be recombined as a comma-separated list (i.e., at least one alternative of the field's definition allows a comma-separated list, such as an ABNF rule of #(values) defined in Section 5.6.1). | *Note:* In practice, the "Set-Cookie" header field ([COOKIE]) | often appears in a response message across multiple field lines | and does not use the list syntax, violating the above | requirements on multiple field lines with the same field name. | Since it cannot be combined into a single field value, | recipients ought to handle "Set-Cookie" as a special case while | processing fields.

> Multiple HTTP-header fields with the same field-name may be present in a message if and only if the entire field-value for that header field is defined as a comma-separated list [i.e., #(values)].

> It SHOULD resolve any conflicts between header fields returned by the script and header fields that it would otherwise send itself.

> However, the |Sec-WebSocket-Extensions| header field MUST NOT appear more than once in an HTTP response.

> The |Sec-WebSocket-Accept| header MUST NOT appear more than once in an HTTP response.

> However, the |Sec-WebSocket-Protocol| header field MUST NOT appear more than once in an HTTP response.

No response carries more than one field line for a field whose value is not a list, such as Content-Length, Content-Type, Date, Location, Server, ETag, Last-Modified or the Sec-WebSocket fields RFC 6455 names; Set-Cookie is the exception.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-FIELD-NOT-REPEATED".

## HTTP-RESPONSE-NO-CONTENT-LENGTH-WITH-TE

*MUST · RFC 9112 §6.2*

> A sender MUST NOT send a Content-Length header field in any message that contains a Transfer-Encoding header field. | *Note:* HTTP's use of Content-Length for message framing | differs significantly from the same field's use in MIME, where | it is an optional field used only within the "message/external-| body" media-type.

No response carries both Content-Length and Transfer-Encoding.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-NO-CONTENT-LENGTH-WITH-TE".

## HTTP-RESPONSE-CHUNKED-ONCE

*MUST · RFC 9112 §6.1*

> A sender MUST NOT apply the chunked transfer coding more than once to a message body (i.e., chunking an already chunked message is not allowed).

The Transfer-Encoding of a response names chunked at most once.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-CHUNKED-ONCE".

## HTTP-RESPONSE-TRANSFER-CODING-FINAL

*MUST · RFC 9112 §6.1*

> If any transfer coding other than chunked is applied to a response's content, the sender MUST either apply chunked as the final transfer coding or terminate the message by closing the connection.

A response whose Transfer-Encoding names a coding other than chunked either names chunked last or is ended by the server closing the connection.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-TRANSFER-CODING-FINAL".

## HTTP-RESPONSE-LENGTH-DELIMITED

*SHOULD · RFC 9112 §6.3*

> Since there is no way to distinguish a successfully completed, close-delimited response message from a partially received message interrupted by network failure, a server SHOULD generate encoding or length-delimited messages whenever possible.

A response with content to an HTTP/1.1 request is delimited by Content-Length or the chunked coding, not only by closing the connection.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-LENGTH-DELIMITED".

## HTTP-RESPONSE-CONTENT-LENGTH-KNOWN

*SHOULD · RFC 9110 §8.6, RFC 1945 §10.4*

> Aside from the cases defined above, in the absence of Transfer-Encoding, an origin server SHOULD send a Content-Length header field when the content size is known prior to sending the complete header section.

> Content-Length = "Content-Length" ":" 1*DIGIT An example is Content-Length: 3495 Applications should use this field to indicate the size of the Entity-Body to be transferred, regardless of the media type of the entity.

> In HTTP, it should be used whenever the entity's length can be determined prior to being transferred.

When the application returns an Array body without content-length or transfer-encoding, the response that has content carries Content-Length: its size is known before the head is sent.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-CONTENT-LENGTH-KNOWN".

## HTTP-1.0-RESPONSE-EMPTY-CONTENT-LENGTH

*MUST · RFC 1945 §7.2*

> All other responses must include an entity body or a Content-Length header field defined with a value of zero (0).

A response to an HTTP/1.0 request that may carry content (not to HEAD, not 1xx, 204 or 304) and carries none has Content-Length: 0.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-1.0-RESPONSE-EMPTY-CONTENT-LENGTH".

## HTTP-ERROR-RESPONSE-EXPLANATION

*SHOULD · RFC 9110 §15.5, RFC 9110 §15.6, RFC 9110 §15.6.6, RFC 1945 §9.4, RFC 1945 §9.5, RFC 6585 §4*

> Except when responding to a HEAD request, the server SHOULD send a representation containing an explanation of the error situation, and whether it is a temporary or permanent condition.

> Except when responding to a HEAD request, the server SHOULD send a representation containing an explanation of the error situation, and whether it is a temporary or permanent condition.

> The server SHOULD generate a representation for the 505 response that describes why that version is not supported and what other protocols are supported by that server.

> Except when responding to a HEAD request, the server should include an entity containing an explanation of the error situation, and whether it is a temporary or permanent condition.

> Except when responding to a HEAD request, the server should include an entity containing an explanation of the error situation, and whether it is a temporary or permanent condition.

> The response representations SHOULD include details explaining the condition, and MAY include a Retry-After header indicating how long to wait before making a new request.

A 4xx or 5xx response the server writes itself, except to HEAD, carries content explaining the error.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-ERROR-RESPONSE-EXPLANATION".

## HTTP-RESPONSE-CONTENT-TYPE

*SHOULD · RFC 9110 §8.3, RFC 1945 §7.2.1*

> An example of the field is Content-Type: text/html; charset=ISO-8859-4 A sender that generates a message containing content SHOULD generate a Content-Type header field in that message unless the intended media type of the enclosed representation is unknown to the sender.

> Any HTTP/1.0 message containing an entity body should include a Content-Type header field defining the media type of that body.

A response the server writes itself with content carries a Content-Type field.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-CONTENT-TYPE".

## HTTP-RESPONSE-LIST-NO-EMPTY-ELEMENT

*MUST · RFC 9110 §5.6.1.1, RFC 1945 §2.1*

> In any production that uses the list construct, a sender MUST NOT generate empty list elements.

> Therefore, where at least one element is required, at least one non-null element must be present.

A list-valued field the server generates (Connection, Transfer-Encoding, Upgrade, Allow, Vary) has no empty element.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-LIST-NO-EMPTY-ELEMENT".

## HTTP-RESPONSE-COMMON-FORM

*SHOULD · RFC 9110 §5.6.3, RFC 9110 §5.6.4, RFC 1945 §2.1, RFC 6265 §4.1.1*

> For protocol elements where optional whitespace is preferred to improve readability, a sender SHOULD generate the optional whitespace as a single SP; otherwise, a sender SHOULD NOT generate optional whitespace except as needed to overwrite invalid or unwanted protocol elements during in-place message filtering.

> A sender SHOULD generate RWS as a single SP.

> A sender SHOULD NOT generate a quoted-pair in a comment except where necessary to quote parentheses ["(" and ")"] and backslash octets occurring within that comment.

> However, applications should attempt to follow "common form" when generating HTTP constructs, since there exist some implementations that fail to accept anything beyond the common forms.

> Servers SHOULD NOT send Set-Cookie headers that fail to conform to the following grammar: set-cookie-header = "Set-Cookie:" SP set-cookie-string set-cookie-string = cookie-pair *( ";" SP cookie-av ) cookie-pair = cookie-name "=" cookie-value cookie-name = token cookie-value = *cookie-octet / ( DQUOTE *cookie-octet DQUOTE ) cookie-octet = %x21 / %x23-2B / %x2D-3A / %x3C-5B / %x5D-7E ; US-ASCII characters excluding CTLs, ; whitespace DQUOTE, comma, semicolon, ; and backslash token = <token, defined in [RFC2616], Section 2.2> cookie-av = expires-av / max-age-av / domain-av / path-av / secure-av / httponly-av / extension-av expires-av = "Expires=" sane-cookie-date sane-cookie-date = <rfc1123-date, defined in [RFC2616], Section 3.3.1> max-age-av = "Max-Age=" non-zero-digit *DIGIT ; In practice, both expires-av and max-age-av ; are limited to dates representable by the ; user agent. non-zero-digit = %x31-39 ; digits 1 through 9 domain-av = "Domain=" domain-value domain-value = <subdomain> ; defined in [RFC1034], Section 3.5, as ; enhanced by [RFC1123], Section 2.1 path-av = "Path=" path-value path-value = <any CHAR except CTLs or ";"> secure-av = "Secure" httponly-av = "HttpOnly" extension-av = <any CHAR except CTLs or ";"> Note that some of the grammatical terms above reference documents that use different grammatical notations than this document (which uses ABNF from [RFC5234]).

A field line the server generates, and every Set-Cookie line, is name, colon, one SP and the value with no whitespace after it; a quoted-string the server generates uses a quoted-pair only for DQUOTE and backslash.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-COMMON-FORM".

## HTTP-RESPONSE-HOP-FIELD-LISTED

*MUST · RFC 9110 §7.6.1, RFC 9110 §7.8*

> When a field aside from Connection is used to supply control information for or about the current connection, the sender MUST list the corresponding field name within the Connection header field.

> The following is an example response to the above hypothetical request: HTTP/1.1 101 Switching Protocols Connection: upgrade Upgrade: websocket [... data stream switches to websocket with an appropriate response (as defined by new protocol) to the "GET /hello" request ...] A sender of Upgrade MUST also send an "Upgrade" connection option in the Connection header field (Section 7.6.1) to inform intermediaries not to forward this field.

A response with a Keep-Alive, Upgrade or Proxy-Connection field lists that field's name in its Connection field.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-HOP-FIELD-LISTED".

## HTTP-RESPONSE-CONNECTION-OPTION-HOP-ONLY

*MUST · RFC 9110 §7.6.1*

> This includes but is not limited to: * Proxy-Connection (Appendix C.2.2 of [HTTP/1.1]) * Keep-Alive (Section 19.7.1 of [RFC2068]) * TE (Section 10.1.4) * Transfer-Encoding (Section 6.1 of [HTTP/1.1]) * Upgrade (Section 7.8) A sender MUST NOT send a connection option corresponding to a field that is intended for all recipients of the content.

The Connection field of a response names no field meant for every recipient of the content, such as Content-Type, Content-Length, Date, Cache-Control or Set-Cookie.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-CONNECTION-OPTION-HOP-ONLY".

## HTTP-RESPONSE-405-ALLOW

*MUST · RFC 9110 §10.2.1, RFC 9110 §15.5.6*

> An origin server MUST generate an Allow header field in a 405 (Method Not Allowed) response and MAY do so in any other response.

> The origin server MUST generate an Allow header field in a 405 response containing a list of the target resource's currently supported methods.

A 405 response the server writes itself carries an Allow field.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-405-ALLOW".

## HTTP-RESPONSE-401-CHALLENGE

*MUST · RFC 9110 §11.6.1, RFC 9110 §15.5.2, RFC 1945 §9.4, RFC 1945 §10.16, RFC 1945 §11*

> WWW-Authenticate = #challenge A server generating a 401 (Unauthorized) response MUST send a WWW-Authenticate header field containing at least one challenge.

> The server generating a 401 response MUST send a WWW-Authenticate header field (Section 11.6.1) containing at least one challenge applicable to the target resource.

> The response must include a WWW-Authenticate header field (Section 10.16) containing a challenge applicable to the requested resource.

> The WWW-Authenticate response-header field must be included in 401 (unauthorized) response messages.

> This response must include a WWW-Authenticate header field containing at least one challenge applicable to the requested resource. challenge = auth-scheme 1*SP realm *( "," auth-param ) realm = "realm" "=" realm-value realm-value = quoted-string The realm attribute (case-insensitive) is required for all authentication schemes which issue a challenge.

A 401 response the server writes itself carries a WWW-Authenticate field.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-401-CHALLENGE".

## HTTP-RESPONSE-511-NOT-GENERATED

*SHOULD · RFC 6585 §6*

> The 511 status SHOULD NOT be generated by origin servers; it is intended for use by intercepting proxies that are interposed as a means of controlling access to the network.

The server, an origin server, writes no 511 response of its own.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-511-NOT-GENERATED".

## HTTP-RESPONSE-431-FIELD-NAMED

*SHOULD · RFC 6585 §5*

> In the latter case, the response representation SHOULD specify which header field was too large.

A 431 response the server writes when exactly one field line is longer than 8000 octets names that field in its content.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-431-FIELD-NAMED".

## HTTP-RESPONSE-ROLE-ELEMENTS

*MUST · RFC 9110 §2.2, RFC 9110 §10.2.4*

> Within a given message, a sender MUST NOT generate protocol elements or syntax alternatives that are only allowed to be generated by participants in other roles (i.e., a role that the sender does not have for that message).

> An origin server MAY generate a Server header field in its responses.

The server adds no field that only a client, an intermediary or a cache generates (Host, Expect, TE, Authorization, Cookie, Range, the If- fields, Via, Forwarded and the like) to a response.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-ROLE-ELEMENTS".

## HTTP-RESPONSE-TRAILER-FIELDS

*MUST · RFC 9110 §6.5.1*

> A sender MUST NOT generate a trailer field unless the sender knows the corresponding header field name's definition permits the field to be sent in trailers.

The trailer section of a chunked response carries no field used for framing, routing, authentication, response control or content format, such as Content-Length, Transfer-Encoding, Host, Content-Type, Set-Cookie or Date.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-TRAILER-FIELDS".

## HTTP-RESPONSE-TRAILER-DECLARED

*SHOULD · RFC 9110 §6.6.2*

> A sender that intends to generate one or more trailer fields in a message SHOULD generate a Trailer header field in the header section of that message to indicate which fields might be present in the trailers.

A chunked response that ends with trailer fields names each of them in a Trailer field of its header section.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-TRAILER-DECLARED".

## HTTP-RESPONSE-304-NO-ADDED-METADATA

*SHOULD · RFC 1945 §9.3*

> Header fields contained in the response should only include information which is relevant to cache managers or which may have changed independently of the entity's Last-Modified date.

The server adds no representation metadata (Content-Type, Content-Encoding, Content-Language, Last-Modified) to a 304 response the application returned.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-RESPONSE-304-NO-ADDED-METADATA".

## HTTP-RESPONSE-CONTENT-LENGTH-304

*MUST · RFC 9110 §8.6*

> A server MAY send a Content-Length header field in a 304 (Not Modified) response to a conditional GET request (Section 15.4.5); a server MUST NOT send Content-Length in such a response unless its field value equals the decimal number of octets that would have been sent in the content of a 200 (OK) response to the same request.

A 304 response carries no Content-Length, or one equal to the length of the body the application returned, which is the content a 200 would have carried.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\nGET / HTTP/1.1\r\nHost: example.com\r\nIf-None-Match: *\r\n\r\n
```

The application answers with status 200 and then with status 304.

The oracle cites "HTTP-RESPONSE-CONTENT-LENGTH-304".

## HTTP-RESPONSE-304-FIELDS

*MUST · RFC 9110 §15.4.5*

> The server generating a 304 response MUST generate any of the following header fields that would have been sent in a 200 (OK) response to the same request: * Content-Location, Date, ETag, and Vary * Cache-Control and Expires (see [CACHING]) Since the goal of a 304 response is to minimize information transfer when the recipient already has one or more cached representations, a sender SHOULD NOT generate representation metadata other than the above listed fields unless said metadata exists for the purpose of guiding cache updates (e.g., Last-Modified might be useful if the response does not have an ETag field).

A 304 response carries every Content-Location, Date, ETag, Vary, Cache-Control and Expires field the application returned, with the application's value.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The application answers with status 304 and no content.

The oracle cites "HTTP-RESPONSE-304-FIELDS".
