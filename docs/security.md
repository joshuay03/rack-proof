# Rack Proof Security Policy

**Status: provisional.** Where the HTTP RFCs leave dangerous inputs to a server's discretion, Rack Proof defines project-specific security requirements (`SEC-*`). They are reported separately from HTTP and Rack conformance, never override an explicit RFC permission, and are mandatory for an overall pass.

## SEC-REQUEST-LINE-SYNTAX

A message whose first line is not a request line, even under the lenient whitespace parsing RFC 9112 permits, must not be delivered to the application.

## SEC-TARGET-CONTROL-OCTET

A request whose request-target contains a control octet (0x00-0x1F or 0x7F) must not be delivered to the application.

## SEC-FIELD-LINE-SYNTAX

A request containing a line in the field section that has no colon, or whose field name is empty or not a token, must not be delivered to the application.

## SEC-INCOMPLETE-HEAD

The application must not be invoked before the complete request head, including its terminating empty line, has been received.

## SEC-FIELD-NAME-UNDERSCORE

A field whose name contains an underscore must not share an environment key with another field. A server rejects the request, drops the field, or, when its key collides with no other field, delivers it.

## SEC-SIZE-LIMITS

Requests within these limits are processed, not refused for their size: a request line of at most 8000 octets, field names of at most 256 octets, field lines of at most 8000 octets, at most 100 field lines totalling at most 16000 octets, and chunk extensions totalling at most 4096 octets per body. Beyond a limit a server may refuse the request with an error status. A request line longer than 1024 octets may also be refused, against the recommendation HTTP-REQUEST-LINE-8000 states.
