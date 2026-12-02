/-!
# Normative requirements

Every expectation the oracle emits is tied to one requirement. A requirement
has a stable identifier, a category, a level, the passages of the pinned
sources it rests on, quoted verbatim, and a statement in plain words of what
the oracle enforces.

The quotations are checked against the pinned texts in `sources/` and each
requirement is exercised by the executable documentation under
`docs/requirements/`.

Categories are reported separately:

* `http` — required by the pinned HTTP RFCs.
* `rack` — required by the pinned Rack specification.
* `security` — Rack Proof Security Policy: project requirements where the
  standards are silent. These are provisional until reviewed by the
  specification authority, and are never presented as RFC or Rack text. Any
  quotation they carry is context ("cf."), not their authority.

A requirement whose source says SHOULD or MAY has level `should`. It is
reported as a recommendation and never fails a server.
-/

namespace RackProof

inductive Category where
  | http | rack | security
  deriving DecidableEq, Repr

def Category.name : Category → String
  | .http => "http" | .rack => "rack" | .security => "security"

inductive Level where
  | must | should
  deriving DecidableEq, Repr

def Level.name : Level → String
  | .must => "must" | .should => "should"

/-- A verbatim passage of a pinned source. `document` is one of "RFC 9110",
"RFC 9112", "RFC 3875" and "Rack SPEC"; `sec` is the section number, or
for the Rack specification the section heading. -/
structure Quote where
  document : String
  sec : String
  text : String
  deriving Repr

def Quote.cite (q : Quote) : String :=
  if q.document = "Rack SPEC" then s!"Rack SPEC (rack 3.2.9), {q.sec}"
  else s!"{q.document} §{q.sec}"

structure Requirement where
  id : String
  category : Category
  level : Level
  /-- The section of the Rack Proof Security Policy, for project policy. -/
  policy : Option String := none
  quotes : List Quote
  /-- What the oracle enforces, in plain words. -/
  text : String
  deriving Repr

/-- Where the requirement comes from, for reports. -/
def Requirement.source (r : Requirement) : String :=
  let cited := (r.quotes.map Quote.cite).eraseDups
  match r.policy with
  | some s =>
    s!"Rack Proof Security Policy (provisional) §{s}" ++
      (if cited = [] then "" else "; cf. " ++ "; ".intercalate cited)
  | none => "; ".intercalate cited

namespace Req

def fieldWsBeforeColon : Requirement :=
  { id := "HTTP-FIELD-WS-BEFORE-COLON", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "5.1" "A server MUST reject, with a response status code of 400 (Bad Request), any received request message that contains whitespace between a header field name and colon."],
    text := "A request with whitespace between a field name and its colon is not delivered to the application, and the response status is 400." }

def hostMissing : Requirement :=
  { id := "HTTP-HOST-MISSING", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "3.2" "A server MUST respond with a 400 (Bad Request) status code to any HTTP/1.1 request message that lacks a Host header field and to any request message that contains more than one Host header field line or a Host header field with an invalid field value."],
    text := "An HTTP/1.1 request without a Host field is not delivered to the application, and the response status is 400." }

def hostDuplicate : Requirement :=
  { id := "HTTP-HOST-DUPLICATE", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "3.2" "A server MUST respond with a 400 (Bad Request) status code to any HTTP/1.1 request message that lacks a Host header field and to any request message that contains more than one Host header field line or a Host header field with an invalid field value."],
    text := "A request with more than one Host field line is not delivered to the application, and the response status is 400." }

def contentLengthInvalid : Requirement :=
  { id := "HTTP-CONTENT-LENGTH-INVALID", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "6.3" "If a message is received without Transfer-Encoding and with an invalid Content-Length header field, then the message framing is invalid and the recipient MUST treat it as an unrecoverable error, unless the field value can be successfully parsed as a comma-separated list (Section 5.6.1 of [HTTP]), all values in the list are valid, and all values in the list are the same (in which case, the message is processed with that single value used as the Content-Length field value).",
       Quote.mk "RFC 9112" "6.3" "If the unrecoverable error is in a request message, the server MUST respond with a 400 (Bad Request) status code and then close the connection."],
    text := "A request whose Content-Length is not a decimal number, or whose Content-Length values disagree, is not delivered to the application, and the response status is 400." }

def lineTerminator : Requirement :=
  { id := "HTTP-LINE-TERMINATOR", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "2.2" "Although the line terminator for the start-line and fields is the sequence CRLF, a recipient MAY recognize a single LF as a line terminator and ignore any preceding CR.",
       Quote.mk "RFC 9112" "2.2" "A recipient of such a bare CR MUST consider that element to be invalid or replace each bare CR with SP before processing the element or forwarding the message.",
       Quote.mk "RFC 9110" "5.5" "Field values containing CR, LF, or NUL characters are invalid and dangerous, due to the varying ways that implementations might parse and interpret those characters; a recipient of CR, LF, or NUL within a field value MUST either reject the message or replace each of those characters with SP before further processing or forwarding of that message."],
    text := "A CR without LF is rejected or read as SP. An LF without CR is rejected, read as a line terminator, or read as SP. Neither is ever delivered as part of a value." }

def leadingEmptyLine : Requirement :=
  { id := "HTTP-LEADING-EMPTY-LINE", category := .http, level := .should,
    quotes :=
      [Quote.mk "RFC 9112" "2.2" "In the interest of robustness, a server that is expecting to receive and parse a request-line SHOULD ignore at least one empty line (CRLF) received prior to the request-line."],
    text := "Empty lines before the request line are ignored, or the request is rejected." }

def requestLineWhitespace : Requirement :=
  { id := "HTTP-REQUEST-LINE-WHITESPACE", category := .http, level := .should,
    quotes :=
      [Quote.mk "RFC 9112" "3" "Although the request-line grammar rule requires that each of the component elements be separated by a single SP octet, recipients MAY instead parse on whitespace-delimited word boundaries and, aside from the CRLF terminator, treat any form of whitespace as the SP separator while ignoring preceding or trailing whitespace; such whitespace includes one or more of the following octets: SP, HTAB, VT (%x0B), FF (%x0C), or bare CR.",
       Quote.mk "RFC 9112" "3.2" "Recipients of an invalid request-line SHOULD respond with either a 400 (Bad Request) error or a 301 (Moved Permanently) redirect with the request-target properly encoded."],
    text := "A request line whose three components are separated or surrounded by other whitespace is rejected, or parsed on whitespace-delimited word boundaries." }

def whitespaceBeforeFields : Requirement :=
  { id := "HTTP-WHITESPACE-BEFORE-FIELDS", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "2.2" "A recipient that receives whitespace between the start-line and the first header field MUST either reject the message as invalid or consume each whitespace-preceded line without further processing of it (i.e., ignore the entire line, along with any subsequent lines preceded by whitespace, until a properly formed header field is received or the header section is terminated)."],
    text := "Lines that start with whitespace between the request line and the first field are dropped, or the request is rejected." }

def obsFold : Requirement :=
  { id := "HTTP-OBS-FOLD", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "5.2" "A server that receives an obs-fold in a request message that is not within a \"message/http\" container MUST either reject the message by sending a 400 (Bad Request), preferably with a representation explaining that obsolete line folding is unacceptable, or replace each received obs-fold with one or more SP octets prior to interpreting the field value or forwarding the message downstream.",
       Quote.mk "RFC 3875" "4.1.18" "Similarly, a header field that spans multiple lines MUST be merged onto a single line.",
       Quote.mk "RFC 1945" "2.2" "CRLF = CR LF HTTP/1.0 headers may be folded onto multiple lines if each continuation line begins with a space or horizontal tab."],
    text := "A folded field line is rejected with status 400, or delivered with each fold replaced by one or more SP." }

def fieldValueNul : Requirement :=
  { id := "HTTP-FIELD-VALUE-NUL", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9110" "5.5" "Field values containing CR, LF, or NUL characters are invalid and dangerous, due to the varying ways that implementations might parse and interpret those characters; a recipient of CR, LF, or NUL within a field value MUST either reject the message or replace each of those characters with SP before further processing or forwarding of that message."],
    text := "A request with a NUL octet in a field value is rejected, or delivered with each NUL replaced by SP." }

