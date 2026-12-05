# Rack Proof Documentation

Every document in this directory is executable: the verbatim specification sentences and request/response examples are run against the Lean oracle and real servers via Varar (`test/varar_test.rb`), so the docs cannot drift from the implementation.

Upstream specifications (the pinned Rack 3.2.9 `SPEC.rdoc` and official RFC sections from `rfc-editor.org`) are checked in verbatim under `docs/rack/` and `docs/http/`, tracked by SHA-256 in [sources.json](sources.json), and wired directly via Varar steps (`test/varar/*.steps.rb`). Run `rake docs:drift` (or `rake docs:drift:upstream` to check against `rfc-editor.org`) to verify zero drift.

Every requirement carries a stable identifier (such as `HTTP-HOST-MISSING` or `RACK-ENV-SCRIPT-NAME`) used by the oracle and conformance reports.

| Area | What you'll find |
| --- | --- |
| [How it works](how-it-works.md) | Walkthrough of verdicts (`accept`, `reject`, `choice`, `incomplete`), server runs, and defect detection |
| [HTTP specification](http/README.md) | Verbatim HTTP/1.0 and HTTP/1.1 RFC sections wired to `HTTP-*` requirements |
| [Rack 3 specification](rack/README.md) | Verbatim Rack 3.2.9 `SPEC.md` and RFC 3875 sections wired to `RACK-*` requirements |
| [Security policy](security.md) | Provisional project security rules (`SEC-*`) where the RFCs are silent |
| [Proofs and grammar](proofs.md) | Machine-checked Lean theorems and ABNF byte classifiers |
