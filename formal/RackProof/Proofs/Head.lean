import RackProof.HTTP.Head
import RackProof.Proofs.Lines

/-!
# The syntactic oracle is sound and complete

Main results, all about `parseHead` relative to the specification `Encodes`:

* `parseHead_complete` — every wire form of a request head is accepted, with
  exactly that head, consuming exactly its own octets, whatever follows.
* `parseHead_sound` — every accepted input starts with a wire form of the
  reported head, and the reported length is the length of that wire form.
* `encodes_unique` — a byte stream starts with at most one request head, with
  one boundary: interpretation is deterministic and never takes octets that
  belong to what follows.
* `parseHead_stable` — a verdict, once reached, is not changed by later input.
* `receive_eq_parseHead` — the verdict does not depend on how the input was
  fragmented.
-/

namespace RackProof.HTTP

open RackProof

/-! ## List lemmas -/

section ListLemmas

variable {α : Type} {p : α → Bool}

theorem takeWhile_append_stop {a : List α} {x : α} {b : List α}
    (ha : ∀ y ∈ a, p y = true) (hx : p x = false) : (a ++ x :: b).takeWhile p = a := by
  induction a with
  | nil => simp [hx]
  | cons y a ih =>
    have hy := ha y (by simp)
    simp [hy, ih (fun z hz => ha z (by simp [hz]))]

theorem dropWhile_append_stop {a : List α} {x : α} {b : List α}
    (ha : ∀ y ∈ a, p y = true) (hx : p x = false) : (a ++ x :: b).dropWhile p = x :: b := by
  induction a with
  | nil => simp [hx]
  | cons y a ih =>
    have hy := ha y (by simp)
    simp [hy, ih (fun z hz => ha z (by simp [hz]))]

theorem takeWhile_all {a : List α} (ha : ∀ y ∈ a, p y = true) : a.takeWhile p = a := by
  induction a with
  | nil => rfl
  | cons y a ih =>
    have hy := ha y (by simp)
    simp [hy, ih (fun z hz => ha z (by simp [hz]))]

theorem dropWhile_all {a : List α} (ha : ∀ y ∈ a, p y = true) : a.dropWhile p = [] := by
  induction a with
  | nil => rfl
  | cons y a ih =>
    have hy := ha y (by simp)
    simp [hy, ih (fun z hz => ha z (by simp [hz]))]

theorem mem_takeWhile {a : List α} {y : α} (h : y ∈ a.takeWhile p) : p y = true := by
  induction a with
  | nil => simp at h
  | cons z a ih =>
    by_cases hz : p z = true
    · simp [hz] at h
      rcases h with rfl | h
      · exact hz
      · exact ih h
    · simp [hz] at h

theorem take_append_drop_while (a : List α) : a.takeWhile p ++ a.dropWhile p = a := by
  induction a with
  | nil => rfl
  | cons z a ih =>
    by_cases hz : p z = true <;> simp [hz, ih]

theorem head_dropWhile {a : List α} {y : α} (h : (a.dropWhile p).head? = some y) :
    p y = false := by
  induction a with
  | nil => simp at h
  | cons z a ih =>
    by_cases hz : p z = true
    · simp [hz] at h; exact ih h
    · simp [hz] at h; subst h; simpa using hz

end ListLemmas

/-! ## Request line -/

/-- **Request-line completeness.** -/
theorem parseRequestLine_wire {r : RequestLine} (h : r.WF) :
    parseRequestLine r.wire = some r := by
  have sp : isTchar 32 = false := by decide
  have sp' : isTargetByte 32 = false := by decide
  have m1 := takeWhile_append_stop (b := r.target ++ [32, 72, 84, 84, 80, 47, r.major, 46, r.minor])
    h.method_tchar sp
  have m2 := dropWhile_append_stop (b := r.target ++ [32, 72, 84, 84, 80, 47, r.major, 46, r.minor])
    h.method_tchar sp
  have t1 := takeWhile_append_stop (b := [72, 84, 84, 80, 47, r.major, 46, r.minor])
    h.target_byte sp'
  have t2 := dropWhile_append_stop (b := [72, 84, 84, 80, 47, r.major, 46, r.minor])
    h.target_byte sp'
  simp only [parseRequestLine, RequestLine.wire, m1, m2, t1, t2]
  simp [h.method_ne, h.target_ne, h.major_digit, h.minor_digit]