def fieldValueControl : Requirement :=
  { id := "HTTP-FIELD-VALUE-CONTROL", category := .http, level := .should,
    quotes :=
      [Quote.mk "RFC 9110" "5.5" "Field values containing other CTL characters are also invalid; however, recipients MAY retain such characters for the sake of robustness when they appear within a safe context (e.g., an application-specific quoted string that will not be processed by any downstream HTTP parser)."],
    text := "A request with another control octet in a field value is rejected, or delivered with the octet retained." }

def targetInvalid : Requirement :=
  { id := "HTTP-REQUEST-TARGET-INVALID", category := .http, level := .should,
    quotes :=
      [Quote.mk "RFC 9112" "3.2" "Recipients of an invalid request-line SHOULD respond with either a 400 (Bad Request) error or a 301 (Moved Permanently) redirect with the request-target properly encoded.",
       Quote.mk "RFC 9112" "3.2" "A recipient SHOULD NOT attempt to autocorrect and then process the request without a redirect, since the invalid request-line might be deliberately crafted to bypass security filters along the request chain."],
    text := "A request whose request-target is invalid is answered with 400 or a 301 redirect, and is not autocorrected and processed." }

def targetAbsolute : Requirement :=
  { id := "HTTP-TARGET-ABSOLUTE-FORM", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "3.2.2" "A server MUST accept the absolute-form in requests even though most HTTP/1.1 clients will only send the absolute-form to a proxy.",
       Quote.mk "RFC 9112" "3.2.2" "When an origin server receives a request with an absolute-form of request-target, the origin server MUST ignore the received Host header field (if any) and instead use the host information of the request-target."],
    text := "A request with an http or https URI as its request-target is delivered to the application." }

def versionMajor : Requirement :=
  { id := "HTTP-VERSION-MAJOR", category := .http, level := .should,
    quotes :=
      [Quote.mk "RFC 9110" "15.6.6" "The 505 (HTTP Version Not Supported) status code indicates that the server does not support, or refuses to support, the major version of HTTP that was used in the request message.",
       Quote.mk "RFC 9110" "6.2" "A server can send a 505 (HTTP Version Not Supported) response if it wishes, for any reason, to refuse service of the client's major protocol version."],
    text := "A request in HTTP/1 syntax that names a major version other than 1 is answered with an error and not delivered to the application." }

def versionMinor : Requirement :=
  { id := "HTTP-VERSION-MINOR", category := .http, level := .should,
    quotes :=
      [Quote.mk "RFC 9110" "6.2" "A recipient that receives a message with a major version number that it implements and a minor version number higher than what it implements SHOULD process the message as if it were in the highest minor version within that major version to which the recipient is conformant."],
    text := "A request naming HTTP/1.2 or higher is processed as HTTP/1.1, or refused." }

def expectUnknown : Requirement :=
  { id := "HTTP-EXPECT-UNKNOWN", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9110" "10.1.1" "A server that receives an Expect field value containing a member other than 100-continue MAY respond with a 417 (Expectation Failed) status code to indicate that the unexpected expectation cannot be met."],
    text := "A request with an expectation other than 100-continue is delivered, or refused with 417." }

def contentLengthRepeated : Requirement :=
  { id := "HTTP-CONTENT-LENGTH-REPEATED", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9110" "8.6" "a recipient of a Content-Length header field value consisting of the same decimal value repeated as a comma-separated list (e.g, \"Content-Length: 42, 42\") MAY either reject the message as invalid or replace that invalid field value with a single instance of the decimal value, since this likely indicates that a duplicate was generated or combined by an upstream message processor."],
    text := "A request whose Content-Length repeats one decimal value is rejected with status 400, or delivered with CONTENT_LENGTH holding that value once." }

def teAndCl : Requirement :=
  { id := "HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "6.3" "If a message is received with both a Transfer-Encoding and a Content-Length header field, the Transfer-Encoding overrides the Content-Length.",
       Quote.mk "RFC 9112" "6.1" "A server MAY reject a request that contains both Content-Length and Transfer-Encoding or process such a request in accordance with the Transfer-Encoding alone."],
    text := "A request with both Transfer-Encoding and Content-Length is rejected, or its body is framed by the Transfer-Encoding alone. It is never framed by the Content-Length." }

def teHttp10 : Requirement :=
  { id := "HTTP-TRANSFER-ENCODING-IN-1.0", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "6.1" "A server or client that receives an HTTP/1.0 message containing a Transfer-Encoding header field MUST treat the message as if the framing is faulty, even if a Content-Length is present, and close the connection after processing the message.",
       Quote.mk "RFC 1945" "7.2.2" "If a request contains an entity body and Content-Length is not specified, and the server does not recognize or cannot calculate the length from other fields, then the server should send a 400 (bad request) response.",
       Quote.mk "RFC 1945" "8.3" "An HTTP/1.0 server should respond with a 400 (bad request) message if it cannot determine the length of the request message's content."],
    text := "An HTTP/1.0 request with Transfer-Encoding is rejected, or processed with its body framed by the Transfer-Encoding." }

def teNotChunked : Requirement :=
  { id := "HTTP-TRANSFER-ENCODING-NOT-CHUNKED", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "6.3" "If a Transfer-Encoding header field is present in a request and the chunked transfer coding is not the final encoding, the message body length cannot be determined reliably; the server MUST respond with the 400 (Bad Request) status code and then close the connection.",
       Quote.mk "RFC 9112" "6.1" "A server that receives a request message with a transfer coding it does not understand SHOULD respond with 501 (Not Implemented)."],
    text := "A request whose final transfer coding is not chunked is not delivered to the application. The oracle accepts any error response, because section 6.1 asks for 501 where section 6.3 asks for 400." }

def teUnknown : Requirement :=
  { id := "HTTP-TRANSFER-CODING-UNKNOWN", category := .http, level := .should,
    quotes :=
      [Quote.mk "RFC 9112" "6.1" "A server that receives a request message with a transfer coding it does not understand SHOULD respond with 501 (Not Implemented).",
       Quote.mk "RFC 3875" "4.2" "If this is not possible (for example, because of large buffering requirements), the server SHOULD reject the client request."],
    text := "A request with a transfer coding before chunked is answered with an error and not delivered to the application." }

def envRequestMethod : Requirement :=
  { id := "RACK-ENV-REQUEST-METHOD", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "REQUEST_METHOD" "The HTTP request method, such as \"GET\" or \"POST\". This cannot ever be an empty string, and so is always required.",
       Quote.mk "RFC 9112" "3.1" "The request method is case-sensitive.",
       Quote.mk "Rack SPEC" "CGI Variables" "The environment is required to include these variables, adopted from The Common Gateway Interface (CGI), except when they'd be empty, but see below."],
    text := "REQUEST_METHOD is the method of the request line, octet for octet." }

def envScriptName : Requirement :=
  { id := "RACK-ENV-SCRIPT-NAME", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "SCRIPT_NAME" "The initial portion of the request URL's path that corresponds to the application object, so that the application knows its virtual location. This may be an empty string, if the application corresponds to the root of the server.",
       Quote.mk "Rack SPEC" "CGI Variables" "The environment is required to include these variables, adopted from The Common Gateway Interface (CGI), except when they'd be empty, but see below.",
       Quote.mk "Rack SPEC" "SCRIPT_NAME" "In addition, SCRIPT_NAME MUST not be /, but instead be empty, and one of SCRIPT_NAME or PATH_INFO must be set, e.g. PATH_INFO can be / if SCRIPT_NAME is empty."],
    text := "SCRIPT_NAME is empty or absent, because the harness runs the probe application at the root of the server." }

def envPathInfo : Requirement :=
  { id := "RACK-ENV-PATH-INFO", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "PATH_INFO" "The remainder of the request URL's \"path\", designating the virtual \"location\" of the request's target within the application. This may be an empty string, if the request URL targets the application root and does not have a trailing slash. This value may be percent-encoded when originating from a URL.",
       Quote.mk "Rack SPEC" "PATH_INFO" "Otherwise, PATH_INFO must start with a / and must not include a fragment part starting with # (origin-form)."],
    text := "PATH_INFO is the path of the request-target, as sent and without percent-decoding. For an absolute-form target with an empty path it is / or empty." }

