# The Rack Specification (rack 3.2.9): normative statements

Every sentence of Rack SPEC that states a requirement — this text predates or never adopted RFC 2119's capitalized key words, so each sentence with must, should, may, required or cannot — quoted word for word from `sources/`, with what Rack Proof does with it. Every entry is run as a test: the quotation must be in the cited section, a requirement said to enforce it must quote it, and every other disposition must name who the statement binds or why it cannot be checked.

83 statements: 51 enforced, 30 binding another party, 2 not conformance requirements.

## Section Rack Specification

"Rack SPEC" section "Rack Specification" states:

```text
You can (and should) use +Rack::Lint+ to enforce it.
```

It is not a conformance requirement.

Why: Advice to readers to validate with the Rack::Lint tool. The lowercase "should" concerns development practice, not an observable behavior of any implementation. The conformance requirements Lint checks are the rest of the SPEC, audited passage by passage.

## Section The Request Environment

"Rack SPEC" section "The Request Environment" states:

```text
The environment must be an unfrozen Hash.
```

It is enforced by "RACK-ENV-HASH".

Why: Rack Proof enforces it under RACK-ENV-HASH.

"Rack SPEC" section "The Request Environment" states:

```text
The Rack application is free to modify the environment, but the modified environment should also comply with this specification.
```

It binds "application", not the server.

Why: It binds the application: under Rack, the application produces the resource's representation and its metadata, and decides the request's semantics.

"Rack SPEC" section "The Request Environment" states:

```text
All environment keys must be strings.
```

It is enforced by "RACK-ENV-HASH".

Why: Rack Proof enforces it under RACK-ENV-HASH.

## Section CGI Variables

"Rack SPEC" section "CGI Variables" states:

```text
The environment is required to include these variables, adopted from The Common Gateway Interface (CGI), except when they'd be empty, but see below.
```

It is enforced by "RACK-ENV-REQUEST-METHOD".

It is enforced by "RACK-SERVER-NAME".

It is enforced by "RACK-SERVER-PORT".

It is enforced by "RACK-ENV-CONTENT-LENGTH-PRESENCE".

It is enforced by "RACK-ENV-SCRIPT-NAME".

Why: Rack Proof enforces it under RACK-ENV-REQUEST-METHOD, RACK-SERVER-NAME, RACK-SERVER-PORT, RACK-ENV-CONTENT-LENGTH-PRESENCE.

"Rack SPEC" section "CGI Variables" states:

```text
The CGI keys (named without a period) must have String values and are reserved for the Rack specification.
```

It is enforced by "RACK-ENV-CGI-STRING-VALUES".

Why: Rack Proof enforces it under RACK-ENV-CGI-STRING-VALUES.

"Rack SPEC" section "CGI Variables" states:

```text
If the values for CGI keys contain non-ASCII characters, they should use ASCII-8BIT encoding.
```

It is enforced by "RACK-CGI-BINARY".

Why: Rack Proof enforces it under RACK-CGI-BINARY.

"Rack SPEC" section "CGI Variables" states:

```text
The keys must contain at least one dot, and should be prefixed uniquely.
```

It is enforced by "RACK-ENV-OWN-KEYS-DOTTED".

Why: Rack Proof enforces it under RACK-ENV-OWN-KEYS-DOTTED.

## Section REQUEST_METHOD

"Rack SPEC" section "REQUEST_METHOD" states:

```text
This cannot ever be an empty string, and so is always required.
```

It is enforced by "RACK-ENV-REQUEST-METHOD".

It is enforced by "RACK-METHOD-FAITHFUL".

Why: Every accepted request's expectations list REQUEST_METHOD as required with the method's octets, a non-empty token. RACK-METHOD-FAITHFUL carries the same required expectation for unrecognized methods.

## Section SCRIPT_NAME

"Rack SPEC" section "SCRIPT_NAME" states:

```text
This may be an empty string, if the application corresponds to the root of the server.
```

It is enforced by "RACK-ENV-SCRIPT-NAME".

Why: The harness mounts the probe at the server root. RACK-ENV-SCRIPT-NAME, which quotes this sentence, permits only the empty string, or absence, for SCRIPT_NAME.

"Rack SPEC" section "SCRIPT_NAME" states:

```text
If non-empty, the string must start with /, but should not end with /.
```

