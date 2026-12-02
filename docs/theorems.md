# What is proven

The Lean specification in `formal/` defines which octet strings are wire forms
of an HTTP/1 request head (`Encodes`) and an executable parser for them
(`parseHead`). The statements below are machine-checked theorems about the
two. This page says in plain words what each one means, and every sentence
naming a theorem is run as a test: it fails unless Lean has a theorem of that
name, proved without `sorry` from Lean's three standard axioms.

These are theorems about the specification and its oracle. They say nothing
about any server. They cover the strict syntactic layer; the lenient parser,
request-target interpretation and body framing have no proofs.

## Line framing

A request head is a sequence of lines, each ended by CRLF, followed by an
empty line. `wire` says which octets a list of lines denotes; `scan` finds the
lines in a byte stream.

Whatever the scanner recognizes as a head really is those lines, each followed
by CRLF, then the empty line, then the remainder it reports.

The Lean theorem "RackProof.HTTP.scan_sound" is machine-checked.

Every head made of framable lines is recognized, with exactly those lines, and
whatever follows it is left untouched.

The Lean theorem "RackProof.HTTP.scan_complete" is machine-checked.

## Request line and field lines

If the parser accepts a line as a request line, the line is exactly a method
token, one space, a target, one space and `HTTP/` digit `.` digit, and the
parser reports those components.

The Lean theorem "RackProof.HTTP.parseRequestLine_some" is machine-checked.

Every well-formed request line is accepted, with its own components.

The Lean theorem "RackProof.HTTP.parseRequestLine_wire" is machine-checked.

If the parser accepts a line as a field line, the line is a token, a colon
directly after it, and the reported value surrounded by optional whitespace
that is not part of the value.

The Lean theorem "RackProof.HTTP.parseFieldLine_some" is machine-checked.

Every well-formed field line is accepted with the same name and value,
however much optional whitespace the sender put around the value.

The Lean theorem "RackProof.HTTP.parseFieldLine_complete" is machine-checked.

## The request head

**Soundness of the oracle.** If the oracle accepts a byte stream as a request
head and says it occupies `n` octets, then the first `n` octets are a wire
form of that head. Consumed octets are attributed to the request's components
correctly.

The Lean theorem "RackProof.HTTP.parseHead_sound" is machine-checked.

**Completeness of the oracle.** If a byte stream starts with a wire form of a
request head, the oracle accepts it as exactly that head and consumes exactly
those octets, whatever follows.

The Lean theorem "RackProof.HTTP.parseHead_complete" is machine-checked.

**Deterministic interpretation and request boundaries.** A byte stream starts
with at most one request head, and that head ends at one place. No octet of
the next request is consumed, and none of this request's is left behind.

The Lean theorem "RackProof.HTTP.encodes_unique" is machine-checked.

Once the oracle has a verdict on the head other than "incomplete", no later
input changes it.

The Lean theorem "RackProof.HTTP.parseHead_stable" is machine-checked.

## Independence from fragmentation

A receiver that is handed the input in arbitrary fragments, and decides as
soon as it can, reaches the same verdict as one that sees the input whole.

The Lean theorem "RackProof.HTTP.receive_eq_parseHead" is machine-checked.

So two ways of splitting the same octets across writes cannot lead to
different verdicts.

The Lean theorem "RackProof.HTTP.receive_fragmentation_independent" is machine-checked.

## The complete oracle

`judge` is the function the harness consults. It adds to the syntactic verdict
what the application must observe and which rejections are required.

Whenever `judge` demands, without alternative, that the application be
invoked, the input starts with a genuine request head, and the head length it
reports is that head's exact length.

The Lean theorem "RackProof.Rack.judge_accept_sound" is machine-checked.

The head `judge` accepts never extends past the input it was given.

The Lean theorem "RackProof.Rack.judge_accept_within_input" is machine-checked.

On every proper prefix of a request head the verdict is "incomplete": the
oracle neither demands an invocation nor a rejection before the empty line
that ends the head has arrived.

The Lean theorem "RackProof.Rack.judge_prefix_incomplete" is machine-checked.

Once the head has a verdict, later input reaches `judge` only as what follows
the head. The outcome as a whole can still change while a request body is
arriving, which is why this is weaker than stability of the full outcome.

The Lean theorem "RackProof.Rack.judge_head_stable" is machine-checked.

`judge` gives the same outcome for a fragmented stream as for the same octets
in one piece.

The Lean theorem "RackProof.Rack.judgeChunks_eq_judge" is machine-checked.

## The grammar

The oracle reads octets with Boolean classifiers. Each is proved to accept
exactly the octets its ABNF rule allows; [grammar.md](grammar.md) quotes the
rules.

A digit is exactly %x30-39.

The Lean theorem "RackProof.isDigit_abnf" is machine-checked.

A letter is exactly %x41-5A or %x61-7A.

The Lean theorem "RackProof.isAlpha_abnf" is machine-checked.

A hexadecimal digit of a chunk size is a digit or a letter from A to F, in
either case.

The Lean theorem "RackProof.isHexDigit_abnf" is machine-checked.

Optional whitespace is exactly SP and HTAB.

The Lean theorem "RackProof.isOWS_abnf" is machine-checked.

A method or field name octet is exactly a tchar.

The Lean theorem "RackProof.isTchar_abnf" is machine-checked.

A field value octet is exactly a visible character, obs-text, SP or HTAB.

The Lean theorem "RackProof.isFieldByte_abnf" is machine-checked.

The URI classes are exactly RFC 3986's unreserved, sub-delims and pchar.

The Lean theorem "RackProof.isUnreserved_abnf" is machine-checked.

The Lean theorem "RackProof.isSubDelim_abnf" is machine-checked.

The Lean theorem "RackProof.isPcharByte_abnf" is machine-checked.

The octets refused in a request-target are exactly the controls and SP.

The Lean theorem "RackProof.isControl_abnf" is machine-checked.
