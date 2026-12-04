# HTTP Message Framing and Bodies

Rules for determining request body length and decoding message bodies: `Content-Length`, `Transfer-Encoding`, chunked transfer coding, incomplete bodies, and closing connections after framing errors.

| Requirement | Level | Summary |
| --- | --- | --- |
| [`HTTP-CONTENT-LENGTH-INVALID`](#http-content-length-invalid) | MUST | A request whose Content-Length is not a decimal number, or whose Content-Length values disagree, is not delivered to ... |
| [`HTTP-CONTENT-LENGTH-REPEATED`](#http-content-length-repeated) | MUST | A request whose Content-Length repeats one decimal value is rejected with status 400, or delivered with CONTENT_LENGT... |
| [`HTTP-CONTENT-LENGTH-OVERFLOW`](#http-content-length-overflow) | MUST | A Content-Length larger than the octets that follow is never read as a smaller number: the body is incomplete, and th... |
| [`HTTP-LENGTH-REQUIRED`](#http-length-required) | SHOULD | A server may refuse a chunked request body with 411 instead of processing it. |
| [`HTTP-CONTENT-TOO-LARGE`](#http-content-too-large) | SHOULD | A request with content may be refused with 413 (Content Too Large), as content larger than the server is willing to p... |
| [`HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH`](#http-transfer-encoding-and-content-length) | MUST | A request with both Transfer-Encoding and Content-Length is rejected, or its body is framed by the Transfer-Encoding ... |
| [`HTTP-TRANSFER-ENCODING-IN-1.0`](#http-transfer-encoding-in-1.0) | MUST | An HTTP/1.0 request with Transfer-Encoding is rejected, or processed with its body framed by the Transfer-Encoding. |
| [`HTTP-TRANSFER-ENCODING-NOT-CHUNKED`](#http-transfer-encoding-not-chunked) | MUST | A request whose final transfer coding is not chunked is not delivered to the application. It is answered with 400 and... |
| [`HTTP-TRANSFER-CODING-UNKNOWN`](#http-transfer-coding-unknown) | SHOULD | A request with a transfer coding before chunked is answered with an error and not delivered to the application. |
| [`HTTP-CHUNKED-PARAMETERS`](#http-chunked-parameters) | SHOULD | A request whose Transfer-Encoding gives the chunked coding parameters (chunked;foo=bar) is treated as an error and re... |
| [`HTTP-CHUNKED-MALFORMED`](#http-chunked-malformed) | MUST | A chunked body that does not match the chunked grammar of RFC 9112 section 7.1 is never read by the application as co... |
| [`HTTP-CHUNK-SIZE-OVERFLOW`](#http-chunk-size-overflow) | MUST | A chunk size larger than the octets that follow is never read as a smaller number: the body is incomplete, and the ap... |
| [`HTTP-CHUNK-EXT-IGNORED`](#http-chunk-ext-ignored) | MUST | Chunk extensions do not change the body the application reads, and a request is not refused for carrying them (unless... |
| [`HTTP-BODY-INCOMPLETE`](#http-body-incomplete) | MUST | While fewer octets of a body have arrived than its framing announces, the application does not complete reading the b... |
| [`HTTP-FRAMING-ERROR-CLOSE`](#http-framing-error-close) | MUST | After rejecting a request whose body length cannot be determined, the server closes the connection and delivers no fu... |
| [`HTTP-TRANSFER-ENCODING-CLOSE`](#http-transfer-encoding-close) | MUST | After responding to a request with both Transfer-Encoding and Content-Length, or an HTTP/1.0 request with Transfer-En... |
| [`HTTP-READ-BODY-OR-CLOSE`](#http-read-body-or-close) | MUST | When the application does not read the request body, the next request on the connection still starts where the body e... |

## HTTP-CONTENT-LENGTH-INVALID

*MUST · RFC 9112 §6.3, RFC 1945 §10.4*

> If a message is received without Transfer-Encoding and with an invalid Content-Length header field, then the message framing is invalid and the recipient MUST treat it as an unrecoverable error, unless the field value can be successfully parsed as a comma-separated list (Section 5.6.1 of [HTTP]), all values in the list are valid, and all values in the list are the same (in which case, the message is processed with that single value used as the Content-Length field value).

> If the unrecoverable error is in a request message, the server MUST respond with a 400 (Bad Request) status code and then close the connection.

> A valid Content-Length field value is required on all HTTP/1.0 request messages containing an entity body.

A request whose Content-Length is not a decimal number, or whose Content-Length values disagree, is not delivered to the application, and the response status is 400.

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: abc\r\n\r\n
```

The oracle cites "HTTP-CONTENT-LENGTH-INVALID".

## HTTP-CONTENT-LENGTH-REPEATED

*MUST · RFC 9110 §8.6, RFC 9112 §6.3, RFC 9110 §2.4*

> a recipient of a Content-Length header field value consisting of the same decimal value repeated as a comma-separated list (e.g, "Content-Length: 42, 42") MAY either reject the message as invalid or replace that invalid field value with a single instance of the decimal value, since this likely indicates that a duplicate was generated or combined by an upstream message processor.

> If a message is received without Transfer-Encoding and with an invalid Content-Length header field, then the message framing is invalid and the recipient MUST treat it as an unrecoverable error, unless the field value can be successfully parsed as a comma-separated list (Section 5.6.1 of [HTTP]), all values in the list are valid, and all values in the list are the same (in which case, the message is processed with that single value used as the Content-Length field value).

> Unless noted otherwise, a recipient MAY attempt to recover a usable protocol element from an invalid construct.

A request whose Content-Length repeats one decimal value is rejected with status 400, or delivered with CONTENT_LENGTH holding that value once.

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 5, 5\r\n\r\nhello
```

The oracle cites "HTTP-CONTENT-LENGTH-REPEATED".

## HTTP-CONTENT-LENGTH-OVERFLOW

*MUST · RFC 9110 §8.6, RFC 9110 §2.3*

> Since there is no predefined limit to the length of content, a recipient MUST anticipate potentially large decimal numerals and prevent parsing errors due to integer conversion overflows or precision loss due to integer conversion (Section 17.5).

> At a minimum, a recipient MUST be able to parse and process protocol element lengths that are at least as long as the values that it generates for those same protocol elements in other messages.

A Content-Length larger than the octets that follow is never read as a smaller number: the body is incomplete, and the application does not complete reading it. The server may refuse it with an error status.

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 18446744073709551621\r\n\r\nhello
```

The oracle cites "HTTP-CONTENT-LENGTH-OVERFLOW".

## HTTP-LENGTH-REQUIRED

*SHOULD · RFC 9112 §6.3*

> A server MAY reject a request that contains a message body but not a Content-Length by responding with 411 (Length Required).

A server may refuse a chunked request body with 411 instead of processing it.

A server may refuse a chunked body it does not want to read with 411 (Length Required); the oracle lists that refusal as one permitted alternative.

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: chunked\r\n\r\n0\r\n\r\n
```

The oracle cites "HTTP-LENGTH-REQUIRED".

## HTTP-CONTENT-TOO-LARGE

*SHOULD · RFC 9110 §15.5.14*

> The server MAY terminate the request, if the protocol version in use allows it; otherwise, the server MAY close the connection.

A request with content may be refused with 413 (Content Too Large), as content larger than the server is willing to process; the server may then close the connection. Otherwise the request is delivered.

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 5\r\n\r\nhello
```

The oracle cites "HTTP-CONTENT-TOO-LARGE".

## HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH

*MUST · RFC 9112 §6.3, RFC 9112 §6.1*

> If a message is received with both a Transfer-Encoding and a Content-Length header field, the Transfer-Encoding overrides the Content-Length.

> A server MAY reject a request that contains both Content-Length and Transfer-Encoding or process such a request in accordance with the Transfer-Encoding alone.

A request with both Transfer-Encoding and Content-Length is rejected, or its body is framed by the Transfer-Encoding alone. It is never framed by the Content-Length.

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 3\r\nTransfer-Encoding: chunked\r\n\r\n5\r\nhello\r\n0\r\n\r\n
```

The oracle cites "HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH".

## HTTP-TRANSFER-ENCODING-IN-1.0

*MUST · RFC 9112 §6.1, RFC 1945 §7.2.2, RFC 1945 §8.3, RFC 1945 §10.4*

> A server or client that receives an HTTP/1.0 message containing a Transfer-Encoding header field MUST treat the message as if the framing is faulty, even if a Content-Length is present, and close the connection after processing the message.

> If a request contains an entity body and Content-Length is not specified, and the server does not recognize or cannot calculate the length from other fields, then the server should send a 400 (bad request) response.

> An HTTP/1.0 server should respond with a 400 (bad request) message if it cannot determine the length of the request message's content.

> A valid Content-Length field value is required on all HTTP/1.0 request messages containing an entity body.

An HTTP/1.0 request with Transfer-Encoding is rejected, or processed with its body framed by the Transfer-Encoding.

A client sends these octets:

```text
POST / HTTP/1.0\r\nTransfer-Encoding: chunked\r\n\r\n1\r\nx\r\n0\r\n\r\n
```

The oracle cites "HTTP-TRANSFER-ENCODING-IN-1.0".

## HTTP-TRANSFER-ENCODING-NOT-CHUNKED

*MUST · RFC 9112 §6.3, RFC 9112 §6.1, RFC 9110 §8.4.1.1, RFC 9110 §8.4.1.3*

> If a Transfer-Encoding header field is present in a request and the chunked transfer coding is not the final encoding, the message body length cannot be determined reliably; the server MUST respond with the 400 (Bad Request) status code and then close the connection.

> A server that receives a request message with a transfer coding it does not understand SHOULD respond with 501 (Not Implemented).

> A recipient SHOULD consider "x-compress" to be equivalent to "compress".

> A recipient SHOULD consider "x-gzip" to be equivalent to "gzip".

A request whose final transfer coding is not chunked is not delivered to the application. It is answered with 400 and the connection closed. When one of its codings is other than chunked, gzip, x-gzip, deflate, compress and x-compress, a coding the server may not understand, 501 is permitted instead of 400, because section 6.1 asks for 501 where section 6.3 asks for 400.

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: gzip\r\n\r\n
```

The oracle cites "HTTP-TRANSFER-ENCODING-NOT-CHUNKED".

## HTTP-TRANSFER-CODING-UNKNOWN

*SHOULD · RFC 9112 §6.1, RFC 3875 §4.2, RFC 9112 §7.2, RFC 9110 §8.4.1.1, RFC 9110 §8.4.1.3*

> A server that receives a request message with a transfer coding it does not understand SHOULD respond with 501 (Not Implemented).

> If this is not possible (for example, because of large buffering requirements), the server SHOULD reject the client request.

> The presence of parameters with any of these compression codings SHOULD be treated as an error.

> A recipient SHOULD consider "x-compress" to be equivalent to "compress".

> A recipient SHOULD consider "x-gzip" to be equivalent to "gzip".

A request with a transfer coding before chunked is answered with an error and not delivered to the application.

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: gzip, chunked\r\n\r\n0\r\n\r\n
```

The oracle cites "HTTP-TRANSFER-CODING-UNKNOWN".

## HTTP-CHUNKED-PARAMETERS

*SHOULD · RFC 9112 §7.1*

> Their presence SHOULD be treated as an error.

A request whose Transfer-Encoding gives the chunked coding parameters (chunked;foo=bar) is treated as an error and refused. Delivering it with the chunks decoded is permitted but goes against the recommendation.

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: chunked;foo=bar\r\n\r\n5\r\nhello\r\n0\r\n\r\n
```

The oracle cites "HTTP-CHUNKED-PARAMETERS".

## HTTP-CHUNKED-MALFORMED

*MUST · RFC 9112 §7.1, RFC 9112 §2.2*

> A recipient MUST be able to parse and decode the chunked transfer coding.

> When a server listening only for HTTP request messages, or processing what appears from the start-line to be an HTTP request message, receives a sequence of octets that does not match the HTTP-message grammar aside from the robustness exceptions listed above, the server SHOULD respond with a 400 (Bad Request) response and close the connection.

A chunked body that does not match the chunked grammar of RFC 9112 section 7.1 is never read by the application as complete. The response, if any, is an error status, and nothing after it on the connection is delivered.

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: chunked\r\n\r\n5 \r\nhello\r\n0\r\n\r\n
```

The oracle cites "HTTP-CHUNKED-MALFORMED".

## HTTP-CHUNK-SIZE-OVERFLOW

*MUST · RFC 9112 §7.1, RFC 9110 §2.3*

> Therefore, recipients MUST anticipate potentially large hexadecimal numerals and prevent parsing errors due to integer conversion overflows or precision loss due to integer representation.

> At a minimum, a recipient MUST be able to parse and process protocol element lengths that are at least as long as the values that it generates for those same protocol elements in other messages.

> A recipient MUST be able to parse and decode the chunked transfer coding.

A chunk size larger than the octets that follow is never read as a smaller number: the body is incomplete, and the application does not complete reading it. The server may refuse it with an error status.

Chunk sizes are natural numbers in the specification, so 2^32 + 5 stays 2^32 + 5 and the body is incomplete. A server that reads it modulo 2^32 delivers "hello" and is caught.

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: chunked\r\n\r\n100000005\r\nhello\r\n0\r\n\r\n
```

The oracle cites "HTTP-CHUNK-SIZE-OVERFLOW".

## HTTP-CHUNK-EXT-IGNORED

*MUST · RFC 9112 §7.1.1, RFC 9110 §5.6.3, RFC 9110 §5.6.4, RFC 9112 §7.1, RFC 2119 §5*

> A recipient MUST ignore unrecognized chunk extensions.

> A recipient MUST parse for such bad whitespace and remove it before interpreting the protocol element.

> Recipients that process the value of a quoted-string MUST handle a quoted-pair as if it were replaced by the octet following the backslash. quoted-pair = "\" ( HTAB / SP / VCHAR / obs-text ) A sender SHOULD NOT generate a quoted-pair in a quoted-string except where necessary to quote DQUOTE and backslash octets occurring within that string.

> A recipient MUST be able to parse and decode the chunked transfer coding.

> An implementation which does not include a particular option MUST be prepared to interoperate with another implementation which does include the option, though perhaps with reduced functionality.

Chunk extensions do not change the body the application reads, and a request is not refused for carrying them (unless they exceed the size limits of the security policy).

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: chunked\r\n\r\n5 ; name = value\r\nhello\r\n0\r\n\r\n
```

The oracle cites "HTTP-CHUNK-EXT-IGNORED".

## HTTP-BODY-INCOMPLETE

*MUST · RFC 9112 §6.3, RFC 9112 §8, RFC 1945 §1.3, RFC 9112 §9.5*

> If the sender closes the connection or the recipient times out before the indicated number of octets are received, the recipient MUST consider the message to be incomplete and close the connection.

> A server that receives an incomplete request message, usually due to a canceled request or a triggered timeout exception, MAY send an error response prior to closing the connection.

> Both clients and servers should be aware that either party may close the connection prematurely, due to user action, automated time-out, or program failure, and should handle such closing in a predictable fashion.

> A client, server, or proxy MAY close the transport connection at any time.

While fewer octets of a body have arrived than its framing announces, the application does not complete reading the body, and no successful response is sent. The server may answer with an error status, or wait, or close.

The application's record is written only after it has read the body in full, so a server that hands it a truncated body as if complete is caught; one that waits, answers with an error, or closes is not.

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 10\r\n\r\nhello
```

The oracle cites "HTTP-BODY-INCOMPLETE".

## HTTP-FRAMING-ERROR-CLOSE

*MUST · RFC 9112 §6.3, RFC 9112 §6.1*

> If a Transfer-Encoding header field is present in a request and the chunked transfer coding is not the final encoding, the message body length cannot be determined reliably; the server MUST respond with the 400 (Bad Request) status code and then close the connection.

> If the unrecoverable error is in a request message, the server MUST respond with a 400 (Bad Request) status code and then close the connection.

> Regardless, the server MUST close the connection after responding to such a request to avoid the potential attacks.

After rejecting a request whose body length cannot be determined, the server closes the connection and delivers no further request from it.

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 0\r\nContent-Length: 5\r\n\r\nhello
```

The oracle cites "HTTP-FRAMING-ERROR-CLOSE".

## HTTP-TRANSFER-ENCODING-CLOSE

*MUST · RFC 9112 §6.1*

> Regardless, the server MUST close the connection after responding to such a request to avoid the potential attacks.

> A server or client that receives an HTTP/1.0 message containing a Transfer-Encoding header field MUST treat the message as if the framing is faulty, even if a Content-Length is present, and close the connection after processing the message.

After responding to a request with both Transfer-Encoding and Content-Length, or an HTTP/1.0 request with Transfer-Encoding, the server closes the connection and delivers no further request from it.

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 0\r\nTransfer-Encoding: chunked\r\n\r\n0\r\n\r\nGET /smuggled HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-TRANSFER-ENCODING-CLOSE".

## HTTP-READ-BODY-OR-CLOSE

*MUST · RFC 9112 §9.3, RFC 9112 §9.5*

> A server MUST read the entire request message body or close the connection after sending its response; otherwise, the remaining data on a persistent connection would be misinterpreted as the next request.

> A client, server, or proxy MAY close the transport connection at any time.

When the application does not read the request body, the next request on the connection still starts where the body ends: the server discards the rest of the body, or closes the connection.

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 5\r\n\r\nhelloGET /next HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The application does not read the request body.

The oracle cites "HTTP-READ-BODY-OR-CLOSE".
