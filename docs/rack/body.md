# Rack Responses and Body Lifecycle

Rules for invoking the Rack application and consuming its response: single invocation per request, response delivery, hiding `rack.*` response headers, `each`/`call`/`close` body protocols, streaming, and `rack.response_finished`.

## RACK-APP-INVOKED-ONCE

*MUST · Rack SPEC §The Application, RFC 9110 §2.3, RFC 9110 §8.6, RFC 9110 §9.1, RFC 9110 §10.1.1, RFC 9110 §5.1, RFC 9110 §5.5, RFC 9110 §7.6.2, RFC 9110 §7.8, RFC 9110 §8.3.1, RFC 9110 §14.1.2, RFC 9112 §2.2, RFC 9112 §6.1, RFC 9112 §7.1, RFC 9112 §7.1.2, RFC 1945 §2.2, RFC 1945 §3.6, RFC 1945 §3.6.1, RFC 1945 §5.1.2, RFC 1945 §7.1, RFC 1945 §7.2.2, RFC 1945 §8.2, RFC 1945 §10.1, RFC 1945 §10.12, RFC 3986 §2.2, RFC 6455 §9.1, RFC 6455 §11.3.2, RFC 6455 §11.3.4, RFC 2119 §5*

> A Rack application is a Ruby object that responds to call. It takes exactly one argument, the environment (representing an HTTP request) and returns a non-frozen Array of exactly three elements: the status, the headers, and the body (representing an HTTP response).

> At a minimum, a recipient MUST be able to parse and process protocol element lengths that are at least as long as the values that it generates for those same protocol elements in other messages.

> Since there is no predefined limit to the length of content, a recipient MUST anticipate potentially large decimal numerals and prevent parsing errors due to integer conversion overflows or precision loss due to integer conversion (Section 17.5).

> This specification defines a number of standardized methods that are commonly used in HTTP, as outlined by the following table. +=========+============================================+=========+ | Method | Description | Section | | Name | | | +=========+============================================+=========+ | GET | Transfer a current representation of the | 9.3.1 | | | target resource. | | +---------+--------------------------------------------+---------+ | HEAD | Same as GET, but do not transfer the | 9.3.2 | | | response content. | | +---------+--------------------------------------------+---------+ | POST | Perform resource-specific processing on | 9.3.3 | | | the request content. | | +---------+--------------------------------------------+---------+ | PUT | Replace all current representations of the | 9.3.4 | | | target resource with the request content. | | +---------+--------------------------------------------+---------+ | DELETE | Remove all current representations of the | 9.3.5 | | | target resource. | | +---------+--------------------------------------------+---------+ | CONNECT | Establish a tunnel to the server | 9.3.6 | | | identified by the target resource. | | +---------+--------------------------------------------+---------+ | OPTIONS | Describe the communication options for the | 9.3.7 | | | target resource. | | +---------+--------------------------------------------+---------+ | TRACE | Perform a message loop-back test along the | 9.3.8 | | | path to the target resource. | | +---------+--------------------------------------------+---------+ Table 4 All general-purpose servers MUST support the methods GET and HEAD.

> Requirements for servers: * A server that receives a 100-continue expectation in an HTTP/1.0 request MUST ignore that expectation.

> Other recipients SHOULD ignore unrecognized header and trailer fields.

> When a specific version of HTTP allows such whitespace to appear in a message, a field parsing implementation MUST exclude such whitespace prior to evaluating the field value.

> A recipient SHOULD treat other allowed octets in field content (i.e., obs-text) as opaque data.

> A recipient MAY ignore a Max-Forwards header field received with any other request methods.

> A server MAY ignore a received Upgrade header field if it wishes to continue using the current protocol on that connection.

> The type/subtype MAY be followed by semicolon-delimited parameters (Section 5.6.6) in the form of name/value pairs.

> Since there is no predefined limit to the length of content, recipients MUST anticipate potentially large decimal numerals and prevent parsing errors due to integer conversion overflows.

> A recipient MUST parse an HTTP message as a sequence of octets in an encoding that is a superset of US-ASCII [USASCII].

> A recipient MUST be able to parse the chunked transfer coding (Section 7.1) because it plays a crucial role in framing messages when the content size is not known in advance.

> The chunked transfer coding wraps content in order to transfer it as a series of chunks, each with its own size indicator, followed by an OPTIONAL trailer section containing trailer fields.

> A recipient MUST be able to parse and decode the chunked transfer coding.

