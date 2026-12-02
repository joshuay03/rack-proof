import RackProof.HTTP.Lines

/-!
# `scan` agrees with `wire`

* `scan_complete`: every framed head is recognized, whatever follows it.
* `scan_sound`: every recognized head is a framed head.
* `scan_stable`: a decision, once reached, is not changed by further input.
-/

namespace RackProof.HTTP

open RackProof

private theorem lineByte_ne {b : Byte} (h : isLineByte b = true) : b ≠ 13 ∧ b ≠ 10 := by
  revert h; revert b; decide

private theorem ne_lineByte {b : Byte} (h1 : b ≠ 13) (h2 : b ≠ 10) : isLineByte b = true := by
  revert h1 h2; revert b; decide

/-- Scanning the remainder of a line `l` followed by the framed lines `ls`. -/
theorem scan_false_wire (l : Bytes) (hl : ∀ b ∈ l, isLineByte b = true)
    (ls : List Bytes) (hls : ∀ l' ∈ ls, LineOK l') (rest : Bytes) :
    scan false (l ++ 13 :: 10 :: (wire ls ++ rest)) = .lines (l :: ls) rest := by
  induction ls generalizing l with
  | nil =>
    induction l with
    | nil => simp [scan_cons, wire]
    | cons b l ih =>
      have ⟨h1, h2⟩ := lineByte_ne (hl b (by simp))
      have := ih (fun x hx => hl x (by simp [hx]))
      simp [scan_cons, h1, h2, this]
  | cons m ms ihs =>
    have hm := hls m (by simp)
    have hms : ∀ l' ∈ ms, LineOK l' := fun x hx => hls x (by simp [hx])
    have key : scan true (wire (m :: ms) ++ rest) = .lines (m :: ms) rest := by
      obtain ⟨hne, hmb⟩ := hm
      cases m with
      | nil => exact absurd rfl hne
      | cons c m' =>
        have ⟨h1, h2⟩ := lineByte_ne (hmb c (by simp))
        have := ihs m' (fun x hx => hmb x (by simp [hx])) hms
        simp [wire] at this ⊢
        simp [scan_cons, h1, h2, this]
    induction l with
    | nil => simp [scan_cons, key]
    | cons b l ih =>
      have ⟨h1, h2⟩ := lineByte_ne (hl b (by simp))
      have := ih (fun x hx => hl x (by simp [hx]))
      simp [scan_cons, h1, h2, this]

/-- **Completeness of framing.** A framed head is recognized exactly, and
everything after it is left unconsumed. -/
theorem scan_complete (ls : List Bytes) (hls : ∀ l ∈ ls, LineOK l) (rest : Bytes) :
    scan true (wire ls ++ rest) = .lines ls rest := by
  cases ls with
  | nil => simp [scan_cons, wire]
  | cons m ms =>
    obtain ⟨hne, hmb⟩ := hls m (by simp)
    cases m with
    | nil => exact absurd rfl hne
    | cons c m' =>
      have ⟨h1, h2⟩ := lineByte_ne (hmb c (by simp))
      have := scan_false_wire m' (fun x hx => hmb x (by simp [hx])) ms
        (fun x hx => hls x (by simp [hx])) rest
      simp [wire] at this ⊢
      simp [scan_cons, h1, h2, this]

