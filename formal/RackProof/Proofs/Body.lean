import RackProof.HTTP.Body
import RackProof.Proofs.Head

/-!
# Chunked body framing proofs

Declarative specification (`ChunkedEncodes`) of RFC 9112 §7.1 `chunked-body`
in strict CRLF form and machine-checked proofs relating it to
`decodeChunked false`:

* `decodeChunked_sound` — every `.done` result comes from a valid
  `ChunkedEncodes` wire prefix of the reported length.
* `decodeChunked_within_input` — the reported wire length never exceeds the
  input length.
* `decodeChunked_complete` — every byte stream starting with a valid
  `ChunkedEncodes` wire form is decoded as `.done` with the exact content,
  trailers, extension length, and wire length, whatever follows.
* `chunkedEncodes_unique` — a byte stream starts with at most one chunked-body
  wire form and boundary (no framing ambiguity).
* `decodeChunked_done_stable` — once `decodeChunked false` returns `.done`,
  appending any further bytes yields the exact same `.done` result.
* `decodeChunked_malformed_stable` — once `decodeChunked false` returns
  `.malformed`, appending any further bytes still yields `.malformed`.
* `decodeChunked_prefix_incomplete` — every proper prefix of a valid
  chunked-body wire form yields `.incomplete`.
-/

namespace RackProof.HTTP

open RackProof

/-! ## Byte and extension helpers -/

private theorem lineByte_ne {b : Byte} (h : isLineByte b = true) : b ≠ 13 ∧ b ≠ 10 := by
  revert h; revert b; decide

private theorem ne_lineByte {b : Byte} (h1 : b ≠ 13) (h2 : b ≠ 10) : isLineByte b = true := by
  revert h1 h2; revert b; decide

private theorem isHexDigit_lineByte {b : Byte} (h : isHexDigit b = true) : isLineByte b = true := by
  revert h; revert b; decide

private theorem isOWS_not_hexDigit {b : Byte} (h : isOWS b = true) : isHexDigit b = false := by
  revert h; revert b; decide

private theorem semi_not_hexDigit : isHexDigit 59 = false := by decide

private theorem quotedPair_lineByte {b : Byte}
    (h : (b = 9 || b = 32 || (33 ≤ b && b != 127)) = true) : isLineByte b = true := by
  revert h; revert b; decide

private theorem qdtext_lineByte {b : Byte}
    (h : (b = 9 || b = 32 || b = 33 || (35 ≤ b && b ≤ 91) || (93 ≤ b && b ≤ 126) || 128 ≤ b) = true) :
    isLineByte b = true := by
  revert h; revert b; decide

private theorem quotedRest_lineByte : ∀ {q after : Bytes},
    quotedRest q = some after →
    ∃ mid, q = mid ++ after ∧ ∀ b ∈ mid, isLineByte b = true
  | [], _, h => by simp [quotedRest] at h
  | 34 :: r, after, h => by
    simp only [quotedRest, Option.some.injEq] at h
    subst h
    exact ⟨[34], rfl, by intro b hb; simp at hb; subst hb; decide⟩
  | 92 :: [], _, h => by
    simp [quotedRest] at h
  | 92 :: c :: r, after, h => by
    simp only [quotedRest] at h
    split at h
    · rename_i hc
      obtain ⟨mid, hm, hok⟩ := quotedRest_lineByte h
      refine ⟨92 :: c :: mid, by simp [hm], ?_⟩
      intro b hb
      simp at hb
      rcases hb with rfl | rfl | hb
      · decide
      · exact quotedPair_lineByte hc
      · exact hok b hb
    · cases h
  | c :: r, after, h => by
    by_cases h34 : c = 34
    · subst h34
      simp only [quotedRest, Option.some.injEq] at h
      subst h
      exact ⟨[34], rfl, by intro b hb; simp at hb; subst hb; decide⟩
    · by_cases h92 : c = 92
      · subst h92
        cases r with
        | nil => simp [quotedRest] at h
        | cons c' r' =>
          simp only [quotedRest] at h
          split at h
          · rename_i hc'
            obtain ⟨mid, hm, hok⟩ := quotedRest_lineByte h
            refine ⟨92 :: c' :: mid, by simp [hm], ?_⟩
            intro b hb
            simp at hb
            rcases hb with rfl | rfl | hb
            · decide
            · exact quotedPair_lineByte hc'
            · exact hok b hb
          · cases h
      · have hq : quotedRest (c :: r) =
            if c = 9 || c = 32 || c = 33 || (35 ≤ c && c ≤ 91) || (93 ≤ c && c ≤ 126) || 128 ≤ c then
              quotedRest r
            else none := by
          cases r <;> simp [quotedRest, h92]
        rw [hq] at h
        split at h
        · rename_i hc
          obtain ⟨mid, hm, hok⟩ := quotedRest_lineByte h
          refine ⟨c :: mid, by simp [hm], ?_⟩
          intro b hb
          simp at hb
          rcases hb with rfl | hb
          · exact qdtext_lineByte hc
          · exact hok b hb
        · cases h

