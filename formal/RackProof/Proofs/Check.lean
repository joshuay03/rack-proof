import RackProof.Rack.Check

/-!
# Properties of the verified conformance checker

Machine-checked properties of `RackProof.Rack.Check`:

* Response stream framing (`parseResponseAt`) never moves backwards or past
  the end of the buffer, and every complete response strictly advances the
  stream cursor.
* Single-segment pattern matching (`matchPattern [seg]`) is exact byte
  equality.
* Verdict-tree branch selection (`choosePath`) always returns an evaluated
  path when any supported path exists, and chooses a passing reading whenever
  any permitted, non-mismatched reading passes all mandatory branch rules.
* HTTP-only checking (`checkConnection .http`) never reports a Rack-only
  requirement.
-/

namespace RackProof.Rack

open RackProof RackProof.HTTP

/-! ## Response stream framing bounds and progress -/

private theorem findSublistFrom_ge (hay needle : Bytes) (start r : Nat)
    (h : findSublistFrom hay needle start = some r) : start ≤ r := by
  unfold findSublistFrom at h
  have haux : ∀ (idx : Nat) (xs : Bytes) (res : Nat),
      findSublistFrom.go needle idx xs = some res → idx ≤ res := by
    intro idx xs
    induction xs generalizing idx with
    | nil =>
      intro res hr
      simp only [findSublistFrom.go] at hr
      split at hr
      · cases hr; omega
      · cases hr
    | cons _ tl ih =>
      intro res hr
      simp only [findSublistFrom.go] at hr
      split at hr
      · cases hr; omega
      · have := ih (idx + 1) res hr; omega
  exact haux start (hay.drop start) r h

private theorem dechunkAt_go_bounds (raw : Bytes) :
    ∀ n p acc body nextPos err, raw.length - p = n →
      dechunkAt.go raw p acc = (body, some nextPos, err) →
      p ≤ nextPos ∧ nextPos ≤ raw.length := by
  intro n
  induction n using Nat.strongRecOn with
  | ind n ih =>
    intro p acc body nextPos err hn h
    rw [dechunkAt.go] at h
    cases hfind : findSublistFrom raw [13, 10] p with
    | none =>
      simp only [hfind] at h
      split at h <;> cases h
    | some lineEnd =>
      simp only [hfind] at h
      by_cases hbad : lineEnd < p ∨ lineEnd + 2 > raw.length
      · simp only [hbad, ↓reduceDIte] at h; cases h
      · simp only [hbad, ↓reduceDIte] at h
        cases hsz : parseChunkSizeLine ((raw.drop p).take (lineEnd - p)) with
        | none => simp only [hsz] at h; cases h
        | some size =>
          simp only [hsz] at h
          by_cases h0 : size = 0
          · simp only [h0, ↓reduceIte] at h
            cases htr : findSublistFrom raw [13, 10, 13, 10] lineEnd with
            | none =>
              simp only [htr] at h
              split at h <;> cases h
            | some trailerEnd =>
              simp only [htr] at h
              have hge := findSublistFrom_ge raw [13, 10, 13, 10] lineEnd trailerEnd htr
              split at h
              · split at h
                · cases h
                · cases h; omega
              · cases h; omega
          · simp only [h0, ↓reduceIte] at h
            by_cases hshort : raw.length ≤ lineEnd + 2 + size
            · simp only [hshort, ↓reduceIte] at h; cases h
            · simp only [hshort, ↓reduceIte] at h
              by_cases h1 : raw.length = lineEnd + 2 + size + 1
              · simp only [h1, ↓reduceIte] at h
                split at h <;> cases h
              · simp only [h1, ↓reduceIte] at h
                split at h
                · cases h
                · have ⟨hlo, hhi⟩ := ih (raw.length - (lineEnd + 2 + size + 2)) (by omega)
                    (lineEnd + 2 + size + 2) (acc ++ (raw.drop (lineEnd + 2)).take size)
                    body nextPos err rfl h
                  omega

private theorem frameResponse_bounds (raw : Bytes) (bodyStart : Nat) (ver : Bytes) (status : Nat)
    (headers : List (Bytes × Bytes)) (interim : List ParsedInterim)
    (hk : HeadKind) (closed : Bool) (hstart : bodyStart ≤ raw.length) :
    let (_, nextPos) := frameResponse raw bodyStart ver status headers interim hk closed
    bodyStart ≤ nextPos ∧ nextPos ≤ raw.length := by
  unfold frameResponse
  dsimp only
  split
  · omega
  · split
    · omega
    · split
      · split
        · omega
        · split
          · cases hdec : dechunkAt raw bodyStart with
            | mk body rest =>
              cases rest with
              | mk afterPos err =>
                dsimp only
                cases err with
                | some _ => dsimp only; omega
                | none =>
                  dsimp only
                  cases afterPos with
                  | none => dsimp only; omega
                  | some q =>
                    dsimp only
                    have ⟨hlo, hhi⟩ := dechunkAt_go_bounds raw (raw.length - bodyStart)
                      bodyStart [] body q none rfl hdec
                    omega
          · omega
      · split
        · split
          · split
            · split
              · split
                · omega
                · omega
              · omega
            · omega
          · omega
        · omega

