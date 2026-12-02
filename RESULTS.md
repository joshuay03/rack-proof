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
| puma | 8.1.4 | 779 | 724 | 55 | 0 | **fail** (43) | **fail** (12) | pass |
| falcon | 0.57.0 | 779 | 381 | 398 | 0 | **fail** (28) | **fail** (367) | **fail** (16) |
| pitchfork | 0.19.0 | 779 | 657 | 122 | 0 | **fail** (120) | **fail** (39) | pass |

Generated scenarios use seed 20261202. Baselines are not applied here: every failure is counted.

## Requirements violated

| Requirement | Category | puma | falcon | pitchfork |
| --- | --- | ---: | ---: | ---: |
| `HTTP-CHUNKED-MALFORMED` | HTTP | 6 | 2 | 2 |
| `HTTP-CONTENT-LENGTH-INVALID` | HTTP | 0 | 0 | 17 |
| `HTTP-CONTENT-LENGTH-REPEATED` | HTTP | 0 | 0 | 4 |
| `HTTP-EXPECT-UNKNOWN` | HTTP | 0 | 1 | 0 |
| `HTTP-FRAMING-ERROR-CLOSE` | HTTP | 0 | 8 | 13 |
| `HTTP-HEAD-NO-CONTENT` | HTTP | 0 | 0 | 44 |
| `HTTP-HOST-DUPLICATE` | HTTP | 10 | 0 | 10 |
| `HTTP-HOST-INVALID` | HTTP | 3 | 3 | 3 |
| `HTTP-HOST-MISSING` | HTTP | 0 | 7 | 9 |
| `HTTP-LINE-TERMINATOR` | HTTP | 0 | 0 | 2 |
| `HTTP-NO-1XX-TO-1.0` | HTTP | 2 | 0 | 0 |
| `HTTP-NO-CONTENT-STATUS` | HTTP | 0 | 1 | 0 |
| `HTTP-PIPELINE-ORDER` | HTTP | 0 | 0 | 1 |
| `HTTP-TARGET-ABSOLUTE-FORM` | HTTP | 20 | 2 | 10 |
| `HTTP-TARGET-TOO-LONG` | HTTP | 1 | 1 | 0 |
| `HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH` | HTTP | 0 | 0 | 12 |
| `HTTP-TRANSFER-ENCODING-CLOSE` | HTTP | 0 | 3 | 0 |
| `HTTP-TRANSFER-ENCODING-IN-1.0` | HTTP | 0 | 2 | 2 |
| `HTTP-TRANSFER-ENCODING-NOT-CHUNKED` | HTTP | 1 | 8 | 5 |
| `RACK-APP-INVOKED-ONCE` | Rack | 1 | 31 | 37 |
| `RACK-ENV-CONTENT-FIELDS` | Rack | 0 | 30 | 0 |
| `RACK-ENV-HTTP-FIELDS` | Rack | 0 | 322 | 0 |
| `RACK-ENV-NO-HTTP-CONTENT` | Rack | 0 | 1 | 0 |
| `RACK-ENV-PATH-INFO` | Rack | 0 | 0 | 1 |
| `RACK-INPUT-BODY` | Rack | 0 | 23 | 0 |
| `RACK-PATH-INFO-FORM` | Rack | 10 | 14 | 1 |
| `RACK-RESPONSE-DELIVERED` | Rack | 0 | 31 | 0 |
| `RACK-SERVER-NAME` | Rack | 0 | 232 | 0 |
| `RACK-SERVER-PORT` | Rack | 1 | 2 | 0 |
| `RACK-URL-SCHEME` | Rack | 0 | 3 | 0 |
| `SEC-FIELD-NAME-UNDERSCORE` | Security policy | 0 | 11 | 0 |
| `SEC-TARGET-CONTROL-OCTET` | Security policy | 0 | 5 | 0 |

Numbers are failing scenarios. Each requirement's text and citation is printed by `rack-proof requirements`.

## Recommendations not followed

These are "should"-level requirements. They do not affect a server's result.

- puma: `HTTP-LENGTH-REQUIRED` in 2 scenarios
- puma: `HTTP-METHOD-NOT-IMPLEMENTED` in 7 scenarios
- puma: `HTTP-REQUEST-TARGET-INVALID` in 14 scenarios
- puma: `HTTP-RESPONSE-VERSION` in 121 scenarios
- puma: `HTTP-VERSION-MAJOR` in 3 scenarios
- puma: `RACK-URL-SCHEME-LAST-HOP` in 1 scenarios
- falcon: `HTTP-FIELD-VALUE-CONTROL` in 2 scenarios
- falcon: `HTTP-LENGTH-REQUIRED` in 2 scenarios
- falcon: `HTTP-MALFORMED-CLOSE` in 7 scenarios
- falcon: `HTTP-METHOD-NOT-IMPLEMENTED` in 9 scenarios
- falcon: `HTTP-REQUEST-TARGET-INVALID` in 12 scenarios
- falcon: `HTTP-TRANSFER-CODING-UNKNOWN` in 5 scenarios
- falcon: `HTTP-VERSION-MAJOR` in 3 scenarios
- falcon: `RACK-URL-SCHEME-LAST-HOP` in 6 scenarios
- pitchfork: `HTTP-LENGTH-REQUIRED` in 3 scenarios
- pitchfork: `HTTP-MALFORMED-CLOSE` in 5 scenarios
- pitchfork: `HTTP-METHOD-NOT-IMPLEMENTED` in 9 scenarios
- pitchfork: `HTTP-REQUEST-TARGET-INVALID` in 7 scenarios
- pitchfork: `HTTP-VERSION-MAJOR` in 3 scenarios
- pitchfork: `RACK-ENV-HTTP-CORRESPONDENCE` in 518 scenarios
- pitchfork: `RACK-URL-SCHEME-LAST-HOP` in 5 scenarios
