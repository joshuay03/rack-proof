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

"RFC 1945" section "2.2" says:

```text
CRLF = CR LF HTTP/1.0 headers may be folded onto multiple lines if each continuation line begins with a space or horizontal tab.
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

"RFC 9112" section "3.2" says:

```text
A recipient SHOULD NOT attempt to autocorrect and then process the request without a redirect, since the invalid request-line might be deliberately crafted to bypass security filters along the request chain.
```

Rack Proof enforces:

```text
A request whose request-target is invalid is answered with 400 or a 301 redirect, and is not autocorrected and processed.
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

It is a "http" requirement at the "must" level.

"RFC 9110" section "10.1.1" says:

```text
A server that receives an Expect field value containing a member other than 100-continue MAY respond with a 417 (Expectation Failed) status code to indicate that the unexpected expectation cannot be met.
```

Rack Proof enforces:

```text
A request with an expectation other than 100-continue is delivered, or refused with 417.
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

"RFC 1945" section "7.2.2" says:

```text
If a request contains an entity body and Content-Length is not specified, and the server does not recognize or cannot calculate the length from other fields, then the server should send a 400 (bad request) response.
```

"RFC 1945" section "8.3" says:

```text
An HTTP/1.0 server should respond with a 400 (bad request) message if it cannot determine the length of the request message's content.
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

"RFC 3875" section "4.2" says:

```text
If this is not possible (for example, because of large buffering requirements), the server SHOULD reject the client request.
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

## HTTP-BODY-INCOMPLETE

Requirement "HTTP-BODY-INCOMPLETE".

It is a "http" requirement at the "must" level.

"RFC 9112" section "6.3" says:

```text
If the sender closes the connection or the recipient times out before the indicated number of octets are received, the recipient MUST consider the message to be incomplete and close the connection.
```

"RFC 9112" section "8" says:

```text
A server that receives an incomplete request message, usually due to a canceled request or a triggered timeout exception, MAY send an error response prior to closing the connection.
```

"RFC 1945" section "1.3" says:

```text
Both clients and servers should be aware that either party may close the connection prematurely, due to user action, automated time-out, or program failure, and should handle such closing in a predictable fashion.
```

Rack Proof enforces:

```text
While fewer octets of a body have arrived than its framing announces, the application does not complete reading the body, and no successful response is sent. The server may answer with an error status, or wait, or close.
```

It is formalized by the Lean definition "RackProof.Rack.frame".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 10\r\n\r\nhello
```

The oracle cites it.

The application's record is written only after it has read the body in full, so a server that hands it a truncated body as if complete is caught; one that waits, answers with an error, or closes is not.

## HTTP-CHUNKED-MALFORMED

Requirement "HTTP-CHUNKED-MALFORMED".

It is a "http" requirement at the "must" level.

"RFC 9112" section "7.1" says:

```text
A recipient MUST be able to parse and decode the chunked transfer coding.
```

"RFC 9112" section "2.2" says:

```text
When a server listening only for HTTP request messages, or processing what appears from the start-line to be an HTTP request message, receives a sequence of octets that does not match the HTTP-message grammar aside from the robustness exceptions listed above, the server SHOULD respond with a 400 (Bad Request) response and close the connection.
```

Rack Proof enforces:

```text
A chunked body that does not match the chunked grammar of RFC 9112 section 7.1 is never read by the application as complete. The response, if any, is an error status, and nothing after it on the connection is delivered.
```

It is formalized by the Lean definition "RackProof.HTTP.decodeChunked".

It is formalized by the Lean definition "RackProof.HTTP.chunkSizeLine".

It is formalized by the Lean definition "RackProof.HTTP.chunkExt".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: chunked\r\n\r\n5 \r\nhello\r\n0\r\n\r\n
```

The oracle cites it.

## HTTP-CHUNK-SIZE-OVERFLOW

Requirement "HTTP-CHUNK-SIZE-OVERFLOW".

It is a "http" requirement at the "must" level.

"RFC 9112" section "7.1" says:

```text
Therefore, recipients MUST anticipate potentially large hexadecimal numerals and prevent parsing errors due to integer conversion overflows or precision loss due to integer representation.
```

"RFC 9110" section "2.3" says:

```text
At a minimum, a recipient MUST be able to parse and process protocol element lengths that are at least as long as the values that it generates for those same protocol elements in other messages.
```

Rack Proof enforces:

```text
A chunk size larger than the octets that follow is never read as a smaller number: the body is incomplete, and the application does not complete reading it. The server may refuse it with an error status.
```

It is formalized by the Lean definition "RackProof.HTTP.decodeChunked".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: chunked\r\n\r\n100000005\r\nhello\r\n0\r\n\r\n
```

The oracle cites it.

Chunk sizes are natural numbers in the specification, so 2^32 + 5 stays 2^32 + 5 and the body is incomplete. A server that reads it modulo 2^32 delivers "hello" and is caught.

## HTTP-CHUNK-EXT-IGNORED

Requirement "HTTP-CHUNK-EXT-IGNORED".

It is a "http" requirement at the "must" level.

