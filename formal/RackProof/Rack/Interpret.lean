import RackProof.HTTP.Head
import RackProof.HTTP.Body
import RackProof.Requirements

/-!
# From a byte stream to permitted Rack observations

`judge` is the complete executable oracle. For the start of a client byte
stream it returns one of five outcomes:

* `incomplete` — no complete request head yet; the application must not have
  been invoked.
* `reject` — the application must not be invoked; a requirement says why and
  what responses are permitted.
* `accept` — the application must be invoked exactly once, and the Rack
  environment and request body it observes must satisfy the listed
  expectations.
* `choice` — the standards permit several behaviors. Each alternative is
  itself an outcome, and a server conforms if it satisfies any one of them.
* `unsupported` — the input is outside the modeled domain. The oracle makes no
  claim, and a harness must never count such a case as passing.

The domain is a single HTTP/1 request with a complete body. What a server may
do while a body is still arriving depends on whether it streams, and is not
modeled.

Only the strict path, through `parseHead`, is covered by the theorems in
`RackProof.Proofs`. The lenient parser, target and body handling in this file
are executable definitions tied to cited requirements.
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

/-- A value pattern: segments separated by one or more `SP`. A plain value is
a single segment. Several segments arise only from unfolded line folding,
where RFC 9112 §5.2 leaves the number of `SP` octets to the recipient. -/
abbrev Pattern := List Bytes

/-- A field as interpreted: its name, a representative value, and the pattern
an observed value must match. -/
structure PField where
  name : Bytes
  value : Bytes
  pattern : Pattern
  /-- Set when a rule other than the general one governs this field's value,
  so that a wrong value is reported under that rule. -/
  governedBy : Option Requirement := none

/-- A request head as interpreted, from either the strict or lenient parser. -/
structure Request where
  line : RequestLine
  fields : List PField

def Request.ofHead (h : Head) : Request :=
  ⟨h.line, h.fields.map fun f => ⟨f.name, f.value, [f.value], none⟩⟩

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
  /-- If the key is present, its value must match one of these. More than one
  entry means the standards permit alternatives. -/
  permitted : List Pattern
  requirement : Requirement
  presence : Presence := .required

/-- Which responses are permitted when a request is not delivered. -/
inductive RejectResponse where
  /-- The server must answer with status 400. -/
  | status400
  /-- The server must answer with a 4xx or 5xx status, or close the
  connection without a response. -/
  | errorOrClose
  /-- The server answers the request itself, with any status. -/
  | anyResponse

def RejectResponse.name : RejectResponse → String
  | .status400 => "status-400" | .errorOrClose => "error-or-close" | .anyResponse => "any-response"

/-- What the application must observe for a delivered request. -/
structure Accept where
  env : List EnvExpect
  absent : List (String × Requirement)
  httpKeys : List String
  /-- The request body the application must be able to read. -/
  body : Bytes
  /-- How many octets after the head the body occupies on the wire. -/
  bodyWire : Nat
  /-- The requirement violated if the application reads a different body. -/
  bodyRequirement : Requirement
  /-- The requirement violated if the request is not delivered exactly once. -/
  invokeRequirement : Requirement

inductive Outcome where
  | incomplete
  | reject (requirement : Requirement) (response : RejectResponse) (detail : String)
  | unsupported (reason : String)
  | accept (request : Request) (headLength : Nat) (expect : Accept)
  | choice (requirement : Requirement) (detail : String) (alternatives : List Outcome)

/-- Every outcome except delivering the request as it stands. -/
inductive NonAccept where
  | reject (requirement : Requirement) (response : RejectResponse) (detail : String)
  | unsupported (reason : String)
  | choice (requirement : Requirement) (detail : String) (alternatives : List Outcome)

def NonAccept.toOutcome : NonAccept → Outcome
  | .reject r resp d => .reject r resp d
  | .unsupported why => .unsupported why
  | .choice r d alts => .choice r d alts

/-! ## Request target -/

inductive Target where
  | origin (path query : Bytes)
  | absolute (authority path query : Bytes) (emptyPath : Bool)
  | asterisk
  | authority
  | control
  | invalid

