/-!
# Normative requirements

Every expectation the oracle emits is tied to one requirement with a stable
identifier, a category, a level and a citation of a pinned source.

Categories are reported separately:

* `http` — required by the pinned HTTP RFCs.
* `rack` — required by the pinned Rack specification.
* `security` — Rack Proof Security Policy: project requirements where the
  standards are silent. These are provisional until reviewed by the
  specification authority, and are never presented as RFC or Rack text.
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

structure Requirement where
  id : String
  category : Category
  level : Level
  /-- The pinned document and section the requirement comes from. -/
  source : String
  text : String
  deriving Repr

namespace Req

def rfc9112 (s : String) : String := s!"RFC 9112 (June 2022) §{s}"
def rfc9110 (s : String) : String := s!"RFC 9110 (June 2022) §{s}"
def rack (s : String) : String := s!"Rack SPEC (rack 3.2.9), {s}"
def rfc3875 (s : String) : String := s!"RFC 3875 (October 2004) §{s}"
def policy (s : String) : String := s!"Rack Proof Security Policy (provisional) {s}"

def fieldWsBeforeColon : Requirement :=
  { id := "HTTP-FIELD-WS-BEFORE-COLON", category := .http, level := .must,
    source := rfc9112 "5.1",
    text := "A server MUST reject, with a response status code of 400 (Bad Request), any received request message that contains whitespace between a header field name and colon." }

def hostMissing : Requirement :=
  { id := "HTTP-HOST-MISSING", category := .http, level := .must,
    source := rfc9112 "3.2",
    text := "A server MUST respond with a 400 (Bad Request) status code to any HTTP/1.1 request message that lacks a Host header field." }

def hostDuplicate : Requirement :=
  { id := "HTTP-HOST-DUPLICATE", category := .http, level := .must,
    source := rfc9112 "3.2",
    text := "A server MUST respond with a 400 (Bad Request) status code to any request message that contains more than one Host header field line." }

def contentLengthInvalid : Requirement :=
  { id := "HTTP-CONTENT-LENGTH-INVALID", category := .http, level := .must,
    source := rfc9112 "6.3" ++ "; " ++ rfc9110 "8.6",
    text := "If a message is received without Transfer-Encoding and with an invalid Content-Length header field, the message framing is invalid and the server MUST respond with a 400 (Bad Request) status code." }

def envRequestMethod : Requirement :=
  { id := "RACK-ENV-REQUEST-METHOD", category := .rack, level := .must,
    source := rack "The Request Environment, CGI Variables, REQUEST_METHOD",
    text := "REQUEST_METHOD is the HTTP request method. It is always required." }

def envScriptName : Requirement :=
  { id := "RACK-ENV-SCRIPT-NAME", category := .rack, level := .must,
    source := rack "The Request Environment, CGI Variables, SCRIPT_NAME",
    text := "SCRIPT_NAME is the initial portion of the request URL's path that corresponds to the application object. It is empty, and may then be omitted, when the application corresponds to the root of the server." }

def envPathInfo : Requirement :=
  { id := "RACK-ENV-PATH-INFO", category := .rack, level := .must,
    source := rack "The Request Environment, CGI Variables, PATH_INFO",
    text := "PATH_INFO is the remainder of the request URL's path, designating the location of the request's target within the application." }

def envQueryString : Requirement :=
  { id := "RACK-ENV-QUERY-STRING", category := .rack, level := .must,
    source := rack "The Request Environment, CGI Variables, QUERY_STRING",
    text := "QUERY_STRING is the portion of the request URL that follows the ?, if any. It may be empty, but is always required." }

def envServerProtocol : Requirement :=
  { id := "RACK-ENV-SERVER-PROTOCOL", category := .rack, level := .must,
    source := rack "The Request Environment, CGI Variables, SERVER_PROTOCOL",
    text := "SERVER_PROTOCOL is the HTTP version used for the request." }