"RFC 9112" section "7.1.1" says:

```text
A recipient MUST ignore unrecognized chunk extensions.
```

"RFC 9110" section "5.6.3" says:

```text
A recipient MUST parse for such bad whitespace and remove it before interpreting the protocol element.
```

"RFC 9110" section "5.6.4" says:

```text
Recipients that process the value of a quoted-string MUST handle a quoted-pair as if it were replaced by the octet following the backslash. quoted-pair = "\" ( HTAB / SP / VCHAR / obs-text ) A sender SHOULD NOT generate a quoted-pair in a quoted-string except where necessary to quote DQUOTE and backslash octets occurring within that string.
```

Rack Proof enforces:

```text
Chunk extensions do not change the body the application reads, and a request is not refused for carrying them (unless they exceed the size limits of the security policy).
```

It is formalized by the Lean definition "RackProof.HTTP.chunkExt".

It is formalized by the Lean definition "RackProof.Rack.frame".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: chunked\r\n\r\n5 ; name = value\r\nhello\r\n0\r\n\r\n
```

The oracle cites it.

## HTTP-TRAILER-NOT-MERGED

Requirement "HTTP-TRAILER-NOT-MERGED".

It is a "http" requirement at the "must" level.

"RFC 9110" section "6.5.1" says:

```text
A recipient MUST NOT merge a trailer field into a header section unless the recipient understands the corresponding header field definition and that definition explicitly permits and defines how trailer field values can be safely merged.
```

"RFC 9112" section "7.1.2" says:

```text
A recipient MUST NOT merge a received trailer field into the header section unless its corresponding header field definition explicitly permits and instructs how the trailer field value can be safely merged.
```

"RFC 9110" section "6.5.2" says:

```text
At the end of a message, a recipient MAY treat the set of received trailer fields as a data structure of name/value pairs, similar to (but separate from) the header fields.
```

"RFC 9112" section "7.1.2" says:

```text
A recipient that retains a received trailer field MUST either store/ forward the trailer field separately from the received header fields or merge the received trailer field into the header section.
```

Rack Proof enforces:

```text
Fields received in the trailer section of a chunked body do not appear in the Rack environment as request header fields, and do not change the value of a header field received in the header section.
```

It is formalized by the Lean definition "RackProof.HTTP.trailerSection".

It is formalized by the Lean definition "RackProof.Rack.expectations".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: chunked\r\n\r\n5\r\nhello\r\n0\r\nX-Trailer: t\r\nHost: evil.example\r\n\r\n
```

The oracle cites it.

## HTTP-CONTENT-LENGTH-OVERFLOW

Requirement "HTTP-CONTENT-LENGTH-OVERFLOW".

It is a "http" requirement at the "must" level.

"RFC 9110" section "8.6" says:

```text
Since there is no predefined limit to the length of content, a recipient MUST anticipate potentially large decimal numerals and prevent parsing errors due to integer conversion overflows or precision loss due to integer conversion (Section 17.5).
```

"RFC 9110" section "2.3" says:

```text
At a minimum, a recipient MUST be able to parse and process protocol element lengths that are at least as long as the values that it generates for those same protocol elements in other messages.
```

Rack Proof enforces:

```text
A Content-Length larger than the octets that follow is never read as a smaller number: the body is incomplete, and the application does not complete reading it. The server may refuse it with an error status.
```

It is formalized by the Lean definition "RackProof.Rack.frame".

It is formalized by the Lean definition "RackProof.Rack.decimal?".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 18446744073709551621\r\n\r\nhello
```

The oracle cites it.

## HTTP-HOST-INVALID

Requirement "HTTP-HOST-INVALID".

It is a "http" requirement at the "must" level.

"RFC 9112" section "3.2" says:

```text
A server MUST respond with a 400 (Bad Request) status code to any HTTP/1.1 request message that lacks a Host header field and to any request message that contains more than one Host header field line or a Host header field with an invalid field value.
```

"RFC 3986" section "3.2.2" says:

```text
Optionally, the least-significant two pieces may instead be represented in IPv4 address textual format.
```

"RFC 3986" section "3.2.2" says:

```text
A sequence of one or more consecutive zero-valued 16-bit pieces within the address may be elided, omitting all their digits and leaving exactly two consecutive colons in their place to mark the elision.
```

"RFC 3986" section "3.2.2" says:

```text
IPv4address = dec-octet "." dec-octet "." dec-octet "." dec-octet dec-octet = DIGIT ; 0-9 / %x31-39 DIGIT ; 10-99 / "1" 2DIGIT ; 100-199 / "2" %x30-34 DIGIT ; 200-249 / "25" %x30-35 ; 250-255 A host identified by a registered name is a sequence of characters usually intended for lookup within a locally defined host or service name registry, though the URI's scheme-specific semantics may require that a specific registry (or fixed name table) be used instead.
```

Rack Proof enforces:

```text
A request whose Host value is not uri-host with an optional port (RFC 9110 section 7.2, RFC 3986 section 3.2.2) is not delivered to the application, and the response status is 400. An empty Host value is valid.
```

It is formalized by the Lean definition "RackProof.Rack.isHostValue".

It is formalized by the Lean definition "RackProof.Rack.decide".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: user@example.com\r\n\r\n
```

