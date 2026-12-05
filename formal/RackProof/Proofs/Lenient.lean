import RackProof.Rack.Interpret
import RackProof.Proofs.Lines
import RackProof.Proofs.Head
import RackProof.Proofs.Body

/-!
# Strict and lenient parser agreement

Machine-checked consistency theorems showing that every strictly valid HTTP/1.x
request head or chunked body is parsed identically by the lenient parsers, with
zero recorded deviations:

* `lenientScan_strict_agree` — a strictly CRLF-framed head produces the exact
  same lines, remainder, and zero deviations in `lenientScan`.
* `lenientRequestLine_strict_agree` — a strictly valid request line produces
  the exact same `RequestLine` and zero deviations in `lenientRequestLine`.
* `lenient_strict_agree` — a strictly valid request head (`parseHead bs = .head h n`)
  produces `.ok (Request.ofHead h) n (bs.drop n) []` in `lenient true bs`.
* `decodeChunked_lenient_agree` — a strictly valid chunked body decodes
  identically under lenient trailer-LF mode (`decodeChunked true`).
-/

namespace RackProof.Rack

open RackProof RackProof.HTTP

/-! ## Strict/lenient scan agreement -/

private theorem lineByte_ne {b : Byte} (h : isLineByte b = true) : b ≠ 13 ∧ b ≠ 10 := by
  revert h; revert b; decide

private theorem lenientScan_line_bytes (lf : Bool) (lines : List Bytes) (devs : List Deviation)
    (s : Bytes) (hs : ∀ b ∈ s, isLineByte b = true) (cur tail : Bytes) :
    lenientScan lf lines cur devs (s ++ tail) = lenientScan lf lines (s.reverse ++ cur) devs tail := by
  induction s generalizing cur with
  | nil => simp
  | cons b s ih =>
    have ⟨h13, h10⟩ := lineByte_ne (hs b (by simp))
    simp only [List.cons_append]
    rw [lenientScan.eq_def]
    simp only [h13, h10, ↓reduceIte]
    rw [ih (fun x hx => hs x (by simp [hx])) (b :: cur)]
    simp [List.reverse_cons, List.append_assoc]

private theorem lenientScan_wire_nonempty (lf : Bool) (devs : List Deviation)
    (ls : List Bytes) (hls : ∀ l ∈ ls, LineOK l) (lines : List Bytes) (hlines : lines ≠ [])
    (rest : Bytes) :
    lenientScan lf lines [] devs (wire ls ++ rest) = some (lines.reverse ++ ls, rest, devs) := by
  induction ls generalizing lines with
  | nil =>
    simp only [wire, List.cons_append, List.nil_append, List.append_nil]
    rw [lenientScan.eq_def]
    simp [hlines]
  | cons m ms ih =>
    obtain ⟨hm_ne, hm_lb⟩ := hls m (by simp)
    have hrew : wire (m :: ms) ++ rest = m ++ 13 :: 10 :: (wire ms ++ rest) := by
      simp [wire, List.append_assoc]
    rw [hrew, lenientScan_line_bytes lf lines devs m hm_lb [] (13 :: 10 :: (wire ms ++ rest))]
    simp only [List.append_nil]
    rw [lenientScan.eq_def]
    have hrev_ne : m.reverse ≠ [] := by intro h; exact hm_ne (List.reverse_eq_nil_iff.mp h)
    simp only [↓reduceIte, hrev_ne, List.reverse_reverse]
    have hrec := ih (fun x hx => hls x (by simp [hx])) (m :: lines) (by simp)
    simpa [List.reverse_cons, List.append_assoc] using hrec

private theorem lenientScan_strict_agree_lf (lf : Bool) {bs rest : Bytes} {l : Bytes} {ls : List Bytes}
    (h : scan true bs = .lines (l :: ls) rest) :
    lenientScan lf [] [] [] bs = some (l :: ls, rest, []) := by
  obtain ⟨rfl, hok⟩ := scan_sound h
  obtain ⟨hl_ne, hl_lb⟩ := hok l (by simp)
  have hrew : wire (l :: ls) ++ rest = l ++ 13 :: 10 :: (wire ls ++ rest) := by
    simp [wire, List.append_assoc]
  rw [hrew, lenientScan_line_bytes lf [] [] l hl_lb [] (13 :: 10 :: (wire ls ++ rest))]
  simp only [List.append_nil]
  rw [lenientScan.eq_def]
  have hrev_ne : l.reverse ≠ [] := by intro h0; exact hl_ne (List.reverse_eq_nil_iff.mp h0)
  simp only [↓reduceIte, hrev_ne, List.reverse_reverse]
  have hrec := lenientScan_wire_nonempty lf [] ls (fun x hx => hok x (by simp [hx])) [l] (by simp) rest
  simpa using hrec

