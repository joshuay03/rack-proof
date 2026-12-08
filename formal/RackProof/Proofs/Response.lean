import RackProof.Rack.Response
import RackProof.Proofs.Grammar
import RackProof.Proofs.Head
import RackProof.Proofs.Subparsers

/-!
# Response parsing and response rules

Machine-checked properties of:

* `parseStatusLine` — strict soundness, strict completeness, and status code range (`< 1000`).
* `readHead` — input bounds, stability under trailing bytes, and completeness for strict heads.
* `readChunks` — stability when well-formed, and completeness for strictly encoded chunked bodies.
* `responseFor` — content rules (`1xx`/`204`/`304`/`HEAD` → `.none`, `2xx CONNECT` → `.tunnel`),
  `HTTP/1.0` rules (forbids `transfer-encoding`, sets `noInterim`), `1xx`/`204` framing prohibitions,
  and removal of hop-by-hop, `x-cgi-*`, and `rack.*` headers.
* `imfFixdate` & `strictMediaType` — soundness of date and media-type parsers.
* `judgeWritten` & `judgeResponse` — mandatory violation emission for missing `Date`, `Content-Length`+`Transfer-Encoding`,
  duplicate `chunked`, `rack.*` header leakage, repeated singleton fields, `1xx` interim framing,
  `101` on HTTP/1.0 or without `Upgrade`, own `1xx` interim responses to HTTP/1.0, and incomplete response heads.
-/

namespace RackProof.Rack

open RackProof RackProof.HTTP

/-! ## `parseStatusLine` -/

private theorem digitsValue_three (a b c : Byte) :
    digitsValue [a, b, c] = (a - 48).toNat * 100 + (b - 48).toNat * 10 + (c - 48).toNat := by
  simp only [digitsValue, List.foldl_cons, List.foldl_nil, Nat.zero_mul, Nat.zero_add]
  omega

private theorem sub_48_toNat_lt_10 {d : Byte} (h : isDigit d = true) : (d - 48).toNat < 10 := by
  revert h; revert d; decide

private theorem sub_48_toNat_eq {d : Byte} (h : isDigit d = true) : (d - 48).toNat = d.toNat - 48 := by
  revert h; revert d; decide

/-- **Status-line strict soundness:** if `parseStatusLine` accepts a line as
strict, it has the exact RFC 9112 §4 form `HTTP/DIGIT.DIGIT SP 3DIGIT SP
reason-phrase`. -/
theorem parseStatusLine_strict_sound {l : Bytes} {sl : StatusLine}
    (h : parseStatusLine l = some sl) (hs : sl.strict = true) :
    ∃ ma mi a b c reason,
      isDigit ma = true ∧ isDigit mi = true ∧ isDigit a = true ∧ isDigit b = true ∧ isDigit c = true ∧
      (∀ x ∈ reason, isReasonByte x = true) ∧
      l = [72, 84, 84, 80, 47, ma, 46, mi, 32, a, b, c, 32] ++ reason ∧
      sl.version = [72, 84, 84, 80, 47, ma, 46, mi] ∧
      sl.status = (a.toNat - 48) * 100 + (b.toNat - 48) * 10 + (c.toNat - 48) := by
  unfold parseStatusLine at h
  split at h
  · rename_i ma mi a b c rest
    split at h
    · rename_i hdigs
      injection h with heq
      subst heq
      simp only [Bool.and_eq_true] at hdigs
      rcases hdigs with ⟨⟨⟨⟨hma, hmi⟩, ha⟩, hb⟩, hc⟩
      cases rest with
      | nil => simp at hs
      | cons sp reason =>
        by_cases hsp : sp = 32
        · subst hsp
          simp only [List.all_eq_true] at hs
          refine ⟨ma, mi, a, b, c, reason, hma, hmi, ha, hb, hc, hs, rfl, rfl, ?_⟩
          rw [digitsValue_three, sub_48_toNat_eq ha, sub_48_toNat_eq hb, sub_48_toNat_eq hc]
        · dsimp only at hs
          split at hs
          · rename_i r heq; injection heq with h1 _; exact absurd h1 hsp
          · simp at hs
    · simp at h
  · dsimp only at h
    split at h
    · injection h with heq
      subst heq
      simp at hs
    · simp at h

/-- **Status-line strict completeness:** every RFC 9112 §4 strict status line is
accepted with `strict = true` and its exact version and status code. -/
theorem parseStatusLine_strict_complete {ma mi a b c : Byte} {reason : Bytes}
    (hma : isDigit ma = true) (hmi : isDigit mi = true)
    (ha : isDigit a = true) (hb : isDigit b = true) (hc : isDigit c = true)
    (hreason : ∀ x ∈ reason, isReasonByte x = true) :
    parseStatusLine ([72, 84, 84, 80, 47, ma, 46, mi, 32, a, b, c, 32] ++ reason) =
      some { version := [72, 84, 84, 80, 47, ma, 46, mi],
             status := (a.toNat - 48) * 100 + (b.toNat - 48) * 10 + (c.toNat - 48),
             strict := true } := by
  simp only [List.cons_append, List.nil_append, parseStatusLine, hma, hmi, ha, hb, hc,
    Bool.and_self, ↓reduceIte]
  have hr : reason.all isReasonByte = true := List.all_eq_true.mpr hreason
  rw [hr, digitsValue_three, sub_48_toNat_eq ha, sub_48_toNat_eq hb, sub_48_toNat_eq hc]

/-- Any parsed status code is strictly less than 1000. -/
theorem parseStatusLine_status_lt {l : Bytes} {sl : StatusLine}
    (h : parseStatusLine l = some sl) : sl.status < 1000 := by
  unfold parseStatusLine at h
  split at h
  · rename_i ma mi a b c rest
    split at h
    · rename_i hdigs
      injection h with heq
      subst heq
      simp only [Bool.and_eq_true] at hdigs
      rcases hdigs with ⟨⟨⟨⟨_, _⟩, ha⟩, hb⟩, hc⟩
      rw [digitsValue_three]
      dsimp only
      have := sub_48_toNat_lt_10 ha
      have := sub_48_toNat_lt_10 hb
      have := sub_48_toNat_lt_10 hc
      omega
    · simp at h
  · dsimp only at h
    split at h
    · rename_i hlen
      injection h with heq
      subst heq
      generalize hcode : (((l.dropWhile (· ≠ 32)).dropWhile (· = 32)).takeWhile isDigit) = code at hlen ⊢
      have hall : ∀ x ∈ code, isDigit x = true := by
        intro x hx; rw [← hcode] at hx; exact mem_takeWhile hx
      cases code with
      | nil => simp at hlen
      | cons a r1 =>
        cases r1 with
        | nil => simp at hlen
        | cons b r2 =>
          cases r2 with
          | nil => simp at hlen
          | cons c r3 =>
            cases r3 with
            | cons _ _ => simp at hlen
            | nil =>
              rw [digitsValue_three]
              dsimp only
              have := sub_48_toNat_lt_10 (hall a (by simp))
              have := sub_48_toNat_lt_10 (hall b (by simp))
              have := sub_48_toNat_lt_10 (hall c (by simp))
              omega
    · simp at h