The oracle cites it.

## HTTP-CONNECTION-CLOSE

Requirement "HTTP-CONNECTION-CLOSE".

It is a "http" requirement at the "must" level.

"RFC 9112" section "9.6" says:

```text
A server that receives a "close" connection option MUST initiate closure of the connection (see below) after it sends the final response to the request that contained the "close" connection option.
```

"RFC 9112" section "9.6" says:

```text
The server MUST NOT process any further requests received on that connection.
```

Rack Proof enforces:

```text
After the response to a request carrying the close connection option, the server closes the connection and delivers no further request from it.
```

It is formalized by the Lean definition "RackProof.Rack.decide".

It is formalized by the Lean definition "RackProof.Rack.judgeConnection".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\nConnection: close\r\n\r\nGET /after HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## HTTP-CONNECTION-CLOSE-ANNOUNCED

Requirement "HTTP-CONNECTION-CLOSE-ANNOUNCED".

It is a "http" requirement at the "should" level.

"RFC 9112" section "9.6" says:

```text
The server SHOULD send a "close" connection option in its final response on that connection.
```

Rack Proof enforces:

```text
The response to a request carrying the close connection option carries the close connection option too.
```

It is formalized by the Lean definition "RackProof.Rack.responseFor".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\nConnection: close\r\n\r\n
```

The oracle cites it.

## HTTP-1.0-CLOSE

Requirement "HTTP-1.0-CLOSE".

It is a "http" requirement at the "must" level.

"RFC 9112" section "9.3" says:

```text
A client MAY send additional requests on a persistent connection until it sends or receives a "close" connection option or receives an HTTP/1.0 response without a "keep-alive" connection option.
```

Rack Proof enforces:

```text
An HTTP/1.0 request without the keep-alive connection option ends the connection: the server closes it after the response and delivers no further request from it.
```

It is formalized by the Lean definition "RackProof.Rack.decide".

It is formalized by the Lean definition "RackProof.Rack.judgeConnection".

A client sends these octets:

```text
GET / HTTP/1.0\r\n\r\nGET /second HTTP/1.0\r\n\r\n
```

The oracle cites it.

The quoted sentence is addressed to clients, but it is what defines HTTP/1.0 persistence: without keep-alive the connection ends with the response. A server that keeps reading requests from it disagrees with every client about where the conversation ends.

## HTTP-TRANSFER-ENCODING-CLOSE

Requirement "HTTP-TRANSFER-ENCODING-CLOSE".

It is a "http" requirement at the "must" level.

"RFC 9112" section "6.1" says:

```text
Regardless, the server MUST close the connection after responding to such a request to avoid the potential attacks.
```

"RFC 9112" section "6.1" says:

```text
A server or client that receives an HTTP/1.0 message containing a Transfer-Encoding header field MUST treat the message as if the framing is faulty, even if a Content-Length is present, and close the connection after processing the message.
```

Rack Proof enforces:

```text
After responding to a request with both Transfer-Encoding and Content-Length, or an HTTP/1.0 request with Transfer-Encoding, the server closes the connection and delivers no further request from it.
```

It is formalized by the Lean definition "RackProof.Rack.frame".

It is formalized by the Lean definition "RackProof.Rack.decide".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 0\r\nTransfer-Encoding: chunked\r\n\r\n0\r\n\r\nGET /smuggled HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## HTTP-FRAMING-ERROR-CLOSE

Requirement "HTTP-FRAMING-ERROR-CLOSE".

It is a "http" requirement at the "must" level.

"RFC 9112" section "6.3" says:

```text
If a Transfer-Encoding header field is present in a request and the chunked transfer coding is not the final encoding, the message body length cannot be determined reliably; the server MUST respond with the 400 (Bad Request) status code and then close the connection.
```

"RFC 9112" section "6.3" says:

```text
If the unrecoverable error is in a request message, the server MUST respond with a 400 (Bad Request) status code and then close the connection.
```

"RFC 9112" section "6.1" says:

```text
Regardless, the server MUST close the connection after responding to such a request to avoid the potential attacks.
```

Rack Proof enforces:

```text
After rejecting a request whose body length cannot be determined, the server closes the connection and delivers no further request from it.
```

It is formalized by the Lean definition "RackProof.Rack.frame".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 0\r\nContent-Length: 5\r\n\r\nhello
```

The oracle cites it.

## HTTP-PIPELINE-ORDER

Requirement "HTTP-PIPELINE-ORDER".

It is a "http" requirement at the "must" level.

"RFC 9112" section "9.3.2" says:

```text
A server MAY process a sequence of pipelined requests in parallel if they all have safe methods (Section 9.2.1 of [HTTP]), but it MUST send the corresponding responses in the same order that the requests were received.
```

Rack Proof enforces:

```text
Requests sent on one connection without waiting for responses are answered in the order they were sent. A server may close the connection instead of answering later ones.
```

It is formalized by the Lean definition "RackProof.Rack.inOrder".

