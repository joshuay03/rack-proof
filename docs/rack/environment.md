# Rack Environment

Rules for the Rack 3 `env` hash passed to the application: CGI variables, `HTTP_*` header mapping, `rack.*` keys, string encodings, `rack.input` and `rack.errors`, and server extension keys.

## RACK-ENV-HASH

*MUST · Rack SPEC §The Request Environment*

> The environment must be an unfrozen Hash.

> All environment keys must be strings.

## RACK-ENV-REQUEST-METHOD

*MUST · Rack SPEC §REQUEST_METHOD, RFC 9112 §3.1, Rack SPEC §CGI Variables, RFC 9110 §9.1, RFC 9110 §2.4, RFC 9110 §8.7, RFC 3875 §3.1, RFC 3875 §4.1, RFC 3875 §4.1.12*

> The HTTP request method, such as "GET" or "POST". This cannot ever be an empty string, and so is always required.

> The request method is case-sensitive.

> The environment is required to include these variables, adopted from The Common Gateway Interface (CGI), except when they'd be empty, but see below.

> This specification defines a number of standardized methods that are commonly used in HTTP, as outlined by the following table. +=========+============================================+=========+ | Method | Description | Section | | Name | | | +=========+============================================+=========+ | GET | Transfer a current representation of the | 9.3.1 | | | target resource. | | +---------+--------------------------------------------+---------+ | HEAD | Same as GET, but do not transfer the | 9.3.2 | | | response content. | | +---------+--------------------------------------------+---------+ | POST | Perform resource-specific processing on | 9.3.3 | | | the request content. | | +---------+--------------------------------------------+---------+ | PUT | Replace all current representations of the | 9.3.4 | | | target resource with the request content. | | +---------+--------------------------------------------+---------+ | DELETE | Remove all current representations of the | 9.3.5 | | | target resource. | | +---------+--------------------------------------------+---------+ | CONNECT | Establish a tunnel to the server | 9.3.6 | | | identified by the target resource. | | +---------+--------------------------------------------+---------+ | OPTIONS | Describe the communication options for the | 9.3.7 | | | target resource. | | +---------+--------------------------------------------+---------+ | TRACE | Perform a message loop-back test along the | 9.3.8 | | | path to the target resource. | | +---------+--------------------------------------------+---------+ Table 4 All general-purpose servers MUST support the methods GET and HEAD.

> A recipient MUST interpret a received protocol element according to the semantics defined for it by this specification, including extensions to this specification, unless the recipient has determined (through experience or configuration) that the sender incorrectly implements what is implied by those semantics.

> However, an origin server MUST NOT use such context information to alter the request semantics.

> The server MUST perform translations and protocol conversions on the client request data required by this specification.

> Meta-variable values MUST be considered case-sensitive except as noted otherwise.

> The representation of the characters in the meta-variables is system-defined; the server MUST convert values to that representation.

> The REQUEST_METHOD meta-variable MUST be set to the method which should be used by the script to process the request, as described in section 4.3.

## RACK-METHOD-FAITHFUL

*MUST · RFC 9112 §3.1, Rack SPEC §REQUEST_METHOD, RFC 9110 §9.1, RFC 3875 §4.3.4, RFC 9110 §9.3.6, RFC 3875 §4.1.12*

> The request method is case-sensitive.

> The HTTP request method, such as "GET" or "POST". This cannot ever be an empty string, and so is always required.

> An origin server that receives a request method that is unrecognized or not implemented SHOULD respond with the 501 (Not Implemented) status code.

> The server MAY decide that some methods are not appropriate or permitted for a script, and may handle the methods itself or return an error to the client.

> All other methods are OPTIONAL.

> An origin server MAY accept a CONNECT request, but most origin servers do not implement CONNECT.

> The REQUEST_METHOD meta-variable MUST be set to the method which should be used by the script to process the request, as described in section 4.3.

