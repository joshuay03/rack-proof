# HTTP Specification

Rack Proof models HTTP/1.0 (RFC 1945) and HTTP/1.1 (RFC 9110, RFC 9112, and supporting RFCs). Each page opens with a summary table of its requirements; every requirement has a stable `HTTP-*` identifier, its RFC citation and quotation, and an executable example checked against the Lean oracle.

| Page | Covers |
| --- | --- |
| [Request line & targets](request-line.md) | Methods, request-targets, URI syntax, HTTP versions, whitespace, line endings |
| [Headers & fields](headers.md) | Field syntax, `Host`, `obs-fold`, control octets, trailers, cookies, preconditions |
| [Message framing & bodies](framing.md) | `Content-Length`, `Transfer-Encoding`, chunked encoding, incomplete bodies |
| [Connections & upgrades](connections.md) | Keep-alive, closing, pipelining, `Expect: 100-continue`, `Upgrade`, WebSockets |
| [Responses](responses.md) | Status lines, `Date`, `204`/`304`/`HEAD`/`1xx`, hop-by-hop fields, error responses |
