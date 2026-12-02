# Rack Proof Security Policy

**Status: provisional.** These rules were written with the first
implementation so that the three-category reporting had something real in its
third category. They have not been reviewed by the specification authority and
should be read as proposals. §5 was added when the specification was
widened to cover field names with underscores.

The HTTP RFCs leave some dangerous inputs to the recipient's discretion. Where
they do, Rack Proof may add a requirement of its own. Such a requirement

- has an identifier starting with `SEC-`,
- cites this document, and names the RFC section it sits next to with "cf.",
- is reported in the "Security policy" category, apart from HTTP and Rack
  conformance, and
- never overrides an RFC. If an RFC explicitly permits a behavior, the oracle
  reports the input as unsupported instead of requiring a rejection.

A server passes overall only if it also meets these requirements.

## §1 Request line syntax — `SEC-REQUEST-LINE-SYNTAX`

A message whose first line is not `method SP request-target SP HTTP-version`
must not be delivered to the application.

RFC 9112 §3 says a recipient *should* answer an invalid request line with 400
and *may* instead parse on whitespace-delimited word boundaries. The policy
therefore applies only to lines that are not request lines even under that
lenient parsing: fewer or more than three words, a method that is not a token,
or a version that is not `HTTP/DIGIT.DIGIT`. For a line that differs from the
grammar only in its whitespace the oracle permits a choice between rejecting
and parsing leniently.

This rule makes an HTTP/0.9-style request line (`GET /`) a failure. Pitchfork
0.19.0 accepts it.

## §2 Control octets in the request-target — `SEC-TARGET-CONTROL-OCTET`

A request whose request-target contains an octet in 0x00–0x1F or 0x7F must not
be delivered to the application.

No URI grammar admits these octets, and they are a recurring ingredient of
path-confusion and log-injection attacks. RFC 9112 §3.2 only recommends
rejecting an invalid request-target.

## §3 Field line syntax — `SEC-FIELD-LINE-SYNTAX`

A request containing a line in the field section that has no colon, or whose
field name is empty or not a token, must not be delivered to the application.

RFC 9112 §5 defines the grammar but states no rule for a line that does not
match it. Skipping such a line silently lets two parsers disagree about which
fields a request has. Line folding and control octets in field values are not
covered by this rule: the RFCs give recipients a choice there, and the oracle
lists the alternatives they permit.

## §4 Incomplete heads — `SEC-INCOMPLETE-HEAD`

The application must not be invoked before the complete request head,
including its terminating empty line, has been received.

## §5 Underscores in field names — `SEC-FIELD-NAME-UNDERSCORE`

A field whose name contains an underscore must not share an environment key
with another field.

The Rack environment maps both `X-Auth-User` and `X_Auth_User` to
`HTTP_X_AUTH_USER`, so a client can use the underscore spelling to overwrite
or extend a field that a proxy in front of the server set or stripped. No RFC
or Rack text addresses this. Under this rule a server may reject the request,
may drop the underscore field, or, only when its key collides with no other
field and is not `CONTENT_LENGTH`, `CONTENT_TYPE`, `HTTP_HOST` or
`HTTP_TRANSFER_ENCODING`, may deliver it.

## §6 Size limits — `SEC-SIZE-LIMITS`

RFC 9110 §5.4 lets a server refuse fields "larger than it wishes to process",
and RFC 9112 §3 lets it refuse a request-target "longer than any URI it wishes
to parse"; neither says how small that may be. Read literally, a server that
refuses every request as too large would conform. Rack Proof therefore fixes
the sizes every server must process:

| Element | Limit |
| --- | --- |
| request line | 8000 octets (the minimum RFC 9112 §3 recommends) |
| field name | 256 octets |
| field line | 8000 octets |
| field lines | 100, totalling 16000 octets |
| chunk extensions | 4096 octets per body |

A request within every limit must be processed like any other, with one
exception: a request line longer than 1024 octets may be refused with an error
status, which RFC 9112 §3 recommends against and Rack Proof reports as a
recommendation not followed (`HTTP-REQUEST-LINE-8000`), not as a failure.
Beyond a limit the oracle also permits refusing it: with 414 for a long request-target (RFC
9112 §3), with a 4xx status for large fields (RFC 9110 §5.4), and with a 4xx
status for long chunk extensions (RFC 9112 §7.1.1). The limits are
deliberately modest, so that they describe what any server ought to handle
rather than any one server's configuration.

## Not decided

- Octets above 0x7F and other characters outside the URI grammar in the
  request-target. RFC 9112 §3.2 recommends rejecting an invalid
  request-target; the oracle reports a server that does not as not following
  a recommendation, which does not fail it.
