# Rack Proof Documentation

Every document in this directory is executable: the request/response examples are run against the Lean oracle and real servers via Varar (`test/varar_test.rb`), so the docs cannot drift from the specification.

Every requirement carries a stable identifier (such as `HTTP-HOST-MISSING` or `RACK-ENV-SCRIPT-NAME`) used by the oracle, conformance reports, and baselines.

| Area | What you'll find |
| --- | --- |
| [How it works](how-it-works.md) | Walkthrough of verdicts (`accept`, `reject`, `choice`, `incomplete`), server runs, and defect detection |
| [HTTP specification](http/README.md) | HTTP/1.0 and HTTP/1.1 rules: request lines, headers, framing, connections, and responses |
| [Rack 3 specification](rack/README.md) | Rack 3 contract: environment variables, response bodies, streaming, and hijacking |
| [Security policy](security.md) | Provisional project security rules (`SEC-*`) where the RFCs are silent |
| [Proofs and grammar](proofs.md) | Machine-checked Lean theorems and ABNF byte classifiers |
