import Lean
import RackProof

/-!
# Declaration listing

Prints one line per declaration of the `RackProof` modules:

    <kind> <name> <axioms it depends on, comma-separated>

The executable documentation uses it to check that the Lean definitions and
theorems it names exist, and that the theorems are machine-checked without
`sorry` or extra axioms.

Run with `lake env lean Declarations.lean`.
-/

open Lean Elab Command

elab "#declarations" : command => do
  let env ← getEnv
  let names := env.constants.fold (init := #[]) fun acc name info =>
    match env.getModuleIdxFor? name with
    | some idx =>
      if (`RackProof).isPrefixOf env.header.moduleNames[idx.toNat]! && !name.isInternal then
        acc.push (name, info)
      else acc
    | none => acc
  for (name, info) in names do
    let kind? : Option String :=
      match info with
      | .thmInfo _ => some "theorem"
      | .defnInfo _ => some "definition"
      | .inductInfo _ => some "inductive"
      | _ => none
    if let some kind := kind? then
      let axioms ← if kind == "theorem" then collectAxioms name else pure #[]
      IO.println s!"{kind} {name} {",".intercalate (axioms.toList.map toString)}"

#declarations
