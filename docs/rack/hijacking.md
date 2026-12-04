# Rack Hijacking and Protocol Upgrades

Rules for optional Rack socket takeover capabilities: full hijacking via `rack.hijack`, partial hijacking via a callable response body, and protocol switching via `rack.protocol`.

## RACK-FULL-HIJACK

*MUST · Rack SPEC §Full Hijack*

> If rack.hijack is present in env, it must respond to call and return an IO object which can be used to read and write to the underlying connection using HTTP/1 semantics and formatting.

## RACK-PARTIAL-HIJACK

*MUST · Rack SPEC §Partial Hijack*

> Servers must ignore the body part of the response tuple when the rack.hijack response header is present.

## RACK-RESPONSE-PROTOCOL-UPGRADE

*SHOULD · Rack SPEC §The rack.protocol Header*

> Setting this value informs the server that it should perform a connection upgrade.
