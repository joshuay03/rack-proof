import RackProof.Rack.Interpret

/-!
# The octet classes are the ABNF rules

The oracle classifies octets with Boolean functions. Each theorem below states
that a classifier accepts exactly the octets the ABNF rule it implements
allows, as written in the pinned text: RFC 5234 Appendix B.1 for the core
rules, RFC 9110 for `tchar`, field content and whitespace, RFC 3986 for the
URI characters, RFC 9112 for chunk sizes. ABNF strings are case-insensitive
(RFC 5234 §2.3), so `"A"` in `HEXDIG` also allows `a`.

Each is proved by checking all 256 octet values.
-/

namespace RackProof

open RackProof.HTTP RackProof.Rack

/-- `DIGIT = %x30-39` (RFC 5234 B.1). -/
theorem isDigit_abnf (b : Byte) : isDigit b = true ↔ (0x30 ≤ b.toNat ∧ b.toNat ≤ 0x39) := by
  revert b; decide

/-- `ALPHA = %x41-5A / %x61-7A` (RFC 5234 B.1). -/
theorem isAlpha_abnf (b : Byte) :
    isAlpha b = true ↔ ((0x41 ≤ b.toNat ∧ b.toNat ≤ 0x5A) ∨ (0x61 ≤ b.toNat ∧ b.toNat ≤ 0x7A)) := by
  revert b; decide

/-- `HEXDIG = DIGIT / "A" / "B" / "C" / "D" / "E" / "F"`, case-insensitive
(RFC 5234 B.1, §2.3); the digits of a chunk size (RFC 9112 §7.1). -/
theorem isHexDigit_abnf (b : Byte) :
    isHexDigit b = true ↔ ((0x30 ≤ b.toNat ∧ b.toNat ≤ 0x39) ∨ (0x41 ≤ b.toNat ∧ b.toNat ≤ 0x46) ∨
      (0x61 ≤ b.toNat ∧ b.toNat ≤ 0x66)) := by
  revert b; decide

/-- The octets of `OWS = *( SP / HTAB )` (RFC 9110 §5.6.3; `SP = %x20`,
`HTAB = %x09`, RFC 5234 B.1). -/
theorem isOWS_abnf (b : Byte) : isOWS b = true ↔ (b.toNat = 0x20 ∨ b.toNat = 0x09) := by
  revert b; decide

/-- `tchar = "!" / "#" / "$" / "%" / "&" / "'" / "*" / "+" / "-" / "." /
"^" / "_" / "`" / "|" / "~" / DIGIT / ALPHA` (RFC 9110 §5.6.2). -/
theorem isTchar_abnf (b : Byte) :
    isTchar b = true ↔ (b.toNat ∈ [0x21, 0x23, 0x24, 0x25, 0x26, 0x27, 0x2A, 0x2B, 0x2D, 0x2E, 0x5E, 0x5F,
      0x60, 0x7C, 0x7E] ∨ (0x30 ≤ b.toNat ∧ b.toNat ≤ 0x39) ∨ (0x41 ≤ b.toNat ∧ b.toNat ≤ 0x5A) ∨
      (0x61 ≤ b.toNat ∧ b.toNat ≤ 0x7A)) := by
  revert b; decide

/-- The octets of `field-content`: `field-vchar = VCHAR / obs-text`, `SP`,
`HTAB` (RFC 9110 §5.5; `VCHAR = %x21-7E`, RFC 5234 B.1; `obs-text =
%x80-FF`). -/
theorem isFieldByte_abnf (b : Byte) :
    isFieldByte b = true ↔ ((0x21 ≤ b.toNat ∧ b.toNat ≤ 0x7E) ∨ 0x80 ≤ b.toNat ∨ b.toNat = 0x20 ∨
      b.toNat = 0x09) := by
  revert b; decide

/-- `unreserved = ALPHA / DIGIT / "-" / "." / "_" / "~"` (RFC 3986 §2.3). -/
theorem isUnreserved_abnf (b : Byte) :
    isUnreserved b = true ↔ (isAlpha b = true ∨ isDigit b = true ∨ b.toNat ∈ [0x2D, 0x2E, 0x5F, 0x7E]) := by
  revert b; decide

/-- `sub-delims = "!" / "$" / "&" / "'" / "(" / ")" / "*" / "+" / "," / ";" /
"="` (RFC 3986 §2.2). -/
theorem isSubDelim_abnf (b : Byte) :
    isSubDelim b = true ↔ b.toNat ∈ [0x21, 0x24, 0x26, 0x27, 0x28, 0x29, 0x2A, 0x2B, 0x2C, 0x3B, 0x3D] := by
  revert b; decide

/-- `pchar = unreserved / pct-encoded / sub-delims / ":" / "@"` (RFC 3986
§3.3), with `%` standing for the first octet of `pct-encoded`, whose two
hexadecimal digits `validPct` checks. -/
theorem isPcharByte_abnf (b : Byte) :
    isPcharByte b = true ↔ (isUnreserved b = true ∨ isSubDelim b = true ∨ b.toNat ∈ [0x3A, 0x40, 0x25]) := by
  revert b; decide

/-- The octets that may not appear in a request-target: `CTL = %x00-1F /
%x7F` (RFC 5234 B.1) and `SP`, which delimits it (RFC 9112 §3). -/
theorem isControl_abnf (b : Byte) :
    isControl b = true ↔ (b.toNat ≤ 0x1F ∨ b.toNat = 0x7F ∨ b.toNat = 0x20) := by
  revert b; decide

end RackProof
