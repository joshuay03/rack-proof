import RackProof.Rack.Interpret
import RackProof.Proofs.Head

/-!
# Properties of the complete oracle

These lift the syntactic results to `judge`, the function the conformance
harness consults.
-/

namespace RackProof.Rack

open RackProof RackProof.HTTP

theorem Refusal.toOutcome_ne_accept (r : Refusal) {h : Head} {n : Nat} {env : List EnvExpect}
    {absent : List (String × Requirement)} {keys : List String} :
    r.toOutcome ≠ .accept h n env absent keys := by
  cases r <;> simp [Refusal.toOutcome]

/-- Interpretation never alters the head or the extent it was handed. -/
theorem interpret_accept {h h' : Head} {n n' : Nat} {env : List EnvExpect}
    {absent : List (String × Requirement)} {keys : List String}
    (hi : interpret h n = .accept h' n' env absent keys) : h' = h ∧ n' = n := by
  unfold interpret at hi
  cases hr : refuse h with
  | some r => rw [hr] at hi; exact absurd hi (Refusal.toOutcome_ne_accept r)
  | none =>
    rw [hr] at hi
    injection hi with e1 e2
    exact ⟨e1.symm, e2.symm⟩

/-- **Accepted requests are requests.** Whenever the oracle requires the
application to be invoked, the input starts with a wire form of the reported
head, and the reported extent is exactly that wire form. No expectation is
ever derived from octets outside it. -/
theorem judge_accept_sound {bs : Bytes} {h : Head} {n : Nat} {env : List EnvExpect}
    {absent : List (String × Requirement)} {keys : List String}
    (hj : judge bs = .accept h n env absent keys) :
    ∃ pre rest, bs = pre ++ rest ∧ n = pre.length ∧ Encodes h pre := by
  unfold judge at hj
  cases hp : parseHead bs with
  | incomplete => rw [hp] at hj; cases hj
  | invalid why =>
    rw [hp] at hj
    cases why with
    | bareLineBreak => cases hj
    | leadingEmptyLine => cases hj
    | badRequestLine l => exact absurd hj (Refusal.toOutcome_ne_accept _)
    | badFieldLine l => exact absurd hj (Refusal.toOutcome_ne_accept _)
  | head h₀ n₀ =>
    rw [hp] at hj
    obtain ⟨rfl, rfl⟩ := interpret_accept hj
    exact parseHead_sound hp

/-- **The oracle's outcome is final.** Once the oracle has an outcome other
than `incomplete` for some input, no continuation of that input changes it.
In particular, a requirement to reject cannot be undone, and an accepted
request cannot be reinterpreted, by octets that arrive later. -/
theorem judge_stable {bs : Bytes} (h : parseHead bs ≠ .incomplete) (ext : Bytes) :
    judge (bs ++ ext) = judge bs := by
  unfold judge
  rw [parseHead_stable h]

/-- **The oracle is independent of fragmentation.** -/
theorem judgeChunks_eq_judge (chunks : List Bytes) :
    judgeChunks chunks = judge chunks.flatten := by
  unfold judgeChunks judge
  rw [receive_eq_parseHead]

/-- An accepted extent lies within the input: the oracle never attributes more
octets to a request than it was given. -/
theorem judge_accept_within_input {bs : Bytes} {h : Head} {n : Nat}
    {env : List EnvExpect} {absent : List (String × Requirement)} {keys : List String}
    (hj : judge bs = .accept h n env absent keys) : n ≤ bs.length := by
  obtain ⟨pre, rest, rfl, rfl, _⟩ := judge_accept_sound hj
  simp

/-- **No verdict before the head is complete.** On any proper prefix of a
request head's wire form the oracle's verdict is `incomplete`: it neither
demands that the application be invoked nor that the request be rejected until
the terminating empty line has arrived. -/
theorem judge_prefix_incomplete {h : Head} {pre p ext : Bytes} (enc : Encodes h pre)
    (hp : pre = p ++ ext) (hne : ext ≠ []) : parseHead p = .incomplete := by
  by_cases hi : parseHead p = .incomplete
  · exact hi
  · have s := parseHead_stable hi ext
    have c := parseHead_complete enc []
    simp only [List.append_nil] at c
    rw [← hp, c] at s
    obtain ⟨pre', rest, e, hn, _⟩ := parseHead_sound s.symm
    have h1 : pre.length = p.length + ext.length := by rw [hp]; simp
    have h2 : p.length = pre'.length + rest.length := by rw [e]; simp
    have h3 : ext.length ≠ 0 := fun h0 => hne (List.eq_nil_of_length_eq_zero h0)
    omega

end RackProof.Rack
