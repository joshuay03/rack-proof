# HTTP requirements

Requirements taken from the HTTP RFCs. Each section quotes the passages the requirement rests on, says in plain words what Rack Proof enforces, names the Lean declarations that formalize it, and shows an input for which the oracle cites it.

Every example on this page is run as a test. A quotation fails the test unless it is the one the Lean
registry holds and it occurs word for word in the cited section of the pinned text in `sources/`.

## HTTP-FIELD-WS-BEFORE-COLON

Requirement "HTTP-FIELD-WS-BEFORE-COLON".

It is a "http" requirement at the "must" level.

"RFC 9112" section "5.1" says:

```text
A server MUST reject, with a response status code of 400 (Bad Request), any received request message that contains whitespace between a header field name and colon.
```

Rack Proof enforces:

```text
A request with whitespace between a field name and its colon is not delivered to the application, and the response status is 400.
```

It is formalized by the Lean definition "RackProof.HTTP.parseFieldLine".

It is formalized by the Lean theorem "RackProof.HTTP.parseFieldLine_some".

It is formalized by the Lean definition "RackProof.Rack.lenientFields".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\nX-Spaced : value\r\n\r\n
```

The oracle cites it.

The strict grammar has the colon directly after the name, and `parseFieldLine_some` proves the parser accepts nothing else. The lenient parser refuses the same line, so no alternative delivers it.

## HTTP-HOST-MISSING

Requirement "HTTP-HOST-MISSING".

It is a "http" requirement at the "must" level.

"RFC 9112" section "3.2" says:

```text
A server MUST respond with a 400 (Bad Request) status code to any HTTP/1.1 request message that lacks a Host header field and to any request message that contains more than one Host header field line or a Host header field with an invalid field value.
```

Rack Proof enforces:

```text
An HTTP/1.1 request without a Host field is not delivered to the application, and the response status is 400.
```

It is formalized by the Lean definition "RackProof.Rack.decide".

A client sends these octets:

```text
GET / HTTP/1.1\r\nAccept: */*\r\n\r\n
```

The oracle cites it.

## HTTP-HOST-DUPLICATE

Requirement "HTTP-HOST-DUPLICATE".

It is a "http" requirement at the "must" level.

"RFC 9112" section "3.2" says:

```text
A server MUST respond with a 400 (Bad Request) status code to any HTTP/1.1 request message that lacks a Host header field and to any request message that contains more than one Host header field line or a Host header field with an invalid field value.
```

Rack Proof enforces:

```text
A request with more than one Host field line is not delivered to the application, and the response status is 400.
```

It is formalized by the Lean definition "RackProof.Rack.decide".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\nHost: example.org\r\n\r\n
```

The oracle cites it.

## HTTP-CONTENT-LENGTH-INVALID

Requirement "HTTP-CONTENT-LENGTH-INVALID".

It is a "http" requirement at the "must" level.

"RFC 9112" section "6.3" says:

```text
If a message is received without Transfer-Encoding and with an invalid Content-Length header field, then the message framing is invalid and the recipient MUST treat it as an unrecoverable error, unless the field value can be successfully parsed as a comma-separated list (Section 5.6.1 of [HTTP]), all values in the list are valid, and all values in the list are the same (in which case, the message is processed with that single value used as the Content-Length field value).
```

"RFC 9112" section "6.3" says:

```text
If the unrecoverable error is in a request message, the server MUST respond with a 400 (Bad Request) status code and then close the connection.
```

Rack Proof enforces:

```text
A request whose Content-Length is not a decimal number, or whose Content-Length values disagree, is not delivered to the application, and the response status is 400.
```

It is formalized by the Lean definition "RackProof.Rack.frame".

It is formalized by the Lean definition "RackProof.Rack.decimal?".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: abc\r\n\r\n
```

The oracle cites it.

## HTTP-LINE-TERMINATOR

Requirement "HTTP-LINE-TERMINATOR".

It is a "http" requirement at the "must" level.

"RFC 9112" section "2.2" says:

```text
Although the line terminator for the start-line and fields is the sequence CRLF, a recipient MAY recognize a single LF as a line terminator and ignore any preceding CR.
```

"RFC 9112" section "2.2" says:

```text
A recipient of such a bare CR MUST consider that element to be invalid or replace each bare CR with SP before processing the element or forwarding the message.
```

"RFC 9110" section "5.5" says:

```text
Field values containing CR, LF, or NUL characters are invalid and dangerous, due to the varying ways that implementations might parse and interpret those characters; a recipient of CR, LF, or NUL within a field value MUST either reject the message or replace each of those characters with SP before further processing or forwarding of that message.
```

Rack Proof enforces:

```text
A CR without LF is rejected or read as SP. An LF without CR is rejected, read as a line terminator, or read as SP. Neither is ever delivered as part of a value.
```

It is formalized by the Lean definition "RackProof.HTTP.scan".

It is formalized by the Lean theorem "RackProof.HTTP.scan_sound".

It is formalized by the Lean definition "RackProof.Rack.lenientScan".

It is formalized by the Lean definition "RackProof.Rack.lenientOutcome".

A client sends these octets:

```text
GET / HTTP/1.1\nHost: example.com\n\n
```

The oracle cites it.

The strict scanner recognizes CRLF only (`scan_sound`). For anything else the oracle offers the alternatives the passages allow.

## HTTP-LEADING-EMPTY-LINE

Requirement "HTTP-LEADING-EMPTY-LINE".

It is a "http" requirement at the "should" level.

"RFC 9112" section "2.2" says:

```text
In the interest of robustness, a server that is expecting to receive and parse a request-line SHOULD ignore at least one empty line (CRLF) received prior to the request-line.
```

Rack Proof enforces:

```text
Empty lines before the request line are ignored, or the request is rejected.
```

It is formalized by the Lean definition "RackProof.Rack.lenientScan".

A client sends these octets:

```text
\r\nGET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## HTTP-REQUEST-LINE-WHITESPACE

Requirement "HTTP-REQUEST-LINE-WHITESPACE".

It is a "http" requirement at the "should" level.

"RFC 9112" section "3" says:

```text
Although the request-line grammar rule requires that each of the component elements be separated by a single SP octet, recipients MAY instead parse on whitespace-delimited word boundaries and, aside from the CRLF terminator, treat any form of whitespace as the SP separator while ignoring preceding or trailing whitespace; such whitespace includes one or more of the following octets: SP, HTAB, VT (%x0B), FF (%x0C), or bare CR.
```

"RFC 9112" section "3.2" says:

```text
Recipients of an invalid request-line SHOULD respond with either a 400 (Bad Request) error or a 301 (Moved Permanently) redirect with the request-target properly encoded.
```

Rack Proof enforces:

```text
A request line whose three components are separated or surrounded by other whitespace is rejected, or parsed on whitespace-delimited word boundaries.
```

It is formalized by the Lean definition "RackProof.Rack.lenientRequestLine".

A client sends these octets:

```text
GET  /  HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## HTTP-WHITESPACE-BEFORE-FIELDS

Requirement "HTTP-WHITESPACE-BEFORE-FIELDS".

It is a "http" requirement at the "must" level.

"RFC 9112" section "2.2" says:

```text
A recipient that receives whitespace between the start-line and the first header field MUST either reject the message as invalid or consume each whitespace-preceded line without further processing of it (i.e., ignore the entire line, along with any subsequent lines preceded by whitespace, until a properly formed header field is received or the header section is terminated).
```

Rack Proof enforces:

```text
Lines that start with whitespace between the request line and the first field are dropped, or the request is rejected.
```

It is formalized by the Lean definition "RackProof.Rack.lenientFields".

A client sends these octets:

```text
GET / HTTP/1.1\r\n not a field\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## HTTP-OBS-FOLD

Requirement "HTTP-OBS-FOLD".

It is a "http" requirement at the "must" level.

"RFC 9112" section "5.2" says:

```text
A server that receives an obs-fold in a request message that is not within a "message/http" container MUST either reject the message by sending a 400 (Bad Request), preferably with a representation explaining that obsolete line folding is unacceptable, or replace each received obs-fold with one or more SP octets prior to interpreting the field value or forwarding the message downstream.
```

"RFC 3875" section "4.1.18" says:

```text
Similarly, a header field that spans multiple lines MUST be merged onto a single line.
```

Rack Proof enforces:

```text
A folded field line is rejected with status 400, or delivered with each fold replaced by one or more SP.
```

It is formalized by the Lean definition "RackProof.Rack.lenientFields".

It is formalized by the Lean definition "RackProof.Rack.foldedField".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\nX-Folded: one\r\n two\r\n\r\n
```

The oracle cites it.

## HTTP-FIELD-VALUE-NUL

Requirement "HTTP-FIELD-VALUE-NUL".

It is a "http" requirement at the "must" level.

"RFC 9110" section "5.5" says:

```text
Field values containing CR, LF, or NUL characters are invalid and dangerous, due to the varying ways that implementations might parse and interpret those characters; a recipient of CR, LF, or NUL within a field value MUST either reject the message or replace each of those characters with SP before further processing or forwarding of that message.
```

Rack Proof enforces:

```text
A request with a NUL octet in a field value is rejected, or delivered with each NUL replaced by SP.
```

It is formalized by the Lean definition "RackProof.Rack.cleanValue".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\nX-Nul: a\x00b\r\n\r\n
```

The oracle cites it.

## HTTP-FIELD-VALUE-CONTROL

Requirement "HTTP-FIELD-VALUE-CONTROL".

It is a "http" requirement at the "should" level.

"RFC 9110" section "5.5" says:

```text
Field values containing other CTL characters are also invalid; however, recipients MAY retain such characters for the sake of robustness when they appear within a safe context (e.g., an application-specific quoted string that will not be processed by any downstream HTTP parser).
```

Rack Proof enforces:

```text
A request with another control octet in a field value is rejected, or delivered with the octet retained.
```

It is formalized by the Lean definition "RackProof.Rack.cleanValue".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\nX-Ctl: a\x01b\r\n\r\n
```

The oracle cites it.

## HTTP-REQUEST-TARGET-INVALID

Requirement "HTTP-REQUEST-TARGET-INVALID".

It is a "http" requirement at the "should" level.

"RFC 9112" section "3.2" says:

```text
Recipients of an invalid request-line SHOULD respond with either a 400 (Bad Request) error or a 301 (Moved Permanently) redirect with the request-target properly encoded.
```

Rack Proof enforces:

```text
A request whose request-target matches none of the four forms, or a form not valid for its method, is answered with 400 and not delivered to the application.
```

It is formalized by the Lean definition "RackProof.Rack.classifyTarget".

It is formalized by the Lean definition "RackProof.Rack.decide".

A client sends these octets:

```text
GET /page#fragment HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## HTTP-TARGET-ABSOLUTE-FORM

Requirement "HTTP-TARGET-ABSOLUTE-FORM".

It is a "http" requirement at the "must" level.

"RFC 9112" section "3.2.2" says:

```text
A server MUST accept the absolute-form in requests even though most HTTP/1.1 clients will only send the absolute-form to a proxy.
```

"RFC 9112" section "3.2.2" says:

```text
When an origin server receives a request with an absolute-form of request-target, the origin server MUST ignore the received Host header field (if any) and instead use the host information of the request-target.
```

Rack Proof enforces:

```text
A request with an http or https URI as its request-target is delivered to the application.
```

It is formalized by the Lean definition "RackProof.Rack.classifyTarget".

It is formalized by the Lean definition "RackProof.Rack.targetParts".

A client sends these octets:

```text
GET http://example.org/a?b HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

The authority of the target is a permitted value of HTTP_HOST besides the Host field's own value.

## HTTP-VERSION-MAJOR

Requirement "HTTP-VERSION-MAJOR".

It is a "http" requirement at the "should" level.

"RFC 9110" section "15.6.6" says:

```text
The 505 (HTTP Version Not Supported) status code indicates that the server does not support, or refuses to support, the major version of HTTP that was used in the request message.
```

"RFC 9110" section "6.2" says:

```text
A server can send a 505 (HTTP Version Not Supported) response if it wishes, for any reason, to refuse service of the client's major protocol version.
```

Rack Proof enforces:

```text
A request in HTTP/1 syntax that names a major version other than 1 is answered with an error and not delivered to the application.
```

It is formalized by the Lean definition "RackProof.Rack.decide".

A client sends these octets:

```text
GET / HTTP/2.0\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## HTTP-VERSION-MINOR

Requirement "HTTP-VERSION-MINOR".

It is a "http" requirement at the "should" level.

"RFC 9110" section "6.2" says:

```text
A recipient that receives a message with a major version number that it implements and a minor version number higher than what it implements SHOULD process the message as if it were in the highest minor version within that major version to which the recipient is conformant.
```

Rack Proof enforces:

```text
A request naming HTTP/1.2 or higher is processed as HTTP/1.1, or refused.
```

It is formalized by the Lean definition "RackProof.Rack.decide".

A client sends these octets:

```text
GET / HTTP/1.2\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## HTTP-EXPECT-UNKNOWN

Requirement "HTTP-EXPECT-UNKNOWN".

It is a "http" requirement at the "should" level.

"RFC 9110" section "10.1.1" says:

```text
A server that receives an Expect field value containing a member other than 100-continue MAY respond with a 417 (Expectation Failed) status code to indicate that the unexpected expectation cannot be met.
```

Rack Proof enforces:

```text
A request with an expectation other than 100-continue is delivered, or answered with an error.
```

It is formalized by the Lean definition "RackProof.Rack.decide".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\nExpect: something-else\r\n\r\n
```

The oracle cites it.

## HTTP-CONTENT-LENGTH-REPEATED

Requirement "HTTP-CONTENT-LENGTH-REPEATED".

It is a "http" requirement at the "must" level.

"RFC 9110" section "8.6" says:

```text
a recipient of a Content-Length header field value consisting of the same decimal value repeated as a comma-separated list (e.g, "Content-Length: 42, 42") MAY either reject the message as invalid or replace that invalid field value with a single instance of the decimal value, since this likely indicates that a duplicate was generated or combined by an upstream message processor.
```

Rack Proof enforces:

```text
A request whose Content-Length repeats one decimal value is rejected with status 400, or delivered with CONTENT_LENGTH holding that value once.
```

It is formalized by the Lean definition "RackProof.Rack.frame".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 5, 5\r\n\r\nhello
```

The oracle cites it.

## HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH

Requirement "HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH".

It is a "http" requirement at the "must" level.

"RFC 9112" section "6.3" says:

```text
If a message is received with both a Transfer-Encoding and a Content-Length header field, the Transfer-Encoding overrides the Content-Length.
```

"RFC 9112" section "6.1" says:

```text
A server MAY reject a request that contains both Content-Length and Transfer-Encoding or process such a request in accordance with the Transfer-Encoding alone.
```

Rack Proof enforces:

```text
A request with both Transfer-Encoding and Content-Length is rejected, or its body is framed by the Transfer-Encoding alone. It is never framed by the Content-Length.
```

It is formalized by the Lean definition "RackProof.Rack.frame".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 3\r\nTransfer-Encoding: chunked\r\n\r\n5\r\nhello\r\n0\r\n\r\n
```

The oracle cites it.

## HTTP-TRANSFER-ENCODING-IN-1.0

Requirement "HTTP-TRANSFER-ENCODING-IN-1.0".

It is a "http" requirement at the "must" level.

"RFC 9112" section "6.1" says:

```text
A server or client that receives an HTTP/1.0 message containing a Transfer-Encoding header field MUST treat the message as if the framing is faulty, even if a Content-Length is present, and close the connection after processing the message.
```

Rack Proof enforces:

```text
An HTTP/1.0 request with Transfer-Encoding is rejected, or processed with its body framed by the Transfer-Encoding.
```

It is formalized by the Lean definition "RackProof.Rack.frame".

A client sends these octets:

```text
POST / HTTP/1.0\r\nTransfer-Encoding: chunked\r\n\r\n1\r\nx\r\n0\r\n\r\n
```

The oracle cites it.

## HTTP-TRANSFER-ENCODING-NOT-CHUNKED

Requirement "HTTP-TRANSFER-ENCODING-NOT-CHUNKED".

It is a "http" requirement at the "must" level.

"RFC 9112" section "6.3" says:

```text
If a Transfer-Encoding header field is present in a request and the chunked transfer coding is not the final encoding, the message body length cannot be determined reliably; the server MUST respond with the 400 (Bad Request) status code and then close the connection.
```

"RFC 9112" section "6.1" says:

```text
A server that receives a request message with a transfer coding it does not understand SHOULD respond with 501 (Not Implemented).
```

Rack Proof enforces:

```text
A request whose final transfer coding is not chunked is not delivered to the application. The oracle accepts any error response, because section 6.1 asks for 501 where section 6.3 asks for 400.
```

It is formalized by the Lean definition "RackProof.Rack.frame".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: gzip\r\n\r\n
```

The oracle cites it.

## HTTP-TRANSFER-CODING-UNKNOWN

Requirement "HTTP-TRANSFER-CODING-UNKNOWN".

It is a "http" requirement at the "should" level.

"RFC 9112" section "6.1" says:

```text
A server that receives a request message with a transfer coding it does not understand SHOULD respond with 501 (Not Implemented).
```

Rack Proof enforces:

```text
A request with a transfer coding before chunked is answered with an error and not delivered to the application.
```

It is formalized by the Lean definition "RackProof.Rack.frame".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: gzip, chunked\r\n\r\n0\r\n\r\n
```

The oracle cites it.
