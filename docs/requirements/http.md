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

"RFC 1945" section "10.4" says:

```text
A valid Content-Length field value is required on all HTTP/1.0 request messages containing an entity body.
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

"RFC 9110" section "2.4" says:

```text
Unless noted otherwise, a recipient MAY attempt to recover a usable protocol element from an invalid construct.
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

"RFC 9110" section "2.4" says:

```text
Unless noted otherwise, a recipient MAY attempt to recover a usable protocol element from an invalid construct.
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

"RFC 9110" section "2.4" says:

```text
Unless noted otherwise, a recipient MAY attempt to recover a usable protocol element from an invalid construct.
```

Rack Proof enforces:

```text
A request line whose three components are separated or surrounded by other whitespace is rejected, with 400 or a 301 redirect recommended, or parsed on whitespace-delimited word boundaries.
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

"RFC 9110" section "2.4" says:

```text
Unless noted otherwise, a recipient MAY attempt to recover a usable protocol element from an invalid construct.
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

"RFC 9110" section "2.4" says:

```text
Unless noted otherwise, a recipient MAY attempt to recover a usable protocol element from an invalid construct.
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

"RFC 9110" section "2.4" says:

```text
Unless noted otherwise, a recipient MAY attempt to recover a usable protocol element from an invalid construct.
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

"RFC 9110" section "2.4" says:

```text
Unless noted otherwise, a recipient MAY attempt to recover a usable protocol element from an invalid construct.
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

"RFC 3986" section "3.2" says:

```text
The authority component is preceded by a double slash ("//") and is terminated by the next slash ("/"), question mark ("?"), or number sign ("#") character, or by the end of the URI. authority = [ userinfo "@" ] host [ ":" port ] URI producers and normalizers should omit the ":" delimiter that separates host from port if the port component is empty.
```

"RFC 9112" section "2.2" says:

```text
A recipient MUST parse an HTTP message as a sequence of octets in an encoding that is a superset of US-ASCII [USASCII].
```

"RFC 3986" section "3" says:

```text
URI = scheme ":" hier-part [ "?" query ] [ "#" fragment ] hier-part = "//" authority path-abempty / path-absolute / path-rootless / path-empty The scheme and path components are required, though the path may be empty (no characters).
```

"RFC 3986" section "3" says:

```text
When authority is present, the path must either be empty or begin with a slash ("/") character.
```

"RFC 3986" section "3.2" says:

```text
If a URI contains an authority component, then the path component must either be empty or begin with a slash ("/") character.
```

"RFC 3986" section "3.2.2" says:

```text
Non-ASCII characters must first be encoded according to UTF-8 [STD63], and then each octet of the corresponding UTF-8 sequence must be percent-encoded to be represented as URI characters.
```

"RFC 3986" section "3.2.3" says:

```text
The port subcomponent of authority is designated by an optional port number in decimal following the host and delimited from it by a single colon (":") character. port = *DIGIT A scheme may define a default port.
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

"RFC 3986" section "3.2" says:

```text
The authority component is preceded by a double slash ("//") and is terminated by the next slash ("/"), question mark ("?"), or number sign ("#") character, or by the end of the URI. authority = [ userinfo "@" ] host [ ":" port ] URI producers and normalizers should omit the ":" delimiter that separates host from port if the port component is empty.
```

"RFC 3986" section "3" says:

```text
URI = scheme ":" hier-part [ "?" query ] [ "#" fragment ] hier-part = "//" authority path-abempty / path-absolute / path-rootless / path-empty The scheme and path components are required, though the path may be empty (no characters).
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

"RFC 9112" section "6.3" says:

```text
If a message is received without Transfer-Encoding and with an invalid Content-Length header field, then the message framing is invalid and the recipient MUST treat it as an unrecoverable error, unless the field value can be successfully parsed as a comma-separated list (Section 5.6.1 of [HTTP]), all values in the list are valid, and all values in the list are the same (in which case, the message is processed with that single value used as the Content-Length field value).
```

"RFC 9110" section "2.4" says:

```text
Unless noted otherwise, a recipient MAY attempt to recover a usable protocol element from an invalid construct.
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

"RFC 1945" section "10.4" says:

```text
A valid Content-Length field value is required on all HTTP/1.0 request messages containing an entity body.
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

"RFC 9110" section "8.4.1.1" says:

```text
A recipient SHOULD consider "x-compress" to be equivalent to "compress".
```

"RFC 9110" section "8.4.1.3" says:

```text
A recipient SHOULD consider "x-gzip" to be equivalent to "gzip".
```

Rack Proof enforces:

```text
A request whose final transfer coding is not chunked is not delivered to the application. It is answered with 400 and the connection closed. When one of its codings is other than chunked, gzip, x-gzip, deflate, compress and x-compress, a coding the server may not understand, 501 is permitted instead of 400, because section 6.1 asks for 501 where section 6.3 asks for 400.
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

"RFC 9112" section "7.2" says:

```text
The presence of parameters with any of these compression codings SHOULD be treated as an error.
```

"RFC 9110" section "8.4.1.1" says:

```text
A recipient SHOULD consider "x-compress" to be equivalent to "compress".
```

"RFC 9110" section "8.4.1.3" says:

```text
A recipient SHOULD consider "x-gzip" to be equivalent to "gzip".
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

"RFC 9112" section "9.5" says:

```text
A client, server, or proxy MAY close the transport connection at any time.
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

"RFC 9112" section "7.1" says:

```text
A recipient MUST be able to parse and decode the chunked transfer coding.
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

"RFC 9112" section "7.1" says:

```text
A recipient MUST be able to parse and decode the chunked transfer coding.
```

"RFC 2119" section "5" says:

```text
An implementation which does not include a particular option MUST be prepared to interoperate with another implementation which does include the option, though perhaps with reduced functionality.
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

"RFC 9112" section "7.1.2" says:

```text
The proper use and limitations of trailer fields are defined in Section 6.5 of [HTTP]. trailer-section = *( field-line CRLF ) A recipient that removes the chunked coding from a message MAY selectively retain or discard the received trailer fields.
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

"RFC 3986" section "3.2.2" says:

```text
The rightmost domain label of a fully qualified domain name in DNS may be followed by a single "." and should be if it is necessary to distinguish between the complete domain name and some local domain. reg-name = *( unreserved / pct-encoded / sub-delims ) If the URI scheme defines a default for host, then that default applies when the host subcomponent is undefined or when the registered name is empty (zero length).
```

"RFC 3986" section "3.2.2" says:

```text
Non-ASCII characters must first be encoded according to UTF-8 [STD63], and then each octet of the corresponding UTF-8 sequence must be percent-encoded to be represented as URI characters.
```

"RFC 3986" section "3.2.3" says:

```text
The port subcomponent of authority is designated by an optional port number in decimal following the host and delimited from it by a single colon (":") character. port = *DIGIT A scheme may define a default port.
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

"RFC 9110" section "5.5" says:

```text
When a specific version of HTTP allows such whitespace to appear in a message, a field parsing implementation MUST exclude such whitespace prior to evaluating the field value.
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

"RFC 2119" section "5" says:

```text
In the same vein an implementation which does include a particular option MUST be prepared to interoperate with another implementation which does not include the option (except, of course, for the feature the option provides.)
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

"RFC 9112" section "9.5" says:

```text
A client, server, or proxy MAY close the transport connection at any time.
```

"RFC 2119" section "5" says:

```text
An implementation which does not include a particular option MUST be prepared to interoperate with another implementation which does include the option, though perhaps with reduced functionality.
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

"RFC 9112" section "9.5" says:

```text
A client, server, or proxy MAY close the transport connection at any time.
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

"RFC 1945" section "8.2" says:

```text
The HEAD method is identical to GET except that the server must not return any Entity-Body in the response.
```

"RFC 1945" section "7.2" says:

```text
All responses to the HEAD request method must not include a body, even though the presence of entity header fields may lead one to believe they do.
```

"RFC 1945" section "9.2" says:

```text
The information returned with the response is dependent on the method used in the request, as follows: GET an entity corresponding to the requested resource is sent in the response; HEAD the response must only contain the header information and no Entity-Body; POST an entity describing or containing the result of the action. 201 Created The request has been fulfilled and resulted in a new resource being created.
```

"RFC 3875" section "4.3.3" says:

```text
If it does, then the server MUST discard the message-body when reading the response from the script.
```

"RFC 3875" section "6.2.1" says:

```text
The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.
```

"RFC 3875" section "6.2.4" says:

```text
The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.
```

"RFC 3875" section "6.4" says:

```text
The message-body SHOULD be sent unmodified to the client, except for HEAD requests or any required transfer-codings, content-codings or charset conversions. response-body = *OCTET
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

"RFC 1945" section "7.2" says:

```text
All 1xx (informational), 204 (no content), and 304 (not modified) responses must not include a body.
```

"RFC 1945" section "9.3" says:

```text
Note: When automatically redirecting a POST request after receiving a 302 status code, some existing user agents will erroneously change it into a GET request. 304 Not Modified If the client has performed a conditional GET request and access is allowed, but the document has not been modified since the date and time specified in the If-Modified-Since field, the server must respond with this status code and not send an Entity-Body to the client.
```

"RFC 3875" section "6.2.1" says:

```text
The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.
```

"RFC 3875" section "6.2.4" says:

```text
The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.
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

"RFC 9110" section "7.8" says:

```text
A server that receives an Upgrade header field in an HTTP/1.0 request MUST ignore that Upgrade field.
```

"RFC 1945" section "7.2" says:

```text
All 1xx (informational), 204 (no content), and 304 (not modified) responses must not include a body.
```

"RFC 3875" section "6.2.1" says:

```text
The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.
```

"RFC 3875" section "6.2.4" says:

```text
The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.
```

"RFC 2119" section "5" says:

```text
In the same vein an implementation which does include a particular option MUST be prepared to interoperate with another implementation which does not include the option (except, of course, for the feature the option provides.)
```

Rack Proof enforces:

```text
No 1xx response is sent to an HTTP/1.0 request, even one that carries Expect: 100-continue or whose application calls rack.early_hints, and whether the server delivers the request or answers it itself.
```

It is formalized by the Lean definition "RackProof.Rack.responseFor".

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
POST / HTTP/1.0\r\nExpect: 100-continue\r\nContent-Length: 2\r\n\r\nok
```

The oracle cites it.

A 103 (Early Hints), which a server writes when the application calls `rack.early_hints`, is a 1xx response like any other, so the scenario `rack/early-hints-http10` holds a server that offers early hints to sending none to an HTTP/1.0 client.

## HTTP-NO-CHUNKED-TO-1.0

Requirement "HTTP-NO-CHUNKED-TO-1.0".

It is a "http" requirement at the "must" level.

"RFC 9112" section "6.1" says:

```text
A server MUST NOT send a response containing Transfer-Encoding unless the corresponding request indicates HTTP/1.1 (or later minor revisions).
```

"RFC 3875" section "6.2.1" says:

```text
The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.
```

"RFC 3875" section "6.2.4" says:

```text
The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.
```

"RFC 2119" section "5" says:

```text
In the same vein an implementation which does include a particular option MUST be prepared to interoperate with another implementation which does not include the option (except, of course, for the feature the option provides.)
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

"RFC 1945" section "6" says:

```text
Response = Simple-Response | Full-Response Simple-Response = [ Entity-Body ] Full-Response = Status-Line ; Section 6.1 *( General-Header ; Section 4.3 | Response-Header ; Section 6.2 | Entity-Header ) ; Section 7.1 CRLF [ Entity-Body ] ; Section 7.2 A Simple-Response should only be sent in response to an HTTP/0.9 Simple-Request or if the server only supports the more limited HTTP/0.9 protocol.
```

"RFC 3875" section "4.1.16" says:

```text
This MAY differ from the protocol version used by the server in its communication with the client.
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

"RFC 6455" section "10.7" says:

```text
If the invalid data is sent during the WebSocket handshake, the server SHOULD return an appropriate HTTP [RFC2616] status code.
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

## HTTP-RESPONSE-SYNTAX

Requirement "HTTP-RESPONSE-SYNTAX".

It is a "http" requirement at the "must" level.

"RFC 9110" section "2.2" says:

```text
A sender MUST NOT generate protocol elements that do not match the grammar defined by the corresponding ABNF rules.
```

"RFC 9110" section "5.6.3" says:

```text
A sender MUST NOT generate BWS in messages.
```

"RFC 9112" section "2.2" says:

```text
A sender MUST NOT generate a bare CR (a CR character not immediately followed by LF) within any protocol elements other than the content.
```

"RFC 9112" section "2.2" says:

```text
A sender MUST NOT send whitespace between the start-line and the first header field.
```

"RFC 9112" section "4" says:

```text
A server MUST send the space that separates the status-code from the reason-phrase even when the reason-phrase is absent (i.e., the status-line would end with the space).
```

"RFC 9112" section "5.2" says:

```text
This specification deprecates such line folding except within the "message/http" media type (Section 10.1). obs-fold = OWS CRLF RWS ; obsolete line folding A sender MUST NOT generate a message that includes line folding (i.e., that has any field line value that contains a match to the obs-fold rule) unless the message is intended for packaging within the "message/http" media type.
```

"RFC 1945" section "2.2" says:

```text
LWS = [CRLF] 1*( SP | HT ) However, folding of header lines is not expected by some applications, and should not be generated by HTTP/1.0 applications.
```

"RFC 1945" section "2.2" says:

```text
These special characters must be in a quoted string to be used within a parameter value. word = token | quoted-string token = 1*<any CHAR except CTLs or tspecials> tspecials = "(" | ")" | "<" | ">" | "@" | "," | ";" | ":" | "\" | <"> | "/" | "[" | "]" | "?" | "=" | "{" | "}" | SP | HT Comments may be included in some HTTP header fields by surrounding the comment text with parentheses.
```

"RFC 1945" section "3.6" says:

```text
LWS must not be generated between the type and subtype, nor between an attribute and its value.
```

"RFC 1945" section "3.6.1" says:

```text
This flexibility regarding line breaks applies only to text media in the Entity-Body; a bare CR or LF should not be substituted for CRLF within any of the HTTP control structures (such as header fields and multipart boundaries).
```

Rack Proof enforces:

```text
Every response the server writes matches the response grammar: a status line HTTP-version SP 3DIGIT SP reason-phrase CRLF, field lines of a token name, a colon and a value of field octets, each ended by CRLF, no line folded or starting with whitespace, and chunked framing without whitespace in its chunk lines. A Content-Type the server generates is a media type with no whitespace around / or =.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-VERSION-CONFORMANT