It is formalized by the Lean definition "RackProof.Rack.judgeConnection".

A client sends these octets:

```text
GET /one HTTP/1.1\r\nHost: example.com\r\n\r\nGET /two HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## HTTP-READ-BODY-OR-CLOSE

Requirement "HTTP-READ-BODY-OR-CLOSE".

It is a "http" requirement at the "must" level.

"RFC 9112" section "9.3" says:

```text
A server MUST read the entire request message body or close the connection after sending its response; otherwise, the remaining data on a persistent connection would be misinterpreted as the next request.
```

Rack Proof enforces:

```text
When the application does not read the request body, the next request on the connection still starts where the body ends: the server discards the rest of the body, or closes the connection.
```

It is formalized by the Lean definition "RackProof.Rack.judgeConnectionFuel".

It is formalized by the Lean definition "RackProof.Rack.relabel".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 5\r\n\r\nhelloGET /next HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The application does not read the request body.

The oracle cites it.

## HTTP-HEAD-NO-CONTENT

Requirement "HTTP-HEAD-NO-CONTENT".

It is a "http" requirement at the "must" level.

"RFC 9110" section "9.3.2" says:

```text
The HEAD method is identical to GET except that the server MUST NOT send content in the response.
```

"RFC 9112" section "6.3" says:

```text
Any response to a HEAD request and any response with a 1xx (Informational), 204 (No Content), or 304 (Not Modified) status code is always terminated by the first empty line after the header fields, regardless of the header fields present in the message, and thus cannot contain a message body or trailer section.
```

"RFC 9110" section "9.1" says:

```text
This specification defines a number of standardized methods that are commonly used in HTTP, as outlined by the following table. +=========+============================================+=========+ | Method | Description | Section | | Name | | | +=========+============================================+=========+ | GET | Transfer a current representation of the | 9.3.1 | | | target resource. | | +---------+--------------------------------------------+---------+ | HEAD | Same as GET, but do not transfer the | 9.3.2 | | | response content. | | +---------+--------------------------------------------+---------+ | POST | Perform resource-specific processing on | 9.3.3 | | | the request content. | | +---------+--------------------------------------------+---------+ | PUT | Replace all current representations of the | 9.3.4 | | | target resource with the request content. | | +---------+--------------------------------------------+---------+ | DELETE | Remove all current representations of the | 9.3.5 | | | target resource. | | +---------+--------------------------------------------+---------+ | CONNECT | Establish a tunnel to the server | 9.3.6 | | | identified by the target resource. | | +---------+--------------------------------------------+---------+ | OPTIONS | Describe the communication options for the | 9.3.7 | | | target resource. | | +---------+--------------------------------------------+---------+ | TRACE | Perform a message loop-back test along the | 9.3.8 | | | path to the target resource. | | +---------+--------------------------------------------+---------+ Table 4 All general-purpose servers MUST support the methods GET and HEAD.
```

Rack Proof enforces:

```text
The response to a HEAD request carries no content, even when the application returns a body. Framing messages is the server's job: the Rack specification leaves HEAD to the server, and an application commonly returns the body it would have returned for GET.
```

It is formalized by the Lean definition "RackProof.Rack.responseFor".

A client sends these octets:

```text
HEAD / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## HTTP-HEAD-CONTENT-LENGTH

Requirement "HTTP-HEAD-CONTENT-LENGTH".

It is a "http" requirement at the "must" level.

"RFC 9110" section "8.6" says:

```text
A server MAY send a Content-Length header field in a response to a HEAD request (Section 9.3.2); a server MUST NOT send Content-Length in such a response unless its field value equals the decimal number of octets that would have been sent in the content of a response if the same request had used the GET method.
```

Rack Proof enforces:

```text
A Content-Length in the response to a HEAD request equals the length of the body the application returned.
```

It is formalized by the Lean definition "RackProof.Rack.responseFor".

A client sends these octets:

```text
HEAD / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## HTTP-NO-CONTENT-STATUS

Requirement "HTTP-NO-CONTENT-STATUS".

It is a "http" requirement at the "must" level.

"RFC 9112" section "6.3" says:

```text
Any response to a HEAD request and any response with a 1xx (Informational), 204 (No Content), or 304 (Not Modified) status code is always terminated by the first empty line after the header fields, regardless of the header fields present in the message, and thus cannot contain a message body or trailer section.
```

"RFC 9110" section "8.6" says:

```text
A server MUST NOT send a Content-Length header field in any response with a status code of 1xx (Informational) or 204 (No Content).
```

"RFC 9112" section "6.1" says:

```text
A server MUST NOT send a Transfer-Encoding header field in any response with a status code of 1xx (Informational) or 204 (No Content).
```

Rack Proof enforces:

```text
A 204 or 304 response carries no content, and a 204 response carries no Content-Length or Transfer-Encoding field.
```

It is formalized by the Lean definition "RackProof.Rack.responseFor".

It is formalized by the Lean definition "RackProof.Rack.isNoContentStatus".

A client sends these octets:

```text
DELETE / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The application answers with status 204 and no content.

The oracle cites it.

