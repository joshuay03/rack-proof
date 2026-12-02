# Security policy requirements

Requirements of the provisional [Rack Proof Security Policy](../security-policy.md). These are project policy stated in plain words. Where a passage of an RFC is shown it is context, not the requirement's authority.

Every example on this page is run as a test. A quotation fails the test unless it is the one the Lean
registry holds and it occurs word for word in the cited section of the pinned text in `sources/`.

## SEC-REQUEST-LINE-SYNTAX

Requirement "SEC-REQUEST-LINE-SYNTAX".

It is a "security" requirement at the "must" level.

It is project policy: section "1" of the Rack Proof Security Policy.

"RFC 9112" section "2.2" says:

```text
When a server listening only for HTTP request messages, or processing what appears from the start-line to be an HTTP request message, receives a sequence of octets that does not match the HTTP-message grammar aside from the robustness exceptions listed above, the server SHOULD respond with a 400 (Bad Request) response and close the connection.
```

Rack Proof enforces:

```text
A message whose first line is not a request line, even under the lenient whitespace parsing RFC 9112 permits, must not be delivered to the application.
```

It is formalized by the Lean definition "RackProof.HTTP.parseRequestLine".

It is formalized by the Lean theorem "RackProof.HTTP.parseRequestLine_some".

It is formalized by the Lean definition "RackProof.Rack.lenientRequestLine".

A client sends these octets:

```text
GET /\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## SEC-TARGET-CONTROL-OCTET

Requirement "SEC-TARGET-CONTROL-OCTET".

It is a "security" requirement at the "must" level.

It is project policy: section "2" of the Rack Proof Security Policy.

"RFC 9112" section "3.2" says:

```text
Recipients of an invalid request-line SHOULD respond with either a 400 (Bad Request) error or a 301 (Moved Permanently) redirect with the request-target properly encoded.
```

Rack Proof enforces:

```text
A request whose request-target contains a control octet (0x00-0x1F or 0x7F) must not be delivered to the application.
```

It is formalized by the Lean definition "RackProof.Rack.decide".

It is formalized by the Lean definition "RackProof.Rack.isControl".

A client sends these octets:

```text
GET /a\x01b HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## SEC-FIELD-LINE-SYNTAX

Requirement "SEC-FIELD-LINE-SYNTAX".

It is a "security" requirement at the "must" level.

It is project policy: section "3" of the Rack Proof Security Policy.

Rack Proof enforces:

```text
A request containing a line in the field section that has no colon, or whose field name is empty or not a token, must not be delivered to the application.
```

It is formalized by the Lean definition "RackProof.HTTP.parseFieldLine".

It is formalized by the Lean theorem "RackProof.HTTP.parseFieldLine_some".

It is formalized by the Lean definition "RackProof.Rack.lenientFields".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\nnot a field line\r\n\r\n
```

The oracle cites it.

## SEC-INCOMPLETE-HEAD

Requirement "SEC-INCOMPLETE-HEAD".

It is a "security" requirement at the "must" level.

It is project policy: section "4" of the Rack Proof Security Policy.

Rack Proof enforces:

```text
The application must not be invoked before the complete request head, including its terminating empty line, has been received.
```

It is formalized by the Lean definition "RackProof.HTTP.parseHead".

It is formalized by the Lean theorem "RackProof.Rack.judge_prefix_incomplete".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n
```

The oracle cites it.

`judge_prefix_incomplete` proves that the oracle gives no verdict on any proper prefix of a request head.

## SEC-FIELD-NAME-UNDERSCORE

Requirement "SEC-FIELD-NAME-UNDERSCORE".

It is a "security" requirement at the "must" level.

It is project policy: section "5" of the Rack Proof Security Policy.

Rack Proof enforces:

```text
A field whose name contains an underscore must not share an environment key with another field. A server rejects the request, drops the field, or, when its key collides with no other field, delivers it.
```

It is formalized by the Lean definition "RackProof.Rack.decide".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\nX-Auth-User: alice\r\nX_Auth_User: mallory\r\n\r\n
```

The oracle cites it.