def envQueryString : Requirement :=
  { id := "RACK-ENV-QUERY-STRING", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "QUERY_STRING" "The portion of the request URL that follows the ?, if any. May be empty, but is always required!"],
    text := "QUERY_STRING is everything after the first question mark of the request-target, or empty." }

def envServerProtocol : Requirement :=
  { id := "RACK-ENV-SERVER-PROTOCOL", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "SERVER_PROTOCOL" "The HTTP version used for the request. It must match the regular expression HTTP\\/\\d(\\.\\d)?."],
    text := "SERVER_PROTOCOL is the HTTP version of the request line." }

def envHttpFields : Requirement :=
  { id := "RACK-ENV-HTTP-FIELDS", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "HTTP_ Headers" "Unless specified above, the environment can contain any number of additional headers, each starting with HTTP_.",
       Quote.mk "RFC 3875" "4.1.18" "If multiple header fields with the same field-name are received then the server MUST rewrite them as a single value having the same semantics.",
       Quote.mk "RFC 9112" "5.1" "The field line value does not include that leading or trailing whitespace: OWS occurring before the first non-whitespace octet of the field line value, or after the last non-whitespace octet of the field line value, is excluded by parsers when extracting the field line value from a field line.",
       Quote.mk "RFC 9110" "5.3" "A recipient MAY combine multiple field lines within a field section that have the same field name into one field line, without changing the semantics of the message, by appending each subsequent field line value to the initial field line value in order, separated by a comma (\",\") and optional whitespace (OWS, defined in Section 5.6.3)."],
    text := "An HTTP_ variable, when present, holds the value of the request field of that name: without surrounding whitespace, and with repeated field lines combined in order, separated by a comma or a comma and a space." }

def envContentFields : Requirement :=
  { id := "RACK-ENV-CONTENT-FIELDS", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "HTTP_ Headers" "Instead, the keys CONTENT_TYPE and CONTENT_LENGTH must be used.",
       Quote.mk "Rack SPEC" "CONTENT_LENGTH" "The length of the request body, if any. It must consist of digits only.",
       Quote.mk "RFC 3875" "4.1.3" "The server MUST set this meta-variable if an HTTP Content-Type field is present in the client request header.",
       Quote.mk "RFC 3875" "4.1.3" "If the server receives a request with an attached entity but no Content-Type header field, it MAY attempt to determine the correct content type, otherwise it should omit this meta-variable."],
    text := "CONTENT_TYPE and CONTENT_LENGTH, when present, hold the values of the Content-Type field and of the body's length." }

def envNoHttpContent : Requirement :=
  { id := "RACK-ENV-NO-HTTP-CONTENT", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "HTTP_ Headers" "For compatibility with the CGI specifiction, the environment must not contain the keys HTTP_CONTENT_TYPE or HTTP_CONTENT_LENGTH."],
    text := "The environment has no HTTP_CONTENT_TYPE and no HTTP_CONTENT_LENGTH." }

def envHttpCorrespondence : Requirement :=
  { id := "RACK-ENV-HTTP-CORRESPONDENCE", category := .rack, level := .should,
    quotes :=
      [Quote.mk "Rack SPEC" "HTTP_ Headers" "The presence or absence of these variables should correspond with the presence or absence of the appropriate HTTP header in the request, and those headers have no specific interpretation or validation by the Rack specification."],
    text := "Every request field has its HTTP_ variable, and there is no HTTP_ variable without a request field." }

def invokeOnce : Requirement :=
  { id := "RACK-APP-INVOKED-ONCE", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "The Application" "A Rack application is a Ruby object that responds to call. It takes exactly one argument, the environment (representing an HTTP request) and returns a non-frozen Array of exactly three elements: the status, the headers, and the body (representing an HTTP response)."],
    text := "A request the specification accepts is delivered to the application exactly once, within the harness time limit." }

def responseDelivered : Requirement :=
  { id := "RACK-RESPONSE-DELIVERED", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "The Response" "Outgoing HTTP responses are generated from the response tuple generated by the application.",
       Quote.mk "RFC 9110" "8.4" "Content-Encoding = #content-coding An example of its use is Content-Encoding: gzip If one or more encodings have been applied to a representation, the sender that applied the encodings MUST generate a Content-Encoding header field that lists the content codings in the order in which they were applied.",
       Quote.mk "RFC 3875" "6.3.4" "The server MAY remove any such header fields returned by the client.",
       Quote.mk "RFC 3875" "6.3.5" "The server MAY ignore (and delete) any unrecognised header fields with names beginning \"X-CGI-\" that are received from the script."],
    text := "The client receives the status and the body the application returned." }

def methodUnrecognized : Requirement :=
  { id := "RACK-METHOD-FAITHFUL", category := .rack, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "3.1" "The request method is case-sensitive.",
       Quote.mk "Rack SPEC" "REQUEST_METHOD" "The HTTP request method, such as \"GET\" or \"POST\". This cannot ever be an empty string, and so is always required.",
       Quote.mk "RFC 9110" "9.1" "An origin server that receives a request method that is unrecognized or not implemented SHOULD respond with the 501 (Not Implemented) status code."],
    text := "A request with a method other than GET, HEAD, POST, PUT, DELETE, OPTIONS or PATCH is delivered with REQUEST_METHOD unchanged, or answered with an error. The method is never altered." }

def optionsAsterisk : Requirement :=
  { id := "RACK-OPTIONS-ASTERISK", category := .rack, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "3.2.4" "The \"asterisk-form\" of request-target is only used for a server-wide OPTIONS request (Section 9.3.7 of [HTTP]).",
       Quote.mk "Rack SPEC" "PATH_INFO" "Only OPTIONS requests may have PATH_INFO set to * (asterisk-form)."],
    text := "An OPTIONS request for * is answered by the server itself, or delivered with PATH_INFO set to *." }

def singletonRepeated : Requirement :=
  { id := "RACK-FIELD-REPEATED-SINGLETON", category := .rack, level := .must,
    quotes :=
      [Quote.mk "RFC 3875" "4.1.18" "If multiple header fields with the same field-name are received then the server MUST rewrite them as a single value having the same semantics.",
       Quote.mk "RFC 9110" "5.3" "a sender MUST NOT generate multiple field lines with the same name in a message (whether in the headers or trailers) or append a field line when a field line of the same name already exists in the message, unless that field's definition allows multiple field line values to be recombined as a comma-separated list"],
    text := "A request that repeats a field defined to carry a single value is refused, or delivered with the values combined in order like any repeated field." }

def inputBody : Requirement :=
  { id := "RACK-INPUT-BODY", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "The Input Stream" "The input stream is an IO-like object which contains the raw HTTP request data.",
       Quote.mk "RFC 9112" "6.3" "If a valid Content-Length header field is present without Transfer-Encoding, its decimal value defines the expected message body length in octets.",
       Quote.mk "RFC 9112" "7.1" "A recipient MUST be able to parse and decode the chunked transfer coding.",
       Quote.mk "RFC 3875" "4.2" "As transfer-codings are not supported on the request-body, the server MUST remove any such codings from the message-body, and recalculate the CONTENT_LENGTH."],
    text := "The application reads exactly the request body: the octets framed by Content-Length, or the content of the chunks of a chunked body." }

def requestLineSyntax : Requirement :=
  { id := "SEC-REQUEST-LINE-SYNTAX", category := .security, level := .must, policy := some "1",
    quotes :=
      [Quote.mk "RFC 9112" "2.2" "When a server listening only for HTTP request messages, or processing what appears from the start-line to be an HTTP request message, receives a sequence of octets that does not match the HTTP-message grammar aside from the robustness exceptions listed above, the server SHOULD respond with a 400 (Bad Request) response and close the connection."],
    text := "A message whose first line is not a request line, even under the lenient whitespace parsing RFC 9112 permits, must not be delivered to the application." }

