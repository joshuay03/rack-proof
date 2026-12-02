import RackProof.HTTP.Lines

/-!
# The HTTP/1 request head

Declarative grammar and executable parser for the head of an HTTP/1.x request
(RFC 9112 §3 request line, §5 field syntax).

Each construct has

* a structure holding its components,
* a well-formedness predicate and a `wire` function or relation, which
  together say which octet strings denote it (the specification), and
* a parser (the executable oracle).

`RackProof.Proofs.Head` proves that the parser accepts exactly the octet
strings the specification describes.

This layer is purely syntactic. It decides *whether* a byte stream starts with
a request head and how the consumed octets are attributed to its components.
What a server must do with the head is decided in `RackProof.Rack.Interpret`.
-/

namespace RackProof.HTTP

open RackProof

/-! ## Request line -/

/-- `request-line = method SP request-target SP HTTP-version` (RFC 9112 §3). -/
structure RequestLine where
  method : Bytes
  target : Bytes
  /-- The `DIGIT` before the dot in `HTTP-version`. -/
  major : Byte
  /-- The `DIGIT` after the dot in `HTTP-version`. -/
  minor : Byte
  deriving DecidableEq, Repr

/-- The octets of a request line, without the terminating `CRLF`. -/
def RequestLine.wire (r : RequestLine) : Bytes :=
  r.method ++ 32 :: (r.target ++ [32, 72, 84, 84, 80, 47, r.major, 46, r.minor])

/-- The components of a request line are syntactically valid: `method` is a
`token`, the target is non-empty and free of `SP`/`CR`/`LF`, and the version
is `HTTP/DIGIT.DIGIT`. -/
structure RequestLine.WF (r : RequestLine) : Prop where
  method_ne : r.method ≠ []
  method_tchar : ∀ b ∈ r.method, isTchar b = true
  target_ne : r.target ≠ []
  target_byte : ∀ b ∈ r.target, isTargetByte b = true
  major_digit : isDigit r.major = true
  minor_digit : isDigit r.minor = true