private theorem chunkExt_lineByte : ∀ {fuel : Nat} {ext : Bytes},
    chunkExt fuel ext = true → ∀ b ∈ ext, isLineByte b = true
  | _, [], _, _, hb => by simp at hb
  | 0, _ :: _, h, _, _ => by simp [chunkExt] at h
  | fuel + 1, x :: xs, h, b, hb => by
    simp only [chunkExt] at h
    have e1 := take_append_drop_while (p := isOWS) (x :: xs)
    cases h1 : (x :: xs).dropWhile isOWS with
    | nil => simp [h1] at h
    | cons c1 r1 =>
      rw [h1] at h e1
      by_cases hc1 : c1 = 59
      · subst hc1
        simp only at h
        have e2 := take_append_drop_while (p := isOWS) r1
        have e3 := take_append_drop_while (p := isTchar) (r1.dropWhile isOWS)
        split at h
        · cases h
        · have heq_all : x :: xs = (x :: xs).takeWhile isOWS ++ 59 ::
              (r1.takeWhile isOWS ++ (r1.dropWhile isOWS).takeWhile isTchar ++
                (r1.dropWhile isOWS).dropWhile isTchar) := by
            rw [List.append_assoc, e3, e2, e1]
          have hrem : ∀ y ∈ (r1.dropWhile isOWS).dropWhile isTchar, isLineByte y = true := by
            have e4 := take_append_drop_while (p := isOWS) ((r1.dropWhile isOWS).dropWhile isTchar)
            cases h4 : ((r1.dropWhile isOWS).dropWhile isTchar).dropWhile isOWS with
            | nil =>
              simp only [h4] at h
              exact chunkExt_lineByte h
            | cons c4 v =>
              rw [h4] at h e4
              by_cases hc4 : c4 = 61
              · subst hc4
                simp only at h
                have e5 := take_append_drop_while (p := isOWS) v
                cases h5 : v.dropWhile isOWS with
                | nil =>
                  simp only [h5] at h
                  split at h
                  · cases h
                  · have htail := chunkExt_lineByte h
                    intro y hy
                    rw [← e4] at hy
                    simp only [List.mem_append, List.mem_cons] at hy
                    rcases hy with hy | rfl | hy
                    · exact isOWS_lineByte (mem_takeWhile hy)
                    · decide
                    · rw [← e5, h5] at hy
                      simp only [List.append_nil] at hy
                      exact isOWS_lineByte (mem_takeWhile hy)
                | cons c5 q =>
                  rw [h5] at h e5
                  by_cases hc5 : c5 = 34
                  · subst hc5
                    simp only at h
                    cases hq : quotedRest q with
                    | none => simp [hq] at h
                    | some after =>
                      simp only [hq] at h
                      obtain ⟨mid, hmid, hmid_ok⟩ := quotedRest_lineByte hq
                      have hafter_ok := chunkExt_lineByte h
                      intro y hy
                      rw [← e4] at hy
                      simp only [List.mem_append, List.mem_cons] at hy
                      rcases hy with hy | rfl | hy
                      · exact isOWS_lineByte (mem_takeWhile hy)
                      · decide
                      · rw [← e5] at hy
                        simp only [List.mem_append, List.mem_cons] at hy
                        rcases hy with hy | rfl | hy
                        · exact isOWS_lineByte (mem_takeWhile hy)
                        · decide
                        · rw [hmid] at hy
                          simp only [List.mem_append] at hy
                          rcases hy with hy | hy
                          · exact hmid_ok y hy
                          · exact hafter_ok y hy
                  · split at h
                    · rename_i q' heq; injection heq with h34; exact absurd h34 hc5
                    · split at h
                      · cases h
                      · have e6 := take_append_drop_while (p := isTchar) (c5 :: q)
                        have htail_ok := chunkExt_lineByte h
                        intro y hy
                        rw [← e4] at hy
                        simp only [List.mem_append, List.mem_cons] at hy
                        rcases hy with hy | rfl | hy
                        · exact isOWS_lineByte (mem_takeWhile hy)
                        · decide
                        · rw [← e5] at hy
                          simp only [List.mem_append] at hy
                          rcases hy with hy | hy
                          · exact isOWS_lineByte (mem_takeWhile hy)
                          · rw [← e6] at hy
                            simp only [List.mem_append] at hy
                            rcases hy with hy | hy
                            · exact isTchar_lineByte (mem_takeWhile hy)
                            · exact htail_ok y hy
              · split at h
                · rename_i v' heq; injection heq with h61; exact absurd h61 hc4
                · exact chunkExt_lineByte h
          rw [heq_all] at hb
          simp only [List.mem_append, List.mem_cons] at hb
          rcases hb with hb | rfl | (hb | hb) | hb
          · exact isOWS_lineByte (mem_takeWhile hb)
          · decide
          · exact isOWS_lineByte (mem_takeWhile hb)
          · exact isTchar_lineByte (mem_takeWhile hb)
          · exact hrem b hb
      · split at h
        · rename_i r1' heq; injection heq with h59; exact absurd h59 hc1
        · cases h

