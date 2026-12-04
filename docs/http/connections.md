# HTTP Connections, Pipelining, and Upgrades

Rules for connection lifecycle and protocol transitions: persistent connections, pipelining order, `Connection: close`, lingering close, `Expect: 100-continue`, `Upgrade`, and WebSocket handshakes.

## HTTP-PERSISTENT-CONNECTIONS

*SHOULD · RFC 9112 §9.3, RFC 9112 §9.5*

> HTTP implementations SHOULD support persistent connections.

> A server SHOULD sustain persistent connections, when possible, and allow the underlying transport's flow-control mechanisms to resolve temporary overloads rather than terminate connections with the expectation that clients will retry.

## HTTP-PIPELINE-ORDER

*MUST · RFC 9112 §9.3.2, RFC 9112 §9.5, RFC 2119 §5*

> A server MAY process a sequence of pipelined requests in parallel if they all have safe methods (Section 9.2.1 of [HTTP]), but it MUST send the corresponding responses in the same order that the requests were received.

> A client, server, or proxy MAY close the transport connection at any time.

> An implementation which does not include a particular option MUST be prepared to interoperate with another implementation which does include the option, though perhaps with reduced functionality.

## HTTP-CONNECTION-CLOSE

*MUST · RFC 9112 §9.6, RFC 9110 §5.5*

> A server that receives a "close" connection option MUST initiate closure of the connection (see below) after it sends the final response to the request that contained the "close" connection option.

> The server MUST NOT process any further requests received on that connection.

> When a specific version of HTTP allows such whitespace to appear in a message, a field parsing implementation MUST exclude such whitespace prior to evaluating the field value.

## HTTP-CONNECTION-CLOSE-ANNOUNCED

*SHOULD · RFC 9112 §9.6*

> The server SHOULD send a "close" connection option in its final response on that connection.

## HTTP-1.0-CLOSE

*MUST · RFC 9112 §9.3, RFC 2119 §5*

> A client MAY send additional requests on a persistent connection until it sends or receives a "close" connection option or receives an HTTP/1.0 response without a "keep-alive" connection option.

> In the same vein an implementation which does include a particular option MUST be prepared to interoperate with another implementation which does not include the option (except, of course, for the feature the option provides.)

## HTTP-CLOSE-ANNOUNCED

*SHOULD · RFC 9110 §10.1.1, RFC 9112 §9.6*

> * A server that responds with a final status code before reading the entire request content SHOULD indicate whether it intends to close the connection (e.g., see Section 9.6 of [HTTP/1.1]) or continue reading the request content.

> A sender SHOULD send a Connection header field (Section 7.6.1 of [HTTP]) containing the "close" connection option when it intends to close a connection.

## HTTP-CLOSE-AFTER-CLOSE-SENT

*MUST · RFC 9112 §9.6*

> A server that sends a "close" connection option MUST initiate closure of the connection (see below) after it sends the response containing the "close" connection option.

## HTTP-CLIENT-CLOSE-HONORED

*SHOULD · RFC 9112 §9.5*

> Implementations SHOULD constantly monitor open connections for a received closure signal and respond to it as appropriate, since prompt closure of both sides of a connection enables allocated system resources to be reclaimed.

## HTTP-LINGERING-CLOSE

*SHOULD · RFC 1945 §9.4*

> Note: If the client is sending data, server implementations on TCP should be careful to ensure that the client acknowledges receipt of the packet(s) containing the response prior to closing the input connection.

## HTTP-MALFORMED-CLOSE

*SHOULD · RFC 9112 §2.2, RFC 9110 §2.3, RFC 6455 §10.7*

> When a server listening only for HTTP request messages, or processing what appears from the start-line to be an HTTP request message, receives a sequence of octets that does not match the HTTP-message grammar aside from the robustness exceptions listed above, the server SHOULD respond with a 400 (Bad Request) response and close the connection.

> A recipient SHOULD parse a received protocol element defensively, with only marginal expectations that the element will conform to its ABNF grammar and fit within a reasonable buffer size.

> If the invalid data is sent during the WebSocket handshake, the server SHOULD return an appropriate HTTP [RFC2616] status code.

## HTTP-CONNECTION-NO-CARRYOVER

*MUST · RFC 9110 §3.3*

> As a result, a server MUST NOT assume that two requests on the same connection are from the same user agent unless the connection is secured and specific to that agent.

## HTTP-EXPECT-CONTINUE

*MUST · RFC 9110 §10.1.1*

> * A server MAY omit sending a 100 (Continue) response if it has already received some or all of the content for the corresponding request, or if the framing indicates that there is no content.

> * A server that sends a 100 (Continue) response MUST ultimately send a final status code, once it receives and processes the request content, unless the connection is closed prematurely.

> Upon receiving an HTTP/1.1 (or later) request that has a method, target URI, and complete header section that contains a 100-continue expectation and an indication that request content will follow, an origin server MUST send either: * an immediate response with a final status code, if that status can be determined by examining just the method, target URI, and header fields, or * an immediate 100 (Continue) response to encourage the client to send the request content.

> The origin server MUST NOT wait for the content before sending the 100 (Continue) response.

## HTTP-EXPECT-UNKNOWN

*MUST · RFC 9110 §10.1.1*

> A server that receives an Expect field value containing a member other than 100-continue MAY respond with a 417 (Expectation Failed) status code to indicate that the unexpected expectation cannot be met.

## HTTP-UPGRADE-IGNORED-IN-1.0

*MUST · RFC 9110 §7.8*

> A server that receives an Upgrade header field in an HTTP/1.0 request MUST ignore that Upgrade field.

## HTTP-UPGRADE-426

*MUST · RFC 9110 §7.8, RFC 9110 §15.5.22*

> A server that sends a 426 (Upgrade Required) response MUST send an Upgrade header field to indicate the acceptable protocols, in order of descending preference.

> The server MUST send an Upgrade header field in a 426 response to indicate the required protocol(s) (Section 7.8).

## HTTP-UPGRADE-101-HEADER

*MUST · RFC 9110 §7.8, RFC 9110 §15.2.2*

> A server that sends a 101 (Switching Protocols) response MUST send an Upgrade header field to indicate the new protocol(s) to which the connection is being switched; if multiple protocol layers are being switched, the sender MUST list the protocols in layer-ascending order.

> The server MUST generate an Upgrade header field in the response that indicates which protocol(s) will be in effect after this response.

## HTTP-UPGRADE-ONLY-OFFERED

*MUST · RFC 9110 §7.8*

> A server MUST NOT switch to a protocol that was not indicated by the client in the corresponding request's Upgrade header field.

## HTTP-UPGRADE-EXPECT-CONTINUE

*MUST · RFC 9110 §7.8*

> If a server receives both an Upgrade and an Expect header field with the "100-continue" expectation (Section 10.1.1), the server MUST send a 100 (Continue) response before sending a 101 (Switching Protocols) response.

## HTTP-WEBSOCKET-EXTENSIONS-REQUESTED

*MUST · RFC 6455 §9, RFC 6455 §4.2.2*

> A server MUST NOT respond with any extension not requested by the client.

> Extensions not listed by the client MUST NOT be listed.

## HTTP-WEBSOCKET-SUBPROTOCOL-NOT-ADDED

*MUST · RFC 6455 §4.2.2*

> The absence of such a field is equivalent to the null value (meaning that if the server does not wish to agree to one of the suggested subprotocols, it MUST NOT send back a |Sec-WebSocket-Protocol| header field in its response).
