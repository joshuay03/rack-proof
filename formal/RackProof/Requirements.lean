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
       Quote.mk "RFC 3875" "4.1.18" "Similarly, a header field that spans multiple lines MUST be merged onto a single line."],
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
      [Quote.mk "RFC 9112" "3.2" "Recipients of an invalid request-line SHOULD respond with either a 400 (Bad Request) error or a 301 (Moved Permanently) redirect with the request-target properly encoded."],
    text := "A request whose request-target matches none of the four forms, or a form not valid for its method, is answered with 400 and not delivered to the application." }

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
  { id := "HTTP-EXPECT-UNKNOWN", category := .http, level := .should,
    quotes :=
      [Quote.mk "RFC 9110" "10.1.1" "A server that receives an Expect field value containing a member other than 100-continue MAY respond with a 417 (Expectation Failed) status code to indicate that the unexpected expectation cannot be met."],
    text := "A request with an expectation other than 100-continue is delivered, or answered with an error." }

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
      [Quote.mk "RFC 9112" "6.1" "A server or client that receives an HTTP/1.0 message containing a Transfer-Encoding header field MUST treat the message as if the framing is faulty, even if a Content-Length is present, and close the connection after processing the message."],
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
      [Quote.mk "RFC 9112" "6.1" "A server that receives a request message with a transfer coding it does not understand SHOULD respond with 501 (Not Implemented)."],
    text := "A request with a transfer coding before chunked is answered with an error and not delivered to the application." }

def envRequestMethod : Requirement :=
  { id := "RACK-ENV-REQUEST-METHOD", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "REQUEST_METHOD" "The HTTP request method, such as \"GET\" or \"POST\". This cannot ever be an empty string, and so is always required.",
       Quote.mk "RFC 9112" "3.1" "The request method is case-sensitive."],
    text := "REQUEST_METHOD is the method of the request line, octet for octet." }

def envScriptName : Requirement :=
  { id := "RACK-ENV-SCRIPT-NAME", category := .rack, level := .must,
    quotes :=
      [Quote.mk "Rack SPEC" "SCRIPT_NAME" "The initial portion of the request URL's path that corresponds to the application object, so that the application knows its virtual location. This may be an empty string, if the application corresponds to the root of the server.",
       Quote.mk "Rack SPEC" "CGI Variables" "The environment is required to include these variables, adopted from The Common Gateway Interface (CGI), except when they'd be empty, but see below."],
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
       Quote.mk "Rack SPEC" "CONTENT_LENGTH" "The length of the request body, if any. It must consist of digits only."],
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
      [Quote.mk "Rack SPEC" "The Response" "Outgoing HTTP responses are generated from the response tuple generated by the application."],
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
       Quote.mk "RFC 9112" "7.1" "A recipient MUST be able to parse and decode the chunked transfer coding."],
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
      [],
    text := "The application must not be invoked before the complete request head, including its terminating empty line, has been received." }

def fieldNameUnderscore : Requirement :=
  { id := "SEC-FIELD-NAME-UNDERSCORE", category := .security, level := .must, policy := some "5",
    quotes :=
      [],
    text := "A field whose name contains an underscore must not share an environment key with another field. A server rejects the request, drops the field, or, when its key collides with no other field, delivers it." }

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
   fieldNameUnderscore]

end Req

end RackProof
