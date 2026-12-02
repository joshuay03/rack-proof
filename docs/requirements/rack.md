# Rack requirements

Requirements taken from the Rack specification shipped with rack 3.2.9, and from the CGI and HTTP RFCs where the Rack specification relies on them.

Every example on this page is run as a test. A quotation fails the test unless it is the one the Lean
registry holds and it occurs word for word in the cited section of the pinned text in `sources/`.

## RACK-ENV-REQUEST-METHOD

Requirement "RACK-ENV-REQUEST-METHOD".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "REQUEST_METHOD" says:

```text
The HTTP request method, such as "GET" or "POST". This cannot ever be an empty string, and so is always required.
```

"RFC 9112" section "3.1" says:

```text
The request method is case-sensitive.
```

Rack Proof enforces:

```text
REQUEST_METHOD is the method of the request line, octet for octet.
```

It is formalized by the Lean definition "RackProof.Rack.expectations".

It is formalized by the Lean theorem "RackProof.HTTP.parseRequestLine_some".

A client sends these octets:

```text
GET /hello?name=world HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

`parseRequestLine_some` proves that the method the oracle reports is exactly the token before the first space of the request line.

## RACK-ENV-SCRIPT-NAME

Requirement "RACK-ENV-SCRIPT-NAME".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "SCRIPT_NAME" says:

```text
The initial portion of the request URL's path that corresponds to the application object, so that the application knows its virtual location. This may be an empty string, if the application corresponds to the root of the server.
```

"Rack SPEC" section "CGI Variables" says:

```text
The environment is required to include these variables, adopted from The Common Gateway Interface (CGI), except when they'd be empty, but see below.
```

Rack Proof enforces:

```text
SCRIPT_NAME is empty or absent, because the harness runs the probe application at the root of the server.
```

It is formalized by the Lean definition "RackProof.Rack.expectations".

A client sends these octets:

```text
GET /hello?name=world HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## RACK-ENV-PATH-INFO

Requirement "RACK-ENV-PATH-INFO".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "PATH_INFO" says:

```text
The remainder of the request URL's "path", designating the virtual "location" of the request's target within the application. This may be an empty string, if the request URL targets the application root and does not have a trailing slash. This value may be percent-encoded when originating from a URL.
```

"Rack SPEC" section "PATH_INFO" says:

```text
Otherwise, PATH_INFO must start with a / and must not include a fragment part starting with # (origin-form).
```

Rack Proof enforces:

```text
PATH_INFO is the path of the request-target, as sent and without percent-decoding. For an absolute-form target with an empty path it is / or empty.
```

It is formalized by the Lean definition "RackProof.Rack.originParts".

It is formalized by the Lean definition "RackProof.Rack.expectations".

A client sends these octets:

```text
GET /a%2Fb?c HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## RACK-ENV-QUERY-STRING

Requirement "RACK-ENV-QUERY-STRING".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "QUERY_STRING" says:

```text
The portion of the request URL that follows the ?, if any. May be empty, but is always required!
```

Rack Proof enforces:

```text
QUERY_STRING is everything after the first question mark of the request-target, or empty.
```

It is formalized by the Lean definition "RackProof.Rack.originParts".

It is formalized by the Lean definition "RackProof.Rack.expectations".

A client sends these octets:

```text
GET /search?q=a?b HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## RACK-ENV-SERVER-PROTOCOL

Requirement "RACK-ENV-SERVER-PROTOCOL".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "SERVER_PROTOCOL" says:

```text
The HTTP version used for the request. It must match the regular expression HTTP\/\d(\.\d)?.
```

Rack Proof enforces:

```text
SERVER_PROTOCOL is the HTTP version of the request line.
```

It is formalized by the Lean definition "RackProof.Rack.expectations".

A client sends these octets:

```text
GET / HTTP/1.0\r\n\r\n
```

The oracle cites it.

## RACK-ENV-HTTP-FIELDS

