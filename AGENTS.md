# Working on Rack Proof

Read `README.md` first. It is the charter and it decides disagreements.

## Commands

```sh
rake            # quick checks, about 10 s: proofs, axiom audit, the tests that start no server
rake ci         # everything CI runs, side by side: also the Varar docs and the mutation tests
rake oracle     # build the Lean specification, proofs and oracle
rake proofs     # script/check-proofs: escape hatches, warnings, axiom audit
rake test       # every test in one process (rake ci runs them faster)
rake servers    # Puma, Falcon and Pitchfork against baselines/*.json
rake baseline   # re-record baselines/*.json and tmp/reports/ (CI does this on main)
rake results    # write RESULTS.md from tmp/reports/ (CI publishes it as an artifact on main)
rake latest     # fail unless Puma, Falcon and Pitchfork are the latest releases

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
- **Unsupported is not passing.** Outside the modeled domain the oracle
  answers `unsupported`. Never turn that into `accept` or `reject` to raise a
  pass count.
- **Permitted alternatives are a `choice`.** When the RFCs permit several
  behaviors, the oracle lists each as an alternative under the requirement
  that grants the latitude. Do not pick one for the server. A requirement the
  source states with SHOULD or MAY is `should`-level and is reported as a
  recommendation, never as a failure.
- **Say what is proven.** Only the strict syntactic layer has theorems. The
  lenient parser, target handling and body framing do not; do not describe
  them as verified.
- **Quote pinned text.** Each requirement in `formal/RackProof/Requirements.lean`
  has an identifier, a category, a level, the passages it rests on quoted
  word for word with document and section, and a plain-words statement of
  what the oracle enforces. Quotations are checked against `sources/`; never
  paraphrase one. Project policy goes in the `security` category and in
  `docs/security-policy.md`, never under an RFC's name.
- **Every requirement and headline theorem has its section.** A new
  requirement needs a section in `docs/requirements/` showing each quotation,
  the statement, the Lean declarations that formalize it and an input for
  which the oracle cites it. A new headline theorem needs a plain-words
  paragraph in `docs/theorems.md`. `test/documentation_test.rb` fails
  otherwise.
- **A server's behavior is not a requirement.** If Puma, Falcon or Pitchfork
  fails a scenario, check the specification against the source text first. If
  the specification is right, leave the failure to be recorded: CI re-records
  `baselines/` and publishes the results on every push to main
  (`.github/workflows/baselines.yml`), so do not commit baselines or results
  by hand, and do not bend the specification to fit.
- **The toy server is a test subject.** `lib/rack_proof/toy_server.rb` is
  judged by the oracle like any other server. A new requirement that can be
  violated needs a mutation there and a line in `test/conformance_test.rb`.
- **Every normative statement has a disposition.** `docs/inventory/` lists
  each sentence of each pinned text that states a requirement, quoted word
  for word, and says what becomes of it: enforced by a requirement (which
  must quote it), binding another party, not a requirement, outside the
  charter, or not observable, each with its reason. A new pinned text needs
  its page; a requirement that quotes a statement must be listed against it.
  `test/audit_test.rb` fails otherwise.
- **Every Http11Probe test has a scenario.** Each test in
  `audits/http11probe-tests.json` has a scenario under
  `scenarios/http11probe/`, tagged with its id and judged by the oracle, and
  a section in `docs/http11probe.md`.
- **Documentation under `docs/` is executable.** Varar runs its examples. If
  you change behavior, change the page; if you intend a changed example, accept
  it with `VARAR_UPDATE=1 bundle exec rake test`.

## Layout

```text
formal/RackProof/Bytes.lean          octet classes
formal/RackProof/HTTP/Lines.lean     CRLF framing: wire (spec) and scan (parser)
formal/RackProof/HTTP/Head.lean      request line, field lines, Encodes, parseHead
formal/RackProof/HTTP/Body.lean      chunked decoding (no proofs)
formal/RackProof/Proofs/             soundness, completeness, boundaries, fragmentation
formal/RackProof/Requirements.lean   requirement registry with citations
formal/RackProof/Rack/Interpret.lean head and body -> reject / choice / Rack expectations;
                                     lenient parser (no proofs)
formal/RackProof/Rack/Connection.lean every request on a connection; what each response must be
formal/RackProof/Rack/Response.lean  every response as written: grammar, Date, framing, fields
formal/Main.lean                     JSON protocol for the oracle executable
formal/Audit.lean                    axiom audit
formal/Declarations.lean             lists declarations, for the documentation tests
sources/                             pinned RFC and Rack specification texts
lib/rack_proof/                      harness: oracle client, generator, client, checker,
                                     shrinker, baselines, report, adapters, toy server
scenarios/                           hand-authored scenarios (inputs only, verdict kind pinned)
baselines/                           known failures per server, recorded by CI on main
docs/                                executable acceptance documentation and policy
docs/requirements/                   every requirement: quotation, statement, Lean, example
docs/theorems.md                     every headline theorem in plain words
docs/inventory/                      audit 1: every normative statement and its disposition
docs/http11probe.md                  audit 2: every Http11Probe test and its scenario
audits/http11probe-tests.json        the pinned Http11Probe test list
scenarios/http11probe/               one scenario per Http11Probe test
test/                                Minitest suites and Varar step definitions
```
