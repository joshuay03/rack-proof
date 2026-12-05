# Rack Proof

An executable Lean 4 specification of a HTTP/1.x-to-Rack 3 contract, with a Ruby harness for evaluating existing Rack application servers. 

See [docs/](docs/README.md) for the executable specification, including [HTTP scope & boundaries](docs/http/README.md#scope--boundaries) (plain-TCP HTTP/1.0 and HTTP/1.1 origin/Rack 3 servers; TLS, HTTP/2, HTTP/3, proxies, and RFC 9111 caching are intentionally out of scope).

Latest conformance results for Puma, Falcon, and Pitchfork are published on every push to `main`:
- Human-readable report: https://nateberkopec.github.io/rack-proof/
- Machine-readable JSON: https://nateberkopec.github.io/rack-proof/results.json

## Commands

Toolchains (Ruby and Lean 4) are pinned with `mise`.

```sh
bundle exec rake        # quick local checks: Lean build, proofs/axiom audit, fast tests
bundle exec rake ci     # full suite including Varar docs and server conformance tests
bundle exec rake -T     # all tasks
```

## Design Principles

- **Lean for formalization, Ruby for runtime.** Every normative requirement, permitted value, and citation lives in `formal/`. Ruby only orchestrates servers, observes behavior, and reports findings.
- **The RFCs drive the requirements, not existing servers.** We don't bend the specification to fit Puma, Falcon, or Pitchfork. When a server fails, verify the specification against the RFC or Rack text; if the specification is right, leave the failure. 
- **Allow every standards-compliant alternative.** Where RFCs or Rack permit multiple outcomes, we emit a `choice` verdict listing all permitted behaviors. Where standards are silent on a dangerous case, we add a provisional `SEC-*` requirement in [docs/security.md](docs/security.md) rather than attributing project policy to an RFC.