/-- Path and query of an origin-form target, if it matches the grammar. -/
def originParts (t : Bytes) : Option (Bytes × Bytes) :=
  let path := t.takeWhile (· != 63)
  let query := (t.dropWhile (· != 63)).drop 1
  if t.head? = some 47 && path.all (fun b => isPcharByte b || b == 47) &&
      query.all (fun b => isPcharByte b || b == 47 || b == 63) && validPct t then
    some (path, query)
  else none

/-- Strip `http://` or `https://`, compared case-insensitively. -/
def stripScheme (t : Bytes) : Option Bytes :=
  let l := t.map lower
  if (ascii "http://").isPrefixOf l then some (t.drop 7)
  else if (ascii "https://").isPrefixOf l then some (t.drop 8)
  else none

def isAuthorityByte (b : Byte) : Bool :=
  isAlpha b || isDigit b || b == 45 || b == 46 || b == 95 || b == 126 || b == 58 || b == 64 ||
    b == 91 || b == 93

/-- `uri-host ":" port`, the target of `CONNECT` (RFC 9112 §3.2.3). -/
def isAuthorityForm (t : Bytes) : Bool :=
  let host := t.takeWhile (· != 58)
  let port := (t.dropWhile (· != 58)).drop 1
  host ≠ [] && host.all (fun b => isAlpha b || isDigit b || b == 45 || b == 46) &&
    port ≠ [] && port.all isDigit

/-- Classify a request-target (RFC 9112 §3.2). -/
def classifyTarget (t : Bytes) : Target :=
  if t.any isControl then .control
  else if t = [42] then .asterisk
  else if t.head? = some 47 then
    match originParts t with
    | some (p, q) => .origin p q
    | none => .invalid
  else
    match stripScheme t with
    | some rest =>
      let authority := rest.takeWhile (fun b => b != 47 && b != 63)
      let tail := rest.dropWhile (fun b => b != 47 && b != 63)
      -- An absolute-form target with an empty path denotes the path "/".
      let emptyPath := tail.head? ≠ some 47
      let tail := if emptyPath then 47 :: tail else tail
      match originParts tail with
      | some (p, q) =>
        if authority ≠ [] && authority.all isAuthorityByte then .absolute authority p q emptyPath
        else .invalid
      | none => .invalid
    | none => if isAuthorityForm t then .authority else .invalid

/-! ## Fields -/

def fieldValues (fs : List PField) (lname : Bytes) : List Bytes :=
  (fs.filter fun f => f.name.map lower = lname).map (·.value)

def fieldPatterns (fs : List PField) (lname : Bytes) : List Pattern :=
  (fs.filter fun f => f.name.map lower = lname).map (·.pattern)

/-- Distinct lowercased field names in order of first appearance. -/
def fieldNames (fs : List PField) : List Bytes :=
  fs.foldl (fun acc f =>
    let n := f.name.map lower
    if acc.contains n then acc else acc ++ [n]) []

def joinWith (sep : Bytes) : List Bytes → Bytes
  | [] => []
  | [v] => v
  | v :: vs => v ++ sep ++ joinWith sep vs

/-- Join two patterns with a literal separator between them. -/
def glue (p : Pattern) (sep : Bytes) (q : Pattern) : Pattern :=
  p.dropLast ++ [p.getLast?.getD [] ++ sep ++ q.head?.getD []] ++ q.drop 1

def joinPatterns (sep : Bytes) : List Pattern → Pattern
  | [] => [[]]
  | [p] => p
  | p :: ps => glue p sep (joinPatterns sep ps)

/-- The permitted renderings of a field's combined value (RFC 9110 §5.3):
values in order, separated by a comma with optional whitespace. A recipient
may render that separator as `","` or `", "`. -/
def combined (values : List Pattern) : List Pattern :=
  match values with
  | [v] => [v]
  | vs => [joinPatterns [44] vs, joinPatterns [44, 32] vs]