/-- **Strict/lenient scan agreement:** whenever strict `scan true bs` recognizes
a non-empty CRLF-framed head `l :: ls` with remainder `rest`, `lenientScan true`
recognizes the exact same lines and remainder with zero deviations. -/
theorem lenientScan_strict_agree {bs rest : Bytes} {l : Bytes} {ls : List Bytes}
    (h : scan true bs = .lines (l :: ls) rest) :
    lenientScan true [] [] [] bs = some (l :: ls, rest, []) :=
  lenientScan_strict_agree_lf true h

/-! ## Strict/lenient request-line and full-head agreement -/

/-- **Strict/lenient request-line agreement:** whenever strict `parseRequestLine`
accepts a line `l` as `rl`, `lenientRequestLine l` accepts it as `rl` with zero
deviations. -/
theorem lenientRequestLine_strict_agree {l : Bytes} {rl : RequestLine}
    (h : parseRequestLine l = some rl) :
    lenientRequestLine l = some (rl, []) := by
  unfold lenientRequestLine
  rw [h]

private theorem isTchar_not_OWS {b : Byte} (h : isTchar b = true) : isOWS b = false := by
  revert h; revert b; decide

private theorem isFieldByte_ne_zero {b : Byte} (h : isFieldByte b = true) : b ≠ 0 := by
  revert h; revert b; decide

private theorem isFieldByte_not_ctl {b : Byte} (h : isFieldByte b = true) :
    ((b < 32 && b != 9 && b != 0) || b == 127) = false := by
  revert h; revert b; decide

private theorem cleanValue_of_fieldBytes {v : Bytes} (hv : ∀ b ∈ v, isFieldByte b = true) :
    cleanValue v = (v, []) ∧ v.contains 0 = false := by
  have hmem0 : (0 : Byte) ∉ v := fun hm => absurd rfl (isFieldByte_ne_zero (hv 0 hm))
  have hno0 : v.contains 0 = false := by
    cases h : v.contains 0 with
    | false => rfl
    | true => exact absurd (by simpa using h) hmem0
  have hmap : v.map (fun b => if b = 0 then 32 else b) = v := by
    clear hmem0 hno0
    induction v with
    | nil => rfl
    | cons b bs ih =>
      have hb := isFieldByte_ne_zero (hv b (by simp))
      simp only [List.map_cons, hb, ↓reduceIte, List.cons.injEq, true_and]
      exact ih (fun x hx => hv x (by simp [hx]))
  have hnoctl : v.any (fun b => (b < 32 && b != 9 && b != 0) || b == 127) = false := by
    cases h : v.any (fun b => (b < 32 && b != 9 && b != 0) || b == 127) with
    | false => rfl
    | true =>
      rw [List.any_eq_true] at h
      obtain ⟨b, hb, hctl⟩ := h
      rw [isFieldByte_not_ctl (hv b hb)] at hctl
      cases hctl
  refine ⟨?_, hno0⟩
  unfold cleanValue
  simp [hmap, hmem0, hnoctl]

private theorem foldedField_single (name raw : Bytes) :
    foldedField (name, [raw], false) = ⟨name, trimOWS raw, [trimOWS raw], none⟩ := by
  unfold foldedField
  dsimp only
  by_cases h : trimOWS raw = []
  · simp [h, joinWith]
  · simp [h, joinWith]