private theorem parseResponseAt_go_bounds (raw : Bytes) (hk : HeadKind) (closed : Bool) :
    ∀ n p interim, raw.length - p = n → p ≤ raw.length →
      let (resp, nextPos) := parseResponseAt.go raw hk closed p interim
      p ≤ nextPos ∧ nextPos ≤ raw.length ∧ (resp.complete = true → p < nextPos) := by
  intro n
  induction n using Nat.strongRecOn with
  | ind n ih =>
    intro p interim hn hp
    rw [parseResponseAt.go]
    cases hfind : findSublistFrom raw [13, 10, 13, 10] p with
    | none =>
      simp only
      split
      · exact ⟨hp, Nat.le_refl _, by simp⟩
      · split
        · exact ⟨hp, Nat.le_refl _, by simp⟩
        · exact ⟨by omega, by omega, by simp⟩
    | some headEnd =>
      simp only
      by_cases hbad : headEnd < p ∨ headEnd + 4 > raw.length
      · simp only [hbad, ↓reduceDIte]
        exact ⟨hp, Nat.le_refl _, by simp⟩
      · simp only [hbad, ↓reduceDIte]
        split
        · exact ⟨hp, Nat.le_refl _, by simp⟩
        · split
          · exact ⟨hp, Nat.le_refl _, by simp⟩
          · rename_i statusLine fieldLines _
            cases parseRespStatusLine statusLine with
            | none => dsimp only; exact ⟨hp, Nat.le_refl _, by simp⟩
            | some vs =>
              cases vs with
              | mk ver status =>
                dsimp only
                split
                · exact ⟨hp, Nat.le_refl _, by simp⟩
                · rename_i headers _
                  split
                  · by_cases hend : headEnd + 4 ≥ raw.length
                    · simp only [hend, ↓reduceIte]
                      exact ⟨hp, Nat.le_refl _, by simp⟩
                    · simp only [hend, ↓reduceIte]
                      have hstart : headEnd + 4 ≤ raw.length := by omega
                      have hrec := ih (raw.length - (headEnd + 4)) (by omega)
                        (headEnd + 4) (interim ++ [{ version := ver, status := status, headers := headers }])
                        rfl hstart
                      cases hgo : parseResponseAt.go raw hk closed (headEnd + 4)
                          (interim ++ [{ version := ver, status := status, headers := headers }]) with
                      | mk resp nextPos =>
                        rw [hgo] at hrec
                        exact ⟨by omega, hrec.2.1, fun hc => by have := hrec.2.2 hc; omega⟩
                  · have hstart : headEnd + 4 ≤ raw.length := by omega
                    have hfb := frameResponse_bounds raw (headEnd + 4) ver status headers interim hk closed hstart
                    cases hfr : frameResponse raw (headEnd + 4) ver status headers interim hk closed with
                    | mk resp nextPos =>
                      rw [hfr] at hfb
                      exact ⟨by omega, hfb.2, fun _ => by omega⟩

/-- Response stream framing never moves backwards or past the end of the buffer. -/
theorem parseResponseAt_bounds (raw : Bytes) (pos : Nat) (hk : HeadKind) (closed : Bool)
    (resp : ParsedResponse) (nextPos : Nat)
    (h : parseResponseAt raw pos hk closed = some (resp, nextPos)) :
    pos ≤ nextPos ∧ nextPos ≤ raw.length := by
  unfold parseResponseAt at h
  split at h
  · simp at h
  · injection h with hpair
    have hgo := parseResponseAt_go_bounds raw hk closed (raw.length - pos) pos [] rfl (by omega)
    rw [hpair] at hgo
    exact ⟨hgo.1, hgo.2.1⟩

/-- Every complete response strictly advances the stream cursor, ruling out
zero-length complete-response stalls. -/
theorem parseResponseAt_complete_progress (raw : Bytes) (pos : Nat) (hk : HeadKind) (closed : Bool)
    (resp : ParsedResponse) (nextPos : Nat)
    (h : parseResponseAt raw pos hk closed = some (resp, nextPos))
    (hc : resp.complete = true) :
    pos < nextPos := by
  unfold parseResponseAt at h
  split at h
  · simp at h
  · injection h with hpair
    have hgo := parseResponseAt_go_bounds raw hk closed (raw.length - pos) pos [] rfl (by omega)
    rw [hpair] at hgo
    exact hgo.2.2 hc

