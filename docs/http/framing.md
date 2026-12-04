# HTTP Message Framing and Bodies

Rules for determining request body length and decoding message bodies: `Content-Length`, `Transfer-Encoding`, chunked transfer coding, incomplete bodies, and closing connections after framing errors.

## HTTP-CONTENT-LENGTH-INVALID

*MUST · RFC 9112 §6.3, RFC 1945 §10.4*

> If a message is received without Transfer-Encoding and with an invalid Content-Length header field, then the message framing is invalid and the recipient MUST treat it as an unrecoverable error, unless the field value can be successfully parsed as a comma-separated list (Section 5.6.1 of [HTTP]), all values in the list are valid, and all values in the list are the same (in which case, the message is processed with that single value used as the Content-Length field value).

> If the unrecoverable error is in a request message, the server MUST respond with a 400 (Bad Request) status code and then close the connection.

> A valid Content-Length field value is required on all HTTP/1.0 request messages containing an entity body.

## HTTP-CONTENT-LENGTH-REPEATED

*MUST · RFC 9110 §8.6, RFC 9112 §6.3, RFC 9110 §2.4*

> a recipient of a Content-Length header field value consisting of the same decimal value repeated as a comma-separated list (e.g, "Content-Length: 42, 42") MAY either reject the message as invalid or replace that invalid field value with a single instance of the decimal value, since this likely indicates that a duplicate was generated or combined by an upstream message processor.

> If a message is received without Transfer-Encoding and with an invalid Content-Length header field, then the message framing is invalid and the recipient MUST treat it as an unrecoverable error, unless the field value can be successfully parsed as a comma-separated list (Section 5.6.1 of [HTTP]), all values in the list are valid, and all values in the list are the same (in which case, the message is processed with that single value used as the Content-Length field value).

> Unless noted otherwise, a recipient MAY attempt to recover a usable protocol element from an invalid construct.

## HTTP-CONTENT-LENGTH-OVERFLOW

*MUST · RFC 9110 §8.6, RFC 9110 §2.3*

> Since there is no predefined limit to the length of content, a recipient MUST anticipate potentially large decimal numerals and prevent parsing errors due to integer conversion overflows or precision loss due to integer conversion (Section 17.5).

> At a minimum, a recipient MUST be able to parse and process protocol element lengths that are at least as long as the values that it generates for those same protocol elements in other messages.

## HTTP-LENGTH-REQUIRED

*SHOULD · RFC 9112 §6.3*

> A server MAY reject a request that contains a message body but not a Content-Length by responding with 411 (Length Required).

## HTTP-CONTENT-TOO-LARGE

*SHOULD · RFC 9110 §15.5.14*

> The server MAY terminate the request, if the protocol version in use allows it; otherwise, the server MAY close the connection.

## HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH

*MUST · RFC 9112 §6.3, RFC 9112 §6.1*

> If a message is received with both a Transfer-Encoding and a Content-Length header field, the Transfer-Encoding overrides the Content-Length.

> A server MAY reject a request that contains both Content-Length and Transfer-Encoding or process such a request in accordance with the Transfer-Encoding alone.

## HTTP-TRANSFER-ENCODING-IN-1.0

*MUST · RFC 9112 §6.1, RFC 1945 §7.2.2, RFC 1945 §8.3, RFC 1945 §10.4*

> A server or client that receives an HTTP/1.0 message containing a Transfer-Encoding header field MUST treat the message as if the framing is faulty, even if a Content-Length is present, and close the connection after processing the message.

> If a request contains an entity body and Content-Length is not specified, and the server does not recognize or cannot calculate the length from other fields, then the server should send a 400 (bad request) response.

> An HTTP/1.0 server should respond with a 400 (bad request) message if it cannot determine the length of the request message's content.

> A valid Content-Length field value is required on all HTTP/1.0 request messages containing an entity body.

## HTTP-TRANSFER-ENCODING-NOT-CHUNKED

*MUST · RFC 9112 §6.3, RFC 9112 §6.1, RFC 9110 §8.4.1.1, RFC 9110 §8.4.1.3*

> If a Transfer-Encoding header field is present in a request and the chunked transfer coding is not the final encoding, the message body length cannot be determined reliably; the server MUST respond with the 400 (Bad Request) status code and then close the connection.

> A server that receives a request message with a transfer coding it does not understand SHOULD respond with 501 (Not Implemented).

> A recipient SHOULD consider "x-compress" to be equivalent to "compress".

> A recipient SHOULD consider "x-gzip" to be equivalent to "gzip".

