# Working on Rack Proof

Read `README.md` first. It is the charter and it decides disagreements.

## Commands

```sh
rake            # everything CI runs: proofs, axiom audit, all tests
rake oracle     # build the Lean specification, proofs and oracle
rake proofs     # script/check-proofs: escape hatches, warnings, axiom audit
rake test       # unit, mutation, acceptance (Varar) and server tests
rake baseline   # re-record baselines/*.json from the servers' current behavior
rake results    # regenerate RESULTS.md

bundle exec exe/rack-proof run --server puma     # see `rack-proof --help`
bundle exec exe/rack-proof judge --input 'GET / HTTP/1.1\r\nHost: a\r\n\r\n'
```

Toolchains are pinned in `mise.toml` (Ruby) and `formal/lean-toolchain`
(Lean). `lake` and `lean` come from elan; Ruby from mise.

## Rules

- **Lean decides, Ruby asks.** Every expectation a server is held to comes
  from `formal/`. Do not write a conformance rule, a permitted value or a
  citation in Ruby. If the harness needs to know something, add it to the
  oracle's output in `formal/Main.lean`.
- **No escape hatches in the specification.** No `sorry`, `axiom`,
  `native_decide`, `unsafe` or `implemented_by` under `formal/RackProof`.
  `rake proofs` fails on them and on any build warning.
- **A theorem is a claim.** New headline theorems go in the list in
  `formal/Audit.lean` so they cannot be dropped unnoticed. Do not weaken a
  statement to get a proof through; say what could not be proved.
- **Unsupported is not passing.** When the RFCs permit several behaviors and
  the model does not cover them all, the oracle answers `unsupported`. Never
  turn that into `accept` or `reject` to raise a pass count.
- **Cite pinned text.** Each requirement in `formal/RackProof/Requirements.lean`
  has an identifier, a category, a level and a citation. Quote or closely
  follow the source. Project policy goes in the `security` category and in
  `docs/security-policy.md`, never under an RFC's name.
- **A server's behavior is not a requirement.** If Puma, Falcon or Pitchfork
  fails a scenario, check the specification against the source text first. If
  the specification is right, record the failure with `rake baseline`; do not
  bend the specification to fit.
- **The toy server is a test subject.** `lib/rack_proof/toy_server.rb` is
  judged by the oracle like any other server. A new requirement that can be
  violated needs a mutation there and a line in `test/conformance_test.rb`.
- **Documentation under `docs/` is executable.** Varar runs its examples. If
  you change behavior, change the page; if you intend a changed example, accept
  it with `VARAR_UPDATE=1 bundle exec rake test`.

## Layout

```text
formal/RackProof/Bytes.lean          octet classes
formal/RackProof/HTTP/Lines.lean     CRLF framing: wire (spec) and scan (parser)
formal/RackProof/HTTP/Head.lean      request line, field lines, Encodes, parseHead
formal/RackProof/Proofs/             soundness, completeness, boundaries, fragmentation
formal/RackProof/Requirements.lean   requirement registry with citations
formal/RackProof/Rack/Interpret.lean head -> reject / unsupported / Rack expectations
formal/Main.lean                     JSON protocol for the oracle executable
formal/Audit.lean                    axiom audit
lib/rack_proof/                      harness: oracle client, generator, client, checker,
                                     shrinker, baselines, report, adapters, toy server
scenarios/                           hand-authored scenarios (inputs only, verdict kind pinned)
baselines/                           known failures per server
docs/                                executable acceptance documentation and policy
test/                                Minitest suites and Varar step definitions
```