Requirement "RACK-ENV-HTTP-FIELDS".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "HTTP_ Headers" says:

```text
Unless specified above, the environment can contain any number of additional headers, each starting with HTTP_.
```

"RFC 3875" section "4.1.18" says:

```text
If multiple header fields with the same field-name are received then the server MUST rewrite them as a single value having the same semantics.
```

"RFC 9112" section "5.1" says:

```text
The field line value does not include that leading or trailing whitespace: OWS occurring before the first non-whitespace octet of the field line value, or after the last non-whitespace octet of the field line value, is excluded by parsers when extracting the field line value from a field line.
```

"RFC 9110" section "5.3" says:

```text
A recipient MAY combine multiple field lines within a field section that have the same field name into one field line, without changing the semantics of the message, by appending each subsequent field line value to the initial field line value in order, separated by a comma (",") and optional whitespace (OWS, defined in Section 5.6.3).
```

Rack Proof enforces:

```text
An HTTP_ variable, when present, holds the value of the request field of that name: without surrounding whitespace, and with repeated field lines combined in order, separated by a comma or a comma and a space.
```

It is formalized by the Lean definition "RackProof.Rack.expectations".

It is formalized by the Lean definition "RackProof.Rack.combined".

It is formalized by the Lean definition "RackProof.Rack.envKey".