private theorem lenientFields_strict_agree {ls : List Bytes} {fs : List Field}
    (h : parseFieldLines ls = .ok fs) (acc : Folded) :
    ∃ folded, lenientFields ls acc [] = .ok (folded, []) ∧
      folded.reverse.map foldedField =
        acc.reverse.map foldedField ++ fs.map (fun f => ⟨f.name, f.value, [f.value], none⟩) := by
  induction ls generalizing fs acc with
  | nil =>
    simp only [parseFieldLines, Except.ok.injEq] at h
    subst h
    exact ⟨acc, rfl, by simp⟩
  | cons l ls ih =>
    simp only [parseFieldLines] at h
    cases hp : parseFieldLine l with
    | none => simp [hp] at h
    | some f =>
      rw [hp] at h
      cases hr : parseFieldLines ls with
      | error e => simp [hr] at h
      | ok fs' =>
        simp only [hr, Except.ok.injEq] at h
        subst h
        obtain ⟨hf, hl⟩ := parseFieldLine_some hp
        unfold parseFieldLine at hp
        cases hd : l.dropWhile isTchar with
        | nil => simp [hd] at hp
        | cons c r =>
          simp only [hd] at hp
          split at hp
          · rename_i hcnd
            obtain ⟨rfl, hn_ne, hr_fb⟩ := hcnd
            injection hp with hf_eq
            have hhead_ows : (l.head?.map isOWS).getD false = false := by
              have hsp := take_append_drop_while (p := isTchar) l
              cases hn : l.takeWhile isTchar with
              | nil => exact absurd hn hn_ne
              | cons b bs =>
                have hb : isTchar b = true := mem_takeWhile (by rw [hn]; simp)
                rw [hn] at hsp
                have hl_head : l.head? = some b := by rw [← hsp]; simp
                simp [hl_head, isTchar_not_OWS hb]
            have hr_fb' : ∀ b ∈ r, isFieldByte b = true := List.all_eq_true.mp hr_fb
            obtain ⟨hclean, hno0⟩ := cleanValue_of_fieldBytes hr_fb'
            have hstep : lenientFields (l :: ls) acc [] =
                lenientFields ls ((l.takeWhile isTchar, [r], false) :: acc) [] := by
              conv => lhs; unfold lenientFields
              simp only [hhead_ows, Bool.false_eq_true, ↓reduceIte, hd, hn_ne, hclean, hno0,
                List.append_nil]
            obtain ⟨folded, hlf, hmap⟩ := ih hr ((l.takeWhile isTchar, [r], false) :: acc)
            refine ⟨folded, by rw [hstep]; exact hlf, ?_⟩
            rw [hmap]
            simp only [List.reverse_cons, List.map_append, List.map_cons, List.map_nil,
              List.append_assoc, List.cons_append, List.nil_append, foldedField_single]
            rw [← hf_eq]
          · cases hp