> The proper use and limitations of trailer fields are defined in Section 6.5 of [HTTP]. trailer-section = *( field-line CRLF ) A recipient that removes the chunked coding from a message MAY selectively retain or discard the received trailer fields.

> Words of *TEXT may contain octets from character sets other than US-ASCII.

> HTTP uses Internet Media Types [13] in the Content-Type header field (Section 10.5) in order to provide open and extensible data typing. media-type = type "/" subtype *( ";" parameter ) type = token subtype = token Parameters may follow the type/subtype in the form of attribute/value pairs. parameter = attribute "=" value attribute = token value = token | quoted-string The type, subtype, and parameter attribute names are case-insensitive.

> HTTP applications must accept CRLF, bare CR, and bare LF as being representative of a line break in text media received via HTTP.

> The Request-URI is transmitted as an encoded string, where some characters may be escaped using the "% HEX HEX" encoding defined by RFC 1738 [4].

> Unrecognized header fields should be ignored by the recipient and forwarded by proxies.

> Closing the connection cannot be used to indicate the end of a request body, since it leaves no possibility for the server to send back a response.

> If an If-Modified-Since header field is included with a HEAD request, it should be ignored.

> The Allow header field is not permitted in a request using the POST method, and thus should be ignored if it is received as part of a POST entity.

> It is not possible to specify a pragma for a specific recipient; however, any pragma directive not relevant to a recipient should be ignored by that recipient.

> If a reserved character is found in a URI component and no delimiting role is known for that character, then it must be interpreted as representing the data octet corresponding to that character's encoding in US-ASCII.

> Note that like other HTTP header fields, this header field MAY be split or combined across multiple lines.

