import RackProof.HTTP.Head
import RackProof.Requirements

/-!
# From a byte stream to permitted Rack observations

`judge` is the complete executable oracle. For the start of a client byte
stream it returns one of four outcomes:

* `incomplete` — no complete request head yet; the application must not have
  been invoked.
* `reject` — the application must not be invoked; a requirement says why and
  what responses are permitted.
* `accept` — the application must be invoked exactly once, and the Rack
  environment it observes must satisfy the listed expectations.
* `unsupported` — the input is outside the modeled domain, or the standards
  permit alternatives that are not modeled yet. The oracle makes no claim, and
  a harness must never count such a case as passing.

The domain is deliberately small: a single HTTP/1.0 or HTTP/1.1 request in
origin-form without a body.
-/

namespace RackProof.Rack

open RackProof RackProof.HTTP

/-! ## Octet helpers -/

def lower (b : Byte) : Byte := if 65 ≤ b && b ≤ 90 then b + 32 else b
def upper (b : Byte) : Byte := if 97 ≤ b && b ≤ 122 then b - 32 else b

def ascii (s : String) : Bytes := s.toUTF8.toList

/-- Render octets known to be ASCII (tokens) as a string. -/
def asciiString (bs : Bytes) : String := String.ofList (bs.map fun b => Char.ofNat b.toNat)

def isHex (b : Byte) : Bool := isDigit b || (65 ≤ b && b ≤ 70) || (97 ≤ b && b ≤ 102)

/-- `unreserved / sub-delims / ":" / "@"` — `pchar` without `pct-encoded`
(RFC 3986 §3.3), plus `%`, whose triplets are checked separately. -/
def isPcharByte (b : Byte) : Bool :=
  isAlpha b || isDigit b ||
    b == 45 || b == 46 || b == 95 || b == 126 ||                                   -- - . _ ~
    b == 33 || b == 36 || b == 38 || b == 39 || b == 40 || b == 41 || b == 42 ||    -- ! $ & ' ( ) *
    b == 43 || b == 44 || b == 59 || b == 61 ||                                     -- + , ; =
    b == 58 || b == 64 || b == 37                                                   -- : @ %

/-- Every `%` is followed by two hexadecimal digits. -/
def validPct : Bytes → Bool
  | [] => true
  | b :: rest =>
    if b = 37 then
      match rest with
      | h1 :: h2 :: rest' => isHex h1 && isHex h2 && validPct rest'
      | _ => false
    else validPct rest

def isControl (b : Byte) : Bool := b < 33 || b == 127

/-- All digits and non-empty: the `1*DIGIT` of `Content-Length`. -/
def decimal? (bs : Bytes) : Option Nat :=
  if bs ≠ [] ∧ bs.all isDigit then
    some (bs.foldl (fun n b => n * 10 + (b.toNat - 48)) 0)
  else none

/-! ## Outcomes -/

/-- Whether an environment key has to be there at all. -/
inductive Presence where
  /-- The key must be present. -/
  | required
  /-- The key may be absent. -/
  | optional
  /-- The key may be absent, but a recommendation says it should be present. -/
  | recommended (requirement : Requirement)

/-- What an observed Rack environment must contain for one key. -/
structure EnvExpect where
  key : String
  /-- If the key is present, its value must be one of these. More than one
  entry means the standards permit alternatives. -/
  permitted : List Bytes
  requirement : Requirement
  presence : Presence := .required

/-- Which responses are permitted when a request must be rejected. -/
inductive RejectResponse where
  /-- The server must answer with status 400. -/
  | status400
  /-- The server must answer with a 4xx or 5xx status, or close the
  connection without a response. -/
  | errorOrClose

def RejectResponse.name : RejectResponse → String
  | .status400 => "status-400" | .errorOrClose => "error-or-close"

/-- A reason not to accept a request: either a requirement to reject it, or a
statement that the oracle makes no claim about it. -/
inductive Refusal where
  | reject (requirement : Requirement) (response : RejectResponse) (detail : String)
  | unsupported (reason : String)

inductive Outcome where
  | incomplete
  | reject (requirement : Requirement) (response : RejectResponse) (detail : String)
  | unsupported (reason : String)
  | accept (head : Head) (consumed : Nat) (env : List EnvExpect)
      (absent : List (String × Requirement)) (httpKeys : List String)

def Refusal.toOutcome : Refusal → Outcome
  | .reject r resp d => .reject r resp d
  | .unsupported why => .unsupported why

/-! ## Request target -/

inductive Target where
  | origin (path query : Bytes)
  | control
  | otherForm
  | outsideGrammar

/-- Classify a request-target (RFC 9112 §3.2). Only origin-form is modeled. -/
def classifyTarget (t : Bytes) : Target :=
  if t.any isControl then .control
  else if t.head? ≠ some 47 then .otherForm
  else
    let path := t.takeWhile (· != 63)
    let query := (t.dropWhile (· != 63)).drop 1
    if path.all (fun b => isPcharByte b || b == 47) &&
        query.all (fun b => isPcharByte b || b == 47 || b == 63) && validPct t then
      .origin path query
    else .outsideGrammar