/-- The CGI-style environment key for a lowercased field name. -/
def envKey (lname : Bytes) : String :=
  let mapped := asciiString (lname.map fun b => if b = 45 then 95 else upper b)
  if mapped = "CONTENT_TYPE" || mapped = "CONTENT_LENGTH" then mapped else "HTTP_" ++ mapped

/-- Methods every Rack server is expected to deliver. Any other token is a
valid method that a server may decline with an error. -/
def supportedMethods : List Bytes :=
  ["GET", "HEAD", "POST", "PUT", "DELETE", "OPTIONS", "PATCH"].map ascii

/-- Fields defined to carry a single value. `Host` and `Content-Length` have
rules of their own. -/
def singletonFields : List Bytes :=
  ["authorization", "content-type", "cookie", "date", "from", "if-modified-since", "if-range",
   "if-unmodified-since", "max-forwards", "origin", "proxy-authorization", "range", "referer",
   "user-agent"].map ascii

/-- Split on commas and trim each member. -/
def members (v : Bytes) : List Bytes :=
  let step (acc : List Bytes × Bytes) (b : Byte) : List Bytes × Bytes :=
    if b = 44 then (acc.1 ++ [acc.2], []) else (acc.1, acc.2 ++ [b])
  let (ms, cur) := v.foldl step ([], [])
  (ms ++ [cur]).map trimOWS

def decimalText (n : Nat) : Bytes := ascii (toString n)

/-! ## Message body -/

/-- How the body after a request head is framed. -/
inductive Frame where
  | refuse (r : NonAccept)
  /-- The body's content and wire length, the permitted values and presence
  of `CONTENT_LENGTH` if the framing determines them, and the requirements
  under which the server may reject instead. -/
  | body (content : Bytes) (wire : Nat) (contentLength : Option (List Bytes))
      (presence : Presence) (mayReject : List (Requirement × RejectResponse × String))

/-- Frame the body of a request (RFC 9112 §6.3). -/
def frame (req : Request) (rest : Bytes) : Frame :=
  let te := fieldValues req.fields (ascii "transfer-encoding")
  let cl := fieldValues req.fields (ascii "content-length")
  if te ≠ [] then
    let codings := ((te.flatMap members).map (·.map lower)).filter (· ≠ [])
    if codings.getLast? ≠ some (ascii "chunked") then
      -- §6.3 asks for 400; §6.1 asks for 501 when the coding is not understood.
      .refuse (.reject Req.teNotChunked .errorOrClose "chunked is not the final transfer coding")
    else if codings.length > 1 then
      .refuse (.reject Req.teUnknown .errorOrClose "a transfer coding other than chunked")
    else
      match decodeChunked rest with
      | .incomplete =>
        .refuse (.unsupported "the chunked body is not complete; what a streaming server may do meanwhile is not modeled")
      | .malformed =>
        .refuse (.unsupported "the chunked body is malformed; what a streaming server may have done before noticing is not modeled")
      | .done content wire =>
        .body content wire (some [decimalText content.length]) .optional
          ((if req.line.minor = 48 then
              [(Req.teHttp10, .errorOrClose, "Transfer-Encoding in an HTTP/1.0 request")] else []) ++
           (if cl ≠ [] then
              [(Req.teAndCl, .errorOrClose, "both Transfer-Encoding and Content-Length")] else []))
  else
    let ms := cl.flatMap members
    match ms with
    | [] => .body [] 0 none .optional []
    | first :: _ =>
      if ms.any (fun v => (decimal? v).isNone) then
        .refuse (.reject Req.contentLengthInvalid .status400 "Content-Length is not a decimal number")
      else if (ms.map decimal?).eraseDups.length > 1 then
        .refuse (.reject Req.contentLengthInvalid .status400 "Content-Length values disagree")
      else
        let n := (decimal? first).getD 0
        if rest.length < n then
          .refuse (.unsupported "the body is not complete; what a streaming server may do meanwhile is not modeled")
        else
          .body (rest.take n) n (some ([first, decimalText n].eraseDups))
            (if n = 0 then .optional else .required)
            (if ms.length > 1 then
               [(Req.contentLengthRepeated, .status400, "Content-Length repeated with the same value")]
             else [])