/-- Parse one line (without `CRLF`) as a request line. -/
def parseRequestLine (l : Bytes) : Option RequestLine :=
  let m := l.takeWhile isTchar
  match l.dropWhile isTchar with
  | [] => none
  | sp :: r =>
    let t := r.takeWhile isTargetByte
    match r.dropWhile isTargetByte with
    | [sp', h, t1, t2, p, sl, mj, dot, mn] =>
      if sp = 32 ∧ m ≠ [] ∧ t ≠ [] ∧ sp' = 32 ∧ h = 72 ∧ t1 = 84 ∧ t2 = 84 ∧ p = 80 ∧
          sl = 47 ∧ dot = 46 ∧ isDigit mj = true ∧ isDigit mn = true then
        some ⟨m, t, mj, mn⟩
      else none
    | _ => none

/-! ## Field lines -/

/-- A field line: its name as received and its value with surrounding
whitespace excluded (RFC 9112 §5.1). -/
structure Field where
  name : Bytes
  value : Bytes
  deriving DecidableEq, Repr

/-- A field's components are syntactically valid: the name is a `token`, the
value consists of field octets and neither starts nor ends with whitespace. -/
structure Field.WF (f : Field) : Prop where
  name_ne : f.name ≠ []
  name_tchar : ∀ b ∈ f.name, isTchar b = true
  value_byte : ∀ b ∈ f.value, isFieldByte b = true
  no_leading : ∀ b, f.value.head? = some b → isOWS b = false
  no_trailing : ∀ b, f.value.getLast? = some b → isOWS b = false

/-- `l` is a wire form of the field `f`:
`field-line = field-name ":" OWS field-value OWS` (RFC 9112 §5). The amount of
optional whitespace is the sender's choice, so this is a relation. -/
def FieldLine (f : Field) (l : Bytes) : Prop :=
  ∃ o₁ o₂ : Bytes, (∀ b ∈ o₁, isOWS b = true) ∧ (∀ b ∈ o₂, isOWS b = true) ∧
    l = f.name ++ 58 :: (o₁ ++ (f.value ++ o₂))

/-- Remove trailing optional whitespace. -/
def trimRight : Bytes → Bytes
  | [] => []
  | b :: bs =>
    match trimRight bs with
    | [] => if isOWS b then [] else [b]
    | t => b :: t

/-- Remove leading and trailing optional whitespace. -/
def trimOWS (v : Bytes) : Bytes := trimRight (v.dropWhile isOWS)

/-- Parse one line (without `CRLF`) as a field line. -/
def parseFieldLine (l : Bytes) : Option Field :=
  let n := l.takeWhile isTchar
  match l.dropWhile isTchar with
  | [] => none
  | c :: r =>
    if c = 58 ∧ n ≠ [] ∧ r.all isFieldByte = true then some ⟨n, trimOWS r⟩ else none

/-- Parse every field line; on failure report the first offending line. -/
def parseFieldLines : List Bytes → Except Bytes (List Field)
  | [] => .ok []
  | l :: ls =>
    match parseFieldLine l with
    | none => .error l
    | some f =>
      match parseFieldLines ls with
      | .ok fs => .ok (f :: fs)
      | .error e => .error e

/-! ## Request head -/

/-- A request head: request line and field lines in the order received. -/
structure Head where
  line : RequestLine
  fields : List Field
  deriving DecidableEq, Repr

/-- `FieldLines fs ls`: the lines `ls` are wire forms of the fields `fs`,
one line per field, in order. -/
def FieldLines : List Field → List Bytes → Prop
  | [], [] => True
  | f :: fs, l :: ls => (f.WF ∧ FieldLine f l) ∧ FieldLines fs ls
  | _, _ => False

/-- `Encodes h bs`: the octet string `bs` is a wire form of the request head
`h`, including the terminating empty line. This relation is the syntactic
specification of the request head. -/
def Encodes (h : Head) (bs : Bytes) : Prop :=
  h.line.WF ∧ ∃ fls : List Bytes,
    FieldLines h.fields fls ∧
    bs = wire (h.line.wire :: fls)

/-- Why a byte stream does not start with a request head. -/
inductive Invalid where
  /-- A `CR` without `LF` or an `LF` without `CR` before the end of the head. -/
  | bareLineBreak
  /-- The stream starts with an empty line. -/
  | leadingEmptyLine
  /-- The first line is not a request line. -/
  | badRequestLine (line : Bytes)
  /-- A line after the request line is not a field line. -/
  | badFieldLine (line : Bytes)
  deriving DecidableEq, Repr

/-- Syntactic verdict on the start of a byte stream. -/
inductive Parse where
  /-- No verdict yet: more input is needed. -/
  | incomplete
  /-- The stream does not start with a request head. -/
  | invalid (why : Invalid)
  /-- The stream starts with the request head `h`, which occupies exactly the
  first `consumed` octets. -/
  | head (h : Head) (consumed : Nat)
  deriving DecidableEq, Repr

/-- The executable syntactic oracle. -/
def parseHead (bs : Bytes) : Parse :=
  match scan true bs with
  | .incomplete => .incomplete
  | .bare => .invalid .bareLineBreak
  | .lines [] _ => .invalid .leadingEmptyLine
  | .lines (l :: ls) rest =>
    match parseRequestLine l with
    | none => .invalid (.badRequestLine l)
    | some rl =>
      match parseFieldLines ls with
      | .error bad => .invalid (.badFieldLine bad)
      | .ok fs => .head ⟨rl, fs⟩ (bs.length - rest.length)

/-! ## Incremental reception -/

/-- State of a receiver that is handed input in arbitrary fragments: the
octets buffered so far and the verdict on them. -/
structure Receiver where
  buffer : Bytes
  verdict : Parse

/-- A receiver that has seen nothing. -/
def Receiver.init : Receiver := ⟨[], .incomplete⟩

/-- Hand one fragment to a receiver. Once a verdict has been reached it is
final; later fragments belong to whatever follows the head. -/
def Receiver.feed (r : Receiver) (chunk : Bytes) : Receiver :=
  if r.verdict = .incomplete then ⟨r.buffer ++ chunk, parseHead (r.buffer ++ chunk)⟩ else r

/-- The verdict reached after receiving the given fragments in order. -/
def receive (chunks : List Bytes) : Parse :=
  (chunks.foldl Receiver.feed Receiver.init).verdict

end RackProof.HTTP
