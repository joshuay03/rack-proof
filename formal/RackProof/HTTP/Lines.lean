import RackProof.Bytes

/-!
# Line framing of an HTTP/1 message head

RFC 9112 §2.1 frames the head of an HTTP/1 message as a start line and zero or
more field lines, each terminated by `CRLF`, followed by an empty line.

`wire` is the declarative side: the octets denoted by a list of lines.
`scan` is the executable side: a single structural pass over the input.
`RackProof.Proofs.Lines` proves that they agree.
-/

namespace RackProof.HTTP

open RackProof

/-- The octets of a message head made of the given lines: each line followed by
`CRLF`, then the terminating empty line. -/
def wire : List Bytes → Bytes
  | [] => [13, 10]
  | l :: ls => l ++ 13 :: 10 :: wire ls

/-- A line that can be framed: non-empty (an empty line ends the head) and free
of `CR` and `LF`. -/
def LineOK (l : Bytes) : Prop := l ≠ [] ∧ ∀ b ∈ l, isLineByte b = true

/-- Result of scanning the start of a byte stream for a message head. -/
inductive Scan where
  /-- No complete head yet; more input could still complete one. -/
  | incomplete
  /-- A `CR` not followed by `LF`, or an `LF` not preceded by `CR`. -/
  | bare
  /-- The head's lines (without terminators) and the unconsumed remainder. -/
  | lines (ls : List Bytes) (rest : Bytes)
  deriving DecidableEq, Repr

/-- Scan a message head. `start` says whether the scan position is at the
beginning of a line, which is where an empty line ends the head. -/
def scan (start : Bool) : Bytes → Scan
  | [] => .incomplete
  | b :: bs =>
    if b = 13 then
      match bs with
      | [] => .incomplete
      | c :: rest =>
        if c = 10 then
          if start then .lines [] rest
          else
            match scan true rest with
            | .lines ls r => .lines ([] :: ls) r
            | s => s
        else .bare
    else if b = 10 then .bare
    else
      match scan false bs with
      | .lines (l :: ls) r => .lines ((b :: l) :: ls) r
      | .lines [] _ => .bare
      | s => s

/-- One-step unfolding of `scan` on a non-empty input. -/
theorem scan_cons (s : Bool) (b : Byte) (bs : Bytes) : scan s (b :: bs) =
    if b = 13 then
      match bs with
      | [] => .incomplete
      | c :: rest =>
        if c = 10 then
          if s then .lines [] rest
          else
            match scan true rest with
            | .lines ls r => .lines ([] :: ls) r
            | s => s
        else .bare
    else if b = 10 then .bare
    else
      match scan false bs with
      | .lines (l :: ls) r => .lines ((b :: l) :: ls) r
      | .lines [] _ => .bare
      | s => s := by
  cases bs <;> simp [scan]

end RackProof.HTTP
