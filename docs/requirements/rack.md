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

"Rack SPEC" section "CGI Variables" says:

```text
The environment is required to include these variables, adopted from The Common Gateway Interface (CGI), except when they'd be empty, but see below.
```

"RFC 9110" section "9.1" says:

```text
This specification defines a number of standardized methods that are commonly used in HTTP, as outlined by the following table. +=========+============================================+=========+ | Method | Description | Section | | Name | | | +=========+============================================+=========+ | GET | Transfer a current representation of the | 9.3.1 | | | target resource. | | +---------+--------------------------------------------+---------+ | HEAD | Same as GET, but do not transfer the | 9.3.2 | | | response content. | | +---------+--------------------------------------------+---------+ | POST | Perform resource-specific processing on | 9.3.3 | | | the request content. | | +---------+--------------------------------------------+---------+ | PUT | Replace all current representations of the | 9.3.4 | | | target resource with the request content. | | +---------+--------------------------------------------+---------+ | DELETE | Remove all current representations of the | 9.3.5 | | | target resource. | | +---------+--------------------------------------------+---------+ | CONNECT | Establish a tunnel to the server | 9.3.6 | | | identified by the target resource. | | +---------+--------------------------------------------+---------+ | OPTIONS | Describe the communication options for the | 9.3.7 | | | target resource. | | +---------+--------------------------------------------+---------+ | TRACE | Perform a message loop-back test along the | 9.3.8 | | | path to the target resource. | | +---------+--------------------------------------------+---------+ Table 4 All general-purpose servers MUST support the methods GET and HEAD.
```

"RFC 9110" section "2.4" says:

```text
A recipient MUST interpret a received protocol element according to the semantics defined for it by this specification, including extensions to this specification, unless the recipient has determined (through experience or configuration) that the sender incorrectly implements what is implied by those semantics.
```

"RFC 9110" section "8.7" says:

```text
However, an origin server MUST NOT use such context information to alter the request semantics.
```

"RFC 3875" section "3.1" says:

```text
The server MUST perform translations and protocol conversions on the client request data required by this specification.
```

"RFC 3875" section "4.1" says:

```text
Meta-variable values MUST be considered case-sensitive except as noted otherwise.
```

"RFC 3875" section "4.1" says:

```text
The representation of the characters in the meta-variables is system-defined; the server MUST convert values to that representation.
```

"RFC 3875" section "4.1.12" says:

```text
The REQUEST_METHOD meta-variable MUST be set to the method which should be used by the script to process the request, as described in section 4.3.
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

"Rack SPEC" section "SCRIPT_NAME" says:

```text
In addition, SCRIPT_NAME MUST not be /, but instead be empty, and one of SCRIPT_NAME or PATH_INFO must be set, e.g. PATH_INFO can be / if SCRIPT_NAME is empty.
```

"RFC 3875" section "3.3" says:

```text
MAY preserve the URI in the particular client request; or 2. it MAY select a canonical URI from the set of possible values for each script; or 3. it can implement any other selection of URI from the set.
```

"RFC 3875" section "3.3" says:

```text
This MUST have the property that if the client had accessed this URI instead, then the script would have been executed with the same values for the SCRIPT_NAME, PATH_INFO and QUERY_STRING meta-variables.
```

"RFC 3875" section "4.1.13" says:

```text
The SCRIPT_NAME variable MUST be set to a URI path (not URL-encoded) which could identify the CGI script (rather than the script's output).
```

"Rack SPEC" section "SCRIPT_NAME" says:

```text
If non-empty, the string must start with /, but should not end with /.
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

"RFC 3986" section "3.2" says:

```text
The authority component is preceded by a double slash ("//") and is terminated by the next slash ("/"), question mark ("?"), or number sign ("#") character, or by the end of the URI. authority = [ userinfo "@" ] host [ ":" port ] URI producers and normalizers should omit the ":" delimiter that separates host from port if the port component is empty.
```

"RFC 9110" section "2.4" says:

```text
A recipient MUST interpret a received protocol element according to the semantics defined for it by this specification, including extensions to this specification, unless the recipient has determined (through experience or configuration) that the sender incorrectly implements what is implied by those semantics.
```

"RFC 9110" section "8.7" says:

```text
However, an origin server MUST NOT use such context information to alter the request semantics.
```

"RFC 1945" section "5.1.2" says:

```text
The Request-URI is transmitted as an encoded string, where some characters may be escaped using the "% HEX HEX" encoding defined by RFC 1738 [4].
```

"RFC 3875" section "2.3" says:

```text
In any particular context, a sub-set of these characters will be reserved; the other characters from this set MUST NOT be encoded when a string is URL-encoded in that context.
```

"RFC 3875" section "3.1" says:

```text
The server MUST perform translations and protocol conversions on the client request data required by this specification.
```

"RFC 3875" section "3.3" says:

```text
MAY preserve the URI in the particular client request; or 2. it MAY select a canonical URI from the set of possible values for each script; or 3. it can implement any other selection of URI from the set.
```

"RFC 3875" section "3.3" says:

```text
This MUST have the property that if the client had accessed this URI instead, then the script would have been executed with the same values for the SCRIPT_NAME, PATH_INFO and QUERY_STRING meta-variables.
```

"RFC 3875" section "4.1" says:

```text
Meta-variable values MUST be considered case-sensitive except as noted otherwise.
```

"RFC 3875" section "4.1" says:

```text
The representation of the characters in the meta-variables is system-defined; the server MUST convert values to that representation.
```

"RFC 3875" section "4.1.5" says:

```text
PATH_INFO = "" | ( "/" path ) path = lsegment *( "/" lsegment ) lsegment = *lchar lchar = <any TEXT or CTL except "/"> The value is considered case-sensitive and the server MUST preserve the case of the path as presented in the request URI.
```

"RFC 3986" section "2.2" says:

```text
If a reserved character is found in a URI component and no delimiting role is known for that character, then it must be interpreted as representing the data octet corresponding to that character's encoding in US-ASCII.
```

"RFC 3986" section "2.4" says:

```text
When a URI is dereferenced, the components and subcomponents significant to the scheme-specific dereferencing process (if any) must be parsed and separated before the percent-encoded octets within those components can be safely decoded, as otherwise the data may be mistaken for component delimiters.
```

"RFC 3986" section "2.4" says:

```text
Implementations must not percent-encode or decode the same string more than once, as decoding an already decoded string might lead to misinterpreting a percent data octet as the beginning of a percent-encoding, or vice versa in the case of percent-encoding an already percent-encoded string.
```

"RFC 3986" section "3" says:

```text
URI = scheme ":" hier-part [ "?" query ] [ "#" fragment ] hier-part = "//" authority path-abempty / path-absolute / path-rootless / path-empty The scheme and path components are required, though the path may be empty (no characters).
```

"RFC 3986" section "3" says:

```text
When authority is present, the path must either be empty or begin with a slash ("/") character.
```

"RFC 3986" section "3.2" says:

```text
If a URI contains an authority component, then the path component must either be empty or begin with a slash ("/") character.
```

"RFC 3986" section "7.3" says:

```text
Applications must split the URI into its components and subcomponents prior to decoding the octets, as otherwise the decoded octets might be mistaken for delimiters.
```

"Rack SPEC" section "PATH_INFO" says:

```text
CONNECT and OPTIONS requests must not have PATH_INFO set to a URI (absolute-form).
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

"RFC 3986" section "3.4" says:

```text
The query component is indicated by the first question mark ("?") character and terminated by a number sign ("#") character or by the end of the URI. query = *( pchar / "/" / "?" ) The characters slash ("/") and question mark ("?") may represent data within the query component.
```

"RFC 3986" section "3.2" says:

```text
The authority component is preceded by a double slash ("//") and is terminated by the next slash ("/"), question mark ("?"), or number sign ("#") character, or by the end of the URI. authority = [ userinfo "@" ] host [ ":" port ] URI producers and normalizers should omit the ":" delimiter that separates host from port if the port component is empty.
```

"RFC 9110" section "2.4" says:

```text
A recipient MUST interpret a received protocol element according to the semantics defined for it by this specification, including extensions to this specification, unless the recipient has determined (through experience or configuration) that the sender incorrectly implements what is implied by those semantics.
```

"RFC 9110" section "8.7" says:

```text
However, an origin server MUST NOT use such context information to alter the request semantics.
```

"RFC 3875" section "2.3" says:

```text
In any particular context, a sub-set of these characters will be reserved; the other characters from this set MUST NOT be encoded when a string is URL-encoded in that context.
```

"RFC 3875" section "3.1" says:

```text
The server MUST perform translations and protocol conversions on the client request data required by this specification.
```

"RFC 3875" section "3.3" says:

```text
This MUST have the property that if the client had accessed this URI instead, then the script would have been executed with the same values for the SCRIPT_NAME, PATH_INFO and QUERY_STRING meta-variables.
```

"RFC 3875" section "4.1" says:

```text
Meta-variable values MUST be considered case-sensitive except as noted otherwise.
```

"RFC 3875" section "4.1" says:

```text
The representation of the characters in the meta-variables is system-defined; the server MUST convert values to that representation.
```

"RFC 3875" section "4.1.7" says:

```text
The server MUST set this variable; if the Script-URI does not include a query component, the QUERY_STRING MUST be defined as an empty string ("").
```

"RFC 3986" section "2.2" says:

```text
If a reserved character is found in a URI component and no delimiting role is known for that character, then it must be interpreted as representing the data octet corresponding to that character's encoding in US-ASCII.
```

"RFC 3986" section "2.4" says:

```text
When a URI is dereferenced, the components and subcomponents significant to the scheme-specific dereferencing process (if any) must be parsed and separated before the percent-encoded octets within those components can be safely decoded, as otherwise the data may be mistaken for component delimiters.
```

"RFC 3986" section "2.4" says:

```text
Implementations must not percent-encode or decode the same string more than once, as decoding an already decoded string might lead to misinterpreting a percent data octet as the beginning of a percent-encoding, or vice versa in the case of percent-encoding an already percent-encoded string.
```

"RFC 3986" section "7.3" says:

```text
Applications must split the URI into its components and subcomponents prior to decoding the octets, as otherwise the decoded octets might be mistaken for delimiters.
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

"RFC 9110" section "2.4" says:

```text
A recipient MUST interpret a received protocol element according to the semantics defined for it by this specification, including extensions to this specification, unless the recipient has determined (through experience or configuration) that the sender incorrectly implements what is implied by those semantics.
```

"RFC 3875" section "3.1" says:

```text
The server MUST perform translations and protocol conversions on the client request data required by this specification.
```

"RFC 3875" section "4.1" says:

```text
Meta-variable values MUST be considered case-sensitive except as noted otherwise.
```

"RFC 3875" section "4.1" says:

```text
The representation of the characters in the meta-variables is system-defined; the server MUST convert values to that representation.
```

"RFC 3875" section "4.1.16" says:

```text
The SERVER_PROTOCOL variable MUST be set to the name and version of the application protocol used for this CGI request.
```

"RFC 3875" section "4.1.16" says:

```text
This MAY differ from the protocol version used by the server in its communication with the client.
```

"RFC 3875" section "4.1.16" says:

```text
A well-known value for SERVER_PROTOCOL which the server MAY use is "INCLUDED", which signals that the current document is being included as part of a composite document, rather than being the direct target of the client request.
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

"RFC 9110" section "2.4" says:

```text
A recipient MUST interpret a received protocol element according to the semantics defined for it by this specification, including extensions to this specification, unless the recipient has determined (through experience or configuration) that the sender incorrectly implements what is implied by those semantics.
```

"RFC 9110" section "5.5" says:

```text
When a specific version of HTTP allows such whitespace to appear in a message, a field parsing implementation MUST exclude such whitespace prior to evaluating the field value.
```

"RFC 9110" section "5.5" says:

```text
A recipient SHOULD treat other allowed octets in field content (i.e., obs-text) as opaque data.
```

"RFC 9110" section "7.6.2" says:

```text
A recipient MAY ignore a Max-Forwards header field received with any other request methods.
```

"RFC 9110" section "7.8" says:

```text
A server MAY ignore a received Upgrade header field if it wishes to continue using the current protocol on that connection.
```

"RFC 9110" section "14.1.2" says:

```text
Since there is no predefined limit to the length of content, recipients MUST anticipate potentially large decimal numerals and prevent parsing errors due to integer conversion overflows.
```

"RFC 9112" section "2.2" says:

```text
A recipient MUST parse an HTTP message as a sequence of octets in an encoding that is a superset of US-ASCII [USASCII].
```

"RFC 1945" section "2.2" says:

```text
Words of *TEXT may contain octets from character sets other than US-ASCII.
```

"RFC 1945" section "4.2" says:

```text
It must be possible to combine the multiple header fields into one "field-name: field-value" pair, without changing the semantics of the message, by appending each subsequent field-value to the first, each separated by a comma.
```

"RFC 1945" section "10.12" says:

```text
It is not possible to specify a pragma for a specific recipient; however, any pragma directive not relevant to a recipient should be ignored by that recipient.
```

"RFC 3875" section "3.1" says:

```text
The server MAY also function in a 'non-transparent' manner, modifying the request or response in order to provide some additional service, such as media type transformation or protocol reduction.
```

"RFC 3875" section "3.1" says:

```text
The server MUST perform translations and protocol conversions on the client request data required by this specification.
```

"RFC 3875" section "4.1" says:

```text
Meta-variable values MUST be considered case-sensitive except as noted otherwise.
```

"RFC 3875" section "4.1" says:

```text
The representation of the characters in the meta-variables is system-defined; the server MUST convert values to that representation.
```

"RFC 3875" section "4.1.18" says:

```text
The server SHOULD set meta-variables specific to the protocol and scheme for the request.
```

"RFC 6455" section "9.1" says:

```text
Note that like other HTTP header fields, this header field MAY be split or combined across multiple lines.
```

"RFC 6455" section "11.3.2" says:

```text
The |Sec-WebSocket-Extensions| header field MAY appear multiple times in an HTTP request (which is logically the same as a single |Sec-WebSocket-Extensions| header field that contains all values.
```

"RFC 6455" section "11.3.4" says:

```text
The |Sec-WebSocket-Protocol| header field MAY appear multiple times in an HTTP request (which is logically the same as a single |Sec-WebSocket-Protocol| header field that contains all values).
```

"RFC 6265" section "5.4" says:

```text
If there is an unprocessed cookie in the cookie-list, output the characters %x3B and %x20 ("; ").
```

Rack Proof enforces:

```text
An HTTP_ variable, when present, holds the value of the request field of that name: without surrounding whitespace, and with repeated field lines combined in order, separated by a comma or a comma and a space. Cookie field lines are the exception: a Cookie value is a cookie-string, not a list, so to keep its semantics they are combined with a semicolon and a space.
```

It is formalized by the Lean definition "RackProof.Rack.expectations".

It is formalized by the Lean definition "RackProof.Rack.combined".

It is formalized by the Lean definition "RackProof.Rack.combinedFor".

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

"RFC 3875" section "4.1.3" says:

```text
The server MUST set this meta-variable if an HTTP Content-Type field is present in the client request header.
```

"RFC 3875" section "4.1.3" says:

```text
If the server receives a request with an attached entity but no Content-Type header field, it MAY attempt to determine the correct content type, otherwise it should omit this meta-variable.
```

"RFC 9112" section "6.1" says:

```text
Any recipient along the request/response chain MAY decode the received transfer coding(s) or apply additional transfer coding(s) to the message body, assuming that corresponding changes are made to the Transfer-Encoding field value.
```

"RFC 9110" section "2.4" says:

```text
A recipient MUST interpret a received protocol element according to the semantics defined for it by this specification, including extensions to this specification, unless the recipient has determined (through experience or configuration) that the sender incorrectly implements what is implied by those semantics.
```

"RFC 9110" section "5.5" says:

```text
When a specific version of HTTP allows such whitespace to appear in a message, a field parsing implementation MUST exclude such whitespace prior to evaluating the field value.
```

"RFC 9110" section "8.3.1" says:

```text
The type/subtype MAY be followed by semicolon-delimited parameters (Section 5.6.6) in the form of name/value pairs.
```

"RFC 1945" section "3.6" says:

```text
HTTP uses Internet Media Types [13] in the Content-Type header field (Section 10.5) in order to provide open and extensible data typing. media-type = type "/" subtype *( ";" parameter ) type = token subtype = token Parameters may follow the type/subtype in the form of attribute/value pairs. parameter = attribute "=" value attribute = token value = token | quoted-string The type, subtype, and parameter attribute names are case-insensitive.
```

"RFC 3875" section "3.1" says:

```text
The server MUST perform translations and protocol conversions on the client request data required by this specification.
```

"RFC 3875" section "4.1" says:

```text
Meta-variable values MUST be considered case-sensitive except as noted otherwise.
```

"RFC 3875" section "4.1" says:

```text
The representation of the characters in the meta-variables is system-defined; the server MUST convert values to that representation.
```

"RFC 3875" section "4.2" says:

```text
The server MUST make at least that many bytes available for the script to read.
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

"RFC 3875" section "3.1" says:

```text
The server MUST perform translations and protocol conversions on the client request data required by this specification.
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

"RFC 9110" section "5.1" says:

```text
Other recipients SHOULD ignore unrecognized header and trailer fields.
```

"RFC 1945" section "7.1" says:

```text
Unrecognized header fields should be ignored by the recipient and forwarded by proxies.
```

"RFC 3875" section "4.1.18" says:

```text
The server SHOULD set meta-variables specific to the protocol and scheme for the request.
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

"RFC 9110" section "2.3" says:

```text
At a minimum, a recipient MUST be able to parse and process protocol element lengths that are at least as long as the values that it generates for those same protocol elements in other messages.
```

"RFC 9110" section "8.6" says:

```text
Since there is no predefined limit to the length of content, a recipient MUST anticipate potentially large decimal numerals and prevent parsing errors due to integer conversion overflows or precision loss due to integer conversion (Section 17.5).
```

"RFC 9110" section "9.1" says:

```text
This specification defines a number of standardized methods that are commonly used in HTTP, as outlined by the following table. +=========+============================================+=========+ | Method | Description | Section | | Name | | | +=========+============================================+=========+ | GET | Transfer a current representation of the | 9.3.1 | | | target resource. | | +---------+--------------------------------------------+---------+ | HEAD | Same as GET, but do not transfer the | 9.3.2 | | | response content. | | +---------+--------------------------------------------+---------+ | POST | Perform resource-specific processing on | 9.3.3 | | | the request content. | | +---------+--------------------------------------------+---------+ | PUT | Replace all current representations of the | 9.3.4 | | | target resource with the request content. | | +---------+--------------------------------------------+---------+ | DELETE | Remove all current representations of the | 9.3.5 | | | target resource. | | +---------+--------------------------------------------+---------+ | CONNECT | Establish a tunnel to the server | 9.3.6 | | | identified by the target resource. | | +---------+--------------------------------------------+---------+ | OPTIONS | Describe the communication options for the | 9.3.7 | | | target resource. | | +---------+--------------------------------------------+---------+ | TRACE | Perform a message loop-back test along the | 9.3.8 | | | path to the target resource. | | +---------+--------------------------------------------+---------+ Table 4 All general-purpose servers MUST support the methods GET and HEAD.
```

"RFC 9110" section "10.1.1" says:

```text
Requirements for servers: * A server that receives a 100-continue expectation in an HTTP/1.0 request MUST ignore that expectation.
```

"RFC 9110" section "5.1" says:

```text
Other recipients SHOULD ignore unrecognized header and trailer fields.
```

"RFC 9110" section "5.5" says:

```text
When a specific version of HTTP allows such whitespace to appear in a message, a field parsing implementation MUST exclude such whitespace prior to evaluating the field value.
```

"RFC 9110" section "5.5" says:

```text
A recipient SHOULD treat other allowed octets in field content (i.e., obs-text) as opaque data.
```

"RFC 9110" section "7.6.2" says:

```text
A recipient MAY ignore a Max-Forwards header field received with any other request methods.
```

"RFC 9110" section "7.8" says:

```text
A server MAY ignore a received Upgrade header field if it wishes to continue using the current protocol on that connection.
```

"RFC 9110" section "8.3.1" says:

```text
The type/subtype MAY be followed by semicolon-delimited parameters (Section 5.6.6) in the form of name/value pairs.
```

"RFC 9110" section "14.1.2" says:

```text
Since there is no predefined limit to the length of content, recipients MUST anticipate potentially large decimal numerals and prevent parsing errors due to integer conversion overflows.
```

"RFC 9112" section "2.2" says:

```text
A recipient MUST parse an HTTP message as a sequence of octets in an encoding that is a superset of US-ASCII [USASCII].
```

"RFC 9112" section "6.1" says:

```text
A recipient MUST be able to parse the chunked transfer coding (Section 7.1) because it plays a crucial role in framing messages when the content size is not known in advance.
```

"RFC 9112" section "7.1" says:

```text
The chunked transfer coding wraps content in order to transfer it as a series of chunks, each with its own size indicator, followed by an OPTIONAL trailer section containing trailer fields.
```

"RFC 9112" section "7.1" says:

```text
A recipient MUST be able to parse and decode the chunked transfer coding.
```

"RFC 9112" section "7.1.2" says:

```text
The proper use and limitations of trailer fields are defined in Section 6.5 of [HTTP]. trailer-section = *( field-line CRLF ) A recipient that removes the chunked coding from a message MAY selectively retain or discard the received trailer fields.
```

"RFC 1945" section "2.2" says:

```text
Words of *TEXT may contain octets from character sets other than US-ASCII.
```

"RFC 1945" section "3.6" says:

```text
HTTP uses Internet Media Types [13] in the Content-Type header field (Section 10.5) in order to provide open and extensible data typing. media-type = type "/" subtype *( ";" parameter ) type = token subtype = token Parameters may follow the type/subtype in the form of attribute/value pairs. parameter = attribute "=" value attribute = token value = token | quoted-string The type, subtype, and parameter attribute names are case-insensitive.
```

"RFC 1945" section "3.6.1" says:

```text
HTTP applications must accept CRLF, bare CR, and bare LF as being representative of a line break in text media received via HTTP.
```

"RFC 1945" section "5.1.2" says:

```text
The Request-URI is transmitted as an encoded string, where some characters may be escaped using the "% HEX HEX" encoding defined by RFC 1738 [4].
```

"RFC 1945" section "7.1" says:

```text
Unrecognized header fields should be ignored by the recipient and forwarded by proxies.
```

"RFC 1945" section "7.2.2" says:

```text
Closing the connection cannot be used to indicate the end of a request body, since it leaves no possibility for the server to send back a response.
```

"RFC 1945" section "8.2" says:

```text
If an If-Modified-Since header field is included with a HEAD request, it should be ignored.
```

"RFC 1945" section "10.1" says:

```text
The Allow header field is not permitted in a request using the POST method, and thus should be ignored if it is received as part of a POST entity.
```

"RFC 1945" section "10.12" says:

```text
It is not possible to specify a pragma for a specific recipient; however, any pragma directive not relevant to a recipient should be ignored by that recipient.
```

"RFC 3986" section "2.2" says:

```text
If a reserved character is found in a URI component and no delimiting role is known for that character, then it must be interpreted as representing the data octet corresponding to that character's encoding in US-ASCII.
```

"RFC 6455" section "9.1" says:

```text
Note that like other HTTP header fields, this header field MAY be split or combined across multiple lines.
```

"RFC 6455" section "11.3.2" says:

```text
The |Sec-WebSocket-Extensions| header field MAY appear multiple times in an HTTP request (which is logically the same as a single |Sec-WebSocket-Extensions| header field that contains all values.
```

"RFC 6455" section "11.3.4" says:

```text
The |Sec-WebSocket-Protocol| header field MAY appear multiple times in an HTTP request (which is logically the same as a single |Sec-WebSocket-Protocol| header field that contains all values).
```

"RFC 2119" section "5" says:

```text
An implementation which does not include a particular option MUST be prepared to interoperate with another implementation which does include the option, though perhaps with reduced functionality.
```

"RFC 2119" section "5" says:

```text
In the same vein an implementation which does include a particular option MUST be prepared to interoperate with another implementation which does not include the option (except, of course, for the feature the option provides.)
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

"RFC 9110" section "8.4" says:

```text
Content-Encoding = #content-coding An example of its use is Content-Encoding: gzip If one or more encodings have been applied to a representation, the sender that applied the encodings MUST generate a Content-Encoding header field that lists the content codings in the order in which they were applied.
```

"RFC 3875" section "6.3.4" says:

```text
The server MAY remove any such header fields returned by the client.
```

"RFC 3875" section "6.3.5" says:

```text
The server MAY ignore (and delete) any unrecognised header fields with names beginning "X-CGI-" that are received from the script.
```

"RFC 9110" section "7.8" says:

```text
A server that sends a 426 (Upgrade Required) response MUST send an Upgrade header field to indicate the acceptable protocols, in order of descending preference.
```

"RFC 9110" section "10.1.1" says:

```text
* A server that sends a 100 (Continue) response MUST ultimately send a final status code, once it receives and processes the request content, unless the connection is closed prematurely.
```

"RFC 9110" section "15.5.22" says:

```text
The server MUST send an Upgrade header field in a 426 response to indicate the required protocol(s) (Section 7.8).
```

"RFC 9110" section "7.8" says:

```text
A server MAY ignore a received Upgrade header field if it wishes to continue using the current protocol on that connection.
```

"RFC 9110" section "14.1.2" says:

```text
Since there is no predefined limit to the length of content, recipients MUST anticipate potentially large decimal numerals and prevent parsing errors due to integer conversion overflows.
```

"RFC 1945" section "6" says:

```text
Response = Simple-Response | Full-Response Simple-Response = [ Entity-Body ] Full-Response = Status-Line ; Section 6.1 *( General-Header ; Section 4.3 | Response-Header ; Section 6.2 | Entity-Header ) ; Section 7.1 CRLF [ Entity-Body ] ; Section 7.2 A Simple-Response should only be sent in response to an HTTP/0.9 Simple-Request or if the server only supports the more limited HTTP/0.9 protocol.
```

"RFC 1945" section "8.2" says:

```text
If an If-Modified-Since header field is included with a HEAD request, it should be ignored.
```

"RFC 3875" section "3.1" says:

```text
The server MAY also function in a 'non-transparent' manner, modifying the request or response in order to provide some additional service, such as media type transformation or protocol reduction.
```

"RFC 3875" section "6.2.1" says:

```text
The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.
```

"RFC 3875" section "6.2.4" says:

```text
The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.
```

"RFC 3875" section "6.3.4" says:

```text
The server MUST translate the header data from the CGI header syntax to the HTTP header syntax if these differ.
```

"RFC 3875" section "6.4" says:

```text
The server MUST read all the data provided by the script, until the script signals the end of the message-body by way of an end-of-file condition.
```

"RFC 3875" section "6.4" says:

```text
The message-body SHOULD be sent unmodified to the client, except for HEAD requests or any required transfer-codings, content-codings or charset conversions. response-body = *OCTET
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

"RFC 3875" section "4.3.4" says:

```text
The server MAY decide that some methods are not appropriate or permitted for a script, and may handle the methods itself or return an error to the client.
```

"RFC 9110" section "9.1" says:

```text
All other methods are OPTIONAL.
```

"RFC 9110" section "9.3.6" says:

```text
An origin server MAY accept a CONNECT request, but most origin servers do not implement CONNECT.
```

"RFC 3875" section "4.1.12" says:

```text
The REQUEST_METHOD meta-variable MUST be set to the method which should be used by the script to process the request, as described in section 4.3.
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

"RFC 6455" section "11.3.1" says:

```text
The |Sec-WebSocket-Key| header field MUST NOT appear more than once in an HTTP request.
```

"RFC 6455" section "11.3.5" says:

```text
However, the |Sec-WebSocket-Version| header field MUST NOT appear more than once in an HTTP request.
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

"RFC 3875" section "4.2" says:

```text
As transfer-codings are not supported on the request-body, the server MUST remove any such codings from the message-body, and recalculate the CONTENT_LENGTH.
```

"RFC 9110" section "2.3" says:

```text
At a minimum, a recipient MUST be able to parse and process protocol element lengths that are at least as long as the values that it generates for those same protocol elements in other messages.
```

"RFC 9110" section "8.6" says:

```text
Since there is no predefined limit to the length of content, a recipient MUST anticipate potentially large decimal numerals and prevent parsing errors due to integer conversion overflows or precision loss due to integer conversion (Section 17.5).
```

"RFC 9110" section "10.1.1" says:

```text
Requirements for servers: * A server that receives a 100-continue expectation in an HTTP/1.0 request MUST ignore that expectation.
```

"RFC 9112" section "6.1" says:

```text
Any recipient along the request/response chain MAY decode the received transfer coding(s) or apply additional transfer coding(s) to the message body, assuming that corresponding changes are made to the Transfer-Encoding field value.
```

"RFC 9110" section "2.4" says:

```text
A recipient MUST interpret a received protocol element according to the semantics defined for it by this specification, including extensions to this specification, unless the recipient has determined (through experience or configuration) that the sender incorrectly implements what is implied by those semantics.
```

"RFC 9110" section "5.1" says:

```text
Other recipients SHOULD ignore unrecognized header and trailer fields.
```

"RFC 9110" section "5.5" says:

```text
When a specific version of HTTP allows such whitespace to appear in a message, a field parsing implementation MUST exclude such whitespace prior to evaluating the field value.
```

"RFC 9112" section "6.1" says:

```text
A recipient MUST be able to parse the chunked transfer coding (Section 7.1) because it plays a crucial role in framing messages when the content size is not known in advance.
```

"RFC 9112" section "7.1" says:

```text
The chunked transfer coding wraps content in order to transfer it as a series of chunks, each with its own size indicator, followed by an OPTIONAL trailer section containing trailer fields.
```

"RFC 9112" section "7.1.2" says:

```text
The proper use and limitations of trailer fields are defined in Section 6.5 of [HTTP]. trailer-section = *( field-line CRLF ) A recipient that removes the chunked coding from a message MAY selectively retain or discard the received trailer fields.
```

"RFC 1945" section "3.6.1" says:

```text
HTTP applications must accept CRLF, bare CR, and bare LF as being representative of a line break in text media received via HTTP.
```

"RFC 1945" section "3.6.2" says:

```text
The multipart types registered by IANA [15] do not have any special meaning for HTTP/1.0, though user agents may need to understand each type in order to correctly interpret the purpose of each body-part.
```

"RFC 1945" section "7.2.2" says:

```text
Closing the connection cannot be used to indicate the end of a request body, since it leaves no possibility for the server to send back a response.
```

"RFC 1945" section "10.1" says:

```text
The Allow header field is not permitted in a request using the POST method, and thus should be ignored if it is received as part of a POST entity.
```

"RFC 3875" section "3.1" says:

```text
The server MAY also function in a 'non-transparent' manner, modifying the request or response in order to provide some additional service, such as media type transformation or protocol reduction.
```

"RFC 3875" section "3.1" says:

```text
The server MUST perform translations and protocol conversions on the client request data required by this specification.
```

"RFC 3875" section "4.2" says:

```text
The server MUST make at least that many bytes available for the script to read.
```

"RFC 3875" section "4.2" says:

```text
The server MAY signal an end-of-file condition after CONTENT_LENGTH bytes have been read or it MAY supply extension data.
```

"RFC 3875" section "4.2" says:

```text
For non-parsed header (NPH) scripts (section 5), the server SHOULD attempt to ensure that the data supplied to the script is precisely as supplied by the client and is unaltered by the server.
```

"RFC 3875" section "4.2" says:

```text
It MAY also remove content-codings from the message-body.
```

"RFC 2119" section "5" says:

```text
An implementation which does not include a particular option MUST be prepared to interoperate with another implementation which does include the option, though perhaps with reduced functionality.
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

"RFC 3986" section "3.1" says:

```text
An implementation should accept uppercase letters as equivalent to lowercase in scheme names (e.g., allow "HTTP" as well as "http") for the sake of robustness but should only produce lowercase scheme names for consistency. scheme = ALPHA *( ALPHA / DIGIT / "+" / "-" / "." ) Individual schemes are not specified by this document.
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

"Rack SPEC" section "rack.url_scheme" says:

```text
For example, if a client makes a request to a reverse proxy over HTTPS, but the connection between the reverse proxy and the server is over plain HTTP, the reverse proxy should set rack.url_scheme to http.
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

"RFC 3875" section "4.1.14" says:

```text
The SERVER_NAME variable MUST be set to the name of the server host to which the client request is directed.
```

"Rack SPEC" section "CGI Variables" says:

```text
The environment is required to include these variables, adopted from The Common Gateway Interface (CGI), except when they'd be empty, but see below.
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

"RFC 3875" section "4.1.15" says:

```text
SERVER_PORT = server-port server-port = 1*digit Note that this variable MUST be set, even if the port is the default port for the scheme and could otherwise be omitted from a URI.
```

"Rack SPEC" section "CGI Variables" says:

```text
The environment is required to include these variables, adopted from The Common Gateway Interface (CGI), except when they'd be empty, but see below.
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

"Rack SPEC" section "The Input Stream" says:

```text
The input stream must respond to gets, each, and read: gets must be called without arguments and return a String, or nil on EOF (end-of-file). read behaves like IO#read.
```

"Rack SPEC" section "The Input Stream" says:

```text
If buffer is given, then the read data will be placed into buffer instead of a newly created String. each must be called without arguments and only yield String values. close can be called on the input stream to indicate that any remaining input is not needed.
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

"Rack SPEC" section "Early Hints" says:

```text
If rack.early_hints is present, it must respond to call.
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

"Rack SPEC" section "PATH_INFO" says:

```text
Otherwise, PATH_INFO must start with a / and must not include a fragment part starting with # (origin-form).
```

"RFC 3986" section "3.4" says:

```text
The query component is indicated by the first question mark ("?") character and terminated by a number sign ("#") character or by the end of the URI. query = *( pchar / "/" / "?" ) The characters slash ("/") and question mark ("?") may represent data within the query component.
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

## RACK-PATH-INFO-RESTRICTED

Requirement "RACK-PATH-INFO-RESTRICTED".

It is a "rack" requirement at the "should" level.

"RFC 3875" section "4.1.5" says:

```text
The server MAY impose restrictions and limitations on what values it permits for PATH_INFO, and MAY reject the request with an error if it encounters any values considered objectionable.
```

"RFC 3875" section "4.1.5" says:

```text
That MAY include any requests that would result in an encoded "/" being decoded into PATH_INFO, as this might represent a loss of information to the script.
```

"RFC 3986" section "7.3" says:

```text
Note, however, that the "%00" percent-encoding (NUL) may require special handling and should be rejected if the application is not expecting to receive raw data within a component.
```

Rack Proof enforces:

```text
A request whose path holds an encoded slash (%2F), a dot-segment (. or .., also percent-encoded) or an encoded control octet may be refused with an error status as a value the server finds objectionable. Otherwise it is delivered like any other request.
```

It is formalized by the Lean definition "RackProof.Rack.objectionablePath".

It is formalized by the Lean definition "RackProof.Rack.decide".

A client sends these octets:

```text
GET /a/../b HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## RACK-ENV-CONTENT-LENGTH-PRESENCE

Requirement "RACK-ENV-CONTENT-LENGTH-PRESENCE".

It is a "rack" requirement at the "must" level.

"RFC 3875" section "4.1.2" says:

```text
CONTENT_LENGTH = "" | 1*digit The server MUST set this meta-variable if and only if the request is accompanied by a message-body entity.
```

"Rack SPEC" section "CGI Variables" says:

```text
The environment is required to include these variables, adopted from The Common Gateway Interface (CGI), except when they'd be empty, but see below.
```

"Rack SPEC" section "CONTENT_LENGTH" says:

```text
It must consist of digits only.
```

Rack Proof enforces:

```text
A request with neither Content-Length nor Transfer-Encoding has no body, so CONTENT_LENGTH is absent (or empty, which RFC 3875 treats as unset).
```

It is formalized by the Lean definition "RackProof.Rack.frame".

It is formalized by the Lean definition "RackProof.Rack.expectations".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## RACK-ENV-CGI-STRING-VALUES

Requirement "RACK-ENV-CGI-STRING-VALUES".

It is a "rack" requirement at the "must" level.

"RFC 3875" section "4.1.18" says:

```text
The server MUST, if necessary, change the representation of the data (for example, the character set) to be appropriate for a CGI meta-variable.
```

"Rack SPEC" section "CGI Variables" says:

```text
The CGI keys (named without a period) must have String values and are reserved for the Rack specification.
```

Rack Proof enforces:

```text
Every environment key without a period holds a String. The probe application records whether that holds for every such key.
```

It is formalized by the Lean definition "RackProof.Rack.environmentFacts".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## RACK-ENV-OWN-KEYS-DOTTED

Requirement "RACK-ENV-OWN-KEYS-DOTTED".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "CGI Variables" says:

```text
The keys must contain at least one dot, and should be prefixed uniquely.
```

Rack Proof enforces:

```text
Every environment key without a period is a CGI variable: one RFC 3875 defines (AUTH_TYPE, CONTENT_LENGTH, CONTENT_TYPE, GATEWAY_INTERFACE, PATH_INFO, PATH_TRANSLATED, QUERY_STRING, REMOTE_ADDR, REMOTE_HOST, REMOTE_IDENT, REMOTE_USER, REQUEST_METHOD, SCRIPT_NAME, SERVER_NAME, SERVER_PORT, SERVER_PROTOCOL, SERVER_SOFTWARE) or an HTTP_ variable. A server's own keys contain a period.
```

It is formalized by the Lean definition "RackProof.Rack.cgiVariables".

It is formalized by the Lean definition "RackProof.Rack.environmentFacts".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

The probe application reports the keys without a period; the oracle emits the names RFC 3875 defines as a regular expression, which the harness only applies.

## RACK-ENV-LOGGER

Requirement "RACK-ENV-LOGGER".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "rack.logger" says:

```text
The logger must implement: info(message, &block), debug(message, &block), warn(message, &block), error(message, &block), fatal(message, &block).
```

Rack Proof enforces:

```text
When the environment has rack.logger, it responds to info, debug, warn, error and fatal.
```

It is formalized by the Lean definition "RackProof.Rack.environmentFacts".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

## RACK-RESPONSE-RACK-HEADERS-HIDDEN

Requirement "RACK-RESPONSE-RACK-HEADERS-HIDDEN".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "The Headers" says:

```text
Special headers starting rack. are for communicating with the server, and must not be sent back to the client.
```

Rack Proof enforces:

```text
No response carries a field whose name starts with rack.: those headers are for the server.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## RACK-RESPONSE-CONTENT-TYPE-NOT-ADDED

Requirement "RACK-RESPONSE-CONTENT-TYPE-NOT-ADDED".

It is a "rack" requirement at the "should" level.

"RFC 3875" section "6.3.1" says:

```text
If it fails to do so, the server SHOULD NOT attempt to determine the correct content type.
```

Rack Proof enforces:

```text
When the application returns content and no content-type header, the response carries no Content-Type: the server does not guess one.
```

It is formalized by the Lean definition "RackProof.Rack.judgeWritten".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The oracle cites it.

Every verdict lists this requirement among its response rules: the harness hands each response the server writes, with the request it answers, to the oracle, which judges it as written.

## RACK-BODY-CLOSED

Requirement "RACK-BODY-CLOSED".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "The Body" says:

```text
The Body must either be consumed or returned.
```

"Rack SPEC" section "The Body" says:

```text
Then, if the Body responds to close, it must be called to release any resources associated with the generation of the body.
```

"Rack SPEC" section "The Body" says:

```text
In other words, close must always be called at least once; typically after the web server has sent the response to the client, but also in cases where the Rack application makes internal/virtual requests and discards the response.
```

Rack Proof enforces:

```text
When the application returns a body that responds to close, the server calls close on it once it is done with the body. The probe's Enumerable and Streaming bodies report the calls they receive.
```

It is formalized by the Lean definition "RackProof.Rack.bodyFacts".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The application returns a "enumerable" body.

The oracle cites it.

The probe's Enumerable and Streaming bodies record each call the server makes and report them when the server closes the body; a body never closed reports nothing.

## RACK-BODY-EACH-ONCE

Requirement "RACK-BODY-EACH-ONCE".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "Enumerable Body" says:

```text
The Enumerable Body must respond to each, which must only be called once, must not be called after being closed, and must only yield String values.
```

Rack Proof enforces:

```text
The server calls each on an Enumerable Body once, and not after close: the body reports each, then close.
```

It is formalized by the Lean definition "RackProof.Rack.bodyFacts".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The application returns a "enumerable" body.

The oracle cites it.

## RACK-BODY-EACH-PREFERRED

Requirement "RACK-BODY-EACH-PREFERRED".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "The Body" says:

```text
A Body that responds to both each and call must be treated as an Enumerable Body, not a Streaming Body.
```

"Rack SPEC" section "The Body" says:

```text
If it responds to each, you must call each and not call.
```

Rack Proof enforces:

```text
A body that responds to both each and call is treated as an Enumerable Body: the server calls each and never call.
```

It is formalized by the Lean definition "RackProof.Rack.bodyFacts".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The application returns a "each_and_call" body.

The oracle cites it.

## RACK-BODY-NOT-CONSUMED-AFTER-CLOSE

Requirement "RACK-BODY-NOT-CONSUMED-AFTER-CLOSE".

It is a "rack" requirement at the "should" level.

"Rack SPEC" section "The Body" says:

```text
After calling close, the Body is considered closed and should not be consumed again.
```

Rack Proof enforces:

```text
After the server calls close on a body it calls neither each nor call on it.
```

It is formalized by the Lean definition "RackProof.Rack.bodyFacts".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The application returns a "enumerable" body.

The oracle cites it.

## RACK-STREAMING-BODY-CALL

Requirement "RACK-STREAMING-BODY-CALL".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "Streaming Body" says:

```text
The Streaming Body must respond to call, which must only be called once, must not be called after being closed, and accept a stream argument.
```

Rack Proof enforces:

```text
The server calls a Streaming Body's call once, with one argument, the stream, and not after close.
```

It is formalized by the Lean definition "RackProof.Rack.bodyFacts".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The application returns a "streaming" body.

The oracle cites it.

## RACK-STREAMING-BODY-STREAM

Requirement "RACK-STREAMING-BODY-STREAM".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "Streaming Body" says:

```text
The stream argument must respond to: read, write, <<, flush, close, close_read, close_write, and +closed?+.
```

"Rack SPEC" section "Streaming Body" says:

```text
Servers may simply pass on real IO objects to the Streaming Body.
```

Rack Proof enforces:

```text
The stream a server passes to a Streaming Body responds to read, write, <<, flush, close, close_read, close_write and closed?.
```

It is formalized by the Lean definition "RackProof.Rack.bodyFacts".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The application returns a "streaming" body.

The oracle cites it.

## RACK-STREAMING-BODY-WRITE

Requirement "RACK-STREAMING-BODY-WRITE".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "Streaming Body" says:

```text
The semantics of these IO methods must be a best effort match to those of a normal Ruby IO or Socket object, using standard arguments and raising standard exceptions.
```

Rack Proof enforces:

```text
The octets a Streaming Body writes to the stream reach the client, in order, as the content of the response, framed for that response.
```

It is formalized by the Lean definition "RackProof.Rack.respond".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The application returns a "streaming" body.

The oracle cites it.

## RACK-FULL-HIJACK

Requirement "RACK-FULL-HIJACK".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "Full Hijack" says:

```text
If rack.hijack is present in env, it must respond to call and return an IO object which can be used to read and write to the underlying connection using HTTP/1 semantics and formatting.
```

Rack Proof enforces:

```text
When the environment offers rack.hijack and the application calls it, the call returns an IO on the client's connection: the octets the application writes to it are exactly what the client receives, and the server writes nothing of its own on that connection afterwards.
```

It is formalized by the Lean definition "RackProof.Rack.respond".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The application returns a "hijack_full" body.

The oracle cites it.

Hijacking is optional: a server that does not offer rack.hijack serves the application's fallback response, and the oracle lists both.

## RACK-PARTIAL-HIJACK

Requirement "RACK-PARTIAL-HIJACK".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "Partial Hijack" says:

```text
Servers must ignore the body part of the response tuple when the rack.hijack response header is present.
```

Rack Proof enforces:

```text
When the environment offers hijacking and the application returns a rack.hijack response header with a body, the server sends the status and headers, then hands the connection to the callable and ignores the body: the client receives what the callable writes, not the body.
```

It is formalized by the Lean definition "RackProof.Rack.respond".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The application returns a "hijack_partial" body.

The oracle cites it.

Hijacking is optional: a server that does not offer it serves the application's fallback response, and the oracle lists both.

## RACK-RESPONSE-FINISHED

Requirement "RACK-RESPONSE-FINISHED".

It is a "rack" requirement at the "must" level.

"Rack SPEC" section "rack.response_finished" says:

```text
The callables are called with environment, status, headers, error arguments and should not raise any exceptions.
```

Rack Proof enforces:

```text
When the environment has rack.response_finished, each callable the application appends to it is called once after the response, with four arguments: the environment, the status, the headers and the error.
```

It is formalized by the Lean definition "RackProof.Rack.bodyFacts".

A client sends these octets:

```text
GET / HTTP/1.1\r\nHost: example.com\r\n\r\n
```

The application appends a callable to rack.response_finished.

The oracle cites it.

## RACK-RESPONSE-PROTOCOL-UPGRADE

Requirement "RACK-RESPONSE-PROTOCOL-UPGRADE".

It is a "rack" requirement at the "should" level.

"Rack SPEC" section "The rack.protocol Header" says:

```text
Setting this value informs the server that it should perform a connection upgrade.
```

Rack Proof enforces:

```text
When the environment offers a protocol in rack.protocol and the application returns a rack.protocol header naming it, the server switches: it answers 101 (Switching Protocols) with an Upgrade field naming the protocol. Answering with the application's own status instead goes against the recommendation.
```

It is formalized by the Lean definition "RackProof.Rack.respond".

A client sends these octets:

```text
GET /chat HTTP/1.1\r\nHost: example.com\r\nConnection: upgrade\r\nUpgrade: websocket\r\n\r\n
```

The application asks to switch to "websocket".

The oracle cites it.

A server that does not offer the protocol in rack.protocol is not asked to switch.
