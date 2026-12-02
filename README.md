# Rack Proof

<img width="200" height="200" alt="under-construction90s-90s" src="https://github.com/user-attachments/assets/6e6bd1df-1cfe-487a-ad05-c1625af91d12" />

## WARNING: THIS REPO IS AN ACTIVE SLOP ZONE!!!

This repository is actively being slopped up by Claude and friends. It will be ready for actual usage Soon™

### ON WITH THE CLAUDESLOP

An executable formal specification and architecture-independent conformance framework for Ruby web servers.

Rack Proof defines the correct observable relationship between HTTP clients and Rack applications. It derives conformance checks from a mathematically precise specification, verifies properties of that specification, and provides a foundation for implementation-level proofs of correctness.

Servers participate without modification, regardless of their language, parser, concurrency model, or process architecture.

Our long-term objective is to make correctness a mechanically verifiable property of Ruby web servers rather than a matter of convention, implementation history, or reviewer confidence.

**Status:** The first vertical slice is implemented: milestones M0 and M1, most of M2, and the multi-server part of M3 (see [Implementation plan](#implementation-plan)). The specification covers HTTP/1.0 and HTTP/1.1 connections: every request a connection carries, pipelined or sequential; request heads, every request-target form, bodies framed by Content-Length or chunked coding with trailers; incomplete input; persistence and closing; `Expect: 100-continue`; every response as the server writes it (grammar, `Date`, framing, hop-by-hop fields, the statuses that need a field); the Rack bodies, streaming, hijacking, early hints and callbacks; and how responses must be framed for what the application returns (HEAD, 204, 304, HTTP/1.0, a list of responses on one connection). Where the RFCs let a server choose, the oracle lists the alternatives. Two audits keep it complete: every normative statement of every pinned text has a disposition in [docs/inventory/](docs/inventory/), and every test of [Http11Probe](https://github.com/http-arena/Http11Probe) has an equivalent scenario in [docs/http11probe.md](docs/http11probe.md). TLS, HTTP/2 and HTTP/3 are not modeled. V1's success criterion, adoption into Puma CI, has not been met. The security policy rules are provisional and await review by the specification authority.

## Using Rack Proof

Ruby is pinned in `mise.toml` and Lean in `formal/lean-toolchain`. With [mise](https://mise.jdx.dev) and [elan](https://github.com/leanprover/elan) installed:

```sh
bundle install
rake                                    # quick checks: proofs, axiom audit, tests that start no server (seconds)
rake ci                                 # everything CI runs, side by side (about a minute)
bundle exec exe/rack-proof run --server puma
bundle exec exe/rack-proof run --server puma --baseline baselines/puma.json
bundle exec exe/rack-proof judge --input 'GET /hello?name=world HTTP/1.1\r\nHost: example.com\r\n\r\n'
bundle exec exe/rack-proof requirements
```

`rack-proof run` starts the server itself, sends hand-authored and generated requests, and exits 0 only if there is no failure outside the baseline. A failure is reported with the requirement it violates and its citation, the permitted and observed behavior, a minimized input and a command that reproduces it. `--seed` makes generated scenarios reproducible.

- [docs/first-request.md](docs/first-request.md) follows one request through the oracle and a server.
- [docs/rejections.md](docs/rejections.md) shows the `reject`, `incomplete` and `unsupported` verdicts.
- [docs/alternatives.md](docs/alternatives.md) shows `choice`: what happens where the standards permit several behaviors, and request bodies.
- [docs/detecting-defects.md](docs/detecting-defects.md) shows deliberately broken servers being caught.
- [docs/requirements/](docs/requirements/) has one section per requirement: [HTTP](docs/requirements/http.md), [Rack](docs/requirements/rack.md) and [security policy](docs/requirements/security.md). Each quotes its source verbatim, or states project policy in plain words, and is wired to the Lean registry, the Lean declarations that formalize it, and an input for which the oracle cites it.
- [docs/inventory/](docs/inventory/) is the first audit: every sentence of every pinned text that states a requirement, quoted word for word, with what Rack Proof does with it (enforced by a named requirement, binding another party, not a requirement, outside the charter, or not observable from outside the server, each with its reason).
- [docs/http11probe.md](docs/http11probe.md) is the second audit: every Http11Probe test, the Rack Proof scenario that covers it, and why the two judge differently where they do.
- [docs/theorems.md](docs/theorems.md) explains each machine-checked theorem in plain words.
- [docs/security-policy.md](docs/security-policy.md) is the provisional security policy.
- Current results for Puma, Falcon and Pitchfork are published as `RESULTS.md` in the `results` artifact of each run of the [Baselines and results workflow](https://github.com/nateberkopec/rack-proof/actions/workflows/baselines.yml) on main; `rake baseline results` writes the same file locally.
- [AGENTS.md](AGENTS.md) has the commands, rules and layout for contributors.

The pages under `docs/` are executable: Varar runs their examples as tests. A quotation fails unless it is the one the Lean registry holds and it occurs word for word in the cited section of the pinned text in `sources/`. A separate test fails if any requirement or headline theorem lacks its section.

### What is proven

The Lean specification defines which octet strings are wire forms of a request head (`Encodes`) and an executable parser (`parseHead`). These statements are machine-checked, with no `sorry` and no axioms beyond Lean's three standard ones (`formal/Audit.lean` enforces this):

| Theorem | Statement |
| --- | --- |
| `parseHead_sound` | Whatever the oracle accepts starts with a wire form of the reported head, and the reported length is that wire form's length. |
| `parseHead_complete` | Every wire form of a head is accepted as exactly that head, consuming exactly its own octets, whatever follows it. |
| `encodes_unique` | A byte stream starts with at most one request head and has one boundary: interpretation is deterministic, and no octet of the following request is consumed. |
| `parseHead_stable`, `judge_head_stable` | A syntactic verdict on the head other than "incomplete" is never changed by later input. (The oracle's outcome as a whole can still change while a body is arriving.) |
| `receive_eq_parseHead`, `judgeChunks_eq_judge` | The verdict does not depend on how the input is fragmented. |
| `judge_prefix_incomplete` | No verdict is given on a proper prefix of a request head. |
| `judge_accept_sound` | Every plain "accept" verdict of the complete oracle is about a genuine request head and its exact extent. |

These are theorems about the specification and its oracle. They say nothing about any server. They cover the strict syntactic layer only. Everything built on it in `RackProof.Rack.Interpret` and `RackProof.HTTP.Body` is an executable definition tied to cited requirements, with no independent relational specification and no proofs: the step from a head to Rack expectations and rejections, the lenient parser behind the `choice` verdicts, request-target interpretation, and body framing including the chunked decoder. Whether the Lean definitions faithfully represent the RFCs and the Rack specification is a matter for maintainer review.

### What the suite found

With seed 20261202, over 1043 scenarios including pipelined and sequential requests on one connection, responses the application is told to give, and an equivalent of every Http11Probe test (see the `results` artifact of the [Baselines and results workflow](https://github.com/nateberkopec/rack-proof/actions/workflows/baselines.yml)):

- **Puma 8.1.4** accepts duplicate `Host` lines and invalid `Host` values (`user@host`, `host/path`) and rejects an empty one; puts the `Host` field rather than an absolute-form target's authority in `HTTP_HOST`; accepts chunk-size lines the chunked grammar forbids (trailing whitespace, a bare `;`, a bare LF) and rejects ones it allows (whitespace around `;` and `=`); answers 400 rather than 414 for a request-target beyond 8000 octets; sends `100 Continue` and, with early hints switched on, `103 Early Hints` to HTTP/1.0 clients, which RFC 9110 §15.2 forbids; and waits forever on a trailer ended by a bare LF. It also answers HTTP/1.0 requests with an `HTTP/1.0` status line, against a recommendation.
- **Pitchfork 0.19.0** sends the application's body in response to HEAD, which desynchronizes a persistent connection; answers `GET /` with no HTTP version as HTTP/0.9, with the body and no status line; with early hints switched on, sends `103 Early Hints` to HTTP/1.0 clients; hangs instead of answering 400 to conflicting `Content-Length` values and keeps such connections open; and fails the `Host`, absolute-form and `Transfer-Encoding` rules above and in the earlier list.
- **Falcon 0.57.0** leaves trailing whitespace on field values, including `Host`, which then fails `SERVER_NAME`; sets `SERVER_NAME` to something other than a String when an HTTP/1.0 request has no `Host`; sends `Content-Length: 0` in 204 responses, and in a 304 although the 200 to the same request had content, which RFC 9110 §8.6 forbids; adds `Vary` to a 200 but leaves it out of the 304 to the same request, which RFC 9110 §15.4.5 requires it to repeat; keeps the connection open after a request whose framing it must not trust; splits an IPv6 `Host` such as `[::1]:8080` at its first colon, giving `SERVER_NAME` `[`; copies an uppercase `HTTPS` scheme into `rack.url_scheme`; and fails several `Host`, `Transfer-Encoding` and security-policy rules.
- **Puma and Falcon** send no `Date` field, which RFC 9110 requires of an origin server in every 2xx, 3xx and 4xx response; Pitchfork omits it from the error responses it writes itself.
- **All three** add keys of their own without a period, `REQUEST_URI` and `REQUEST_PATH` (and Pitchfork `HTTP_VERSION`), although the Rack specification reserves keys without a period and requires a server's own keys to contain one. This fails nearly every delivered request, so it hides most other differences in the counts.
- **All three** deliver `GET *` with `PATH_INFO` set to `*`, which the Rack specification allows only for OPTIONS; Puma and Falcon also deliver request-targets with invalid percent-encoding or a scheme other than http and https, and Puma an authority-form target on a method other than CONNECT.
- **Puma and Falcon** both set an empty `SERVER_PORT` for `Host: example.com:`, which the Rack specification forbids (as does Rack::Lint).

Each server's failures are recorded in `baselines/` by CI on every push to main, and `rake servers` reports any failure a change adds beyond them. These findings have not been reported upstream, and each deserves a look at the cited text before it is.

## Motivation

Rack Proof grew out of reviewing changes to Puma's HTTP parser. Generated-parser equivalence checking is useful, but tying the specification to Ragel, C, Java, or a particular parser interface would limit its usefulness as implementations evolve.

Puma may eventually support alternative parsers or a separate frontend process that parses and buffers requests, then communicates with Ruby workers. The same external correctness contract should remain applicable across such changes, and across independent Rack servers.

Rack Proof is an ecosystem project, with Puma as its first consumer. It complements rather than replaces existing HTTP probes, Rack::Lint, application tests, and performance benchmarks such as Duel.

## Goals

All three are first-class goals:

1. **Executable formal specification:** Define the permitted observable behavior of HTTP-to-Rack servers, and use that definition to derive conformance expectations.
2. **Proofs of the specification:** Machine-check mathematical properties of the model and of the executable oracle.
3. **Implementation refinement:** Enable individual server implementations to prove correspondence to the shared specification, including implementations with different parsers and process architectures.

The third goal is outside V1. The first two are not deferred until after a conventional test suite has been built.

Passing black-box conformance tests provides evidence of correctness, not a mathematical proof that an arbitrary implementation is correct for every input. Exhaustive bounded exploration proves only what is within its stated bounds. Implementation-level proofs require additional correspondence arguments.

## Observable contract

The external interfaces are the network client and the Rack application. Parser states, threads, processes, IPC, and language choices are implementation details.

```text
HTTP client <--> server under test <--> Rack application
```

Model observable event traces, including client input, application invocation, request metadata and body, application responses, network output, and resource lifecycle events as appropriate to the modeled scope.

The specification defines a relation between input traces and permitted observable outcomes, rather than forcing a single exact result where the standards permit alternatives. A conforming implementation's observable traces must be permitted by the specification. Progress obligations must also be stated where appropriate so that an implementation that never responds cannot satisfy correctness vacuously.

Do not turn current Puma behavior into normative requirements merely because it exists. Preserve exact semantic guarantees such as request data and isolation, while allowing differences in scheduling, chunk boundaries, and ordering wherever permitted. Features such as socket hijacking require explicit capability contracts.

Keep the model reusable across:

- Protocol-specific syntax and framing.
- HTTP-to-Rack request/response semantics.
- Server lifecycle and operational guarantees.

The eventual architecture should accommodate HTTP/2 and HTTP/3 without duplicating protocol-independent Rack semantics.

## Scope

The final vision is the entire HTTP-to-Rack lifecycle, including parsing, request bodies, message framing, persistent connections and pipelining, response serialization and body lifecycle, request isolation, concurrency, buffering, backpressure, cancellation, resource limits, and server failures/shutdown.

| Capability | Decision |
| --- | --- |
| HTTP/1.0 | V1 |
| HTTP/1.1 | V1 |
| HTTP/2 and HTTP/3 | Future; accommodate architecturally |
| Rack 3 | V1 |
| Rack 2 | Deferred |
| TLS | Deferred |
| Hijacking | Optional capability |
| Operational correctness | Eventual scope |
| Misbehaving Rack applications | Separate robustness tests, eventually |

The first vertical slice is request-head parsing and Rack environment correspondence. Implementation staging is delegated; the milestones below are the proposed plan, not a restriction on the final scope. The harness should test direct connections initially rather than requiring a reverse proxy.

## Normative sources and policy

- [RFC 1945](https://www.rfc-editor.org/rfc/rfc1945.html) — HTTP/1.0.
- [RFC 9110](https://www.rfc-editor.org/rfc/rfc9110.html) — HTTP semantics.
- [RFC 9112](https://www.rfc-editor.org/rfc/rfc9112.html) — HTTP/1.1 messaging.
- RFC 9931, RFC 3875, RFC 3986, RFC 6265, RFC 6455, RFC 6585, RFC 8297, RFC 5234, RFC 7405, RFC 2119 and RFC 8174 — the texts these build on; [sources/README.md](sources/README.md) says why each is pinned and why others are not.
- [Rack 3 specification](https://rack.github.io/rack/3.2/SPEC_rdoc.html) — application-facing contract.
- Rack Proof Security Policy — project-specific requirements where justified; to be written as requirements are identified.

Pin authoritative document versions rather than silently tracking moving specifications. Give each normative requirement a stable identifier, a citation, and an executable definition. The pinned texts are in `sources/`, with the Rack specification shipped with rack 3.2.9; [docs/inventory/](docs/inventory/) accounts for every normative statement in them.

Allow every standards-compliant outcome when the standards permit alternatives. Where standards are silent, Rack Proof may introduce explicitly documented requirements, particularly for security. Do not silently treat project-specific policy as an RFC or Rack requirement.

Report three distinct categories of conformance: HTTP, Rack, and project security requirements. Security requirements are mandatory for an overall passing result; distinguish failures of those requirements from failures of HTTP or Rack conformance. Distinguish required, recommended, permitted, and unspecified behavior. Recommendations are not mandatory conformance failures.

Maintainer review is necessary to establish that the formal requirements accurately represent the standards and project policies. Mathematical verification does not itself resolve ambiguity in normative text.

## Architecture

Lean is the single source of truth for normative behavioral decisions. The executable oracle is derived from the Lean specification, rather than maintaining a separate normative Ruby parser that could drift.

```text
Normative requirements
        |
        v
Lean formal specification ---> Machine-checked theorems
        |
        v
Executable oracle <------> Ruby harness <------> unmodified server
                                  |
                                  v
                         Observations and reports
```

- **Lean:** Formal relations, executable oracle, and machine-checked properties.
- **Ruby:** Scenario generation, process orchestration, observation, shrinking and reporting, wherever practical.
- **[Varar](https://github.com/varar-dev/varar):** Executable Markdown documentation and acceptance tests for Rack Proof. Use Varar to verify documented examples and end-to-end behavior through the Ruby harness and Lean oracle; Lean remains the source of normative conformance decisions.
- **Adapters:** Start and configure servers; never decide correctness.
- **Oracle boundary:** A versioned JSON protocol with lossless encoding of binary values, not an assumption that all wire bytes are UTF-8.
- **Dependencies:** Formal toolchain dependencies are acceptable; prefer no native extensions in Rack Proof. Docker is acceptable.

Start with a small explicitly supported domain. Unsupported cases must be reported as unsupported, never counted as passing.

The intended verification chain connects the normative requirements to the formal model, the model to the executable oracle, and (eventually) the implementation to the model. Implementation-specific techniques such as generated-parser translation validation, source-level refinement, or proofs of internal IPC contracts can supplement the shared specification without binding it to one implementation.

## Formal verification requirements

Begin proving substantive properties immediately, rather than using Lean only as a programming language.

The V1 proof objectives, within the modeled domain, are:

- Deterministic interpretation where the standards require it, while permitting explicitly allowed alternatives.
- Correct attribution of consumed bytes to request components.
- Independence from input fragmentation.
- Preservation of request boundaries and no unintended consumption of bytes belonging to another request.
- Soundness and completeness of the executable conformance oracle relative to the formal relation.

Proof-checking CI must reject incomplete proofs, unauthorized axioms, and uses of `sorry`. Audit theorem axiom dependencies. Pin the Lean and Ruby toolchains (Lean v4.36.0 in `formal/lean-toolchain`, Ruby 4.0.10 in `mise.toml`).

For future implementation refinement, prove that implementations produce observable behavior allowed by the shared contract. A model proof or a passing conformance run alone does not establish that correspondence.

## Conformance harness

- Servers require no modifications to participate.
- The harness launches and manages the server; attaching to an already-running server is not required.
- Supply a controlled, instrumented Rack application. Prefer reporting its observations in the HTTP response itself. An independent application-side channel is acceptable if needed, provided the server requires no modification.
- Generate requests and scenarios from the specification, supplemented by hand-authored regression scenarios.
- Exercise malformed and valid traffic, varied client write boundaries, and other conditions as the supported scope expands. Client write boundaries alone do not guarantee the server's internal read boundaries.
- Use reproducible seeds. Produce minimized counterexamples, expected/permitted behavior, observed behavior, normative citations, and exact reproduction commands.
- Support conformance baselines so existing failures can be recorded and new failures prevented.
- Use Varar for executable acceptance documentation, so documented examples are checked in CI rather than drifting from the implementation.
- Use mutation testing from the beginning: deliberately incorrect toy server behavior must be detected by the suite.
- Preserve discovered defects as shared ecosystem regression scenarios.

Use [Http11Probe](https://github.com/http-arena/Http11Probe) as a reference for scenarios and conformance baselines, but do not reuse any of its code.

Initially target Puma, Falcon, and Pitchfork, covering threaded/native-parser, fiber-based asynchronous, and prefork process architectures. Other servers should be able to participate via adapters without changes to the specification or server implementation.

Publish comparative conformance results for Rack servers, distinguishing normative failures, security requirements, and unsupported capabilities. Certification levels are deferred. CI runtime targets are not fixed yet.

## Implementation plan

The implementation sequence below is the proposed starting plan. The maintainer has delegated staging decisions.

| Milestone | Deliverable | State |
| --- | --- | --- |
| M0 — Foundation | Repository, charter, architecture, pinned toolchains, proof-checking CI. | Done. The CI workflow has not yet run on GitHub. |
| M1 — Vertical slice | Lean oracle, Ruby harness launching unmodified Puma, initial HTTP/1.0 and HTTP/1.1 request scenarios, substantive machine-checked theorems. | Done. |
| M2 — Request-head conformance | Request-line syntax, target forms, headers, Rack environment mapping, generated scenarios, mutation testing. | Done, except that the generator is written in Ruby rather than derived from the Lean grammar. All target forms are modeled, and inputs where the RFCs permit alternatives get a `choice` verdict listing them. |
| M3 — Multi-server support | Falcon and Pitchfork, reproducible minimized failures, baselines, published results. | Adapters, minimization and baselines exist; CI records the baselines and publishes the results on every push to main. |
| M4 — Puma CI adoption | Pin Rack Proof in Puma CI and prevent new conformance failures. | Not started. |
| M5 — Complete HTTP lifecycle | Body framing, streaming, responses, persistent connections, pipelining, operational invariants. | Started: complete bodies framed by Content-Length and chunked coding are modeled, without proofs. Incomplete and malformed bodies are reported as unsupported. The rest is not started. |
| M6 — Implementation refinement | Mathematical correspondence between specific server implementations and the shared specification. | Not started. |

**V1 success criterion:** adoption into Puma CI.

### First vertical slice

Given a raw request such as:

```http
GET /hello?name=world HTTP/1.1
Host: example.com
```

Derive permitted Rack observations from the Lean oracle and compare them to what a controlled Rack application sees under unmodified Puma. This includes method, path, query and protocol within the supported domain.

The initial implementation PR should establish:

- [x] Charter and architecture documented.
- [x] Pinned Lean and Ruby toolchains.
- [x] Lean executable oracle builds.
- [x] Ruby harness launches unmodified Puma.
- [x] HTTP/1.0 and HTTP/1.1 scenarios pass. (Against Puma, all but the duplicate-`Host` scenarios, which are a recorded finding.)
- [x] At least one substantive machine-checked theorem.
- [x] Deliberately incorrect server behavior is detected.
- [x] Varar acceptance documentation executes successfully.
- [ ] CI checks tests, including Varar acceptance tests, and proof dependencies. (The workflow is written and its commands pass locally; it has not run on GitHub.)

The full V1 proof objectives remain as stated above.

### Repository layout

```text
rack-proof/
  README.md              charter (this file)
  AGENTS.md              commands, rules and layout for contributors
  formal/                Lean: specification, proofs, oracle executable, axiom audit
  lib/rack_proof/        Ruby: harness, generator, shrinker, baselines, report, adapters
  exe/rack-proof         command-line interface
  scenarios/             hand-authored scenarios
  baselines/             known failures per server, recorded by CI on main
  docs/                  executable acceptance documentation; security policy
  docs/requirements/     every requirement, quoted from its source and wired to Lean
  docs/inventory/        audit 1: every normative statement of every pinned text, with its disposition
  docs/http11probe.md    audit 2: every Http11Probe test and the scenario that covers it
  audits/                the pinned Http11Probe test list
  sources/               pinned RFC and Rack specification texts
  test/                  Minitest suites and Varar step definitions
  script/check-proofs    proof-checking gate
  .github/workflows/     CI
```

## Governance

Rack Proof is an independent public project at [nateberkopec/rack-proof](https://github.com/nateberkopec/rack-proof). Nate Berkopec is the specification authority.

The project will publish results across Rack servers. Versioned certification levels may be considered later. No license, fixed CI budget, or certification scheme has been chosen. The security policy rules in `docs/security-policy.md` are provisional.
