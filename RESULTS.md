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
| puma | 8.1.4 | 476 | 338 | 12 | 126 | **fail** (12) | pass | pass |
| falcon | 0.57.0 | 476 | 140 | 210 | 126 | **fail** (10) | **fail** (191) | **fail** (9) |
| pitchfork | 0.19.0 | 476 | 320 | 30 | 126 | **fail** (27) | pass | **fail** (3) |

Generated scenarios use seed 20261202. Baselines are not applied here: every failure is counted.

## Requirements violated

| Requirement | Category | puma | falcon | pitchfork |
| --- | --- | ---: | ---: | ---: |
| `HTTP-CONTENT-LENGTH-INVALID` | HTTP | 0 | 0 | 5 |
| `HTTP-HOST-DUPLICATE` | HTTP | 12 | 0 | 12 |
| `HTTP-HOST-MISSING` | HTTP | 0 | 10 | 10 |
| `RACK-ENV-CONTENT-FIELDS` | Rack | 0 | 13 | 0 |
| `RACK-ENV-HTTP-FIELDS` | Rack | 0 | 191 | 0 |
| `SEC-REQUEST-LINE-SYNTAX` | Security policy | 0 | 0 | 3 |
| `SEC-TARGET-CONTROL-OCTET` | Security policy | 0 | 9 | 0 |

Numbers are failing scenarios. Each requirement's text and citation is printed by `rack-proof requirements`.

## Recommendations not followed

These are "should"-level requirements. They do not affect a server's result.

- pitchfork: `RACK-ENV-HTTP-CORRESPONDENCE` in 239 scenarios