Requirement "HTTP-RESPONSE-VERSION-CONFORMANT".

It is a "http" requirement at the "must" level.

"RFC 9110" section "6.2" says:

```text
A server MUST NOT send a version to which it is not conformant.
```

"RFC 1945" section "3.1" says:

```text
Applications sending Full-Request or Full-Response messages, as defined by this specification, must include an HTTP-Version of "HTTP/1.0".
```

Rack Proof enforces:

```text
Every status line names HTTP/1.1 or HTTP/1.0, versions the server implements, never one echoed from the request such as HTTP/1.2 or HTTP/2.0.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-DATE-ORIGIN

Requirement "HTTP-DATE-ORIGIN".

It is a "http" requirement at the "must" level.

"RFC 9110" section "6.6.1" says:

```text
An origin server with a clock (as defined in Section 5.6.7) MUST generate a Date header field in all 2xx (Successful), 3xx (Redirection), and 4xx (Client Error) responses, and MAY generate a Date header field in 1xx (Informational) and 5xx (Server Error) responses.
```

"RFC 9110" section "15.3.7" says:

```text
A server that generates a 206 response MUST generate the following header fields, in addition to those required in the subsections below, if the field would have been sent in a 200 (OK) response to the same request: Date, Cache-Control, ETag, Expires, Content-Location, and Vary.
```

"RFC 1945" section "10.6" says:

```text
However, since the date--as it is believed by the origin--is important for evaluating cached responses, origin servers should always include a Date header.
```

Rack Proof enforces:

```text
Every 2xx, 3xx and 4xx response carries a Date field: the server adds one to the responses it writes itself and to an application response without one.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-DATE-FORMAT

Requirement "HTTP-RESPONSE-DATE-FORMAT".

It is a "http" requirement at the "must" level.

"RFC 9110" section "5.6.7" says:

```text
When a sender generates a field that contains one or more timestamps defined as HTTP-date, the sender MUST generate those timestamps in the IMF-fixdate format.
```

"RFC 9110" section "5.6.7" says:

```text
A sender MUST NOT generate additional whitespace in an HTTP-date beyond that specifically included as SP in the grammar.
```

"RFC 1945" section "3.3" says:

```text
HTTP/1.0 clients and servers that parse the date value should accept all three formats, though they must never generate the third (asctime) format.
```

"RFC 1945" section "3.3" says:

```text
All HTTP/1.0 date/time stamps must be represented in Universal Time (UT), also known as Greenwich Mean Time (GMT), without exception.
```

Rack Proof enforces:

```text
A Date field the server generates is an IMF-fixdate: day-name, comma, SP, two-digit day, SP, month name, SP, four-digit year, SP, hh:mm:ss, SP, GMT.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-DATE-ACCURATE

Requirement "HTTP-DATE-ACCURATE".

It is a "http" requirement at the "should" level.

"RFC 9110" section "6.6.1" says:

```text
Date = HTTP-date An example is Date: Tue, 15 Nov 1994 08:12:31 GMT A sender that generates a Date header field SHOULD generate its field value as the best available approximation of the date and time of message generation.
```

"RFC 1945" section "10.6" says:

```text
In theory, the date should represent the moment just before the entity is generated.
```

Rack Proof enforces:

```text
A Date field the server generates is within five seconds of the time the harness exchanged the request and response.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-FIELD-NOT-REPEATED

Requirement "HTTP-RESPONSE-FIELD-NOT-REPEATED".

It is a "http" requirement at the "must" level.

"RFC 9110" section "5.3" says:

```text
This means that, aside from the well-known exception noted below, a sender MUST NOT generate multiple field lines with the same name in a message (whether in the headers or trailers) or append a field line when a field line of the same name already exists in the message, unless that field's definition allows multiple field line values to be recombined as a comma-separated list (i.e., at least one alternative of the field's definition allows a comma-separated list, such as an ABNF rule of #(values) defined in Section 5.6.1). | *Note:* In practice, the "Set-Cookie" header field ([COOKIE]) | often appears in a response message across multiple field lines | and does not use the list syntax, violating the above | requirements on multiple field lines with the same field name. | Since it cannot be combined into a single field value, | recipients ought to handle "Set-Cookie" as a special case while | processing fields.
```

"RFC 1945" section "4.2" says:

```text
Multiple HTTP-header fields with the same field-name may be present in a message if and only if the entire field-value for that header field is defined as a comma-separated list [i.e., #(values)].
```

"RFC 3875" section "6.3.4" says:

```text
It SHOULD resolve any conflicts between header fields returned by the script and header fields that it would otherwise send itself.
```

"RFC 6455" section "11.3.2" says:

```text
However, the |Sec-WebSocket-Extensions| header field MUST NOT appear more than once in an HTTP response.
```

"RFC 6455" section "11.3.3" says:

```text
The |Sec-WebSocket-Accept| header MUST NOT appear more than once in an HTTP response.
```

"RFC 6455" section "11.3.4" says:

```text
However, the |Sec-WebSocket-Protocol| header field MUST NOT appear more than once in an HTTP response.
```

Rack Proof enforces:

```text
No response carries more than one field line for a field whose value is not a list, such as Content-Length, Content-Type, Date, Location, Server, ETag, Last-Modified or the Sec-WebSocket fields RFC 6455 names; Set-Cookie is the exception.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-NO-CONTENT-LENGTH-WITH-TE

Requirement "HTTP-RESPONSE-NO-CONTENT-LENGTH-WITH-TE".

It is a "http" requirement at the "must" level.

"RFC 9112" section "6.2" says:

```text
A sender MUST NOT send a Content-Length header field in any message that contains a Transfer-Encoding header field. | *Note:* HTTP's use of Content-Length for message framing | differs significantly from the same field's use in MIME, where | it is an optional field used only within the "message/external-| body" media-type.
```

Rack Proof enforces:

```text
No response carries both Content-Length and Transfer-Encoding.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-CHUNKED-ONCE

