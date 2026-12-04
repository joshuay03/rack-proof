# HTTP Request Line and Targets

Rules governing the start line of an HTTP/1.0 or HTTP/1.1 request: line terminators, whitespace, methods, request-target forms (origin, absolute, authority, asterisk), URI syntax, and HTTP version handling.

| Requirement | Level | Summary |
| --- | --- | --- |
| [`HTTP-LINE-TERMINATOR`](#http-line-terminator) | MUST | A CR without LF is rejected or read as SP. An LF without CR is rejected, read as a line terminator, or read as SP. Ne... |
| [`HTTP-LEADING-EMPTY-LINE`](#http-leading-empty-line) | SHOULD | Empty lines before the request line are ignored, or the request is rejected. |
| [`HTTP-REQUEST-LINE-WHITESPACE`](#http-request-line-whitespace) | SHOULD | A request line whose three components are separated or surrounded by other whitespace is rejected, with 400 or a 301 ... |
| [`HTTP-1.0-REQUEST-LINE-TOLERANT`](#http-1.0-request-line-tolerant) | SHOULD | An HTTP/1.0 request line that differs from the grammar only in its whitespace is accepted as the request it reads as.... |
| [`HTTP-REQUEST-LINE-8000`](#http-request-line-8000) | SHOULD | A request line of more than 1024 and at most 8000 octets, which the recommendation says every recipient should suppor... |
| [`HTTP-TARGET-TOO-LONG`](#http-target-too-long) | MUST | A server that refuses a request because its request-target is too long answers 414. |
| [`HTTP-METHOD-NOT-IMPLEMENTED`](#http-method-not-implemented) | SHOULD | A server that declines a request method answers 501, or 405 for a method it knows but does not allow. |
| [`HTTP-VERSION-MAJOR`](#http-version-major) | SHOULD | A request in HTTP/1 syntax that names a major version other than 1 is answered with an error and not delivered to the... |
| [`HTTP-VERSION-MINOR`](#http-version-minor) | SHOULD | A request naming HTTP/1.2 or higher is processed as HTTP/1.1, or refused. |
| [`HTTP-REQUEST-TARGET-INVALID`](#http-request-target-invalid) | SHOULD | A request whose request-target is invalid is answered with 400 or a 301 redirect, and is not autocorrected and proces... |
| [`HTTP-TARGET-ABSOLUTE-FORM`](#http-target-absolute-form) | MUST | A request with an http or https URI as its request-target is delivered to the application. |
| [`HTTP-URI-EMPTY-HOST`](#http-uri-empty-host) | MUST | A request whose request-target is an http or https URI with an empty host (http:///x, http://:80/x, http://u@/x) is r... |
| [`HTTP-EMPTY-AUTHORITY`](#http-empty-authority) | SHOULD | A request whose target URI has an empty authority, because its Host field is empty or, for an HTTP/1.0 request whose ... |
| [`HTTP-TARGET-USERINFO`](#http-target-userinfo) | SHOULD | A request whose absolute-form request-target carries userinfo (http://u:p@host/) is treated as an error: answered wit... |
| [`HTTP-URI-NORMALIZATION`](#http-uri-normalization) | SHOULD | A server may normalize the request-target before it delivers it, as RFC 3986 section 6.2.2 describes: PATH_INFO and Q... |
| [`HTTP-CONNECT-PORT`](#http-connect-port) | MUST | A CONNECT request whose target has an empty or invalid port is not delivered to the application, and the response is ... |
| [`HTTP-CONNECT-RESPONSE`](#http-connect-response) | MUST | A 2xx response to a CONNECT request carries no Content-Length or Transfer-Encoding field. |
| [`HTTP-CONNECT-REJECT-CLOSE`](#http-connect-reject-close) | MUST | When a CONNECT request is not answered with a 2xx status, whether the server refuses it or the application answers ot... |

## HTTP-LINE-TERMINATOR

*MUST · RFC 9112 §2.2, RFC 9110 §5.5, RFC 9110 §2.4*

> Although the line terminator for the start-line and fields is the sequence CRLF, a recipient MAY recognize a single LF as a line terminator and ignore any preceding CR.

> A recipient of such a bare CR MUST consider that element to be invalid or replace each bare CR with SP before processing the element or forwarding the message.

> Field values containing CR, LF, or NUL characters are invalid and dangerous, due to the varying ways that implementations might parse and interpret those characters; a recipient of CR, LF, or NUL within a field value MUST either reject the message or replace each of those characters with SP before further processing or forwarding of that message.

> Unless noted otherwise, a recipient MAY attempt to recover a usable protocol element from an invalid construct.

A CR without LF is rejected or read as SP. An LF without CR is rejected, read as a line terminator, or read as SP. Neither is ever delivered as part of a value.

The strict scanner recognizes CRLF only (`scan_sound`). For anything else the oracle offers the alternatives the passages allow.

A client sends these octets:

```text
GET / HTTP/1.1\nHost: example.com\n\n
```

The oracle cites "HTTP-LINE-TERMINATOR".

## HTTP-LEADING-EMPTY-LINE

*SHOULD · RFC 9112 §2.2, RFC 9110 §2.4*

> In the interest of robustness, a server that is expecting to receive and parse a request-line SHOULD ignore at least one empty line (CRLF) received prior to the request-line.

> Unless noted otherwise, a recipient MAY attempt to recover a usable protocol element from an invalid construct.

Empty lines before the request line are ignored, or the request is rejected.

A client sends these octets:

```text
\r\nGET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-LEADING-EMPTY-LINE".

## HTTP-REQUEST-LINE-WHITESPACE

*SHOULD · RFC 9112 §3, RFC 9112 §3.2, RFC 9110 §2.4*

> Although the request-line grammar rule requires that each of the component elements be separated by a single SP octet, recipients MAY instead parse on whitespace-delimited word boundaries and, aside from the CRLF terminator, treat any form of whitespace as the SP separator while ignoring preceding or trailing whitespace; such whitespace includes one or more of the following octets: SP, HTAB, VT (%x0B), FF (%x0C), or bare CR.

> Recipients of an invalid request-line SHOULD respond with either a 400 (Bad Request) error or a 301 (Moved Permanently) redirect with the request-target properly encoded.

> Unless noted otherwise, a recipient MAY attempt to recover a usable protocol element from an invalid construct.

A request line whose three components are separated or surrounded by other whitespace is rejected, with 400 or a 301 redirect recommended, or parsed on whitespace-delimited word boundaries.

A client sends these octets:

```text
GET  /  HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-REQUEST-LINE-WHITESPACE".

## HTTP-1.0-REQUEST-LINE-TOLERANT

*SHOULD · RFC 1945 §B*

> Clients should be tolerant in parsing the Status-Line and servers tolerant when parsing the Request-Line.

> In particular, they should accept any amount of SP or HT characters between fields, even though only a single SP is required.

An HTTP/1.0 request line that differs from the grammar only in its whitespace is accepted as the request it reads as. Rejecting it is permitted by RFC 9112 but goes against RFC 1945's recommendation.

A client sends these octets:

```text
GET  /path HTTP/1.0\r\n\r\n
```

The oracle cites "HTTP-1.0-REQUEST-LINE-TOLERANT".

## HTTP-REQUEST-LINE-8000

*SHOULD · RFC 9110 §4.1, RFC 9112 §3*

> It is RECOMMENDED that all senders and recipients support, at a minimum, URIs with lengths of 8000 octets in protocol elements.

> It is RECOMMENDED that all HTTP senders and recipients support, at a minimum, request-line lengths of 8000 octets.

A request line of more than 1024 and at most 8000 octets, which the recommendation says every recipient should support, is delivered. Refusing it with an error status, as a server that limits request lines may, goes against the recommendation.

The oracle takes a refusal of a request line longer than 1024 octets as a length limit; a shorter line is taken to be refused for some other reason, which the general rules judge.

A client sends these octets:

```text
GET /aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-REQUEST-LINE-8000".

## HTTP-TARGET-TOO-LONG

*MUST · RFC 9112 §3*

> A server that receives a request-target longer than any URI it wishes to parse MUST respond with a 414 (URI Too Long) status code (see Section 15.5.15 of [HTTP]).

A server that refuses a request because its request-target is too long answers 414.

A client sends these octets:

```text
GET /aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-TARGET-TOO-LONG".

## HTTP-METHOD-NOT-IMPLEMENTED

*SHOULD · RFC 9110 §9.1, RFC 9112 §3, RFC 1945 §5.1.1*

> An origin server that receives a request method that is unrecognized or not implemented SHOULD respond with the 501 (Not Implemented) status code.

> A server that receives a method longer than any that it implements SHOULD respond with a 501 (Not Implemented) status code.

> Servers should return the status code 501 (not implemented) if the method is unrecognized or not implemented.

A server that declines a request method answers 501, or 405 for a method it knows but does not allow.

A client sends these octets:

```text
BREW / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-METHOD-NOT-IMPLEMENTED".

## HTTP-VERSION-MAJOR

*SHOULD · RFC 9110 §15.6.6, RFC 9110 §6.2*

> The 505 (HTTP Version Not Supported) status code indicates that the server does not support, or refuses to support, the major version of HTTP that was used in the request message.

> A server can send a 505 (HTTP Version Not Supported) response if it wishes, for any reason, to refuse service of the client's major protocol version.

A request in HTTP/1 syntax that names a major version other than 1 is answered with an error and not delivered to the application.

A client sends these octets:

```text
GET / HTTP/2.0\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-VERSION-MAJOR".

## HTTP-VERSION-MINOR

*SHOULD · RFC 9110 §6.2*

> A recipient that receives a message with a major version number that it implements and a minor version number higher than what it implements SHOULD process the message as if it were in the highest minor version within that major version to which the recipient is conformant.

A request naming HTTP/1.2 or higher is processed as HTTP/1.1, or refused.

A client sends these octets:

```text
GET / HTTP/1.2\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-VERSION-MINOR".

## HTTP-REQUEST-TARGET-INVALID

*SHOULD · RFC 9112 §3.2, RFC 3986 §3.2, RFC 9112 §2.2, RFC 3986 §3, RFC 3986 §3.2.2, RFC 3986 §3.2.3*

> Recipients of an invalid request-line SHOULD respond with either a 400 (Bad Request) error or a 301 (Moved Permanently) redirect with the request-target properly encoded.

> A recipient SHOULD NOT attempt to autocorrect and then process the request without a redirect, since the invalid request-line might be deliberately crafted to bypass security filters along the request chain.

> The authority component is preceded by a double slash ("//") and is terminated by the next slash ("/"), question mark ("?"), or number sign ("#") character, or by the end of the URI. authority = [ userinfo "@" ] host [ ":" port ] URI producers and normalizers should omit the ":" delimiter that separates host from port if the port component is empty.

> A recipient MUST parse an HTTP message as a sequence of octets in an encoding that is a superset of US-ASCII [USASCII].

> URI = scheme ":" hier-part [ "?" query ] [ "#" fragment ] hier-part = "//" authority path-abempty / path-absolute / path-rootless / path-empty The scheme and path components are required, though the path may be empty (no characters).

> When authority is present, the path must either be empty or begin with a slash ("/") character.

> If a URI contains an authority component, then the path component must either be empty or begin with a slash ("/") character.

> Non-ASCII characters must first be encoded according to UTF-8 [STD63], and then each octet of the corresponding UTF-8 sequence must be percent-encoded to be represented as URI characters.

> The port subcomponent of authority is designated by an optional port number in decimal following the host and delimited from it by a single colon (":") character. port = *DIGIT A scheme may define a default port.

A request whose request-target is invalid is answered with 400 or a 301 redirect, and is not autocorrected and processed.

A client sends these octets:

```text
GET /page#fragment HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-REQUEST-TARGET-INVALID".

## HTTP-TARGET-ABSOLUTE-FORM

*MUST · RFC 9112 §3.2.2, RFC 3986 §3.2, RFC 3986 §3*

> A server MUST accept the absolute-form in requests even though most HTTP/1.1 clients will only send the absolute-form to a proxy.

> When an origin server receives a request with an absolute-form of request-target, the origin server MUST ignore the received Host header field (if any) and instead use the host information of the request-target.

> The authority component is preceded by a double slash ("//") and is terminated by the next slash ("/"), question mark ("?"), or number sign ("#") character, or by the end of the URI. authority = [ userinfo "@" ] host [ ":" port ] URI producers and normalizers should omit the ":" delimiter that separates host from port if the port component is empty.

> URI = scheme ":" hier-part [ "?" query ] [ "#" fragment ] hier-part = "//" authority path-abempty / path-absolute / path-rootless / path-empty The scheme and path components are required, though the path may be empty (no characters).

A request with an http or https URI as its request-target is delivered to the application.

The authority of the target is a permitted value of HTTP_HOST besides the Host field's own value.

A client sends these octets:

```text
GET http://example.org/a?b HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-TARGET-ABSOLUTE-FORM".

## HTTP-URI-EMPTY-HOST

*MUST · RFC 9110 §4.2.1, RFC 9110 §4.2.2*

> A recipient that processes such a URI reference MUST reject it as invalid.

> A recipient that processes such a URI reference MUST reject it as invalid.

A request whose request-target is an http or https URI with an empty host (http:///x, http://:80/x, http://u@/x) is rejected as invalid and not delivered to the application; 400 is recommended.

A client sends these octets:

```text
GET http://:80/x HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-URI-EMPTY-HOST".

## HTTP-EMPTY-AUTHORITY

*SHOULD · RFC 9112 §3.3*

> If there is no Host header field or if its field value is empty or invalid, the target URI's authority component is empty.

> If the target URI's authority component is empty and its URI scheme requires a non-empty authority (as is the case for "http" and "https"), the server can reject the request or determine whether a configured default applies that is consistent with the incoming connection's context.

A request whose target URI has an empty authority, because its Host field is empty or, for an HTTP/1.0 request whose target carries no authority, absent, may be refused with a 4xx status, or delivered with a default the server configures.

The passage uses the plain-English "can" rather than a key word of RFC 2119; Rack Proof reads it as a permission, which makes it a should-level requirement.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: \r\n\r\n
```

The oracle cites "HTTP-EMPTY-AUTHORITY".

## HTTP-TARGET-USERINFO

*SHOULD · RFC 9110 §4.2.4, RFC 3986 §3.1, RFC 3986 §3.2.1, RFC 3986 §7.5*

> Before making use of an "http" or "https" URI reference received from an untrusted source, a recipient SHOULD parse for userinfo and treat its presence as an error; it is likely being used to obscure the authority for the sake of phishing attacks.

> When presented with a URI that violates one or more scheme-specific restrictions, the scheme-specific resolution process should flag the reference as an error rather than ignore the unused parts; doing so reduces the number of equivalent URIs and helps detect abuses of the generic syntax, which might indicate that the URI has been constructed to mislead the user (Section 7.6).

> Applications may choose to ignore or reject such data when it is received as part of a reference and should reject the storage of such data in unencrypted form.

> A password appearing within the userinfo component is deprecated and should be considered an error (or simply ignored) except in those rare cases where the 'password' parameter is intended to be public.

A request whose absolute-form request-target carries userinfo (http://u:p@host/) is treated as an error: answered with 400 and not delivered. Delivering it, with the userinfo dropped from the authority, is permitted but goes against the recommendation.

A client sends these octets:

```text
GET http://user:pass@example.com/x HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-TARGET-USERINFO".

## HTTP-URI-NORMALIZATION

*SHOULD · RFC 9110 §4.2.3, RFC 3986 §6.2.2, RFC 3986 §6.2.2.1, RFC 3986 §6.2.2.2, RFC 3986 §6.2.2.3, RFC 3986 §6.2.3, RFC 3986 §3.2.2, RFC 3986 §3.2.3*

> For example, the following three URIs are equivalent: http://example.com:80/~smith/home.html http://EXAMPLE.com/%7Esmith/home.html http://EXAMPLE.com:/%7esmith/home.html Two HTTP URIs that are equivalent after normalization (using any method) can be assumed to identify the same resource, and any HTTP component MAY perform normalization.

> Implementations may use logic based on the definitions provided by this specification to reduce the probability of false negatives.

> For all URIs, the hexadecimal digits within a percent-encoding triplet (e.g., "%3a" versus "%3A") are case-insensitive and therefore should be normalized to use uppercase letters for the digits A-F. When a URI uses components of the generic syntax, the component syntax equivalence rules always apply; namely, that the scheme and host are case-insensitive and therefore should be normalized to lowercase.

> These URIs should be normalized by decoding any percent-encoded octet that corresponds to an unreserved character, as described in Section 2.3.

> URI normalizers should remove dot-segments by applying the remove_dot_segments algorithm to the path, as described in Section 5.2.4.

> Likewise, an explicit ":port", for which the port is empty or the default for the scheme, is equivalent to one where the port and its ":" delimiter are elided and thus should be removed by scheme-based normalization.

> Although host is case-insensitive, producers and normalizers should use lowercase for registered names and hexadecimal addresses for the sake of uniformity, while only using uppercase letters for percent-encodings.

> URI producers and normalizers should omit the port component and its ":" delimiter if port is empty or if its value would be the same as that of the scheme's default.

A server may normalize the request-target before it delivers it, as RFC 3986 section 6.2.2 describes: PATH_INFO and QUERY_STRING may hold the target with percent-encoded hexadecimal digits in uppercase and percent-encoded unreserved characters decoded, PATH_INFO also with its dot-segments removed, and HTTP_HOST for an absolute-form target may hold the host in lowercase without an empty or default port.

A server that delivers the target as written also passes: normalizing is a permission, never a duty.

A client sends these octets:

```text
GET /a/./%7euser HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-URI-NORMALIZATION".

## HTTP-CONNECT-PORT

*MUST · RFC 9110 §9.3.6*

> For example, CONNECT server.example.com:80 HTTP/1.1 Host: server.example.com A server MUST reject a CONNECT request that targets an empty or invalid port number, typically by responding with a 400 (Bad Request) status code.

A CONNECT request whose target has an empty or invalid port is not delivered to the application, and the response is an error.

A client sends these octets:

```text
CONNECT example.com: HTTP/1.1\r\nHost: example.com:\r\n\r\n
```

The oracle cites "HTTP-CONNECT-PORT".

## HTTP-CONNECT-RESPONSE

*MUST · RFC 9110 §9.3.6, RFC 9110 §8.6, RFC 9112 §6.1*

> A server MUST NOT send any Transfer-Encoding or Content-Length header fields in a 2xx (Successful) response to CONNECT.

> A server MUST NOT send a Content-Length header field in any 2xx (Successful) response to a CONNECT request (Section 9.3.6).

> A server MUST NOT send a Transfer-Encoding header field in any 2xx (Successful) response to a CONNECT request (Section 9.3.6 of [HTTP]).

A 2xx response to a CONNECT request carries no Content-Length or Transfer-Encoding field.

After a 2xx response to CONNECT the connection is a tunnel, so nothing that follows on it is judged as a request.

A client sends these octets:

```text
CONNECT example.com:443 HTTP/1.1\r\nHost: example.com:443\r\n\r\n
```

The oracle cites "HTTP-CONNECT-RESPONSE".

## HTTP-CONNECT-REJECT-CLOSE

*MUST · RFC 9931 §8*

> As a mitigation, proxy servers MUST close the underlying connection when rejecting a CONNECT request without processing any further requests on that connection.

> As a performance optimization, proxy servers MAY disable this mitigation if the client is known to wait for a 2xx (Successful) response before forwarding untrusted TCP payload data (i.e., complying with item 1 above).

When a CONNECT request is not answered with a 2xx status, whether the server refuses it or the application answers otherwise, the server closes the connection after the response and processes nothing further on it.

RFC 9931 states the rule for proxy servers. A Rack server that hands CONNECT to its application can act as one, and the rule's reason, that octets after a refused CONNECT may be a tunnel's payload rather than a request, holds for any server.

A client sends these octets:

```text
CONNECT example.com: HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-CONNECT-REJECT-CLOSE".