/-- Soundness of framing, for both scan positions. -/
theorem scan_sound_aux (n : Nat) : ∀ (bs : Bytes), bs.length ≤ n → ∀ (ls : List Bytes) (rest : Bytes),
    (scan true bs = .lines ls rest → bs = wire ls ++ rest ∧ ∀ l ∈ ls, LineOK l) ∧
    (scan false bs = .lines ls rest → ∃ l ls', ls = l :: ls' ∧
        bs = l ++ 13 :: 10 :: (wire ls' ++ rest) ∧ (∀ b ∈ l, isLineByte b = true) ∧
        ∀ l' ∈ ls', LineOK l') := by
  induction n with
  | zero =>
    intro bs hbs ls rest
    have : bs = [] := List.eq_nil_of_length_eq_zero (Nat.le_zero.mp hbs)
    subst this
    simp [scan]
  | succ n ih =>
    intro bs hbs ls rest
    match bs, hbs with
    | [], _ => simp [scan]
    | [b], _ =>
      by_cases h13 : b = 13
      · simp [scan, h13]
      · by_cases h10 : b = 10
        · simp [scan, h10]
        · simp [scan, h13, h10]
    | b :: c :: tl, hbs =>
      have hlen1 : (c :: tl).length ≤ n := by simp at hbs ⊢; omega
      have hlen2 : tl.length ≤ n := by simp at hbs ⊢; omega
      by_cases h13 : b = 13
      · by_cases hc : c = 10
        · subst h13 hc
          refine ⟨?_, ?_⟩
          · intro h
            simp [scan] at h
            obtain ⟨rfl, rfl⟩ := h
            simp [wire]
          · intro h
            simp only [scan, ite_true] at h
            cases hs : scan true tl with
            | incomplete => simp [hs] at h
            | bare => simp [hs] at h
            | lines ls' r =>
              simp [hs] at h
              obtain ⟨rfl, rfl⟩ := h
              have ⟨e, ok⟩ := (ih tl hlen2 ls' r).1 hs
              exact ⟨[], ls', rfl, by simp [e], by simp, ok⟩
        · subst h13
          simp [scan, hc]
      · by_cases h10 : b = 10
        · subst h10; simp [scan]
        · have hb := ne_lineByte h13 h10
          have body : ∀ s, scan s (b :: c :: tl) = .lines ls rest → ∃ l ls', ls = (b :: l) :: ls' ∧
              b :: c :: tl = (b :: l) ++ 13 :: 10 :: (wire ls' ++ rest) ∧
              (∀ x ∈ b :: l, isLineByte x = true) ∧ ∀ l' ∈ ls', LineOK l' := by
            intro s h
            rw [scan_cons] at h
            simp only [h13, h10, ite_false] at h
            cases hs : scan false (c :: tl) with
            | incomplete => simp [hs] at h
            | bare => simp [hs] at h
            | lines ls0 r =>
              cases ls0 with
              | nil => simp [hs] at h
              | cons l ls' =>
                simp [hs] at h
                obtain ⟨rfl, rfl⟩ := h
                obtain ⟨l2, ls2, e1, e2, ok1, ok2⟩ := (ih (c :: tl) hlen1 (l :: ls') r).2 hs
                simp at e1
                obtain ⟨rfl, rfl⟩ := e1
                refine ⟨l, ls', rfl, by simp [e2], ?_, ok2⟩
                intro x hx
                simp at hx
                rcases hx with rfl | hx
                · exact hb
                · exact ok1 x hx
          refine ⟨?_, ?_⟩
          · intro h
            obtain ⟨l, ls', rfl, e, ok1, ok2⟩ := body true h
            refine ⟨by simp [wire] at e ⊢; exact e, ?_⟩
            intro l' hl'
            simp at hl'
            rcases hl' with rfl | hl'
            · exact ⟨by simp, ok1⟩
            · exact ok2 l' hl'
          · intro h
            obtain ⟨l, ls', rfl, e, ok1, ok2⟩ := body false h
            exact ⟨b :: l, ls', rfl, e, ok1, ok2⟩

/-- **Soundness of framing.** Whatever `scan` recognizes is a framed head
followed by the reported remainder. -/
theorem scan_sound {bs : Bytes} {ls : List Bytes} {rest : Bytes}
    (h : scan true bs = .lines ls rest) : bs = wire ls ++ rest ∧ ∀ l ∈ ls, LineOK l :=
  (scan_sound_aux bs.length bs (Nat.le_refl _) ls rest).1 h

/-- A recognized head stays recognized, with the same lines, when more input
arrives. -/
theorem scan_lines_stable {bs : Bytes} {ls : List Bytes} {rest : Bytes}
    (h : scan true bs = .lines ls rest) (ext : Bytes) :
    scan true (bs ++ ext) = .lines ls (rest ++ ext) := by
  obtain ⟨e, ok⟩ := scan_sound h
  rw [e, List.append_assoc]
  exact scan_complete ls ok (rest ++ ext)

/-- A bare `CR` or `LF` stays a bare `CR` or `LF` when more input arrives. -/
theorem scan_bare_stable (n : Nat) : ∀ (bs : Bytes), bs.length ≤ n → ∀ (s : Bool) (ext : Bytes),
    scan s bs = .bare → scan s (bs ++ ext) = .bare := by
  induction n with
  | zero =>
    intro bs hbs s ext
    have : bs = [] := List.eq_nil_of_length_eq_zero (Nat.le_zero.mp hbs)
    subst this
    simp [scan]
  | succ n ih =>
    intro bs hbs s ext h
    match bs, hbs with
    | [], _ => simp [scan] at h
    | [b], _ =>
      by_cases h13 : b = 13
      · simp [scan, h13] at h
      · by_cases h10 : b = 10
        · simp [scan_cons, h10]
        · simp [scan, h13, h10] at h
    | b :: c :: tl, hbs =>
      have hlen1 : (c :: tl).length ≤ n := by simp at hbs ⊢; omega
      have hlen2 : tl.length ≤ n := by simp at hbs ⊢; omega
      by_cases h13 : b = 13
      · by_cases hc : c = 10
        · subst h13 hc
          cases s with
          | true => simp [scan] at h
          | false =>
            simp only [scan, ite_true, List.cons_append] at h ⊢
            cases hs : scan true tl with
            | incomplete => simp [hs] at h
            | lines ls' r => simp [hs] at h
            | bare => simp [ih tl hlen2 true ext hs]
        · subst h13; simp [scan, hc]
      · by_cases h10 : b = 10
        · subst h10; simp [scan]
        · simp only [scan, h13, h10, ite_false, List.cons_append] at h ⊢
          cases hs : scan false (c :: tl) with
          | incomplete => simp [hs] at h
          | bare =>
            have := ih (c :: tl) hlen1 false ext hs
            simp only [List.cons_append] at this
            simp [this]
          | lines ls0 r =>
            cases ls0 with
            | nil =>
              have := (scan_sound_aux _ (c :: tl) (Nat.le_refl _) [] r).2 hs
              simp at this
            | cons l ls' => simp [hs] at h

end RackProof.HTTP