def envHttpFields : Requirement :=
  { id := "RACK-ENV-HTTP-FIELDS", category := .rack, level := .must,
    source := rack "The Request Environment, HTTP_ Headers" ++ "; " ++ rfc3875 "4.1.18" ++ "; " ++ rfc9112 "5.1" ++ "; " ++ rfc9110 "5.3",
    text := "An HTTP_ variable, when present, carries the value of the corresponding request header field. The field value excludes leading and trailing whitespace; field lines with the same name are combined in order, separated by a comma." }

def envContentFields : Requirement :=
  { id := "RACK-ENV-CONTENT-FIELDS", category := .rack, level := .must,
    source := rack "The Request Environment, CGI Variables, CONTENT_TYPE and CONTENT_LENGTH; HTTP_ Headers",
    text := "CONTENT_TYPE and CONTENT_LENGTH, when present, carry the values of the Content-Type and Content-Length request fields." }

def envNoHttpContent : Requirement :=
  { id := "RACK-ENV-NO-HTTP-CONTENT", category := .rack, level := .must,
    source := rack "The Request Environment, HTTP_ Headers",
    text := "The environment must not contain the keys HTTP_CONTENT_TYPE or HTTP_CONTENT_LENGTH." }

def envHttpCorrespondence : Requirement :=
  { id := "RACK-ENV-HTTP-CORRESPONDENCE", category := .rack, level := .should,
    source := rack "The Request Environment, HTTP_ Headers",
    text := "The presence or absence of HTTP_ variables should correspond with the presence or absence of the appropriate HTTP header in the request." }

def invokeOnce : Requirement :=
  { id := "RACK-APP-INVOKED-ONCE", category := .rack, level := .must,
    source := rack "The Application",
    text := "A request that the specification accepts is delivered to the application exactly once, within the harness time limit." }

def responseDelivered : Requirement :=
  { id := "RACK-RESPONSE-DELIVERED", category := .rack, level := .must,
    source := rack "The Response" ++ "; " ++ rfc9112 "4",
    text := "The status and body returned by the application are delivered to the client." }

def requestLineSyntax : Requirement :=
  { id := "SEC-REQUEST-LINE-SYNTAX", category := .security, level := .must,
    source := policy "§1" ++ "; cf. " ++ rfc9112 "3",
    text := "A message whose first line is not a request line, even under the lenient whitespace parsing RFC 9112 §3 permits, MUST NOT be delivered to the application." }

def targetControl : Requirement :=
  { id := "SEC-TARGET-CONTROL-OCTET", category := .security, level := .must,
    source := policy "§2" ++ "; cf. " ++ rfc9112 "3.2",
    text := "A request whose request-target contains a control octet (0x00-0x1F or 0x7F) MUST NOT be delivered to the application." }

def fieldLineSyntax : Requirement :=
  { id := "SEC-FIELD-LINE-SYNTAX", category := .security, level := .must,
    source := policy "§3" ++ "; cf. " ++ rfc9112 "5",
    text := "A request containing a line in the field section that has no colon, or whose field name is empty or not a token, MUST NOT be delivered to the application." }

def incompleteHead : Requirement :=
  { id := "SEC-INCOMPLETE-HEAD", category := .security, level := .must,
    source := policy "§4" ++ "; cf. " ++ rfc9112 "2.1",
    text := "The application MUST NOT be invoked before the complete request head, including its terminating empty line, has been received." }

def lineTerminator : Requirement :=
  { id := "HTTP-LINE-TERMINATOR", category := .http, level := .must,
    source := rfc9112 "2.2" ++ "; " ++ rfc9110 "5.5",
    text := "The line terminator is CRLF. A recipient MAY recognize a single LF as a line terminator. A bare CR, or an LF that is not taken as a terminator, MUST be considered invalid or be replaced with SP before the element is processed." }

def leadingEmptyLine : Requirement :=
  { id := "HTTP-LEADING-EMPTY-LINE", category := .http, level := .should,
    source := rfc9112 "2.2",
    text := "A server that is expecting to receive and parse a request-line SHOULD ignore at least one empty line (CRLF) received prior to the request-line." }

