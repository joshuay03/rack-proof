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
| `rfc5234.txt` | RFC 5234, ABNF (January 2008) | the core rules the grammars use |
| `rfc7405.txt` | RFC 7405, Case-Sensitive String Support in ABNF (December 2014) | updates RFC 5234 |
| `rfc2119.txt` | RFC 2119, Key words for use in RFCs (March 1997) | what MUST, SHOULD and MAY mean |
| `rfc8174.txt` | RFC 8174, Ambiguity of Uppercase vs Lowercase in RFC 2119 Key Words (May 2017) | updates RFC 2119 |
| `rack-3.2.9-SPEC.rdoc` | The Rack specification as shipped with rack 3.2.9 | the application-facing contract |

The RFCs are unmodified copies from <https://www.rfc-editor.org/>. Do not edit
these files. To move to a newer text, add it under a new name, change the
quotations in `formal/RackProof/Requirements.lean`, and let the tests say
what no longer matches.

Not pinned, on purpose: RFC 9111 (HTTP Caching), because a Rack server is not
a cache; RFC 9113 and RFC 9114 (HTTP/2, HTTP/3), outside the charter's
current scope; RFC 3986's updates RFC 7320 and RFC 8820, which constrain the
authors of other specifications rather than implementations; and RFC 6455's
updates RFC 7936, RFC 8307 and RFC 8441, which concern registries, well-known
URIs and HTTP/2; RFC 8446 and RFC 2818 (TLS and HTTP over TLS), because TLS
is outside the charter; and RFC 7230, which the Rack specification cites for
the token grammar of header names but which RFC 9110 and RFC 9112 obsolete
(the token rule is unchanged in RFC 9110 section 5.6.2).

`RackProof::Sources` (`lib/rack_proof/sources.rb`) splits each text into
sections and lists its normative statements: sentences with the capitalized
key words of RFC 2119 and RFC 8174, or, for RFC 1945, RFC 3986 and the Rack
specification, which do not use that convention, the lowercase words.
