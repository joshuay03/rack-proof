import RackProof.Rack.Interpret
import RackProof.Proofs.Grammar
import RackProof.Proofs.Head

/-!
# URI, host, and decimal sub-parsers

Machine-checked specifications for the sub-parsers in `RackProof.Rack.Interpret`:

* `decimal?` — soundness, completeness, and round-trip with `decimalText`.
* `validPct` — equivalence to every `%` being followed by two hexadecimal digits (RFC 3986 §2.1).
* `isH16` — equivalence to `1*4HEXDIG` (RFC 3986 §3.2.2).
* `isDecOctet` — equivalence to `0..255` without leading zeros, and to the 5-branch ABNF of RFC 3986 §3.2.2.
* `isIPv4` — equivalence to four dot-separated `dec-octet`s (RFC 3986 §3.2.2).
* `isRegName` — characterization against `*( unreserved / pct-encoded / sub-delims )` (RFC 3986 §3.2.2).
* `originParts` — soundness and completeness for `origin-form = absolute-path [ "?" query ]` (RFC 9112 §3.2.1).
-/

namespace RackProof.Rack

open RackProof RackProof.HTTP

/-! ## Hexadecimal digits and `validPct` -/

theorem isHex_eq_isHexDigit (b : Byte) : isHex b = isHexDigit b := by
  revert b; decide

theorem isHex_pct : isHex 37 = false := by decide

private theorem validPct_cons (x : Byte) (xs : Bytes) :
    validPct (x :: xs) =
      if x = 37 then
        match xs with
        | h1 :: h2 :: rest' => isHex h1 && isHex h2 && validPct rest'
        | _ => false
      else validPct xs := by
  cases xs with
  | nil => simp [validPct]
  | cons h1 r =>
    cases r with
    | nil => simp [validPct]
    | cons h2 rest' => simp [validPct]