/-! ## `headLines` and `readHead` -/

private theorem findIdx?_append_of_some {α : Type} {p : α → Bool} {a b : List α} {i : Nat}
    (h : a.findIdx? p = some i) : (a ++ b).findIdx? p = some i ∧ i < a.length := by
  induction a generalizing i with
  | nil => simp at h
  | cons x a ih =>
    simp only [List.findIdx?_cons] at h
    cases hpx : p x
    · simp only [hpx, Bool.false_eq_true, ↓reduceIte] at h
      cases hf : a.findIdx? p with
      | none => simp [hf] at h
      | some j =>
        simp only [hf, Option.map_some, Option.some.injEq] at h
        subst h
        obtain ⟨h1, h2⟩ := ih hf
        simp only [List.cons_append, List.findIdx?_cons, hpx, Bool.false_eq_true, ↓reduceIte,
          h1, Option.map_some, List.length_cons]
        exact ⟨trivial, by omega⟩
    · simp only [hpx, ↓reduceIte, Option.some.injEq] at h
      subst h
      simp [List.findIdx?_cons, hpx]

private theorem findIdx?_append_stop {α : Type} {p : α → Bool} {a b : List α} {x : α}
    (ha : ∀ y ∈ a, p y = false) (hx : p x = true) :
    (a ++ x :: b).findIdx? p = some a.length := by
  induction a with
  | nil => simp [List.findIdx?_cons, hx]
  | cons y a ih =>
    have hy : p y = false := ha y (by simp)
    simp only [List.cons_append, List.findIdx?_cons, hy]
    rw [ih (fun z hz => ha z (by simp [hz]))]
    simp

