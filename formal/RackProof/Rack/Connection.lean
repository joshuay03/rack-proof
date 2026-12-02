import RackProof.Rack.Interpret

/-!
# Connections and responses

`judge` decides one request. A connection can carry several: pipelined, or
sent after the previous response. This module

* fills in what each response must look like, given what the application
  returns (`respond`), and
* applies `judge` to every request a connection may carry (`judgeConnection`):
  after each permitted outcome that lets the connection continue, the rest of
  the input is judged again from where that outcome says the next request
  starts.

Different alternatives of one outcome may frame the request differently, so a
connection is a tree: each continuation is keyed by the offset at which the
next request starts.

These definitions are executable but have no proofs.
-/

namespace RackProof.Rack

open RackProof RackProof.HTTP

/-- The response the application returns to every request of a scenario. The
default is the probe application's own response: status 200, a JSON body
reporting what it observed. -/
structure ResponseSpec where
  status : Nat := 200
  /-- Field lines with lowercased names. -/
  headers : List (Bytes × Bytes) := [(ascii "content-type", ascii "application/json")]
  /-- Whether the application reads the request body before answering. -/
  readsBody : Bool := true
  /-- Whether the body is an Array, whose size is known before the head is
  sent. The probe application's bodies are. -/
  bodyKnown : Bool := true

/-- Statuses whose responses never carry content (RFC 9112 §6.3). -/
def isNoContentStatus (s : Nat) : Bool := s < 200 || s == 204 || s == 304

/-- Fields of the application's response a server may remove or replace: the
hop-by-hop fields, those its `connection` field names (RFC 3875 §6.3.4),
and unrecognised `x-cgi-` fields (RFC 3875 §6.3.5). -/
def removableFields (spec : ResponseSpec) : List Bytes :=
  ["connection", "proxy-connection", "keep-alive", "te", "transfer-encoding", "upgrade"].map ascii ++
    ((spec.headers.filter (·.1 = ascii "connection")).flatMap fun (_, v) => (members v).map (·.map lower))

def removable (spec : ResponseSpec) (name : Bytes) : Bool :=
  (removableFields spec).contains name || (ascii "x-cgi-").isPrefixOf name ||
    -- Headers starting rack. are for the server and must not be sent at all.
    (ascii "rack.").isPrefixOf name

/-- What the response to `req` must look like when the application answers
with `spec`, and the connection continues as `after` says. -/
def responseFor (spec : ResponseSpec) (req : Request) (after : After) : ResponseExpect :=
  let isHead := req.line.method = ascii "HEAD"
  let is10 := req.line.minor = 48
  let tunnel := req.line.method = ascii "CONNECT" ∧ 200 ≤ spec.status ∧ spec.status < 300
  { status := spec.status
    content := if tunnel then .tunnel else if isHead || isNoContentStatus spec.status then .none else .application
    contentRequirement :=
      if isHead then Req.headNoContent
      else if isNoContentStatus spec.status then Req.noContentStatus
      else Req.responseDelivered
    headers := spec.headers.filter fun (n, _) => ¬ removable spec n
    forbidden :=
      (if is10 then [(ascii "transfer-encoding", Req.noChunkedTo10)] else []) ++
      (if req.line.method = ascii "CONNECT" ∧ 200 ≤ spec.status ∧ spec.status < 300 then
         [(ascii "content-length", Req.connectResponse), (ascii "transfer-encoding", Req.connectResponse)]
       else []) ++
      (if spec.status < 200 || spec.status == 204 then
         [(ascii "content-length", Req.noContentStatus), (ascii "transfer-encoding", Req.noContentStatus)]
       else [])
    lengthOfApplicationBody :=
      if isHead then some Req.headContentLength
      else if spec.status = 304 then some Req.resp304ContentLength
      else none
    headersRequirement := if spec.status = 304 then Req.resp304Fields else Req.responseDelivered
    noInterim := if is10 then some Req.noInterimTo10 else none
    announceClose :=
      match after with
      | .close r => if r.id = Req.connectionClose.id then some Req.connectionCloseAnnounced else none
      | _ => none }