/-- **Request-line soundness.** -/
theorem parseRequestLine_some {l : Bytes} {r : RequestLine} (h : parseRequestLine l = some r) :
    r.WF ∧ l = r.wire := by
  unfold parseRequestLine at h
  have e1 := take_append_drop_while (p := isTchar) l
  cases hd : l.dropWhile isTchar with
  | nil => simp [hd] at h
  | cons sp rest =>
    simp only [hd] at h e1
    have e2 := take_append_drop_while (p := isTargetByte) rest
    split at h
    · rename_i sp' hh t1 t2 pp sl mj dot mn hd2
      rw [hd2] at e2
      split at h
      · rename_i c
        obtain ⟨rfl, hm, ht, rfl, rfl, rfl, rfl, rfl, rfl, rfl, hmj, hmn⟩ := c
        cases h
        refine ⟨⟨hm, fun b hb => mem_takeWhile hb, ht, fun b hb => mem_takeWhile hb, hmj, hmn⟩, ?_⟩
        simp only [RequestLine.wire]
        rw [e2]; exact e1.symm
      · cases h
    · cases h

/-- A well-formed request line can be framed. -/
theorem RequestLine.WF.lineOK {r : RequestLine} (h : r.WF) : LineOK r.wire := by
  refine ⟨?_, ?_⟩
  · simp [RequestLine.wire]
  · intro b hb
    simp only [RequestLine.wire, List.mem_append, List.mem_cons] at hb
    rcases hb with hb | rfl | hb | hb
    · exact isTchar_lineByte (h.method_tchar b hb)
    · decide
    · exact isTargetByte_lineByte (h.target_byte b hb)
    · simp at hb
      rcases hb with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
      all_goals first | decide | exact isDigit_lineByte h.major_digit | exact isDigit_lineByte h.minor_digit

/-! ## Whitespace trimming -/

theorem trimRight_cons (b : Byte) (bs : Bytes) : trimRight (b :: bs) =
    match trimRight bs with
    | [] => if isOWS b then [] else [b]
    | t => b :: t := rfl

theorem trimRight_ows {o : Bytes} (ho : ∀ b ∈ o, isOWS b = true) : trimRight o = [] := by
  induction o with
  | nil => rfl
  | cons b o ih =>
    simp [trimRight, ih (fun x hx => ho x (by simp [hx])), ho b (by simp)]

theorem trimRight_append_ows {v o : Bytes} (ho : ∀ b ∈ o, isOWS b = true)
    (hv : ∀ b, v.getLast? = some b → isOWS b = false) : trimRight (v ++ o) = v := by
  induction v with
  | nil => simpa using trimRight_ows ho
  | cons b v ih =>
    cases v with
    | nil =>
      have hb := hv b (by simp)
      simp [trimRight, trimRight_ows ho, hb]
    | cons c v' =>
      have := ih (fun x hx => hv x (by simpa [List.getLast?_cons_cons] using hx))
      simp only [List.cons_append] at this ⊢
      rw [trimRight_cons, this]

theorem trimRight_decomp (v : Bytes) :
    ∃ o : Bytes, (∀ b ∈ o, isOWS b = true) ∧ v = trimRight v ++ o := by
  induction v with
  | nil => exact ⟨[], by simp, rfl⟩
  | cons b v ih =>
    obtain ⟨o, ho, e⟩ := ih
    cases ht : trimRight v with
    | nil =>
      rw [ht] at e
      by_cases hb : isOWS b = true
      · refine ⟨b :: o, ?_, by simp [trimRight, ht, hb]; simpa using e⟩
        intro x hx
        simp at hx
        rcases hx with rfl | hx
        · exact hb
        · exact ho x hx
      · exact ⟨o, ho, by simp [trimRight, ht, hb, ← e]⟩
    | cons c t =>
      rw [ht] at e
      exact ⟨o, ho, by simp [trimRight, ht, ← e]⟩