/-! ## Expectations -/

/-- Everything that determines what the application must observe. -/
structure Shape where
  method : Bytes
  /-- Permitted values of `PATH_INFO`, and whether it may be absent. -/
  pathInfo : List Bytes
  pathInfoPresence : Presence
  query : Bytes
  /-- Permitted values of `SERVER_PROTOCOL`. -/
  protocols : List Bytes
  fields : List PField
  /-- A further permitted value of `HTTP_HOST`: the authority of an
  absolute-form target, which overrides `Host` (RFC 9112 §3.2.2). -/
  hostAlso : Option Bytes
  body : Bytes
  bodyWire : Nat
  contentLength : Option (List Bytes)
  contentLengthPresence : Presence
  invokeRequirement : Requirement
  /-- The requirements a wrong method, body or `CONTENT_LENGTH` is reported
  under: the general ones, or the rule that grants a latitude in play. -/
  methodRequirement : Requirement
  bodyRequirement : Requirement
  lengthRequirement : Requirement
  /-- Environment keys governed by a rule other than the general one. -/
  keyRequirements : List (String × Requirement)

/-- Fields a server that decodes the body may remove. -/
def framingFields : List Bytes := ["transfer-encoding"].map ascii

def expectations (s : Shape) : Accept :=
  let base : List EnvExpect :=
    [⟨"REQUEST_METHOD", [[s.method]], s.methodRequirement, .required⟩,
     ⟨"SCRIPT_NAME", [[[]]], Req.envScriptName, .optional⟩,
     ⟨"PATH_INFO", s.pathInfo.map ([·]), Req.envPathInfo, s.pathInfoPresence⟩,
     ⟨"QUERY_STRING", [[s.query]], Req.envQueryString, .required⟩,
     ⟨"SERVER_PROTOCOL", s.protocols.map ([·]), Req.envServerProtocol, .required⟩]
  let names := (fieldNames s.fields).filter fun n =>
    ¬(s.contentLength.isSome ∧ n = ascii "content-length")
  let fieldEnv : List EnvExpect := names.map fun n =>
    let key := envKey n
    let pats := combined (fieldPatterns s.fields n)
    let governing : Option Requirement :=
      ((s.keyRequirements.find? fun kr => kr.1 = key).map (·.2)).orElse fun _ =>
        (s.fields.filter fun f => f.name.map lower = n).findSome? (·.governedBy)
    if key.startsWith "HTTP_" then
      let pats := if n = ascii "host" then pats ++ (s.hostAlso.map ([·])).toList else pats
      ⟨key, pats, governing.getD Req.envHttpFields,
        if framingFields.contains n then .optional else .recommended Req.envHttpCorrespondence⟩
    else ⟨key, pats, governing.getD Req.envContentFields, .optional⟩
  let lengthEnv : List EnvExpect :=
    match s.contentLength with
    | some vs => [⟨"CONTENT_LENGTH", vs.map ([·]), s.lengthRequirement, s.contentLengthPresence⟩]
    | none => []
  let env := base ++ fieldEnv ++ lengthEnv
  { env := env
    absent := [("HTTP_CONTENT_TYPE", Req.envNoHttpContent), ("HTTP_CONTENT_LENGTH", Req.envNoHttpContent)]
    httpKeys := (env.map (·.key)).filter (·.startsWith "HTTP_")
    body := s.body
    bodyWire := s.bodyWire
    bodyRequirement := s.bodyRequirement
    invokeRequirement := s.invokeRequirement }

/-! ## Interpreting a request head -/

/-- Either the request is delivered as it stands, or it is not. -/
inductive Decision where
  | refuse (r : NonAccept)
  | deliver (a : Accept)

/-- A reason the server may decline: a requirement, and the outcomes it
permits besides the one being wrapped. -/
structure Wrapper where
  requirement : Requirement
  detail : String
  alternatives : List Outcome

def mayReject (r : Requirement) (response : RejectResponse) (detail : String) : Wrapper :=
  ⟨r, detail, [.reject r response detail]⟩