Requirement "HTTP-RESPONSE-CHUNKED-ONCE".

It is a "http" requirement at the "must" level.

"RFC 9112" section "6.1" says:

```text
A sender MUST NOT apply the chunked transfer coding more than once to a message body (i.e., chunking an already chunked message is not allowed).
```

Rack Proof enforces:

```text
The Transfer-Encoding of a response names chunked at most once.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-TRANSFER-CODING-FINAL

Requirement "HTTP-RESPONSE-TRANSFER-CODING-FINAL".

It is a "http" requirement at the "must" level.

"RFC 9112" section "6.1" says:

```text
If any transfer coding other than chunked is applied to a response's content, the sender MUST either apply chunked as the final transfer coding or terminate the message by closing the connection.
```

Rack Proof enforces:

```text
A response whose Transfer-Encoding names a coding other than chunked either names chunked last or is ended by the server closing the connection.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-LENGTH-DELIMITED

Requirement "HTTP-RESPONSE-LENGTH-DELIMITED".

It is a "http" requirement at the "should" level.

"RFC 9112" section "6.3" says:

```text
Since there is no way to distinguish a successfully completed, close-delimited response message from a partially received message interrupted by network failure, a server SHOULD generate encoding or length-delimited messages whenever possible.
```

Rack Proof enforces:

```text
A response with content to an HTTP/1.1 request is delimited by Content-Length or the chunked coding, not only by closing the connection.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-CONTENT-LENGTH-KNOWN

Requirement "HTTP-RESPONSE-CONTENT-LENGTH-KNOWN".

It is a "http" requirement at the "should" level.

"RFC 9110" section "8.6" says:

```text
Aside from the cases defined above, in the absence of Transfer-Encoding, an origin server SHOULD send a Content-Length header field when the content size is known prior to sending the complete header section.
```

"RFC 1945" section "10.4" says:

```text
Content-Length = "Content-Length" ":" 1*DIGIT An example is Content-Length: 3495 Applications should use this field to indicate the size of the Entity-Body to be transferred, regardless of the media type of the entity.
```

"RFC 1945" section "10.4" says:

```text
In HTTP, it should be used whenever the entity's length can be determined prior to being transferred.
```

Rack Proof enforces:

```text
When the application returns an Array body without content-length or transfer-encoding, the response that has content carries Content-Length: its size is known before the head is sent.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-ERROR-RESPONSE-EXPLANATION

Requirement "HTTP-ERROR-RESPONSE-EXPLANATION".

It is a "http" requirement at the "should" level.

"RFC 9110" section "15.5" says:

```text
Except when responding to a HEAD request, the server SHOULD send a representation containing an explanation of the error situation, and whether it is a temporary or permanent condition.
```

"RFC 9110" section "15.6" says:

```text
Except when responding to a HEAD request, the server SHOULD send a representation containing an explanation of the error situation, and whether it is a temporary or permanent condition.
```

"RFC 9110" section "15.6.6" says:

```text
The server SHOULD generate a representation for the 505 response that describes why that version is not supported and what other protocols are supported by that server.
```

"RFC 1945" section "9.4" says:

```text
Except when responding to a HEAD request, the server should include an entity containing an explanation of the error situation, and whether it is a temporary or permanent condition.
```

"RFC 1945" section "9.5" says:

```text
Except when responding to a HEAD request, the server should include an entity containing an explanation of the error situation, and whether it is a temporary or permanent condition.
```

"RFC 6585" section "4" says:

```text
The response representations SHOULD include details explaining the condition, and MAY include a Retry-After header indicating how long to wait before making a new request.
```

Rack Proof enforces:

```text
A 4xx or 5xx response the server writes itself, except to HEAD, carries content explaining the error.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-CONTENT-TYPE

Requirement "HTTP-RESPONSE-CONTENT-TYPE".

It is a "http" requirement at the "should" level.

"RFC 9110" section "8.3" says:

```text
An example of the field is Content-Type: text/html; charset=ISO-8859-4 A sender that generates a message containing content SHOULD generate a Content-Type header field in that message unless the intended media type of the enclosed representation is unknown to the sender.
```

"RFC 1945" section "7.2.1" says:

```text
Any HTTP/1.0 message containing an entity body should include a Content-Type header field defining the media type of that body.
```

Rack Proof enforces:

```text
A response the server writes itself with content carries a Content-Type field.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-1.0-RESPONSE-EMPTY-CONTENT-LENGTH

Requirement "HTTP-1.0-RESPONSE-EMPTY-CONTENT-LENGTH".

It is a "http" requirement at the "must" level.

"RFC 1945" section "7.2" says:

```text
All other responses must include an entity body or a Content-Length header field defined with a value of zero (0).
```

Rack Proof enforces:

```text
A response to an HTTP/1.0 request that may carry content (not to HEAD, not 1xx, 204 or 304) and carries none has Content-Length: 0.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-LIST-NO-EMPTY-ELEMENT

Requirement "HTTP-RESPONSE-LIST-NO-EMPTY-ELEMENT".

It is a "http" requirement at the "must" level.

"RFC 9110" section "5.6.1.1" says:

```text
In any production that uses the list construct, a sender MUST NOT generate empty list elements.
```

"RFC 1945" section "2.1" says:

```text
Therefore, where at least one element is required, at least one non-null element must be present.
```

Rack Proof enforces:

```text
A list-valued field the server generates (Connection, Transfer-Encoding, Upgrade, Allow, Vary) has no empty element.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-COMMON-FORM

Requirement "HTTP-RESPONSE-COMMON-FORM".

It is a "http" requirement at the "should" level.

"RFC 9110" section "5.6.3" says:

```text
For protocol elements where optional whitespace is preferred to improve readability, a sender SHOULD generate the optional whitespace as a single SP; otherwise, a sender SHOULD NOT generate optional whitespace except as needed to overwrite invalid or unwanted protocol elements during in-place message filtering.
```

"RFC 9110" section "5.6.3" says:

```text
A sender SHOULD generate RWS as a single SP.
```

"RFC 9110" section "5.6.4" says:

```text
A sender SHOULD NOT generate a quoted-pair in a comment except where necessary to quote parentheses ["(" and ")"] and backslash octets occurring within that comment.
```

"RFC 1945" section "2.1" says:

```text
However, applications should attempt to follow "common form" when generating HTTP constructs, since there exist some implementations that fail to accept anything beyond the common forms.
```

"RFC 6265" section "4.1.1" says:

```text
Servers SHOULD NOT send Set-Cookie headers that fail to conform to the following grammar: set-cookie-header = "Set-Cookie:" SP set-cookie-string set-cookie-string = cookie-pair *( ";" SP cookie-av ) cookie-pair = cookie-name "=" cookie-value cookie-name = token cookie-value = *cookie-octet / ( DQUOTE *cookie-octet DQUOTE ) cookie-octet = %x21 / %x23-2B / %x2D-3A / %x3C-5B / %x5D-7E ; US-ASCII characters excluding CTLs, ; whitespace DQUOTE, comma, semicolon, ; and backslash token = <token, defined in [RFC2616], Section 2.2> cookie-av = expires-av / max-age-av / domain-av / path-av / secure-av / httponly-av / extension-av expires-av = "Expires=" sane-cookie-date sane-cookie-date = <rfc1123-date, defined in [RFC2616], Section 3.3.1> max-age-av = "Max-Age=" non-zero-digit *DIGIT ; In practice, both expires-av and max-age-av ; are limited to dates representable by the ; user agent. non-zero-digit = %x31-39 ; digits 1 through 9 domain-av = "Domain=" domain-value domain-value = <subdomain> ; defined in [RFC1034], Section 3.5, as ; enhanced by [RFC1123], Section 2.1 path-av = "Path=" path-value path-value = <any CHAR except CTLs or ";"> secure-av = "Secure" httponly-av = "HttpOnly" extension-av = <any CHAR except CTLs or ";"> Note that some of the grammatical terms above reference documents that use different grammatical notations than this document (which uses ABNF from [RFC5234]).
```

Rack Proof enforces:

```text
A field line the server generates, and every Set-Cookie line, is name, colon, one SP and the value with no whitespace after it; a quoted-string the server generates uses a quoted-pair only for DQUOTE and backslash.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-HOP-FIELD-LISTED

Requirement "HTTP-RESPONSE-HOP-FIELD-LISTED".

It is a "http" requirement at the "must" level.

"RFC 9110" section "7.6.1" says:

```text
When a field aside from Connection is used to supply control information for or about the current connection, the sender MUST list the corresponding field name within the Connection header field.
```

"RFC 9110" section "7.8" says:

```text
The following is an example response to the above hypothetical request: HTTP/1.1 101 Switching Protocols Connection: upgrade Upgrade: websocket [... data stream switches to websocket with an appropriate response (as defined by new protocol) to the "GET /hello" request ...] A sender of Upgrade MUST also send an "Upgrade" connection option in the Connection header field (Section 7.6.1) to inform intermediaries not to forward this field.
```

Rack Proof enforces:

```text
A response with a Keep-Alive, Upgrade or Proxy-Connection field lists that field's name in its Connection field.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-CONNECTION-OPTION-HOP-ONLY

Requirement "HTTP-RESPONSE-CONNECTION-OPTION-HOP-ONLY".

It is a "http" requirement at the "must" level.

"RFC 9110" section "7.6.1" says:

```text
This includes but is not limited to: * Proxy-Connection (Appendix C.2.2 of [HTTP/1.1]) * Keep-Alive (Section 19.7.1 of [RFC2068]) * TE (Section 10.1.4) * Transfer-Encoding (Section 6.1 of [HTTP/1.1]) * Upgrade (Section 7.8) A sender MUST NOT send a connection option corresponding to a field that is intended for all recipients of the content.
```

Rack Proof enforces:

```text
The Connection field of a response names no field meant for every recipient of the content, such as Content-Type, Content-Length, Date, Cache-Control or Set-Cookie.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-405-ALLOW

Requirement "HTTP-RESPONSE-405-ALLOW".

It is a "http" requirement at the "must" level.

"RFC 9110" section "10.2.1" says:

```text
An origin server MUST generate an Allow header field in a 405 (Method Not Allowed) response and MAY do so in any other response.
```

"RFC 9110" section "15.5.6" says:

```text
The origin server MUST generate an Allow header field in a 405 response containing a list of the target resource's currently supported methods.
```

Rack Proof enforces:

```text
A 405 response the server writes itself carries an Allow field.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-401-CHALLENGE

Requirement "HTTP-RESPONSE-401-CHALLENGE".

It is a "http" requirement at the "must" level.

"RFC 9110" section "11.6.1" says:

```text
WWW-Authenticate = #challenge A server generating a 401 (Unauthorized) response MUST send a WWW-Authenticate header field containing at least one challenge.
```

"RFC 9110" section "15.5.2" says:

```text
The server generating a 401 response MUST send a WWW-Authenticate header field (Section 11.6.1) containing at least one challenge applicable to the target resource.
```

"RFC 1945" section "9.4" says:

```text
The response must include a WWW-Authenticate header field (Section 10.16) containing a challenge applicable to the requested resource.
```

"RFC 1945" section "10.16" says:

```text
The WWW-Authenticate response-header field must be included in 401 (unauthorized) response messages.
```

"RFC 1945" section "11" says:

```text
This response must include a WWW-Authenticate header field containing at least one challenge applicable to the requested resource. challenge = auth-scheme 1*SP realm *( "," auth-param ) realm = "realm" "=" realm-value realm-value = quoted-string The realm attribute (case-insensitive) is required for all authentication schemes which issue a challenge.
```

Rack Proof enforces:

```text
A 401 response the server writes itself carries a WWW-Authenticate field.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-UPGRADE-426

Requirement "HTTP-UPGRADE-426".

It is a "http" requirement at the "must" level.

"RFC 9110" section "7.8" says:

```text
A server that sends a 426 (Upgrade Required) response MUST send an Upgrade header field to indicate the acceptable protocols, in order of descending preference.
```

"RFC 9110" section "15.5.22" says:

```text
The server MUST send an Upgrade header field in a 426 response to indicate the required protocol(s) (Section 7.8).
```

Rack Proof enforces:

```text
A 426 response the server writes itself carries an Upgrade field.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-511-NOT-GENERATED

Requirement "HTTP-RESPONSE-511-NOT-GENERATED".

It is a "http" requirement at the "should" level.

"RFC 6585" section "6" says:

```text
The 511 status SHOULD NOT be generated by origin servers; it is intended for use by intercepting proxies that are interposed as a means of controlling access to the network.
```

Rack Proof enforces:

```text
The server, an origin server, writes no 511 response of its own.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-431-FIELD-NAMED

Requirement "HTTP-RESPONSE-431-FIELD-NAMED".

It is a "http" requirement at the "should" level.

"RFC 6585" section "5" says:

```text
In the latter case, the response representation SHOULD specify which header field was too large.
```

Rack Proof enforces:

```text
A 431 response the server writes when exactly one field line is longer than 8000 octets names that field in its content.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-ROLE-ELEMENTS