/-- Fill in the response every delivery must produce. An application that does
not read the body observes none. -/
def respond (spec : ResponseSpec) : Outcome → Outcome
  | .accept r n a =>
    -- After a 2xx response to CONNECT the connection is a tunnel: nothing
    -- that follows is a request (RFC 9112 §6.3).
    let isConnect := r.line.method = ascii "CONNECT"
    let tunnel := isConnect ∧ 200 ≤ spec.status ∧ spec.status < 300
    -- A CONNECT answered otherwise is rejected; nothing after it may be read
    -- as a request (RFC 9931 §8).
    let after := if tunnel then .stop Req.connectResponse
      else if isConnect then .close Req.connectRejectClose else a.after
    let expects := ((fieldValues r.fields (ascii "expect")).flatMap members).map (·.map lower)
    .accept r n { a with
      response := { responseFor spec r after with
        expectContinue :=
          if r.line.minor = 49 ∧ expects.contains (ascii "100-continue") ∧ a.bodyWire > 0 then
            some Req.expectContinue
          else none }
      body := if spec.readsBody then a.body else []
      after := after }
  | .choice r d alts => .choice r d (alts.attach.map fun ⟨o, _⟩ => respond spec o)
  | .discouraged r d o => .discouraged r d (respond spec o)
  | o => o

/-- The offsets at which a next request may start, over every alternative. -/
def nextOffsets : Outcome → List Nat
  | .accept _ _ a => match a.after with | .next k => [k] | _ => []
  | .reject _ _ _ (.next k) => [k]
  | .choice _ _ alts => alts.attach.flatMap fun ⟨o, _⟩ => nextOffsets o
  | .discouraged _ _ o => nextOffsets o
  | _ => []

/-- The offsets that follow a delivered request whose body was not empty. -/
def offsetsAfterBodies : Outcome → List Nat
  | .accept _ _ a => match a.after with | .next k => if a.bodyWire > 0 then [k] else [] | _ => []
  | .choice _ _ alts => alts.attach.flatMap fun ⟨o, _⟩ => offsetsAfterBodies o
  | .discouraged _ _ o => offsetsAfterBodies o
  | _ => []

/-- Report every failure to deliver a request as expected under `r` instead:
a missing or extra delivery, a wrong environment or body, or an invocation
for octets that are not a request. -/
def relabel (r : Requirement) : Outcome → Outcome
  | .accept q n a =>
    .accept q n { a with
      invokeRequirement := r
      bodyRequirement := r
      env := a.env.map fun e => { e with requirement := r } }
  | .incomplete _ => .incomplete r
  | .choice q d alts => .choice q d (alts.attach.map fun ⟨o, _⟩ => relabel r o)
  | .discouraged q d o => .discouraged q d (relabel r o)
  | o => o

/-- Report a missing, extra or wrong response under the order of pipelined
responses. -/
def inOrder : Outcome → Outcome
  | .accept q n a =>
    .accept q n { a with
      responseRequirement := Req.pipelineOrder
      response := { a.response with
        contentRequirement :=
          if a.response.contentRequirement.id = Req.responseDelivered.id then Req.pipelineOrder
          else a.response.contentRequirement } }
  | .choice q d alts => .choice q d (alts.attach.map fun ⟨o, _⟩ => inOrder o)
  | .discouraged q d o => .discouraged q d (inOrder o)
  | o => o

/-- The `HTTP_` keys any delivery of `o` expects. -/
def deliveredKeys : Outcome → List String
  | .accept _ _ a => a.httpKeys
  | .choice _ _ alts => alts.attach.flatMap fun ⟨o, _⟩ => deliveredKeys o
  | .discouraged _ _ o => deliveredKeys o
  | _ => []

/-- A later request must not see an earlier request's fields (RFC 9110
§3.3): the `HTTP_` keys of earlier requests it does not carry must be absent. -/
def noCarryover (earlier : List String) : Outcome → Outcome
  | .accept q n a =>
    .accept q n { a with
      absent := a.absent ++ ((earlier.filter fun k => ¬ a.httpKeys.contains k ∧
        ¬ a.absent.any (·.1 = k)).map fun k => (k, Req.noCarryover)) }
  | .choice q d alts => .choice q d (alts.attach.map fun ⟨o, _⟩ => noCarryover earlier o)
  | .discouraged q d o => .discouraged q d (noCarryover earlier o)
  | o => o

/-- Fields a HEAD response may lack although the GET response carries them:
those determined while generating the content (RFC 9110 §9.3.2), and Date. -/
def contentDeterminedFields : List Bytes := ["content-length", "transfer-encoding", "date"].map ascii

