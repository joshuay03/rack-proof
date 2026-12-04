# Rack Proof

An executable Lean 4 specification of the HTTP/1.x-to-Rack 3 contract, and a Ruby harness that tests unmodified web servers against it. See [docs/](docs/README.md) for the executable specification.

## Commands

Toolchains (Ruby and Lean 4) are pinned in `mise.toml`.

```sh
bundle exec rake        # quick local checks: Lean build, proofs/axiom audit, fast tests
bundle exec rake ci     # full suite including Varar docs and server conformance tests
bundle exec rake -T     # all tasks
```

## Design Principles

- **Lean decides, Ruby asks.** Every normative requirement, permitted value, and citation lives in `formal/`. Ruby only orchestrates servers, observes behavior, and reports findings.
- **A server's behavior is not a requirement.** Never bend the specification to fit Puma, Falcon, or Pitchfork. When a server fails, verify the specification against the RFC or Rack text; if the specification is right, leave the failure. CI records `baselines/` on `main` — never edit baselines by hand.
- **Allow every standards-compliant alternative.** Where RFCs or Rack permit multiple outcomes, emit a `choice` verdict listing all permitted behaviors. Where standards are silent on a dangerous case, add a provisional `SEC-*` requirement in [docs/security.md](docs/security.md) rather than attributing project policy to an RFC.
- **V1 scope.** HTTP/1.0, HTTP/1.1, and Rack 3.2 (HTTP/2, HTTP/3, Rack 2, and TLS are deferred; hijacking is optional; implementation-level refinement proofs are outside V1).