def targetControl : Requirement :=
  { id := "SEC-TARGET-CONTROL-OCTET", category := .security, level := .must, policy := some "2",
    quotes :=
      [Quote.mk "RFC 9112" "3.2" "Recipients of an invalid request-line SHOULD respond with either a 400 (Bad Request) error or a 301 (Moved Permanently) redirect with the request-target properly encoded."],
    text := "A request whose request-target contains a control octet (0x00-0x1F or 0x7F) must not be delivered to the application." }

def fieldLineSyntax : Requirement :=
  { id := "SEC-FIELD-LINE-SYNTAX", category := .security, level := .must, policy := some "3",
    quotes :=
      [],
    text := "A request containing a line in the field section that has no colon, or whose field name is empty or not a token, must not be delivered to the application." }

def incompleteHead : Requirement :=
  { id := "SEC-INCOMPLETE-HEAD", category := .security, level := .must, policy := some "4",
    quotes :=
      [Quote.mk "RFC 9112" "8" "A server that receives an incomplete request message, usually due to a canceled request or a triggered timeout exception, MAY send an error response prior to closing the connection.",
       Quote.mk "RFC 1945" "1.3" "Both clients and servers should be aware that either party may close the connection prematurely, due to user action, automated time-out, or program failure, and should handle such closing in a predictable fashion."],
    text := "The application must not be invoked before the complete request head, including its terminating empty line, has been received." }

def fieldNameUnderscore : Requirement :=
  { id := "SEC-FIELD-NAME-UNDERSCORE", category := .security, level := .must, policy := some "5",
    quotes :=
      [],
    text := "A field whose name contains an underscore must not share an environment key with another field. A server rejects the request, drops the field, or, when its key collides with no other field, delivers it." }

def bodyIncomplete : Requirement :=
  { id := "HTTP-BODY-INCOMPLETE", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "6.3" "If the sender closes the connection or the recipient times out before the indicated number of octets are received, the recipient MUST consider the message to be incomplete and close the connection.",
       Quote.mk "RFC 9112" "8" "A server that receives an incomplete request message, usually due to a canceled request or a triggered timeout exception, MAY send an error response prior to closing the connection.",
       Quote.mk "RFC 1945" "1.3" "Both clients and servers should be aware that either party may close the connection prematurely, due to user action, automated time-out, or program failure, and should handle such closing in a predictable fashion."],
    text := "While fewer octets of a body have arrived than its framing announces, the application does not complete reading the body, and no successful response is sent. The server may answer with an error status, or wait, or close." }

def chunkedMalformed : Requirement :=
  { id := "HTTP-CHUNKED-MALFORMED", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "7.1" "A recipient MUST be able to parse and decode the chunked transfer coding.",
       Quote.mk "RFC 9112" "2.2" "When a server listening only for HTTP request messages, or processing what appears from the start-line to be an HTTP request message, receives a sequence of octets that does not match the HTTP-message grammar aside from the robustness exceptions listed above, the server SHOULD respond with a 400 (Bad Request) response and close the connection."],
    text := "A chunked body that does not match the chunked grammar of RFC 9112 section 7.1 is never read by the application as complete. The response, if any, is an error status, and nothing after it on the connection is delivered." }

def chunkSizeOverflow : Requirement :=
  { id := "HTTP-CHUNK-SIZE-OVERFLOW", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "7.1" "Therefore, recipients MUST anticipate potentially large hexadecimal numerals and prevent parsing errors due to integer conversion overflows or precision loss due to integer representation.",
       Quote.mk "RFC 9110" "2.3" "At a minimum, a recipient MUST be able to parse and process protocol element lengths that are at least as long as the values that it generates for those same protocol elements in other messages."],
    text := "A chunk size larger than the octets that follow is never read as a smaller number: the body is incomplete, and the application does not complete reading it. The server may refuse it with an error status." }

def chunkExtIgnored : Requirement :=
  { id := "HTTP-CHUNK-EXT-IGNORED", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "7.1.1" "A recipient MUST ignore unrecognized chunk extensions.",
       Quote.mk "RFC 9110" "5.6.3" "A recipient MUST parse for such bad whitespace and remove it before interpreting the protocol element.",
       Quote.mk "RFC 9110" "5.6.4" "Recipients that process the value of a quoted-string MUST handle a quoted-pair as if it were replaced by the octet following the backslash. quoted-pair = \"\\\" ( HTAB / SP / VCHAR / obs-text ) A sender SHOULD NOT generate a quoted-pair in a quoted-string except where necessary to quote DQUOTE and backslash octets occurring within that string."],
    text := "Chunk extensions do not change the body the application reads, and a request is not refused for carrying them (unless they exceed the size limits of the security policy)." }

def trailerNotMerged : Requirement :=
  { id := "HTTP-TRAILER-NOT-MERGED", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9110" "6.5.1" "A recipient MUST NOT merge a trailer field into a header section unless the recipient understands the corresponding header field definition and that definition explicitly permits and defines how trailer field values can be safely merged.",
       Quote.mk "RFC 9112" "7.1.2" "A recipient MUST NOT merge a received trailer field into the header section unless its corresponding header field definition explicitly permits and instructs how the trailer field value can be safely merged.",
       Quote.mk "RFC 9110" "6.5.2" "At the end of a message, a recipient MAY treat the set of received trailer fields as a data structure of name/value pairs, similar to (but separate from) the header fields.",
       Quote.mk "RFC 9112" "7.1.2" "A recipient that retains a received trailer field MUST either store/ forward the trailer field separately from the received header fields or merge the received trailer field into the header section."],
    text := "Fields received in the trailer section of a chunked body do not appear in the Rack environment as request header fields, and do not change the value of a header field received in the header section." }

def contentLengthOverflow : Requirement :=
  { id := "HTTP-CONTENT-LENGTH-OVERFLOW", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9110" "8.6" "Since there is no predefined limit to the length of content, a recipient MUST anticipate potentially large decimal numerals and prevent parsing errors due to integer conversion overflows or precision loss due to integer conversion (Section 17.5).",
       Quote.mk "RFC 9110" "2.3" "At a minimum, a recipient MUST be able to parse and process protocol element lengths that are at least as long as the values that it generates for those same protocol elements in other messages."],
    text := "A Content-Length larger than the octets that follow is never read as a smaller number: the body is incomplete, and the application does not complete reading it. The server may refuse it with an error status." }

def hostInvalid : Requirement :=
  { id := "HTTP-HOST-INVALID", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "3.2" "A server MUST respond with a 400 (Bad Request) status code to any HTTP/1.1 request message that lacks a Host header field and to any request message that contains more than one Host header field line or a Host header field with an invalid field value.",
       Quote.mk "RFC 3986" "3.2.2" "Optionally, the least-significant two pieces may instead be represented in IPv4 address textual format.",
       Quote.mk "RFC 3986" "3.2.2" "A sequence of one or more consecutive zero-valued 16-bit pieces within the address may be elided, omitting all their digits and leaving exactly two consecutive colons in their place to mark the elision.",
       Quote.mk "RFC 3986" "3.2.2" "IPv4address = dec-octet \".\" dec-octet \".\" dec-octet \".\" dec-octet dec-octet = DIGIT ; 0-9 / %x31-39 DIGIT ; 10-99 / \"1\" 2DIGIT ; 100-199 / \"2\" %x30-34 DIGIT ; 200-249 / \"25\" %x30-35 ; 250-255 A host identified by a registered name is a sequence of characters usually intended for lookup within a locally defined host or service name registry, though the URI's scheme-specific semantics may require that a specific registry (or fixed name table) be used instead."],
    text := "A request whose Host value is not uri-host with an optional port (RFC 9110 section 7.2, RFC 3986 section 3.2.2) is not delivered to the application, and the response status is 400. An empty Host value is valid." }

def connectionClose : Requirement :=
  { id := "HTTP-CONNECTION-CLOSE", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "9.6" "A server that receives a \"close\" connection option MUST initiate closure of the connection (see below) after it sends the final response to the request that contained the \"close\" connection option.",
       Quote.mk "RFC 9112" "9.6" "The server MUST NOT process any further requests received on that connection."],
    text := "After the response to a request carrying the close connection option, the server closes the connection and delivers no further request from it." }