theorem headLines_stable {fuel fuel' : Nat} {bs rest ext : Bytes} {acc lines : List RLine}
    (h : headLines fuel bs acc = some (lines, rest)) (hle : fuel ≤ fuel') :
    headLines fuel' (bs ++ ext) acc = some (lines, rest ++ ext) ∧ rest.length < bs.length := by
  induction fuel generalizing fuel' bs acc with
  | zero => simp [headLines] at h
  | succ f ih =>
    cases fuel' with
    | zero => omega
    | succ f' =>
      unfold headLines at h ⊢
      cases hf : bs.findIdx? (· = 10) with
      | none => simp [hf] at h
      | some i =>
        rw [hf] at h
        obtain ⟨hf', hi⟩ := findIdx?_append_of_some (b := ext) hf
        rw [hf']
        have htake : (bs ++ ext).take i = bs.take i := List.take_append_of_le_length (by omega)
        have hdrop : (bs ++ ext).drop (i + 1) = bs.drop (i + 1) ++ ext :=
          List.drop_append_of_le_length (by omega)
        dsimp only at h ⊢
        rw [htake, hdrop]
        generalize hline : (if (bs.take i).getLast? = some 13 then ((bs.take i).dropLast, false) else (bs.take i, true)) = line at h ⊢
        by_cases hempty : line.1 = []
        · simp only [hempty, ↓reduceIte] at h ⊢
          injection h with hp
          obtain ⟨rfl, rfl⟩ := Prod.mk.inj hp
          have : (bs.drop (i + 1)).length = bs.length - (i + 1) := List.length_drop
          exact ⟨rfl, by omega⟩
        · simp only [hempty, ↓reduceIte] at h ⊢
          obtain ⟨hrec, hlt⟩ := ih (fuel' := f') h (by omega)
          refine ⟨hrec, ?_⟩
          simp only [List.length_drop] at hlt
          omega

/-- **Response head bounds:** a recognized response head occupies at least one
octet and lies within the input. -/
theorem readHead_within_input {bs : Bytes} {w : Written} (h : readHead bs = some w) :
    0 < w.headLength ∧ w.headLength ≤ bs.length := by
  unfold readHead at h
  cases hh : headLines (bs.length + 1) bs [] with
  | none => simp [hh] at h
  | some p =>
    rcases p with ⟨lines, rest⟩
    rw [hh] at h
    cases lines with
    | nil => simp at h
    | cons first more =>
      rcases first with ⟨l, bare⟩
      simp only [Option.some.injEq] at h
      subst h
      have ⟨_, hlt⟩ := headLines_stable (ext := []) hh (Nat.le_refl _)
      dsimp only
      omega

/-- **Response head stability:** once `readHead` recognizes a complete response
head, appending trailing octets (content or subsequent responses) never changes
the parsed head or its length. -/
theorem readHead_stable {bs ext : Bytes} {w : Written} (h : readHead bs = some w) :
    readHead (bs ++ ext) = some w := by
  unfold readHead at h ⊢
  cases hh : headLines (bs.length + 1) bs [] with
  | none => simp [hh] at h
  | some p =>
    rcases p with ⟨lines, rest⟩
    rw [hh] at h
    have hle : bs.length + 1 ≤ (bs ++ ext).length + 1 := by simp
    have ⟨hh', hlt⟩ := headLines_stable (ext := ext) hh hle
    rw [hh']
    cases lines with
    | nil => simp at h
    | cons first more =>
      rcases first with ⟨l, bare⟩
      simp only [Option.some.injEq] at h ⊢
      rw [← h]
      congr 1
      simp only [List.length_append]
      omega

private theorem isLineByte_ne_10 {b : Byte} (h : isLineByte b = true) : b ≠ 10 := by
  revert h; revert b; decide

private theorem isLineByte_ne_13 {b : Byte} (h : isLineByte b = true) : b ≠ 13 := by
  revert h; revert b; decide

private theorem isTchar_ne_58 {b : Byte} (h : isTchar b = true) : b ≠ 58 := by
  revert h; revert b; decide

private theorem isTchar_not_OWS {b : Byte} (h : isTchar b = true) : isOWS b = false := by
  revert h; revert b; decide

private theorem splitField_complete {n v : Bytes} (hne : n ≠ [])
    (hn : ∀ b ∈ n, isTchar b = true) (hv : ∀ b ∈ v, isFieldByte b = true) (bare : Bool) :
    splitField (n ++ [58] ++ v) bare =
      some { name := n.map lower, value := trimOWS v, afterColon := v, bareLF := bare } := by
  have heq : n ++ [58] ++ v = n ++ 58 :: v := by simp [List.append_assoc]
  rw [heq]
  unfold splitField
  have htw : (n ++ 58 :: v).takeWhile (· ≠ 58) = n :=
    takeWhile_append_stop (fun b hb => by simp [isTchar_ne_58 (hn b hb)]) (by decide)
  have hdw : (n ++ 58 :: v).dropWhile (· ≠ 58) = 58 :: v :=
    dropWhile_append_stop (fun b hb => by simp [isTchar_ne_58 (hn b hb)]) (by decide)
  rw [htw, hdw]
  have hall_n : n.all isTchar = true := List.all_eq_true.mpr hn
  have hall_v : v.all isFieldByte = true := List.all_eq_true.mpr hv
  simp [hne, hall_n, hall_v]

private theorem headLines_crlf_line {fuel : Nat} {l rest : Bytes} {acc : List RLine}
    (hne : l ≠ []) (hl : ∀ b ∈ l, isLineByte b = true) :
    headLines (fuel + 1) (l ++ [13, 10] ++ rest) acc = headLines fuel rest ((l, false) :: acc) := by
  have heq : l ++ [13, 10] ++ rest = (l ++ [13]) ++ 10 :: rest := by simp [List.append_assoc]
  rw [heq]
  have hno10 : ∀ b ∈ l ++ [13], Decidable.decide (b = 10) = false := by
    intro b hb
    simp only [List.mem_append, List.mem_singleton] at hb
    rcases hb with hb | rfl
    · simp [isLineByte_ne_10 (hl b hb)]
    · decide
  have hf := findIdx?_append_stop (p := fun b => Decidable.decide (b = 10)) (a := l ++ [13]) (x := 10) (b := rest)
    hno10 (by decide)
  rw [headLines.eq_2, hf]
  have htake : ((l ++ [13]) ++ 10 :: rest).take (l ++ [13]).length = l ++ [13] := by
    rw [List.take_left]
  have hdrop : ((l ++ [13]) ++ 10 :: rest).drop ((l ++ [13]).length + 1) = rest := by
    have h1 : (l ++ [13]) ++ 10 :: rest = ((l ++ [13]) ++ [10]) ++ rest := by simp [List.append_assoc]
    rw [h1]
    have hlen : ((l ++ [13]) ++ [10]).length = (l ++ [13]).length + 1 := by simp
    rw [← hlen, List.drop_left]
  dsimp only
  rw [htake, hdrop]
  have hgl : (l ++ [13]).getLast? = some 13 := by simp
  have hdl : (l ++ [13]).dropLast = l := by simp
  rw [hgl, hdl]
  simp [hne]

private theorem headLines_empty_crlf {fuel : Nat} {rest : Bytes} {acc : List RLine} :
    headLines (fuel + 1) ([13, 10] ++ rest) acc = some ((([], false) :: acc).reverse, rest) := by
  have hf : ([13, 10] ++ rest).findIdx? (· = 10) = some 1 := by
    simp [List.findIdx?_cons]
  unfold headLines
  rw [hf]
  simp

private theorem headLines_crlf_lines {fuel : Nat} {ls : List Bytes} {rest : Bytes} {acc : List RLine}
    (hfuel : ls.length + 1 ≤ fuel)
    (hls : ∀ l ∈ ls, l ≠ [] ∧ ∀ b ∈ l, isLineByte b = true) :
    headLines fuel ((ls.flatMap (· ++ [13, 10])) ++ [13, 10] ++ rest) acc =
      some ((acc.reverse ++ ls.map (·, false) ++ [([], false)]), rest) := by
  induction ls generalizing fuel acc with
  | nil =>
    cases fuel with
    | zero => simp at hfuel
    | succ f =>
      simp only [List.flatMap_nil, List.nil_append, List.map_nil, List.append_nil]
      rw [headLines_empty_crlf]
      simp
  | cons l ls ih =>
    cases fuel with
    | zero => simp at hfuel
    | succ f =>
      have hl := hls l (by simp)
      have hrew : ((l :: ls).flatMap (· ++ [13, 10])) ++ [13, 10] ++ rest =
          l ++ [13, 10] ++ (ls.flatMap (· ++ [13, 10]) ++ [13, 10] ++ rest) := by
        simp [List.append_assoc]
      rw [hrew, headLines_crlf_line hl.1 hl.2]
      have hrec := ih (fuel := f) (acc := (l, false) :: acc) (by simp at hfuel; omega)
        (fun x hx => hls x (by simp [hx]))
      simpa [List.append_assoc] using hrec

/-- **Response head completeness:** every well-formed CRLF-framed response head
followed by arbitrary trailing octets is recognized with exact `headLength`,
`bareLF = false`, `badLines = []`, and exact parsed fields. -/
theorem readHead_complete {statusLine rest : Bytes} {fs : List (Bytes × Bytes)}
    (hs_ne : statusLine ≠ []) (hs_lb : ∀ b ∈ statusLine, isLineByte b = true)
    (hfs : ∀ p ∈ fs, p.1 ≠ [] ∧ (∀ b ∈ p.1, isTchar b = true) ∧ (∀ b ∈ p.2, isFieldByte b = true)) :
    let wire := statusLine ++ [13, 10] ++ (fs.flatMap fun (n, v) => n ++ [58] ++ v ++ [13, 10]) ++ [13, 10]
    readHead (wire ++ rest) = some {
      line := parseStatusLine statusLine
      fields := fs.map fun (n, v) => { name := n.map lower, value := trimOWS v, afterColon := v, bareLF := false }
      badLines := []
      bareLF := false
      headLength := wire.length } := by
  intro wire
  let fieldRaw : List Bytes := fs.map fun (n, v) => n ++ [58] ++ v
  let allLines : List Bytes := statusLine :: fieldRaw
  have hall_flat : allLines.flatMap (· ++ [13, 10]) ++ [13, 10] = wire := by
    have hmap : fieldRaw.flatMap (· ++ [13, 10]) = fs.flatMap fun (n, v) => n ++ [58] ++ v ++ [13, 10] := by
      clear hfs
      induction fs with
      | nil => rfl
      | cons p fs ih =>
        rcases p with ⟨n, v⟩
        simp only [fieldRaw, List.map_cons, List.flatMap_cons, List.append_assoc] at ih ⊢
        rw [ih]
    simp [allLines, wire, hmap, List.append_assoc]
  have hall_wf : ∀ l ∈ allLines, l ≠ [] ∧ ∀ b ∈ l, isLineByte b = true := by
    intro l hl
    simp only [allLines, List.mem_cons] at hl
    rcases hl with rfl | hl
    · exact ⟨hs_ne, hs_lb⟩
    · simp only [fieldRaw, List.mem_map] at hl
      obtain ⟨⟨n, v⟩, hp, rfl⟩ := hl
      obtain ⟨hne, hn, hv⟩ := hfs (n, v) hp
      refine ⟨by simp [hne], ?_⟩
      intro b hb
      simp only [List.mem_append, List.mem_singleton] at hb
      rcases hb with (hb | rfl) | hb
      · exact isTchar_lineByte (hn b hb)
      · decide
      · exact isFieldByte_lineByte (hv b hb)
  have hlen_le : allLines.length + 1 ≤ (wire ++ rest).length + 1 := by
    have h1 : ∀ ls : List Bytes, ls.length ≤ (ls.flatMap (· ++ [13, 10])).length := by
      intro ls; induction ls with
      | nil => simp
      | cons _ _ ih => simp only [List.flatMap_cons, List.length_append, List.length_cons]; omega
    have h2 := h1 allLines
    have h3 : wire.length = (allLines.flatMap (· ++ [13, 10])).length + 2 := by
      rw [← hall_flat]; simp
    simp only [List.length_append]
    omega
  have hhl : headLines ((wire ++ rest).length + 1) (wire ++ rest) [] =
      some ((statusLine, false) :: (fieldRaw.map (·, false) ++ [([], false)]), rest) := by
    have h := headLines_crlf_lines (ls := allLines) (rest := rest) (acc := []) hlen_le hall_wf
    rw [hall_flat] at h
    simpa [allLines] using h
  unfold readHead
  rw [hhl]
  have hfilter : (fieldRaw.map (·, false) ++ [([], false)]).filter (·.1 ≠ []) = fieldRaw.map (·, false) := by
    rw [List.filter_append]
    have h1 : (fieldRaw.map (·, false)).filter (·.1 ≠ []) = fieldRaw.map (·, false) := by
      rw [List.filter_eq_self]
      intro p hp
      simp only [List.mem_map] at hp
      obtain ⟨l, hl, rfl⟩ := hp
      have := (hall_wf l (by simp [allLines, hl])).1
      simp [this]
    rw [h1]
    simp
  have hbare : (fieldRaw.map (·, false) ++ [([], false)]).any (·.2) = false := by
    simp
  have hparsed : (fieldRaw.map (·, false)).map (fun x =>
      if x.1.head?.any isOWS then (none, some x.1)
      else match splitField x.1 x.2 with | some f => (some f, none) | none => (none, some x.1)) =
      fs.map (fun (n, v) => (some { name := n.map lower, value := trimOWS v, afterColon := v, bareLF := false }, none)) := by
    clear hhl hlen_le hall_wf hall_flat hfilter hbare
    induction fs with
    | nil => rfl
    | cons p fs ih =>
      rcases p with ⟨n, v⟩
      obtain ⟨hne, hn, hv⟩ := hfs (n, v) (by simp)
      have hhead_ows : (n ++ [58] ++ v).head?.any isOWS = false := by
        cases n with
        | nil => exact absurd rfl hne
        | cons c ns =>
          simp [isTchar_not_OWS (hn c (by simp))]
      have hsf := splitField_complete hne hn hv false
      simp only [fieldRaw, List.map_cons, hhead_ows, Bool.false_eq_true, ↓reduceIte, hsf]
      exact congrArg _ (ih (fun q hq => hfs q (by simp [hq])))
  dsimp only
  rw [hfilter, hbare]
  change some ({
      line := parseStatusLine statusLine
      fields := ((fieldRaw.map (·, false)).map (fun x =>
        if x.1.head?.any isOWS then (none, some x.1)
        else match splitField x.1 x.2 with | some f => (some f, none) | none => (none, some x.1))).filterMap (·.1)
      badLines := ((fieldRaw.map (·, false)).map (fun x =>
        if x.1.head?.any isOWS then (none, some x.1)
        else match splitField x.1 x.2 with | some f => (some f, none) | none => (none, some x.1))).filterMap (·.2)
      bareLF := false || false
      headLength := (wire ++ rest).length - rest.length } : Written) = _
  rw [hparsed]
  have hf1 : (fs.map fun (n, v) =>
      (some ({ name := n.map lower, value := trimOWS v, afterColon := v, bareLF := false } : RField),
       (none : Option Bytes))).filterMap (·.1) =
      fs.map fun (n, v) => { name := n.map lower, value := trimOWS v, afterColon := v, bareLF := false } := by
    rw [List.filterMap_map]
    clear hhl hlen_le hall_wf hall_flat hfilter hbare hparsed hfs
    induction fs with
    | nil => rfl
    | cons p fs ih => simp [ih]
  have hf2 : (fs.map fun (n, v) =>
      (some ({ name := n.map lower, value := trimOWS v, afterColon := v, bareLF := false } : RField),
       (none : Option Bytes))).filterMap (·.2) = [] := by
    rw [List.filterMap_map]
    clear hhl hlen_le hall_wf hall_flat hfilter hbare hparsed hfs hf1
    induction fs with
    | nil => rfl
    | cons p fs ih => simp [ih]
  rw [hf1, hf2]
  simp

/-! ## `readChunks` -/

/-- **Chunked reader stability:** once `readChunks` reads a complete, well-formed
chunked body, appending trailing octets (and providing at least as much fuel)
produces the exact same `ChunkedContent`. -/
theorem readChunks_stable {fuel fuel' : Nat} {acc bs ext : Bytes} {strict : Bool}
    (hwf : (readChunks fuel acc bs strict).wellFormed = true) (hle : fuel ≤ fuel') :
    readChunks fuel' acc (bs ++ ext) strict = readChunks fuel acc bs strict := by
  induction fuel generalizing fuel' acc bs strict with
  | zero => simp [readChunks] at hwf
  | succ f ih =>
    cases fuel' with
    | zero => omega
    | succ f' =>
      unfold readChunks at hwf ⊢
      cases hf : bs.findIdx? (· = 10) with
      | none => simp [hf] at hwf
      | some i =>
        rw [hf] at hwf
        obtain ⟨hf', hi⟩ := findIdx?_append_of_some (b := ext) hf
        rw [hf']
        have htake : (bs ++ ext).take i = bs.take i := List.take_append_of_le_length (by omega)
        have hdrop : (bs ++ ext).drop (i + 1) = bs.drop (i + 1) ++ ext :=
          List.drop_append_of_le_length (by omega)
        dsimp only at hwf ⊢
        rw [htake, hdrop]
        generalize hrest : bs.drop (i + 1) = rest at hwf ⊢
        generalize hline : (if (bs.take i).getLast? = some 13 then (bs.take i).dropLast else bs.take i) = line at hwf ⊢
        by_cases hdigs : line.takeWhile isHexDigit = []
        · simp [hdigs] at hwf
        · simp only [hdigs, ↓reduceIte] at hwf ⊢
          generalize hn : (line.takeWhile isHexDigit).foldl (fun n b => n * 16 + (hexValue b).getD 0) 0 = n at hwf ⊢
          by_cases hzero : n = 0
          · simp only [hzero, ↓reduceIte] at hwf ⊢
            cases hh : headLines (rest.length + 1) rest [] with
            | none => simp [hh] at hwf
            | some p =>
              rcases p with ⟨lines, rem⟩
              have hle_hl : rest.length + 1 ≤ ((rest ++ ext).length + 1) := by simp
              have ⟨hh', _⟩ := headLines_stable (ext := ext) hh hle_hl
              rw [hh']
          · simp only [hzero, ↓reduceIte] at hwf ⊢
            by_cases hcrlf : (rest.drop n).take 2 = [13, 10]
            · simp only [hcrlf, ↓reduceIte] at hwf ⊢
              have hlen_ge : n + 2 ≤ rest.length := by
                have hlen2 : ((rest.drop n).take 2).length = 2 := by rw [hcrlf]; rfl
                simp only [List.length_take, List.length_drop] at hlen2
                omega
              have hdrop_n : (rest ++ ext).drop n = rest.drop n ++ ext :=
                List.drop_append_of_le_length (by omega)
              have htake_2 : (rest.drop n ++ ext).take 2 = (rest.drop n).take 2 :=
                List.take_append_of_le_length (by simp; omega)
              have htake_n : (rest ++ ext).take n = rest.take n :=
                List.take_append_of_le_length (by omega)
              have hdrop_n2 : (rest ++ ext).drop (n + 2) = rest.drop (n + 2) ++ ext :=
                List.drop_append_of_le_length hlen_ge
              rw [hdrop_n, htake_2, hcrlf]
              simp only [↓reduceIte]
              rw [htake_n, hdrop_n2]
              exact ih hwf (by omega)
            · simp [hcrlf] at hwf

/-- Wire encoding of a list of `(hexSizeDigits, data)` chunks followed by the
terminating `0\r\n\r\n`. -/
def encodeChunks (cs : List (Bytes × Bytes)) : Bytes :=
  (cs.flatMap fun (sz, dat) => sz ++ [13, 10] ++ dat ++ [13, 10]) ++ [48, 13, 10, 13, 10]

private theorem isHexDigit_lineByte {b : Byte} (h : isHexDigit b = true) : isLineByte b = true := by
  revert h; revert b; decide

/-- **Chunked reader completeness:** every strictly encoded chunked body with
valid hex sizes and non-empty chunks, followed by arbitrary trailing octets, is
decoded to the exact concatenation of its chunk payloads with `strict = true`
and `wellFormed = true`. -/
theorem readChunks_complete {cs : List (Bytes × Bytes)} {acc rest : Bytes}
    (hcs : ∀ c ∈ cs, c.1 ≠ [] ∧ (∀ b ∈ c.1, isHexDigit b = true) ∧
      c.1.foldl (fun n b => n * 16 + (hexValue b).getD 0) 0 = c.2.length ∧ c.2.length > 0) :
    readChunks (cs.length + 1) acc (encodeChunks cs ++ rest) true =
      ⟨acc ++ (cs.map Prod.snd).flatten, [], true, true⟩ := by
  induction cs generalizing acc with
  | nil =>
    simp only [encodeChunks, List.flatMap_nil, List.nil_append, List.length_nil,
      List.map_nil, List.flatten_nil, List.append_nil]
    have hf : ([48, 13, 10, 13, 10] ++ rest).findIdx? (· = 10) = some 2 := by
      simp [List.findIdx?_cons]
    unfold readChunks
    rw [hf]
    simp only [List.cons_append, List.nil_append, List.take_succ_cons, List.take_zero,
      List.drop_succ_cons, List.drop_zero, List.getLast?_cons_cons, List.getLast?_singleton,
      ↓reduceIte]
    have hdl : ([48, 13] : Bytes).dropLast = [48] := rfl
    have htw : ([48] : Bytes).takeWhile isHexDigit = [48] := by decide
    have hdw : ([48] : Bytes).dropWhile isHexDigit = [] := by decide
    have hval : ([48] : Bytes).foldl (fun n b => n * 16 + (hexValue b).getD 0) 0 = 0 := by decide
    rw [hdl, htw, hdw, hval]
    have hhl' : headLines (rest.length + 1 + 1 + 1) (13 :: 10 :: rest) [] = some ([([], false)], rest) := by
      simpa using headLines_empty_crlf (fuel := rest.length + 2) (rest := rest) (acc := [])
    simp only [List.length_cons, ne_eq, reduceCtorEq, not_false_eq_true, ↓reduceIte]
    rw [hhl']
    simp [strictChunkExt]
  | cons c cs ih =>
    rcases c with ⟨sz, dat⟩
    obtain ⟨hsz_ne, hsz_hex, hsz_val, hdat_pos⟩ := hcs (sz, dat) (by simp)
    dsimp only at hsz_ne hsz_hex hsz_val hdat_pos
    have heq : encodeChunks ((sz, dat) :: cs) ++ rest =
        (sz ++ [13]) ++ 10 :: (dat ++ [13, 10] ++ encodeChunks cs ++ rest) := by
      simp [encodeChunks, List.append_assoc]
    rw [heq]
    have hno10 : ∀ b ∈ sz ++ [13], Decidable.decide (b = 10) = false := by
      intro b hb
      simp only [List.mem_append, List.mem_singleton] at hb
      rcases hb with hb | rfl
      · simp [isLineByte_ne_10 (isHexDigit_lineByte (hsz_hex b hb))]
      · decide
    have hf := findIdx?_append_stop (p := fun b => Decidable.decide (b = 10)) (a := sz ++ [13]) (x := 10)
      (b := dat ++ [13, 10] ++ encodeChunks cs ++ rest) hno10 (by decide)
    simp only [List.length_cons]
    unfold readChunks
    rw [hf]
    have htake : ((sz ++ [13]) ++ 10 :: (dat ++ [13, 10] ++ encodeChunks cs ++ rest)).take (sz ++ [13]).length =
        sz ++ [13] := List.take_left
    have hdrop : ((sz ++ [13]) ++ 10 :: (dat ++ [13, 10] ++ encodeChunks cs ++ rest)).drop ((sz ++ [13]).length + 1) =
        dat ++ [13, 10] ++ encodeChunks cs ++ rest := by
      have h1 : (sz ++ [13]) ++ 10 :: (dat ++ [13, 10] ++ encodeChunks cs ++ rest) =
          ((sz ++ [13]) ++ [10]) ++ (dat ++ [13, 10] ++ encodeChunks cs ++ rest) := by
        simp [List.append_assoc]
      rw [h1]
      have hlen : ((sz ++ [13]) ++ [10]).length = (sz ++ [13]).length + 1 := by simp
      rw [← hlen, List.drop_left]
    dsimp only
    rw [htake, hdrop]
    have hgl : (sz ++ [13]).getLast? = some 13 := by simp
    have hdl : (sz ++ [13]).dropLast = sz := by simp
    rw [hgl, hdl]
    simp only [↓reduceIte]
    have htw : sz.takeWhile isHexDigit = sz := takeWhile_all hsz_hex
    have hdw : sz.dropWhile isHexDigit = [] := dropWhile_all hsz_hex
    rw [htw, hdw, hsz_val]
    have hnz : ¬ (dat.length = 0) := by omega
    have hcrlf : ((dat ++ [13, 10] ++ encodeChunks cs ++ rest).drop dat.length).take 2 = [13, 10] := by
      simp [List.append_assoc]
    have htake_dat : (dat ++ [13, 10] ++ encodeChunks cs ++ rest).take dat.length = dat := by
      simp [List.append_assoc]
    have hdrop_dat : (dat ++ [13, 10] ++ encodeChunks cs ++ rest).drop (dat.length + 2) =
        encodeChunks cs ++ rest := by
      have h1 : dat ++ [13, 10] ++ encodeChunks cs ++ rest = (dat ++ [13, 10]) ++ (encodeChunks cs ++ rest) := by
        simp [List.append_assoc]
      rw [h1]
      have hlen : (dat ++ [13, 10]).length = dat.length + 2 := by simp
      rw [← hlen, List.drop_left]
    simp only [hsz_ne, hnz, strictChunkExt, hcrlf, htake_dat, hdrop_dat, ↓reduceIte,
      ne_eq, not_false_eq_true, decide_true, Bool.and_self]
    rw [ih (acc := acc ++ dat) (fun x hx => hcs x (by simp [hx]))]
    simp [List.append_assoc]

/-! ## Response rules (`responseFor`) -/

/-- **No-content responses (RFC 9112 §6.3):** `1xx`, `204`, `304`, and `HEAD`
responses always have `content = .none`, except a `2xx` response to `CONNECT`
(which establishes a tunnel). -/
theorem responseFor_noContent (spec : ResponseSpec) (req : Request) (after : After)
    (h : spec.status < 200 ∨ spec.status = 204 ∨ spec.status = 304 ∨ req.line.method = ascii "HEAD")
    (hnotTunnel : ¬ (req.line.method = ascii "CONNECT" ∧ 200 ≤ spec.status ∧ spec.status < 300)) :
    (responseFor spec req after).content = .none := by
  unfold responseFor isNoContentStatus
  simp only [hnotTunnel, ↓reduceIte]
  rcases h with h1 | h2 | h3 | h4
  · simp [h1]
  · simp [h2]
  · simp [h3]
  · simp [h4]

/-- **2xx CONNECT responses (RFC 9112 §6.3):** a `2xx` response to `CONNECT`
establishes a tunnel and forbids both `Content-Length` and `Transfer-Encoding`. -/
theorem responseFor_connect_tunnel (spec : ResponseSpec) (req : Request) (after : After)
    (hmethod : req.line.method = ascii "CONNECT") (hlo : 200 ≤ spec.status) (hhi : spec.status < 300) :
    (responseFor spec req after).content = .tunnel ∧
    (ascii "content-length", Req.connectResponse) ∈ (responseFor spec req after).forbidden ∧
    (ascii "transfer-encoding", Req.connectResponse) ∈ (responseFor spec req after).forbidden := by
  unfold responseFor
  simp [hmethod, hlo, hhi]

/-- **HTTP/1.0 response rules (RFC 9112 §6.1, RFC 9110 §15.2):** an `HTTP/1.0`
response always forbids `Transfer-Encoding` and forbids `1xx` interim responses. -/
theorem responseFor_http10 (spec : ResponseSpec) (req : Request) (after : After)
    (h10 : req.line.minor = 48) :
    (ascii "transfer-encoding", Req.noChunkedTo10) ∈ (responseFor spec req after).forbidden ∧
    (responseFor spec req after).noInterim = some Req.noInterimTo10 := by
  unfold responseFor
  simp [h10]

/-- **`1xx` and `204` framing prohibition (RFC 9112 §6.3, RFC 9110 §8.6):**
`1xx` and `204` responses always forbid both `Content-Length` and
`Transfer-Encoding`. -/
theorem responseFor_noContentStatus_forbids_framing (spec : ResponseSpec) (req : Request) (after : After)
    (h : spec.status < 200 ∨ spec.status = 204) :
    (ascii "content-length", Req.noContentStatus) ∈ (responseFor spec req after).forbidden ∧
    (ascii "transfer-encoding", Req.noContentStatus) ∈ (responseFor spec req after).forbidden := by
  unfold responseFor
  rcases h with h1 | h2
  · simp [h1]
  · simp [h2]

/-- **Removable, hop-by-hop, and `rack.*` headers are excluded:** no removable
header — including hop-by-hop headers, `Connection`-nominated headers, `x-cgi-*`
headers, and `rack.*` headers — is ever present in `(responseFor spec req after).headers`. -/
theorem responseFor_headers_no_removable (spec : ResponseSpec) (req : Request) (after : After)
    {n v : Bytes} (hmem : (n, v) ∈ (responseFor spec req after).headers) :
    removable spec n = false ∧
    ¬ (ascii "rack.").isPrefixOf n ∧
    ¬ (ascii "x-cgi-").isPrefixOf n ∧
    n ∉ removableFields spec := by
  unfold responseFor at hmem
  simp only [List.mem_filter, decide_eq_true_eq] at hmem
  have hrem : removable spec n = false := by
    cases h : removable spec n
    · rfl
    · exact absurd h hmem.2.1
  unfold removable at hrem
  simp only [Bool.or_eq_false_iff] at hrem
  rcases hrem with ⟨⟨hfields, hcgi⟩, hrack⟩
  have hnotmem : n ∉ removableFields spec := by
    intro hm
    have : (removableFields spec).contains n = true := by simp [hm]
    rw [this] at hfields
    contradiction
  exact ⟨by unfold removable; simp [hcgi, hrack, hnotmem],
    by simp [hrack], by simp [hcgi], hnotmem⟩

/-- **Unwritable fields are never expected:** no field of the application's
whose name is not a token, or whose value contains CR, LF or NUL, is present in
`(responseFor spec req after).headers`. -/
theorem responseFor_headers_no_invalid (spec : ResponseSpec) (req : Request) (after : After)
    {n v : Bytes} (hmem : (n, v) ∈ (responseFor spec req after).headers) :
    invalidField (n, v) = false := by
  unfold responseFor at hmem
  simp only [List.mem_filter, decide_eq_true_eq] at hmem
  cases h : invalidField (n, v)
  · rfl
  · exact absurd h hmem.2.2.1

/-! ## `imfFixdate` and `strictMediaType` -/

private theorem ascii_gmt : ascii " GMT" = [32, 71, 77, 84] := by
  have h : " GMT" = String.ofList [' ', 'G', 'M', 'T'] := by decide
  unfold ascii
  rw [h, ofList_toUTF8_ascii (by decide)]
  rfl

private theorem daysInMonth_le_31 (y m : Nat) : daysInMonth y m ≤ 31 := by
  unfold daysInMonth
  split <;> first | omega | (split <;> omega)

/-- **`imfFixdate` soundness (RFC 9110 §5.6.7):** every accepted `IMF-fixdate`
is 29 octets long, ends with `" GMT"`, and carries a day in `1..31`, hour
`≤ 23`, minute `≤ 59`, and second `≤ 60`. -/
theorem imfFixdate_sound {v : Bytes} {t : Int} (h : imfFixdate v = some t) :
    v.length = 29 ∧
    (ascii " GMT").isSuffixOf v = true ∧
    1 ≤ digitsValue ((v.drop 5).take 2) ∧ digitsValue ((v.drop 5).take 2) ≤ 31 ∧
    digitsValue ((v.drop 17).take 2) ≤ 23 ∧
    digitsValue ((v.drop 20).take 2) ≤ 59 ∧
    digitsValue ((v.drop 23).take 2) ≤ 60 := by
  unfold imfFixdate at h
  split at h
  · rename_i d1 d2 d3 a b m1 m2 m3 y1 y2 y3 y4 h1 h2 n1 n2 s1 s2
    dsimp only at h
    split at h
    · rename_i mi di _ _
      split at h
      · split at h
        · rename_i hbounds
          rcases hbounds with ⟨hd1, hdm, hh, hmin, hs⟩
          have hd31 : digitsValue [a, b] ≤ 31 := Nat.le_trans hdm (daysInMonth_le_31 _ _)
          refine ⟨rfl, ?_, hd1, hd31, hh, hmin, hs⟩
          rw [ascii_gmt]
          simp [List.isSuffixOf, List.isPrefixOf]
        · cases h
      · cases h
    · cases h
  · cases h

/-- **`strictMediaType` soundness (RFC 9110 §8.3.1):** every accepted media type
starts with `type "/" subtype` where both `type` and `subtype` are non-empty
`tchar` tokens. -/
theorem strictMediaType_sound {v : Bytes} (h : strictMediaType v = true) :
    ∃ type subtype rest,
      type ≠ [] ∧ (∀ b ∈ type, isTchar b = true) ∧
      subtype ≠ [] ∧ (∀ b ∈ subtype, isTchar b = true) ∧
      v = type ++ [47] ++ subtype ++ rest := by
  unfold strictMediaType at h
  dsimp only at h
  have hsplit1 := take_append_drop_while (p := isTchar) v
  cases hd : v.dropWhile isTchar with
  | nil => rw [hd] at h; simp at h
  | cons c r =>
    rw [hd] at h hsplit1
    by_cases hc : c = 47
    · subst hc
      simp only [Bool.and_eq_true, bne_iff_ne, ne_eq] at h
      rcases h with ⟨⟨ht_ne, hs_ne⟩, _⟩
      have hsplit2 := take_append_drop_while (p := isTchar) r
      refine ⟨v.takeWhile isTchar, r.takeWhile isTchar, r.dropWhile isTchar,
        ht_ne, fun _ hb => mem_takeWhile hb,
        hs_ne, fun _ hb => mem_takeWhile hb, ?_⟩
      calc v = v.takeWhile isTchar ++ 47 :: r := hsplit1.symm
        _ = v.takeWhile isTchar ++ 47 :: (r.takeWhile isTchar ++ r.dropWhile isTchar) := by rw [hsplit2]
        _ = v.takeWhile isTchar ++ [47] ++ r.takeWhile isTchar ++ r.dropWhile isTchar := by
              simp [List.append_assoc]
    · split at h
      · rename_i r' heq; injection heq with h47 _; exact absurd h47 hc
      · cases h

/-! ## `judgeWritten` and `judgeResponse` invariants -/

private theorem ascii_rack : ascii "rack." = [114, 97, 99, 107, 46] := by
  have h : "rack." = String.ofList ['r', 'a', 'c', 'k', '.'] := by decide
  unfold ascii
  rw [h, ofList_toUTF8_ascii (by decide)]
  rfl

private theorem isPrefixOf_rack_imp_take5 {name : Bytes}
    (h : (ascii "rack.").isPrefixOf name = true) : name.take 5 = ascii "rack." := by
  rw [ascii_rack] at h ⊢
  cases name with
  | nil => simp at h
  | cons a1 r1 =>
    cases r1 with
    | nil => simp at h
    | cons a2 r2 =>
      cases r2 with
      | nil => simp at h
      | cons a3 r3 =>
        cases r3 with
        | nil => simp at h
        | cons a4 r4 =>
          cases r4 with
          | nil => simp at h
          | cons a5 r5 =>
            simp only [List.isPrefixOf, Bool.and_eq_true, beq_iff_eq] at h
            rcases h with ⟨rfl, rfl, rfl, rfl, rfl, _⟩
            rfl

/-- **Origin server `Date` (RFC 9110 §6.6.1):** any response with status in
`200..499` and no `Date` header emits a `Req.dateOrigin` violation. -/
theorem judgeWritten_missing_date_origin (ctx : ResponseContext) (interim : List Written)
    (w : Written) (content : Bytes) (chunked : Option ChunkedContent)
    (hlo : 200 ≤ w.status) (hhi : w.status < 500) (hnodate : w.has "date" = false) :
    ∃ v ∈ judgeWritten ctx interim w content chunked, v.requirement = Req.dateOrigin := by
  unfold judgeWritten
  refine ⟨violation Req.dateOrigin "the response carries no Date field" "a Date field" "(absent)", ?_, rfl⟩
  simp only [List.mem_append]
  have hcond : 200 ≤ w.status ∧ w.status < 500 ∧ ¬ (w.has "date" = true) :=
    ⟨hlo, hhi, by simp [hnodate]⟩
  left; left; left; left; left; left; left; left; left; left; left; left; left; left; left; left; right
  left
  simp [hcond]

/-- **No `Content-Length` with `Transfer-Encoding` (RFC 9112 §6.1):** any
response carrying both `Content-Length` and `Transfer-Encoding` emits a
`Req.respNoClWithTe` violation. -/
theorem judgeWritten_cl_and_te (ctx : ResponseContext) (interim : List Written)
    (w : Written) (content : Bytes) (chunked : Option ChunkedContent)
    (hcl : w.has "content-length" = true) (hte : w.has "transfer-encoding" = true) :
    ∃ v ∈ judgeWritten ctx interim w content chunked, v.requirement = Req.respNoClWithTe := by
  unfold judgeWritten
  refine ⟨violation Req.respNoClWithTe "the response carries both Content-Length and Transfer-Encoding"
    "one of them" "both", ?_, rfl⟩
  simp only [List.mem_append]
  left; left; left; left; left; left; left; left; left; left; left; left; left; left; right
  left; left; left; left; left; left
  simp [hcl, hte]

/-- **`chunked` applied at most once (RFC 9112 §6.1):** any response in which
`chunked` appears more than once in `Transfer-Encoding` emits a
`Req.respChunkedOnce` violation. -/
theorem judgeWritten_chunked_twice (ctx : ResponseContext) (interim : List Written)
    (w : Written) (content : Bytes) (chunked : Option ChunkedContent)
    (h : ((w.listMembers "transfer-encoding").filter (· = ascii "chunked")).length > 1) :
    ∃ v ∈ judgeWritten ctx interim w content chunked, v.requirement = Req.respChunkedOnce := by
  unfold judgeWritten
  refine ⟨violation Req.respChunkedOnce "the chunked coding is applied more than once" "chunked at most once"
    (showBytes (joinWith (ascii ", ") (w.listMembers "transfer-encoding"))), ?_, rfl⟩
  simp only [List.mem_append]
  left; left; left; left; left; left; left; left; left; left; left; left; left; left; right
  left; left; left; left; left; right
  simp [h]

/-- **`rack.*` headers must not leak on the wire (Rack SPEC):** any `rack.*`
field in `w.fields` emits a `Req.rackHeadersHidden` violation. -/
theorem judgeWritten_rack_header_hidden (ctx : ResponseContext) (interim : List Written)
    (w : Written) (content : Bytes) (chunked : Option ChunkedContent)
    {f : RField} (hf : f ∈ w.fields) (hrack : (ascii "rack.").isPrefixOf f.name = true) :
    ∃ v ∈ judgeWritten ctx interim w content chunked, v.requirement = Req.rackHeadersHidden := by
  have htake : f.name.take 5 = ascii "rack." := isPrefixOf_rack_imp_take5 hrack
  unfold judgeWritten
  refine ⟨violation Req.rackHeadersHidden s!"the response carries {showBytes f.name}, a header for the server"
    "no rack. field" (showBytes f.name), ?_, rfl⟩
  simp only [List.mem_append]
  left; left; left; left; right
  left
  simp only [List.mem_map, List.mem_filter, decide_eq_true_eq]
  exact ⟨f, ⟨hf, htake⟩, rfl⟩

/-- **Singleton response fields may not be repeated (RFC 9110 §5.3):** any
field in `singletonResponseFields` appearing more than once in `w.fields` emits
a `Req.respFieldNotRepeated` violation. -/
theorem judgeWritten_repeated_singleton (ctx : ResponseContext) (interim : List Written)
    (w : Written) (content : Bytes) (chunked : Option ChunkedContent)
    {n : Bytes} (hn : n ∈ singletonResponseFields)
    (hrep : (w.fields.filter (·.name = n)).length > 1) :
    ∃ v ∈ judgeWritten ctx interim w content chunked, v.requirement = Req.respFieldNotRepeated := by
  unfold judgeWritten
  let k := (w.fields.filter (·.name = n)).length
  refine ⟨violation Req.respFieldNotRepeated s!"{showBytes n} appears on {k} field lines"
    "one field line" s!"{k}", ?_, rfl⟩
  simp only [List.mem_append]
  left; left; left; left; left; left; left; left; left; left; left; left; left; left; left; right
  simp only [List.mem_filterMap]
  exact ⟨n, hn, by simp [k, hrep]⟩

/-- **No framing headers on `1xx` interim responses (RFC 9112 §6.3):** any
`1xx` interim response carrying `Content-Length` or `Transfer-Encoding` emits a
`Req.noContentStatus` violation. -/
theorem judgeWritten_interim_framing (ctx : ResponseContext) (interim : List Written)
    (w : Written) (content : Bytes) (chunked : Option ChunkedContent)
    {i : Written} (hi : i ∈ interim)
    (hframe : i.has "content-length" = true ∨ i.has "transfer-encoding" = true) :
    ∃ v ∈ judgeWritten ctx interim w content chunked, v.requirement = Req.noContentStatus := by
  unfold judgeWritten
  rcases hframe with hcl | hte
  · let n := "content-length"
    refine ⟨violation Req.noContentStatus s!"a {i.status} response carries {n}"
      s!"no {n}" "present", ?_, rfl⟩
    simp only [List.mem_append]
    left; right
    simp only [List.mem_flatMap]
    refine ⟨i, hi, List.mem_append.mpr (Or.inr (List.mem_filterMap.mpr ⟨n, by simp [n], by simp [n, hcl]⟩))⟩
  · let n := "transfer-encoding"
    refine ⟨violation Req.noContentStatus s!"a {i.status} response carries {n}"
      s!"no {n}" "present", ?_, rfl⟩
    simp only [List.mem_append]
    left; right
    simp only [List.mem_flatMap]
    refine ⟨i, hi, List.mem_append.mpr (Or.inr (List.mem_filterMap.mpr ⟨n, by simp [n], by simp [n, hte]⟩))⟩

/-- **No `101 Switching Protocols` for HTTP/1.0 (RFC 9110 §7.8):** a `101`
response to an HTTP/1.0 request always emits `Req.upgradeIgnored10`. -/
theorem judgeWritten_101_http10 (ctx : ResponseContext) (interim : List Written)
    (w : Written) (content : Bytes) (chunked : Option ChunkedContent)
    (h101 : w.status = 101) {q : Request} (hreq : ctx.request = some q) (hmin : q.line.minor = 48) :
    ∃ v ∈ judgeWritten ctx interim w content chunked, v.requirement = Req.upgradeIgnored10 := by
  unfold judgeWritten
  refine ⟨violation Req.upgradeIgnored10 "the server switched protocols for an HTTP/1.0 request"
    "no 101" "101", ?_, rfl⟩
  simp only [List.mem_append]
  left; left; left; left; left; left; left; right
  simp [h101, hreq, hmin]

/-- **`101` requires an `Upgrade` header (RFC 9110 §15.2.2):** a `101` response
without an `Upgrade` field always emits `Req.upgrade101Header`. -/
theorem judgeWritten_101_missing_upgrade (ctx : ResponseContext) (interim : List Written)
    (w : Written) (content : Bytes) (chunked : Option ChunkedContent)
    (h101 : w.status = 101) (hnoupg : w.has "upgrade" = false) :
    ∃ v ∈ judgeWritten ctx interim w content chunked, v.requirement = Req.upgrade101Header := by
  unfold judgeWritten
  refine ⟨violation Req.upgrade101Header "the 101 response carries no Upgrade field"
    "an Upgrade field" "(absent)", ?_, rfl⟩
  simp only [List.mem_append]
  left; left; left; left; left; left; left; right
  simp [h101, hnoupg]

/-- **No `1xx` interim response to HTTP/1.0 on a server-generated response
(RFC 9110 §15.2):** any `1xx` interim response preceding a server's own
response (`ctx.own = true`) to an HTTP/1.0 request emits `Req.noInterimTo10`. -/
theorem judgeWritten_own_interim_to_http10 (ctx : ResponseContext) (interim : List Written)
    (w : Written) (content : Bytes) (chunked : Option ChunkedContent)
    (hown : ctx.own = true) (hinter : interim ≠ [])
    {q : Request} (hreq : ctx.request = some q) (hmaj : q.line.major = 49) (hmin : q.line.minor = 48) :
    ∃ v ∈ judgeWritten ctx interim w content chunked, v.requirement = Req.noInterimTo10 := by
  unfold judgeWritten
  refine ⟨violation Req.noInterimTo10 "a 1xx response was sent to an HTTP/1.0 request" "no 1xx response"
    (", ".intercalate (interim.map fun i => toString i.status)), ?_, rfl⟩
  simp only [List.mem_append]
  right
  simp [hown, hinter, hreq, hmaj, hmin]

/-- **Response head completeness (`judgeResponse`):** whenever `readHead bs`
returns `none` (an incomplete response head), `judgeResponse` reports a
`Req.respSyntax` violation. -/
theorem judgeResponse_incomplete_head (ctx : ResponseContext) (bs : Bytes)
    (h : readHead bs = none) :
    ∃ v ∈ judgeResponse ctx bs, v.requirement = Req.respSyntax := by
  unfold judgeResponse judgeResponse.go
  rw [h]
  exact ⟨violation Req.respSyntax "the response head is incomplete" "a complete head"
    (showBytes (bs.take 60)), by simp, rfl⟩

end RackProof.Rack
