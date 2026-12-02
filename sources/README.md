# Pinned sources

The texts Rack Proof quotes, kept here so that a quotation can be checked
word for word and does not move when a specification is revised.

| File | Document | Why it is here |
| --- | --- | --- |
| `rfc9110.txt` | RFC 9110, HTTP Semantics (June 2022) | HTTP semantics: fields, methods, status codes, versions |
| `rfc9112.txt` | RFC 9112, HTTP/1.1 (June 2022) | HTTP/1 message syntax, framing and connections |
| `rfc9931.txt` | RFC 9931, Security Considerations for Optimistic Protocol Transitions in HTTP/1.1 (March 2026) | updates RFC 9112 |
| `rfc1945.txt` | RFC 1945, Hypertext Transfer Protocol -- HTTP/1.0 (May 1996) | HTTP/1.0, which Rack Proof covers |
| `rfc3875.txt` | RFC 3875, The Common Gateway Interface (CGI) Version 1.1 (October 2004) | the meta-variables the Rack environment adopts |
| `rfc3986.txt` | RFC 3986, Uniform Resource Identifier (URI): Generic Syntax (January 2005) | request-target and Host grammar |
| `rfc6265.txt` | RFC 6265, HTTP State Management Mechanism (April 2011) | the Cookie field |
| `rfc6455.txt` | RFC 6455, The WebSocket Protocol (December 2011) | the WebSocket upgrade |
| `rfc6585.txt` | RFC 6585, Additional HTTP Status Codes (April 2012) | 431 Request Header Fields Too Large |
| `rfc8297.txt` | RFC 8297, An HTTP Status Code for Indicating Hints (December 2017) | 103 (Early Hints), which a server sends for `rack.early_hints` |
| `rfc5234.txt` | RFC 5234, ABNF (January 2008) | the core rules the grammars use |
| `rfc7405.txt` | RFC 7405, Case-Sensitive String Support in ABNF (December 2014) | updates RFC 5234 |
| `rfc2119.txt` | RFC 2119, Key words for use in RFCs (March 1997) | what MUST, SHOULD and MAY mean |
| `rfc8174.txt` | RFC 8174, Ambiguity of Uppercase vs Lowercase in RFC 2119 Key Words (May 2017) | updates RFC 2119 |
| `rack-3.2.9-SPEC.rdoc` | The Rack specification as shipped with rack 3.2.9 | the application-facing contract |

The RFCs are unmodified copies from <https://www.rfc-editor.org/>. Do not edit
these files. To move to a newer text, add it under a new name, change the
quotations in `formal/RackProof/Requirements.lean`, and let the tests say
what no longer matches.

Not pinned, on purpose:

- RFC 9111 (HTTP Caching), because a Rack server is not a cache.
- RFC 9113 and RFC 9114 (HTTP/2, HTTP/3), outside the charter's current scope.
- RFC 8446 and RFC 2818 (TLS and HTTP over TLS), with RFC 2817 (upgrading to
  TLS), RFC 5246 and RFC 6066, because TLS is outside the charter.
- RFC 793 and RFC 9293 (TCP), which the operating system implements; the part
  a server controls, closing without a reset, is RFC 9112 §9.6.
- RFC 3986's updates RFC 7320 and RFC 8820, which constrain the authors of
  other specifications rather than implementations.
- RFC 6455's updates RFC 7936, RFC 8307 and RFC 8441, which concern
  registries, well-known URIs and HTTP/2; and the texts RFC 6455 builds on
  (RFC 4648 and FIPS 180-3 for the accept value, RFC 3629, RFC 6454, RFC 3987,
  RFC 4086), which concern the handshake value and frames the application
  computes and handles under Rack, or the client.
- RFC 9298 and RFC 9484 (proxying UDP and IP), which bind those proxies and
  their clients; a Rack server only offers the protocol to the application.
- RFC 1950, RFC 1951 and RFC 1952 (the zlib, deflate and gzip formats): a
  server need not understand those transfer codings, and when one decodes
  them the oracle answers unsupported.
- The texts RFC 6265 uses for domain matching and canonicalization (RFC 1034,
  RFC 1123, RFC 3490, RFC 4790, RFC 5890), which bind user agents, or the
  application that writes Set-Cookie.
- Texts for the application's part of HTTP: media types (RFC 2046), methods
  and status codes defined elsewhere (RFC 5789, RFC 4918), authentication
  schemes (RFC 7616, RFC 7617), Link (RFC 8288), language tags (RFC 5646),
  field-value encodings (RFC 8187), form data (RFC 7578); and registry and
  process texts (RFC 8126 and the like), which bind specification authors.
- RFC 7239 (Forwarded), whose requirements bind the proxies that generate the
  field and the authors of new parameters; a Rack server, told of no proxy it
  may trust, sets `rack.url_scheme` from the last hop
  (`RACK-URL-SCHEME-LAST-HOP`).
- Obsolete predecessors that pinned texts cite (RFC 2616, RFC 2068, RFC 7230
  to RFC 7235, RFC 7540, RFC 2109, RFC 2965, RFC 2396, RFC 2732, RFC 1738,
  RFC 1808), whose rules the pinned successors restate. The Rack
  specification cites RFC 7230 for the token grammar of header names, which
  is unchanged in RFC 9110 section 5.6.2.

`RackProof::Sources` (`lib/rack_proof/sources.rb`) splits each text into
sections and lists its normative statements: sentences with the capitalized
key words of RFC 2119 and RFC 8174, or, for RFC 1945, RFC 3986 and the Rack
specification, which do not use that convention, the lowercase words.