def connectionCloseAnnounced : Requirement :=
  { id := "HTTP-CONNECTION-CLOSE-ANNOUNCED", category := .http, level := .should,
    quotes :=
      [Quote.mk "RFC 9112" "9.6" "The server SHOULD send a \"close\" connection option in its final response on that connection."],
    text := "The response to a request carrying the close connection option carries the close connection option too." }

def http10Close : Requirement :=
  { id := "HTTP-1.0-CLOSE", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "9.3" "A client MAY send additional requests on a persistent connection until it sends or receives a \"close\" connection option or receives an HTTP/1.0 response without a \"keep-alive\" connection option."],
    text := "An HTTP/1.0 request without the keep-alive connection option ends the connection: the server closes it after the response and delivers no further request from it." }

def teCloseAfter : Requirement :=
  { id := "HTTP-TRANSFER-ENCODING-CLOSE", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "6.1" "Regardless, the server MUST close the connection after responding to such a request to avoid the potential attacks.",
       Quote.mk "RFC 9112" "6.1" "A server or client that receives an HTTP/1.0 message containing a Transfer-Encoding header field MUST treat the message as if the framing is faulty, even if a Content-Length is present, and close the connection after processing the message."],
    text := "After responding to a request with both Transfer-Encoding and Content-Length, or an HTTP/1.0 request with Transfer-Encoding, the server closes the connection and delivers no further request from it." }

def framingErrorClose : Requirement :=
  { id := "HTTP-FRAMING-ERROR-CLOSE", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "6.3" "If a Transfer-Encoding header field is present in a request and the chunked transfer coding is not the final encoding, the message body length cannot be determined reliably; the server MUST respond with the 400 (Bad Request) status code and then close the connection.",
       Quote.mk "RFC 9112" "6.3" "If the unrecoverable error is in a request message, the server MUST respond with a 400 (Bad Request) status code and then close the connection.",
       Quote.mk "RFC 9112" "6.1" "Regardless, the server MUST close the connection after responding to such a request to avoid the potential attacks."],
    text := "After rejecting a request whose body length cannot be determined, the server closes the connection and delivers no further request from it." }

def pipelineOrder : Requirement :=
  { id := "HTTP-PIPELINE-ORDER", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "9.3.2" "A server MAY process a sequence of pipelined requests in parallel if they all have safe methods (Section 9.2.1 of [HTTP]), but it MUST send the corresponding responses in the same order that the requests were received."],
    text := "Requests sent on one connection without waiting for responses are answered in the order they were sent. A server may close the connection instead of answering later ones." }

def readBodyOrClose : Requirement :=
  { id := "HTTP-READ-BODY-OR-CLOSE", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "9.3" "A server MUST read the entire request message body or close the connection after sending its response; otherwise, the remaining data on a persistent connection would be misinterpreted as the next request."],
    text := "When the application does not read the request body, the next request on the connection still starts where the body ends: the server discards the rest of the body, or closes the connection." }

def headNoContent : Requirement :=
  { id := "HTTP-HEAD-NO-CONTENT", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9110" "9.3.2" "The HEAD method is identical to GET except that the server MUST NOT send content in the response.",
       Quote.mk "RFC 9112" "6.3" "Any response to a HEAD request and any response with a 1xx (Informational), 204 (No Content), or 304 (Not Modified) status code is always terminated by the first empty line after the header fields, regardless of the header fields present in the message, and thus cannot contain a message body or trailer section.",
       Quote.mk "RFC 9110" "9.1" "This specification defines a number of standardized methods that are commonly used in HTTP, as outlined by the following table. +=========+============================================+=========+ | Method | Description | Section | | Name | | | +=========+============================================+=========+ | GET | Transfer a current representation of the | 9.3.1 | | | target resource. | | +---------+--------------------------------------------+---------+ | HEAD | Same as GET, but do not transfer the | 9.3.2 | | | response content. | | +---------+--------------------------------------------+---------+ | POST | Perform resource-specific processing on | 9.3.3 | | | the request content. | | +---------+--------------------------------------------+---------+ | PUT | Replace all current representations of the | 9.3.4 | | | target resource with the request content. | | +---------+--------------------------------------------+---------+ | DELETE | Remove all current representations of the | 9.3.5 | | | target resource. | | +---------+--------------------------------------------+---------+ | CONNECT | Establish a tunnel to the server | 9.3.6 | | | identified by the target resource. | | +---------+--------------------------------------------+---------+ | OPTIONS | Describe the communication options for the | 9.3.7 | | | target resource. | | +---------+--------------------------------------------+---------+ | TRACE | Perform a message loop-back test along the | 9.3.8 | | | path to the target resource. | | +---------+--------------------------------------------+---------+ Table 4 All general-purpose servers MUST support the methods GET and HEAD."],
    text := "The response to a HEAD request carries no content, even when the application returns a body. Framing messages is the server's job: the Rack specification leaves HEAD to the server, and an application commonly returns the body it would have returned for GET." }

def headContentLength : Requirement :=
  { id := "HTTP-HEAD-CONTENT-LENGTH", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9110" "8.6" "A server MAY send a Content-Length header field in a response to a HEAD request (Section 9.3.2); a server MUST NOT send Content-Length in such a response unless its field value equals the decimal number of octets that would have been sent in the content of a response if the same request had used the GET method."],
    text := "A Content-Length in the response to a HEAD request equals the length of the body the application returned." }

def noContentStatus : Requirement :=
  { id := "HTTP-NO-CONTENT-STATUS", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "6.3" "Any response to a HEAD request and any response with a 1xx (Informational), 204 (No Content), or 304 (Not Modified) status code is always terminated by the first empty line after the header fields, regardless of the header fields present in the message, and thus cannot contain a message body or trailer section.",
       Quote.mk "RFC 9110" "8.6" "A server MUST NOT send a Content-Length header field in any response with a status code of 1xx (Informational) or 204 (No Content).",
       Quote.mk "RFC 9112" "6.1" "A server MUST NOT send a Transfer-Encoding header field in any response with a status code of 1xx (Informational) or 204 (No Content)."],
    text := "A 204 or 304 response carries no content, and a 204 response carries no Content-Length or Transfer-Encoding field." }

def noInterimTo10 : Requirement :=
  { id := "HTTP-NO-1XX-TO-1.0", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9110" "15.2" "Since HTTP/1.0 did not define any 1xx status codes, a server MUST NOT send a 1xx response to an HTTP/1.0 client.",
       Quote.mk "RFC 9110" "10.1.1" "A server that receives a 100-continue expectation in an HTTP/1.0 request MUST ignore that expectation."],
    text := "No 1xx response is sent to an HTTP/1.0 request, even one that carries Expect: 100-continue." }

def noChunkedTo10 : Requirement :=
  { id := "HTTP-NO-CHUNKED-TO-1.0", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "6.1" "A server MUST NOT send a response containing Transfer-Encoding unless the corresponding request indicates HTTP/1.1 (or later minor revisions)."],
    text := "The response to an HTTP/1.0 request carries no Transfer-Encoding field." }

def responseVersion : Requirement :=
  { id := "HTTP-RESPONSE-VERSION", category := .http, level := .should,
    quotes :=
      [Quote.mk "RFC 9110" "6.2" "A server SHOULD send a response version equal to the highest version to which the server is conformant that has a major version less than or equal to the one received in the request.",
       Quote.mk "RFC 9112" "2.3" "A server MAY send an HTTP/1.0 response to an HTTP/1.1 request if it is known or suspected that the client incorrectly implements the HTTP specification and is incapable of correctly processing later version responses, such as when a client fails to parse the version number correctly or when an intermediary is known to blindly forward the HTTP-version even when it doesn't conform to the given minor version of the protocol.",
       Quote.mk "RFC 9112" "2.3" "Such protocol downgrades SHOULD NOT be performed unless triggered by specific client attributes, such as when one or more of the request header fields (e.g., User-Agent) uniquely match the values sent by a client known to be in error."],
    text := "The status line of every response names HTTP/1.1." }

