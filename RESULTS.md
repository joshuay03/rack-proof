# Conformance results

Results of Rack Proof 0.1.0 for the servers it currently targets.
Regenerate with `rake results`.

Read these with the scope in mind. The specification covers HTTP/1.0
and HTTP/1.1 connections: every request a connection carries, with its
body, what the application observes, and every response the server
writes; TLS, HTTP/2 and HTTP/3 are outside it. A pass is evidence of
conformance within that domain, not a proof of correctness, and
"unsupported" scenarios say nothing about a server either way. Security
policy requirements are provisional project policy, not RFC or Rack
requirements.

| Server | Version | Scenarios | Passed | Failed | Unsupported | HTTP | Rack | Security policy |
| --- | --- | ---: | ---: | ---: | ---: | --- | --- | --- |
| puma | 8.1.4 | 1043 | 44 | 999 | 0 | **fail** (998) | **fail** (613) | **fail** (1) |
| falcon | 0.57.0 | 1043 | 74 | 969 | 0 | **fail** (938) | **fail** (613) | **fail** (20) |
| pitchfork | 0.19.0 | 1043 | 33 | 1010 | 0 | **fail** (434) | **fail** (664) | **fail** (5) |

Generated scenarios use seed 20261202. Baselines are not applied here: every failure is counted.

## Requirements violated

| Requirement | Category | puma | falcon | pitchfork |
| --- | --- | ---: | ---: | ---: |
| `HTTP-1.0-CLOSE` | HTTP | 0 | 6 | 13 |
| `HTTP-1.0-RESPONSE-EMPTY-CONTENT-LENGTH` | HTTP | 0 | 0 | 29 |
| `HTTP-BODY-INCOMPLETE` | HTTP | 0 | 1 | 0 |
| `HTTP-CHUNK-EXT-IGNORED` | HTTP | 1 | 10 | 2 |
| `HTTP-CHUNKED-MALFORMED` | HTTP | 13 | 7 | 6 |
| `HTTP-CLOSE-AFTER-CLOSE-SENT` | HTTP | 1 | 11 | 52 |
| `HTTP-CONNECTION-CLOSE` | HTTP | 0 | 1 | 0 |
| `HTTP-CONTENT-LENGTH-INVALID` | HTTP | 0 | 0 | 18 |
| `HTTP-CONTENT-LENGTH-REPEATED` | HTTP | 0 | 0 | 4 |
| `HTTP-DATE-ORIGIN` | HTTP | 993 | 905 | 282 |
| `HTTP-EXPECT-CONTINUE` | HTTP | 0 | 1 | 1 |
| `HTTP-EXPECT-UNKNOWN` | HTTP | 0 | 1 | 0 |
| `HTTP-FRAMING-ERROR-CLOSE` | HTTP | 0 | 10 | 12 |
| `HTTP-HEAD-NO-CONTENT` | HTTP | 0 | 0 | 47 |
| `HTTP-HOST-DUPLICATE` | HTTP | 13 | 0 | 13 |
| `HTTP-HOST-INVALID` | HTTP | 8 | 10 | 8 |
| `HTTP-HOST-MISSING` | HTTP | 0 | 8 | 10 |
| `HTTP-LINE-TERMINATOR` | HTTP | 2 | 1 | 2 |
| `HTTP-LIST-EMPTY-ELEMENTS` | HTTP | 1 | 0 | 0 |
| `HTTP-NO-1XX-TO-1.0` | HTTP | 3 | 0 | 0 |
| `HTTP-NO-CONTENT-STATUS` | HTTP | 0 | 1 | 0 |
| `HTTP-OBS-FOLD` | HTTP | 0 | 0 | 2 |
| `HTTP-PIPELINE-ORDER` | HTTP | 0 | 0 | 1 |
| `HTTP-READ-BODY-OR-CLOSE` | HTTP | 0 | 1 | 0 |
| `HTTP-RESPONSE-304-FIELDS` | HTTP | 0 | 6 | 0 |
| `HTTP-RESPONSE-CONTENT-LENGTH-304` | HTTP | 0 | 6 | 0 |
| `HTTP-RESPONSE-HOP-FIELD-LISTED` | HTTP | 0 | 0 | 1 |
| `HTTP-RESPONSE-SYNTAX` | HTTP | 0 | 1 | 4 |
| `HTTP-TARGET-ABSOLUTE-FORM` | HTTP | 21 | 3 | 10 |
| `HTTP-TARGET-TOO-LONG` | HTTP | 2 | 2 | 0 |
| `HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH` | HTTP | 0 | 0 | 26 |
| `HTTP-TRANSFER-ENCODING-CLOSE` | HTTP | 0 | 3 | 0 |
| `HTTP-TRANSFER-ENCODING-IN-1.0` | HTTP | 0 | 2 | 2 |
| `HTTP-TRANSFER-ENCODING-NOT-CHUNKED` | HTTP | 0 | 10 | 9 |
| `HTTP-UPGRADE-IGNORED-IN-1.0` | HTTP | 0 | 2 | 0 |
| `HTTP-URI-EMPTY-HOST` | HTTP | 1 | 1 | 0 |
| `RACK-APP-INVOKED-ONCE` | Rack | 1 | 39 | 43 |
| `RACK-ENV-CGI-STRING-VALUES` | Rack | 0 | 25 | 0 |
| `RACK-ENV-CONTENT-FIELDS` | Rack | 0 | 30 | 0 |
| `RACK-ENV-HTTP-FIELDS` | Rack | 5 | 315 | 5 |
| `RACK-ENV-NO-HTTP-CONTENT` | Rack | 0 | 2 | 0 |
| `RACK-ENV-OWN-KEYS-DOTTED` | Rack | 602 | 566 | 650 |
| `RACK-ENV-PATH-INFO` | Rack | 0 | 9 | 1 |
| `RACK-INPUT-BODY` | Rack | 0 | 16 | 2 |
| `RACK-PARTIAL-HIJACK` | Rack | 0 | 0 | 1 |
| `RACK-PATH-INFO-FORM` | Rack | 17 | 20 | 10 |
| `RACK-RESPONSE-DELIVERED` | Rack | 0 | 35 | 0 |
| `RACK-RESPONSE-RACK-HEADERS-HIDDEN` | Rack | 0 | 0 | 1 |
| `RACK-SERVER-NAME` | Rack | 0 | 229 | 0 |
| `RACK-SERVER-PORT` | Rack | 1 | 5 | 0 |
| `RACK-URL-SCHEME` | Rack | 0 | 4 | 0 |
| `SEC-FIELD-NAME-UNDERSCORE` | Security policy | 0 | 13 | 0 |
| `SEC-REQUEST-LINE-SYNTAX` | Security policy | 1 | 0 | 5 |
| `SEC-SIZE-LIMITS` | Security policy | 0 | 1 | 0 |
| `SEC-TARGET-CONTROL-OCTET` | Security policy | 0 | 6 | 0 |