It is enforced by "RACK-ENV-SCRIPT-NAME".

Why: At the root, any non-empty SCRIPT_NAME fails RACK-ENV-SCRIPT-NAME, which permits only the empty value. That is stricter than, and implies, "starts with / and does not end with /" for this deployment.

"Rack SPEC" section "SCRIPT_NAME" states:

```text
In addition, SCRIPT_NAME MUST not be /, but instead be empty, and one of SCRIPT_NAME or PATH_INFO must be set, e.g. PATH_INFO can be / if SCRIPT_NAME is empty.
```

It is enforced by "RACK-ENV-SCRIPT-NAME".

Why: Rack Proof enforces it under RACK-ENV-SCRIPT-NAME.

## Section PATH_INFO

"Rack SPEC" section "PATH_INFO" states:

```text
This may be an empty string, if the request URL targets the application root and does not have a trailing slash.
```

It is enforced by "RACK-ENV-PATH-INFO".

Why: RACK-ENV-PATH-INFO quotes this sentence. It permits an empty or absent PATH_INFO only for an absolute-form target with an empty path, the one way a request can target the root without a trailing slash, and / otherwise.

"Rack SPEC" section "PATH_INFO" states:

```text
This value may be percent-encoded when originating from a URL.
```

It is enforced by "RACK-ENV-PATH-INFO".

Why: Rack Proof enforces it under RACK-ENV-PATH-INFO.

"Rack SPEC" section "PATH_INFO" states:

```text
The PATH_INFO, if provided, must be a valid request target or an empty string, as defined by RFC9110.
```

It is enforced by "RACK-PATH-INFO-FORM".

Why: Rack Proof enforces it under RACK-PATH-INFO-FORM.

"Rack SPEC" section "PATH_INFO" states:

```text
Only OPTIONS requests may have PATH_INFO set to * (asterisk-form).
```

It is enforced by "RACK-PATH-INFO-FORM".

It is enforced by "RACK-OPTIONS-ASTERISK".

Why: Rack Proof enforces it under RACK-PATH-INFO-FORM.

"Rack SPEC" section "PATH_INFO" states:

```text
Only CONNECT requests may have PATH_INFO set to an authority (authority-form).
```

It is enforced by "RACK-PATH-INFO-FORM".

Why: Rack Proof enforces it under RACK-PATH-INFO-FORM.

"Rack SPEC" section "PATH_INFO" states:

```text
CONNECT and OPTIONS requests must not have PATH_INFO set to a URI (absolute-form).
```

It is enforced by "RACK-ENV-PATH-INFO".

Why: For every absolute-form target, OPTIONS http://a/ and CONNECT http://a/ included, the oracle requires PATH_INFO to be the path (/), never the URI, so a URI-valued PATH_INFO fails RACK-ENV-PATH-INFO at must level.

"Rack SPEC" section "PATH_INFO" states:

```text
Otherwise, PATH_INFO must start with a / and must not include a fragment part starting with # (origin-form).
```

It is enforced by "RACK-PATH-INFO-FORM".

It is enforced by "RACK-ENV-PATH-INFO".

Why: Rack Proof enforces it under RACK-PATH-INFO-FORM.

## Section QUERY_STRING

"Rack SPEC" section "QUERY_STRING" states:

```text
May be empty, but is always required!
```

It is enforced by "RACK-ENV-QUERY-STRING".

Why: RACK-ENV-QUERY-STRING quotes this sentence. The oracle marks QUERY_STRING required in every accepted request, with the query or the empty string as its value.

## Section SERVER_NAME

"Rack SPEC" section "SERVER_NAME" states:

```text
Must be a valid host, as defined by RFC3986.
```

It is enforced by "RACK-SERVER-NAME".

Why: Rack Proof enforces it under RACK-SERVER-NAME.

"Rack SPEC" section "SERVER_NAME" states:

```text
Note, however, that HTTP_HOST, if present, should be used in preference to SERVER_NAME for reconstructing the request URL.
```

It binds "application", not the server.

Why: This advises whoever reconstructs the request URL from the environment (the application, or Rack::Request on its behalf) to prefer HTTP_HOST over SERVER_NAME. It places no obligation on how the server fills either variable.

## Section SERVER_PROTOCOL

"Rack SPEC" section "SERVER_PROTOCOL" states:

```text
It must match the regular expression HTTP\/\d(\.\d)?.
```

It is enforced by "RACK-ENV-SERVER-PROTOCOL".

Why: Binds the server that builds the environment. RACK-ENV-SERVER-PROTOCOL quotes this sentence and requires SERVER_PROTOCOL to be the request line's version (HTTP/1.2 may also be read as HTTP/1.1), every one of which matches HTTP\/\d(\.\d)?, so the regular expression is checked a fortiori.

## Section SERVER_PORT

"Rack SPEC" section "SERVER_PORT" states:

```text
It must consist of digits only.
```

It is enforced by "RACK-SERVER-PORT".

Why: Rack Proof enforces it under RACK-SERVER-PORT.

## Section CONTENT_LENGTH

"Rack SPEC" section "CONTENT_LENGTH" states:

```text
It must consist of digits only.
```

It is enforced by "RACK-ENV-CONTENT-FIELDS".

It is enforced by "RACK-ENV-CONTENT-LENGTH-PRESENCE".

Why: Rack Proof enforces it under RACK-ENV-CONTENT-FIELDS, RACK-ENV-CONTENT-LENGTH-PRESENCE.

## Section HTTP_ Headers

"Rack SPEC" section "HTTP_ Headers" states:

```text
The presence or absence of these variables should correspond with the presence or absence of the appropriate HTTP header in the request, and those headers have no specific interpretation or validation by the Rack specification.
```

It is enforced by "RACK-ENV-HTTP-CORRESPONDENCE".

Why: RACK-ENV-HTTP-CORRESPONDENCE quotes this sentence at the same level (should): every request field is expected to have its HTTP_ variable (presence recommended) and the checker flags any HTTP_ variable without a request field. The second clause, that the Rack SPEC does not interpret or validate the headers, is descriptive.

"Rack SPEC" section "HTTP_ Headers" states:

```text
For compatibility with the CGI specifiction, the environment must not contain the keys HTTP_CONTENT_TYPE or HTTP_CONTENT_LENGTH.
```

It is enforced by "RACK-ENV-NO-HTTP-CONTENT".

Why: RACK-ENV-NO-HTTP-CONTENT quotes this sentence and the oracle lists HTTP_CONTENT_TYPE and HTTP_CONTENT_LENGTH as absent for every delivered request.

"Rack SPEC" section "HTTP_ Headers" states:

```text
Instead, the keys CONTENT_TYPE and CONTENT_LENGTH must be used.
```

It is enforced by "RACK-ENV-CONTENT-FIELDS".

Why: Rack Proof enforces it under RACK-ENV-CONTENT-FIELDS.

## Section rack.url_scheme

"Rack SPEC" section "rack.url_scheme" states:

```text
The URL scheme, which must be one of http, https, ws or wss.
```

It is enforced by "RACK-URL-SCHEME".

Why: Rack Proof enforces it under RACK-URL-SCHEME.

"Rack SPEC" section "rack.url_scheme" states:

```text
This can never be an empty string, and so is always required.
```

It is enforced by "RACK-URL-SCHEME".

Why: Rack Proof enforces it under RACK-URL-SCHEME.

"Rack SPEC" section "rack.url_scheme" states:

```text
The scheme should be set according to the last hop.
```

It is enforced by "RACK-URL-SCHEME-LAST-HOP".

Why: Rack Proof enforces it under RACK-URL-SCHEME-LAST-HOP.

"Rack SPEC" section "rack.url_scheme" states:

```text
For example, if a client makes a request to a reverse proxy over HTTPS, but the connection between the reverse proxy and the server is over plain HTTP, the reverse proxy should set rack.url_scheme to http.
```

It is enforced by "RACK-URL-SCHEME-LAST-HOP".

Why: Rack Proof enforces it under RACK-URL-SCHEME-LAST-HOP.

## Section rack.session

"Rack SPEC" section "rack.session" states:

```text
The store must implement: store(key, value) (aliased as []=) to set a value for a key, fetch(key, default = nil) (aliased as []) to retrieve a value for a key, delete(key) to delete a key, clear to clear the session, to_hash (optional) to retrieve the session as a Hash.
```

It binds "application", not the server.

Why: rack.session is provided by session middleware in the application stack. None of Puma, Falcon or Pitchfork sets it, and the probe runs without middleware, so the store interface binds whoever installs the session, not the server.