theorem trimRight_getLast (v : Bytes) :
    ∀ b, (trimRight v).getLast? = some b → isOWS b = false := by
  induction v with
  | nil => simp [trimRight]
  | cons c v ih =>
    intro b hb
    cases ht : trimRight v with
    | nil =>
      by_cases hc : isOWS c = true
      · simp [trimRight, ht, hc] at hb
      · simp [trimRight, ht, hc] at hb; subst hb; simpa using hc
    | cons d t =>
      simp only [trimRight, ht, List.getLast?_cons_cons] at hb
      exact ih b (by rw [ht]; exact hb)

theorem trimRight_head {v : Bytes} {b : Byte} (h : (trimRight v).head? = some b) :
    v.head? = some b := by
  cases v with
  | nil => simp [trimRight] at h
  | cons c v =>
    cases ht : trimRight v with
    | nil =>
      by_cases hc : isOWS c = true
      · simp [trimRight, ht, hc] at h
      · simp [trimRight, ht, hc] at h; simp [h]
    | cons d t => simp [trimRight, ht] at h; simp [h]

/-! ## Field lines -/

/-- **Field-line completeness.** -/
theorem parseFieldLine_complete {f : Field} {l : Bytes} (hf : f.WF) (hl : FieldLine f l) :
    parseFieldLine l = some f := by
  obtain ⟨o₁, o₂, h₁, h₂, rfl⟩ := hl
  have colon : isTchar 58 = false := by decide
  have m1 := takeWhile_append_stop (b := o₁ ++ (f.value ++ o₂)) hf.name_tchar colon
  have m2 := dropWhile_append_stop (b := o₁ ++ (f.value ++ o₂)) hf.name_tchar colon
  have hall : (o₁ ++ (f.value ++ o₂)).all isFieldByte = true := by
    simp only [List.all_eq_true, List.mem_append]
    rintro b (hb | hb | hb)
    · exact isOWS_fieldByte (h₁ b hb)
    · exact hf.value_byte b hb
    · exact isOWS_fieldByte (h₂ b hb)
  have htrim : trimOWS (o₁ ++ (f.value ++ o₂)) = f.value := by
    unfold trimOWS
    cases hv : f.value with
    | nil =>
      have : ∀ b ∈ o₁ ++ ([] ++ o₂), isOWS b = true := by
        intro b hb
        simp at hb
        rcases hb with hb | hb
        · exact h₁ b hb
        · exact h₂ b hb
      rw [dropWhile_all this]; rfl
    | cons c v' =>
      have hc : isOWS c = false := hf.no_leading c (by simp [hv])
      have : (o₁ ++ c :: (v' ++ o₂)).dropWhile isOWS = c :: (v' ++ o₂) :=
        dropWhile_append_stop h₁ hc
      simp only [List.cons_append, this]
      have := trimRight_append_ows (v := c :: v') h₂ (by rw [← hv]; exact hf.no_trailing)
      simpa using this
  simp only [parseFieldLine, m1, m2]
  simp [hf.name_ne, hall, htrim]

/-- **Field-line soundness.** -/
theorem parseFieldLine_some {l : Bytes} {f : Field} (h : parseFieldLine l = some f) :
    f.WF ∧ FieldLine f l := by
  unfold parseFieldLine at h
  have e1 := take_append_drop_while (p := isTchar) l
  cases hd : l.dropWhile isTchar with
  | nil => simp [hd] at h
  | cons c r =>
    simp only [hd] at h e1
    split at h
    · rename_i cnd
      obtain ⟨rfl, hn, hall⟩ := cnd
      cases h
      have e2 := take_append_drop_while (p := isOWS) r
      obtain ⟨o₂, ho₂, e3⟩ := trimRight_decomp (r.dropWhile isOWS)
      have hr : ∀ b ∈ r, isFieldByte b = true := by simpa using hall
      refine ⟨⟨hn, fun b hb => mem_takeWhile hb, ?_, ?_, ?_⟩, ?_⟩
      · intro b hb
        apply hr
        rw [← e2, e3]
        simp only [trimOWS] at hb
        simp [hb]
      · intro b hb
        exact head_dropWhile (trimRight_head hb)
      · exact trimRight_getLast _
      · refine ⟨r.takeWhile isOWS, o₂, fun b hb => mem_takeWhile hb, ho₂, ?_⟩
        simp only [trimOWS]
        rw [← e3, e2]; exact e1.symm
    · cases h

/-- A well-formed field line can be framed. -/
theorem FieldLine.lineOK {f : Field} {l : Bytes} (hf : f.WF) (hl : FieldLine f l) : LineOK l := by
  obtain ⟨o₁, o₂, h₁, h₂, rfl⟩ := hl
  refine ⟨?_, ?_⟩
  · have := hf.name_ne
    simp
  · intro b hb
    simp only [List.mem_append, List.mem_cons] at hb
    rcases hb with hb | rfl | hb | hb | hb
    · exact isTchar_lineByte (hf.name_tchar b hb)
    · decide
    · exact isOWS_lineByte (h₁ b hb)
    · exact isFieldByte_lineByte (hf.value_byte b hb)
    · exact isOWS_lineByte (h₂ b hb)

theorem parseFieldLines_complete {fs : List Field} {ls : List Bytes} (h : FieldLines fs ls) :
    parseFieldLines ls = .ok fs := by
  induction ls generalizing fs with
  | nil =>
    cases fs with
    | nil => rfl
    | cons f fs => simp [FieldLines] at h
  | cons l ls ih =>
    cases fs with
    | nil => simp [FieldLines] at h
    | cons f fs =>
      obtain ⟨⟨hf, hl⟩, hrest⟩ := h
      simp [parseFieldLines, parseFieldLine_complete hf hl, ih hrest]

theorem parseFieldLines_ok {ls : List Bytes} {fs : List Field} (h : parseFieldLines ls = .ok fs) :
    FieldLines fs ls := by
  induction ls generalizing fs with
  | nil =>
    simp [parseFieldLines] at h
    subst h
    trivial
  | cons l ls ih =>
    simp only [parseFieldLines] at h
    cases hp : parseFieldLine l with
    | none => simp [hp] at h
    | some f =>
      cases hr : parseFieldLines ls with
      | error e => simp [hp, hr] at h
      | ok fs' =>
        simp [hp, hr] at h
        subst h
        exact ⟨parseFieldLine_some hp, ih hr⟩

theorem FieldLines.lineOK {fs : List Field} {ls : List Bytes} (h : FieldLines fs ls) :
    ∀ l ∈ ls, LineOK l := by
  induction ls generalizing fs with
  | nil => simp
  | cons l ls ih =>
    cases fs with
    | nil => simp [FieldLines] at h
    | cons f fs =>
      obtain ⟨⟨hf, hl⟩, hrest⟩ := h
      intro x hx
      simp at hx
      rcases hx with rfl | hx
      · exact FieldLine.lineOK hf hl
      · exact ih hrest x hx

/-! ## Request head -/

/-- **Completeness.** If `pre` is a wire form of the request head `h`, then any
byte stream starting with `pre` is accepted as `h`, and exactly the octets of
`pre` are consumed — regardless of what follows. -/
theorem parseHead_complete {h : Head} {pre : Bytes} (enc : Encodes h pre) (rest : Bytes) :
    parseHead (pre ++ rest) = .head h pre.length := by
  obtain ⟨hl, fls, hf, rfl⟩ := enc
  have ok : ∀ l ∈ h.line.wire :: fls, LineOK l := by
    intro l hmem
    simp at hmem
    rcases hmem with rfl | hmem
    · exact hl.lineOK
    · exact hf.lineOK l hmem
  simp only [parseHead, scan_complete _ ok rest, parseRequestLine_wire hl,
    parseFieldLines_complete hf]
  simp

/-- **Soundness.** If a byte stream is accepted as the request head `h` with
`n` octets consumed, then its first `n` octets are a wire form of `h`. -/
theorem parseHead_sound {bs : Bytes} {h : Head} {n : Nat} (hp : parseHead bs = .head h n) :
    ∃ pre rest, bs = pre ++ rest ∧ n = pre.length ∧ Encodes h pre := by
  unfold parseHead at hp
  cases hs : scan true bs with
  | incomplete => simp [hs] at hp
  | bare => simp [hs] at hp
  | lines ls rest =>
    cases ls with
    | nil => simp [hs] at hp
    | cons l ls =>
      simp only [hs] at hp
      cases hr : parseRequestLine l with
      | none => simp [hr] at hp
      | some rl =>
        cases hf : parseFieldLines ls with
        | error e => simp [hr, hf] at hp
        | ok fs =>
          simp only [hr, hf, Parse.head.injEq] at hp
          obtain ⟨rfl, rfl⟩ := hp
          obtain ⟨e, _⟩ := scan_sound hs
          obtain ⟨wf, rfl⟩ := parseRequestLine_some hr
          refine ⟨wire (rl.wire :: ls), rest, e, ?_, wf, ls, parseFieldLines_ok hf, rfl⟩
          rw [e]; simp

/-- **Uniqueness of interpretation and of the request boundary.** If two
request heads are both wire prefixes of the same byte stream, they are the
same head with the same extent. A request's octets are never attributed to its
successor, nor a successor's to it. -/
theorem encodes_unique {h₁ h₂ : Head} {p₁ p₂ r₁ r₂ : Bytes}
    (e₁ : Encodes h₁ p₁) (e₂ : Encodes h₂ p₂) (eq : p₁ ++ r₁ = p₂ ++ r₂) :
    h₁ = h₂ ∧ p₁ = p₂ ∧ r₁ = r₂ := by
  have a := parseHead_complete e₁ r₁
  have b := parseHead_complete e₂ r₂
  rw [eq, b] at a
  simp only [Parse.head.injEq] at a
  obtain ⟨rfl, hlen⟩ := a
  have hp : p₁ = p₂ := by
    have := congrArg (List.take p₁.length) eq
    simpa [hlen] using this
  subst hp
  exact ⟨rfl, rfl, List.append_cancel_left eq⟩

/-- **Stability.** Once a verdict other than `incomplete` has been reached, no
further input changes it. -/
theorem parseHead_stable {bs : Bytes} (h : parseHead bs ≠ .incomplete) (ext : Bytes) :
    parseHead (bs ++ ext) = parseHead bs := by
  unfold parseHead at h ⊢
  cases hs : scan true bs with
  | incomplete => simp [hs] at h
  | bare => simp [scan_bare_stable bs.length bs (Nat.le_refl _) true ext hs]
  | lines ls rest =>
    have hlen : rest.length ≤ bs.length := by
      have := (scan_sound hs).1
      rw [this]; simp
    simp only [scan_lines_stable hs ext]
    cases ls with
    | nil => rfl
    | cons l ls =>
      simp only
      cases parseRequestLine l with
      | none => rfl
      | some rl =>
        simp only
        cases parseFieldLines ls with
        | error e => rfl
        | ok fs =>
          simp only [List.length_append, Parse.head.injEq, true_and]
          omega

/-! ## Independence from fragmentation -/

private theorem receive_aux (chunks : List Bytes) : ∀ (r : Receiver) (seen : Bytes),
    r.verdict = parseHead seen → (r.verdict = .incomplete → r.buffer = seen) →
    (chunks.foldl Receiver.feed r).verdict = parseHead (seen ++ chunks.flatten) := by
  induction chunks with
  | nil => intro r seen hv _; simpa using hv
  | cons c cs ih =>
    intro r seen hv hb
    simp only [List.foldl_cons, List.flatten_cons, ← List.append_assoc]
    apply ih
    · by_cases hi : r.verdict = .incomplete
      · simp [Receiver.feed, hi, hb hi]
      · simp only [Receiver.feed, hi, ite_false]
        rw [hv, parseHead_stable (by rw [← hv]; exact hi)]
    · intro hi'
      by_cases hi : r.verdict = .incomplete
      · simp [Receiver.feed, hi, hb hi]
      · simp only [Receiver.feed, hi, ite_false] at hi'

/-- **Independence from fragmentation.** A receiver that is handed the input
in arbitrary fragments, and decides as early as it can, reaches the same
verdict as one that sees the whole input at once. -/
theorem receive_eq_parseHead (chunks : List Bytes) :
    receive chunks = parseHead chunks.flatten := by
  have := receive_aux chunks Receiver.init [] (by simp [Receiver.init, parseHead, scan])
    (fun _ => rfl)
  simpa [receive] using this

/-- Two fragmentations of the same input give the same verdict. -/
theorem receive_fragmentation_independent {c₁ c₂ : List Bytes}
    (h : c₁.flatten = c₂.flatten) : receive c₁ = receive c₂ := by
  rw [receive_eq_parseHead, receive_eq_parseHead, h]

end RackProof.HTTP