Numbers are failing scenarios. Each requirement's text and citation is printed by `rack-proof requirements`.

## Recommendations not followed

These are "should"-level requirements. They do not affect a server's result.

- puma: `HTTP-1.0-REQUEST-LINE-TOLERANT` in 2 scenarios
- puma: `HTTP-ERROR-RESPONSE-EXPLANATION` in 350 scenarios
- puma: `HTTP-LEADING-EMPTY-LINE` in 8 scenarios
- puma: `HTTP-LINGERING-CLOSE` in 2 scenarios
- puma: `HTTP-MALFORMED-CLOSE` in 73 scenarios
- puma: `HTTP-METHOD-NOT-IMPLEMENTED` in 7 scenarios
- puma: `HTTP-PERSISTENT-CONNECTIONS` in 1 scenarios
- puma: `HTTP-REQUEST-TARGET-INVALID` in 12 scenarios
- puma: `HTTP-RESPONSE-LENGTH-DELIMITED` in 1 scenarios
- puma: `HTTP-RESPONSE-VERSION` in 126 scenarios
- puma: `HTTP-TARGET-USERINFO` in 1 scenarios
- puma: `HTTP-TRANSFER-CODING-UNKNOWN` in 7 scenarios
- puma: `HTTP-VERSION-MAJOR` in 5 scenarios
- puma: `RACK-URL-SCHEME-LAST-HOP` in 1 scenarios
- falcon: `HTTP-1.0-REQUEST-LINE-TOLERANT` in 1 scenarios
- falcon: `HTTP-CHUNKED-PARAMETERS` in 1 scenarios
- falcon: `HTTP-CLIENT-CLOSE-HONORED` in 1 scenarios
- falcon: `HTTP-ERROR-RESPONSE-EXPLANATION` in 5 scenarios
- falcon: `HTTP-HEAD-SAME-FIELDS` in 1 scenarios
- falcon: `HTTP-LEADING-EMPTY-LINE` in 7 scenarios
- falcon: `HTTP-LINGERING-CLOSE` in 1 scenarios
- falcon: `HTTP-MALFORMED-CLOSE` in 26 scenarios
- falcon: `HTTP-METHOD-NOT-IMPLEMENTED` in 11 scenarios
- falcon: `HTTP-REQUEST-TARGET-INVALID` in 13 scenarios
- falcon: `HTTP-TARGET-USERINFO` in 1 scenarios
- falcon: `HTTP-TRANSFER-CODING-UNKNOWN` in 7 scenarios
- falcon: `HTTP-VERSION-MAJOR` in 5 scenarios
- falcon: `HTTP-VERSION-MINOR` in 1 scenarios
- falcon: `RACK-RESPONSE-PROTOCOL-UPGRADE` in 1 scenarios
- falcon: `RACK-URL-SCHEME-LAST-HOP` in 8 scenarios
- pitchfork: `HTTP-1.0-REQUEST-LINE-TOLERANT` in 2 scenarios
- pitchfork: `HTTP-CHUNKED-PARAMETERS` in 1 scenarios
- pitchfork: `HTTP-CONNECTION-CLOSE-ANNOUNCED` in 1 scenarios
- pitchfork: `HTTP-ERROR-RESPONSE-EXPLANATION` in 275 scenarios
- pitchfork: `HTTP-LEADING-EMPTY-LINE` in 7 scenarios
- pitchfork: `HTTP-LINGERING-CLOSE` in 2 scenarios
- pitchfork: `HTTP-MALFORMED-CLOSE` in 9 scenarios
- pitchfork: `HTTP-METHOD-NOT-IMPLEMENTED` in 11 scenarios
- pitchfork: `HTTP-PERSISTENT-CONNECTIONS` in 24 scenarios
- pitchfork: `HTTP-REQUEST-LINE-8000` in 2 scenarios
- pitchfork: `HTTP-REQUEST-TARGET-INVALID` in 8 scenarios
- pitchfork: `HTTP-RESPONSE-CONTENT-LENGTH-KNOWN` in 31 scenarios
- pitchfork: `HTTP-RESPONSE-LENGTH-DELIMITED` in 167 scenarios
- pitchfork: `HTTP-TARGET-USERINFO` in 1 scenarios
- pitchfork: `HTTP-TRANSFER-CODING-UNKNOWN` in 7 scenarios
- pitchfork: `HTTP-VERSION-MAJOR` in 5 scenarios
- pitchfork: `RACK-ENV-HTTP-CORRESPONDENCE` in 650 scenarios
- pitchfork: `RACK-URL-SCHEME-LAST-HOP` in 6 scenarios
