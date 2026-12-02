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

/-- Every requirement the oracle can cite. -/
def all : List Requirement :=
  [fieldWsBeforeColon, hostMissing, hostDuplicate, contentLengthInvalid,
   envRequestMethod, envScriptName, envPathInfo, envQueryString, envServerProtocol,
   envHttpFields, envContentFields, envNoHttpContent, envHttpCorrespondence,
   invokeOnce, responseDelivered,
   requestLineSyntax, targetControl, fieldLineSyntax, incompleteHead]

end Req

end RackProof