/-- Apply wrappers innermost first. -/
def wrapAll (ws : List Wrapper) (inner : Outcome) : Outcome :=
  ws.foldl (fun o w => .choice w.requirement w.detail (w.alternatives ++ [o])) inner

/-- Permitted `PATH_INFO` values, whether it may be absent, the query, and an
overriding authority, for a target a request may carry. An absolute-form
target with an empty path targets the application root without a trailing
slash, for which the Rack specification allows an empty `PATH_INFO`. -/
def targetParts : Target → Option (List Bytes × Presence × Bytes × Option Bytes)
  | .origin p q => some ([p], .required, q, none)
  | .absolute a p q emptyPath =>
    some (if emptyPath then [p, []] else [p], if emptyPath then .optional else .required, q, some a)
  | _ => none

/-- Decide what a server must do with a request head and the octets after it.
Checks that make a request undeliverable come first; then the body is framed;
then every latitude the standards give the server is recorded as a choice
around the expectations. -/
def decide (req : Request) (rest : Bytes) : Decision :=
  let line := req.line
  let fs := req.fields
  let hosts := fieldValues fs (ascii "host")
  let target := classifyTarget line.target
  let isOptions := line.method = ascii "OPTIONS"
  let isConnect := line.method = ascii "CONNECT"
  let parts : Option (List Bytes × Presence × Bytes × Option Bytes) :=
    match target with
    | .authority => if isConnect then some ([line.target], .required, [], none) else none
    | .asterisk => if isOptions then some ([[42]], .required, [], none) else none
    | t => targetParts t
  -- Reasons that let the server decline whatever else is true of the request.
  let declines : List (Requirement × RejectResponse × String) :=
    (if fs.any (fun f => f.name.contains 95) then
       [(Req.fieldNameUnderscore, .errorOrClose, "a field name contains an underscore")] else []) ++
    (if singletonFields.any (fun n => (fieldValues fs n).length > 1) then
       [(Req.singletonRepeated, .errorOrClose, "a field defined to carry a single value is repeated")]
     else []) ++
    (if ((fieldValues fs (ascii "expect")).flatMap members).any
          (fun m => m.map lower ≠ ascii "100-continue") then
       [(Req.expectUnknown, .errorOrClose, "an expectation other than 100-continue")] else []) ++
    (if ¬ supportedMethods.contains line.method then
       [(Req.methodUnrecognized, .errorOrClose, "a method the server need not implement")] else []) ++
    (if line.minor ≠ 48 ∧ line.minor ≠ 49 then
       [(Req.versionMinor, .errorOrClose, "HTTP/1 minor version above 1")] else [])
  -- A required rejection, when the server may also decline for another
  -- reason: either response is permitted.
  let refuse (r : Requirement) (response : RejectResponse) (detail : String) : Decision :=
    if declines = [] then .refuse (.reject r response detail)
    else .refuse (.choice r detail
      (declines.map (fun (q, resp, d) => Outcome.reject q resp d) ++ [.reject r response detail]))
  if line.major ≠ 49 then
    .refuse (.reject Req.versionMajor .errorOrClose "HTTP major version other than 1")
  else if line.target.any isControl then
    .refuse (.reject Req.targetControl .errorOrClose "the request-target contains a control octet")
  else
  match parts with
  | none => refuse Req.targetInvalid .status400 "the request-target is not valid for this method"
  | some (paths, pathPresence, query, authority) =>
  if hosts.length > 1 then
    refuse Req.hostDuplicate .status400 "more than one Host field line"
  else if line.minor ≠ 48 ∧ hosts.length = 0 then
    refuse Req.hostMissing .status400 "HTTP/1.1 request without a Host field"
  else
  match frame req rest with
  | .refuse (.reject r response detail) => refuse r response detail
  | .refuse r => .refuse r
  | .body content wire contentLength presence framingRejects =>
  let key (f : PField) := envKey (f.name.map lower)
  let plain := fs.filter fun f => ¬ f.name.contains 95
  let underscored := fs.filter fun f => f.name.contains 95
  let reserved := ["CONTENT_LENGTH", "CONTENT_TYPE", "HTTP_HOST", "HTTP_TRANSFER_ENCODING"]
  let collides := underscored.any fun u =>
    reserved.contains (key u) ||
      fs.any (fun f => key f = key u ∧ f.name.map lower ≠ u.name.map lower)
  let shape (fields : List PField) : Shape :=
    { method := line.method, pathInfo := paths, pathInfoPresence := pathPresence, query := query,
      protocols :=
        if line.minor = 48 ∨ line.minor = 49 then [ascii "HTTP/1." ++ [line.minor]]
        else [ascii "HTTP/1.1", ascii "HTTP/1." ++ [line.minor]],
      fields := fields, hostAlso := authority, body := content, bodyWire := wire,
      contentLength := contentLength, contentLengthPresence := presence,
      invokeRequirement := if authority.isSome then Req.targetAbsolute else Req.invokeOnce,
      methodRequirement :=
        if supportedMethods.contains line.method then Req.envRequestMethod else Req.methodUnrecognized,
      bodyRequirement :=
        match framingRejects.head? with
        | some (r, _, _) => if r.id = Req.contentLengthRepeated.id then Req.inputBody else r
        | none => Req.inputBody,
      lengthRequirement := (framingRejects.head?.map (·.1)).getD Req.envContentFields,
      keyRequirements := underscored.map fun u => (key u, Req.fieldNameUnderscore) }
  let dropped := Outcome.accept req 0 (expectations (shape plain))
  let underscoreWrappers : List Wrapper :=
    if underscored = [] then []
    else
      [⟨Req.fieldNameUnderscore, "a field name contains an underscore",
        [.reject Req.fieldNameUnderscore .errorOrClose "a field name contains an underscore"] ++
          (if collides then [] else [dropped])⟩]
  let wrappers : List Wrapper :=
    underscoreWrappers ++
    framingRejects.map (fun (r, response, detail) => mayReject r response detail) ++
    (if target matches .asterisk then
       [mayReject Req.optionsAsterisk .anyResponse "OPTIONS in asterisk-form"]
     else []) ++
    (declines.filter fun (q, _, _) => q.id ≠ Req.fieldNameUnderscore.id).map
      (fun (r, response, detail) => mayReject r response detail)
  let expect := expectations (shape (if collides then plain else fs))
  match wrappers.reverse with
  | [] => .deliver expect
  | last :: earlier =>
    .refuse (.choice last.requirement last.detail
      (last.alternatives ++ [wrapAll earlier.reverse (.accept req 0 expect)]))