## RACK-ENV-SCRIPT-NAME

*MUST · Rack SPEC §SCRIPT_NAME, Rack SPEC §CGI Variables, RFC 3875 §3.3, RFC 3875 §4.1.13*

> The initial portion of the request URL's path that corresponds to the application object, so that the application knows its virtual location. This may be an empty string, if the application corresponds to the root of the server.

> The environment is required to include these variables, adopted from The Common Gateway Interface (CGI), except when they'd be empty, but see below.

> In addition, SCRIPT_NAME MUST not be /, but instead be empty, and one of SCRIPT_NAME or PATH_INFO must be set, e.g. PATH_INFO can be / if SCRIPT_NAME is empty.

> MAY preserve the URI in the particular client request; or 2. it MAY select a canonical URI from the set of possible values for each script; or 3. it can implement any other selection of URI from the set.

> This MUST have the property that if the client had accessed this URI instead, then the script would have been executed with the same values for the SCRIPT_NAME, PATH_INFO and QUERY_STRING meta-variables.

> The SCRIPT_NAME variable MUST be set to a URI path (not URL-encoded) which could identify the CGI script (rather than the script's output).

> If non-empty, the string must start with /, but should not end with /.

## RACK-ENV-PATH-INFO

*MUST · Rack SPEC §PATH_INFO, RFC 3986 §3.2, RFC 9110 §2.4, RFC 9110 §8.7, RFC 1945 §5.1.2, RFC 3875 §2.3, RFC 3875 §3.1, RFC 3875 §3.3, RFC 3875 §4.1, RFC 3875 §4.1.5, RFC 3986 §2.2, RFC 3986 §2.4, RFC 3986 §3, RFC 3986 §7.3*

> The remainder of the request URL's "path", designating the virtual "location" of the request's target within the application. This may be an empty string, if the request URL targets the application root and does not have a trailing slash. This value may be percent-encoded when originating from a URL.

> Otherwise, PATH_INFO must start with a / and must not include a fragment part starting with # (origin-form).

> The authority component is preceded by a double slash ("//") and is terminated by the next slash ("/"), question mark ("?"), or number sign ("#") character, or by the end of the URI. authority = [ userinfo "@" ] host [ ":" port ] URI producers and normalizers should omit the ":" delimiter that separates host from port if the port component is empty.

> A recipient MUST interpret a received protocol element according to the semantics defined for it by this specification, including extensions to this specification, unless the recipient has determined (through experience or configuration) that the sender incorrectly implements what is implied by those semantics.

> However, an origin server MUST NOT use such context information to alter the request semantics.

> The Request-URI is transmitted as an encoded string, where some characters may be escaped using the "% HEX HEX" encoding defined by RFC 1738 [4].

> In any particular context, a sub-set of these characters will be reserved; the other characters from this set MUST NOT be encoded when a string is URL-encoded in that context.

> The server MUST perform translations and protocol conversions on the client request data required by this specification.

> MAY preserve the URI in the particular client request; or 2. it MAY select a canonical URI from the set of possible values for each script; or 3. it can implement any other selection of URI from the set.

> This MUST have the property that if the client had accessed this URI instead, then the script would have been executed with the same values for the SCRIPT_NAME, PATH_INFO and QUERY_STRING meta-variables.

> Meta-variable values MUST be considered case-sensitive except as noted otherwise.

> The representation of the characters in the meta-variables is system-defined; the server MUST convert values to that representation.

> PATH_INFO = "" | ( "/" path ) path = lsegment *( "/" lsegment ) lsegment = *lchar lchar = <any TEXT or CTL except "/"> The value is considered case-sensitive and the server MUST preserve the case of the path as presented in the request URI.

> If a reserved character is found in a URI component and no delimiting role is known for that character, then it must be interpreted as representing the data octet corresponding to that character's encoding in US-ASCII.

> When a URI is dereferenced, the components and subcomponents significant to the scheme-specific dereferencing process (if any) must be parsed and separated before the percent-encoded octets within those components can be safely decoded, as otherwise the data may be mistaken for component delimiters.

> Implementations must not percent-encode or decode the same string more than once, as decoding an already decoded string might lead to misinterpreting a percent data octet as the beginning of a percent-encoding, or vice versa in the case of percent-encoding an already percent-encoded string.

> URI = scheme ":" hier-part [ "?" query ] [ "#" fragment ] hier-part = "//" authority path-abempty / path-absolute / path-rootless / path-empty The scheme and path components are required, though the path may be empty (no characters).

> When authority is present, the path must either be empty or begin with a slash ("/") character.

> If a URI contains an authority component, then the path component must either be empty or begin with a slash ("/") character.

> Applications must split the URI into its components and subcomponents prior to decoding the octets, as otherwise the decoded octets might be mistaken for delimiters.

> CONNECT and OPTIONS requests must not have PATH_INFO set to a URI (absolute-form).

## RACK-PATH-INFO-FORM

*MUST · Rack SPEC §PATH_INFO, RFC 3986 §3.4*

> The PATH_INFO, if provided, must be a valid request target or an empty string, as defined by RFC9110. Only OPTIONS requests may have PATH_INFO set to * (asterisk-form). Only CONNECT requests may have PATH_INFO set to an authority (authority-form).

> Otherwise, PATH_INFO must start with a / and must not include a fragment part starting with # (origin-form).

> The query component is indicated by the first question mark ("?") character and terminated by a number sign ("#") character or by the end of the URI. query = *( pchar / "/" / "?" ) The characters slash ("/") and question mark ("?") may represent data within the query component.

## RACK-PATH-INFO-RESTRICTED

*SHOULD · RFC 3875 §4.1.5, RFC 3986 §7.3*

> The server MAY impose restrictions and limitations on what values it permits for PATH_INFO, and MAY reject the request with an error if it encounters any values considered objectionable.

> That MAY include any requests that would result in an encoded "/" being decoded into PATH_INFO, as this might represent a loss of information to the script.

> Note, however, that the "%00" percent-encoding (NUL) may require special handling and should be rejected if the application is not expecting to receive raw data within a component.

## RACK-OPTIONS-ASTERISK

*MUST · RFC 9112 §3.2.4, Rack SPEC §PATH_INFO*

> The "asterisk-form" of request-target is only used for a server-wide OPTIONS request (Section 9.3.7 of [HTTP]).

> Only OPTIONS requests may have PATH_INFO set to * (asterisk-form).

## RACK-ENV-QUERY-STRING

*MUST · Rack SPEC §QUERY_STRING, RFC 3986 §3.4, RFC 3986 §3.2, RFC 9110 §2.4, RFC 9110 §8.7, RFC 3875 §2.3, RFC 3875 §3.1, RFC 3875 §3.3, RFC 3875 §4.1, RFC 3875 §4.1.7, RFC 3986 §2.2, RFC 3986 §2.4, RFC 3986 §7.3*

> The portion of the request URL that follows the ?, if any. May be empty, but is always required!

> The query component is indicated by the first question mark ("?") character and terminated by a number sign ("#") character or by the end of the URI. query = *( pchar / "/" / "?" ) The characters slash ("/") and question mark ("?") may represent data within the query component.

> The authority component is preceded by a double slash ("//") and is terminated by the next slash ("/"), question mark ("?"), or number sign ("#") character, or by the end of the URI. authority = [ userinfo "@" ] host [ ":" port ] URI producers and normalizers should omit the ":" delimiter that separates host from port if the port component is empty.

> A recipient MUST interpret a received protocol element according to the semantics defined for it by this specification, including extensions to this specification, unless the recipient has determined (through experience or configuration) that the sender incorrectly implements what is implied by those semantics.

> However, an origin server MUST NOT use such context information to alter the request semantics.

> In any particular context, a sub-set of these characters will be reserved; the other characters from this set MUST NOT be encoded when a string is URL-encoded in that context.

> The server MUST perform translations and protocol conversions on the client request data required by this specification.

> This MUST have the property that if the client had accessed this URI instead, then the script would have been executed with the same values for the SCRIPT_NAME, PATH_INFO and QUERY_STRING meta-variables.

> Meta-variable values MUST be considered case-sensitive except as noted otherwise.

> The representation of the characters in the meta-variables is system-defined; the server MUST convert values to that representation.

> The server MUST set this variable; if the Script-URI does not include a query component, the QUERY_STRING MUST be defined as an empty string ("").

> If a reserved character is found in a URI component and no delimiting role is known for that character, then it must be interpreted as representing the data octet corresponding to that character's encoding in US-ASCII.

> When a URI is dereferenced, the components and subcomponents significant to the scheme-specific dereferencing process (if any) must be parsed and separated before the percent-encoded octets within those components can be safely decoded, as otherwise the data may be mistaken for component delimiters.

> Implementations must not percent-encode or decode the same string more than once, as decoding an already decoded string might lead to misinterpreting a percent data octet as the beginning of a percent-encoding, or vice versa in the case of percent-encoding an already percent-encoded string.

> Applications must split the URI into its components and subcomponents prior to decoding the octets, as otherwise the decoded octets might be mistaken for delimiters.

## RACK-ENV-SERVER-PROTOCOL

*MUST · Rack SPEC §SERVER_PROTOCOL, RFC 9110 §2.4, RFC 3875 §3.1, RFC 3875 §4.1, RFC 3875 §4.1.16*

> The HTTP version used for the request. It must match the regular expression HTTP\/\d(\.\d)?.

> A recipient MUST interpret a received protocol element according to the semantics defined for it by this specification, including extensions to this specification, unless the recipient has determined (through experience or configuration) that the sender incorrectly implements what is implied by those semantics.

> The server MUST perform translations and protocol conversions on the client request data required by this specification.

> Meta-variable values MUST be considered case-sensitive except as noted otherwise.

> The representation of the characters in the meta-variables is system-defined; the server MUST convert values to that representation.

> The SERVER_PROTOCOL variable MUST be set to the name and version of the application protocol used for this CGI request.

> This MAY differ from the protocol version used by the server in its communication with the client.

> A well-known value for SERVER_PROTOCOL which the server MAY use is "INCLUDED", which signals that the current document is being included as part of a composite document, rather than being the direct target of the client request.

## RACK-SERVER-NAME

*MUST · Rack SPEC §SERVER_NAME, RFC 3875 §4.1.14, Rack SPEC §CGI Variables*

> Must be a valid host, as defined by RFC3986.

> The SERVER_NAME variable MUST be set to the name of the server host to which the client request is directed.

> The environment is required to include these variables, adopted from The Common Gateway Interface (CGI), except when they'd be empty, but see below.

## RACK-SERVER-PORT

*MUST · Rack SPEC §SERVER_PORT, RFC 3875 §4.1.15, Rack SPEC §CGI Variables*

> It must consist of digits only.

> SERVER_PORT = server-port server-port = 1*digit Note that this variable MUST be set, even if the port is the default port for the scheme and could otherwise be omitted from a URI.

> The environment is required to include these variables, adopted from The Common Gateway Interface (CGI), except when they'd be empty, but see below.

## RACK-URL-SCHEME

*MUST · Rack SPEC §rack.url_scheme, RFC 3986 §3.1*

> The URL scheme, which must be one of http, https, ws or wss. This can never be an empty string, and so is always required.

> An implementation should accept uppercase letters as equivalent to lowercase in scheme names (e.g., allow "HTTP" as well as "http") for the sake of robustness but should only produce lowercase scheme names for consistency. scheme = ALPHA *( ALPHA / DIGIT / "+" / "-" / "." ) Individual schemes are not specified by this document.

## RACK-URL-SCHEME-LAST-HOP

*SHOULD · Rack SPEC §rack.url_scheme*

> The scheme should be set according to the last hop.

> For example, if a client makes a request to a reverse proxy over HTTPS, but the connection between the reverse proxy and the server is over plain HTTP, the reverse proxy should set rack.url_scheme to http.

## RACK-ENV-HTTP-FIELDS

*MUST · Rack SPEC §HTTP_ Headers, RFC 3875 §4.1.18, RFC 9112 §5.1, RFC 9110 §5.3, RFC 9110 §2.4, RFC 9110 §5.5, RFC 9110 §7.6.2, RFC 9110 §7.8, RFC 9110 §14.1.2, RFC 9112 §2.2, RFC 1945 §2.2, RFC 1945 §4.2, RFC 1945 §10.12, RFC 3875 §3.1, RFC 3875 §4.1, RFC 6455 §9.1, RFC 6455 §11.3.2, RFC 6455 §11.3.4, RFC 6265 §5.4*

> Unless specified above, the environment can contain any number of additional headers, each starting with HTTP_.

> If multiple header fields with the same field-name are received then the server MUST rewrite them as a single value having the same semantics.

> The field line value does not include that leading or trailing whitespace: OWS occurring before the first non-whitespace octet of the field line value, or after the last non-whitespace octet of the field line value, is excluded by parsers when extracting the field line value from a field line.

> A recipient MAY combine multiple field lines within a field section that have the same field name into one field line, without changing the semantics of the message, by appending each subsequent field line value to the initial field line value in order, separated by a comma (",") and optional whitespace (OWS, defined in Section 5.6.3).

> A recipient MUST interpret a received protocol element according to the semantics defined for it by this specification, including extensions to this specification, unless the recipient has determined (through experience or configuration) that the sender incorrectly implements what is implied by those semantics.

> When a specific version of HTTP allows such whitespace to appear in a message, a field parsing implementation MUST exclude such whitespace prior to evaluating the field value.

> A recipient SHOULD treat other allowed octets in field content (i.e., obs-text) as opaque data.

> A recipient MAY ignore a Max-Forwards header field received with any other request methods.

> A server MAY ignore a received Upgrade header field if it wishes to continue using the current protocol on that connection.

> Since there is no predefined limit to the length of content, recipients MUST anticipate potentially large decimal numerals and prevent parsing errors due to integer conversion overflows.

> A recipient MUST parse an HTTP message as a sequence of octets in an encoding that is a superset of US-ASCII [USASCII].

> Words of *TEXT may contain octets from character sets other than US-ASCII.

> It must be possible to combine the multiple header fields into one "field-name: field-value" pair, without changing the semantics of the message, by appending each subsequent field-value to the first, each separated by a comma.

> It is not possible to specify a pragma for a specific recipient; however, any pragma directive not relevant to a recipient should be ignored by that recipient.

> The server MAY also function in a 'non-transparent' manner, modifying the request or response in order to provide some additional service, such as media type transformation or protocol reduction.

> The server MUST perform translations and protocol conversions on the client request data required by this specification.

> Meta-variable values MUST be considered case-sensitive except as noted otherwise.

> The representation of the characters in the meta-variables is system-defined; the server MUST convert values to that representation.

> The server SHOULD set meta-variables specific to the protocol and scheme for the request.

> Note that like other HTTP header fields, this header field MAY be split or combined across multiple lines.

> The |Sec-WebSocket-Extensions| header field MAY appear multiple times in an HTTP request (which is logically the same as a single |Sec-WebSocket-Extensions| header field that contains all values.

> The |Sec-WebSocket-Protocol| header field MAY appear multiple times in an HTTP request (which is logically the same as a single |Sec-WebSocket-Protocol| header field that contains all values).

> If there is an unprocessed cookie in the cookie-list, output the characters %x3B and %x20 ("; ").

## RACK-ENV-HTTP-CORRESPONDENCE

*SHOULD · Rack SPEC §HTTP_ Headers, RFC 9110 §5.1, RFC 1945 §7.1, RFC 3875 §4.1.18*

> The presence or absence of these variables should correspond with the presence or absence of the appropriate HTTP header in the request, and those headers have no specific interpretation or validation by the Rack specification.

> Other recipients SHOULD ignore unrecognized header and trailer fields.

> Unrecognized header fields should be ignored by the recipient and forwarded by proxies.

> The server SHOULD set meta-variables specific to the protocol and scheme for the request.

## RACK-FIELD-REPEATED-SINGLETON

*MUST · RFC 3875 §4.1.18, RFC 9110 §5.3, RFC 6455 §11.3.1, RFC 6455 §11.3.5*

> If multiple header fields with the same field-name are received then the server MUST rewrite them as a single value having the same semantics.

> a sender MUST NOT generate multiple field lines with the same name in a message (whether in the headers or trailers) or append a field line when a field line of the same name already exists in the message, unless that field's definition allows multiple field line values to be recombined as a comma-separated list

> The |Sec-WebSocket-Key| header field MUST NOT appear more than once in an HTTP request.

> However, the |Sec-WebSocket-Version| header field MUST NOT appear more than once in an HTTP request.

## RACK-ENV-CONTENT-FIELDS

*MUST · Rack SPEC §HTTP_ Headers, Rack SPEC §CONTENT_LENGTH, RFC 3875 §4.1.3, RFC 9112 §6.1, RFC 9110 §2.4, RFC 9110 §5.5, RFC 9110 §8.3.1, RFC 1945 §3.6, RFC 3875 §3.1, RFC 3875 §4.1, RFC 3875 §4.2*

> Instead, the keys CONTENT_TYPE and CONTENT_LENGTH must be used.

> The length of the request body, if any. It must consist of digits only.

> The server MUST set this meta-variable if an HTTP Content-Type field is present in the client request header.

> If the server receives a request with an attached entity but no Content-Type header field, it MAY attempt to determine the correct content type, otherwise it should omit this meta-variable.

> Any recipient along the request/response chain MAY decode the received transfer coding(s) or apply additional transfer coding(s) to the message body, assuming that corresponding changes are made to the Transfer-Encoding field value.

> A recipient MUST interpret a received protocol element according to the semantics defined for it by this specification, including extensions to this specification, unless the recipient has determined (through experience or configuration) that the sender incorrectly implements what is implied by those semantics.

> When a specific version of HTTP allows such whitespace to appear in a message, a field parsing implementation MUST exclude such whitespace prior to evaluating the field value.

> The type/subtype MAY be followed by semicolon-delimited parameters (Section 5.6.6) in the form of name/value pairs.

> HTTP uses Internet Media Types [13] in the Content-Type header field (Section 10.5) in order to provide open and extensible data typing. media-type = type "/" subtype *( ";" parameter ) type = token subtype = token Parameters may follow the type/subtype in the form of attribute/value pairs. parameter = attribute "=" value attribute = token value = token | quoted-string The type, subtype, and parameter attribute names are case-insensitive.

> The server MUST perform translations and protocol conversions on the client request data required by this specification.

> Meta-variable values MUST be considered case-sensitive except as noted otherwise.

> The representation of the characters in the meta-variables is system-defined; the server MUST convert values to that representation.

> The server MUST make at least that many bytes available for the script to read.

## RACK-ENV-CONTENT-LENGTH-PRESENCE

*MUST · RFC 3875 §4.1.2, Rack SPEC §CGI Variables, Rack SPEC §CONTENT_LENGTH*

> CONTENT_LENGTH = "" | 1*digit The server MUST set this meta-variable if and only if the request is accompanied by a message-body entity.

> The environment is required to include these variables, adopted from The Common Gateway Interface (CGI), except when they'd be empty, but see below.

> It must consist of digits only.

## RACK-ENV-NO-HTTP-CONTENT

*MUST · Rack SPEC §HTTP_ Headers, RFC 3875 §3.1*

> For compatibility with the CGI specifiction, the environment must not contain the keys HTTP_CONTENT_TYPE or HTTP_CONTENT_LENGTH.

> The server MUST perform translations and protocol conversions on the client request data required by this specification.

## RACK-CGI-BINARY

*SHOULD · Rack SPEC §CGI Variables*

> If the values for CGI keys contain non-ASCII characters, they should use ASCII-8BIT encoding.

## RACK-ENV-CGI-STRING-VALUES

*MUST · RFC 3875 §4.1.18, Rack SPEC §CGI Variables*

> The server MUST, if necessary, change the representation of the data (for example, the character set) to be appropriate for a CGI meta-variable.

> The CGI keys (named without a period) must have String values and are reserved for the Rack specification.

## RACK-ENV-OWN-KEYS-DOTTED

*MUST · Rack SPEC §CGI Variables*

> The keys must contain at least one dot, and should be prefixed uniquely.

## RACK-INPUT-BODY

*MUST · Rack SPEC §The Input Stream, RFC 9112 §6.3, RFC 9112 §7.1, RFC 3875 §4.2, RFC 9110 §2.3, RFC 9110 §8.6, RFC 9110 §10.1.1, RFC 9112 §6.1, RFC 9110 §2.4, RFC 9110 §5.1, RFC 9110 §5.5, RFC 9112 §7.1.2, RFC 1945 §3.6.1, RFC 1945 §3.6.2, RFC 1945 §7.2.2, RFC 1945 §10.1, RFC 3875 §3.1, RFC 2119 §5*

> The input stream is an IO-like object which contains the raw HTTP request data.

> If a valid Content-Length header field is present without Transfer-Encoding, its decimal value defines the expected message body length in octets.

> A recipient MUST be able to parse and decode the chunked transfer coding.

> As transfer-codings are not supported on the request-body, the server MUST remove any such codings from the message-body, and recalculate the CONTENT_LENGTH.

> At a minimum, a recipient MUST be able to parse and process protocol element lengths that are at least as long as the values that it generates for those same protocol elements in other messages.

> Since there is no predefined limit to the length of content, a recipient MUST anticipate potentially large decimal numerals and prevent parsing errors due to integer conversion overflows or precision loss due to integer conversion (Section 17.5).

> Requirements for servers: * A server that receives a 100-continue expectation in an HTTP/1.0 request MUST ignore that expectation.

> Any recipient along the request/response chain MAY decode the received transfer coding(s) or apply additional transfer coding(s) to the message body, assuming that corresponding changes are made to the Transfer-Encoding field value.

> A recipient MUST interpret a received protocol element according to the semantics defined for it by this specification, including extensions to this specification, unless the recipient has determined (through experience or configuration) that the sender incorrectly implements what is implied by those semantics.

> Other recipients SHOULD ignore unrecognized header and trailer fields.

> When a specific version of HTTP allows such whitespace to appear in a message, a field parsing implementation MUST exclude such whitespace prior to evaluating the field value.

> A recipient MUST be able to parse the chunked transfer coding (Section 7.1) because it plays a crucial role in framing messages when the content size is not known in advance.

> The chunked transfer coding wraps content in order to transfer it as a series of chunks, each with its own size indicator, followed by an OPTIONAL trailer section containing trailer fields.

> The proper use and limitations of trailer fields are defined in Section 6.5 of [HTTP]. trailer-section = *( field-line CRLF ) A recipient that removes the chunked coding from a message MAY selectively retain or discard the received trailer fields.

> HTTP applications must accept CRLF, bare CR, and bare LF as being representative of a line break in text media received via HTTP.

> The multipart types registered by IANA [15] do not have any special meaning for HTTP/1.0, though user agents may need to understand each type in order to correctly interpret the purpose of each body-part.

> Closing the connection cannot be used to indicate the end of a request body, since it leaves no possibility for the server to send back a response.

> The Allow header field is not permitted in a request using the POST method, and thus should be ignored if it is received as part of a POST entity.

> The server MAY also function in a 'non-transparent' manner, modifying the request or response in order to provide some additional service, such as media type transformation or protocol reduction.

> The server MUST perform translations and protocol conversions on the client request data required by this specification.

> The server MUST make at least that many bytes available for the script to read.

> The server MAY signal an end-of-file condition after CONTENT_LENGTH bytes have been read or it MAY supply extension data.

> For non-parsed header (NPH) scripts (section 5), the server SHOULD attempt to ensure that the data supplied to the script is precisely as supplied by the client and is unaltered by the server.

> It MAY also remove content-codings from the message-body.

> An implementation which does not include a particular option MUST be prepared to interoperate with another implementation which does include the option, though perhaps with reduced functionality.

## RACK-INPUT-INTERFACE

*MUST · Rack SPEC §The Input Stream*

> When applicable, its external encoding must be ASCII-8BIT and it must be opened in binary mode. The input stream must respond to gets, each, and read:

> The input stream must respond to gets, each, and read: gets must be called without arguments and return a String, or nil on EOF (end-of-file). read behaves like IO#read.

> If buffer is given, then the read data will be placed into buffer instead of a newly created String. each must be called without arguments and only yield String values. close can be called on the input stream to indicate that any remaining input is not needed.

## RACK-INPUT-EOF

*MUST · Rack SPEC §The Input Stream*

> gets must be called without arguments and return a String, or nil on EOF (end-of-file).

> When EOF is reached, this method returns nil if length is given and not nil, or +""+ if length is not given or is nil.

## RACK-INPUT-READ

*MUST · Rack SPEC §The Input Stream*

> read behaves like IO#read. Its signature is read([length, [buffer]]).

> If length is given and not nil, then this method reads at most length bytes from the input stream.

> If buffer is given, then the read data will be placed into buffer instead of a newly created String.

## RACK-INPUT-GETS

*MUST · Rack SPEC §The Input Stream*

> gets must be called without arguments and return a String, or nil on EOF (end-of-file).

## RACK-INPUT-EACH

*MUST · Rack SPEC §The Input Stream*

> each must be called without arguments and only yield String values.

## RACK-INPUT-CLOSE

*MUST · Rack SPEC §The Input Stream*

> close can be called on the input stream to indicate that any remaining input is not needed.

## RACK-ERRORS-INTERFACE

*MUST · Rack SPEC §The Error Stream*

> The error stream must respond to puts, write and flush:

## RACK-ERRORS-WRITABLE

*MUST · Rack SPEC §The Error Stream*

> puts must be called with a single argument that responds to to_s.

> write must be called with a single argument that is a String.

> flush must be called without arguments and must be called in order to make the error appear for sure.

## RACK-ENV-LOGGER

*MUST · Rack SPEC §rack.logger*

> The logger must implement: info(message, &block), debug(message, &block), warn(message, &block), error(message, &block), fatal(message, &block).

## RACK-PROTOCOL

*MUST · Rack SPEC §rack.protocol*

> An optional Array of String values, containing the protocols advertised by the client in the upgrade header (HTTP/1) or the :protocol pseudo-header (HTTP/2+).

## RACK-CALLABLES

*MUST · Rack SPEC §rack.hijack, Rack SPEC §rack.early_hints, Rack SPEC §rack.response_finished, Rack SPEC §Early Hints*

> If present, an object responding to call that is used to perform a full hijack.

> If present, an object responding to call that is used to send early hints.

> If present, an array of callables that will be run by the server after the response has been processed.

> If rack.early_hints is present, it must respond to call.