## Section rack.logger

"Rack SPEC" section "rack.logger" states:

```text
The logger must implement: info(message, &block), debug(message, &block), warn(message, &block), error(message, &block), fatal(message, &block).
```

It is enforced by "RACK-ENV-LOGGER".

Why: Rack Proof enforces it under RACK-ENV-LOGGER.

## Section rack.multipart.tempfile_factory

"Rack SPEC" section "rack.multipart.tempfile_factory" states:

```text
The factory must implement: call(filename, content_type) to create a temporary file for a multipart form field.
```

It binds "application", not the server.

Why: The tempfile factory is an option the application or its middleware supplies to Rack's multipart parser, which the application runs. No server sets it or parses multipart bodies.

"Rack SPEC" section "rack.multipart.tempfile_factory" states:

```text
The factory must return an IO-like object that responds to << and optionally rewind.
```

It binds "application", not the server.

Why: Constrains what the application-supplied factory returns to Rack's multipart parser. Servers neither provide nor call the factory.

## Section rack.response_finished

"Rack SPEC" section "rack.response_finished" states:

```text
The callables are called with environment, status, headers, error arguments and should not raise any exceptions.
```

It is enforced by "RACK-RESPONSE-FINISHED".

Why: Rack Proof enforces it under RACK-RESPONSE-FINISHED.

## Section The Input Stream

"Rack SPEC" section "The Input Stream" states:

```text
When applicable, its external encoding must be ASCII-8BIT and it must be opened in binary mode.
```

It is enforced by "RACK-INPUT-INTERFACE".

Why: Rack Proof enforces it under RACK-INPUT-INTERFACE.

"Rack SPEC" section "The Input Stream" states:

```text
The input stream must respond to gets, each, and read: gets must be called without arguments and return a String, or nil on EOF (end-of-file). read behaves like IO#read.
```

It is enforced by "RACK-INPUT-INTERFACE".

It is enforced by "RACK-INPUT-EOF".

Why: Rack Proof enforces it under RACK-INPUT-INTERFACE.

"Rack SPEC" section "The Input Stream" states:

```text
If given, length must be a non-negative Integer (>= 0) or nil, and buffer must be a String and may not be nil.
```

It binds "application", not the server.

Why: Constrains the arguments the caller passes to read (length a non-negative Integer or nil, buffer a non-nil String). The caller is the application, which the harness controls. What the stream must do with valid arguments is in RACK-INPUT-METHODS.

"Rack SPEC" section "The Input Stream" states:

```text
If buffer is given, then the read data will be placed into buffer instead of a newly created String. each must be called without arguments and only yield String values. close can be called on the input stream to indicate that any remaining input is not needed.
```

It is enforced by "RACK-INPUT-INTERFACE".

Why: Rack Proof enforces it under RACK-INPUT-INTERFACE.

## Section The Error Stream

"Rack SPEC" section "The Error Stream" states:

```text
The error stream must respond to puts, write and flush: puts must be called with a single argument that responds to to_s. write must be called with a single argument that is a String. flush must be called without arguments and must be called in order to make the error appear for sure. close must never be called on the error stream.
```

It is enforced by "RACK-ERRORS-INTERFACE".

Why: Rack Proof enforces it under RACK-ERRORS-INTERFACE.

## Section Full Hijack

"Rack SPEC" section "Full Hijack" states:

```text
If rack.hijack is present in env, it must respond to call and return an IO object which can be used to read and write to the underlying connection using HTTP/1 semantics and formatting.
```

It is enforced by "RACK-FULL-HIJACK".

Why: Rack Proof enforces it under RACK-FULL-HIJACK.

## Section Partial Hijack

"Rack SPEC" section "Partial Hijack" states:

```text
If rack.hijack? is present in env and truthy, an application may set the special response header rack.hijack to an object that responds to call, accepting a stream argument.
```

It binds "application", not the server.

Why: A permission for the application to set the rack.hijack response header when the server advertises rack.hijack?. What the server must then do is in the next sentence (RACK-PARTIAL-HIJACK).

"Rack SPEC" section "Partial Hijack" states:

```text
Servers must ignore the body part of the response tuple when the rack.hijack response header is present.
```

It is enforced by "RACK-PARTIAL-HIJACK".

Why: Rack Proof enforces it under RACK-PARTIAL-HIJACK.

