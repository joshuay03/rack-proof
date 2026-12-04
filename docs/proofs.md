# Proofs and Grammar

The Lean specification in `formal/` defines which octet strings are wire forms of an HTTP/1 request head (`Encodes`) and an executable parser (`parseHead`). Every theorem below is machine-checked without `sorry` using only Lean's three standard axioms (`formal/Audit.lean` enforces this).

These proofs cover the strict syntactic layer and byte classifiers. The lenient parser, request-target interpretation, Rack mapping, and body framing are executable Lean definitions without proofs.

| Layer | What is proved |
| --- | --- |
| [Line framing](#line-framing) | `scan` is sound and complete for CRLF-delimited heads |
| [Request & field lines](#request-and-field-lines) | `parseRequestLine` and `parseFieldLine` match their wire grammar |
| [Request head](#the-request-head) | `parseHead` is sound, complete, deterministic, and stable |
| [Fragmentation](#independence-from-fragmentation) | Chunking bytes arbitrarily never changes the verdict |
| [Complete oracle](#the-complete-oracle) | `judge` soundness, prefix incompleteness, stability, and chunk independence |
| [ABNF grammar](#abnf-byte-classifiers) | Every byte classifier matches its RFC 5234 / 9110 / 9112 / 3986 rule on all 256 octets |

## Line framing

`wire` defines the octet encoding of CRLF-terminated lines followed by an empty line; `scan` extracts them from a byte stream.

Whatever `scan` recognizes really is those lines, each followed by CRLF, the empty line, and the remainder:

The Lean theorem "RackProof.HTTP.scan_sound" is machine-checked.

Every head made of framable lines is recognized with those exact lines and the trailing bytes untouched:

The Lean theorem "RackProof.HTTP.scan_complete" is machine-checked.

## Request and field lines

An accepted request line is `method SP request-target SP HTTP/DIGIT.DIGIT`, and every well-formed request line is accepted with its components:

The Lean theorem "RackProof.HTTP.parseRequestLine_some" is machine-checked.

The Lean theorem "RackProof.HTTP.parseRequestLine_wire" is machine-checked.

An accepted field line is a token followed immediately by `:`, with optional whitespace stripped from the value, and every well-formed field line is accepted regardless of surrounding OWS:

The Lean theorem "RackProof.HTTP.parseFieldLine_some" is machine-checked.

The Lean theorem "RackProof.HTTP.parseFieldLine_complete" is machine-checked.

## The request head

**Soundness:** If `parseHead` accepts a stream and reports `n` octets, the first `n` octets are a wire form of that head:

The Lean theorem "RackProof.HTTP.parseHead_sound" is machine-checked.

**Completeness:** Every stream starting with a wire form of a head is accepted as that exact head, consuming exactly its octets:

The Lean theorem "RackProof.HTTP.parseHead_complete" is machine-checked.

**Uniqueness:** A byte stream starts with at most one request head and one boundary, so no octet of a following request is consumed:

The Lean theorem "RackProof.HTTP.encodes_unique" is machine-checked.

**Stability:** Once `parseHead` returns anything other than `incomplete`, later input never changes the verdict:

The Lean theorem "RackProof.HTTP.parseHead_stable" is machine-checked.

## Independence from fragmentation

A receiver fed arbitrary chunks reaches the same verdict as one given the whole input, so TCP write boundaries cannot change the outcome:

The Lean theorem "RackProof.HTTP.receive_eq_parseHead" is machine-checked.

The Lean theorem "RackProof.HTTP.receive_fragmentation_independent" is machine-checked.

## The complete oracle

`judge` wraps the syntactic verdict with Rack environment expectations and rejections.

Whenever `judge` demands invocation without alternative, the input starts with a genuine request head of that exact length, within the input bounds:

The Lean theorem "RackProof.Rack.judge_accept_sound" is machine-checked.

The Lean theorem "RackProof.Rack.judge_accept_within_input" is machine-checked.

Every proper prefix of a request head yields `incomplete`:

The Lean theorem "RackProof.Rack.judge_prefix_incomplete" is machine-checked.

Once the head has a verdict, later input only reaches `judge` as body/subsequent bytes, and chunking the stream never changes the outcome:

The Lean theorem "RackProof.Rack.judge_head_stable" is machine-checked.

The Lean theorem "RackProof.Rack.judgeChunks_eq_judge" is machine-checked.

## ABNF byte classifiers

Each Boolean octet classifier is proved over all 256 byte values against its RFC ABNF rule (note: ABNF strings are case-insensitive per RFC 5234 §2.3):

- **DIGIT** (`%x30-39`, RFC 5234 §B.1):

The Lean theorem "RackProof.isDigit_abnf" is machine-checked.

- **ALPHA** (`%x41-5A / %x61-7A`, RFC 5234 §B.1):

The Lean theorem "RackProof.isAlpha_abnf" is machine-checked.

- **HEXDIG** (`DIGIT / "A".."F"`, RFC 5234 §B.1 & RFC 9112 §7.1):

The Lean theorem "RackProof.isHexDigit_abnf" is machine-checked.

- **OWS** (`SP / HTAB`, RFC 5234 §B.1 & RFC 9110 §5.6.3):

The Lean theorem "RackProof.isOWS_abnf" is machine-checked.

- **tchar** (method & field name tokens, RFC 9110 §5.6.2):

The Lean theorem "RackProof.isTchar_abnf" is machine-checked.

- **field-vchar / obs-text** (`%x21-7E / %x80-FF`, RFC 9110 §5.5 & RFC 5234 §B.1):

The Lean theorem "RackProof.isFieldByte_abnf" is machine-checked.

- **URI character classes** (`unreserved`, `sub-delims`, `pchar`, RFC 3986 §2.2, §2.3, §3.3):

The Lean theorem "RackProof.isUnreserved_abnf" is machine-checked.

The Lean theorem "RackProof.isSubDelim_abnf" is machine-checked.

The Lean theorem "RackProof.isPcharByte_abnf" is machine-checked.

- **Controls & SP** disallowed in request-targets (`CTL = %x00-1F / %x7F`, RFC 5234 §B.1 & RFC 9112 §3):

The Lean theorem "RackProof.isControl_abnf" is machine-checked.