Requirement "HTTP-RESPONSE-ROLE-ELEMENTS".

It is a "http" requirement at the "must" level.

"RFC 9110" section "2.2" says:

```text
Within a given message, a sender MUST NOT generate protocol elements or syntax alternatives that are only allowed to be generated by participants in other roles (i.e., a role that the sender does not have for that message).
```

"RFC 9110" section "10.2.4" says:

```text
An origin server MAY generate a Server header field in its responses.
```

Rack Proof enforces:

```text
The server adds no field that only a client, an intermediary or a cache generates (Host, Expect, TE, Authorization, Cookie, Range, the If- fields, Via, Forwarded and the like) to a response.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-UPGRADE-101-HEADER

Requirement "HTTP-UPGRADE-101-HEADER".

It is a "http" requirement at the "must" level.

"RFC 9110" section "7.8" says:

```text
A server that sends a 101 (Switching Protocols) response MUST send an Upgrade header field to indicate the new protocol(s) to which the connection is being switched; if multiple protocol layers are being switched, the sender MUST list the protocols in layer-ascending order.
```

"RFC 9110" section "15.2.2" says:

```text
The server MUST generate an Upgrade header field in the response that indicates which protocol(s) will be in effect after this response.
```

Rack Proof enforces:

```text
Every 101 (Switching Protocols) response carries an Upgrade field naming the protocol switched to.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-UPGRADE-ONLY-OFFERED

Requirement "HTTP-UPGRADE-ONLY-OFFERED".

It is a "http" requirement at the "must" level.

"RFC 9110" section "7.8" says:

```text
A server MUST NOT switch to a protocol that was not indicated by the client in the corresponding request's Upgrade header field.
```

Rack Proof enforces:

```text
The server sends 101 only to switch to a protocol the request's Upgrade field offered.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-UPGRADE-EXPECT-CONTINUE

Requirement "HTTP-UPGRADE-EXPECT-CONTINUE".

It is a "http" requirement at the "must" level.

"RFC 9110" section "7.8" says:

```text
If a server receives both an Upgrade and an Expect header field with the "100-continue" expectation (Section 10.1.1), the server MUST send a 100 (Continue) response before sending a 101 (Switching Protocols) response.
```

Rack Proof enforces:

```text
When a request carries both Upgrade and Expect: 100-continue and the server answers 101, a 100 (Continue) response comes first.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-WEBSOCKET-EXTENSIONS-REQUESTED

Requirement "HTTP-WEBSOCKET-EXTENSIONS-REQUESTED".

It is a "http" requirement at the "must" level.

"RFC 6455" section "9" says:

```text
A server MUST NOT respond with any extension not requested by the client.
```

"RFC 6455" section "4.2.2" says:

```text
Extensions not listed by the client MUST NOT be listed.
```

Rack Proof enforces:

```text
A Sec-WebSocket-Extensions field the server adds names only extensions the request offered.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-TRAILER-FIELDS

Requirement "HTTP-RESPONSE-TRAILER-FIELDS".

It is a "http" requirement at the "must" level.

"RFC 9110" section "6.5.1" says:

```text
A sender MUST NOT generate a trailer field unless the sender knows the corresponding header field name's definition permits the field to be sent in trailers.
```

Rack Proof enforces:

```text
The trailer section of a chunked response carries no field used for framing, routing, authentication, response control or content format, such as Content-Length, Transfer-Encoding, Host, Content-Type, Set-Cookie or Date.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-TRAILER-DECLARED

Requirement "HTTP-RESPONSE-TRAILER-DECLARED".

It is a "http" requirement at the "should" level.

"RFC 9110" section "6.6.2" says:

```text
A sender that intends to generate one or more trailer fields in a message SHOULD generate a Trailer header field in the header section of that message to indicate which fields might be present in the trailers.
```

Rack Proof enforces:

```text
A chunked response that ends with trailer fields names each of them in a Trailer field of its header section.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-304-NO-ADDED-METADATA

Requirement "HTTP-RESPONSE-304-NO-ADDED-METADATA".

It is a "http" requirement at the "should" level.

"RFC 1945" section "9.3" says:

```text
Header fields contained in the response should only include information which is relevant to cache managers or which may have changed independently of the entity's Last-Modified date.
```

Rack Proof enforces:

```text
The server adds no representation metadata (Content-Type, Content-Encoding, Content-Language, Last-Modified) to a 304 response the application returned.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## HTTP-RESPONSE-CONTENT-LENGTH-304

Requirement "HTTP-RESPONSE-CONTENT-LENGTH-304".

It is a "http" requirement at the "must" level.

"RFC 9110" section "8.6" says:

```text
A server MAY send a Content-Length header field in a 304 (Not Modified) response to a conditional GET request (Section 15.4.5); a server MUST NOT send Content-Length in such a response unless its field value equals the decimal number of octets that would have been sent in the content of a 200 (OK) response to the same request.
```

Rack Proof enforces:

```text
A 304 response carries no Content-Length, or one equal to the length of the body the application returned, which is the content a 200 would have carried.
```

It is formalized by the Lean definition "RackProof.Rack.responseFor".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\nGET / HTTP/1.1\r\nHost: example.com\r\nIf-None-Match: *\r\n\r\n
```

The application answers with status 200 and then with status 304.

The oracle cites it.

## HTTP-RESPONSE-304-FIELDS

Requirement "HTTP-RESPONSE-304-FIELDS".

It is a "http" requirement at the "must" level.

"RFC 9110" section "15.4.5" says:

```text
The server generating a 304 response MUST generate any of the following header fields that would have been sent in a 200 (OK) response to the same request: * Content-Location, Date, ETag, and Vary * Cache-Control and Expires (see [CACHING]) Since the goal of a 304 response is to minimize information transfer when the recipient already has one or more cached representations, a sender SHOULD NOT generate representation metadata other than the above listed fields unless said metadata exists for the purpose of guiding cache updates (e.g., Last-Modified might be useful if the response does not have an ETag field).
```

Rack Proof enforces:

```text
A 304 response carries every Content-Location, Date, ETag, Vary, Cache-Control and Expires field the application returned, with the application's value.
```

It is formalized by the Lean definition "RackProof.Rack.responseFor".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The application answers with status 304 and no content.

The oracle cites it.

## HTTP-HEAD-SAME-FIELDS

Requirement "HTTP-HEAD-SAME-FIELDS".

It is a "http" requirement at the "should" level.

"RFC 9110" section "9.3.2" says:

```text
The server SHOULD send the same header fields in response to a HEAD request as it would have sent if the request method had been GET.
```

"RFC 9110" section "9.3.2" says:

```text
However, a server MAY omit header fields for which a value is determined only while generating the content.
```

"RFC 9112" section "6.1" says:

```text
Transfer-Encoding MAY be sent in a response to a HEAD request or in a 304 (Not Modified) response (Section 15.4.5 of [HTTP]) to a GET request, neither of which includes a message body, to indicate that the origin server would have applied a transfer coding to the message body if the request had been an unconditional GET.
```

"RFC 1945" section "8.2" says:

```text
The metainformation contained in the HTTP headers in response to a HEAD request should be identical to the information sent in response to a GET request.
```

Rack Proof enforces:

```text
When a GET and then a HEAD for the same target reach an application that answers both alike, the HEAD response carries the same field names as the GET response, except those determined while generating content (Content-Length, Transfer-Encoding) and Date.
```

It is formalized by the Lean definition "RackProof.Rack.sameFields".

It is formalized by the Lean definition "RackProof.Rack.judgeConnectionFuel".

A client sends these octets:

```text
GET /page HTTP/1.1\r\nHost: example.com\r\n\r\nHEAD /page HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

