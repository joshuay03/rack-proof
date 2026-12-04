# Working on Rack Proof

Read `README.md` first. It is the charter. Toolchains are managed by mise.

```sh
rake            # quick checks; do what any failure tells you
rake ci         # everything CI runs
rake -T         # the rest
bundle exec exe/rack-proof judge --input 'GET / HTTP/1.1\r\nHost: a\r\n\r\n'
```

Two rules no check can enforce:

- **Lean decides, Ruby asks.** Every requirement, permitted value and
  citation comes from `formal/`. If the harness needs to know something, add
  it to the oracle's output in `formal/Main.lean`.
- **A server's behavior is not a requirement.** When a server fails, check
  the specification against the source text. If the specification is right,
  leave the failure: CI records `baselines/` on main. Never commit baselines
  or results by hand, and never bend the specification to fit.