def fieldsTooLarge : Requirement :=
  { id := "HTTP-FIELDS-TOO-LARGE", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9110" "5.4" "A server that receives a request header field line, field value, or set of fields larger than it wishes to process MUST respond with an appropriate 4xx (Client Error) status code."],
    text := "A server that refuses a request because its fields are too large answers with a 4xx status. It never drops the fields and delivers the rest." }

def targetTooLong : Requirement :=
  { id := "HTTP-TARGET-TOO-LONG", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9112" "3" "A server that receives a request-target longer than any URI it wishes to parse MUST respond with a 414 (URI Too Long) status code (see Section 15.5.15 of [HTTP])."],
    text := "A server that refuses a request because its request-target is too long answers 414." }

def sizeLimits : Requirement :=
  { id := "SEC-SIZE-LIMITS", category := .security, level := .must, policy := some "6",
    quotes :=
      [Quote.mk "RFC 9112" "3" "It is RECOMMENDED that all HTTP senders and recipients support, at a minimum, request-line lengths of 8000 octets.",
       Quote.mk "RFC 9110" "5.4" "A server that receives a request header field line, field value, or set of fields larger than it wishes to process MUST respond with an appropriate 4xx (Client Error) status code.",
       Quote.mk "RFC 9112" "7.1.1" "A server ought to limit the total length of chunk extensions received in a request to an amount reasonable for the services provided, in the same way that it applies length limitations and timeouts for other parts of a message, and generate an appropriate 4xx (Client Error) response if that amount is exceeded."],
    text := "Requests within these limits are processed, not refused for their size: a request line of at most 8000 octets, field names of at most 256 octets, field lines of at most 8000 octets, at most 100 field lines totalling at most 16000 octets, and chunk extensions totalling at most 4096 octets per body. Beyond a limit a server may refuse the request with an error status." }

def malformedClose : Requirement :=
  { id := "HTTP-MALFORMED-CLOSE", category := .http, level := .should,
    quotes :=
      [Quote.mk "RFC 9112" "2.2" "When a server listening only for HTTP request messages, or processing what appears from the start-line to be an HTTP request message, receives a sequence of octets that does not match the HTTP-message grammar aside from the robustness exceptions listed above, the server SHOULD respond with a 400 (Bad Request) response and close the connection.",
       Quote.mk "RFC 9110" "2.3" "A recipient SHOULD parse a received protocol element defensively, with only marginal expectations that the element will conform to its ABNF grammar and fit within a reasonable buffer size."],
    text := "A message that does not match the HTTP grammar is answered with 400, and the server then closes the connection rather than read further requests from it." }

def envHash : Requirement :=
  { id := "RACK-ENV-HASH", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "The Request Environment" "The environment must be an unfrozen Hash.",
       Quote.mk "Rack SPEC" "The Request Environment" "All environment keys must be strings."],
    text := "The application receives an unfrozen Hash whose keys are all strings." }

def urlScheme : Requirement :=
  { id := "RACK-URL-SCHEME", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "rack.url_scheme" "The URL scheme, which must be one of http, https, ws or wss. This can never be an empty string, and so is always required.",
       Quote.mk "RFC 3986" "3.1" "An implementation should accept uppercase letters as equivalent to lowercase in scheme names (e.g., allow \"HTTP\" as well as \"http\") for the sake of robustness but should only produce lowercase scheme names for consistency. scheme = ALPHA *( ALPHA / DIGIT / \"+\" / \"-\" / \".\" ) Individual schemes are not specified by this document."],
    text := "rack.url_scheme is present and is http, https, ws or wss." }

def urlSchemeLastHop : Requirement :=
  { id := "RACK-URL-SCHEME-LAST-HOP", category := .rack, level := .should,
    quotes :=
      [Quote.mk "Rack SPEC" "rack.url_scheme" "The scheme should be set according to the last hop.",
       Quote.mk "Rack SPEC" "rack.url_scheme" "For example, if a client makes a request to a reverse proxy over HTTPS, but the connection between the reverse proxy and the server is over plain HTTP, the reverse proxy should set rack.url_scheme to http."],
    text := "rack.url_scheme is http, since the harness connects over plain TCP." }

def serverName : Requirement :=
  { id := "RACK-SERVER-NAME", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "SERVER_NAME" "Must be a valid host, as defined by RFC3986.",
       Quote.mk "RFC 3875" "4.1.14" "The SERVER_NAME variable MUST be set to the name of the server host to which the client request is directed.",
       Quote.mk "Rack SPEC" "CGI Variables" "The environment is required to include these variables, adopted from The Common Gateway Interface (CGI), except when they'd be empty, but see below."],
    text := "SERVER_NAME, when present, is a valid host: a reg-name or an IP-literal (RFC 3986 section 3.2.2)." }

def serverPort : Requirement :=
  { id := "RACK-SERVER-PORT", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "SERVER_PORT" "It must consist of digits only.",
       Quote.mk "RFC 3875" "4.1.15" "SERVER_PORT = server-port server-port = 1*digit Note that this variable MUST be set, even if the port is the default port for the scheme and could otherwise be omitted from a URI.",
       Quote.mk "Rack SPEC" "CGI Variables" "The environment is required to include these variables, adopted from The Common Gateway Interface (CGI), except when they'd be empty, but see below."],
    text := "SERVER_PORT, when present, consists of digits only." }

def cgiBinary : Requirement :=
  { id := "RACK-CGI-BINARY", category := .rack, level := .should,
    quotes :=
      [Quote.mk "Rack SPEC" "CGI Variables" "If the values for CGI keys contain non-ASCII characters, they should use ASCII-8BIT encoding."],
    text := "Every CGI value (a key without a period) that contains a non-ASCII octet has the ASCII-8BIT encoding." }

def inputInterface : Requirement :=
  { id := "RACK-INPUT-INTERFACE", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "The Input Stream" "When applicable, its external encoding must be ASCII-8BIT and it must be opened in binary mode. The input stream must respond to gets, each, and read:",
       Quote.mk "Rack SPEC" "The Input Stream" "The input stream must respond to gets, each, and read: gets must be called without arguments and return a String, or nil on EOF (end-of-file). read behaves like IO#read.",
       Quote.mk "Rack SPEC" "The Input Stream" "If buffer is given, then the read data will be placed into buffer instead of a newly created String. each must be called without arguments and only yield String values. close can be called on the input stream to indicate that any remaining input is not needed."],
    text := "rack.input, when present, responds to gets, each and read, and where it has an external encoding, that encoding is ASCII-8BIT." }

def inputEof : Requirement :=
  { id := "RACK-INPUT-EOF", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "The Input Stream" "gets must be called without arguments and return a String, or nil on EOF (end-of-file).",
       Quote.mk "Rack SPEC" "The Input Stream" "When EOF is reached, this method returns nil if length is given and not nil, or +\"\"+ if length is not given or is nil."],
    text := "Once the whole body has been read, rack.input.gets and rack.input.read(1) return nil and rack.input.read returns an empty string." }

def errorsInterface : Requirement :=
  { id := "RACK-ERRORS-INTERFACE", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "The Error Stream" "The error stream must respond to puts, write and flush:"],
    text := "rack.errors is present and responds to puts, write and flush." }

def protocolKey : Requirement :=
  { id := "RACK-PROTOCOL", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "rack.protocol" "An optional Array of String values, containing the protocols advertised by the client in the upgrade header (HTTP/1) or the :protocol pseudo-header (HTTP/2+)."],
    text := "rack.protocol, when present, is an Array of the protocols the Upgrade field lists, in order." }

def callables : Requirement :=
  { id := "RACK-CALLABLES", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "rack.hijack" "If present, an object responding to call that is used to perform a full hijack.",
       Quote.mk "Rack SPEC" "rack.early_hints" "If present, an object responding to call that is used to send early hints.",
       Quote.mk "Rack SPEC" "rack.response_finished" "If present, an array of callables that will be run by the server after the response has been processed.",
       Quote.mk "Rack SPEC" "Early Hints" "If rack.early_hints is present, it must respond to call."],
    text := "rack.hijack and rack.early_hints, when present, respond to call; rack.response_finished, when present, is an Array of objects that respond to call." }

