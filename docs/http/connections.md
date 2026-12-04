# HTTP Connections, Pipelining, and Upgrades

Rules for connection lifecycle and protocol transitions: persistent connections, pipelining order, `Connection: close`, lingering close, `Expect: 100-continue`, `Upgrade`, and WebSocket handshakes.

| Requirement | Level | Summary |
| --- | --- | --- |
| [`HTTP-PERSISTENT-CONNECTIONS`](#http-persistent-connections) | SHOULD | The server keeps a connection open after a response when nothing asks it to close: when the client has sent a further... |
| [`HTTP-PIPELINE-ORDER`](#http-pipeline-order) | MUST | Requests sent on one connection without waiting for responses are answered in the order they were sent. A server may ... |
| [`HTTP-CONNECTION-CLOSE`](#http-connection-close) | MUST | After the response to a request carrying the close connection option, the server closes the connection and delivers n... |
| [`HTTP-CONNECTION-CLOSE-ANNOUNCED`](#http-connection-close-announced) | SHOULD | The response to a request carrying the close connection option carries the close connection option too. |
| [`HTTP-1.0-CLOSE`](#http-1.0-close) | MUST | An HTTP/1.0 request without the keep-alive connection option ends the connection: the server closes it after the resp... |
| [`HTTP-CLOSE-ANNOUNCED`](#http-close-announced) | SHOULD | When the server closes the connection after a response, leaving a further request the client sent unanswered, that re... |
| [`HTTP-CLOSE-AFTER-CLOSE-SENT`](#http-close-after-close-sent) | MUST | After a response that carries the close connection option, the server closes the connection and sends nothing more on... |
| [`HTTP-CLIENT-CLOSE-HONORED`](#http-client-close-honored) | SHOULD | When the client closes its side of the connection after its last request, the server closes the connection once it ha... |
| [`HTTP-LINGERING-CLOSE`](#http-lingering-close) | SHOULD | When the server closes a connection on which the client sent octets it did not read, it closes in stages so that the ... |
| [`HTTP-MALFORMED-CLOSE`](#http-malformed-close) | SHOULD | A message that does not match the HTTP grammar is answered with 400, and the server then closes the connection rather... |
| [`HTTP-CONNECTION-NO-CARRYOVER`](#http-connection-no-carryover) | MUST | A later request on a connection is delivered without the HTTP_ variables of an earlier request's fields that it does ... |
| [`HTTP-EXPECT-CONTINUE`](#http-expect-continue) | MUST | When an HTTP/1.1 request with Expect: 100-continue announces content and the client holds the content back after the ... |
| [`HTTP-EXPECT-UNKNOWN`](#http-expect-unknown) | MUST | A request with an expectation other than 100-continue is delivered, or refused with 417. |
| [`HTTP-UPGRADE-IGNORED-IN-1.0`](#http-upgrade-ignored-in-1.0) | MUST | The Upgrade field of an HTTP/1.0 request is ignored: rack.protocol is absent or empty, and the server does not switch... |
| [`HTTP-UPGRADE-426`](#http-upgrade-426) | MUST | A 426 response the server writes itself carries an Upgrade field. |
| [`HTTP-UPGRADE-101-HEADER`](#http-upgrade-101-header) | MUST | Every 101 (Switching Protocols) response carries an Upgrade field naming the protocol switched to. |
| [`HTTP-UPGRADE-ONLY-OFFERED`](#http-upgrade-only-offered) | MUST | The server sends 101 only to switch to a protocol the request's Upgrade field offered. |
| [`HTTP-UPGRADE-EXPECT-CONTINUE`](#http-upgrade-expect-continue) | MUST | When a request carries both Upgrade and Expect: 100-continue and the server answers 101, a 100 (Continue) response co... |
| [`HTTP-WEBSOCKET-EXTENSIONS-REQUESTED`](#http-websocket-extensions-requested) | MUST | A Sec-WebSocket-Extensions field the server adds names only extensions the request offered. |
| [`HTTP-WEBSOCKET-SUBPROTOCOL-NOT-ADDED`](#http-websocket-subprotocol-not-added) | MUST | The server adds no Sec-WebSocket-Protocol field the application did not return: choosing a subprotocol is the applica... |

## HTTP-PERSISTENT-CONNECTIONS

*SHOULD · RFC 9112 §9.3, RFC 9112 §9.5*

> HTTP implementations SHOULD support persistent connections.

> A server SHOULD sustain persistent connections, when possible, and allow the underlying transport's flow-control mechanisms to resolve temporary overloads rather than terminate connections with the expectation that clients will retry.

The server keeps a connection open after a response when nothing asks it to close: when the client has sent a further request on the connection, the server answers it rather than closing first. Closing instead is permitted, as RFC 9112 lets a connection close at any time, but goes against the recommendation.

Closing is permitted, so a server that closes instead of answering the second request is reported as not following a recommendation, never as failing.

A client sends these octets:

```text
GET /one HTTP/1.1\r\nHost: example.com\r\n\r\nGET /two HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-PERSISTENT-CONNECTIONS".

## HTTP-PIPELINE-ORDER

*MUST · RFC 9112 §9.3.2, RFC 9112 §9.5, RFC 2119 §5*

> A server MAY process a sequence of pipelined requests in parallel if they all have safe methods (Section 9.2.1 of [HTTP]), but it MUST send the corresponding responses in the same order that the requests were received.

> A client, server, or proxy MAY close the transport connection at any time.

> An implementation which does not include a particular option MUST be prepared to interoperate with another implementation which does include the option, though perhaps with reduced functionality.

Requests sent on one connection without waiting for responses are answered in the order they were sent. A server may close the connection instead of answering later ones.

A client sends these octets:

```text
GET /one HTTP/1.1\r\nHost: example.com\r\n\r\nGET /two HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-PIPELINE-ORDER".

## HTTP-CONNECTION-CLOSE

*MUST · RFC 9112 §9.6, RFC 9110 §5.5*

> A server that receives a "close" connection option MUST initiate closure of the connection (see below) after it sends the final response to the request that contained the "close" connection option.

> The server MUST NOT process any further requests received on that connection.

> When a specific version of HTTP allows such whitespace to appear in a message, a field parsing implementation MUST exclude such whitespace prior to evaluating the field value.

After the response to a request carrying the close connection option, the server closes the connection and delivers no further request from it.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\nConnection: close\r\n\r\nGET /after HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-CONNECTION-CLOSE".

## HTTP-CONNECTION-CLOSE-ANNOUNCED

*SHOULD · RFC 9112 §9.6*

> The server SHOULD send a "close" connection option in its final response on that connection.

The response to a request carrying the close connection option carries the close connection option too.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\nConnection: close\r\n\r\n
```

The oracle cites "HTTP-CONNECTION-CLOSE-ANNOUNCED".

## HTTP-1.0-CLOSE

*MUST · RFC 9112 §9.3, RFC 2119 §5*

> A client MAY send additional requests on a persistent connection until it sends or receives a "close" connection option or receives an HTTP/1.0 response without a "keep-alive" connection option.

> In the same vein an implementation which does include a particular option MUST be prepared to interoperate with another implementation which does not include the option (except, of course, for the feature the option provides.)

An HTTP/1.0 request without the keep-alive connection option ends the connection: the server closes it after the response and delivers no further request from it.

The quoted sentence is addressed to clients, but it is what defines HTTP/1.0 persistence: without keep-alive the connection ends with the response. A server that keeps reading requests from it disagrees with every client about where the conversation ends.

A client sends these octets:

```text
GET / HTTP/1.0\r\n\r\nGET /second HTTP/1.0\r\n\r\n
```

The oracle cites "HTTP-1.0-CLOSE".

## HTTP-CLOSE-ANNOUNCED

*SHOULD · RFC 9110 §10.1.1, RFC 9112 §9.6*

> * A server that responds with a final status code before reading the entire request content SHOULD indicate whether it intends to close the connection (e.g., see Section 9.6 of [HTTP/1.1]) or continue reading the request content.

> A sender SHOULD send a Connection header field (Section 7.6.1 of [HTTP]) containing the "close" connection option when it intends to close a connection.

When the server closes the connection after a response, leaving a further request the client sent unanswered, that response carries the close connection option.

A client sends these octets:

```text
GET /one HTTP/1.1\r\nHost: example.com\r\n\r\nGET /two HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-CLOSE-ANNOUNCED".

## HTTP-CLOSE-AFTER-CLOSE-SENT

*MUST · RFC 9112 §9.6*

> A server that sends a "close" connection option MUST initiate closure of the connection (see below) after it sends the response containing the "close" connection option.

After a response that carries the close connection option, the server closes the connection and sends nothing more on it.

The harness keeps reading for a moment after a response that carries the close option, to see whether the connection closes.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-CLOSE-AFTER-CLOSE-SENT".

## HTTP-CLIENT-CLOSE-HONORED

*SHOULD · RFC 9112 §9.5*

> Implementations SHOULD constantly monitor open connections for a received closure signal and respond to it as appropriate, since prompt closure of both sides of a connection enables allocated system resources to be reclaimed.

When the client closes its side of the connection after its last request, the server closes the connection once it has answered.

Scenarios marked half_close make the client shut down its sending side after its last request.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-CLIENT-CLOSE-HONORED".

## HTTP-LINGERING-CLOSE

*SHOULD · RFC 1945 §9.4*

> Note: If the client is sending data, server implementations on TCP should be careful to ensure that the client acknowledges receipt of the packet(s) containing the response prior to closing the input connection.

When the server closes a connection on which the client sent octets it did not read, it closes in stages so that the connection is not reset: a reset can make the client lose the response.

The harness records whether reading ended in a connection reset, and whether a response was then left incomplete.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-LINGERING-CLOSE".

## HTTP-MALFORMED-CLOSE

*SHOULD · RFC 9112 §2.2, RFC 9110 §2.3, RFC 6455 §10.7*

> When a server listening only for HTTP request messages, or processing what appears from the start-line to be an HTTP request message, receives a sequence of octets that does not match the HTTP-message grammar aside from the robustness exceptions listed above, the server SHOULD respond with a 400 (Bad Request) response and close the connection.

> A recipient SHOULD parse a received protocol element defensively, with only marginal expectations that the element will conform to its ABNF grammar and fit within a reasonable buffer size.

> If the invalid data is sent during the WebSocket handshake, the server SHOULD return an appropriate HTTP [RFC2616] status code.

A message that does not match the HTTP grammar is answered with 400, and the server then closes the connection rather than read further requests from it.

A client sends these octets:

```text
GET / HTTP/1.1\nHost: example.com\n\n
```

The oracle cites "HTTP-MALFORMED-CLOSE".

## HTTP-CONNECTION-NO-CARRYOVER

*MUST · RFC 9110 §3.3*

> As a result, a server MUST NOT assume that two requests on the same connection are from the same user agent unless the connection is secured and specific to that agent.

A later request on a connection is delivered without the HTTP_ variables of an earlier request's fields that it does not carry itself: nothing of one request's head reaches the environment of the next.

A client sends these octets:

```text
GET /one HTTP/1.1\r\nHost: example.com\r\nX-First: one\r\n\r\nGET /two HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-CONNECTION-NO-CARRYOVER".

## HTTP-EXPECT-CONTINUE

*MUST · RFC 9110 §10.1.1*

> * A server MAY omit sending a 100 (Continue) response if it has already received some or all of the content for the corresponding request, or if the framing indicates that there is no content.

> * A server that sends a 100 (Continue) response MUST ultimately send a final status code, once it receives and processes the request content, unless the connection is closed prematurely.

> Upon receiving an HTTP/1.1 (or later) request that has a method, target URI, and complete header section that contains a 100-continue expectation and an indication that request content will follow, an origin server MUST send either: * an immediate response with a final status code, if that status can be determined by examining just the method, target URI, and header fields, or * an immediate 100 (Continue) response to encourage the client to send the request content.

> The origin server MUST NOT wait for the content before sending the 100 (Continue) response.

When an HTTP/1.1 request with Expect: 100-continue announces content and the client holds the content back after the head, the server answers without waiting for it: with 100 (Continue), or with a final response. After a 100, a final response follows once the content has been sent.

A scenario that holds the content back sends the head, waits for an answer, and only then sends the content; the harness records whether anything arrived while it waited.

A client sends these octets:

```text
POST /upload HTTP/1.1\r\nHost: example.com\r\nContent-Length: 5\r\nExpect: 100-continue\r\n\r\nhello
```

The oracle cites "HTTP-EXPECT-CONTINUE".

## HTTP-EXPECT-UNKNOWN

*MUST · RFC 9110 §10.1.1*

> A server that receives an Expect field value containing a member other than 100-continue MAY respond with a 417 (Expectation Failed) status code to indicate that the unexpected expectation cannot be met.

A request with an expectation other than 100-continue is delivered, or refused with 417.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\nExpect: something-else\r\n\r\n
```

The oracle cites "HTTP-EXPECT-UNKNOWN".

## HTTP-UPGRADE-IGNORED-IN-1.0

*MUST · RFC 9110 §7.8*

> A server that receives an Upgrade header field in an HTTP/1.0 request MUST ignore that Upgrade field.

The Upgrade field of an HTTP/1.0 request is ignored: rack.protocol is absent or empty, and the server does not switch protocols (no 101 response).

A client sends these octets:

```text
GET /chat HTTP/1.0\r\nConnection: upgrade\r\nUpgrade: websocket\r\n\r\n
```

The oracle cites "HTTP-UPGRADE-IGNORED-IN-1.0".

## HTTP-UPGRADE-426

*MUST · RFC 9110 §7.8, RFC 9110 §15.5.22*

> A server that sends a 426 (Upgrade Required) response MUST send an Upgrade header field to indicate the acceptable protocols, in order of descending preference.

> The server MUST send an Upgrade header field in a 426 response to indicate the required protocol(s) (Section 7.8).

A 426 response the server writes itself carries an Upgrade field.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-UPGRADE-426".

## HTTP-UPGRADE-101-HEADER

*MUST · RFC 9110 §7.8, RFC 9110 §15.2.2*

> A server that sends a 101 (Switching Protocols) response MUST send an Upgrade header field to indicate the new protocol(s) to which the connection is being switched; if multiple protocol layers are being switched, the sender MUST list the protocols in layer-ascending order.

> The server MUST generate an Upgrade header field in the response that indicates which protocol(s) will be in effect after this response.

Every 101 (Switching Protocols) response carries an Upgrade field naming the protocol switched to.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-UPGRADE-101-HEADER".

## HTTP-UPGRADE-ONLY-OFFERED

*MUST · RFC 9110 §7.8*

> A server MUST NOT switch to a protocol that was not indicated by the client in the corresponding request's Upgrade header field.

The server sends 101 only to switch to a protocol the request's Upgrade field offered.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-UPGRADE-ONLY-OFFERED".

## HTTP-UPGRADE-EXPECT-CONTINUE

*MUST · RFC 9110 §7.8*

> If a server receives both an Upgrade and an Expect header field with the "100-continue" expectation (Section 10.1.1), the server MUST send a 100 (Continue) response before sending a 101 (Switching Protocols) response.

When a request carries both Upgrade and Expect: 100-continue and the server answers 101, a 100 (Continue) response comes first.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-UPGRADE-EXPECT-CONTINUE".

## HTTP-WEBSOCKET-EXTENSIONS-REQUESTED

*MUST · RFC 6455 §9, RFC 6455 §4.2.2*

> A server MUST NOT respond with any extension not requested by the client.

> Extensions not listed by the client MUST NOT be listed.

A Sec-WebSocket-Extensions field the server adds names only extensions the request offered.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-WEBSOCKET-EXTENSIONS-REQUESTED".

## HTTP-WEBSOCKET-SUBPROTOCOL-NOT-ADDED

*MUST · RFC 6455 §4.2.2*

> The absence of such a field is equivalent to the null value (meaning that if the server does not wish to agree to one of the suggested subprotocols, it MUST NOT send back a |Sec-WebSocket-Protocol| header field in its response).

The server adds no Sec-WebSocket-Protocol field the application did not return: choosing a subprotocol is the application's.

Every verdict lists this requirement among its response rules.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites "HTTP-WEBSOCKET-SUBPROTOCOL-NOT-ADDED".