def requestLineWhitespace : Requirement :=
  { id := "HTTP-REQUEST-LINE-WHITESPACE", category := .http, level := .should,
    source := rfc9112 "3",
    text := "Recipients of an invalid request-line SHOULD respond with a 400 (Bad Request) error; they MAY instead parse on whitespace-delimited word boundaries, treating any form of whitespace as the SP separator." }

def whitespaceBeforeFields : Requirement :=
  { id := "HTTP-WHITESPACE-BEFORE-FIELDS", category := .http, level := .must,
    source := rfc9112 "2.2",
    text := "A recipient that receives whitespace between the start-line and the first header field MUST either reject the message as invalid or consume each whitespace-preceded line without further processing of it." }

def obsFold : Requirement :=
  { id := "HTTP-OBS-FOLD", category := .http, level := .must,
    source := rfc9112 "5.2",
    text := "A server that receives an obs-fold in a request message MUST either reject the message by sending a 400 (Bad Request), or replace each received obs-fold with one or more SP octets prior to interpreting the field value." }

def fieldValueNul : Requirement :=
  { id := "HTTP-FIELD-VALUE-NUL", category := .http, level := .must,
    source := rfc9110 "5.5",
    text := "A recipient of CR, LF, or NUL within a field value MUST either reject the message or replace each of those characters with SP before further processing." }

def fieldValueControl : Requirement :=
  { id := "HTTP-FIELD-VALUE-CONTROL", category := .http, level := .should,
    source := rfc9110 "5.5",
    text := "Field values containing other CTL characters are also invalid; however, recipients MAY retain such characters for the sake of robustness." }

def targetInvalid : Requirement :=
  { id := "HTTP-REQUEST-TARGET-INVALID", category := .http, level := .should,
    source := rfc9112 "3" ++ "; " ++ rfc9112 "3.2",
    text := "Recipients of an invalid request-line SHOULD respond with either a 400 (Bad Request) error or a 301 (Moved Permanently) redirect with the request-target properly encoded." }

def targetAbsolute : Requirement :=
  { id := "HTTP-TARGET-ABSOLUTE-FORM", category := .http, level := .must,
    source := rfc9112 "3.2.2",
    text := "A server MUST accept the absolute-form in requests." }

def versionMajor : Requirement :=
  { id := "HTTP-VERSION-MAJOR", category := .http, level := .should,
    source := rfc9110 "15.6.6" ++ "; " ++ rfc9112 "2.3",
    text := "A server that does not support the major version of HTTP used in the request message answers 505 (HTTP Version Not Supported) rather than processing the message." }

def versionMinor : Requirement :=
  { id := "HTTP-VERSION-MINOR", category := .http, level := .should,
    source := rfc9110 "2.5",
    text := "A recipient that receives a message with a major version number that it implements and a minor version number higher than what it implements SHOULD process the message as if it were in the highest minor version within that major version to which the recipient is conformant." }

def methodUnrecognized : Requirement :=
  { id := "RACK-METHOD-FAITHFUL", category := .rack, level := .must,
    source := rack "The Request Environment, CGI Variables, REQUEST_METHOD" ++ "; " ++ rfc9110 "9.1",
    text := "REQUEST_METHOD is the HTTP request method, which is case-sensitive. A server that does not implement or allow a method answers with an error (501 or 405) instead of delivering the request." }

def optionsAsterisk : Requirement :=
  { id := "RACK-OPTIONS-ASTERISK", category := .rack, level := .must,
    source := rack "The Request Environment, CGI Variables, PATH_INFO" ++ "; " ++ rfc9112 "3.2.4",
    text := "An OPTIONS request in asterisk-form is about the server as a whole. The server answers it itself, or delivers it with PATH_INFO set to *." }

def expectUnknown : Requirement :=
  { id := "HTTP-EXPECT-UNKNOWN", category := .http, level := .should,
    source := rfc9110 "10.1.1",
    text := "A server that receives an Expect field value containing a member other than 100-continue MAY respond with a 417 (Expectation Failed)." }