"Rack SPEC" section "Partial Hijack" states:

```text
If rack.hijack? is not present and truthy, the special response header rack.hijack must not be present in the response headers.
```

It binds "application", not the server.

Why: Forbids the application to return the rack.hijack response header when the server has not advertised rack.hijack?. That the server never sends rack.* response headers to the client is a separate rule in The Headers section.

## Section Early Hints

"Rack SPEC" section "Early Hints" states:

```text
The application or any middleware may call the rack.early_hints with an object which would be valid as the headers of a Rack response.
```

It binds "application", not the server.

Why: A permission for the application and its middleware to call rack.early_hints. The SPEC does not oblige the server to send a 103 response when it is called; that it sends no 1xx to an HTTP/1.0 client is already HTTP-NO-1XX-TO-1.0.

"Rack SPEC" section "Early Hints" states:

```text
If rack.early_hints is present, it must respond to call.
```

It is enforced by "RACK-CALLABLES".

Why: Rack Proof enforces it under RACK-CALLABLES.

"Rack SPEC" section "Early Hints" states:

```text
If rack.early_hints is called, it must be called with valid Rack response headers.
```

It binds "application", not the server.

Why: Binds the caller of rack.early_hints, which is the application or its middleware; the server only receives the headers.

## Section The Response

"Rack SPEC" section "The Response" states:

```text
The Rack application is responsible for ensuring that the response tuple is well-formed and should follow the rules set out in this specification.
```

It binds "application", not the server.

Why: States outright that the application is responsible for a well-formed response tuple. How the server serializes the tuple is set by other passages and existing requirements (RACK-RESPONSE-DELIVERED, HTTP-HEAD-NO-CONTENT, HTTP-NO-CONTENT-STATUS).

## Section The Status

"Rack SPEC" section "The Status" states:

```text
It must be an Integer greater than or equal to 100.
```

It binds "application", not the server.

Why: Constrains the status the application returns. What a server does with an invalid status is the charter's separate 'misbehaving Rack applications' robustness work, not a conformance rule from this passage.

## Section The Headers

"Rack SPEC" section "The Headers" states:

```text
The headers must be an unfrozen Hash.
```

It binds "application", not the server.

Why: Constrains the headers object the application returns; nothing here binds the server.

"Rack SPEC" section "The Headers" states:

```text
The header keys must be String values.
```

It binds "application", not the server.

Why: Constrains the header keys the application returns; nothing here binds the server.

"Rack SPEC" section "The Headers" states:

```text
Special headers starting rack. are for communicating with the server, and must not be sent back to the client.
```

It is enforced by "RACK-RESPONSE-RACK-HEADERS-HIDDEN".

Why: Rack Proof enforces it under RACK-RESPONSE-RACK-HEADERS-HIDDEN.

"Rack SPEC" section "The Headers" states:

```text
The headers must not contain a "status" key.
```

It binds "application", not the server.

Why: Constrains the header keys the application returns; nothing here binds the server.

"Rack SPEC" section "The Headers" states:

```text
Header keys must conform to RFC7230 token specification, i.e. cannot contain non-printable ASCII, DQUOTE or (),/:;<=>?@[\]{}.
```

It binds "application", not the server.

Why: Constrains the header keys the application returns (the probe must use token names); nothing here binds the server.

"Rack SPEC" section "The Headers" states:

```text
Header keys must not contain uppercase ASCII characters (A-Z).
```

It binds "application", not the server.

Why: Constrains the header keys the application returns (the probe must use lowercase names); nothing here binds the server.

"Rack SPEC" section "The Headers" states:

```text
Header values must be either a String, or an Array of String values, such that each String must not contain NUL (\0), CR (\r), or LF (\n).
```

It binds "application", not the server.

Why: Constrains the header values the application returns. The passage does not say how a server serializes an Array value, so it adds no server obligation.

## Section The content-type Header

"Rack SPEC" section "The content-type Header" states:

```text
There must not be a content-type header key when the status is 1xx, 204, or 304.
```

It binds "application", not the server.

Why: Constrains the headers the application returns for 1xx, 204 and 304. The server's own obligation on such responses is HTTP-NO-CONTENT-STATUS.

## Section The content-length Header

"Rack SPEC" section "The content-length Header" states:

```text
There must not be a content-length header key when the status is 1xx, 204, or 304.
```

It binds "application", not the server.

Why: Constrains the headers the application returns for 1xx, 204 and 304. The server's wire obligation for 204 and 304 (no content, no Content-Length on 204) is HTTP-NO-CONTENT-STATUS.

## Section The rack.protocol Header

"Rack SPEC" section "The rack.protocol Header" states:

```text
If the rack.protocol header is present, it must be a String, and must be one of the values from the rack.protocol array from the environment.
```

It binds "application", not the server.

Why: Constrains the rack.protocol header the application returns: it must name a protocol the server listed in the environment. The probe returns it only under that condition.

"Rack SPEC" section "The rack.protocol Header" states:

```text
Setting this value informs the server that it should perform a connection upgrade.
```

It is enforced by "RACK-RESPONSE-PROTOCOL-UPGRADE".

Why: Rack Proof enforces it under RACK-RESPONSE-PROTOCOL-UPGRADE.

## Section The Body

"Rack SPEC" section "The Body" states:

```text
The Body must respond to each or call.
```

It binds "application", not the server.

Why: Constrains the body the application returns; nothing here binds the server.

"Rack SPEC" section "The Body" states:

```text
It may optionally respond to to_path or to_ary.
```

It binds "application", not the server.

Why: A permission about the body the application returns; nothing here binds the server.

"Rack SPEC" section "The Body" states:

```text
A Body that responds to both each and call must be treated as an Enumerable Body, not a Streaming Body.
```

It is enforced by "RACK-BODY-EACH-PREFERRED".

Why: Rack Proof enforces it under RACK-BODY-EACH-PREFERRED.

"Rack SPEC" section "The Body" states:

```text
If it responds to each, you must call each and not call.
```

It is enforced by "RACK-BODY-EACH-PREFERRED".

Why: Rack Proof enforces it under RACK-BODY-EACH-PREFERRED.

"Rack SPEC" section "The Body" states:

```text
The Body must either be consumed or returned.
```

It is enforced by "RACK-BODY-CLOSED".

Why: Rack Proof enforces it under RACK-BODY-CLOSED.

"Rack SPEC" section "The Body" states:

```text
Then, if the Body responds to close, it must be called to release any resources associated with the generation of the body.
```

It is enforced by "RACK-BODY-CLOSED".

Why: Rack Proof enforces it under RACK-BODY-CLOSED.

"Rack SPEC" section "The Body" states:

```text
In other words, close must always be called at least once; typically after the web server has sent the response to the client, but also in cases where the Rack application makes internal/virtual requests and discards the response.
```

It is enforced by "RACK-BODY-CLOSED".

Why: Rack Proof enforces it under RACK-BODY-CLOSED.

"Rack SPEC" section "The Body" states:

```text
After calling close, the Body is considered closed and should not be consumed again.
```

It is enforced by "RACK-BODY-NOT-CONSUMED-AFTER-CLOSE".

Why: Rack Proof enforces it under RACK-BODY-NOT-CONSUMED-AFTER-CLOSE.

"Rack SPEC" section "The Body" states:

```text
If the original Body is replaced by a new Body, the new Body must also consume the original Body by calling close if possible.
```

It binds "application", not the server.

Why: The subject is the replacement Body, so the sentence binds whoever replaces the Body the application returned. In the SPEC that is middleware ('Middleware may call to_ary directly on the Body and return a new Body in its place'; 'middleware can return a new Body that calls each on the original Body'), which is part of the application stack. The server does not replace the response tuple's Body; it consumes it, and its duty to close what it receives rests wholly on 'it must be called to release any resources' and 'close must always be called at least once' (RACK-BODY-CLOSED). An object a server builds internally around the body (Falcon's protocol-rack wrapper) is not a Rack Body returned to anyone, and whether it closes the original is observed only through RACK-BODY-CLOSED. Changed after review: no longer a quote of RACK-BODY-CLOSED.

"Rack SPEC" section "The Body" states:

```text
If the Body responds to to_path, it must return either nil or a String.
```

It binds "application", not the server.

Why: Constrains the to_path method of the body the application returns; nothing here binds the server.

"Rack SPEC" section "The Body" states:

```text
If a String is returned, it must be a path for the local file system whose contents are identical to that produced by calling each; this may be used by the server as an alternative, possibly more efficient way to transport the response.
```

