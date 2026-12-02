import Lean.Data.Json
import RackProof

/-!
# `rackproof-oracle`

Serves the Lean oracle over a line-oriented JSON protocol on stdin/stdout.
One JSON object per line in, one per line out. Octet strings are hexadecimal,
so no wire data is ever assumed to be text.

Requests (`"protocol": 1`):

* `{"op":"judge","id":…,"input":"<hex>"}` — judge a byte stream.
* `{"op":"judge","id":…,"chunks":["<hex>",…]}` — judge a fragmented stream.
* `{"op":"requirements"}` — list every requirement the oracle can cite.

This file is input/output plumbing only. It makes no conformance decision.
-/

open Lean RackProof RackProof.HTTP RackProof.Rack

def protocolVersion : Nat := 1

def hexDigit (n : Nat) : Char :=
  if n < 10 then Char.ofNat (48 + n) else Char.ofNat (87 + n)

def toHex (bs : Bytes) : String :=
  String.ofList (bs.flatMap fun b => [hexDigit (b.toNat / 16), hexDigit (b.toNat % 16)])

def hexVal (c : Char) : Option Nat :=
  if '0' ≤ c ∧ c ≤ '9' then some (c.toNat - 48)
  else if 'a' ≤ c ∧ c ≤ 'f' then some (c.toNat - 87)
  else if 'A' ≤ c ∧ c ≤ 'F' then some (c.toNat - 55)
  else none

def fromHexChars : List Char → Option Bytes
  | [] => some []
  | a :: b :: rest => do
    let hi ← hexVal a
    let lo ← hexVal b
    let tail ← fromHexChars rest
    pure (UInt8.ofNat (hi * 16 + lo) :: tail)
  | _ => none

def fromHex (s : String) : Option Bytes := fromHexChars s.toList

def hex (bs : Bytes) : Json := Json.str (toHex bs)

def requirementJson (r : Requirement) : Json :=
  Json.mkObj [("id", r.id), ("category", r.category.name), ("level", r.level.name),
    ("source", r.source), ("text", r.text),
    ("policy", match r.policy with | some s => Json.str s | none => Json.null),
    ("quotes", Json.arr (r.quotes.map fun q =>
      Json.mkObj [("document", q.document), ("section", q.sec), ("text", q.text)]).toArray)]

def requestJson (r : Request) : Json :=
  Json.mkObj [
    ("method", hex r.line.method),
    ("target", hex r.line.target),
    ("version", Json.str (asciiString (ascii "HTTP/" ++ [r.line.major, 46, r.line.minor]))),
    ("fields", Json.arr (r.fields.map fun f => Json.arr #[hex f.name, hex f.value]).toArray)]

def presenceJson : Presence → List (String × Json)
  | .required => [("presence", "required")]
  | .optional => [("presence", "optional")]
  | .recommended r => [("presence", "recommended"), ("presence_requirement", r.id)]

def patternJson (p : Pattern) : Json := Json.arr (p.map hex).toArray

partial def outcomeJson : Outcome → List (String × Json)
  | .incomplete =>
    [("verdict", "incomplete"), ("requirement", Req.incompleteHead.id)]
  | .reject r resp detail =>
    [("verdict", "reject"), ("requirement", r.id), ("response", resp.name), ("detail", detail)]
  | .unsupported reason =>
    [("verdict", "unsupported"), ("reason", reason)]
  | .choice r detail alts =>
    [("verdict", "choice"), ("requirement", r.id), ("detail", detail),
     ("alternatives", Json.arr (alts.map fun o => Json.mkObj (outcomeJson o)).toArray)]
  | .accept req headLength a =>
    [("verdict", "accept"), ("consumed", toJson (headLength + a.bodyWire)),
     ("head_length", toJson headLength), ("request", requestJson req),
     ("env", Json.arr (a.env.map fun e => Json.mkObj ([("key", e.key),
        ("permitted", Json.arr (e.permitted.map patternJson).toArray),
        ("requirement", e.requirement.id)] ++ presenceJson e.presence)).toArray),
     ("absent", Json.arr (a.absent.map fun (k, r) =>
        Json.mkObj [("key", k), ("requirement", r.id)]).toArray),
     ("http_keys", Json.arr (a.httpKeys.map Json.str).toArray),
     ("http_keys_requirement", Req.envHttpCorrespondence.id),
     ("body", hex a.body),
     ("body_requirement", a.bodyRequirement.id),
     ("invoke_requirement", a.invokeRequirement.id),
     ("response_requirement", Req.responseDelivered.id)]

def errorJson (msg : String) : Json :=
  Json.mkObj [("protocol", toJson protocolVersion), ("error", msg)]

def respond (line : String) : Json :=
  match Json.parse line with
  | .error e => errorJson s!"invalid JSON: {e}"
  | .ok req =>
    match req.getObjValAs? Nat "protocol" with
    | .ok 1 =>
      let id := (req.getObjVal? "id").toOption.getD Json.null
      let reply (fields : List (String × Json)) : Json :=
        Json.mkObj ([("protocol", toJson protocolVersion), ("id", id)] ++ fields)
      match req.getObjValAs? String "op" with
      | .ok "requirements" =>
        reply [("requirements", Json.arr (Req.all.map requirementJson).toArray)]
      | .ok "judge" =>
        match req.getObjValAs? String "input", req.getObjValAs? (Array String) "chunks" with
        | .ok input, _ =>
          match fromHex input with
          | some bs => reply (outcomeJson (judge bs))
          | none => errorJson "input is not hexadecimal"
        | _, .ok chunks =>
          match chunks.toList.mapM fromHex with
          | some cs => reply (outcomeJson (judgeChunks cs))
          | none => errorJson "chunks are not hexadecimal"
        | _, _ => errorJson "judge needs \"input\" or \"chunks\""
      | _ => errorJson "unknown op"
    | _ => errorJson "unsupported protocol version"

partial def serve (stdin stdout : IO.FS.Stream) : IO Unit := do
  let line ← stdin.getLine
  if line.isEmpty then return
  let line := line.trimAscii.toString
  unless line.isEmpty do
    stdout.putStrLn (respond line).compress
    stdout.flush
  serve stdin stdout

def main : IO Unit := do
  serve (← IO.getStdin) (← IO.getStdout)
