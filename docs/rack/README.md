# Rack 3 Specification

Rack Proof models the Rack 3.2 application-facing contract: what the server must place in the `env` hash, how it must invoke the application and consume its response tuple, and how optional capabilities like streaming and hijacking behave. Every requirement has a stable `RACK-*` identifier and an executable example.

| Page | Covers |
| --- | --- |
| [Environment](environment.md) | `REQUEST_METHOD`, `PATH_INFO`, `QUERY_STRING`, `HTTP_*`, `rack.*`, encodings, `rack.input` |
| [Responses & body lifecycle](body.md) | App invocation, response delivery, `each`/`call`/`close`, streaming, `rack.response_finished` |
| [Hijacking & upgrades](hijacking.md) | Full hijack, partial hijack, protocol upgrade |