/-! ## Diagnosing syntax failures -/

def isLenientSpace (b : Byte) : Bool := b == 32 || b == 9 || b == 11 || b == 12

/-- Split on runs of whitespace, ignoring leading and trailing whitespace. -/
def words (l : Bytes) : List Bytes :=
  let step (acc : List Bytes × Bytes) (b : Byte) : List Bytes × Bytes :=
    if isLenientSpace b then
      (if acc.2 = [] then acc.1 else acc.1 ++ [acc.2], [])
    else (acc.1, acc.2 ++ [b])
  let (ws, cur) := l.foldl step ([], [])
  if cur = [] then ws else ws ++ [cur]

def isVersion (v : Bytes) : Bool :=
  match v with
  | [72, 84, 84, 80, 47, mj, 46, mn] => isDigit mj && isDigit mn
  | _ => false

/-- A line that is not a request line. RFC 9112 §3 lets a recipient parse the
request line on whitespace-delimited word boundaries instead; a line that such
a recipient would accept is not required to be rejected. -/
def judgeBadRequestLine (l : Bytes) : Refusal :=
  match words l with
  | [m, _, v] =>
    if m.all isTchar && isVersion v then
      .unsupported "request line differs from the grammar only in whitespace; RFC 9112 §3 permits lenient parsing, which is not modeled"
    else .reject Req.requestLineSyntax .errorOrClose "the first line is not a request line"
  | _ => .reject Req.requestLineSyntax .errorOrClose "the first line is not a request line"

/-- A line in the field section that is not a field line. -/
def judgeBadFieldLine (l : Bytes) : Refusal :=
  let name := l.takeWhile isTchar
  let rest := l.dropWhile isTchar
  if (l.head?.map isOWS).getD false then
    .unsupported "line folding (obs-fold); RFC 9112 §5.2 permits rejecting or unfolding, which is not modeled"
  else if name = [] then
    .reject Req.fieldLineSyntax .errorOrClose "a field line has an empty or invalid field name"
  else
    match rest with
    | [] => .reject Req.fieldLineSyntax .errorOrClose "a field line has no colon"
    | c :: _ =>
      if c = 58 then
        .unsupported "control octet in a field value; RFC 9110 §5.5 permits rejecting or replacing, which is not modeled"
      else if isOWS c && (rest.dropWhile isOWS).head? = some 58 then
        .reject Req.fieldWsBeforeColon .status400 "whitespace between a field name and the colon"
      else .reject Req.fieldLineSyntax .errorOrClose "a field line has an invalid field name"

/-! ## Fields -/

def fieldValues (fs : List Field) (lname : Bytes) : List Bytes :=
  (fs.filter fun f => f.name.map lower = lname).map (·.value)

/-- Distinct lowercased field names in order of first appearance. -/
def fieldNames (fs : List Field) : List Bytes :=
  fs.foldl (fun acc f =>
    let n := f.name.map lower
    if acc.contains n then acc else acc ++ [n]) []

def joinWith (sep : Bytes) : List Bytes → Bytes
  | [] => []
  | [v] => v
  | v :: vs => v ++ sep ++ joinWith sep vs

/-- The permitted renderings of a field's combined value (RFC 9110 §5.3):
values in order, separated by a comma with optional whitespace. A recipient
may render that separator as `","` or `", "`. -/
def combined (values : List Bytes) : List Bytes :=
  match values with
  | [v] => [v]
  | vs => [joinWith [44] vs, joinWith [44, 32] vs]

/-- The CGI-style environment key for a lowercased field name. -/
def envKey (lname : Bytes) : String :=
  let mapped := asciiString (lname.map fun b => if b = 45 then 95 else upper b)
  if mapped = "CONTENT_TYPE" || mapped = "CONTENT_LENGTH" then mapped else "HTTP_" ++ mapped

def supportedMethods : List Bytes :=
  ["GET", "HEAD", "POST", "PUT", "DELETE", "OPTIONS", "PATCH"].map ascii

def unsupportedFields : List Bytes :=
  ["transfer-encoding", "expect", "upgrade"].map ascii

/-- Fields defined to carry a single value. RFC 9110 §5.3 forbids a sender to
repeat them and does not say what a recipient does when one is repeated, so a
request that repeats one is outside the modeled domain. `Host` and
`Content-Length` have rules of their own. -/
def singletonFields : List Bytes :=
  ["authorization", "content-type", "cookie", "date", "from", "if-modified-since", "if-range",
   "if-unmodified-since", "max-forwards", "origin", "proxy-authorization", "range", "referer",
   "user-agent"].map ascii

/-! ## Interpreting a request head -/