The comparison leaves out Content-Length, Transfer-Encoding and Date, which RFC 9110 lets a HEAD response omit or which change from one response to the next.

## HTTP-PERSISTENT-CONNECTIONS

Requirement "HTTP-PERSISTENT-CONNECTIONS".

It is a "http" requirement at the "should" level.

"RFC 9112" section "9.3" says:

```text
HTTP implementations SHOULD support persistent connections.
```

"RFC 9112" section "9.5" says:

```text
A server SHOULD sustain persistent connections, when possible, and allow the underlying transport's flow-control mechanisms to resolve temporary overloads rather than terminate connections with the expectation that clients will retry.
```

Rack Proof enforces:

```text
The server keeps a connection open after a response when nothing asks it to close: when the client has sent a further request on the connection, the server answers it rather than closing first. Closing instead is permitted, as RFC 9112 lets a connection close at any time, but goes against the recommendation.
```

It is formalized by the Lean definition "RackProof.Rack.afterRules".

It is formalized by the Lean definition "RackProof.Rack.judgeConnectionFuel".

A client sends these octets:

```text
GET /one HTTP/1.1\r\nHost: example.com\r\n\r\nGET /two HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Closing is permitted, so a server that closes instead of answering the second request is reported as not following a recommendation, never as failing.

## HTTP-CLOSE-ANNOUNCED

Requirement "HTTP-CLOSE-ANNOUNCED".

It is a "http" requirement at the "should" level.

"RFC 9110" section "10.1.1" says:

```text
* A server that responds with a final status code before reading the entire request content SHOULD indicate whether it intends to close the connection (e.g., see Section 9.6 of [HTTP/1.1]) or continue reading the request content.
```

"RFC 9112" section "9.6" says:

```text
A sender SHOULD send a Connection header field (Section 7.6.1 of [HTTP]) containing the "close" connection option when it intends to close a connection.
```

Rack Proof enforces:

```text
When the server closes the connection after a response, leaving a further request the client sent unanswered, that response carries the close connection option.
```

It is formalized by the Lean definition "RackProof.Rack.afterRules".

A client sends these octets:

```text
GET /one HTTP/1.1\r\nHost: example.com\r\n\r\nGET /two HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## HTTP-CLOSE-AFTER-CLOSE-SENT

Requirement "HTTP-CLOSE-AFTER-CLOSE-SENT".

It is a "http" requirement at the "must" level.

"RFC 9112" section "9.6" says:

```text
A server that sends a "close" connection option MUST initiate closure of the connection (see below) after it sends the response containing the "close" connection option.
```

Rack Proof enforces:

```text
After a response that carries the close connection option, the server closes the connection and sends nothing more on it.
```

It is formalized by the Lean definition "RackProof.Rack.afterRules".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

The harness keeps reading for a moment after a response that carries the close option, to see whether the connection closes.

## HTTP-CLIENT-CLOSE-HONORED

Requirement "HTTP-CLIENT-CLOSE-HONORED".

It is a "http" requirement at the "should" level.

"RFC 9112" section "9.5" says:

```text
Implementations SHOULD constantly monitor open connections for a received closure signal and respond to it as appropriate, since prompt closure of both sides of a connection enables allocated system resources to be reclaimed.
```

Rack Proof enforces:

```text
When the client closes its side of the connection after its last request, the server closes the connection once it has answered.
```

It is formalized by the Lean definition "RackProof.Rack.clientCloseRule".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Scenarios marked half_close make the client shut down its sending side after its last request.

## HTTP-LINGERING-CLOSE

Requirement "HTTP-LINGERING-CLOSE".

It is a "http" requirement at the "should" level.

"RFC 1945" section "9.4" says:

```text
Note: If the client is sending data, server implementations on TCP should be careful to ensure that the client acknowledges receipt of the packet(s) containing the response prior to closing the input connection.
```

Rack Proof enforces:

```text
When the server closes a connection on which the client sent octets it did not read, it closes in stages so that the connection is not reset: a reset can make the client lose the response.
```

It is formalized by the Lean definition "RackProof.Rack.resetRule".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

The harness records whether reading ended in a connection reset, and whether a response was then left incomplete.

## HTTP-EXPECT-CONTINUE

Requirement "HTTP-EXPECT-CONTINUE".

It is a "http" requirement at the "must" level.

"RFC 9110" section "10.1.1" says:

```text
* A server MAY omit sending a 100 (Continue) response if it has already received some or all of the content for the corresponding request, or if the framing indicates that there is no content.
```

"RFC 9110" section "10.1.1" says:

```text
* A server that sends a 100 (Continue) response MUST ultimately send a final status code, once it receives and processes the request content, unless the connection is closed prematurely.
```

"RFC 9110" section "10.1.1" says:

```text
Upon receiving an HTTP/1.1 (or later) request that has a method, target URI, and complete header section that contains a 100-continue expectation and an indication that request content will follow, an origin server MUST send either: * an immediate response with a final status code, if that status can be determined by examining just the method, target URI, and header fields, or * an immediate 100 (Continue) response to encourage the client to send the request content.
```

"RFC 9110" section "10.1.1" says:

```text
The origin server MUST NOT wait for the content before sending the 100 (Continue) response.
```

Rack Proof enforces:

```text
When an HTTP/1.1 request with Expect: 100-continue announces content and the client holds the content back after the head, the server answers without waiting for it: with 100 (Continue), or with a final response. After a 100, a final response follows once the content has been sent.
```

It is formalized by the Lean definition "RackProof.Rack.respond".

A client sends these octets:

```text
POST /upload HTTP/1.1\r\nHost: example.com\r\nContent-Length: 5\r\nExpect: 100-continue\r\n\r\nhello
```

The oracle cites it.

A scenario that holds the content back sends the head, waits for an answer, and only then sends the content; the harness records whether anything arrived while it waited.

## HTTP-EMPTY-AUTHORITY

Requirement "HTTP-EMPTY-AUTHORITY".

