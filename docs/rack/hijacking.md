# Rack Hijacking and Protocol Upgrades

Rules for optional Rack socket takeover capabilities: full hijacking via `rack.hijack`, partial hijacking via a callable response body, and protocol switching via `rack.protocol`.

| Requirement | Level | Summary |
| --- | --- | --- |
| [`RACK-FULL-HIJACK`](#rack-full-hijack) | MUST | When the environment offers rack.hijack and the application calls it, the call returns an IO on the client's connecti... |
| [`RACK-PARTIAL-HIJACK`](#rack-partial-hijack) | MUST | When the environment offers hijacking and the application returns a rack.hijack response header with a body, the serv... |
| [`RACK-RESPONSE-PROTOCOL-UPGRADE`](#rack-response-protocol-upgrade) | SHOULD | When the environment offers a protocol in rack.protocol and the application returns a rack.protocol header naming it,... |

## RACK-FULL-HIJACK

*MUST · Rack SPEC §Full Hijack*

> If rack.hijack is present in env, it must respond to call and return an IO object which can be used to read and write to the underlying connection using HTTP/1 semantics and formatting.

When the environment offers rack.hijack and the application calls it, the call returns an IO on the client's connection: the octets the application writes to it are exactly what the client receives, and the server writes nothing of its own on that connection afterwards.

Hijacking is optional: a server that does not offer rack.hijack serves the application's fallback response, and the oracle lists both.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The application returns a "hijack_full" body.

The oracle cites "RACK-FULL-HIJACK".

## RACK-PARTIAL-HIJACK

*MUST · Rack SPEC §Partial Hijack*

> Servers must ignore the body part of the response tuple when the rack.hijack response header is present.

When the environment offers hijacking and the application returns a rack.hijack response header with a body, the server sends the status and headers, then hands the connection to the callable and ignores the body: the client receives what the callable writes, not the body.

Hijacking is optional: a server that does not offer it serves the application's fallback response, and the oracle lists both.

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The application returns a "hijack_partial" body.

The oracle cites "RACK-PARTIAL-HIJACK".

## RACK-RESPONSE-PROTOCOL-UPGRADE

*SHOULD · Rack SPEC §The rack.protocol Header*

> Setting this value informs the server that it should perform a connection upgrade.

When the environment offers a protocol in rack.protocol and the application returns a rack.protocol header naming it, the server switches: it answers 101 (Switching Protocols) with an Upgrade field naming the protocol. Answering with the application's own status instead goes against the recommendation.

A server that does not offer the protocol in rack.protocol is not asked to switch.

A client sends these octets:

```text
GET /chat HTTP/1.1\r\nHost: example.com\r\nConnection: upgrade\r\nUpgrade: websocket\r\n\r\n
```

The application asks to switch to "websocket".

The oracle cites "RACK-RESPONSE-PROTOCOL-UPGRADE".
