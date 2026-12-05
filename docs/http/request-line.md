# HTTP Request Line and Targets

Rules governing the start line of an HTTP/1.0 or HTTP/1.1 request: line terminators, whitespace, methods, request-target forms (origin, absolute, authority, asterisk), URI syntax, and HTTP version handling.

## HTTP-LINE-TERMINATOR

*MUST · RFC 9112 §2.2, RFC 9110 §5.5, RFC 9110 §2.4*

> Although the line terminator for the start-line and fields is the sequence CRLF, a recipient MAY recognize a single LF as a line terminator and ignore any preceding CR.

> A recipient of such a bare CR MUST consider that element to be invalid or replace each bare CR with SP before processing the element or forwarding the message.

> Field values containing CR, LF, or NUL characters are invalid and dangerous, due to the varying ways that implementations might parse and interpret those characters; a recipient of CR, LF, or NUL within a field value MUST either reject the message or replace each of those characters with SP before further processing or forwarding of that message.

> Unless noted otherwise, a recipient MAY attempt to recover a usable protocol element from an invalid construct.

## HTTP-LEADING-EMPTY-LINE

*SHOULD · RFC 9112 §2.2, RFC 9110 §2.4*

> In the interest of robustness, a server that is expecting to receive and parse a request-line SHOULD ignore at least one empty line (CRLF) received prior to the request-line.

> Unless noted otherwise, a recipient MAY attempt to recover a usable protocol element from an invalid construct.

## HTTP-REQUEST-LINE-WHITESPACE

*SHOULD · RFC 9112 §3, RFC 9112 §3.2, RFC 9110 §2.4*

> Although the request-line grammar rule requires that each of the component elements be separated by a single SP octet, recipients MAY instead parse on whitespace-delimited word boundaries and, aside from the CRLF terminator, treat any form of whitespace as the SP separator while ignoring preceding or trailing whitespace; such whitespace includes one or more of the following octets: SP, HTAB, VT (%x0B), FF (%x0C), or bare CR.

> Recipients of an invalid request-line SHOULD respond with either a 400 (Bad Request) error or a 301 (Moved Permanently) redirect with the request-target properly encoded.

> Unless noted otherwise, a recipient MAY attempt to recover a usable protocol element from an invalid construct.

## HTTP-1.0-REQUEST-LINE-TOLERANT

*SHOULD · RFC 1945 §B*

> Clients should be tolerant in parsing the Status-Line and servers tolerant when parsing the Request-Line.

> In particular, they should accept any amount of SP or HT characters between fields, even though only a single SP is required.

## HTTP-REQUEST-LINE-8000

*SHOULD · RFC 9110 §4.1, RFC 9112 §3*

> It is RECOMMENDED that all senders and recipients support, at a minimum, URIs with lengths of 8000 octets in protocol elements.

> It is RECOMMENDED that all HTTP senders and recipients support, at a minimum, request-line lengths of 8000 octets.

## HTTP-TARGET-TOO-LONG

*MUST · RFC 9112 §3*

> A server that receives a request-target longer than any URI it wishes to parse MUST respond with a 414 (URI Too Long) status code (see Section 15.5.15 of [HTTP]).

## HTTP-METHOD-NOT-IMPLEMENTED

*SHOULD · RFC 9110 §9.1, RFC 9112 §3, RFC 1945 §5.1.1*

> An origin server that receives a request method that is unrecognized or not implemented SHOULD respond with the 501 (Not Implemented) status code.

> A server that receives a method longer than any that it implements SHOULD respond with a 501 (Not Implemented) status code.

> Servers should return the status code 501 (not implemented) if the method is unrecognized or not implemented.

## HTTP-VERSION-MAJOR

*SHOULD · RFC 9110 §15.6.6, RFC 9110 §6.2*

> The 505 (HTTP Version Not Supported) status code indicates that the server does not support, or refuses to support, the major version of HTTP that was used in the request message.

> A server can send a 505 (HTTP Version Not Supported) response if it wishes, for any reason, to refuse service of the client's major protocol version.

## HTTP-VERSION-MINOR

*SHOULD · RFC 9110 §6.2*

> A recipient that receives a message with a major version number that it implements and a minor version number higher than what it implements SHOULD process the message as if it were in the highest minor version within that major version to which the recipient is conformant.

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