/-! ## Pattern matching -/

/-- Matching a single-segment pattern is exact byte-sequence equality. -/
theorem matchPattern_single_iff (seg v : Bytes) :
    matchPattern [seg] v = true ↔ v = seg := by
  unfold matchPattern
  simp only [matchPattern.go, ite_true]
  constructor
  · intro h
    split at h
    · rename_i hpref
      have hdrop : (v.drop seg.length).isEmpty = true := h
      have hdropNil : v.drop seg.length = [] := by
        cases hd : v.drop seg.length with
        | nil => rfl
        | cons _ _ => simp [hd] at hdrop
      have hlen : v.length ≤ seg.length := List.drop_eq_nil_iff.mp hdropNil
      have ⟨t, ht⟩ := List.isPrefixOf_iff_prefix.mp hpref
      have htlen : t.length = 0 := by
        have := congrArg List.length ht
        simp at this
        omega
      have htNil : t = [] := List.eq_nil_of_length_eq_zero htlen
      subst htNil
      simpa using ht.symm
    · simp at h
  · intro h
    subst h
    have hpref : v.isPrefixOf v = true := List.isPrefixOf_iff_prefix.mpr (List.prefix_refl v)
    simp [hpref]

/-! ## Verdict-tree branch selection -/

private theorem minPathByScore_mem (mode : CheckMode) (best : CheckPath) (ps : List CheckPath) :
    minPathByScore mode best ps = best ∨ minPathByScore mode best ps ∈ ps := by
  induction ps generalizing best with
  | nil => exact Or.inl rfl
  | cons p rest ih =>
    simp only [minPathByScore]
    split
    · cases ih p with
      | inl h => exact Or.inr (by rw [h]; simp)
      | inr h => exact Or.inr (List.mem_cons_of_mem _ h)
    · cases ih best with
      | inl h => exact Or.inl h
      | inr h => exact Or.inr (List.mem_cons_of_mem _ h)

private theorem scoreLt_fst_le {a b : Nat × Nat × Nat × Nat} (h : scoreLt a b = true) :
    a.1 ≤ b.1 := by
  unfold scoreLt at h
  simp only [Bool.or_eq_true, Bool.and_eq_true, decide_eq_true_eq] at h
  rcases h with h1 | ⟨h1, _⟩ <;> omega

private theorem scoreLt_of_fst_lt {a b : Nat × Nat × Nat × Nat} (h : a.1 < b.1) :
    scoreLt a b = true := by
  unfold scoreLt
  simp [h]

private theorem minPathByScore_fst_le (mode : CheckMode) (best : CheckPath) (ps : List CheckPath) :
    (pathScore mode (minPathByScore mode best ps)).1 ≤ (pathScore mode best).1 ∧
    ∀ p ∈ ps, (pathScore mode (minPathByScore mode best ps)).1 ≤ (pathScore mode p).1 := by
  induction ps generalizing best with
  | nil => exact ⟨Nat.le_refl _, fun _ h => by simp at h⟩
  | cons p rest ih =>
    simp only [minPathByScore]
    split
    · rename_i hlt
      have ⟨hle, hall⟩ := ih p
      have hpl : (pathScore mode p).1 ≤ (pathScore mode best).1 := scoreLt_fst_le hlt
      refine ⟨Nat.le_trans hle hpl, fun q hq => ?_⟩
      cases List.mem_cons.mp hq with
      | inl heq => subst heq; exact hle
      | inr hmem => exact hall q hmem
    · rename_i hnlt
      have ⟨hle, hall⟩ := ih best
      have hbp : (pathScore mode best).1 ≤ (pathScore mode p).1 := by
        by_cases h : (pathScore mode best).1 ≤ (pathScore mode p).1
        · exact h
        · exact absurd (scoreLt_of_fst_lt (by omega)) hnlt
      refine ⟨hle, fun q hq => ?_⟩
      cases List.mem_cons.mp hq with
      | inl heq => subst heq; exact Nat.le_trans hle hbp
      | inr hmem => exact hall q hmem