/-- Give every delivery inside an outcome its head length. -/
def withHeadLength (n : Nat) : Outcome → Outcome
  | .accept r _ a => .accept r n a
  | .choice r d alts => .choice r d (alts.attach.map fun ⟨o, _⟩ => withHeadLength n o)
  | o => o

def NonAccept.withHeadLength (n : Nat) : NonAccept → NonAccept
  | .choice r d alts => .choice r d (alts.map (Rack.withHeadLength n))
  | r => r

/-- The outcome for a request head occupying `n` octets, followed by `rest`. -/
def interpret (req : Request) (n : Nat) (rest : Bytes) : Outcome :=
  match decide req rest with
  | .refuse r => (r.withHeadLength n).toOutcome
  | .deliver a => .accept req n a

/-! ## Lenient parsing

Where strict parsing fails, RFC 9112 often lets a recipient continue anyway.
The functions below parse as leniently as the RFCs permit and record every
deviation, so that the outcome can be a choice between rejecting and
proceeding. -/

inductive Deviation where
  | bareLF | bareCR | leadingEmptyLine | requestLineWhitespace | whitespaceBeforeFields
  | obsFold | nul | control
  deriving DecidableEq

def Deviation.requirement : Deviation → Requirement
  | .bareLF | .bareCR => Req.lineTerminator
  | .leadingEmptyLine => Req.leadingEmptyLine
  | .requestLineWhitespace => Req.requestLineWhitespace
  | .whitespaceBeforeFields => Req.whitespaceBeforeFields
  | .obsFold => Req.obsFold
  | .nul => Req.fieldValueNul
  | .control => Req.fieldValueControl