theorem validPct_append_nonHex {a b : Bytes} {sep : Byte} (hs : sep ≠ 37) (hnh : isHex sep = false) :
    validPct (a ++ sep :: b) = (validPct a && validPct b) := by
  match a with
  | [] =>
    simp only [List.nil_append]
    rw [validPct_cons sep b]
    simp [hs, validPct]
  | [x] =>
    by_cases hx : x = 37
    · subst hx
      simp only [List.singleton_append]
      rw [validPct_cons 37 (sep :: b), validPct_cons 37 []]
      cases b <;> simp [hnh]
    · simp only [List.singleton_append]
      rw [validPct_cons x (sep :: b), validPct_cons sep b, validPct_cons x []]
      simp [hx, hs, validPct]
  | x :: y :: rest =>
    by_cases hx : x = 37
    · subst hx
      cases rest with
      | nil =>
        simp only [List.cons_append, List.nil_append]
        rw [validPct_cons 37 (y :: sep :: b), validPct_cons 37 [y]]
        simp [hnh]
      | cons z rest' =>
        simp only [List.cons_append]
        rw [validPct_cons 37 (y :: z :: (rest' ++ sep :: b)), validPct_cons 37 (y :: z :: rest')]
        simp only [↓reduceIte]
        rw [validPct_append_nonHex (a := rest') hs hnh]
        cases isHex y <;> cases isHex z <;> simp
    · simp only [List.cons_append]
      rw [validPct_cons x (y :: (rest ++ sep :: b)), validPct_cons x (y :: rest)]
      simp only [hx, ↓reduceIte]
      exact validPct_append_nonHex (a := y :: rest) hs hnh

/-- **RFC 3986 §2.1 `pct-encoded`:** `validPct bs = true` if and only if every
`%` octet in `bs` is followed by two hexadecimal digits. -/
theorem validPct_iff (bs : Bytes) :
    validPct bs = true ↔
      ∀ i (hi : i < bs.length), bs[i] = 37 →
        ∃ (h1 : i + 1 < bs.length) (h2 : i + 2 < bs.length),
          isHex bs[i + 1] = true ∧ isHex bs[i + 2] = true := by
  match bs with
  | [] => simp [validPct]
  | [x] =>
    by_cases hx : x = 37
    · subst hx
      simp only [validPct, ↓reduceIte, Bool.false_eq_true, false_iff]
      intro h
      obtain ⟨h1, _⟩ := h 0 (by simp) rfl
      simp at h1
    · simp only [validPct, hx, ↓reduceIte, true_iff]
      intro i hi h37
      have : i = 0 := by simp at hi; omega
      subst this; exact absurd h37 hx
  | [x, y] =>
    by_cases hx : x = 37
    · subst hx
      simp only [validPct, ↓reduceIte, Bool.false_eq_true, false_iff]
      intro h
      obtain ⟨_, h2, _⟩ := h 0 (by simp) rfl
      simp at h2
    · by_cases hy : y = 37
      · subst hy
        simp only [validPct, hx, ↓reduceIte, Bool.false_eq_true, false_iff]
        intro h
        obtain ⟨h1, _⟩ := h 1 (by simp) rfl
        simp at h1
      · simp only [validPct, hx, hy, ↓reduceIte, true_iff]
        intro i hi h37
        match i with
        | 0 => exact absurd h37 hx
        | 1 => exact absurd h37 hy
        | j + 2 => simp at hi; omega
  | x :: y :: z :: rest =>
    by_cases hx : x = 37
    · subst hx
      simp only [validPct, ↓reduceIte, Bool.and_eq_true]
      rw [validPct_iff rest]
      constructor
      · rintro ⟨⟨hy, hz⟩, hr⟩ i hi h37
        match i with
        | 0 => exact ⟨by simp, by simp, hy, hz⟩
        | 1 =>
          simp at h37; subst h37
          exact absurd hy (by rw [isHex_pct]; decide)
        | 2 =>
          simp at h37; subst h37
          exact absurd hz (by rw [isHex_pct]; decide)
        | j + 3 =>
          have hj : j < rest.length := by simp at hi; omega
          obtain ⟨h1, h2, hh1, hh2⟩ := hr j hj (by simpa using h37)
          exact ⟨by simp; omega, by simp; omega, by simpa using hh1, by simpa using hh2⟩
      · intro h
        obtain ⟨_, _, hy, hz⟩ := h 0 (by simp) rfl
        refine ⟨⟨by simpa using hy, by simpa using hz⟩, ?_⟩
        intro j hj h37
        obtain ⟨h1, h2, hh1, hh2⟩ := h (j + 3) (by simp; omega) (by simpa using h37)
        exact ⟨by simp at h1; omega, by simp at h2; omega, by simpa using hh1, by simpa using hh2⟩
    · simp only [validPct, hx, ↓reduceIte]
      rw [validPct_iff (y :: z :: rest)]
      constructor
      · intro hr i hi h37
        cases i with
        | zero => exact absurd h37 hx
        | succ j =>
          have hj : j < (y :: z :: rest).length := by simp at hi ⊢; omega
          obtain ⟨h1, h2, hh1, hh2⟩ := hr j hj (by simpa using h37)
          exact ⟨by simp at h1 ⊢; omega, by simp at h2 ⊢; omega, by simpa using hh1, by simpa using hh2⟩
      · intro h j hj h37
        obtain ⟨h1, h2, hh1, hh2⟩ := h (j + 1) (by simp at hj ⊢; omega) (by simpa using h37)
        exact ⟨by simp at h1 ⊢; omega, by simp at h2 ⊢; omega, by simpa using hh1, by simpa using hh2⟩

/-! ## Decimal numbers (`decimal?` and `decimalText`) -/

/-- **Soundness and completeness of `decimal?`:** `decimal? bs = some n` iff
`bs` is a non-empty sequence of ASCII digits whose base-10 value is `n`. -/
theorem decimal_iff (bs : Bytes) (n : Nat) :
    decimal? bs = some n ↔
      bs ≠ [] ∧ (∀ b ∈ bs, isDigit b = true) ∧
        bs.foldl (fun acc b => acc * 10 + (b.toNat - 48)) 0 = n := by
  unfold decimal?
  constructor
  · intro h
    split at h
    · rename_i hc
      injection h with hv
      exact ⟨hc.1, List.all_eq_true.mp hc.2, hv⟩
    · simp at h
  · rintro ⟨hne, hall, hv⟩
    have hc : bs ≠ [] ∧ bs.all isDigit = true := ⟨hne, List.all_eq_true.mpr hall⟩
    simp [hc, hv]

theorem decimal?_foldl_shift (bs : Bytes) (acc : Nat) :
    bs.foldl (fun a b => a * 10 + (b.toNat - 48)) acc =
      acc * 10 ^ bs.length + bs.foldl (fun a b => a * 10 + (b.toNat - 48)) 0 := by
  induction bs generalizing acc with
  | nil => simp
  | cons b bs ih =>
    simp only [List.foldl_cons, List.length_cons, Nat.zero_mul, Nat.zero_add]
    rw [ih (acc * 10 + (b.toNat - 48)), ih (b.toNat - 48)]
    rw [Nat.pow_succ, Nat.add_mul, Nat.add_assoc]
    have hmul : acc * 10 * 10 ^ bs.length = acc * (10 ^ bs.length * 10) := by
      rw [Nat.mul_assoc, Nat.mul_comm 10 (10 ^ bs.length)]
    rw [hmul]

theorem decimal?_foldl_append (a b : Bytes) :
    (a ++ b).foldl (fun acc x => acc * 10 + (x.toNat - 48)) 0 =
      a.foldl (fun acc x => acc * 10 + (x.toNat - 48)) 0 * 10 ^ b.length +
        b.foldl (fun acc x => acc * 10 + (x.toNat - 48)) 0 := by
  rw [List.foldl_append, decimal?_foldl_shift]

private theorem byteArray_toList_loop (ba : ByteArray) (i : Nat) (acc : List UInt8) :
    ByteArray.toList.loop ba i acc = acc.reverse ++ ba.data.toList.drop i := by
  fun_induction ByteArray.toList.loop ba i acc with
  | case1 i acc h ih =>
    rw [ih]
    have hlt : i < ba.data.size := h
    have hget : ba.get! i = ba.data[i] := by
      unfold ByteArray.get!
      exact getElem!_pos ba.data i hlt
    rw [hget]
    have hdrop : ba.data.toList.drop i = ba.data[i] :: ba.data.toList.drop (i + 1) := by
      have : i < ba.data.toList.length := by simpa using hlt
      rw [← List.getElem_cons_drop this]
      simp
    rw [hdrop]
    simp [List.append_assoc]
  | case2 i acc h =>
    have hge : ba.data.toList.length ≤ i := by
      rw [Array.length_toList]
      exact Nat.le_of_not_lt h
    simp [List.drop_eq_nil_of_le hge]

private theorem list_toByteArray_loop (bs : List UInt8) (acc : ByteArray) :
    (List.toByteArray.loop bs acc).data.toList = acc.data.toList ++ bs := by
  induction bs generalizing acc with
  | nil => simp [List.toByteArray.loop]
  | cons b bs ih =>
    simp only [List.toByteArray.loop]
    rw [ih]
    simp [ByteArray.push, List.append_assoc]

private theorem toByteArray_toList (bs : List UInt8) : bs.toByteArray.toList = bs := by
  unfold ByteArray.toList List.toByteArray
  rw [byteArray_toList_loop, list_toByteArray_loop]
  have hemp : ByteArray.empty.data.toList = [] := rfl
  rw [hemp]
  simp

private theorem utf8EncodeChar_ascii {c : Char} (hc : c.toNat < 128) :
    String.utf8EncodeChar c = [UInt8.ofNat c.toNat] := by
  unfold String.utf8EncodeChar
  have hle : c.val.toNat ≤ 127 := by
    have : c.val.toNat = c.toNat := rfl
    omega
  simp only [hle, ↓reduceIte]
  rfl

private theorem ofList_toUTF8_ascii {cs : List Char} (hcs : ∀ c ∈ cs, c.toNat < 128) :
    (String.ofList cs).toUTF8.toList = cs.map (fun c => UInt8.ofNat c.toNat) := by
  unfold String.toUTF8
  rw [String.toByteArray_ofList]
  unfold List.utf8Encode
  rw [toByteArray_toList]
  induction cs with
  | nil => rfl
  | cons c cs ih =>
    simp only [List.flatMap_cons, List.map_cons]
    rw [utf8EncodeChar_ascii (hcs c (by simp)), ih (fun x hx => hcs x (by simp [hx]))]
    rfl

private theorem toDigitsCore_spec (fuel n : Nat) (ds : List Char) (hfuel : n < fuel)
    (hds : ∀ c ∈ ds, isDigit (UInt8.ofNat c.toNat) = true ∧ c.toNat < 128) :
    let cs := Nat.toDigitsCore 10 fuel n ds
    cs ≠ [] ∧ (∀ c ∈ cs, isDigit (UInt8.ofNat c.toNat) = true ∧ c.toNat < 128) ∧
      (cs.map (fun c => UInt8.ofNat c.toNat)).foldl (fun acc b => acc * 10 + (b.toNat - 48)) 0 =
        n * 10 ^ ds.length + (ds.map (fun c => UInt8.ofNat c.toNat)).foldl (fun acc b => acc * 10 + (b.toNat - 48)) 0 := by
  induction fuel generalizing n ds with
  | zero => omega
  | succ f ih =>
    unfold Nat.toDigitsCore
    have hd_lt : n % 10 < 10 := Nat.mod_lt n (by omega)
    have hch : isDigit (UInt8.ofNat (Nat.digitChar (n % 10)).toNat) = true ∧ (Nat.digitChar (n % 10)).toNat < 128 := by
      have : ∀ k < 10, isDigit (UInt8.ofNat (Nat.digitChar k).toNat) = true ∧ (Nat.digitChar k).toNat < 128 := by decide
      exact this (n % 10) hd_lt
    have hch_val : (UInt8.ofNat (Nat.digitChar (n % 10)).toNat).toNat - 48 = n % 10 := by
      have : ∀ k < 10, (UInt8.ofNat (Nat.digitChar k).toNat).toNat - 48 = k := by decide
      exact this (n % 10) hd_lt
    dsimp only
    split
    · rename_i hdiv
      have hmod : n % 10 = n := Nat.mod_eq_of_lt (by omega)
      refine ⟨by simp, ?_, ?_⟩
      · intro c hc
        simp only [List.mem_cons] at hc
        rcases hc with rfl | hc
        · exact hch
        · exact hds c hc
      · simp only [List.map_cons, List.foldl_cons, Nat.zero_mul, Nat.zero_add]
        rw [decimal?_foldl_shift, hch_val, hmod, List.length_map]
    · rename_i hdiv
      have hlt : n / 10 < f := by omega
      have hds' : ∀ c ∈ Nat.digitChar (n % 10) :: ds, isDigit (UInt8.ofNat c.toNat) = true ∧ c.toNat < 128 := by
        intro c hc
        simp only [List.mem_cons] at hc
        rcases hc with rfl | hc
        · exact hch
        · exact hds c hc
      obtain ⟨hne, hall, hval⟩ := ih (n / 10) (Nat.digitChar (n % 10) :: ds) hlt hds'
      refine ⟨hne, hall, ?_⟩
      rw [hval]
      simp only [List.length_cons, List.map_cons, List.foldl_cons, Nat.zero_mul, Nat.zero_add]
      rw [decimal?_foldl_shift, hch_val, List.length_map]
      rw [Nat.pow_succ, Nat.mul_comm (10 ^ ds.length) 10, ← Nat.mul_assoc, ← Nat.add_assoc, ← Nat.add_mul]
      have hdivmod : n / 10 * 10 + n % 10 = n := by omega
      rw [hdivmod]

/-- **Round-trip of `decimal?` and `decimalText`:** rendering any natural number
as decimal ASCII octets and parsing it back recovers the exact number. -/
theorem decimal_decimalText (n : Nat) : decimal? (decimalText n) = some n := by
  obtain ⟨hne, hall, hval⟩ := toDigitsCore_spec (n + 1) n [] (by omega) (by simp)
  have hstr : toString n = String.ofList (Nat.toDigitsCore 10 (n + 1) n []) := by
    simp [toString, Nat.repr, Nat.toDigits]
  unfold decimalText ascii
  rw [hstr, ofList_toUTF8_ascii (fun c hc => (hall c hc).2), decimal_iff]
  refine ⟨by simp [hne], ?_, ?_⟩
  · intro b hb
    simp only [List.mem_map] at hb
    obtain ⟨c, hc, rfl⟩ := hb
    exact (hall c hc).1
  · simpa using hval

/-! ## `isH16` (RFC 3986 §3.2.2) -/

/-- **RFC 3986 §3.2.2 `h16 = 1*4HEXDIG`:** `isH16 g = true` iff `g` consists of
1 to 4 hexadecimal digits. -/
theorem isH16_iff (g : Bytes) :
    isH16 g = true ↔ 1 ≤ g.length ∧ g.length ≤ 4 ∧ ∀ b ∈ g, isHexDigit b = true := by
  unfold isH16
  simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true, isHex_eq_isHexDigit]
  exact ⟨fun ⟨⟨h1, h4⟩, hall⟩ => ⟨h1, h4, hall⟩, fun ⟨h1, h4, hall⟩ => ⟨⟨h1, h4⟩, hall⟩⟩

/-! ## `isDecOctet` (RFC 3986 §3.2.2) -/

private theorem digit_nonzero_ge_1 {b : Byte} (h : isDigit b = true) (hne : b ≠ 48) :
    1 ≤ b.toNat - 48 := by
  rw [isDigit_abnf] at h
  have : b.toNat ≠ 48 := fun heq => hne (UInt8.toNat_inj.mp heq)
  omega

private theorem foldl_ge_of_head_pos {a : Byte} {bs : Bytes} (ha : isDigit a = true) (hne : a ≠ 48) :
    10 ^ bs.length ≤ (a :: bs).foldl (fun acc b => acc * 10 + (b.toNat - 48)) 0 := by
  simp only [List.foldl_cons, Nat.zero_mul, Nat.zero_add]
  rw [decimal?_foldl_shift]
  have h1 := digit_nonzero_ge_1 ha hne
  have h2 : 1 * 10 ^ bs.length ≤ (a.toNat - 48) * 10 ^ bs.length := Nat.mul_le_mul_right _ h1
  omega

/-- **Semantic characterization of `isDecOctet`:** `g` is a `dec-octet` iff it
parses as a decimal number `n ≤ 255` with no leading zero (except `"0"` itself). -/
theorem isDecOctet_iff (g : Bytes) :
    isDecOctet g = true ↔
      ∃ n, decimal? g = some n ∧ n ≤ 255 ∧ (g.length = 1 ∨ g.head? ≠ some 48) := by
  unfold isDecOctet
  constructor
  · intro h
    simp only [Bool.and_eq_true, Bool.or_eq_true, decide_eq_true_eq, List.all_eq_true] at h
    rcases h with ⟨⟨⟨⟨_, _⟩, _⟩, hlead⟩, hany⟩
    cases hd : decimal? g with
    | none => simp [hd] at hany
    | some n =>
      simp only [hd, Option.any_some, decide_eq_true_eq] at hany
      exact ⟨n, rfl, hany, hlead⟩
  · rintro ⟨n, hd, hle, hlead⟩
    rw [decimal_iff] at hd
    rcases hd with ⟨hne, hall, hval⟩
    have h1 : 1 ≤ g.length := by
      cases g with
      | nil => exact absurd rfl hne
      | cons _ _ => simp
    have h3 : g.length ≤ 3 := by
      cases g with
      | nil => exact absurd rfl hne
      | cons a rest =>
        cases hlead with
        | inl hlen => omega
        | inr hnz =>
          simp only [List.head?, ne_eq, Option.some.injEq] at hnz
          have hge := foldl_ge_of_head_pos (bs := rest) (hall a (by simp)) hnz
          rw [hval] at hge
          apply Nat.le_of_not_lt
          intro hgt
          have hrl : 3 ≤ rest.length := by simp at hgt; omega
          have hpow : 10 ^ 3 ≤ 10 ^ rest.length := Nat.pow_le_pow_right (by omega) hrl
          omega
    have hdec : decimal? g = some n := (decimal_iff g n).mpr ⟨hne, hall, hval⟩
    simp only [Bool.and_eq_true, Bool.or_eq_true, decide_eq_true_eq, List.all_eq_true, hdec,
      Option.any_some]
    exact ⟨⟨⟨⟨h1, h3⟩, hall⟩, hlead⟩, hle⟩

/-- **RFC 3986 §3.2.2 `dec-octet` ABNF:** `isDecOctet` matches the exact
5-alternative ABNF rule (`0-9`, `10-99`, `100-199`, `200-249`, `250-255`). -/
theorem isDecOctet_abnf (g : Bytes) :
    isDecOctet g = true ↔
      (∃ a, g = [a] ∧ 0x30 ≤ a.toNat ∧ a.toNat ≤ 0x39) ∨
      (∃ a b, g = [a, b] ∧ 0x31 ≤ a.toNat ∧ a.toNat ≤ 0x39 ∧ 0x30 ≤ b.toNat ∧ b.toNat ≤ 0x39) ∨
      (∃ b c, g = [0x31, b, c] ∧ 0x30 ≤ b.toNat ∧ b.toNat ≤ 0x39 ∧ 0x30 ≤ c.toNat ∧ c.toNat ≤ 0x39) ∨
      (∃ b c, g = [0x32, b, c] ∧ 0x30 ≤ b.toNat ∧ b.toNat ≤ 0x34 ∧ 0x30 ≤ c.toNat ∧ c.toNat ≤ 0x39) ∨
      (∃ c, g = [0x32, 0x35, c] ∧ 0x30 ≤ c.toNat ∧ c.toNat ≤ 0x35) := by
  match g with
  | [] => simp [isDecOctet]
  | [a] =>
    have h : isDecOctet [a] = true ↔ 0x30 ≤ a.toNat ∧ a.toNat ≤ 0x39 := by revert a; decide
    rw [h]; simp
  | [a, b] =>
    simp only [isDecOctet_iff, decimal_iff, List.head?, ne_eq, Option.some.injEq,
      List.length_cons, List.length_nil, List.mem_cons, List.not_mem_nil, or_false,
      List.foldl_cons, List.foldl_nil, Nat.zero_mul, Nat.zero_add,
      List.cons.injEq, and_true, reduceCtorEq]
    constructor
    · rintro ⟨n, ⟨_, hall, hval⟩, _, hne⟩
      have ha := (isDigit_abnf a).mp (hall a (Or.inl rfl))
      have hb := (isDigit_abnf b).mp (hall b (Or.inr rfl))
      have hne' : a.toNat ≠ 48 := fun heq => (hne.resolve_left (by omega)) (UInt8.toNat_inj.mp heq)
      exact Or.inr (Or.inl ⟨a, b, ⟨rfl, rfl⟩, by omega, ha.2, hb.1, hb.2⟩)
    · rintro (⟨_, h, _⟩ | ⟨a', b', ⟨rfl, rfl⟩, ha1, ha2, hb1, hb2⟩ | ⟨_, _, h, _⟩ | ⟨_, _, h, _⟩ | ⟨_, h, _⟩)
      · exact absurd h.2 (by simp)
      · have h48 : (48 : Byte).toNat = 48 := rfl
        refine ⟨_, ⟨by simp, ?_, rfl⟩, by omega, Or.inr (fun heq => by have := congrArg UInt8.toNat heq; omega)⟩
        rintro x (rfl | rfl)
        · exact (isDigit_abnf _).mpr ⟨by omega, ha2⟩
        · exact (isDigit_abnf _).mpr ⟨hb1, hb2⟩
      · exact absurd h.2.2 (by simp)
      · exact absurd h.2.2 (by simp)
      · exact absurd h.2.2 (by simp)
  | [a, b, c] =>
    simp only [isDecOctet_iff, decimal_iff, List.head?, ne_eq, Option.some.injEq,
      List.length_cons, List.length_nil, List.mem_cons, List.not_mem_nil, or_false,
      List.foldl_cons, List.foldl_nil, Nat.zero_mul, Nat.zero_add,
      List.cons.injEq, and_true, reduceCtorEq]
    constructor
    · rintro ⟨n, ⟨_, hall, hval⟩, hle, hne⟩
      have ha := (isDigit_abnf a).mp (hall a (Or.inl rfl))
      have hb := (isDigit_abnf b).mp (hall b (Or.inr (Or.inl rfl)))
      have hc := (isDigit_abnf c).mp (hall c (Or.inr (Or.inr rfl)))
      have hne' : a.toNat ≠ 48 := fun heq => (hne.resolve_left (by omega)) (UInt8.toNat_inj.mp heq)
      have hval' : (a.toNat - 48) * 100 + (b.toNat - 48) * 10 + (c.toNat - 48) ≤ 255 := by omega
      by_cases ha1 : a.toNat = 0x31
      · exact Or.inr (Or.inr (Or.inl ⟨b, c, ⟨UInt8.toNat_inj.mp ha1, rfl, rfl⟩, hb.1, hb.2, hc.1, hc.2⟩))
      · have ha2 : a.toNat = 0x32 := by omega
        by_cases hb5 : b.toNat = 0x35
        · exact Or.inr (Or.inr (Or.inr (Or.inr ⟨c, ⟨UInt8.toNat_inj.mp ha2, UInt8.toNat_inj.mp hb5, rfl⟩, hc.1, by omega⟩)))
        · exact Or.inr (Or.inr (Or.inr (Or.inl ⟨b, c, ⟨UInt8.toNat_inj.mp ha2, rfl, rfl⟩, hb.1, by omega, hc.1, hc.2⟩)))
    · rintro (⟨_, h, _⟩ | ⟨_, _, h, _⟩ |
              ⟨b', c', ⟨rfl, rfl, rfl⟩, hb1, hb2, hc1, hc2⟩ |
              ⟨b', c', ⟨rfl, rfl, rfl⟩, hb1, hb2, hc1, hc2⟩ |
              ⟨c', ⟨rfl, rfl, rfl⟩, hc1, hc2⟩)
      · exact absurd h.2 (by simp)
      · exact absurd h.2.2 (by simp)
      · have h49 : (0x31 : Byte).toNat = 49 := rfl
        refine ⟨_, ⟨by simp, ?_, rfl⟩, by omega, Or.inr (by decide)⟩
        rintro x (rfl | rfl | rfl)
        · decide
        · exact (isDigit_abnf _).mpr ⟨hb1, hb2⟩
        · exact (isDigit_abnf _).mpr ⟨hc1, hc2⟩
      · have h50 : (0x32 : Byte).toNat = 50 := rfl
        refine ⟨_, ⟨by simp, ?_, rfl⟩, by omega, Or.inr (by decide)⟩
        rintro x (rfl | rfl | rfl)
        · decide
        · exact (isDigit_abnf _).mpr ⟨hb1, by omega⟩
        · exact (isDigit_abnf _).mpr ⟨hc1, hc2⟩
      · have h50 : (0x32 : Byte).toNat = 50 := rfl
        have h53 : (0x35 : Byte).toNat = 53 := rfl
        refine ⟨_, ⟨by simp, ?_, rfl⟩, by omega, Or.inr (by decide)⟩
        rintro x (rfl | rfl | rfl)
        · decide
        · decide
        · exact (isDigit_abnf _).mpr ⟨hc1, by omega⟩
  | _ :: _ :: _ :: _ :: _ =>
    simp [isDecOctet]

/-! ## `splitAt` and `isIPv4` (RFC 3986 §3.2.2) -/

private def splitAtStep (sep : Byte) (acc : List Bytes × Bytes) (b : Byte) : List Bytes × Bytes :=
  if b = sep then (acc.2.reverse :: acc.1, []) else (acc.1, b :: acc.2)

private theorem splitAt_eq_foldl (sep : Byte) (bs : Bytes) :
    splitAt sep bs =
      let (ps, cur) := bs.foldl (splitAtStep sep) ([], [])
      (cur.reverse :: ps).reverse := rfl

private theorem foldl_splitAtStep_shift (sep : Byte) (bs : Bytes) (ps : List Bytes) (cur : Bytes) :
    let (ps', cur') := bs.foldl (splitAtStep sep) (ps, cur)
    (cur'.reverse :: ps').reverse =
      match (bs.foldl (splitAtStep sep) ([], [])) with
      | (ps0, cur0) =>
        match (cur0.reverse :: ps0).reverse with
        | [] => ps.reverse ++ [cur.reverse]
        | first :: rest => ps.reverse ++ (cur.reverse ++ first) :: rest := by
  induction bs generalizing ps cur with
  | nil => simp
  | cons b bs ih =>
    simp only [List.foldl_cons, splitAtStep]
    by_cases hb : b = sep
    · subst hb
      simp only [↓reduceIte, List.reverse_nil]
      have h1 := ih (cur.reverse :: ps) []
      have h2 := ih [[]] []
      dsimp only at h1 h2 ⊢
      rw [h1, h2]
      cases ((bs.foldl (splitAtStep b) ([], [])).2.reverse ::
          (bs.foldl (splitAtStep b) ([], [])).1).reverse with
      | nil => simp
      | cons first rest => simp
    · simp only [hb, ↓reduceIte]
      have h1 := ih ps (b :: cur)
      have h2 := ih [] [b]
      dsimp only at h1 h2 ⊢
      rw [h1, h2]
      cases ((bs.foldl (splitAtStep sep) ([], [])).2.reverse ::
          (bs.foldl (splitAtStep sep) ([], [])).1).reverse with
      | nil => simp
      | cons first rest => simp

theorem splitAt_nil (sep : Byte) : splitAt sep [] = [[]] := rfl

theorem splitAt_cons_sep (sep : Byte) (bs : Bytes) :
    splitAt sep (sep :: bs) = [] :: splitAt sep bs := by
  rw [splitAt_eq_foldl, splitAt_eq_foldl]
  simp only [List.foldl_cons, splitAtStep, ↓reduceIte, List.reverse_nil]
  have h := foldl_splitAtStep_shift sep bs [[]] []
  dsimp only at h
  rw [h]
  cases h2 : ((bs.foldl (splitAtStep sep) ([], [])).2.reverse ::
      (bs.foldl (splitAtStep sep) ([], [])).1).reverse with
  | nil => simp at h2
  | cons first rest => simp

theorem splitAt_cons_ne (sep b : Byte) (bs : Bytes) (hne : b ≠ sep) :
    splitAt sep (b :: bs) =
      match splitAt sep bs with
      | [] => [[b]]
      | first :: rest => (b :: first) :: rest := by
  rw [splitAt_eq_foldl, splitAt_eq_foldl]
  simp only [List.foldl_cons, splitAtStep, hne, ↓reduceIte]
  have h := foldl_splitAtStep_shift sep bs [] [b]
  dsimp only at h
  rw [h]
  cases ((bs.foldl (splitAtStep sep) ([], [])).2.reverse ::
      (bs.foldl (splitAtStep sep) ([], [])).1).reverse <;> simp

theorem splitAt_ne_nil (sep : Byte) (bs : Bytes) : splitAt sep bs ≠ [] := by
  rw [splitAt_eq_foldl]
  simp

theorem splitAt_no_sep (sep : Byte) (bs : Bytes) :
    ∀ p ∈ splitAt sep bs, sep ∉ p := by
  induction bs with
  | nil => simp [splitAt_nil]
  | cons b bs ih =>
    by_cases hb : b = sep
    · subst hb
      rw [splitAt_cons_sep]
      intro p hp
      simp only [List.mem_cons] at hp
      rcases hp with rfl | hp
      · simp
      · exact ih p hp
    · rw [splitAt_cons_ne sep b bs hb]
      cases h : splitAt sep bs with
      | nil => exact absurd h (splitAt_ne_nil sep bs)
      | cons first rest =>
        intro p hp
        simp only [List.mem_cons] at hp
        rcases hp with rfl | hp
        · simp only [List.mem_cons, not_or]
          exact ⟨Ne.symm hb, ih first (by rw [h]; simp)⟩
        · exact ih p (by rw [h]; simp [hp])

theorem splitAt_append_sep {sep : Byte} {a b : Bytes} (ha : sep ∉ a) :
    splitAt sep (a ++ sep :: b) = a :: splitAt sep b := by
  induction a with
  | nil => simpa using splitAt_cons_sep sep b
  | cons x a ih =>
    simp only [List.mem_cons, not_or] at ha
    simp only [List.cons_append]
    rw [splitAt_cons_ne sep x _ (Ne.symm ha.1), ih ha.2]

theorem splitAt_of_no_sep {sep : Byte} {a : Bytes} (ha : sep ∉ a) :
    splitAt sep a = [a] := by
  induction a with
  | nil => rfl
  | cons x a ih =>
    simp only [List.mem_cons, not_or] at ha
    rw [splitAt_cons_ne sep x a (Ne.symm ha.1), ih ha.2]

theorem joinWith_splitAt (sep : Byte) (bs : Bytes) :
    joinWith [sep] (splitAt sep bs) = bs := by
  induction bs with
  | nil => rfl
  | cons b bs ih =>
    by_cases hb : b = sep
    · subst hb
      rw [splitAt_cons_sep]
      cases h : splitAt b bs with
      | nil => exact absurd h (splitAt_ne_nil b bs)
      | cons first rest =>
        rw [h] at ih
        simp [joinWith, ih]
    · rw [splitAt_cons_ne sep b bs hb]
      cases h : splitAt sep bs with
      | nil => exact absurd h (splitAt_ne_nil sep bs)
      | cons first rest =>
        rw [h] at ih
        cases rest with
        | nil => simp [joinWith] at ih ⊢; exact ih
        | cons second rest' =>
          simp only [joinWith, List.cons_append] at ih ⊢
          rw [ih]

private theorem isDecOctet_no_dot {g : Bytes} (h : isDecOctet g = true) : (46 : Byte) ∉ g := by
  intro hmem
  rw [isDecOctet_iff] at h
  obtain ⟨_, hd, _, _⟩ := h
  rw [decimal_iff] at hd
  have hdig := hd.2.1 46 hmem
  have : isDigit 46 = false := by decide
  rw [this] at hdig; contradiction

/-- **RFC 3986 §3.2.2 `IPv4address`:** `isIPv4 bs = true` iff `bs` is four
`dec-octet`s separated by `.` (`0x2E`). -/
theorem isIPv4_iff (bs : Bytes) :
    isIPv4 bs = true ↔
      ∃ a b c d, isDecOctet a = true ∧ isDecOctet b = true ∧ isDecOctet c = true ∧ isDecOctet d = true ∧
        bs = a ++ [46] ++ b ++ [46] ++ c ++ [46] ++ d := by
  unfold isIPv4
  constructor
  · intro h
    simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true] at h
    rcases h with ⟨hlen, hall⟩
    have hj := joinWith_splitAt 46 bs
    cases hsp : splitAt 46 bs with
    | nil => simp [hsp] at hlen
    | cons a r1 =>
      cases r1 with
      | nil => simp [hsp] at hlen
      | cons b r2 =>
        cases r2 with
        | nil => simp [hsp] at hlen
        | cons c r3 =>
          cases r3 with
          | nil => simp [hsp] at hlen
          | cons d r4 =>
            cases r4 with
            | cons _ _ => simp [hsp] at hlen
            | nil =>
              rw [hsp] at hj hall
              simp only [joinWith, List.append_assoc] at hj
              refine ⟨a, b, c, d, hall a (by simp), hall b (by simp), hall c (by simp), hall d (by simp), ?_⟩
              simpa [List.append_assoc] using hj.symm
  · rintro ⟨a, b, c, d, ha, hb, hc, hd, rfl⟩
    have hsp : splitAt 46 (a ++ [46] ++ b ++ [46] ++ c ++ [46] ++ d) = [a, b, c, d] := by
      have h1 : a ++ [46] ++ b ++ [46] ++ c ++ [46] ++ d = a ++ 46 :: (b ++ 46 :: (c ++ 46 :: d)) := by
        simp [List.append_assoc]
      rw [h1, splitAt_append_sep (isDecOctet_no_dot ha), splitAt_append_sep (isDecOctet_no_dot hb),
        splitAt_append_sep (isDecOctet_no_dot hc), splitAt_of_no_sep (isDecOctet_no_dot hd)]
    rw [hsp]
    simp [ha, hb, hc, hd]

/-! ## `isRegName` (RFC 3986 §3.2.2) -/

/-- **RFC 3986 §3.2.2 `reg-name`:** `isRegName bs = true` iff every octet is
`unreserved`, `sub-delims`, or `%`, and every `%` begins a valid `pct-encoded`
triplet. -/
theorem isRegName_iff (bs : Bytes) :
    isRegName bs = true ↔
      (∀ b ∈ bs, isUnreserved b = true ∨ isSubDelim b = true ∨ b = 37) ∧ validPct bs = true := by
  unfold isRegName
  simp only [Bool.and_eq_true, List.all_eq_true, Bool.or_eq_true, beq_iff_eq]
  constructor
  · rintro ⟨hall, hvp⟩
    refine ⟨fun b hb => ?_, hvp⟩
    rcases hall b hb with (h1 | h2) | h3
    · exact Or.inl h1
    · exact Or.inr (Or.inl h2)
    · exact Or.inr (Or.inr h3)
  · rintro ⟨hall, hvp⟩
    refine ⟨fun b hb => ?_, hvp⟩
    rcases hall b hb with h1 | h2 | h3
    · exact Or.inl (Or.inl h1)
    · exact Or.inl (Or.inr h2)
    · exact Or.inr h3

/-- Every `IPv4address` is also a valid `reg-name` (RFC 3986 §3.2.2). -/
theorem isIPv4_imp_isRegName {bs : Bytes} (h : isIPv4 bs = true) : isRegName bs = true := by
  rw [isIPv4_iff] at h
  obtain ⟨a, b, c, d, ha, hb, hc, hd, rfl⟩ := h
  have hdec_char : ∀ g, isDecOctet g = true → ∀ x ∈ g, isDigit x = true := by
    intro g hg
    rw [isDecOctet_iff] at hg
    obtain ⟨_, hd, _, _⟩ := hg
    exact ((decimal_iff g _).mp hd).2.1
  have hdig_unres : ∀ x, isDigit x = true → isUnreserved x = true := by decide
  have hdot_unres : isUnreserved 46 = true := by decide
  have hdig_ne37 : ∀ x, isDigit x = true → x ≠ 37 := by decide
  have hvp_all : ∀ xs : Bytes, (∀ x ∈ xs, x ≠ 37) → validPct xs = true := by
    intro xs hxs
    rw [validPct_iff]
    intro i hi h37
    exact absurd h37 (hxs _ (List.getElem_mem hi))
  rw [isRegName_iff]
  constructor
  · intro x hx
    simp only [List.mem_append, List.mem_singleton] at hx
    rcases hx with (((((hx | rfl) | hx) | rfl) | hx) | rfl) | hx
    · exact Or.inl (hdig_unres x (hdec_char a ha x hx))
    · exact Or.inl hdot_unres
    · exact Or.inl (hdig_unres x (hdec_char b hb x hx))
    · exact Or.inl hdot_unres
    · exact Or.inl (hdig_unres x (hdec_char c hc x hx))
    · exact Or.inl hdot_unres
    · exact Or.inl (hdig_unres x (hdec_char d hd x hx))
  · apply hvp_all
    intro x hx
    simp only [List.mem_append, List.mem_singleton] at hx
    rcases hx with (((((hx | rfl) | hx) | rfl) | hx) | rfl) | hx
    · exact hdig_ne37 x (hdec_char a ha x hx)
    · decide
    · exact hdig_ne37 x (hdec_char b hb x hx)
    · decide
    · exact hdig_ne37 x (hdec_char c hc x hx)
    · decide
    · exact hdig_ne37 x (hdec_char d hd x hx)

/-! ## `originParts` (RFC 9112 §3.2.1) -/

/-- **Soundness of `originParts`:** every accepted origin-form target starts
with `/`, splits at the first `?` into an `absolute-path` and optional `query`
made of `pchar`/`/` (and `?` in the query), and has valid percent-encoding. -/
theorem originParts_sound {t path query : Bytes} (h : originParts t = some (path, query)) :
    path.head? = some 47 ∧
    (∀ b ∈ path, b ≠ 63 ∧ (isPcharByte b = true ∨ b = 47)) ∧
    (∀ b ∈ query, isPcharByte b = true ∨ b = 47 ∨ b = 63) ∧
    validPct t = true ∧
    ((t = path ∧ query = []) ∨ t = path ++ [63] ++ query) := by
  unfold originParts at h
  dsimp only at h
  split at h
  · rename_i hc
    injection h with hp
    obtain ⟨rfl, rfl⟩ := Prod.mk.inj hp
    simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true, Bool.or_eq_true, beq_iff_eq] at hc
    rcases hc with ⟨⟨⟨hhead, hpath⟩, hquery⟩, hvp⟩
    have hsplit := take_append_drop_while (p := (· != 63)) t
    have hpath_head : (t.takeWhile (· != 63)).head? = some 47 := by
      cases t with
      | nil => simp at hhead
      | cons b rest =>
        simp only [List.head?, Option.some.injEq] at hhead
        subst hhead
        simp [List.takeWhile]
    have hpath_prop : ∀ b ∈ t.takeWhile (· != 63), b ≠ 63 ∧ (isPcharByte b = true ∨ b = 47) := by
      intro b hb
      have hne : (b != 63) = true := mem_takeWhile (p := (· != 63)) hb
      exact ⟨by simpa using hne, hpath b hb⟩
    have hquery_prop : ∀ b ∈ (t.dropWhile (· != 63)).drop 1, isPcharByte b = true ∨ b = 47 ∨ b = 63 := by
      intro b hb
      rcases hquery b hb with (hp | h47) | h63
      · exact Or.inl hp
      · exact Or.inr (Or.inl h47)
      · exact Or.inr (Or.inr h63)
    refine ⟨hpath_head, hpath_prop, hquery_prop, hvp, ?_⟩
    cases hd : t.dropWhile (· != 63) with
    | nil =>
      rw [hd, List.append_nil] at hsplit
      exact Or.inl ⟨hsplit.symm, rfl⟩
    | cons x rest =>
      have hx : (x != 63) = false := head_dropWhile (p := (· != 63)) (by rw [hd]; rfl)
      have hx63 : x = 63 := by simpa using hx
      subst hx63
      rw [hd] at hsplit
      right
      simpa [List.append_assoc] using hsplit.symm
  · simp at h

/-- **Completeness of `originParts` (without query).** -/
theorem originParts_complete_noQuery {path : Bytes}
    (hhead : path.head? = some 47)
    (hpath : ∀ b ∈ path, b ≠ 63 ∧ (isPcharByte b = true ∨ b = 47))
    (hvp : validPct path = true) :
    originParts path = some (path, []) := by
  have htw : path.takeWhile (· != 63) = path :=
    takeWhile_all fun b hb => by simp [(hpath b hb).1]
  have hdw : path.dropWhile (· != 63) = [] :=
    dropWhile_all fun b hb => by simp [(hpath b hb).1]
  unfold originParts
  simp only [htw, hdw, List.drop_nil, hhead, hvp, List.all_nil, Bool.and_true, decide_true,
    Bool.true_and]
  have hall : path.all (fun b => isPcharByte b || b == 47) = true := by
    rw [List.all_eq_true]
    intro b hb
    simp only [Bool.or_eq_true, beq_iff_eq]
    exact (hpath b hb).2
  simp [hall]

/-- **Completeness of `originParts` (with query).** -/
theorem originParts_complete_query {path query : Bytes}
    (hhead : path.head? = some 47)
    (hpath : ∀ b ∈ path, b ≠ 63 ∧ (isPcharByte b = true ∨ b = 47))
    (hquery : ∀ b ∈ query, isPcharByte b = true ∨ b = 47 ∨ b = 63)
    (hvp_p : validPct path = true)
    (hvp_q : validPct query = true) :
    originParts (path ++ [63] ++ query) = some (path, query) := by
  have heq : path ++ [63] ++ query = path ++ 63 :: query := by simp [List.append_assoc]
  rw [heq]
  have htw : (path ++ 63 :: query).takeWhile (· != 63) = path :=
    takeWhile_append_stop (fun b hb => by simp [(hpath b hb).1]) (by decide)
  have hdw : (path ++ 63 :: query).dropWhile (· != 63) = 63 :: query :=
    dropWhile_append_stop (fun b hb => by simp [(hpath b hb).1]) (by decide)
  have hhead' : (path ++ 63 :: query).head? = some 47 := by
    cases path with
    | nil => simp at hhead
    | cons b rest => simpa using hhead
  have hvp : validPct (path ++ 63 :: query) = true := by
    rw [validPct_append_nonHex (by decide) (by decide), hvp_p, hvp_q]; rfl
  have hall_p : path.all (fun b => isPcharByte b || b == 47) = true := by
    rw [List.all_eq_true]
    intro b hb
    simp only [Bool.or_eq_true, beq_iff_eq]
    exact (hpath b hb).2
  have hall_q : query.all (fun b => isPcharByte b || b == 47 || b == 63) = true := by
    rw [List.all_eq_true]
    intro b hb
    simp only [Bool.or_eq_true, beq_iff_eq]
    rcases hquery b hb with h1 | h2 | h3
    · exact Or.inl (Or.inl h1)
    · exact Or.inl (Or.inr h2)
    · exact Or.inr h3
  unfold originParts
  simp [htw, hdw, hhead', hvp, hall_p, hall_q]

end RackProof.Rack