It binds "application", not the server.

Why: The must binds the application's body (to_path names a file with the same content as each). The server is only permitted to use the path; whichever it uses, the content the client must receive is RACK-RESPONSE-DELIVERED.

## Section Enumerable Body

"Rack SPEC" section "Enumerable Body" states:

```text
The Enumerable Body must respond to each, which must only be called once, must not be called after being closed, and must only yield String values.
```

It is enforced by "RACK-BODY-EACH-ONCE".

Why: Rack Proof enforces it under RACK-BODY-EACH-ONCE.

"Rack SPEC" section "Enumerable Body" states:

```text
Middleware must not call each directly on the Body.
```

It binds "application", not the server.

Why: Binds middleware, which sits in the application stack between server and application; the probe runs with none. If a server inserted middleware that iterated the application's body itself, the consequence it answers for (each called twice on that body) is caught by RACK-BODY-EACH-ONCE.

"Rack SPEC" section "Enumerable Body" states:

```text
If the Body responds to to_ary, it must return an Array whose contents are identical to that produced by calling each.
```

It binds "application", not the server.

Why: Constrains the body's own to_ary, which the application implements; the probe's Array body meets it trivially. Servers rely on it (Puma 8.1.4 calls to_ary instead of each to compute Content-Length), but the sentence asks nothing of them.

"Rack SPEC" section "Enumerable Body" states:

```text
Middleware may call to_ary directly on the Body and return a new Body in its place.
```

It binds "application", not the server.

Why: A permission for middleware, part of the application stack, bounded by the next sentence (only for bodies that respond to to_ary). It neither grants nor restricts anything the server does.

"Rack SPEC" section "Enumerable Body" states:

```text
If the Body responds to both to_ary and close, its implementation of to_ary must call close.
```

It binds "application", not the server.

Why: Binds the body's to_ary implementation, which the application writes. The server's duty to call close at least once (The Body) is unchanged, and a further close after to_ary is allowed by 'at least once'.

## Section Streaming Body

"Rack SPEC" section "Streaming Body" states:

```text
The Streaming Body must respond to call, which must only be called once, must not be called after being closed, and accept a stream argument.
```

It is enforced by "RACK-STREAMING-BODY-CALL".

Why: Rack Proof enforces it under RACK-STREAMING-BODY-CALL.

"Rack SPEC" section "Streaming Body" states:

```text
The stream argument must respond to: read, write, <<, flush, close, close_read, close_write, and +closed?+.
```

It is enforced by "RACK-STREAMING-BODY-STREAM".

Why: Rack Proof enforces it under RACK-STREAMING-BODY-STREAM.

"Rack SPEC" section "Streaming Body" states:

```text
The semantics of these IO methods must be a best effort match to those of a normal Ruby IO or Socket object, using standard arguments and raising standard exceptions.
```

It is enforced by "RACK-STREAMING-BODY-WRITE".

Why: Rack Proof enforces it under RACK-STREAMING-BODY-WRITE.

"Rack SPEC" section "Streaming Body" states:

```text
Servers may simply pass on real IO objects to the Streaming Body.
```

It is enforced by "RACK-STREAMING-BODY-STREAM".

Why: Rack Proof enforces it under RACK-STREAMING-BODY-STREAM.

"Rack SPEC" section "Streaming Body" states:

```text
In some cases (e.g. when using transfer-encoding or HTTP/2+), the server may need to provide a wrapper that implements the required methods, in order to provide the correct semantics.
```

It is not a conformance requirement.

Why: Rationale, changed after review. 'May need to' is ordinary English: it explains why a server might wrap the stream instead of passing a real IO, which sentence 4 permits. It neither grants nor imposes anything. The 'correct semantics' it refers to are required by sentence 3 (RACK-STREAMING-BODY-WRITE), and the duty to chunk-code octets after a server-announced Transfer-Encoding: chunked rests on RFC 9112 sections 6.3 and 7.1. The sentence does not say who applies the coding when the application itself supplies transfer-encoding. Puma 8.1.4 and Pitchfork 0.19.0 pass such a header through with the raw socket, and Pitchfork::Chunked depends on that; Falcon strips it and frames again. A must-level 'never raw' rule cannot rest on it, and project rules make a MAY sentence should-level at most. HTTP/2+ is outside the charter.
