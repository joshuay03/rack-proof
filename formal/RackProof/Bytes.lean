/-!
# Octets and octet classes

Wire data is modeled as lists of octets. Nothing here assumes that wire bytes
are text in any encoding.

Character classes follow RFC 9110 §5.6.2 (`tchar`), RFC 9110 §5.5 (field
content) and RFC 9110 §5.6.3 (`OWS`).
-/

namespace RackProof

abbrev Byte := UInt8
abbrev Bytes := List UInt8

/-- `DIGIT` (RFC 5234 B.1). -/
def isDigit (b : Byte) : Bool := 48 ≤ b && b ≤ 57

/-- `ALPHA` (RFC 5234 B.1). -/
def isAlpha (b : Byte) : Bool := (65 ≤ b && b ≤ 90) || (97 ≤ b && b ≤ 122)

/-- `tchar` (RFC 9110 §5.6.2): the octets permitted in a `token`. -/
def isTchar (b : Byte) : Bool :=
  isDigit b || isAlpha b ||
    b == 33 || b == 35 || b == 36 || b == 37 || b == 38 || b == 39 || b == 42 || b == 43 ||
    b == 45 || b == 46 || b == 94 || b == 95 || b == 96 || b == 124 || b == 126

/-- `OWS` octets (RFC 9110 §5.6.3): `SP` and `HTAB`. -/
def isOWS (b : Byte) : Bool := b == 32 || b == 9

/-- Octets permitted in a field line after the colon: `field-vchar`
(`VCHAR` / `obs-text`), `SP` and `HTAB` (RFC 9110 §5.5). -/
def isFieldByte (b : Byte) : Bool := (33 ≤ b && b != 127) || isOWS b

/-- Octets that can appear in a request-target at the framing level: anything
except `SP`, `CR` and `LF`. Finer validation belongs to target interpretation. -/
def isTargetByte (b : Byte) : Bool := b != 32 && b != 13 && b != 10

/-- An octet that is neither `CR` nor `LF`. -/
def isLineByte (b : Byte) : Bool := b != 13 && b != 10

theorem isTchar_lineByte {b : Byte} (h : isTchar b = true) : isLineByte b = true := by
  revert h; revert b; decide

theorem isOWS_lineByte {b : Byte} (h : isOWS b = true) : isLineByte b = true := by
  revert h; revert b; decide

theorem isFieldByte_lineByte {b : Byte} (h : isFieldByte b = true) : isLineByte b = true := by
  revert h; revert b; decide

theorem isTargetByte_lineByte {b : Byte} (h : isTargetByte b = true) : isLineByte b = true := by
  revert h; revert b; decide

theorem isDigit_lineByte {b : Byte} (h : isDigit b = true) : isLineByte b = true := by
  revert h; revert b; decide

theorem isOWS_fieldByte {b : Byte} (h : isOWS b = true) : isFieldByte b = true := by
  revert h; revert b; decide

end RackProof