private theorem chunkExt_head_not_hex {fuel : Nat} {b : Byte} {rest : Bytes}
    (h : chunkExt fuel (b :: rest) = true) : isHexDigit b = false := by
  cases fuel with
  | zero => simp [chunkExt] at h
  | succ fuel =>
    by_cases hows : isOWS b = true
    · exact isOWS_not_hexDigit hows
    · have hows' : isOWS b = false := by cases h' : isOWS b <;> simp_all
      simp only [chunkExt, List.dropWhile_cons, hows'] at h
      split at h
      · rename_i r heq
        injection heq with hb
        subst hb
        exact semi_not_hexDigit
      · cases h

/-! ## Single-line framing (`takeLine false false`) -/

/-- Completeness of strict `takeLine`. -/
theorem takeLine_complete (l : Bytes) (hl : ∀ b ∈ l, isLineByte b = true) (rest : Bytes) :
    takeLine false false (l ++ 13 :: 10 :: rest) = .line l rest false := by
  induction l with
  | nil => simp [takeLine]
  | cons b l ih =>
    have ⟨h13, h10⟩ := lineByte_ne (hl b (by simp))
    have hrec := ih (fun x hx => hl x (by simp [hx]))
    cases l with
    | nil =>
      simp only [List.cons_append, List.nil_append] at hrec ⊢
      simp [takeLine, h13, h10]
    | cons c l' =>
      simp only [List.cons_append] at hrec ⊢
      simp [takeLine, h13, h10, hrec]

/-- Soundness of strict `takeLine`. -/
theorem takeLine_sound_aux (n : Nat) : ∀ (bs : Bytes), bs.length ≤ n →
    ∀ (l rest : Bytes) (bare : Bool),
      takeLine false false bs = .line l rest bare →
      bare = false ∧ bs = l ++ 13 :: 10 :: rest ∧ ∀ b ∈ l, isLineByte b = true := by
  induction n with
  | zero =>
    intro bs hbs l rest bare h
    have : bs = [] := List.eq_nil_of_length_eq_zero (Nat.le_zero.mp hbs)
    subst this
    simp [takeLine] at h
  | succ n ih =>
    intro bs hbs l rest bare h
    match bs, hbs with
    | [], _ => simp [takeLine] at h
    | [b], _ =>
      by_cases h10 : b = 10 <;> simp [takeLine, h10] at h
    | b :: c :: tl, hbs =>
      have hlen : (c :: tl).length ≤ n := by simp at hbs ⊢; omega
      by_cases h13 : b = 13
      · subst h13
        by_cases hc : c = 10
        · subst hc
          simp [takeLine] at h
          obtain ⟨rfl, rfl, rfl⟩ := h
          exact ⟨rfl, rfl, by simp⟩
        · simp [takeLine, hc] at h
      · by_cases h10 : b = 10
        · subst h10; simp [takeLine] at h
        · simp only [takeLine, h13, h10, ite_false] at h
          cases ht : takeLine false false (c :: tl) with
          | incomplete => simp [ht] at h
          | malformed => simp [ht] at h
          | line l' r' b' =>
            simp [ht] at h
            obtain ⟨rfl, rfl, rfl⟩ := h
            obtain ⟨rfl, heq, hok⟩ := ih (c :: tl) hlen l' r' b' ht
            refine ⟨rfl, by simp [heq], ?_⟩
            intro x hx
            simp at hx
            rcases hx with rfl | hx
            · exact ne_lineByte h13 h10
            · exact hok x hx

/-- Soundness of strict `takeLine`. -/
theorem takeLine_sound {bs l rest : Bytes} {bare : Bool}
    (h : takeLine false false bs = .line l rest bare) :
    bare = false ∧ bs = l ++ 13 :: 10 :: rest ∧ ∀ b ∈ l, isLineByte b = true :=
  takeLine_sound_aux bs.length bs (Nat.le_refl _) l rest bare h

/-- A recognized line stays recognized with the same line content when more
input arrives. -/
theorem takeLine_line_stable {bs l rest : Bytes} {bare : Bool}
    (h : takeLine false false bs = .line l rest bare) (ext : Bytes) :
    takeLine false false (bs ++ ext) = .line l (rest ++ ext) bare := by
  obtain ⟨rfl, rfl, hok⟩ := takeLine_sound h
  simpa [List.append_assoc] using takeLine_complete l hok (rest ++ ext)

/-- A malformed line stays malformed when more input arrives. -/
theorem takeLine_malformed_stable_aux (n : Nat) : ∀ (bs : Bytes), bs.length ≤ n →
    ∀ (ext : Bytes), takeLine false false bs = .malformed →
      takeLine false false (bs ++ ext) = .malformed := by
  induction n with
  | zero =>
    intro bs hbs ext h
    have : bs = [] := List.eq_nil_of_length_eq_zero (Nat.le_zero.mp hbs)
    subst this
    simp [takeLine] at h
  | succ n ih =>
    intro bs hbs ext h
    match bs, hbs with
    | [], _ => simp [takeLine] at h
    | [b], _ =>
      by_cases h10 : b = 10
      · subst h10
        cases ext with
        | nil => simp [takeLine]
        | cons c ext' => simp [takeLine]
      · simp [takeLine, h10] at h
    | b :: c :: tl, hbs =>
      have hlen : (c :: tl).length ≤ n := by simp at hbs ⊢; omega
      by_cases h13 : b = 13
      · subst h13
        by_cases hc : c = 10
        · subst hc; simp [takeLine] at h
        · simp [takeLine, hc]
      · by_cases h10 : b = 10
        · subst h10; simp [takeLine]
        · simp only [takeLine, h13, h10, ite_false, List.cons_append] at h ⊢
          cases ht : takeLine false false (c :: tl) with
          | incomplete => simp [ht] at h
          | line _ _ _ => simp [ht] at h
          | malformed =>
            have hrec := ih (c :: tl) hlen ext ht
            simp only [List.cons_append] at hrec
            simp [hrec]

/-- A malformed line stays malformed when more input arrives. -/
theorem takeLine_malformed_stable {bs : Bytes} (h : takeLine false false bs = .malformed)
    (ext : Bytes) : takeLine false false (bs ++ ext) = .malformed :=
  takeLine_malformed_stable_aux bs.length bs (Nat.le_refl _) ext h

/-! ## Chunk-size line -/

/-- Value of a sequence of hexadecimal digits. -/
def hexNat (digits : Bytes) : Nat :=
  digits.foldl (fun n b => n * 16 + (hexValue b).getD 0) 0

/-- Declarative specification of a `chunk-size [ chunk-ext ]` line
(RFC 9112 §7.1): one or more `HEXDIG` octets whose value is `size`, followed
by a valid `chunk-ext` of length `extLen`. -/
def ChunkSizeLine (size extLen : Nat) (line : Bytes) : Prop :=
  ∃ digits ext : Bytes,
    digits ≠ [] ∧
    (∀ b ∈ digits, isHexDigit b = true) ∧
    hexNat digits = size ∧
    chunkExt (ext.length + 1) ext = true ∧
    ext.length = extLen ∧
    line = digits ++ ext

/-- Completeness of `chunkSizeLine`. -/
theorem chunkSizeLine_complete {size extLen : Nat} {line : Bytes}
    (h : ChunkSizeLine size extLen line) :
    chunkSizeLine line = some (size, extLen) := by
  obtain ⟨digits, ext, hne, hdig, hval, hext, helen, rfl⟩ := h
  have htw : (digits ++ ext).takeWhile isHexDigit = digits := by
    cases ext with
    | nil => simpa using takeWhile_all hdig
    | cons b ext' =>
      exact takeWhile_append_stop hdig (chunkExt_head_not_hex hext)
  have hdw : (digits ++ ext).dropWhile isHexDigit = ext := by
    cases ext with
    | nil => simpa using dropWhile_all hdig
    | cons b ext' =>
      exact dropWhile_append_stop hdig (chunkExt_head_not_hex hext)
  simp only [chunkSizeLine, htw, hdw, hne, ite_false, hext, ite_true]
  rw [← hval, ← helen]
  rfl

/-- Soundness of `chunkSizeLine`. -/
theorem chunkSizeLine_sound {line : Bytes} {size extLen : Nat}
    (h : chunkSizeLine line = some (size, extLen)) :
    ChunkSizeLine size extLen line := by
  simp only [chunkSizeLine] at h
  split at h
  · cases h
  · rename_i hne
    split at h
    · rename_i hext
      simp only [Option.some.injEq, Prod.mk.injEq] at h
      obtain ⟨rfl, rfl⟩ := h
      exact ⟨line.takeWhile isHexDigit, line.dropWhile isHexDigit, hne,
        fun _ hb => mem_takeWhile hb, rfl, hext, rfl,
        (take_append_drop_while line).symm⟩
    · cases h

/-- Every valid chunk-size line can be framed on a strict CRLF line. -/
theorem ChunkSizeLine.lineOK {size extLen : Nat} {line : Bytes}
    (h : ChunkSizeLine size extLen line) : LineOK line := by
  obtain ⟨digits, ext, hne, hdig, _, hext, _, rfl⟩ := h
  refine ⟨by intro heq; simp [hne] at heq, ?_⟩
  intro b hb
  simp only [List.mem_append] at hb
  rcases hb with hb | hb
  · exact isHexDigit_lineByte (hdig b hb)
  · exact chunkExt_lineByte hext b hb

/-! ## Trailer section (`trailerSection false false false`) -/

private theorem trailerSection_step (fuel : Nat) (acc : List Field) (bs : Bytes) :
    trailerSection false false false (fuel + 1) acc bs =
      match takeLine false false bs with
      | .incomplete => some none
      | .malformed => none
      | .line [] rest _ => some (some (acc.reverse, rest))
      | .line l rest _ =>
        match parseFieldLine l with
        | some f => trailerSection false false false fuel (f :: acc) rest
        | none => none := by
  simp only [trailerSection]
  cases takeLine false false bs with
  | incomplete => rfl
  | malformed => rfl
  | line l rest bare =>
    cases l with
    | nil => rfl
    | cons b l' =>
      cases acc with
      | nil => rfl
      | cons f more => simp only [List.head?_cons, Bool.false_eq_true, false_and, ite_false]; rfl

private theorem length_le_wire (ls : List Bytes) : ls.length ≤ (wire ls).length := by
  induction ls with
  | nil => simp [wire]
  | cons l ls ih => simp [wire]; omega

/-- Completeness of `trailerSection` in strict mode. -/
theorem trailerSection_complete {trailers : List Field} {fls : List Bytes}
    (h : FieldLines trailers fls) :
    ∀ (fuel : Nat) (acc : List Field) (rest : Bytes), fls.length < fuel →
      trailerSection false false false fuel acc (wire fls ++ rest) =
        some (some (acc.reverse ++ trailers, rest)) := by
  induction fls generalizing trailers with
  | nil =>
    cases trailers with
    | nil =>
      intro fuel acc rest hfuel
      cases fuel with
      | zero => omega
      | succ fuel =>
        rw [trailerSection_step]
        have ht : takeLine false false (wire [] ++ rest) = .line [] rest false := by
          simpa [wire] using takeLine_complete [] (by simp) rest
        simp [ht]
    | cons _ _ => simp [FieldLines] at h
  | cons l ls ih =>
    cases trailers with
    | nil => simp [FieldLines] at h
    | cons f fs =>
      obtain ⟨⟨hf, hl⟩, hrest⟩ := h
      intro fuel acc rest hfuel
      cases fuel with
      | zero => omega
      | succ fuel =>
        rw [trailerSection_step]
        have hok := FieldLine.lineOK hf hl
        have ht : takeLine false false (wire (l :: ls) ++ rest) =
            .line l (wire ls ++ rest) false := by
          simpa [wire, List.append_assoc] using takeLine_complete l hok.2 (wire ls ++ rest)
        simp only [ht]
        cases l with
        | nil => exact absurd rfl hok.1
        | cons b l' =>
          simp only [parseFieldLine_complete hf hl]
          have hrec := ih hrest fuel (f :: acc) rest (by simp at hfuel; omega)
          simpa [List.reverse_cons, List.append_assoc] using hrec

/-- Soundness of `trailerSection` in strict mode. -/
theorem trailerSection_sound : ∀ (fuel : Nat) (acc : List Field) (bs : Bytes)
    (trailers : List Field) (after : Bytes),
    trailerSection false false false fuel acc bs = some (some (trailers, after)) →
    ∃ fs fls, trailers = acc.reverse ++ fs ∧ FieldLines fs fls ∧ bs = wire fls ++ after
  | 0, _, _, _, _, h => by simp [trailerSection] at h
  | fuel + 1, acc, bs, trailers, after, h => by
    rw [trailerSection_step] at h
    cases ht : takeLine false false bs with
    | incomplete => simp [ht] at h
    | malformed => simp [ht] at h
    | line l rest bare =>
      rw [ht] at h
      obtain ⟨rfl, rfl, _⟩ := takeLine_sound ht
      cases l with
      | nil =>
        simp only [Option.some.injEq, Prod.mk.injEq] at h
        obtain ⟨rfl, rfl⟩ := h
        exact ⟨[], [], by simp, trivial, by simp [wire]⟩
      | cons b l' =>
        simp only at h
        cases hp : parseFieldLine (b :: l') with
        | none => simp [hp] at h
        | some f =>
          rw [hp] at h
          obtain ⟨fs, fls, htr, hfls, hrest⟩ := trailerSection_sound fuel (f :: acc) rest trailers after h
          refine ⟨f :: fs, (b :: l') :: fls, ?_, ⟨parseFieldLine_some hp, hfls⟩, ?_⟩
          · simpa [List.reverse_cons, List.append_assoc] using htr
          · simp [wire, hrest]

/-- Stability of `trailerSection` failure (`none`) in strict mode. -/
theorem trailerSection_none_stable_aux (n : Nat) : ∀ (bs : Bytes), bs.length ≤ n →
    ∀ (fuel fuel' : Nat) (acc : List Field) (ext : Bytes),
      bs.length < fuel → (bs ++ ext).length < fuel' →
      trailerSection false false false fuel acc bs = none →
      trailerSection false false false fuel' acc (bs ++ ext) = none := by
  induction n with
  | zero =>
    intro bs hbs fuel fuel' acc ext hfuel hfuel' h
    have : bs = [] := List.eq_nil_of_length_eq_zero (Nat.le_zero.mp hbs)
    subst this
    cases fuel with
    | zero => omega
    | succ fuel =>
      rw [trailerSection_step] at h
      simp [takeLine] at h
  | succ n ih =>
    intro bs hbs fuel fuel' acc ext hfuel hfuel' h
    cases fuel with
    | zero => omega
    | succ fuel =>
      cases fuel' with
      | zero => omega
      | succ fuel' =>
        rw [trailerSection_step] at h ⊢
        cases ht : takeLine false false bs with
        | incomplete => simp [ht] at h
        | malformed =>
          rw [takeLine_malformed_stable ht ext]
        | line l rest bare =>
          rw [ht] at h
          rw [takeLine_line_stable ht ext]
          obtain ⟨rfl, hbs_eq, _⟩ := takeLine_sound ht
          cases l with
          | nil => simp at h
          | cons b l' =>
            simp only at h ⊢
            cases hp : parseFieldLine (b :: l') with
            | none => rfl
            | some f =>
              rw [hp] at h
              have hrest_lt : rest.length < bs.length := by
                rw [hbs_eq]; simp; omega
              have hrest_ext_lt : (rest ++ ext).length < (bs ++ ext).length := by
                simp; omega
              exact ih rest (by omega) fuel fuel' (f :: acc) ext
                (by omega) (by omega) h

/-! ## Declarative specification of RFC 9112 §7.1 `chunked-body` -/

/-- `ChunkedEncodes content trailers extLen bs`: the octet string `bs` is a
strict CRLF wire form of an RFC 9112 §7.1 `chunked-body` whose decoded payload
is `content`, whose trailer fields are `trailers`, and whose chunk extensions
total `extLen` octets. -/
inductive ChunkedEncodes : Bytes → List Field → Nat → Bytes → Prop where
  /-- `last-chunk trailer-section CRLF`: a zero-size chunk line, `CRLF`, zero
  or more trailer field lines each terminated by `CRLF`, and the terminating
  `CRLF`. -/
  | last (sizeLine : Bytes) (e : Nat) (trailers : List Field) (fls : List Bytes) :
      ChunkSizeLine 0 e sizeLine →
      FieldLines trailers fls →
      ChunkedEncodes [] trailers e (sizeLine ++ 13 :: 10 :: wire fls)
  /-- `chunk`: a non-zero chunk-size line, `CRLF`, `data` of that exact length,
  `CRLF`, followed by the rest of the chunked body. -/
  | chunk (sizeLine data : Bytes) (e : Nat)
      (content : Bytes) (trailers : List Field) (extLen : Nat) (rest : Bytes) :
      data.length > 0 →
      ChunkSizeLine data.length e sizeLine →
      ChunkedEncodes content trailers extLen rest →
      ChunkedEncodes (data ++ content) trailers (e + extLen)
        (sizeLine ++ 13 :: 10 :: (data ++ 13 :: 10 :: rest))

/-! ## Completeness -/

private theorem decodeChunks_complete {content : Bytes} {trailers : List Field} {extLen : Nat}
    {pre : Bytes} (enc : ChunkedEncodes content trailers extLen pre) :
    ∀ (total fuel : Nat) (acc : Bytes) (extAcc : Nat) (rest : Bytes),
      pre.length < fuel →
      decodeChunks false false false total fuel acc extAcc (pre ++ rest) =
        .done (acc ++ content) trailers (extAcc + extLen) (total - rest.length) := by
  induction enc with
  | last sizeLine e trailers fls hsz hfls =>
    intro total fuel acc extAcc rest hfuel
    cases fuel with
    | zero => omega
    | succ fuel =>
      simp only [decodeChunks]
      have ht : takeLine false false ((sizeLine ++ 13 :: 10 :: wire fls) ++ rest) =
          .line sizeLine (wire fls ++ rest) false := by
        simpa [List.append_assoc] using takeLine_complete sizeLine hsz.lineOK.2 (wire fls ++ rest)
      simp only [ht, chunkSizeLine_complete hsz]
      have hfls_lt : fls.length < (wire fls ++ rest).length + 1 := by
        have := length_le_wire fls
        simp; omega
      have htr := trailerSection_complete hfls ((wire fls ++ rest).length + 1) [] rest hfls_lt
      simp only [List.reverse_nil, List.nil_append] at htr
      simp only [htr, List.append_nil]
  | chunk sizeLine data e content trailers extLen rest' hpos hsz henc ih =>
    intro total fuel acc extAcc rest hfuel
    cases fuel with
    | zero => omega
    | succ fuel =>
      simp only [decodeChunks]
      have ht : takeLine false false
          ((sizeLine ++ 13 :: 10 :: (data ++ 13 :: 10 :: rest')) ++ rest) =
          .line sizeLine (data ++ 13 :: 10 :: (rest' ++ rest)) false := by
        simpa [List.append_assoc] using
          takeLine_complete sizeLine hsz.lineOK.2 (data ++ 13 :: 10 :: (rest' ++ rest))
      simp only [ht, chunkSizeLine_complete hsz]
      cases hdl : data.length with
      | zero => omega
      | succ m =>
        have hlen_ge : ¬ (data ++ 13 :: 10 :: (rest' ++ rest)).length < m + 1 + 2 := by
          simp [hdl]
        have hdrop : (data ++ 13 :: 10 :: (rest' ++ rest)).drop (m + 1) =
            13 :: 10 :: (rest' ++ rest) := by
          rw [← hdl]
          simp
        have htake : (data ++ 13 :: 10 :: (rest' ++ rest)).take (m + 1) = data := by
          rw [← hdl]
          simp
        have hdrop2 : (data ++ 13 :: 10 :: (rest' ++ rest)).drop (m + 1 + 2) =
            rest' ++ rest := by
          rw [← hdl, List.drop_append]
          have h1 : data.length + 2 - data.length = 2 := by omega
          have h2 : data.drop (data.length + 2) = [] := List.drop_eq_nil_of_le (by omega)
          simp [h1, h2]
        have hfuel' : rest'.length < fuel := by
          simp at hfuel; omega
        simp only [hlen_ge, ite_false, hdrop, List.take_succ_cons, List.take_zero, ite_true,
          htake, hdrop2]
        have hrec := ih total fuel (acc ++ data) (extAcc + e) rest hfuel'
        simpa [List.append_assoc, Nat.add_assoc] using hrec

/-- **Completeness of chunked body framing.** Every byte stream starting with a
valid `ChunkedEncodes` wire form followed by any trailing bytes `rest` is
decoded by `decodeChunked false` as `.done` with the exact content, trailers,
extension length, and wire length `pre.length`. -/
theorem decodeChunked_complete {content : Bytes} {trailers : List Field} {extLen : Nat}
    {pre : Bytes} (enc : ChunkedEncodes content trailers extLen pre) (rest : Bytes) :
    decodeChunked false (pre ++ rest) = .done content trailers extLen pre.length := by
  unfold decodeChunked
  have h := decodeChunks_complete enc (pre ++ rest).length ((pre ++ rest).length + 1) [] 0 rest
    (by simp; omega)
  simpa using h

/-! ## Soundness -/

private theorem list_decomp_crlf {xs : Bytes} {n : Nat}
    (hcrlf : (xs.drop n).take 2 = [13, 10]) :
    xs = xs.take n ++ 13 :: 10 :: xs.drop (n + 2) := by
  have h1 : xs = xs.take n ++ xs.drop n := (List.take_append_drop n xs).symm
  have h2 : xs.drop n = (xs.drop n).take 2 ++ (xs.drop n).drop 2 :=
    (List.take_append_drop 2 (xs.drop n)).symm
  rw [hcrlf, List.drop_drop] at h2
  exact h1.trans (by rw [h2]; rfl)

private theorem decodeChunks_sound : ∀ (fuel : Nat) (total : Nat) (acc : Bytes)
    (extAcc : Nat) (bs content : Bytes) (trailers : List Field) (extLen wire : Nat),
    decodeChunks false false false total fuel acc extAcc bs =
      .done content trailers extLen wire →
    ∃ c' e' pre rest,
      content = acc ++ c' ∧
      extLen = extAcc + e' ∧
      bs = pre ++ rest ∧
      wire = total - rest.length ∧
      ChunkedEncodes c' trailers e' pre
  | 0, _, _, _, _, _, _, _, _, h => by simp [decodeChunks] at h
  | fuel + 1, total, acc, extAcc, bs, content, trailers, extLen, wire, h => by
    simp only [decodeChunks] at h
    cases ht : takeLine false false bs with
    | incomplete =>
      simp only [ht] at h
      split at h <;> cases h
    | malformed => simp [ht] at h
    | line line rest bare =>
      simp only [ht] at h
      obtain ⟨rfl, hbs_eq, _⟩ := takeLine_sound ht
      cases hsz : chunkSizeLine line with
      | none => simp [hsz] at h
      | some p =>
        obtain ⟨n, e⟩ := p
        simp only [hsz] at h
        have hsz' := chunkSizeLine_sound hsz
        cases n with
        | zero =>
          cases htr : trailerSection false false false (rest.length + 1) [] rest with
          | none => simp [htr] at h
          | some opt =>
            cases opt with
            | none => simp [htr] at h
            | some pair =>
              obtain ⟨tr, after⟩ := pair
              simp only [htr] at h
              obtain ⟨rfl, rfl, rfl, rfl⟩ := h
              obtain ⟨fs, fls, hfs, hfls, hrest⟩ :=
                trailerSection_sound (rest.length + 1) [] rest trailers after htr
              simp only [List.reverse_nil, List.nil_append] at hfs
              subst hfs
              refine ⟨[], e, line ++ 13 :: 10 :: RackProof.HTTP.wire fls, after,
                by simp, rfl, by rw [hbs_eq, hrest]; simp [List.append_assoc], rfl,
                ChunkedEncodes.last line e trailers fls hsz' hfls⟩
        | succ m =>
          by_cases hlt : rest.length < m + 1 + 2
          · simp only [hlt, ite_true] at h
            split at h
            · cases h
            · split at h <;> cases h
          · simp only [hlt, ite_false] at h
            by_cases hcrlf : (rest.drop (m + 1)).take 2 = [13, 10]
            · simp only [hcrlf, ite_true] at h
              obtain ⟨c', e', pre', after, hcont, hext, hrem, hwire, henc⟩ :=
                decodeChunks_sound fuel total (acc ++ rest.take (m + 1)) (extAcc + e)
                  (rest.drop (m + 1 + 2)) content trailers extLen wire h
              have hdata_len : (rest.take (m + 1)).length = m + 1 := by
                simp; omega
              have hrest_eq : rest = rest.take (m + 1) ++ 13 :: 10 :: (pre' ++ after) := by
                rw [← hrem]
                exact list_decomp_crlf hcrlf
              refine ⟨rest.take (m + 1) ++ c', e + e',
                line ++ 13 :: 10 :: (rest.take (m + 1) ++ 13 :: 10 :: pre'), after,
                ?_, ?_, ?_, hwire, ?_⟩
              · simpa [List.append_assoc] using hcont
              · omega
              · calc bs = line ++ 13 :: 10 :: rest := hbs_eq
                  _ = line ++ 13 :: 10 :: (rest.take (m + 1) ++ 13 :: 10 :: (pre' ++ after)) :=
                        congrArg (fun x => line ++ 13 :: 10 :: x) hrest_eq
                  _ = (line ++ 13 :: 10 :: (rest.take (m + 1) ++ 13 :: 10 :: pre')) ++ after := by
                        simp only [List.append_assoc, List.cons_append]
              · exact ChunkedEncodes.chunk line (rest.take (m + 1)) e c' trailers e' pre'
                  (by omega) (by rw [hdata_len]; exact hsz') henc
            · simp only [hcrlf, ite_false] at h
              cases h

/-- **Soundness of chunked body framing.** If `decodeChunked false bs` returns
`.done content trailers extLen wire`, then `bs` starts with a `ChunkedEncodes`
wire form of `(content, trailers, extLen)` of length `wire`. -/
theorem decodeChunked_sound {bs content : Bytes} {trailers : List Field} {extLen wire : Nat}
    (h : decodeChunked false bs = .done content trailers extLen wire) :
    ∃ pre rest, bs = pre ++ rest ∧ wire = pre.length ∧
      ChunkedEncodes content trailers extLen pre := by
  unfold decodeChunked at h
  obtain ⟨c', e', pre, rest, hcont, hext, hbs, hwire, henc⟩ :=
    decodeChunks_sound (bs.length + 1) bs.length [] 0 bs content trailers extLen wire h
  simp only [List.nil_append, Nat.zero_add] at hcont hext
  subst hcont hext
  refine ⟨pre, rest, hbs, ?_, henc⟩
  rw [hwire, hbs]
  simp

/-- The reported wire length of a decoded chunked body never exceeds the input
length. -/
theorem decodeChunked_within_input {bs content : Bytes} {trailers : List Field}
    {extLen wire : Nat}
    (h : decodeChunked false bs = .done content trailers extLen wire) :
    wire ≤ bs.length := by
  obtain ⟨pre, rest, rfl, rfl, _⟩ := decodeChunked_sound h
  simp

/-! ## Uniqueness -/

/-- **Uniqueness of chunked body framing and boundary.** If two valid
`ChunkedEncodes` wire forms are both prefixes of the same byte stream, they
decode to the same content, trailers, and extension length, and have the exact
same wire boundary. -/
theorem chunkedEncodes_unique {c₁ c₂ : Bytes} {t₁ t₂ : List Field} {e₁ e₂ : Nat}
    {p₁ p₂ r₁ r₂ : Bytes}
    (h₁ : ChunkedEncodes c₁ t₁ e₁ p₁) (h₂ : ChunkedEncodes c₂ t₂ e₂ p₂)
    (eq : p₁ ++ r₁ = p₂ ++ r₂) :
    c₁ = c₂ ∧ t₁ = t₂ ∧ e₁ = e₂ ∧ p₁ = p₂ ∧ r₁ = r₂ := by
  have a := decodeChunked_complete h₁ r₁
  have b := decodeChunked_complete h₂ r₂
  rw [eq, b] at a
  injection a with hc ht he hlen
  have hp : p₁ = p₂ := by
    have := congrArg (List.take p₁.length) eq
    simpa [hlen] using this
  subst hp
  exact ⟨hc.symm, ht.symm, he.symm, rfl, List.append_cancel_left eq⟩

/-! ## Stability -/

/-- **Stability of `.done`.** Once `decodeChunked false bs` returns `.done`,
appending any additional bytes produces the exact same `.done` result. -/
theorem decodeChunked_done_stable {bs content : Bytes} {trailers : List Field}
    {extLen wire : Nat}
    (h : decodeChunked false bs = .done content trailers extLen wire) (ext : Bytes) :
    decodeChunked false (bs ++ ext) = .done content trailers extLen wire := by
  obtain ⟨pre, rest, rfl, rfl, enc⟩ := decodeChunked_sound h
  rw [List.append_assoc]
  exact decodeChunked_complete enc (rest ++ ext)

private theorem decodeChunks_malformed_stable_aux (n : Nat) : ∀ (bs : Bytes), bs.length ≤ n →
    ∀ (total total' fuel fuel' : Nat) (acc : Bytes) (extAcc : Nat) (ext : Bytes) (detail : String),
      bs.length < fuel → (bs ++ ext).length < fuel' →
      decodeChunks false false false total fuel acc extAcc bs = .malformed detail →
      ∃ detail', decodeChunks false false false total' fuel' acc extAcc (bs ++ ext) = .malformed detail' := by
  induction n with
  | zero =>
    intro bs hbs total total' fuel fuel' acc extAcc ext detail hfuel hfuel' h
    have : bs = [] := List.eq_nil_of_length_eq_zero (Nat.le_zero.mp hbs)
    subst this
    cases fuel with
    | zero => omega
    | succ fuel => simp [decodeChunks, takeLine] at h
  | succ n ih =>
    intro bs hbs total total' fuel fuel' acc extAcc ext detail hfuel hfuel' h
    cases fuel with
    | zero => omega
    | succ fuel =>
      cases fuel' with
      | zero => omega
      | succ fuel' =>
        simp only [decodeChunks] at h ⊢
        cases ht : takeLine false false bs with
        | incomplete =>
          simp only [ht] at h
          split at h
          · rename_i hhead
            cases bs with
            | nil => simp at hhead
            | cons b tl =>
              have hb_not_hex : isHexDigit b = false := by
                simpa using hhead
              cases ht2 : takeLine false false ((b :: tl) ++ ext) with
              | incomplete =>
                simp only [List.cons_append, List.head?_cons, Option.map_some, hb_not_hex,
                  ite_true]
                exact ⟨_, rfl⟩
              | malformed =>
                exact ⟨_, rfl⟩
              | line line rest bare =>
                obtain ⟨rfl, heq, _⟩ := takeLine_sound ht2
                have hnone : chunkSizeLine line = none := by
                  cases line with
                  | nil => simp [chunkSizeLine]
                  | cons b' l' =>
                    simp only [List.cons_append] at heq
                    injection heq with hb'
                    subst hb'
                    simp [chunkSizeLine, hb_not_hex]
                simp only [hnone]
                exact ⟨_, rfl⟩
          · cases h
        | malformed =>
          simp only [takeLine_malformed_stable ht ext]
          exact ⟨_, rfl⟩
        | line line rest bare =>
          simp only [ht] at h
          simp only [takeLine_line_stable ht ext]
          obtain ⟨rfl, hbs_eq, _⟩ := takeLine_sound ht
          cases hsz : chunkSizeLine line with
          | none =>
            exact ⟨_, rfl⟩
          | some p =>
            obtain ⟨m, e⟩ := p
            simp only [hsz] at h ⊢
            cases m with
            | zero =>
              cases htr : trailerSection false false false (rest.length + 1) [] rest with
              | none =>
                have htr' := trailerSection_none_stable_aux rest.length rest (Nat.le_refl _)
                  (rest.length + 1) ((rest ++ ext).length + 1) [] ext
                  (by omega) (by omega) htr
                simp only [htr']
                exact ⟨_, rfl⟩
              | some opt =>
                cases opt <;> simp [htr] at h
            | succ k =>
              by_cases hlt : rest.length < k + 1 + 2
              · simp only [hlt, ite_true] at h
                by_cases hle : rest.length ≤ k + 1
                · simp [hle] at h
                · simp only [hle, ite_false] at h
                  have hlen_eq : rest.length = k + 1 + 1 := by omega
                  by_cases hcr : rest.drop (k + 1) = [13]
                  · simp [hcr] at h
                  · have hdrop_len : (rest.drop (k + 1)).length = 1 := by simp [hlen_eq]
                    cases hdrop : rest.drop (k + 1) with
                    | nil => simp [hdrop] at hdrop_len
                    | cons b rest_d =>
                      cases rest_d with
                      | cons _ _ => simp [hdrop] at hdrop_len
                      | nil =>
                        have hb13 : b ≠ 13 := by intro hb; subst hb; exact hcr hdrop
                        cases ext with
                        | nil =>
                          simp only [List.append_nil, hlt, ite_true, hle, ite_false, hdrop]
                          have : [b] ≠ [13] := by intro heq; injection heq with hb; exact hb13 hb
                          simp [this]
                        | cons c ext' =>
                          have hge : ¬ (rest ++ c :: ext').length < k + 1 + 2 := by
                            simp; omega
                          have htake2 : ((rest ++ c :: ext').drop (k + 1)).take 2 = [b, c] := by
                            rw [List.drop_append_of_le_length (by omega), hdrop]
                            rfl
                          have hne_crlf : [b, c] ≠ [13, 10] := by
                            intro heq; injection heq with hb; exact hb13 hb
                          simp only [hge, ite_false, htake2, hne_crlf]
                          exact ⟨_, rfl⟩
              · simp only [hlt, ite_false] at h
                have hge_ext : ¬ (rest ++ ext).length < k + 1 + 2 := by simp; omega
                have htake2_ext : ((rest ++ ext).drop (k + 1)).take 2 =
                    (rest.drop (k + 1)).take 2 := by
                  rw [List.drop_append_of_le_length (by omega)]
                  rw [List.take_append_of_le_length (by simp; omega)]
                by_cases hcrlf : (rest.drop (k + 1)).take 2 = [13, 10]
                · simp only [hcrlf, ite_true] at h
                  simp only [hge_ext, ite_false, htake2_ext, hcrlf, ite_true]
                  have hdrop_ext : (rest ++ ext).drop (k + 1 + 2) = rest.drop (k + 1 + 2) ++ ext :=
                    List.drop_append_of_le_length (by omega)
                  have htake_ext : (rest ++ ext).take (k + 1) = rest.take (k + 1) :=
                    List.take_append_of_le_length (by omega)
                  rw [hdrop_ext, htake_ext]
                  have hsub_lt : (rest.drop (k + 1 + 2)).length < bs.length := by
                    rw [hbs_eq]; simp; omega
                  have hsub_ext_lt : (rest.drop (k + 1 + 2) ++ ext).length < (bs ++ ext).length := by
                    rw [List.length_append, List.length_append]
                    omega
                  exact ih (rest.drop (k + 1 + 2)) (by omega) total total' fuel fuel'
                    (acc ++ rest.take (k + 1)) (extAcc + e) ext detail
                    (by omega) (by omega) h
                · simp only [hge_ext, ite_false, htake2_ext, hcrlf]
                  exact ⟨_, rfl⟩

/-- **Stability of `.malformed`.** Once `decodeChunked false bs` returns
`.malformed`, appending any additional bytes still produces `.malformed`. -/
theorem decodeChunked_malformed_stable {bs : Bytes} {detail : String}
    (h : decodeChunked false bs = .malformed detail) (ext : Bytes) :
    ∃ detail', decodeChunked false (bs ++ ext) = .malformed detail' := by
  unfold decodeChunked at h ⊢
  exact decodeChunks_malformed_stable_aux bs.length bs (Nat.le_refl _)
    bs.length (bs ++ ext).length (bs.length + 1) ((bs ++ ext).length + 1) [] 0 ext detail
    (by omega) (by omega) h

/-! ## Prefix incompleteness -/

/-- **Prefix incompleteness.** Every proper prefix of a valid chunked-body wire
form yields `.incomplete` under `decodeChunked false`: the decoder neither
completes nor rejects the body before the terminating empty line arrives. -/
theorem decodeChunked_prefix_incomplete {content : Bytes} {trailers : List Field}
    {extLen : Nat} {pre p ext : Bytes}
    (enc : ChunkedEncodes content trailers extLen pre)
    (hp : pre = p ++ ext) (hne : ext ≠ []) :
    ∃ huge, decodeChunked false p = .incomplete huge := by
  cases hdec : decodeChunked false p with
  | incomplete huge => exact ⟨huge, rfl⟩
  | done c t e w =>
    have hstab := decodeChunked_done_stable hdec ext
    have hcomp := decodeChunked_complete enc []
    simp only [List.append_nil] at hcomp
    rw [← hp, hcomp] at hstab
    injection hstab with _ _ _ hwire
    have hle := decodeChunked_within_input hdec
    have hlen : pre.length = p.length + ext.length := by rw [hp]; simp
    have hpos : ext.length ≠ 0 := fun h0 => hne (List.eq_nil_of_length_eq_zero h0)
    omega
  | malformed detail =>
    obtain ⟨detail', hstab⟩ := decodeChunked_malformed_stable hdec ext
    have hcomp := decodeChunked_complete enc []
    simp only [List.append_nil] at hcomp
    rw [← hp, hcomp] at hstab
    cases hstab

end RackProof.HTTP