> The |Sec-WebSocket-Extensions| header field MAY appear multiple times in an HTTP request (which is logically the same as a single |Sec-WebSocket-Extensions| header field that contains all values.

> The |Sec-WebSocket-Protocol| header field MAY appear multiple times in an HTTP request (which is logically the same as a single |Sec-WebSocket-Protocol| header field that contains all values).

> An implementation which does not include a particular option MUST be prepared to interoperate with another implementation which does include the option, though perhaps with reduced functionality.

> In the same vein an implementation which does include a particular option MUST be prepared to interoperate with another implementation which does not include the option (except, of course, for the feature the option provides.)

## RACK-RESPONSE-DELIVERED

*MUST · Rack SPEC §The Response, RFC 9110 §8.4, RFC 3875 §6.3.4, RFC 3875 §6.3.5, RFC 9110 §7.8, RFC 9110 §10.1.1, RFC 9110 §15.5.22, RFC 9110 §14.1.2, RFC 1945 §6, RFC 1945 §8.2, RFC 3875 §3.1, RFC 3875 §6.2.1, RFC 3875 §6.2.4, RFC 3875 §6.4*

> Outgoing HTTP responses are generated from the response tuple generated by the application.

> Content-Encoding = #content-coding An example of its use is Content-Encoding: gzip If one or more encodings have been applied to a representation, the sender that applied the encodings MUST generate a Content-Encoding header field that lists the content codings in the order in which they were applied.

> The server MAY remove any such header fields returned by the client.

> The server MAY ignore (and delete) any unrecognised header fields with names beginning "X-CGI-" that are received from the script.

> A server that sends a 426 (Upgrade Required) response MUST send an Upgrade header field to indicate the acceptable protocols, in order of descending preference.

> * A server that sends a 100 (Continue) response MUST ultimately send a final status code, once it receives and processes the request content, unless the connection is closed prematurely.

> The server MUST send an Upgrade header field in a 426 response to indicate the required protocol(s) (Section 7.8).

> A server MAY ignore a received Upgrade header field if it wishes to continue using the current protocol on that connection.

> Since there is no predefined limit to the length of content, recipients MUST anticipate potentially large decimal numerals and prevent parsing errors due to integer conversion overflows.

> Response = Simple-Response | Full-Response Simple-Response = [ Entity-Body ] Full-Response = Status-Line ; Section 6.1 *( General-Header ; Section 4.3 | Response-Header ; Section 6.2 | Entity-Header ) ; Section 7.1 CRLF [ Entity-Body ] ; Section 7.2 A Simple-Response should only be sent in response to an HTTP/0.9 Simple-Request or if the server only supports the more limited HTTP/0.9 protocol.

> If an If-Modified-Since header field is included with a HEAD request, it should be ignored.

> The server MAY also function in a 'non-transparent' manner, modifying the request or response in order to provide some additional service, such as media type transformation or protocol reduction.

> The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.

> The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.

> The server MUST translate the header data from the CGI header syntax to the HTTP header syntax if these differ.

> The server MUST read all the data provided by the script, until the script signals the end of the message-body by way of an end-of-file condition.

> The message-body SHOULD be sent unmodified to the client, except for HEAD requests or any required transfer-codings, content-codings or charset conversions. response-body = *OCTET

## RACK-RESPONSE-RACK-HEADERS-HIDDEN

*MUST · Rack SPEC §The Headers*

> Special headers starting rack. are for communicating with the server, and must not be sent back to the client.

## RACK-RESPONSE-ARRAY-HEADERS

*MUST · Rack SPEC §The Headers, RFC 9110 §5.3*

> Header values must be either a String, or an Array of String values, such that each String must not contain NUL (\0), CR (\r), or LF (\n).

> A recipient MAY combine multiple field lines within a field section that have the same field name into one field line, without changing the semantics of the message, by appending each subsequent field line value to the initial field line value in order, separated by a comma (",") and optional whitespace (OWS, defined in Section 5.6.3).

## RACK-EARLY-HINTS-PAYLOAD

*MUST · Rack SPEC §Early Hints, Rack SPEC §rack.early_hints, RFC 8297 §2*

> The application or any middleware may call the rack.early_hints with an object which would be valid as the headers of a Rack response.

> If present, an object responding to call that is used to send early hints.

> The 103 (Early Hints) informational status code indicates to the client that the server is likely to send a final response with the header fields included in the informational response.

## RACK-RESPONSE-CONTENT-TYPE-NOT-ADDED

*SHOULD · RFC 3875 §6.3.1*

> If it fails to do so, the server SHOULD NOT attempt to determine the correct content type.

## RACK-BODY-CLOSED

*MUST · Rack SPEC §The Body*

> The Body must either be consumed or returned.

> Then, if the Body responds to close, it must be called to release any resources associated with the generation of the body.

> In other words, close must always be called at least once; typically after the web server has sent the response to the client, but also in cases where the Rack application makes internal/virtual requests and discards the response.

## RACK-BODY-EACH-ONCE

*MUST · Rack SPEC §Enumerable Body*

> The Enumerable Body must respond to each, which must only be called once, must not be called after being closed, and must only yield String values.

## RACK-BODY-EACH-PREFERRED

*MUST · Rack SPEC §The Body*

> A Body that responds to both each and call must be treated as an Enumerable Body, not a Streaming Body.

> If it responds to each, you must call each and not call.

## RACK-BODY-NOT-CONSUMED-AFTER-CLOSE

*SHOULD · Rack SPEC §The Body*

> After calling close, the Body is considered closed and should not be consumed again.

## RACK-STREAMING-BODY-CALL

*MUST · Rack SPEC §Streaming Body*

> The Streaming Body must respond to call, which must only be called once, must not be called after being closed, and accept a stream argument.

## RACK-STREAMING-BODY-STREAM

*MUST · Rack SPEC §Streaming Body*

> The stream argument must respond to: read, write, <<, flush, close, close_read, close_write, and +closed?+.

> Servers may simply pass on real IO objects to the Streaming Body.

## RACK-STREAMING-BODY-WRITE

*MUST · Rack SPEC §Streaming Body*

> The semantics of these IO methods must be a best effort match to those of a normal Ruby IO or Socket object, using standard arguments and raising standard exceptions.

## RACK-BODY-TO-PATH

*MUST · Rack SPEC §The Body*

> If the Body responds to to_path, it must return either nil or a String. If a String is returned, it must be a path for the local file system whose contents are identical to that produced by calling each; this may be used by the server as an alternative, possibly more efficient way to transport the response. The to_path method does not consume the body.

## RACK-RESPONSE-FINISHED

*MUST · Rack SPEC §rack.response_finished*

> The callables are called with environment, status, headers, error arguments and should not raise any exceptions.

## RACK-RESPONSE-FINISHED-ORDER

*MUST · Rack SPEC §rack.response_finished*

> The callables will be called in reverse order.

## RACK-RESPONSE-FINISHED-ERROR

*MUST · Rack SPEC §rack.response_finished*

> The callables would typically be called after sending the response to the client, but it could also be called if an error occurs while generating the response or sending the response (in that case, the error argument will be a kind of Exception).
