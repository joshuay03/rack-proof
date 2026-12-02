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
| puma | 8.1.4 | 724 | 712 | 10 | 2 | **fail** (10) | pass | pass |
| falcon | 0.57.0 | 724 | 361 | 361 | 2 | **fail** (18) | **fail** (339) | **fail** (11) |
| pitchfork | 0.19.0 | 724 | 650 | 72 | 2 | **fail** (69) | pass | **fail** (3) |

Generated scenarios use seed 20261202. Baselines are not applied here: every failure is counted.

## Requirements violated

| Requirement | Category | puma | falcon | pitchfork |
| --- | --- | ---: | ---: | ---: |
| `HTTP-CONTENT-LENGTH-INVALID` | HTTP | 0 | 0 | 17 |
| `HTTP-CONTENT-LENGTH-REPEATED` | HTTP | 0 | 0 | 4 |
| `HTTP-HOST-DUPLICATE` | HTTP | 10 | 0 | 10 |
| `HTTP-HOST-MISSING` | HTTP | 0 | 6 | 8 |
| `HTTP-LINE-TERMINATOR` | HTTP | 0 | 0 | 2 |
| `HTTP-TARGET-ABSOLUTE-FORM` | HTTP | 0 | 2 | 10 |
| `HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH` | HTTP | 0 | 0 | 11 |
| `HTTP-TRANSFER-ENCODING-IN-1.0` | HTTP | 0 | 2 | 2 |
| `HTTP-TRANSFER-ENCODING-NOT-CHUNKED` | HTTP | 0 | 8 | 5 |
| `RACK-APP-INVOKED-ONCE` | Rack | 0 | 30 | 0 |
| `RACK-ENV-CONTENT-FIELDS` | Rack | 0 | 30 | 0 |
| `RACK-ENV-HTTP-FIELDS` | Rack | 0 | 304 | 0 |
| `RACK-ENV-NO-HTTP-CONTENT` | Rack | 0 | 1 | 0 |
| `RACK-INPUT-BODY` | Rack | 0 | 23 | 0 |
| `RACK-RESPONSE-DELIVERED` | Rack | 0 | 26 | 0 |
| `SEC-FIELD-NAME-UNDERSCORE` | Security policy | 0 | 6 | 0 |
| `SEC-REQUEST-LINE-SYNTAX` | Security policy | 0 | 0 | 3 |
| `SEC-TARGET-CONTROL-OCTET` | Security policy | 0 | 5 | 0 |

Numbers are failing scenarios. Each requirement's text and citation is printed by `rack-proof requirements`.

## Recommendations not followed

These are "should"-level requirements. They do not affect a server's result.

- puma: `HTTP-REQUEST-TARGET-INVALID` in 17 scenarios
- puma: `HTTP-TRANSFER-CODING-UNKNOWN` in 6 scenarios
- puma: `HTTP-VERSION-MAJOR` in 3 scenarios
- falcon: `HTTP-EXPECT-UNKNOWN` in 3 scenarios
- falcon: `HTTP-REQUEST-TARGET-INVALID` in 14 scenarios
- falcon: `HTTP-TRANSFER-CODING-UNKNOWN` in 6 scenarios
- falcon: `HTTP-VERSION-MAJOR` in 3 scenarios
- falcon: `HTTP-VERSION-MINOR` in 1 scenarios
- falcon: `RACK-ENV-HTTP-CORRESPONDENCE` in 5 scenarios
- pitchfork: `HTTP-REQUEST-TARGET-INVALID` in 8 scenarios
- pitchfork: `HTTP-TRANSFER-CODING-UNKNOWN` in 6 scenarios
- pitchfork: `HTTP-VERSION-MAJOR` in 3 scenarios
- pitchfork: `RACK-ENV-HTTP-CORRESPONDENCE` in 472 scenarios