## HTTP-TARGET-ABSOLUTE-FORM

*MUST · RFC 9112 §3.2.2, RFC 3986 §3.2, RFC 3986 §3*

> A server MUST accept the absolute-form in requests even though most HTTP/1.1 clients will only send the absolute-form to a proxy.

> When an origin server receives a request with an absolute-form of request-target, the origin server MUST ignore the received Host header field (if any) and instead use the host information of the request-target.

> The authority component is preceded by a double slash ("//") and is terminated by the next slash ("/"), question mark ("?"), or number sign ("#") character, or by the end of the URI. authority = [ userinfo "@" ] host [ ":" port ] URI producers and normalizers should omit the ":" delimiter that separates host from port if the port component is empty.

> URI = scheme ":" hier-part [ "?" query ] [ "#" fragment ] hier-part = "//" authority path-abempty / path-absolute / path-rootless / path-empty The scheme and path components are required, though the path may be empty (no characters).

## HTTP-URI-EMPTY-HOST

*MUST · RFC 9110 §4.2.1, RFC 9110 §4.2.2*

> A recipient that processes such a URI reference MUST reject it as invalid.

> A recipient that processes such a URI reference MUST reject it as invalid.

## HTTP-EMPTY-AUTHORITY

*SHOULD · RFC 9112 §3.3*

> If there is no Host header field or if its field value is empty or invalid, the target URI's authority component is empty.

> If the target URI's authority component is empty and its URI scheme requires a non-empty authority (as is the case for "http" and "https"), the server can reject the request or determine whether a configured default applies that is consistent with the incoming connection's context.

## HTTP-TARGET-USERINFO

*SHOULD · RFC 9110 §4.2.4, RFC 3986 §3.1, RFC 3986 §3.2.1, RFC 3986 §7.5*

> Before making use of an "http" or "https" URI reference received from an untrusted source, a recipient SHOULD parse for userinfo and treat its presence as an error; it is likely being used to obscure the authority for the sake of phishing attacks.

> When presented with a URI that violates one or more scheme-specific restrictions, the scheme-specific resolution process should flag the reference as an error rather than ignore the unused parts; doing so reduces the number of equivalent URIs and helps detect abuses of the generic syntax, which might indicate that the URI has been constructed to mislead the user (Section 7.6).

> Applications may choose to ignore or reject such data when it is received as part of a reference and should reject the storage of such data in unencrypted form.

> A password appearing within the userinfo component is deprecated and should be considered an error (or simply ignored) except in those rare cases where the 'password' parameter is intended to be public.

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

## HTTP-CONNECT-PORT

*MUST · RFC 9110 §9.3.6*

> For example, CONNECT server.example.com:80 HTTP/1.1 Host: server.example.com A server MUST reject a CONNECT request that targets an empty or invalid port number, typically by responding with a 400 (Bad Request) status code.

## HTTP-CONNECT-RESPONSE

*MUST · RFC 9110 §9.3.6, RFC 9110 §8.6, RFC 9112 §6.1*

> A server MUST NOT send any Transfer-Encoding or Content-Length header fields in a 2xx (Successful) response to CONNECT.

> A server MUST NOT send a Content-Length header field in any 2xx (Successful) response to a CONNECT request (Section 9.3.6).

> A server MUST NOT send a Transfer-Encoding header field in any 2xx (Successful) response to a CONNECT request (Section 9.3.6 of [HTTP]).

## HTTP-CONNECT-REJECT-CLOSE

*MUST · RFC 9931 §8*

> As a mitigation, proxy servers MUST close the underlying connection when rejecting a CONNECT request without processing any further requests on that connection.

> As a performance optimization, proxy servers MAY disable this mitigation if the client is known to wait for a 2xx (Successful) response before forwarding untrusted TCP payload data (i.e., complying with item 1 above).

## HTTP-TRACE-LOOPBACK

*SHOULD · RFC 9110 §9.3.8*

> The final recipient of the request SHOULD reflect the message received, excluding some fields described below, back to the client as the content of a 200 (OK) response. The "message/http" format (Section 10.1 of [HTTP/1.1]) is one way to do so.

> The final recipient of the request SHOULD exclude any request fields that are likely to contain sensitive data when that recipient generates the response content.