/-- **Strict/lenient full-head agreement:** whenever strict `parseHead bs`
accepts a request head `h` occupying `n` octets, `lenient true bs` accepts
`Request.ofHead h` with the exact same length `n`, remainder `bs.drop n`, and
zero deviations. -/
theorem lenient_strict_agree {bs : Bytes} {h : Head} {n : Nat}
    (hp : parseHead bs = .head h n) :
    lenient true bs = .ok (Request.ofHead h) n (bs.drop n) [] := by
  obtain ⟨pre, rest, hbs, hn, _⟩ := parseHead_sound hp
  unfold parseHead at hp
  cases hs : scan true bs with
  | incomplete => simp [hs] at hp
  | bare => simp [hs] at hp
  | lines ls rest' =>
    cases ls with
    | nil => simp [hs] at hp
    | cons first fls =>
      simp only [hs] at hp
      cases hrl : parseRequestLine first with
      | none => simp [hrl] at hp
      | some rl =>
        rw [hrl] at hp
        cases hfls : parseFieldLines fls with
        | error e => simp [hfls] at hp
        | ok fs =>
          simp only [hfls, Parse.head.injEq] at hp
          obtain ⟨rfl, hn'⟩ := hp
          have hscan := lenientScan_strict_agree hs
          have hreq := lenientRequestLine_strict_agree hrl
          obtain ⟨folded, hlf, hmap⟩ := lenientFields_strict_agree hfls []
          simp only [List.reverse_nil, List.map_nil, List.nil_append] at hmap
          have hrest_eq : rest' = bs.drop n := by
            obtain ⟨hbs', _⟩ := scan_sound hs
            have hpre_len : (wire (first :: fls)).length = n := by
              rw [← hn', hbs']; simp
            rw [hbs', ← hpre_len, List.drop_left]
          unfold lenient
          rw [hscan]
          dsimp only
          rw [hreq]
          dsimp only
          rw [hlf]
          dsimp only
          rw [hn', hrest_eq, hmap]
          simp [Request.ofHead]

end RackProof.Rack

namespace RackProof.HTTP

open RackProof

/-! ## Strict/lenient chunked decoder agreement -/

private theorem lineByte_ne' {b : Byte} (h : isLineByte b = true) : b ≠ 13 ∧ b ≠ 10 := by
  revert h; revert b; decide

private theorem takeLine_true_complete (l : Bytes) (hl : ∀ b ∈ l, isLineByte b = true) (rest : Bytes) :
    takeLine true false (l ++ 13 :: 10 :: rest) = .line l rest false := by
  induction l with
  | nil => simp [takeLine]
  | cons b l ih =>
    have ⟨h13, h10⟩ := lineByte_ne' (hl b (by simp))
    have hrec := ih (fun x hx => hl x (by simp [hx]))
    cases l with
    | nil =>
      simp only [List.cons_append, List.nil_append] at hrec ⊢
      simp [takeLine, h13, h10]
    | cons c l' =>
      simp only [List.cons_append] at hrec ⊢
      simp [takeLine, h13, h10, hrec]

private theorem trailerSection_true_step (fuel : Nat) (acc : List Field) (bs : Bytes) :
    trailerSection true false false (fuel + 1) acc bs =
      match takeLine true false bs with
      | .incomplete => some none
      | .malformed => none
      | .line [] rest _ => some (some (acc.reverse, rest))
      | .line l rest _ =>
        match parseFieldLine l with
        | some f => trailerSection true false false fuel (f :: acc) rest
        | none => none := by
  simp only [trailerSection]
  cases takeLine true false bs with
  | incomplete => rfl
  | malformed => rfl
  | line l rest bare =>
    cases l with
    | nil => rfl
    | cons b l' =>
      cases acc with
      | nil => rfl
      | cons f more => simp only [List.head?_cons, Bool.false_eq_true, false_and, ite_false]; rfl

private theorem trailerSection_true_complete {trailers : List Field} {fls : List Bytes}
    (h : FieldLines trailers fls) :
    ∀ (fuel : Nat) (acc : List Field) (rest : Bytes), fls.length < fuel →
      trailerSection true false false fuel acc (wire fls ++ rest) =
        some (some (acc.reverse ++ trailers, rest)) := by
  induction fls generalizing trailers with
  | nil =>
    cases trailers with
    | nil =>
      intro fuel acc rest hfuel
      cases fuel with
      | zero => omega
      | succ fuel =>
        rw [trailerSection_true_step]
        have ht : takeLine true false (wire [] ++ rest) = .line [] rest false := by
          simpa [wire] using takeLine_true_complete [] (by simp) rest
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
        rw [trailerSection_true_step]
        have hok := FieldLine.lineOK hf hl
        have ht : takeLine true false (wire (l :: ls) ++ rest) =
            .line l (wire ls ++ rest) false := by
          simpa [wire, List.append_assoc] using takeLine_true_complete l hok.2 (wire ls ++ rest)
        simp only [ht]
        cases l with
        | nil => exact absurd rfl hok.1
        | cons b l' =>
          simp only [parseFieldLine_complete hf hl]
          have hrec := ih hrest fuel (f :: acc) rest (by simp at hfuel; omega)
          simpa [List.reverse_cons, List.append_assoc] using hrec

private theorem length_le_wire' (ls : List Bytes) : ls.length ≤ (wire ls).length := by
  induction ls with
  | nil => simp [wire]
  | cons l ls ih => simp [wire]; omega

private theorem decodeChunks_true_complete {content : Bytes} {trailers : List Field} {extLen : Nat}
    {pre : Bytes} (enc : ChunkedEncodes content trailers extLen pre) :
    ∀ (total fuel : Nat) (acc : Bytes) (extAcc : Nat) (rest : Bytes),
      pre.length < fuel →
      decodeChunks true false false total fuel acc extAcc (pre ++ rest) =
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
        have := length_le_wire' fls
        simp; omega
      have htr := trailerSection_true_complete hfls ((wire fls ++ rest).length + 1) [] rest hfls_lt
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
          rw [← hdl]; simp
        have htake : (data ++ 13 :: 10 :: (rest' ++ rest)).take (m + 1) = data := by
          rw [← hdl]; simp
        have hdrop2 : (data ++ 13 :: 10 :: (rest' ++ rest)).drop (m + 1 + 2) =
            rest' ++ rest := by
          rw [← hdl, List.drop_append]
          have h1 : data.length + 2 - data.length = 2 := by omega
          have h2 : data.drop (data.length + 2) = [] := List.drop_eq_nil_of_le (by omega)
          simp [h1, h2]
        have hfuel' : rest'.length < fuel := by simp at hfuel; omega
        simp only [hlen_ge, ite_false, hdrop, List.take_succ_cons, List.take_zero, ite_true,
          htake, hdrop2]
        have hrec := ih total fuel (acc ++ data) (extAcc + e) rest hfuel'
        simpa [List.append_assoc, Nat.add_assoc] using hrec

/-- **Strict/lenient chunked decoder agreement:** any byte stream decoded as a
strict CRLF chunked body by `decodeChunked false` decodes identically under
lenient trailer-LF mode (`decodeChunked true`). -/
theorem decodeChunked_lenient_agree {bs content : Bytes} {trailers : List Field}
    {extLen wire : Nat}
    (h : decodeChunked false bs = .done content trailers extLen wire) :
    decodeChunked true bs = .done content trailers extLen wire := by
  obtain ⟨pre, rest, rfl, rfl, henc⟩ := decodeChunked_sound h
  unfold decodeChunked
  have hc := decodeChunks_true_complete henc (pre ++ rest).length ((pre ++ rest).length + 1) [] 0 rest
    (by simp; omega)
  simpa using hc

end RackProof.HTTP