## HTTP-TRANSFER-CODING-UNKNOWN

*SHOULD · RFC 9112 §6.1, RFC 3875 §4.2, RFC 9112 §7.2, RFC 9110 §8.4.1.1, RFC 9110 §8.4.1.3*

> A server that receives a request message with a transfer coding it does not understand SHOULD respond with 501 (Not Implemented).

> If this is not possible (for example, because of large buffering requirements), the server SHOULD reject the client request.

> The presence of parameters with any of these compression codings SHOULD be treated as an error.

> A recipient SHOULD consider "x-compress" to be equivalent to "compress".

> A recipient SHOULD consider "x-gzip" to be equivalent to "gzip".

## HTTP-CHUNKED-PARAMETERS

*SHOULD · RFC 9112 §7.1*

> Their presence SHOULD be treated as an error.

## HTTP-CHUNKED-MALFORMED

*MUST · RFC 9112 §7.1, RFC 9112 §2.2*

> A recipient MUST be able to parse and decode the chunked transfer coding.

> When a server listening only for HTTP request messages, or processing what appears from the start-line to be an HTTP request message, receives a sequence of octets that does not match the HTTP-message grammar aside from the robustness exceptions listed above, the server SHOULD respond with a 400 (Bad Request) response and close the connection.

## HTTP-CHUNK-SIZE-OVERFLOW

*MUST · RFC 9112 §7.1, RFC 9110 §2.3*

> Therefore, recipients MUST anticipate potentially large hexadecimal numerals and prevent parsing errors due to integer conversion overflows or precision loss due to integer representation.

> At a minimum, a recipient MUST be able to parse and process protocol element lengths that are at least as long as the values that it generates for those same protocol elements in other messages.

> A recipient MUST be able to parse and decode the chunked transfer coding.

## HTTP-CHUNK-EXT-IGNORED

*MUST · RFC 9112 §7.1.1, RFC 9110 §5.6.3, RFC 9110 §5.6.4, RFC 9112 §7.1, RFC 2119 §5*

> A recipient MUST ignore unrecognized chunk extensions.

> A recipient MUST parse for such bad whitespace and remove it before interpreting the protocol element.

> Recipients that process the value of a quoted-string MUST handle a quoted-pair as if it were replaced by the octet following the backslash. quoted-pair = "\" ( HTAB / SP / VCHAR / obs-text ) A sender SHOULD NOT generate a quoted-pair in a quoted-string except where necessary to quote DQUOTE and backslash octets occurring within that string.

> A recipient MUST be able to parse and decode the chunked transfer coding.

> An implementation which does not include a particular option MUST be prepared to interoperate with another implementation which does include the option, though perhaps with reduced functionality.

## HTTP-BODY-INCOMPLETE

*MUST · RFC 9112 §6.3, RFC 9112 §8, RFC 1945 §1.3, RFC 9112 §9.5*

> If the sender closes the connection or the recipient times out before the indicated number of octets are received, the recipient MUST consider the message to be incomplete and close the connection.

> A server that receives an incomplete request message, usually due to a canceled request or a triggered timeout exception, MAY send an error response prior to closing the connection.

> Both clients and servers should be aware that either party may close the connection prematurely, due to user action, automated time-out, or program failure, and should handle such closing in a predictable fashion.

> A client, server, or proxy MAY close the transport connection at any time.

## HTTP-FRAMING-ERROR-CLOSE

*MUST · RFC 9112 §6.3, RFC 9112 §6.1*

> If a Transfer-Encoding header field is present in a request and the chunked transfer coding is not the final encoding, the message body length cannot be determined reliably; the server MUST respond with the 400 (Bad Request) status code and then close the connection.

> If the unrecoverable error is in a request message, the server MUST respond with a 400 (Bad Request) status code and then close the connection.

> Regardless, the server MUST close the connection after responding to such a request to avoid the potential attacks.

## HTTP-TRANSFER-ENCODING-CLOSE

*MUST · RFC 9112 §6.1*

> Regardless, the server MUST close the connection after responding to such a request to avoid the potential attacks.

> A server or client that receives an HTTP/1.0 message containing a Transfer-Encoding header field MUST treat the message as if the framing is faulty, even if a Content-Length is present, and close the connection after processing the message.

## HTTP-READ-BODY-OR-CLOSE

*MUST · RFC 9112 §9.3, RFC 9112 §9.5*

> A server MUST read the entire request message body or close the connection after sending its response; otherwise, the remaining data on a persistent connection would be misinterpreted as the next request.

> A client, server, or proxy MAY close the transport connection at any time.
