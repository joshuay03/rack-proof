import Lean
import RackProof

/-!
# Axiom audit

Checks every declaration in the `RackProof` modules — definitions as well as
theorems — and fails unless each depends only on Lean's three standard axioms.
In particular this rejects `sorryAx` (an incomplete proof), `Lean.ofReduceBool`
and `Lean.trustCompiler` (`native_decide`, which trusts the compiler), and any
axiom declared in this project.

Run with `lake env lean Audit.lean`.
-/

open Lean Elab Command

def allowedAxioms : List Name := [``propext, ``Quot.sound, ``Classical.choice]

/-- The theorems whose statements are the project's formal claims. The audit
fails if any is missing, so a claim cannot be silently dropped. -/
def headlineTheorems : List Name := [
  ``RackProof.HTTP.scan_sound,
  ``RackProof.HTTP.scan_complete,
  ``RackProof.HTTP.parseRequestLine_some,
  ``RackProof.HTTP.parseRequestLine_wire,
  ``RackProof.HTTP.parseFieldLine_some,
  ``RackProof.HTTP.parseFieldLine_complete,
  ``RackProof.HTTP.parseHead_sound,
  ``RackProof.HTTP.parseHead_complete,
  ``RackProof.HTTP.encodes_unique,
  ``RackProof.HTTP.parseHead_stable,
  ``RackProof.HTTP.receive_eq_parseHead,
  ``RackProof.HTTP.receive_fragmentation_independent,
  ``RackProof.HTTP.decodeChunked_sound,
  ``RackProof.HTTP.decodeChunked_within_input,
  ``RackProof.HTTP.decodeChunked_complete,
  ``RackProof.HTTP.chunkedEncodes_unique,
  ``RackProof.HTTP.decodeChunked_done_stable,
  ``RackProof.HTTP.decodeChunked_malformed_stable,
  ``RackProof.HTTP.decodeChunked_prefix_incomplete,
  ``RackProof.Rack.judge_accept_sound,
  ``RackProof.Rack.judge_accept_within_input,
  ``RackProof.Rack.judge_prefix_incomplete,
  ``RackProof.Rack.judge_head_stable,
  ``RackProof.Rack.judgeChunks_eq_judge,
  ``RackProof.isDigit_abnf,
  ``RackProof.isAlpha_abnf,
  ``RackProof.isHexDigit_abnf,
  ``RackProof.isOWS_abnf,
  ``RackProof.isTchar_abnf,
  ``RackProof.isFieldByte_abnf,
  ``RackProof.isUnreserved_abnf,
  ``RackProof.isSubDelim_abnf,
  ``RackProof.isPcharByte_abnf,
  ``RackProof.isControl_abnf]

elab "#audit_axioms" : command => do
  let env ← getEnv
  let names := env.constants.fold (init := #[]) fun acc name _ =>
    match env.getModuleIdxFor? name with
    | some idx =>
      if (`RackProof).isPrefixOf env.header.moduleNames[idx.toNat]! then acc.push name else acc
    | none => acc
  let mut violations : Array String := #[]
  let mut theorems : Nat := 0
  for name in names do
    if let some (.thmInfo _) := env.find? name then theorems := theorems + 1
    let axioms ← collectAxioms name
    for ax in axioms do
      unless allowedAxioms.contains ax do
        violations := violations.push s!"{name} depends on {ax}"
  for name in headlineTheorems do
    match env.find? name with
    | some (.thmInfo _) =>
      let axioms ← collectAxioms name
      let shown := if axioms.isEmpty then "no axioms" else ", ".intercalate (axioms.toList.map toString)
      logInfo m!"{name}: {shown}"
    | _ => violations := violations.push s!"{name} is not a theorem of this project"
  unless violations.isEmpty do
    throwError "axiom audit failed:\n{"\n".intercalate violations.toList}"
  logInfo m!"axiom audit passed: {names.size} declarations ({theorems} theorems) depend only on {allowedAxioms}"

#audit_axioms