def pathInfoForm : Requirement :=
  { id := "RACK-PATH-INFO-FORM", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "PATH_INFO" "The PATH_INFO, if provided, must be a valid request target or an empty string, as defined by RFC9110. Only OPTIONS requests may have PATH_INFO set to * (asterisk-form). Only CONNECT requests may have PATH_INFO set to an authority (authority-form).",
       Quote.mk "Rack SPEC" "PATH_INFO" "Otherwise, PATH_INFO must start with a / and must not include a fragment part starting with # (origin-form)."],
    text := "A request whose request-target is not valid for its method (not in origin-form, absolute-form, asterisk-form for OPTIONS or authority-form for CONNECT, or outside the RFC 3986 grammar) is not delivered with that target as PATH_INFO: the server refuses it, or, against RFC 9112's advice, delivers it with the target percent-encoded into a valid one." }

def methodNotImplemented : Requirement :=
  { id := "HTTP-METHOD-NOT-IMPLEMENTED", category := .http, level := .should,
    quotes :=
      [Quote.mk "RFC 9110" "9.1" "An origin server that receives a request method that is unrecognized or not implemented SHOULD respond with the 501 (Not Implemented) status code.",
       Quote.mk "RFC 9112" "3" "A server that receives a method longer than any that it implements SHOULD respond with a 501 (Not Implemented) status code.",
       Quote.mk "RFC 1945" "5.1.1" "Servers should return the status code 501 (not implemented) if the method is unrecognized or not implemented."],
    text := "A server that declines a request method answers 501, or 405 for a method it knows but does not allow." }

def lengthRequired : Requirement :=
  { id := "HTTP-LENGTH-REQUIRED", category := .http, level := .should,
    quotes :=
      [Quote.mk "RFC 9112" "6.3" "A server MAY reject a request that contains a message body but not a Content-Length by responding with 411 (Length Required)."],
    text := "A server may refuse a chunked request body with 411 instead of processing it." }

def connectResponse : Requirement :=
  { id := "HTTP-CONNECT-RESPONSE", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9110" "9.3.6" "A server MUST NOT send any Transfer-Encoding or Content-Length header fields in a 2xx (Successful) response to CONNECT.",
       Quote.mk "RFC 9110" "8.6" "A server MUST NOT send a Content-Length header field in any 2xx (Successful) response to a CONNECT request (Section 9.3.6).",
       Quote.mk "RFC 9112" "6.1" "A server MUST NOT send a Transfer-Encoding header field in any 2xx (Successful) response to a CONNECT request (Section 9.3.6 of [HTTP])."],
    text := "A 2xx response to a CONNECT request carries no Content-Length or Transfer-Encoding field." }

def connectPort : Requirement :=
  { id := "HTTP-CONNECT-PORT", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9110" "9.3.6" "For example, CONNECT server.example.com:80 HTTP/1.1 Host: server.example.com A server MUST reject a CONNECT request that targets an empty or invalid port number, typically by responding with a 400 (Bad Request) status code."],
    text := "A CONNECT request whose target has an empty or invalid port is not delivered to the application, and the response is an error." }

def uriEmptyHost : Requirement :=
  { id := "HTTP-URI-EMPTY-HOST", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9110" "4.2.1" "A recipient that processes such a URI reference MUST reject it as invalid.",
       Quote.mk "RFC 9110" "4.2.2" "A recipient that processes such a URI reference MUST reject it as invalid."],
    text := "A request whose request-target is an http or https URI with an empty host (http:///x, http://:80/x, http://u@/x) is rejected as invalid and not delivered to the application; 400 is recommended." }

def targetUserinfo : Requirement :=
  { id := "HTTP-TARGET-USERINFO", category := .http, level := .should,
    quotes :=
      [Quote.mk "RFC 9110" "4.2.4" "Before making use of an \"http\" or \"https\" URI reference received from an untrusted source, a recipient SHOULD parse for userinfo and treat its presence as an error; it is likely being used to obscure the authority for the sake of phishing attacks.",
       Quote.mk "RFC 3986" "3.1" "When presented with a URI that violates one or more scheme-specific restrictions, the scheme-specific resolution process should flag the reference as an error rather than ignore the unused parts; doing so reduces the number of equivalent URIs and helps detect abuses of the generic syntax, which might indicate that the URI has been constructed to mislead the user (Section 7.6).",
       Quote.mk "RFC 3986" "3.2.1" "Applications may choose to ignore or reject such data when it is received as part of a reference and should reject the storage of such data in unencrypted form.",
       Quote.mk "RFC 3986" "7.5" "A password appearing within the userinfo component is deprecated and should be considered an error (or simply ignored) except in those rare cases where the 'password' parameter is intended to be public."],
    text := "A request whose absolute-form request-target carries userinfo (http://u:p@host/) is treated as an error: answered with 400 and not delivered. Delivering it, with the userinfo dropped from the authority, is permitted but goes against the recommendation." }

def httpsUnsecured : Requirement :=
  { id := "HTTP-HTTPS-TARGET-UNSECURED", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9110" "7.4" "Unless the connection is from a trusted gateway, an origin server MUST reject a request if any scheme-specific requirements for the target URI are not met.",
       Quote.mk "RFC 9110" "7.4" "In particular, a request for an \"https\" resource MUST be rejected unless it has been received over a connection that has been secured via a certificate valid for that target URI's origin, as defined by Section 4.2.2."],
    text := "A request for an https URI in absolute-form, received over the harness's plain TCP connection, which is not secured and not from a trusted gateway, is rejected: the application is not invoked and the server answers with an error status or closes the connection." }

def listEmptyElements : Requirement :=
  { id := "HTTP-LIST-EMPTY-ELEMENTS", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9110" "5.6.1.2" "A recipient MUST parse and ignore a reasonable number of empty list elements: enough to handle common mistakes by senders that merge values, but not so much that they could be used as a denial-of-service mechanism.",
       Quote.mk "RFC 9110" "5.6.1.2" "In other words, a recipient MUST accept lists that satisfy the following syntax: #element => [ element ] *( OWS \",\" OWS [ element ] ) Note that because of the potential presence of empty list elements, the RFC 5234 ABNF cannot enforce the cardinality of list elements, and consequently all cases are mapped as if there was no cardinality specified."],
    text := "Empty elements in a list-valued field the server interprets (Transfer-Encoding, Connection, Expect), such as a leading, trailing or doubled comma, are ignored: the request is handled as if they were absent." }

def chunkedParams : Requirement :=
  { id := "HTTP-CHUNKED-PARAMETERS", category := .http, level := .should,
    quotes :=
      [Quote.mk "RFC 9112" "7.1" "Their presence SHOULD be treated as an error."],
    text := "A request whose Transfer-Encoding gives the chunked coding parameters (chunked;foo=bar) is treated as an error and refused. Delivering it with the chunks decoded is permitted but goes against the recommendation." }

def connectRejectClose : Requirement :=
  { id := "HTTP-CONNECT-REJECT-CLOSE", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9931" "8" "As a mitigation, proxy servers MUST close the underlying connection when rejecting a CONNECT request without processing any further requests on that connection.",
       Quote.mk "RFC 9931" "8" "As a performance optimization, proxy servers MAY disable this mitigation if the client is known to wait for a 2xx (Successful) response before forwarding untrusted TCP payload data (i.e., complying with item 1 above)."],
    text := "When a CONNECT request is not answered with a 2xx status, whether the server refuses it or the application answers otherwise, the server closes the connection after the response and processes nothing further on it." }

def noCarryover : Requirement :=
  { id := "HTTP-CONNECTION-NO-CARRYOVER", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9110" "3.3" "As a result, a server MUST NOT assume that two requests on the same connection are from the same user agent unless the connection is secured and specific to that agent."],
    text := "A later request on a connection is delivered without the HTTP_ variables of an earlier request's fields that it does not carry itself: nothing of one request's head reaches the environment of the next." }