/-- Whenever at least one evaluated path is supported, `choosePath` returns a
path from the evaluated list. -/
theorem choosePath_mem (mode : CheckMode) (paths : List CheckPath)
    (hsup : paths.any (!·.unsupported) = true) :
    choosePath mode paths ∈ paths := by
  unfold choosePath
  have hne : (paths.filter (!·.unsupported)) ≠ [] := by
    intro hemp
    have ⟨p, hp, hpnot⟩ := List.any_eq_true.mp hsup
    have : p ∈ paths.filter (!·.unsupported) := List.mem_filter.mpr ⟨hp, hpnot⟩
    rw [hemp] at this
    simp at this
  cases hfilt : paths.filter (!·.unsupported) with
  | nil => exact absurd hfilt hne
  | cons s ss =>
    have hs_sub : ∀ x ∈ s :: ss, x ∈ paths := fun x hx => by
      rw [← hfilt] at hx
      exact (List.mem_filter.mp hx).1
    cases htaken : (s :: ss).filter (!·.mismatch) with
    | nil =>
      dsimp only
      simp only [htaken, List.isEmpty_nil, ↓reduceIte]
      cases minPathByScore_mem mode s ss with
      | inl h => rw [h]; exact hs_sub s (by simp)
      | inr h => exact hs_sub _ (List.mem_cons_of_mem _ h)
    | cons t ts =>
      dsimp only
      simp only [htaken, List.isEmpty_cons, Bool.false_eq_true, ↓reduceIte]
      have ht_sub : ∀ x ∈ t :: ts, x ∈ paths := fun x hx => by
        rw [← htaken] at hx
        exact hs_sub x (List.mem_filter.mp hx).1
      cases minPathByScore_mem mode t ts with
      | inl h => rw [h]; exact ht_sub t (by simp)
      | inr h => exact ht_sub _ (List.mem_cons_of_mem _ h)

/-- Existential soundness of branch selection: if any supported, non-mismatched
reading passes all mandatory branch rules, `choosePath` picks a supported
reading that also passes all mandatory branch rules. -/
theorem choosePath_sound_pass (mode : CheckMode) (paths : List CheckPath)
    (hpass : ∃ p ∈ paths, p.unsupported = false ∧ p.mismatch = false ∧ (pathScore mode p).1 = 0) :
    (choosePath mode paths).unsupported = false ∧ (pathScore mode (choosePath mode paths)).1 = 0 := by
  obtain ⟨p, hp_mem, hp_sup, hp_mis, hp_zero⟩ := hpass
  unfold choosePath
  have hp_in_sup : p ∈ paths.filter (!·.unsupported) :=
    List.mem_filter.mpr ⟨hp_mem, by simp [hp_sup]⟩
  cases hfilt : paths.filter (!·.unsupported) with
  | nil => rw [hfilt] at hp_in_sup; simp at hp_in_sup
  | cons s ss =>
    rw [hfilt] at hp_in_sup
    have hp_in_taken : p ∈ (s :: ss).filter (!·.mismatch) :=
      List.mem_filter.mpr ⟨hp_in_sup, by simp [hp_mis]⟩
    cases htaken : (s :: ss).filter (!·.mismatch) with
    | nil => rw [htaken] at hp_in_taken; simp at hp_in_taken
    | cons t ts =>
      rw [htaken] at hp_in_taken
      dsimp only
      simp only [htaken, List.isEmpty_cons, Bool.false_eq_true, ↓reduceIte]
      have hmem_res : minPathByScore mode t ts ∈ t :: ts := by
        cases minPathByScore_mem mode t ts with
        | inl h => rw [h]; simp
        | inr h => exact List.mem_cons_of_mem _ h
      have hres_sup : (minPathByScore mode t ts).unsupported = false := by
        rw [← htaken] at hmem_res
        have h1 := (List.mem_filter.mp hmem_res).1
        rw [← hfilt] at h1
        have h2 := (List.mem_filter.mp h1).2
        simpa using h2
      have ⟨hle_t, hle_ts⟩ := minPathByScore_fst_le mode t ts
      have hle_p : (pathScore mode (minPathByScore mode t ts)).1 ≤ (pathScore mode p).1 := by
        cases List.mem_cons.mp hp_in_taken with
        | inl heq => subst heq; exact hle_t
        | inr hmem => exact hle_ts p hmem
      exact ⟨hres_sup, by omega⟩

/-! ## HTTP-only mode isolation -/

/-- Checking in `.http` mode never reports any Rack-category requirement. -/
theorem checkConnection_http_no_rack (input : Bytes) (specs : List ResponseSpec)
    (tx : Transcript) (f : Finding)
    (hf : f ∈ (checkConnection .http input specs tx).findings) :
    f.requirement.category ≠ .rack := by
  unfold checkConnection checkVerdict at hf
  simp only [↓reduceIte, List.mem_filter, Bool.not_eq_true'] at hf
  have hnot := hf.2
  unfold isRackOnly at hnot
  intro hcat
  simp [hcat] at hnot

end RackProof.Rack