def singletonRepeated : Requirement :=
  { id := "RACK-FIELD-REPEATED-SINGLETON", category := .rack, level := .must,
    source := rfc3875 "4.1.18" ++ "; " ++ rfc9110 "5.3",
    text := "If multiple header fields with the same field-name are received then the server MUST rewrite them as a single value having the same semantics. A field defined to carry a single value must not be sent twice, so a server may instead refuse the message." }

def contentLengthRepeated : Requirement :=
  { id := "HTTP-CONTENT-LENGTH-REPEATED", category := .http, level := .must,
    source := rfc9110 "8.6",
    text := "A recipient of a Content-Length header field value consisting of the same decimal value repeated as a comma-separated list MAY either reject the message as invalid or replace that invalid field value with a single instance of the decimal value." }

def teAndCl : Requirement :=
  { id := "HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH", category := .http, level := .must,
    source := rfc9112 "6.3" ++ "; " ++ rfc9112 "6.1",
    text := "If a message is received with both a Transfer-Encoding and a Content-Length header field, the Transfer-Encoding overrides the Content-Length. A server MAY reject the request as invalid or process it using the Transfer-Encoding alone." }

def teHttp10 : Requirement :=
  { id := "HTTP-TRANSFER-ENCODING-IN-1.0", category := .http, level := .must,
    source := rfc9112 "6.1",
    text := "A server that receives an HTTP/1.0 message containing a Transfer-Encoding header field MUST treat the message as if the framing is faulty, even if a Content-Length is present, and close the connection after processing the message." }

def teNotChunked : Requirement :=
  { id := "HTTP-TRANSFER-ENCODING-NOT-CHUNKED", category := .http, level := .must,
    source := rfc9112 "6.3",
    text := "If a Transfer-Encoding header field is present in a request and the chunked transfer coding is not the final encoding, the message body length cannot be determined reliably; the server MUST respond with the 400 (Bad Request) status code and then close the connection." }

def teUnknown : Requirement :=
  { id := "HTTP-TRANSFER-CODING-UNKNOWN", category := .http, level := .should,
    source := rfc9112 "6.1",
    text := "A server that receives a request message with a transfer coding it does not understand SHOULD respond with 501 (Not Implemented)." }

def inputBody : Requirement :=
  { id := "RACK-INPUT-BODY", category := .rack, level := .must,
    source := rack "The Input Stream" ++ "; " ++ rfc9112 "6" ++ "; " ++ rfc9112 "7.1",
    text := "The input stream contains the request body: exactly the octets framed by Content-Length, or the content of the chunks of a chunked body." }

def fieldNameUnderscore : Requirement :=
  { id := "SEC-FIELD-NAME-UNDERSCORE", category := .security, level := .must,
    source := policy "§5",
    text := "A field whose name contains an underscore MUST NOT share an environment key with another field. A server rejects the request, drops the field, or, when its key collides with no other field, delivers it." }

/-- Every requirement the oracle can cite. -/
def all : List Requirement :=
  [fieldWsBeforeColon, hostMissing, hostDuplicate, contentLengthInvalid,
   lineTerminator, leadingEmptyLine, requestLineWhitespace, whitespaceBeforeFields, obsFold,
   fieldValueNul, fieldValueControl, targetInvalid, targetAbsolute, versionMajor, versionMinor,
   expectUnknown, contentLengthRepeated, teAndCl, teHttp10, teNotChunked, teUnknown,
   envRequestMethod, envScriptName, envPathInfo, envQueryString, envServerProtocol,
   envHttpFields, envContentFields, envNoHttpContent, envHttpCorrespondence,
   invokeOnce, responseDelivered, methodUnrecognized, optionsAsterisk, singletonRepeated, inputBody,
   requestLineSyntax, targetControl, fieldLineSyntax, incompleteHead, fieldNameUnderscore]

end Req

end RackProof