def requestLine8000 : Requirement :=
  { id := "HTTP-REQUEST-LINE-8000", category := .http, level := .should,
    quotes :=
      [Quote.mk "RFC 9110" "4.1" "It is RECOMMENDED that all senders and recipients support, at a minimum, URIs with lengths of 8000 octets in protocol elements.",
       Quote.mk "RFC 9112" "3" "It is RECOMMENDED that all HTTP senders and recipients support, at a minimum, request-line lengths of 8000 octets."],
    text := "A request line of more than 1024 and at most 8000 octets, which the recommendation says every recipient should support, is delivered. Refusing it with an error status, as a server that limits request lines may, goes against the recommendation." }

def contentTooLarge : Requirement :=
  { id := "HTTP-CONTENT-TOO-LARGE", category := .http, level := .should,
    quotes :=
      [Quote.mk "RFC 9110" "15.5.14" "The server MAY terminate the request, if the protocol version in use allows it; otherwise, the server MAY close the connection."],
    text := "A request with content may be refused with 413 (Content Too Large), as content larger than the server is willing to process; the server may then close the connection. Otherwise the request is delivered." }

def tolerant10 : Requirement :=
  { id := "HTTP-1.0-REQUEST-LINE-TOLERANT", category := .http, level := .should,
    quotes :=
      [Quote.mk "RFC 1945" "B" "Clients should be tolerant in parsing the Status-Line and servers tolerant when parsing the Request-Line.",
       Quote.mk "RFC 1945" "B" "In particular, they should accept any amount of SP or HT characters between fields, even though only a single SP is required."],
    text := "An HTTP/1.0 request line that differs from the grammar only in its whitespace is accepted as the request it reads as. Rejecting it is permitted by RFC 9112 but goes against RFC 1945's recommendation." }

def pathInfoRestricted : Requirement :=
  { id := "RACK-PATH-INFO-RESTRICTED", category := .rack, level := .should,
    quotes :=
      [Quote.mk "RFC 3875" "4.1.5" "The server MAY impose restrictions and limitations on what values it permits for PATH_INFO, and MAY reject the request with an error if it encounters any values considered objectionable.",
       Quote.mk "RFC 3875" "4.1.5" "That MAY include any requests that would result in an encoded \"/\" being decoded into PATH_INFO, as this might represent a loss of information to the script."],
    text := "A request whose path holds an encoded slash (%2F), a dot-segment (. or .., also percent-encoded) or an encoded control octet may be refused with an error status as a value the server finds objectionable. Otherwise it is delivered like any other request." }

def contentLengthPresence : Requirement :=
  { id := "RACK-ENV-CONTENT-LENGTH-PRESENCE", category := .rack, level := .must,
    quotes :=
      [Quote.mk "RFC 3875" "4.1.2" "CONTENT_LENGTH = \"\" | 1*digit The server MUST set this meta-variable if and only if the request is accompanied by a message-body entity."],
    text := "A request with neither Content-Length nor Transfer-Encoding has no body, so CONTENT_LENGTH is absent (or empty, which RFC 3875 treats as unset)." }

def whitespaceNormalized : Requirement :=
  { id := "HTTP-FIELD-WHITESPACE-NORMALIZED", category := .http, level := .should,
    quotes :=
      [Quote.mk "RFC 9110" "5.6.3" "Any content known to be defined as OWS or RWS MAY be replaced with a single SP before interpreting it or forwarding the message downstream.",
       Quote.mk "RFC 9110" "5.6.3" "Any content known to be defined as BWS MAY be removed before interpreting it or forwarding the message downstream."],
    text := "For a field whose grammar uses OWS or RWS (Accept, Accept-Encoding, Accept-Language, Cache-Control, Connection, Content-Encoding, Expect, TE, Transfer-Encoding, Upgrade, User-Agent, Via), the HTTP_ variable may hold the value with each run of whitespace replaced by a single SP, besides the value as sent." }

def upgradeIgnored10 : Requirement :=
  { id := "HTTP-UPGRADE-IGNORED-IN-1.0", category := .http, level := .must,
    quotes :=
      [Quote.mk "RFC 9110" "7.8" "A server that receives an Upgrade header field in an HTTP/1.0 request MUST ignore that Upgrade field."],
    text := "The Upgrade field of an HTTP/1.0 request is ignored: rack.protocol is absent or empty, and the server does not switch protocols (no 101 response)." }

def cgiStringValues : Requirement :=
  { id := "RACK-ENV-CGI-STRING-VALUES", category := .rack, level := .must,
    quotes :=
      [Quote.mk "RFC 3875" "4.1.18" "The server MUST, if necessary, change the representation of the data (for example, the character set) to be appropriate for a CGI meta-variable.",
       Quote.mk "Rack SPEC" "CGI Variables" "The CGI keys (named without a period) must have String values and are reserved for the Rack specification."],
    text := "Every environment key without a period holds a String. The probe application records whether that holds for every such key." }

def ownKeysDotted : Requirement :=
  { id := "RACK-ENV-OWN-KEYS-DOTTED", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "CGI Variables" "The keys must contain at least one dot, and should be prefixed uniquely."],
    text := "Every environment key without a period is a CGI variable: one RFC 3875 defines (AUTH_TYPE, CONTENT_LENGTH, CONTENT_TYPE, GATEWAY_INTERFACE, PATH_INFO, PATH_TRANSLATED, QUERY_STRING, REMOTE_ADDR, REMOTE_HOST, REMOTE_IDENT, REMOTE_USER, REQUEST_METHOD, SCRIPT_NAME, SERVER_NAME, SERVER_PORT, SERVER_PROTOCOL, SERVER_SOFTWARE) or an HTTP_ variable. A server's own keys contain a period." }

def envLogger : Requirement :=
  { id := "RACK-ENV-LOGGER", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "rack.logger" "The logger must implement: info(message, &block), debug(message, &block), warn(message, &block), error(message, &block), fatal(message, &block)."],
    text := "When the environment has rack.logger, it responds to info, debug, warn, error and fatal." }

/-- Every requirement the oracle can cite. -/
def all : List Requirement :=
  [fieldWsBeforeColon,
   hostMissing,
   hostDuplicate,
   contentLengthInvalid,
   lineTerminator,
   leadingEmptyLine,
   requestLineWhitespace,
   whitespaceBeforeFields,
   obsFold,
   fieldValueNul,
   fieldValueControl,
   targetInvalid,
   targetAbsolute,
   versionMajor,
   versionMinor,
   expectUnknown,
   contentLengthRepeated,
   teAndCl,
   teHttp10,
   teNotChunked,
   teUnknown,
   envRequestMethod,
   envScriptName,
   envPathInfo,
   envQueryString,
   envServerProtocol,
   envHttpFields,
   envContentFields,
   envNoHttpContent,
   envHttpCorrespondence,
   invokeOnce,
   responseDelivered,
   methodUnrecognized,
   optionsAsterisk,
   singletonRepeated,
   inputBody,
   requestLineSyntax,
   targetControl,
   fieldLineSyntax,
   incompleteHead,
   fieldNameUnderscore,
   bodyIncomplete,
   chunkedMalformed,
   chunkSizeOverflow,
   chunkExtIgnored,
   trailerNotMerged,
   contentLengthOverflow,
   hostInvalid,
   connectionClose,
   connectionCloseAnnounced,
   http10Close,
   teCloseAfter,
   framingErrorClose,
   pipelineOrder,
   readBodyOrClose,
   headNoContent,
   headContentLength,
   noContentStatus,
   noInterimTo10,
   noChunkedTo10,
   responseVersion,
   fieldsTooLarge,
   targetTooLong,
   sizeLimits,
   malformedClose,
   envHash,
   urlScheme,
   urlSchemeLastHop,
   serverName,
   serverPort,
   cgiBinary,
   inputInterface,
   inputEof,
   errorsInterface,
   protocolKey,
   callables,
   pathInfoForm,
   methodNotImplemented,
   lengthRequired,
   connectResponse,
   connectPort,
   uriEmptyHost,
   targetUserinfo,
   httpsUnsecured,
   listEmptyElements,
   chunkedParams,
   connectRejectClose,
   noCarryover,
   requestLine8000,
   contentTooLarge,
   tolerant10,
   pathInfoRestricted,
   contentLengthPresence,
   whitespaceNormalized,
   upgradeIgnored10,
   cgiStringValues,
   ownKeysDotted,
   envLogger]

end Req

end RackProof