It is formalized by the Lean theorem "RackProof.HTTP.parseFieldLine_complete".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\nAccept:  text/html \r\naccept: */*\r\n\r\n
```

The oracle cites it.

`parseFieldLine_complete` proves that whatever optional whitespace surrounds a value on the wire, the parser extracts the value without it.

## RACK-ENV-CONTENT-FIELDS

Requirement "RACK-ENV-CONTENT-FIELDS".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "HTTP_ Headers" says:

```text
Instead, the keys CONTENT_TYPE and CONTENT_LENGTH must be used.
```

"Rack SPEC" section "CONTENT_LENGTH" says:

```text
The length of the request body, if any. It must consist of digits only.
```

Rack Proof enforces:

```text
CONTENT_TYPE and CONTENT_LENGTH, when present, hold the values of the Content-Type field and of the body's length.
```

It is formalized by the Lean definition "RackProof.Rack.envKey".

It is formalized by the Lean definition "RackProof.Rack.expectations".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Type: text/plain\r\nContent-Length: 2\r\n\r\nok
```

The oracle cites it.

## RACK-ENV-NO-HTTP-CONTENT

Requirement "RACK-ENV-NO-HTTP-CONTENT".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "HTTP_ Headers" says:

```text
For compatibility with the CGI specifiction, the environment must not contain the keys HTTP_CONTENT_TYPE or HTTP_CONTENT_LENGTH.
```

Rack Proof enforces:

```text
The environment has no HTTP_CONTENT_TYPE and no HTTP_CONTENT_LENGTH.
```

It is formalized by the Lean definition "RackProof.Rack.expectations".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Type: text/plain\r\n\r\n
```

The oracle cites it.

## RACK-ENV-HTTP-CORRESPONDENCE

Requirement "RACK-ENV-HTTP-CORRESPONDENCE".

It is a "rack" requirement at the "should" level.

"Rack SPEC" section "HTTP_ Headers" says:

```text
The presence or absence of these variables should correspond with the presence or absence of the appropriate HTTP header in the request, and those headers have no specific interpretation or validation by the Rack specification.
```

Rack Proof enforces:

```text
Every request field has its HTTP_ variable, and there is no HTTP_ variable without a request field.
```

It is formalized by the Lean definition "RackProof.Rack.expectations".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\nX-Present: 1\r\n\r\n
```

The oracle cites it.

## RACK-APP-INVOKED-ONCE

Requirement "RACK-APP-INVOKED-ONCE".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "The Application" says:

```text
A Rack application is a Ruby object that responds to call. It takes exactly one argument, the environment (representing an HTTP request) and returns a non-frozen Array of exactly three elements: the status, the headers, and the body (representing an HTTP response).
```

Rack Proof enforces:

```text
A request the specification accepts is delivered to the application exactly once, within the harness time limit.
```

It is formalized by the Lean definition "RackProof.Rack.judge".

It is formalized by the Lean theorem "RackProof.Rack.judge_accept_sound".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

`judge_accept_sound` proves that the oracle demands delivery, without alternative, only for input that starts with a genuine request head.

## RACK-RESPONSE-DELIVERED

Requirement "RACK-RESPONSE-DELIVERED".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "The Response" says:

```text
Outgoing HTTP responses are generated from the response tuple generated by the application.
```

Rack Proof enforces:

```text
The client receives the status and the body the application returned.
```

It is formalized by the Lean definition "RackProof.Rack.judge".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

The probe application answers 200 with a body of its own; the harness checks that the client receives both.

## RACK-METHOD-FAITHFUL

Requirement "RACK-METHOD-FAITHFUL".

It is a "rack" requirement at the "must" level.

"RFC 9112" section "3.1" says:

```text
The request method is case-sensitive.
```

"Rack SPEC" section "REQUEST_METHOD" says:

```text
The HTTP request method, such as "GET" or "POST". This cannot ever be an empty string, and so is always required.
```

"RFC 9110" section "9.1" says:

```text
An origin server that receives a request method that is unrecognized or not implemented SHOULD respond with the 501 (Not Implemented) status code.
```

Rack Proof enforces:

```text
A request with a method other than GET, HEAD, POST, PUT, DELETE, OPTIONS or PATCH is delivered with REQUEST_METHOD unchanged, or answered with an error. The method is never altered.
```

It is formalized by the Lean definition "RackProof.Rack.decide".

It is formalized by the Lean definition "RackProof.Rack.supportedMethods".

A client sends these octets:

```text
get / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## RACK-OPTIONS-ASTERISK

Requirement "RACK-OPTIONS-ASTERISK".

It is a "rack" requirement at the "must" level.

"RFC 9112" section "3.2.4" says:

```text
The "asterisk-form" of request-target is only used for a server-wide OPTIONS request (Section 9.3.7 of [HTTP]).
```

"Rack SPEC" section "PATH_INFO" says:

```text
Only OPTIONS requests may have PATH_INFO set to * (asterisk-form).
```

Rack Proof enforces:

```text
An OPTIONS request for * is answered by the server itself, or delivered with PATH_INFO set to *.
```

It is formalized by the Lean definition "RackProof.Rack.decide".

A client sends these octets:

```text
OPTIONS * HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## RACK-FIELD-REPEATED-SINGLETON

Requirement "RACK-FIELD-REPEATED-SINGLETON".

It is a "rack" requirement at the "must" level.

"RFC 3875" section "4.1.18" says:

```text
If multiple header fields with the same field-name are received then the server MUST rewrite them as a single value having the same semantics.
```

"RFC 9110" section "5.3" says:

```text
a sender MUST NOT generate multiple field lines with the same name in a message (whether in the headers or trailers) or append a field line when a field line of the same name already exists in the message, unless that field's definition allows multiple field line values to be recombined as a comma-separated list
```

Rack Proof enforces:

```text
A request that repeats a field defined to carry a single value is refused, or delivered with the values combined in order like any repeated field.
```

It is formalized by the Lean definition "RackProof.Rack.decide".

It is formalized by the Lean definition "RackProof.Rack.singletonFields".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\nUser-Agent: a\r\nUser-Agent: b\r\n\r\n
```

The oracle cites it.

## RACK-INPUT-BODY

Requirement "RACK-INPUT-BODY".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "The Input Stream" says:

```text
The input stream is an IO-like object which contains the raw HTTP request data.
```

"RFC 9112" section "6.3" says:

```text
If a valid Content-Length header field is present without Transfer-Encoding, its decimal value defines the expected message body length in octets.
```

"RFC 9112" section "7.1" says:

```text
A recipient MUST be able to parse and decode the chunked transfer coding.
```

Rack Proof enforces:

```text
The application reads exactly the request body: the octets framed by Content-Length, or the content of the chunks of a chunked body.
```

It is formalized by the Lean definition "RackProof.Rack.frame".

It is formalized by the Lean definition "RackProof.HTTP.decodeChunked".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: chunked\r\n\r\n5\r\nhello\r\n0\r\n\r\n
```

The oracle cites it.

The Rack text says "raw"; servers hand the application the decoded content of a chunked body, and that is what the oracle expects.

## RACK-ENV-HASH

Requirement "RACK-ENV-HASH".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "The Request Environment" says:

```text
The environment must be an unfrozen Hash.
```

"Rack SPEC" section "The Request Environment" says:

```text
All environment keys must be strings.
```

Rack Proof enforces:

```text
The application receives an unfrozen Hash whose keys are all strings.
```

It is formalized by the Lean definition "RackProof.Rack.environmentFacts".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

The probe application reports whether its environment is a Hash, whether it is frozen, and whether every key is a String; the oracle permits only an unfrozen Hash with String keys.

## RACK-URL-SCHEME

Requirement "RACK-URL-SCHEME".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "rack.url_scheme" says:

```text
The URL scheme, which must be one of http, https, ws or wss. This can never be an empty string, and so is always required.
```

Rack Proof enforces:

```text
rack.url_scheme is present and is http, https, ws or wss.
```

It is formalized by the Lean definition "RackProof.Rack.expectations".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## RACK-URL-SCHEME-LAST-HOP

Requirement "RACK-URL-SCHEME-LAST-HOP".

It is a "rack" requirement at the "should" level.

"Rack SPEC" section "rack.url_scheme" says:

```text
The scheme should be set according to the last hop.
```

Rack Proof enforces:

```text
rack.url_scheme is http, since the harness connects over plain TCP.
```

It is formalized by the Lean definition "RackProof.Rack.expectations".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## RACK-SERVER-NAME

Requirement "RACK-SERVER-NAME".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "SERVER_NAME" says:

```text
Must be a valid host, as defined by RFC3986.
```

Rack Proof enforces:

```text
SERVER_NAME, when present, is a valid host: a reg-name or an IP-literal (RFC 3986 section 3.2.2).
```

It is formalized by the Lean definition "RackProof.Rack.hostRegex".

It is formalized by the Lean definition "RackProof.Rack.expectations".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: [::1]:8080\r\n\r\n
```

The oracle cites it.

The oracle emits the RFC 3986 host grammar as a regular expression; the harness only applies it.

## RACK-SERVER-PORT

Requirement "RACK-SERVER-PORT".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "SERVER_PORT" says:

```text
It must consist of digits only.
```

Rack Proof enforces:

```text
SERVER_PORT, when present, consists of digits only.
```

It is formalized by the Lean definition "RackProof.Rack.expectations".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com:\r\n\r\n
```

The oracle cites it.

An empty port in Host leaves the server nothing to put in SERVER_PORT; an empty SERVER_PORT does not consist of digits.

## RACK-CGI-BINARY

Requirement "RACK-CGI-BINARY".

It is a "rack" requirement at the "should" level.

"Rack SPEC" section "CGI Variables" says:

```text
If the values for CGI keys contain non-ASCII characters, they should use ASCII-8BIT encoding.
```

Rack Proof enforces:

```text
Every CGI value (a key without a period) that contains a non-ASCII octet has the ASCII-8BIT encoding.
```

It is formalized by the Lean definition "RackProof.Rack.environmentFacts".

A client sends these octets:

```text
GET /caf%C3%A9 HTTP/1.1\r\nHost: example.com\r\nX-Name: caf\xc3\xa9\r\n\r\n
```

The oracle cites it.

## RACK-INPUT-INTERFACE

Requirement "RACK-INPUT-INTERFACE".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "The Input Stream" says:

```text
When applicable, its external encoding must be ASCII-8BIT and it must be opened in binary mode. The input stream must respond to gets, each, and read:
```

Rack Proof enforces:

```text
rack.input, when present, responds to gets, each and read, and where it has an external encoding, that encoding is ASCII-8BIT.
```

It is formalized by the Lean definition "RackProof.Rack.environmentFacts".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 5\r\n\r\nhello
```

The oracle cites it.

## RACK-INPUT-EOF

Requirement "RACK-INPUT-EOF".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "The Input Stream" says:

```text
gets must be called without arguments and return a String, or nil on EOF (end-of-file).
```

"Rack SPEC" section "The Input Stream" says:

```text
When EOF is reached, this method returns nil if length is given and not nil, or +""+ if length is not given or is nil.
```

Rack Proof enforces:

```text
Once the whole body has been read, rack.input.gets and rack.input.read(1) return nil and rack.input.read returns an empty string.
```

It is formalized by the Lean definition "RackProof.Rack.environmentFacts".

A client sends these octets:

```text
POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 5\r\n\r\nhello
```

The oracle cites it.

The probe application reads the whole body with read, then reports what gets, read(1) and read return.

## RACK-ERRORS-INTERFACE

Requirement "RACK-ERRORS-INTERFACE".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "The Error Stream" says:

```text
The error stream must respond to puts, write and flush:
```

Rack Proof enforces:

```text
rack.errors is present and responds to puts, write and flush.
```

It is formalized by the Lean definition "RackProof.Rack.environmentFacts".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## RACK-PROTOCOL

Requirement "RACK-PROTOCOL".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "rack.protocol" says:

```text
An optional Array of String values, containing the protocols advertised by the client in the upgrade header (HTTP/1) or the :protocol pseudo-header (HTTP/2+).
```

Rack Proof enforces:

```text
rack.protocol, when present, is an Array of the protocols the Upgrade field lists, in order.
```

It is formalized by the Lean definition "RackProof.Rack.environmentFacts".

A client sends these octets:

```text
GET /chat HTTP/1.1\r\nHost: example.com\r\nConnection: upgrade\r\nUpgrade: websocket\r\n\r\n
```

The oracle cites it.

## RACK-CALLABLES

Requirement "RACK-CALLABLES".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "rack.hijack" says:

```text
If present, an object responding to call that is used to perform a full hijack.
```

"Rack SPEC" section "rack.early_hints" says:

```text
If present, an object responding to call that is used to send early hints.
```

"Rack SPEC" section "rack.response_finished" says:

```text
If present, an array of callables that will be run by the server after the response has been processed.
```

Rack Proof enforces:

```text
rack.hijack and rack.early_hints, when present, respond to call; rack.response_finished, when present, is an Array of objects that respond to call.
```

It is formalized by the Lean definition "RackProof.Rack.environmentFacts".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## RACK-PATH-INFO-FORM

Requirement "RACK-PATH-INFO-FORM".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "PATH_INFO" says:

```text
The PATH_INFO, if provided, must be a valid request target or an empty string, as defined by RFC9110. Only OPTIONS requests may have PATH_INFO set to * (asterisk-form). Only CONNECT requests may have PATH_INFO set to an authority (authority-form).
```

Rack Proof enforces:

```text
A request whose request-target is not valid for its method (not in origin-form, absolute-form, asterisk-form for OPTIONS or authority-form for CONNECT, or outside the RFC 3986 grammar) is not delivered with that target as PATH_INFO: the server refuses it, or, against RFC 9112's advice, delivers it with the target percent-encoded into a valid one.
```

It is formalized by the Lean definition "RackProof.Rack.decide".

It is formalized by the Lean definition "RackProof.Rack.decideCorrecting".

A client sends these octets:

```text
GET * HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

A server may instead deliver a corrected origin-form target (a fragment removed, invalid octets percent-encoded); the oracle lists that delivery as a discouraged alternative.
