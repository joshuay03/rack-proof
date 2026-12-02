# Conformance results

Results of Rack Proof 0.1.0 for the servers it currently targets.
Regenerate with `rake results`.

Read these with the scope in mind. The specification covers the request
head of a single HTTP/1.0 or HTTP/1.1 request without a body. A pass is
evidence of conformance within that domain, not a proof of correctness,
and "unsupported" scenarios say nothing about a server either way.
Security policy requirements are provisional project policy, not RFC or
Rack requirements.

| Server | Version | Scenarios | Passed | Failed | Unsupported | HTTP | Rack | Security policy |
| --- | --- | ---: | ---: | ---: | ---: | --- | --- | --- |
| puma | 8.1.4 | 830 | 38 | 792 | 0 | **fail** (791) | **fail** (534) | pass |
| falcon | 0.57.0 | 830 | 30 | 800 | 0 | **fail** (770) | **fail** (532) | **fail** (16) |
| pitchfork | 0.19.0 | 830 | 28 | 802 | 0 | **fail** (316) | **fail** (567) | **fail** (3) |

Generated scenarios use seed 20261202. Baselines are not applied here: every failure is counted.

## Requirements violated

| Requirement | Category | puma | falcon | pitchfork |
| --- | --- | ---: | ---: | ---: |
| `HTTP-1.0-CLOSE` | HTTP | 0 | 5 | 13 |
| `HTTP-1.0-RESPONSE-EMPTY-CONTENT-LENGTH` | HTTP | 0 | 0 | 28 |
| `HTTP-BODY-INCOMPLETE` | HTTP | 0 | 1 | 0 |
| `HTTP-CHUNK-EXT-IGNORED` | HTTP | 1 | 10 | 2 |
| `HTTP-CHUNKED-MALFORMED` | HTTP | 6 | 10 | 2 |
| `HTTP-CLOSE-AFTER-CLOSE-SENT` | HTTP | 0 | 11 | 50 |
| `HTTP-CONNECTION-CLOSE` | HTTP | 0 | 1 | 0 |
| `HTTP-CONTENT-LENGTH-INVALID` | HTTP | 0 | 0 | 17 |
| `HTTP-CONTENT-LENGTH-REPEATED` | HTTP | 0 | 0 | 4 |
| `HTTP-DATE-ORIGIN` | HTTP | 788 | 735 | 198 |
| `HTTP-EXPECT-CONTINUE` | HTTP | 0 | 1 | 1 |
| `HTTP-EXPECT-UNKNOWN` | HTTP | 0 | 1 | 0 |
| `HTTP-FRAMING-ERROR-CLOSE` | HTTP | 0 | 8 | 12 |
| `HTTP-HEAD-NO-CONTENT` | HTTP | 0 | 0 | 45 |
| `HTTP-HOST-DUPLICATE` | HTTP | 11 | 0 | 11 |
| `HTTP-HOST-INVALID` | HTTP | 5 | 7 | 5 |
| `HTTP-HOST-MISSING` | HTTP | 0 | 7 | 9 |
| `HTTP-LINE-TERMINATOR` | HTTP | 1 | 1 | 2 |
| `HTTP-LIST-EMPTY-ELEMENTS` | HTTP | 1 | 0 | 0 |
| `HTTP-NO-1XX-TO-1.0` | HTTP | 2 | 0 | 0 |
| `HTTP-NO-CONTENT-STATUS` | HTTP | 0 | 1 | 0 |
| `HTTP-OBS-FOLD` | HTTP | 0 | 1 | 0 |
| `HTTP-PIPELINE-ORDER` | HTTP | 0 | 0 | 1 |
| `HTTP-RESPONSE-SYNTAX` | HTTP | 0 | 0 | 4 |
| `HTTP-TARGET-ABSOLUTE-FORM` | HTTP | 20 | 3 | 10 |
| `HTTP-TARGET-TOO-LONG` | HTTP | 1 | 1 | 0 |
| `HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH` | HTTP | 0 | 0 | 12 |
| `HTTP-TRANSFER-ENCODING-CLOSE` | HTTP | 0 | 3 | 0 |
| `HTTP-TRANSFER-ENCODING-IN-1.0` | HTTP | 0 | 2 | 2 |
| `HTTP-TRANSFER-ENCODING-NOT-CHUNKED` | HTTP | 0 | 8 | 5 |
| `HTTP-UPGRADE-IGNORED-IN-1.0` | HTTP | 0 | 1 | 0 |
| `HTTP-URI-EMPTY-HOST` | HTTP | 1 | 1 | 0 |
| `RACK-APP-INVOKED-ONCE` | Rack | 1 | 33 | 39 |
| `RACK-ENV-CGI-STRING-VALUES` | Rack | 0 | 23 | 0 |
| `RACK-ENV-CONTENT-FIELDS` | Rack | 0 | 30 | 0 |
| `RACK-ENV-HTTP-FIELDS` | Rack | 4 | 314 | 4 |
| `RACK-ENV-NO-HTTP-CONTENT` | Rack | 0 | 1 | 0 |
| `RACK-ENV-OWN-KEYS-DOTTED` | Rack | 518 | 482 | 546 |
| `RACK-ENV-PATH-INFO` | Rack | 0 | 9 | 1 |
| `RACK-INPUT-BODY` | Rack | 0 | 16 | 2 |
| `RACK-METHOD-FAITHFUL` | Rack | 6 | 10 | 10 |
| `RACK-PARTIAL-HIJACK` | Rack | 0 | 0 | 1 |
| `RACK-PATH-INFO-FORM` | Rack | 14 | 15 | 6 |
| `RACK-RESPONSE-DELIVERED` | Rack | 0 | 30 | 0 |
| `RACK-RESPONSE-RACK-HEADERS-HIDDEN` | Rack | 0 | 0 | 1 |
| `RACK-SERVER-NAME` | Rack | 0 | 229 | 0 |
| `RACK-SERVER-PORT` | Rack | 1 | 5 | 0 |
| `RACK-URL-SCHEME` | Rack | 0 | 4 | 0 |
| `SEC-FIELD-NAME-UNDERSCORE` | Security policy | 0 | 11 | 0 |
| `SEC-REQUEST-LINE-SYNTAX` | Security policy | 0 | 0 | 3 |
| `SEC-TARGET-CONTROL-OCTET` | Security policy | 0 | 5 | 0 |