def Deviation.describe : Deviation → String
  | .bareLF => "an LF without CR"
  | .bareCR => "a CR without LF"
  | .leadingEmptyLine => "an empty line before the request line"
  | .requestLineWhitespace => "a request line that differs from the grammar only in whitespace"
  | .whitespaceBeforeFields => "whitespace between the request line and the first field"
  | .obsFold => "line folding"
  | .nul => "a NUL octet in a field value"
  | .control => "a control octet in a field value"

/-- Split a head into lines, tolerating bare `CR` (read as `SP`) and bare `LF`
(read as a terminator if `lfTerminates`, otherwise as `SP`), and skipping
empty lines before the first line. `none` means the head is not complete. -/
def lenientScan (lfTerminates : Bool) (lines : List Bytes) (cur : Bytes) (devs : List Deviation) :
    Bytes → Option (List Bytes × Bytes × List Deviation)
  | [] => none
  | b :: bs =>
    if b = 13 then
      match bs with
      | [] => none
      | c :: rest =>
        if c = 10 then
          if cur = [] then
            if lines = [] then lenientScan lfTerminates [] [] (devs ++ [.leadingEmptyLine]) rest
            else some (lines.reverse, rest, devs)
          else lenientScan lfTerminates (cur.reverse :: lines) [] devs rest
        else lenientScan lfTerminates lines (32 :: cur) (devs ++ [.bareCR]) (c :: rest)
    else if b = 10 then
      if lfTerminates then
        if cur = [] then
          if lines = [] then lenientScan lfTerminates [] [] (devs ++ [.bareLF, .leadingEmptyLine]) bs
          else some (lines.reverse, bs, devs ++ [.bareLF])
        else lenientScan lfTerminates (cur.reverse :: lines) [] (devs ++ [.bareLF]) bs
      else lenientScan lfTerminates lines (32 :: cur) (devs ++ [.bareLF]) bs
    else lenientScan lfTerminates lines (b :: cur) devs bs
termination_by input => input.length

def isLenientSpace (b : Byte) : Bool := b == 32 || b == 9 || b == 11 || b == 12

/-- Split on runs of whitespace, ignoring leading and trailing whitespace. -/
def words (l : Bytes) : List Bytes :=
  let step (acc : List Bytes × Bytes) (b : Byte) : List Bytes × Bytes :=
    if isLenientSpace b then
      (if acc.2 = [] then acc.1 else acc.1 ++ [acc.2], [])
    else (acc.1, acc.2 ++ [b])
  let (ws, cur) := l.foldl step ([], [])
  if cur = [] then ws else ws ++ [cur]

/-- A request line, strictly or on whitespace-delimited word boundaries
(RFC 9112 §3). -/
def lenientRequestLine (l : Bytes) : Option (RequestLine × List Deviation) :=
  match parseRequestLine l with
  | some rl => some (rl, [])
  | none =>
    match words l with
    | [m, t, [72, 84, 84, 80, 47, mj, 46, mn]] =>
      if m ≠ [] ∧ m.all isTchar ∧ isDigit mj ∧ isDigit mn then
        some (⟨m, t, mj, mn⟩, [.requestLineWhitespace])
      else none
    | _ => none

/-- Replace NUL with `SP` and note control octets (RFC 9110 §5.5). -/
def cleanValue (v : Bytes) : Bytes × List Deviation :=
  (v.map (fun b => if b = 0 then 32 else b),
   (if v.contains 0 then [.nul] else []) ++
   (if v.any (fun b => (b < 32 && b != 9 && b != 0) || b == 127) then [.control] else []))

/-- Field lines with their folded continuation lines and whether a NUL was
replaced, most recent first. -/
abbrev Folded := List (Bytes × List Bytes × Bool)