## HTTP-NO-1XX-TO-1.0

Requirement "HTTP-NO-1XX-TO-1.0".

It is a "http" requirement at the "must" level.

"RFC 9110" section "15.2" says:

```text
Since HTTP/1.0 did not define any 1xx status codes, a server MUST NOT send a 1xx response to an HTTP/1.0 client.
```

"RFC 9110" section "10.1.1" says:

```text
A server that receives a 100-continue expectation in an HTTP/1.0 request MUST ignore that expectation.
```

Rack Proof enforces:

```text
No 1xx response is sent to an HTTP/1.0 request, even one that carries Expect: 100-continue.
```

It is formalized by the Lean definition "RackProof.Rack.responseFor".

A client sends these octets:

```text
POST / HTTP/1.0\r\nExpect: 100-continue\r\nContent-Length: 2\r\n\r\nok
```

The oracle cites it.

## HTTP-NO-CHUNKED-TO-1.0

Requirement "HTTP-NO-CHUNKED-TO-1.0".

It is a "http" requirement at the "must" level.

"RFC 9112" section "6.1" says:

```text
A server MUST NOT send a response containing Transfer-Encoding unless the corresponding request indicates HTTP/1.1 (or later minor revisions).
```

Rack Proof enforces:

```text
The response to an HTTP/1.0 request carries no Transfer-Encoding field.
```

It is formalized by the Lean definition "RackProof.Rack.responseFor".

A client sends these octets:

```text
GET / HTTP/1.0\r\n\r\n
```

The oracle cites it.

## HTTP-RESPONSE-VERSION

Requirement "HTTP-RESPONSE-VERSION".

It is a "http" requirement at the "should" level.

"RFC 9110" section "6.2" says:

```text
A server SHOULD send a response version equal to the highest version to which the server is conformant that has a major version less than or equal to the one received in the request.
```

"RFC 9112" section "2.3" says:

```text
A server MAY send an HTTP/1.0 response to an HTTP/1.1 request if it is known or suspected that the client incorrectly implements the HTTP specification and is incapable of correctly processing later version responses, such as when a client fails to parse the version number correctly or when an intermediary is known to blindly forward the HTTP-version even when it doesn't conform to the given minor version of the protocol.
```

"RFC 9112" section "2.3" says:

```text
Such protocol downgrades SHOULD NOT be performed unless triggered by specific client attributes, such as when one or more of the request header fields (e.g., User-Agent) uniquely match the values sent by a client known to be in error.
```

Rack Proof enforces:

```text
The status line of every response names HTTP/1.1.
```

It is formalized by the Lean definition "RackProof.Rack.responseFor".

A client sends these octets:

```text
GET / HTTP/1.0\r\n\r\n
```

The oracle cites it.

A server conformant to HTTP/1.1 answers an HTTP/1.0 request with HTTP/1.1 in its status line.

## HTTP-FIELDS-TOO-LARGE

Requirement "HTTP-FIELDS-TOO-LARGE".

It is a "http" requirement at the "must" level.

"RFC 9110" section "5.4" says:

```text
A server that receives a request header field line, field value, or set of fields larger than it wishes to process MUST respond with an appropriate 4xx (Client Error) status code.
```

Rack Proof enforces:

```text
A server that refuses a request because its fields are too large answers with a 4xx status. It never drops the fields and delivers the rest.
```

It is formalized by the Lean definition "RackProof.Rack.sizeRefusals".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\nX-Long: vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv\r\n\r\n
```

The oracle cites it.

## HTTP-TARGET-TOO-LONG

Requirement "HTTP-TARGET-TOO-LONG".

It is a "http" requirement at the "must" level.

"RFC 9112" section "3" says:

```text
A server that receives a request-target longer than any URI it wishes to parse MUST respond with a 414 (URI Too Long) status code (see Section 15.5.15 of [HTTP]).
```

Rack Proof enforces:

```text
A server that refuses a request because its request-target is too long answers 414.
```

It is formalized by the Lean definition "RackProof.Rack.sizeRefusals".

A client sends these octets:

```text
GET /aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## HTTP-MALFORMED-CLOSE

Requirement "HTTP-MALFORMED-CLOSE".

It is a "http" requirement at the "should" level.

"RFC 9112" section "2.2" says:

```text
When a server listening only for HTTP request messages, or processing what appears from the start-line to be an HTTP request message, receives a sequence of octets that does not match the HTTP-message grammar aside from the robustness exceptions listed above, the server SHOULD respond with a 400 (Bad Request) response and close the connection.
```

"RFC 9110" section "2.3" says:

```text
A recipient SHOULD parse a received protocol element defensively, with only marginal expectations that the element will conform to its ABNF grammar and fit within a reasonable buffer size.
```

Rack Proof enforces:

```text
A message that does not match the HTTP grammar is answered with 400, and the server then closes the connection rather than read further requests from it.
```

It is formalized by the Lean definition "RackProof.Rack.lenientOutcome".

A client sends these octets:

```text
GET / HTTP/1.1\nHost: example.com\n\n
```

The oracle cites it.