Numbers are failing scenarios. Each requirement's text and citation is printed by `rack-proof requirements`.

## Recommendations not followed

These are "should"-level requirements. They do not affect a server's result.

- puma: `HTTP-1.0-REQUEST-LINE-TOLERANT` in 3 scenarios
- puma: `HTTP-CONTENT-TOO-LARGE` in 3 scenarios
- puma: `HTTP-ERROR-RESPONSE-EXPLANATION` in 238 scenarios
- puma: `HTTP-LEADING-EMPTY-LINE` in 7 scenarios
- puma: `HTTP-LENGTH-REQUIRED` in 2 scenarios
- puma: `HTTP-LINGERING-CLOSE` in 1 scenarios
- puma: `HTTP-MALFORMED-CLOSE` in 60 scenarios
- puma: `HTTP-PERSISTENT-CONNECTIONS` in 1 scenarios
- puma: `HTTP-REQUEST-TARGET-INVALID` in 9 scenarios
- puma: `HTTP-RESPONSE-LENGTH-DELIMITED` in 1 scenarios
- puma: `HTTP-RESPONSE-VERSION` in 121 scenarios
- puma: `HTTP-TARGET-USERINFO` in 1 scenarios
- puma: `HTTP-TRANSFER-CODING-UNKNOWN` in 7 scenarios
- puma: `HTTP-VERSION-MAJOR` in 3 scenarios
- puma: `RACK-URL-SCHEME-LAST-HOP` in 1 scenarios
- falcon: `HTTP-1.0-REQUEST-LINE-TOLERANT` in 2 scenarios
- falcon: `HTTP-CHUNKED-PARAMETERS` in 1 scenarios
- falcon: `HTTP-CLIENT-CLOSE-HONORED` in 1 scenarios
- falcon: `HTTP-CONTENT-TOO-LARGE` in 37 scenarios
- falcon: `HTTP-ERROR-RESPONSE-EXPLANATION` in 5 scenarios
- falcon: `HTTP-FIELD-VALUE-CONTROL` in 2 scenarios
- falcon: `HTTP-HEAD-SAME-FIELDS` in 1 scenarios
- falcon: `HTTP-LEADING-EMPTY-LINE` in 7 scenarios
- falcon: `HTTP-LENGTH-REQUIRED` in 4 scenarios
- falcon: `HTTP-LINGERING-CLOSE` in 1 scenarios
- falcon: `HTTP-MALFORMED-CLOSE` in 5 scenarios
- falcon: `HTTP-REQUEST-TARGET-INVALID` in 9 scenarios
- falcon: `HTTP-TARGET-USERINFO` in 1 scenarios
- falcon: `HTTP-TRANSFER-CODING-UNKNOWN` in 7 scenarios
- falcon: `HTTP-VERSION-MAJOR` in 3 scenarios
- falcon: `HTTP-VERSION-MINOR` in 1 scenarios
- falcon: `RACK-RESPONSE-PROTOCOL-UPGRADE` in 1 scenarios
- falcon: `RACK-URL-SCHEME-LAST-HOP` in 8 scenarios
- pitchfork: `HTTP-1.0-REQUEST-LINE-TOLERANT` in 3 scenarios
- pitchfork: `HTTP-CHUNKED-PARAMETERS` in 1 scenarios
- pitchfork: `HTTP-CONNECTION-CLOSE-ANNOUNCED` in 1 scenarios
- pitchfork: `HTTP-CONTENT-TOO-LARGE` in 7 scenarios
- pitchfork: `HTTP-ERROR-RESPONSE-EXPLANATION` in 191 scenarios
- pitchfork: `HTTP-LEADING-EMPTY-LINE` in 7 scenarios
- pitchfork: `HTTP-LENGTH-REQUIRED` in 4 scenarios
- pitchfork: `HTTP-MALFORMED-CLOSE` in 9 scenarios
- pitchfork: `HTTP-PERSISTENT-CONNECTIONS` in 8 scenarios
- pitchfork: `HTTP-REQUEST-LINE-8000` in 1 scenarios
- pitchfork: `HTTP-REQUEST-TARGET-INVALID` in 4 scenarios
- pitchfork: `HTTP-RESPONSE-CONTENT-LENGTH-KNOWN` in 9 scenarios
- pitchfork: `HTTP-RESPONSE-LENGTH-DELIMITED` in 100 scenarios
- pitchfork: `HTTP-TARGET-USERINFO` in 1 scenarios
- pitchfork: `HTTP-TRANSFER-CODING-UNKNOWN` in 7 scenarios
- pitchfork: `HTTP-VERSION-MAJOR` in 3 scenarios
- pitchfork: `RACK-ENV-HTTP-CORRESPONDENCE` in 546 scenarios
- pitchfork: `RACK-URL-SCHEME-LAST-HOP` in 6 scenarios