/-- The method and target of every request `o` may deliver. -/
def deliveredTargets : Outcome → List (Bytes × Bytes)
  | .accept r _ _ => [(r.line.method, r.line.target)]
  | .choice _ _ alts => alts.attach.flatMap fun ⟨o, _⟩ => deliveredTargets o
  | .discouraged _ _ o => deliveredTargets o
  | _ => []

/-- A HEAD for a target an earlier GET on the connection asked for must be
answered with the same fields (RFC 9110 §9.3.2). `gets` are the targets of
earlier GETs with their offsets in the input. -/
def sameFields (gets : List (Bytes × Nat)) : Outcome → Outcome
  | .accept q n a =>
    if q.line.method = ascii "HEAD" then
      match gets.find? (·.1 = q.line.target) with
      | some (_, at_) =>
        .accept q n { a with response := { a.response with
          sameFieldsAs := some (at_, Req.headSameFields, contentDeterminedFields) } }
      | none => .accept q n a
    else .accept q n a
  | .choice q d alts => .choice q d (alts.attach.map fun ⟨o, _⟩ => sameFields gets o)
  | .discouraged q d o => .discouraged q d (sameFields gets o)
  | o => o

/-- What a connection may carry: the outcome of its first request, and for
each offset at which a next request may start, what follows from there. -/
inductive Conn where
  | node (first : Outcome) (continuations : List (Nat × Conn))

def Conn.first : Conn → Outcome
  | .node o _ => o

/-- Judge every request a connection may carry. `fuel` bounds the depth; the
input length is always enough, since each request is at least one octet.
`label`, once set, reports every failure further down the connection under one
requirement. -/
def judgeConnectionFuel (spec : ResponseSpec) (label : Option Requirement) (later : Bool)
    (earlier : List String) (gets : List (Bytes × Nat)) (pos : Nat) : Nat → Bytes → Conn
  | 0, bs => .node (sameFields gets (noCarryover earlier (labelled label (respond spec (judgeHere bs))))) []
  | fuel + 1, bs =>
    let first := sameFields gets (noCarryover earlier (ordered later (labelled label (respond spec (judgeHere bs)))))
    let offsets := (nextOffsets first).eraseDups.filter fun k => 0 < k ∧ k ≤ bs.length
    let unread := if spec.readsBody then [] else offsetsAfterBodies first
    let seen := (earlier ++ deliveredKeys first).eraseDups
    let gets' := gets ++ ((deliveredTargets first).filter (·.1 = ascii "GET")).eraseDups.map (·.2, pos)
    .node first (offsets.map fun k =>
      -- If the application left a body unread, the server must still find
      -- the next request where the body ends (RFC 9112 §9.3).
      let label' := if unread.contains k then some Req.readBodyOrClose else label
      (k, judgeConnectionFuel spec label' true seen gets' (pos + k) fuel (bs.drop k)))
where
  labelled : Option Requirement → Outcome → Outcome
    | some r, o => relabel r o
    | none, o => o
  /-- Once every request has been answered, a further invocation is an extra
  delivery, not a premature one. -/
  judgeHere (bs : Bytes) : Outcome :=
    if bs.isEmpty then .incomplete Req.invokeOnce else judge bs
  /-- A later request's response must come in its turn (RFC 9112 §9.3.2). -/
  ordered : Bool → Outcome → Outcome
    | true, o => inOrder o
    | false, o => o

/-- What may follow any response on a connection: a response with the close
option must be the last, and where a further request may follow, a server
that closes instead goes against the recommendation to keep connections
open and should have announced the close. The harness checks these after
every response. -/
structure AfterRules where
  closeOption : Requirement := Req.closeAfterCloseSent
  mayClose : Requirement := Req.persistentConnections
  closeAnnounced : Requirement := Req.closeAnnounced

def afterRules : AfterRules := {}

/-- Rules about a connection as a whole: a client that closes its side is
answered by a close, and a close loses no response to a reset. -/
def clientCloseRule : Requirement := Req.clientCloseHonored
def resetRule : Requirement := Req.lingeringClose

/-- The outcome tree for a connection carrying `bs`. -/
def judgeConnection (spec : ResponseSpec) (bs : Bytes) : Conn :=
  judgeConnectionFuel spec none false [] [] 0 (bs.length + 1) bs

end RackProof.Rack
