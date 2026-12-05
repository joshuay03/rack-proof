# HTTP Specification

Rack Proof models HTTP/1.0 (RFC 1945) and HTTP/1.1 (RFC 9110, RFC 9112, and supporting RFCs). Every requirement has a stable `HTTP-*` identifier, its RFC citation and quotation, and an executable example checked against the Lean oracle.

| Page | Covers |
| --- | --- |
| [Request line & targets](request-line.md) | Methods, request-targets, URI syntax, HTTP versions, whitespace, line endings |
| [Headers & fields](headers.md) | Field syntax, `Host`, `obs-fold`, control octets, trailers, cookies, preconditions |
| [Message framing & bodies](framing.md) | `Content-Length`, `Transfer-Encoding`, chunked encoding, incomplete bodies |
| [Connections & upgrades](connections.md) | Keep-alive, closing, pipelining, `Expect: 100-continue`, `Upgrade`, WebSockets |
| [Responses](responses.md) | Status lines, `Date`, `204`/`206`/`301`/`304`/`408`/`416`/`HEAD`/`1xx`, `TE`, hop-by-hop fields, error responses |

## Scope & Boundaries

Rack Proof specifies and tests **plain-TCP HTTP/1.0 and HTTP/1.1 origin servers implementing Rack 3**: how a server parses one or more requests on a connection (under arbitrary TCP fragmentation), translates each delivered request into a Rack 3 environment and input stream, invokes the application, and frames and serializes every interim and final response it writes.

The following areas are **intentionally outside scope**:

- **HTTP clients**: client-only requirements (such as retrying requests, redirect following, or client-side header generation) are not evaluated.
- **Proxies and intermediaries**: gateway, forward-proxy, and reverse-proxy roles — including `Via`, `Max-Forwards`, `407 Proxy Authentication Required`, `502 Bad Gateway`, `504 Gateway Timeout`, and hop-by-hop forwarding rules — are excluded; origin servers are instead checked not to emit intermediary-only elements.
- **HTTP caching (RFC 9111)**: shared and private cache storage, freshness calculation, `Age`, `Cache-Control` storage directives, and cache invalidation.
- **TLS/HTTPS and SNI**: TLS handshakes, ALPN, SNI-vs-`Host` matching, and TLS closure alerts (RFC 9112 §9.7–§9.8); Rack Proof speaks plain TCP directly to the server.
- **HTTP/0.9 `Simple-Request`**: single-line requests without an HTTP version (`GET /path\r\n`) and headerless `Simple-Response` messages; modern origin servers treat them as malformed HTTP/1.x requests.
- **HTTP/2 and HTTP/3**: binary framing, HPACK/QPACK, multiplexing, QUIC, and h2c/h2 stream semantics (only the HTTP/1.1 `Upgrade` handshake mechanics are modeled).
- **Compression transfer-coding body decoding**: decompressing `gzip`, `deflate`, or `compress` transfer codings on request bodies before delivery to Rack (requests carrying a known compression transfer coding before `chunked` yield `501` or `unsupported`, never a false pass).
- **Wall-clock idle and slowloris timeouts**: RFC 9112 §9.5 imposes no required duration for server timeouts; Rack Proof tests incomplete-message framing and `408` response behavior without prescribing timeout lengths.
- **Post-handshake tunnel and WebSocket frame data**: after a `2xx` response to `CONNECT` or a `101 Switching Protocols` response, the wire protocol is no longer HTTP/1.x; Rack Proof checks only that the server stops reading HTTP requests on the connection.
- **Application-owned RFC 9110 resource semantics**: content negotiation (`Accept*`), conditional evaluation (`If-*` status selection), range slicing, authentication verification, and representation generation belong to the Rack application; Rack Proof verifies that the server faithfully passes request fields to Rack and preserves required response semantics (such as `206`, `304`, `416`, and `HEAD` rules).