/-- Reasons not to accept a syntactically valid request head, if any. Checks
that place a request outside the modeled domain come before checks that
require rejection, so that a rejection is only demanded of requests the model
otherwise covers. -/
def refuse (h : Head) : Option Refusal :=
  let line := h.line
  let fs := h.fields
  let hosts := fieldValues fs (ascii "host")
  let lengths := fieldValues fs (ascii "content-length")
  if ¬(line.major = 49 ∧ (line.minor = 48 ∨ line.minor = 49)) then
    some (.unsupported "HTTP version other than 1.0 or 1.1")
  else
  match classifyTarget line.target with
  | .control =>
    some (.reject Req.targetControl .errorOrClose "the request-target contains a control octet")
  | .otherForm => some (.unsupported "request-target is not in origin-form")
  | .outsideGrammar =>
    some (.unsupported "request-target is outside the origin-form grammar; RFC 9112 §3.2 recommends but does not require rejection")
  | .origin _ _ =>
  if ¬ supportedMethods.contains line.method then
    some (.unsupported "request method outside the modeled set")
  else if fs.any (fun f => f.name.contains 95) then
    some (.unsupported "field name containing an underscore; its environment key is ambiguous and policy is not decided")
  else if fs.any (fun f => unsupportedFields.contains (f.name.map lower)) then
    some (.unsupported "Transfer-Encoding, Expect and Upgrade are not modeled")
  else if singletonFields.any (fun n => (fieldValues fs n).length > 1) then
    some (.unsupported "repeated field that is defined to carry a single value; RFC 9110 §5.3 does not say how a recipient treats it")
  else if hosts.length > 1 then
    some (.reject Req.hostDuplicate .status400 "more than one Host field line")
  else if line.minor = 49 ∧ hosts.length = 0 then
    some (.reject Req.hostMissing .status400 "HTTP/1.1 request without a Host field")
  else if lengths.any (·.contains 44) then
    some (.unsupported "Content-Length given as a list; RFC 9110 §8.6 permits accepting or rejecting")
  else if lengths.any (fun v => (decimal? v).isNone) then
    some (.reject Req.contentLengthInvalid .status400 "Content-Length is not a decimal number")
  else if lengths.length > 1 then
    if (lengths.map decimal?).eraseDups.length > 1 then
      some (.reject Req.contentLengthInvalid .status400 "Content-Length field lines disagree")
    else some (.unsupported "repeated identical Content-Length; RFC 9110 §8.6 permits accepting or rejecting")
  else if lengths.any (· ≠ [48]) then
    some (.unsupported "request with a body (Content-Length other than 0) is not modeled")
  else none

/-- What the application must observe for an accepted request head. -/
def expectations (h : Head) : List EnvExpect :=
  let line := h.line
  let fs := h.fields
  let (path, query) : Bytes × Bytes :=
    match classifyTarget line.target with
    | .origin p q => (p, q)
    | _ => ([], [])
  let version := ascii "HTTP/1." ++ [line.minor]
  let base : List EnvExpect :=
    [⟨"REQUEST_METHOD", [line.method], Req.envRequestMethod, .required⟩,
     ⟨"SCRIPT_NAME", [[]], Req.envScriptName, .optional⟩,
     ⟨"PATH_INFO", [path], Req.envPathInfo, .required⟩,
     ⟨"QUERY_STRING", [query], Req.envQueryString, .required⟩,
     ⟨"SERVER_PROTOCOL", [version], Req.envServerProtocol, .required⟩]
  let fieldEnv : List EnvExpect := (fieldNames fs).map fun n =>
    let key := envKey n
    if key.startsWith "HTTP_" then
      ⟨key, combined (fieldValues fs n), Req.envHttpFields, .recommended Req.envHttpCorrespondence⟩
    else ⟨key, combined (fieldValues fs n), Req.envContentFields, .optional⟩
  base ++ fieldEnv

/-- Decide what a server must do with a syntactically valid request head. -/
def interpret (h : Head) (consumed : Nat) : Outcome :=
  match refuse h with
  | some r => r.toOutcome
  | none =>
    let env := expectations h
    .accept h consumed env
      [("HTTP_CONTENT_TYPE", Req.envNoHttpContent), ("HTTP_CONTENT_LENGTH", Req.envNoHttpContent)]
      ((env.map (·.key)).filter (·.startsWith "HTTP_"))

/-- The outcome a server is held to, given the syntactic verdict. -/
def ofParse : Parse → Outcome
  | .incomplete => .incomplete
  | .invalid .bareLineBreak =>
    .unsupported "bare CR or LF in the request head; RFC 9112 §2.2 permits alternatives that are not modeled"
  | .invalid .leadingEmptyLine =>
    .unsupported "empty line before the request line; RFC 9112 §2.2 recommends ignoring it, which is not modeled"
  | .invalid (.badRequestLine l) => (judgeBadRequestLine l).toOutcome
  | .invalid (.badFieldLine l) => (judgeBadFieldLine l).toOutcome
  | .head h consumed => interpret h consumed

/-- The executable oracle: the outcome a server is held to for a byte stream. -/
def judge (bs : Bytes) : Outcome := ofParse (parseHead bs)

/-- The outcome a server is held to after receiving the given fragments. -/
def judgeChunks (chunks : List Bytes) : Outcome := ofParse (receive chunks)

end RackProof.Rack