def lenientFields : List Bytes → Folded → List Deviation → Except NonAccept (Folded × List Deviation)
  | [], acc, devs => .ok (acc, devs)
  | l :: ls, acc, devs =>
    if (l.head?.map isOWS).getD false then
      let (piece, d) := cleanValue l
      match acc with
      | [] => lenientFields ls [] (devs ++ [.whitespaceBeforeFields])
      | (name, pieces, nul) :: earlier =>
        lenientFields ls ((name, pieces ++ [piece], nul || l.contains 0) :: earlier)
          (devs ++ [.obsFold] ++ d)
    else
      let name := l.takeWhile isTchar
      match l.dropWhile isTchar with
      | [] => .error (.reject Req.fieldLineSyntax .errorOrClose "a field line has no colon")
      | c :: r =>
        if name = [] then
          .error (.reject Req.fieldLineSyntax .errorOrClose "a field line has an empty or invalid field name")
        else if c = 58 then
          let (piece, d) := cleanValue r
          lenientFields ls ((name, [piece], r.contains 0) :: acc) (devs ++ d)
        else if isOWS c && ((c :: r).dropWhile isOWS).head? = some 58 then
          .error (.reject Req.fieldWsBeforeColon .status400 "whitespace between a field name and the colon")
        else .error (.reject Req.fieldLineSyntax .errorOrClose "a field line has an invalid field name")

def foldedField (f : Bytes × List Bytes × Bool) : PField :=
  let pieces := (f.2.1.map trimOWS).filter (· ≠ [])
  let pattern := if pieces = [] then [[]] else pieces
  ⟨f.1, joinWith [32] pattern, pattern,
    if f.2.1.length > 1 then some Req.obsFold
    else if f.2.2 then some Req.fieldValueNul else none⟩

inductive Lenient where
  | fail (r : NonAccept)
  | incomplete
  | ok (req : Request) (n : Nat) (rest : Bytes) (devs : List Deviation)

def lenient (lfTerminates : Bool) (bs : Bytes) : Lenient :=
  match lenientScan lfTerminates [] [] [] bs with
  | none => .incomplete
  | some ([], _, _) => .incomplete
  | some (first :: ls, rest, d₁) =>
    match lenientRequestLine first with
    | none => .fail (.reject Req.requestLineSyntax .errorOrClose "the first line is not a request line")
    | some (rl, d₂) =>
      match lenientFields ls [] [] with
      | .error r => .fail r
      | .ok (folded, d₃) =>
        .ok ⟨rl, folded.reverse.map foldedField⟩ (bs.length - rest.length) rest (d₁ ++ d₂ ++ d₃)

/-- The outcome for input that is not strictly a request head. -/
def lenientOutcome (bs : Bytes) : Outcome :=
  match lenient true bs with
  | .fail r => r.toOutcome
  | .incomplete => .incomplete
  | .ok req n rest devs =>
    let primary := ((devs.find? fun d => d.requirement.level == .must).orElse fun _ => devs.head?).getD .control
    let response : RejectResponse :=
      if devs.all (· == .obsFold) then .status400 else .errorOrClose
    -- An LF that is not taken as a terminator must be rejected or read as SP.
    let asSpace : List Outcome :=
      if devs.contains .bareLF then
        match lenient false bs with
        | .ok req' n' rest' _ => [interpret req' n' rest']
        | .incomplete => [.incomplete]
        | .fail _ => []
      else []
    .choice primary.requirement primary.describe
      ([.reject primary.requirement response primary.describe, interpret req n rest] ++ asSpace)

/-- The outcome a server is held to, given the syntactic verdict on `bs`. -/
def ofParse (p : Parse) (bs : Bytes) : Outcome :=
  match p with
  | .incomplete => .incomplete
  | .invalid _ => lenientOutcome bs
  | .head h consumed => interpret (Request.ofHead h) consumed (bs.drop consumed)

/-- The executable oracle: the outcome a server is held to for a byte stream. -/
def judge (bs : Bytes) : Outcome := ofParse (parseHead bs) bs

/-- The outcome a server is held to after receiving the given fragments. -/
def judgeChunks (chunks : List Bytes) : Outcome := ofParse (receive chunks) chunks.flatten

end RackProof.Rack
