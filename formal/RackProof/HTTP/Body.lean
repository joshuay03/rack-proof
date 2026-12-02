import RackProof.Bytes

/-!
# Message body framing

RFC 9112 §6 frames a request body either by `Content-Length` or by the chunked
transfer coding (§7.1). This module decodes a chunked body.

These definitions are executable but, unlike the request head, have no
separate declarative specification and no proofs yet.
-/

namespace RackProof.HTTP

open RackProof

/-- Result of decoding a chunked body from the start of a byte stream. -/
inductive Chunked where
  /-- The body is complete: its content, and how many octets of the stream
  it occupies including the last chunk and trailer section. -/
  | done (content : Bytes) (wire : Nat)
  /-- More input is needed. -/
  | incomplete
  /-- The stream is not a chunked body. -/
  | malformed
  deriving Repr

def hexValue (b : Byte) : Option Nat :=
  if 48 ≤ b && b ≤ 57 then some (b.toNat - 48)
  else if 65 ≤ b && b ≤ 70 then some (b.toNat - 55)
  else if 97 ≤ b && b ≤ 102 then some (b.toNat - 87)
  else none

/-- Split off the first CRLF-terminated line. `none` if there is no CRLF. -/
def takeLine : Bytes → Option (Bytes × Bytes)
  | [] => none
  | [_] => none
  | b :: c :: rest =>
    if b = 13 ∧ c = 10 then some ([], rest)
    else (takeLine (c :: rest)).map fun (l, r) => (b :: l, r)

/-- `chunk-size [ chunk-ext ]`: one or more hexadecimal digits, optionally
followed by extensions, which a recipient ignores (RFC 9112 §7.1.1). -/
def chunkSize (line : Bytes) : Option Nat :=
  let digits := line.takeWhile fun b => (hexValue b).isSome
  let rest := line.dropWhile fun b => (hexValue b).isSome
  if digits = [] then none
  else if rest ≠ [] ∧ rest.head? ≠ some 59 then none
  else some (digits.foldl (fun n b => n * 16 + (hexValue b).getD 0) 0)

/-- Skip the trailer section: field lines up to and including the empty line. -/
def skipTrailers (fuel : Nat) (bs : Bytes) : Option Bytes :=
  match fuel with
  | 0 => none
  | fuel + 1 =>
    match takeLine bs with
    | none => none
    | some ([], rest) => some rest
    | some (_, rest) => skipTrailers fuel rest

/-- Decode chunks. `fuel` bounds the number of lines; the input length is
always enough. -/
def decodeChunks (fuel : Nat) (total : Nat) (acc : Bytes) (bs : Bytes) : Chunked :=
  match fuel with
  | 0 => .incomplete
  | fuel + 1 =>
    match takeLine bs with
    | none => if bs.any (· == 10) then .malformed else .incomplete
    | some (line, rest) =>
      match chunkSize line with
      | none => .malformed
      | some 0 =>
        match skipTrailers (rest.length + 1) rest with
        | none => .incomplete
        | some after => .done acc (total - after.length)
      | some n =>
        if rest.length < n + 2 then
          if rest.length ≤ n then .incomplete
          else if rest.drop n = [13] then .incomplete else .malformed
        else if (rest.drop n).take 2 = [13, 10] then
          decodeChunks fuel total (acc ++ rest.take n) (rest.drop (n + 2))
        else .malformed

/-- Decode a chunked body at the start of `bs`. -/
def decodeChunked (bs : Bytes) : Chunked := decodeChunks (bs.length + 1) bs.length [] bs

end RackProof.HTTP