It is a "http" requirement at the "should" level.

"RFC 9112" section "3.3" says:

```text
If there is no Host header field or if its field value is empty or invalid, the target URI's authority component is empty.
```

"RFC 9112" section "3.3" says:

```text
If the target URI's authority component is empty and its URI scheme requires a non-empty authority (as is the case for "http" and "https"), the server can reject the request or determine whether a configured default applies that is consistent with the incoming connection's context.
```

Rack Proof enforces:

```text
A request whose target URI has an empty authority, because its Host field is empty or, for an HTTP/1.0 request whose target carries no authority, absent, may be refused with a 4xx status, or delivered with a default the server configures.
```

It is formalized by the Lean definition "RackProof.Rack.decide".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: \r\n\r\n
```

The oracle cites it.

The passage uses the plain-English "can" rather than a key word of RFC 2119; Rack Proof reads it as a permission, which makes it a should-level requirement.

## HTTP-URI-NORMALIZATION

Requirement "HTTP-URI-NORMALIZATION".

It is a "http" requirement at the "should" level.

"RFC 9110" section "4.2.3" says:

```text
For example, the following three URIs are equivalent: http://example.com:80/~smith/home.html http://EXAMPLE.com/%7Esmith/home.html http://EXAMPLE.com:/%7esmith/home.html Two HTTP URIs that are equivalent after normalization (using any method) can be assumed to identify the same resource, and any HTTP component MAY perform normalization.
```

"RFC 3986" section "6.2.2" says:

```text
Implementations may use logic based on the definitions provided by this specification to reduce the probability of false negatives.
```

"RFC 3986" section "6.2.2.1" says:

```text
For all URIs, the hexadecimal digits within a percent-encoding triplet (e.g., "%3a" versus "%3A") are case-insensitive and therefore should be normalized to use uppercase letters for the digits A-F. When a URI uses components of the generic syntax, the component syntax equivalence rules always apply; namely, that the scheme and host are case-insensitive and therefore should be normalized to lowercase.
```

"RFC 3986" section "6.2.2.2" says:

```text
These URIs should be normalized by decoding any percent-encoded octet that corresponds to an unreserved character, as described in Section 2.3.
```

"RFC 3986" section "6.2.2.3" says:

```text
URI normalizers should remove dot-segments by applying the remove_dot_segments algorithm to the path, as described in Section 5.2.4.
```

"RFC 3986" section "6.2.3" says:

```text
Likewise, an explicit ":port", for which the port is empty or the default for the scheme, is equivalent to one where the port and its ":" delimiter are elided and thus should be removed by scheme-based normalization.
```

"RFC 3986" section "3.2.2" says:

```text
Although host is case-insensitive, producers and normalizers should use lowercase for registered names and hexadecimal addresses for the sake of uniformity, while only using uppercase letters for percent-encodings.
```

"RFC 3986" section "3.2.3" says:

```text
URI producers and normalizers should omit the port component and its ":" delimiter if port is empty or if its value would be the same as that of the scheme's default.
```

Rack Proof enforces:

```text
A server may normalize the request-target before it delivers it, as RFC 3986 section 6.2.2 describes: PATH_INFO and QUERY_STRING may hold the target with percent-encoded hexadecimal digits in uppercase and percent-encoded unreserved characters decoded, PATH_INFO also with its dot-segments removed, and HTTP_HOST for an absolute-form target may hold the host in lowercase without an empty or default port.
```

It is formalized by the Lean definition "RackProof.Rack.pathVariants".

It is formalized by the Lean definition "RackProof.Rack.queryVariants".

It is formalized by the Lean definition "RackProof.Rack.removeDotSegments".

A client sends these octets:

```text
GET /a/./%7euser HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

A server that delivers the target as written also passes: normalizing is a permission, never a duty.

## HTTP-SET-COOKIE-NOT-FOLDED

Requirement "HTTP-SET-COOKIE-NOT-FOLDED".

It is a "http" requirement at the "should" level.

"RFC 6265" section "3" says:

```text
Origin servers SHOULD NOT fold multiple Set-Cookie header fields into a single header field.
```

Rack Proof enforces:

```text
When the application returns several Set-Cookie values, the response carries one Set-Cookie field line for each: the server does not fold them into one.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules; it applies when the application returns more than one Set-Cookie value.

## HTTP-WEBSOCKET-SUBPROTOCOL-NOT-ADDED

Requirement "HTTP-WEBSOCKET-SUBPROTOCOL-NOT-ADDED".

It is a "http" requirement at the "must" level.

"RFC 6455" section "4.2.2" says:

```text
The absence of such a field is equivalent to the null value (meaning that if the server does not wish to agree to one of the suggested subprotocols, it MUST NOT send back a |Sec-WebSocket-Protocol| header field in its response).
```

Rack Proof enforces:

```text
The server adds no Sec-WebSocket-Protocol field the application did not return: choosing a subprotocol is the application's.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules.

## HTTP-PRECONDITION-FIELDS-DELIVERED

Requirement "HTTP-PRECONDITION-FIELDS-DELIVERED".

It is a "http" requirement at the "must" level.

"RFC 9110" section "13.1.1" says:

```text
When an origin server receives a request that selects a representation and that request includes an If-Match header field, the origin server MUST evaluate the If-Match condition per Section 13.2 prior to performing the method.
```

"RFC 9110" section "13.1.2" says:

```text
When an origin server receives a request that selects a representation and that request includes an If-None-Match header field, the origin server MUST evaluate the If-None-Match condition per Section 13.2 prior to performing the method.
```

"RFC 9110" section "13.1.4" says:

```text
When an origin server receives a request that selects a representation and that request includes an If-Unmodified-Since header field without an If-Match header field, the origin server MUST evaluate the If-Unmodified-Since condition per Section 13.2 prior to performing the method.
```

"RFC 9110" section "13.1.5" says:

```text
A server that receives an If-Range header field on a Range request MUST evaluate the condition per Section 13.2 prior to performing the method.
```

Rack Proof enforces:

```text
A delivered request that carries If-Match, If-None-Match, If-Unmodified-Since or If-Range has HTTP_IF_MATCH, HTTP_IF_NONE_MATCH, HTTP_IF_UNMODIFIED_SINCE or HTTP_IF_RANGE in its environment. Under Rack the application is the part of the origin server that evaluates the condition, so the server must not drop the field; the value it holds is held to RACK-ENV-HTTP-FIELDS like any other field's.
```

It is formalized by the Lean definition "RackProof.Rack.preconditionFields".

It is formalized by the Lean definition "RackProof.Rack.expectations".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\nIf-None-Match: *\r\n\r\n
```

The oracle cites it.

The server's part of evaluating a precondition is to hand the field to the application, which is the part of the origin server that knows the selected representation.