## HTTP-METHOD-NOT-IMPLEMENTED

Requirement "HTTP-METHOD-NOT-IMPLEMENTED".

It is a "http" requirement at the "should" level.

"RFC 9110" section "9.1" says:

```text
An origin server that receives a request method that is unrecognized or not implemented SHOULD respond with the 501 (Not Implemented) status code.
```

"RFC 9112" section "3" says:

```text
A server that receives a method longer than any that it implements SHOULD respond with a 501 (Not Implemented) status code.
```

"RFC 1945" section "5.1.1" says:

```text
Servers should return the status code 501 (not implemented) if the method is unrecognized or not implemented.
```

Rack Proof enforces:

```text
A server that declines a request method answers 501, or 405 for a method it knows but does not allow.
```

It is formalized by the Lean definition "RackProof.Rack.decide".

A client sends these octets:

```text
BREW / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## HTTP-LENGTH-REQUIRED

Requirement "HTTP-LENGTH-REQUIRED".

It is a "http" requirement at the "should" level.

"RFC 9112" section "6.3" says:

```text
A server MAY reject a request that contains a message body but not a Content-Length by responding with 411 (Length Required).
```

Rack Proof enforces:

```text
A server may refuse a chunked request body with 411 instead of processing it.
```

It is formalized by the Lean definition "RackProof.Rack.frame".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: chunked\r\n\r\n0\r\n\r\n
```

The oracle cites it.

A server may refuse a chunked body it does not want to read with 411 (Length Required); the oracle lists that refusal as one permitted alternative.

## HTTP-CONNECT-RESPONSE

Requirement "HTTP-CONNECT-RESPONSE".

It is a "http" requirement at the "must" level.

"RFC 9110" section "9.3.6" says:

```text
A server MUST NOT send any Transfer-Encoding or Content-Length header fields in a 2xx (Successful) response to CONNECT.
```

"RFC 9110" section "8.6" says:

```text
A server MUST NOT send a Content-Length header field in any 2xx (Successful) response to a CONNECT request (Section 9.3.6).
```

"RFC 9112" section "6.1" says:

```text
A server MUST NOT send a Transfer-Encoding header field in any 2xx (Successful) response to a CONNECT request (Section 9.3.6 of [HTTP]).
```

Rack Proof enforces:

```text
A 2xx response to a CONNECT request carries no Content-Length or Transfer-Encoding field.
```

It is formalized by the Lean definition "RackProof.Rack.responseFor".

It is formalized by the Lean definition "RackProof.Rack.respond".

A client sends these octets:

```text
CONNECT example.com:443 HTTP/1.1\r\nHost: example.com:443\r\n\r\n
```

The oracle cites it.

After a 2xx response to CONNECT the connection is a tunnel, so nothing that follows on it is judged as a request.

## HTTP-CONNECT-PORT

Requirement "HTTP-CONNECT-PORT".

It is a "http" requirement at the "must" level.

"RFC 9110" section "9.3.6" says:

```text
For example, CONNECT server.example.com:80 HTTP/1.1 Host: server.example.com A server MUST reject a CONNECT request that targets an empty or invalid port number, typically by responding with a 400 (Bad Request) status code.
```

Rack Proof enforces:

```text
A CONNECT request whose target has an empty or invalid port is not delivered to the application, and the response is an error.
```

It is formalized by the Lean definition "RackProof.Rack.decide".

A client sends these octets:

```text
CONNECT example.com: HTTP/1.1\r\nHost: example.com:\r\n\r\n
```

The oracle cites it.

## HTTP-URI-EMPTY-HOST

Requirement "HTTP-URI-EMPTY-HOST".

It is a "http" requirement at the "must" level.

"RFC 9110" section "4.2.1" says:

```text
A recipient that processes such a URI reference MUST reject it as invalid.
```

"RFC 9110" section "4.2.2" says:

```text
A recipient that processes such a URI reference MUST reject it as invalid.
```

Rack Proof enforces:

```text
A request whose request-target is an http or https URI with an empty host (http:///x, http://:80/x, http://u@/x) is rejected as invalid and not delivered to the application; 400 is recommended.
```

It is formalized by the Lean definition "RackProof.Rack.hasEmptyHost".

It is formalized by the Lean definition "RackProof.Rack.decide".

A client sends these octets:

```text
GET http://:80/x HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## HTTP-TARGET-USERINFO

Requirement "HTTP-TARGET-USERINFO".

It is a "http" requirement at the "should" level.

"RFC 9110" section "4.2.4" says:

```text
Before making use of an "http" or "https" URI reference received from an untrusted source, a recipient SHOULD parse for userinfo and treat its presence as an error; it is likely being used to obscure the authority for the sake of phishing attacks.
```

"RFC 3986" section "3.1" says:

```text
When presented with a URI that violates one or more scheme-specific restrictions, the scheme-specific resolution process should flag the reference as an error rather than ignore the unused parts; doing so reduces the number of equivalent URIs and helps detect abuses of the generic syntax, which might indicate that the URI has been constructed to mislead the user (Section 7.6).
```

"RFC 3986" section "3.2.1" says:

```text
Applications may choose to ignore or reject such data when it is received as part of a reference and should reject the storage of such data in unencrypted form.
```

"RFC 3986" section "7.5" says:

```text
A password appearing within the userinfo component is deprecated and should be considered an error (or simply ignored) except in those rare cases where the 'password' parameter is intended to be public.
```

Rack Proof enforces:

```text
A request whose absolute-form request-target carries userinfo (http://u:p@host/) is treated as an error: answered with 400 and not delivered. Delivering it, with the userinfo dropped from the authority, is permitted but goes against the recommendation.
```

It is formalized by the Lean definition "RackProof.Rack.hasUserinfo".

It is formalized by the Lean definition "RackProof.Rack.decide".

A client sends these octets:

```text
GET http://user:pass@example.com/x HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## HTTP-HTTPS-TARGET-UNSECURED

Requirement "HTTP-HTTPS-TARGET-UNSECURED".

It is a "http" requirement at the "must" level.

"RFC 9110" section "7.4" says:

```text
Unless the connection is from a trusted gateway, an origin server MUST reject a request if any scheme-specific requirements for the target URI are not met.
```

"RFC 9110" section "7.4" says:

```text
In particular, a request for an "https" resource MUST be rejected unless it has been received over a connection that has been secured via a certificate valid for that target URI's origin, as defined by Section 4.2.2.
```

Rack Proof enforces:

```text
A request for an https URI in absolute-form, received over the harness's plain TCP connection, which is not secured and not from a trusted gateway, is rejected: the application is not invoked and the server answers with an error status or closes the connection.
```

It is formalized by the Lean definition "RackProof.Rack.isHttpsURI".

It is formalized by the Lean definition "RackProof.Rack.decide".

A client sends these octets:

```text
GET https://example.com/x HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

The harness reaches the server over plain TCP and is not a gateway the server has been told to trust.

## HTTP-LIST-EMPTY-ELEMENTS

Requirement "HTTP-LIST-EMPTY-ELEMENTS".

It is a "http" requirement at the "must" level.

"RFC 9110" section "5.6.1.2" says:

```text
A recipient MUST parse and ignore a reasonable number of empty list elements: enough to handle common mistakes by senders that merge values, but not so much that they could be used as a denial-of-service mechanism.
```

"RFC 9110" section "5.6.1.2" says:

```text
In other words, a recipient MUST accept lists that satisfy the following syntax: #element => [ element ] *( OWS "," OWS [ element ] ) Note that because of the potential presence of empty list elements, the RFC 5234 ABNF cannot enforce the cardinality of list elements, and consequently all cases are mapped as if there was no cardinality specified.
```

Rack Proof enforces:

```text
Empty elements in a list-valued field the server interprets (Transfer-Encoding, Connection, Expect), such as a leading, trailing or doubled comma, are ignored: the request is handled as if they were absent.
```

It is formalized by the Lean definition "RackProof.Rack.decide".

It is formalized by the Lean definition "RackProof.Rack.frame".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: , chunked\r\n\r\n5\r\nhello\r\n0\r\n\r\n
```

The oracle cites it.

## HTTP-CHUNKED-PARAMETERS

Requirement "HTTP-CHUNKED-PARAMETERS".

It is a "http" requirement at the "should" level.

"RFC 9112" section "7.1" says:

```text
Their presence SHOULD be treated as an error.
```

Rack Proof enforces:

```text
A request whose Transfer-Encoding gives the chunked coding parameters (chunked;foo=bar) is treated as an error and refused. Delivering it with the chunks decoded is permitted but goes against the recommendation.
```

It is formalized by the Lean definition "RackProof.Rack.frame".

It is formalized by the Lean definition "RackProof.Rack.decide".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: chunked;foo=bar\r\n\r\n5\r\nhello\r\n0\r\n\r\n
```

The oracle cites it.

## HTTP-CONNECT-REJECT-CLOSE

Requirement "HTTP-CONNECT-REJECT-CLOSE".

It is a "http" requirement at the "must" level.

"RFC 9931" section "8" says:

```text
As a mitigation, proxy servers MUST close the underlying connection when rejecting a CONNECT request without processing any further requests on that connection.
```

"RFC 9931" section "8" says:

```text
As a performance optimization, proxy servers MAY disable this mitigation if the client is known to wait for a 2xx (Successful) response before forwarding untrusted TCP payload data (i.e., complying with item 1 above).
```

Rack Proof enforces:

```text
When a CONNECT request is not answered with a 2xx status, whether the server refuses it or the application answers otherwise, the server closes the connection after the response and processes nothing further on it.
```

It is formalized by the Lean definition "RackProof.Rack.decide".

It is formalized by the Lean definition "RackProof.Rack.respond".

A client sends these octets:

```text
CONNECT example.com: HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

RFC 9931 states the rule for proxy servers. A Rack server that hands CONNECT to its application can act as one, and the rule's reason, that octets after a refused CONNECT may be a tunnel's payload rather than a request, holds for any server.

## HTTP-CONNECTION-NO-CARRYOVER

Requirement "HTTP-CONNECTION-NO-CARRYOVER".

It is a "http" requirement at the "must" level.

"RFC 9110" section "3.3" says:

```text
As a result, a server MUST NOT assume that two requests on the same connection are from the same user agent unless the connection is secured and specific to that agent.
```

Rack Proof enforces:

```text
A later request on a connection is delivered without the HTTP_ variables of an earlier request's fields that it does not carry itself: nothing of one request's head reaches the environment of the next.
```

It is formalized by the Lean definition "RackProof.Rack.noCarryover".

It is formalized by the Lean definition "RackProof.Rack.judgeConnectionFuel".

A client sends these octets:

```text
GET /one HTTP/1.1\r\nHost: example.com\r\nX-First: one\r\n\r\nGET /two HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## HTTP-REQUEST-LINE-8000

Requirement "HTTP-REQUEST-LINE-8000".

It is a "http" requirement at the "should" level.

"RFC 9110" section "4.1" says:

```text
It is RECOMMENDED that all senders and recipients support, at a minimum, URIs with lengths of 8000 octets in protocol elements.
```

"RFC 9112" section "3" says:

```text
It is RECOMMENDED that all HTTP senders and recipients support, at a minimum, request-line lengths of 8000 octets.
```

Rack Proof enforces:

```text
A request line of more than 1024 and at most 8000 octets, which the recommendation says every recipient should support, is delivered. Refusing it with an error status, as a server that limits request lines may, goes against the recommendation.
```

It is formalized by the Lean definition "RackProof.Rack.decide".

A client sends these octets:

```text
GET /aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

The oracle takes a refusal of a request line longer than 1024 octets as a length limit; a shorter line is taken to be refused for some other reason, which the general rules judge.

## HTTP-CONTENT-TOO-LARGE

Requirement "HTTP-CONTENT-TOO-LARGE".

It is a "http" requirement at the "should" level.

"RFC 9110" section "15.5.14" says:

```text
The server MAY terminate the request, if the protocol version in use allows it; otherwise, the server MAY close the connection.
```

Rack Proof enforces:

```text
A request with content may be refused with 413 (Content Too Large), as content larger than the server is willing to process; the server may then close the connection. Otherwise the request is delivered.
```

It is formalized by the Lean definition "RackProof.Rack.frame".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 5\r\n\r\nhello
```

The oracle cites it.

## HTTP-1.0-REQUEST-LINE-TOLERANT

Requirement "HTTP-1.0-REQUEST-LINE-TOLERANT".

It is a "http" requirement at the "should" level.

"RFC 1945" section "B" says:

```text
Clients should be tolerant in parsing the Status-Line and servers tolerant when parsing the Request-Line.
```

"RFC 1945" section "B" says:

```text
In particular, they should accept any amount of SP or HT characters between fields, even though only a single SP is required.
```

Rack Proof enforces:

```text
An HTTP/1.0 request line that differs from the grammar only in its whitespace is accepted as the request it reads as. Rejecting it is permitted by RFC 9112 but goes against RFC 1945's recommendation.
```

It is formalized by the Lean definition "RackProof.Rack.lenientOutcome".

A client sends these octets:

```text
GET  /path HTTP/1.0\r\n\r\n
```

The oracle cites it.

## HTTP-FIELD-WHITESPACE-NORMALIZED

Requirement "HTTP-FIELD-WHITESPACE-NORMALIZED".

It is a "http" requirement at the "should" level.

"RFC 9110" section "5.6.3" says:

```text
Any content known to be defined as OWS or RWS MAY be replaced with a single SP before interpreting it or forwarding the message downstream.
```

"RFC 9110" section "5.6.3" says:

```text
Any content known to be defined as BWS MAY be removed before interpreting it or forwarding the message downstream.
```

Rack Proof enforces:

```text
For a field whose grammar uses OWS or RWS (Accept, Accept-Encoding, Accept-Language, Cache-Control, Connection, Content-Encoding, Expect, TE, Transfer-Encoding, Upgrade, User-Agent, Via), the HTTP_ variable may hold the value with each run of whitespace replaced by a single SP, besides the value as sent.
```

It is formalized by the Lean definition "RackProof.Rack.normalizedPattern".

It is formalized by the Lean definition "RackProof.Rack.expectations".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\nAccept: text/html,  application/json\r\n\r\n
```

The oracle cites it.

## HTTP-UPGRADE-IGNORED-IN-1.0

Requirement "HTTP-UPGRADE-IGNORED-IN-1.0".

It is a "http" requirement at the "must" level.

"RFC 9110" section "7.8" says:

```text
A server that receives an Upgrade header field in an HTTP/1.0 request MUST ignore that Upgrade field.
```

Rack Proof enforces:

```text
The Upgrade field of an HTTP/1.0 request is ignored: rack.protocol is absent or empty, and the server does not switch protocols (no 101 response).
```

It is formalized by the Lean definition "RackProof.Rack.environmentFacts".

A client sends these octets:

```text
GET /chat HTTP/1.0\r\nConnection: upgrade\r\nUpgrade: websocket\r\n\r\n
```

The oracle cites it.
