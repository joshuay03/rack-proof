import RackProof.HTTP.Head

/-!
# Message body framing

RFC 9112 §6 frames a request body either by `Content-Length` or by the chunked
transfer coding (§7.1). This module decodes a chunked body, following the
grammar of RFC 9112 §7.1 exactly:

```
chunked-body   = *chunk last-chunk trailer-section CRLF
chunk          = chunk-size [ chunk-ext ] CRLF chunk-data CRLF
chunk-size     = 1*HEXDIG
last-chunk     = 1*("0") [ chunk-ext ] CRLF
chunk-ext      = *( BWS ";" BWS chunk-ext-name [ BWS "=" BWS chunk-ext-val ] )
chunk-ext-name = token
chunk-ext-val  = token / quoted-string
trailer-section = *( field-line CRLF )
```

Chunk sizes are natural numbers, so no size overflows. Only the start-line and
field lines may be terminated by a bare LF (RFC 9112 §2.2); trailer fields are
field lines, chunk-size lines are not.

These definitions are executable but, unlike the request head, have no
separate declarative specification and no proofs yet.
-/

namespace RackProof.HTTP

open RackProof

/-- Result of decoding a chunked body from the start of a byte stream. -/
inductive Chunked where
  /-- The body is complete: its content, its trailer fields, the total length
  of its chunk extensions, and how many octets of the stream it occupies. -/
  | done (content : Bytes) (trailers : List Field) (extLength : Nat) (wire : Nat)
  /-- More input is needed. `huge` says a chunk size is at least 2^31, beyond
  what a server could hold in a 32-bit integer. -/
  | incomplete (huge : Bool)
  /-- The stream is not a chunked body. -/
  | malformed (detail : String)

def hexValue (b : Byte) : Option Nat :=
  if 48 ≤ b && b ≤ 57 then some (b.toNat - 48)
  else if 65 ≤ b && b ≤ 70 then some (b.toNat - 55)
  else if 97 ≤ b && b ≤ 102 then some (b.toNat - 87)
  else none

def isHexDigit (b : Byte) : Bool := (hexValue b).isSome

/-- The first line of a byte stream. -/
inductive Line where
  | line (content rest : Bytes) (bareLF : Bool)
  | incomplete
  | malformed

/-- Split off the first line. It ends at CRLF, or, if `lf` is set, at a bare
LF. Any other CR or LF in the line makes it malformed. -/
def takeLine (lf : Bool) : Bytes → Line
  | [] => .incomplete
  | [b] => if b = 10 then (if lf then .line [] [] true else .malformed) else .incomplete
  | b :: c :: rest =>
    if b = 13 then (if c = 10 then .line [] rest false else .malformed)
    else if b = 10 then (if lf then .line [] (c :: rest) true else .malformed)
    else
      match takeLine lf (c :: rest) with
      | .line l r bare => .line (b :: l) r bare
      | x => x

/-- `quoted-string` (RFC 9110 §5.6.4) at the start of the input; returns what
follows the closing quote. -/
def quotedRest : Bytes → Option Bytes
  | [] => none
  | 34 :: r => some r
  | 92 :: c :: r => if c = 9 || c = 32 || (33 ≤ c && c != 127) then quotedRest r else none
  | c :: r =>
    if c = 9 || c = 32 || c = 33 || (35 ≤ c && c ≤ 91) || (93 ≤ c && c ≤ 126) || 128 ≤ c then
      quotedRest r
    else none

/-- `chunk-ext`: zero or more `BWS ";" BWS name [ BWS "=" BWS value ]`. -/
def chunkExt : Nat → Bytes → Bool
  | _, [] => true
  | 0, _ => false
  | fuel + 1, bs =>
    match bs.dropWhile isOWS with
    | 59 :: r =>
      let r := r.dropWhile isOWS
      let name := r.takeWhile isTchar
      let r := r.dropWhile isTchar
      if name = [] then false
      else
        match r.dropWhile isOWS with
        | 61 :: v =>
          let v := v.dropWhile isOWS
          match v with
          | 34 :: q =>
            match quotedRest q with
            | some after => chunkExt fuel after
            | none => false
          | _ =>
            let tok := v.takeWhile isTchar
            if tok = [] then false else chunkExt fuel (v.dropWhile isTchar)
        | _ => chunkExt fuel r
    | _ => false

/-- A chunk-size line: the size and the length of its extensions. -/
def chunkSizeLine (line : Bytes) : Option (Nat × Nat) :=
  let digits := line.takeWhile isHexDigit
  let ext := line.dropWhile isHexDigit
  if digits = [] then none
  else if chunkExt (ext.length + 1) ext then
    some (digits.foldl (fun n b => n * 16 + (hexValue b).getD 0) 0, ext.length)
  else none

/-- The trailer section and the final CRLF. -/
def trailerSection (lf : Bool) : Nat → List Field → Bytes → Option (Option (List Field × Bytes))
  | 0, _, _ => none
  | fuel + 1, acc, bs =>
    match takeLine lf bs with
    | .incomplete => some none
    | .malformed => none
    | .line [] rest _ => some (some (acc.reverse, rest))
    | .line l rest _ =>
      match parseFieldLine l with
      | some f => trailerSection lf fuel (f :: acc) rest
      | none => none

/-- Decode chunks. `fuel` bounds the number of chunks; the input length is
always enough. -/
def decodeChunks (lf : Bool) (total : Nat) : Nat → Bytes → Nat → Bytes → Chunked
  | 0, _, _, _ => .incomplete false
  | fuel + 1, acc, ext, bs =>
    match takeLine false bs with
    | .incomplete =>
      -- A chunk-size line starts with a hexadecimal digit; no later octet can
      -- make up for one that does not.
      if (bs.head?.map isHexDigit) = some false then .malformed "a chunk-size line does not start with a hexadecimal digit"
      else .incomplete false
    | .malformed => .malformed "a chunk-size line is not terminated by CRLF"
    | .line line rest _ =>
      match chunkSizeLine line with
      | none => .malformed "a chunk-size line does not match the chunk grammar"
      | some (0, e) =>
        match trailerSection lf (rest.length + 1) [] rest with
        | none => .malformed "the trailer section is not a sequence of field lines"
        | some none => .incomplete false
        | some (some (trailers, after)) => .done acc trailers (ext + e) (total - after.length)
      | some (n, e) =>
        if rest.length < n + 2 then
          if rest.length ≤ n then .incomplete (n ≥ 2147483648)
          else if rest.drop n = [13] then .incomplete false
          else .malformed "chunk data is not followed by CRLF"
        else if (rest.drop n).take 2 = [13, 10] then
          decodeChunks lf total fuel (acc ++ rest.take n) (ext + e) (rest.drop (n + 2))
        else .malformed "chunk data is not followed by CRLF"

/-- Decode a chunked body at the start of `bs`. If `lf` is set, trailer field
lines may end in a bare LF (RFC 9112 §2.2). -/
def decodeChunked (lf : Bool) (bs : Bytes) : Chunked :=
  decodeChunks lf bs.length (bs.length + 1) [] 0 bs

end RackProof.HTTP
