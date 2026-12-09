/-!
# MxLaw.IsrTarifas: Formal Analysis of Mexico's 2026 Monthly ISR Tariff & Subsidio al Empleo

Level-2 formalization of:
1. **Tarifa Mensual ISR 2026** (LISR Arts. 96 & 106; RMF 2026 Anexo 8, DOF 2025-12-28):
   11 progressive brackets represented in exact centavos (`Centavos := Nat`, `$0.01 = 1`)
   and basis points (`BasisPoints := Nat`, `10000 = 100.00%`, `192 = 1.92%`, `3500 = 35.00%`).
2. **Decreto del Subsidio para el Empleo 2026** (DOF 2025-12-31, updating DOF 2024-05-01):
   flat monthly credit of `$535.65 MXN` (`53565` centavos, 15.02% of monthly UMA `$3,566.22`
   for Feb–Dec 2026) for monthly gross income `1 ≤ g ≤ 1149266` (`$11,492.66 MXN`),
   truncated at zero tax (`Nat` subtraction — no cash refund of excess credit).

What the Lean 4.36.0 kernel proves here (core Lean only, zero `sorry`, zero `native_decide`):
1. **Partition (`brackets_cover_all_positive`, `brackets_disjoint`)**:
   Every positive centavo income `g ≥ 1` falls in a unique bracket of `brackets2026`.
2. **Strict progressivity (`marginal_rates_strictly_increasing`)**:
   Marginal tax rates strictly increase across all 11 brackets (`1.92% < 6.40% < ... < 35.00%`).
3. **Tax bounded by income (`gross_isr_le_income`)**:
   `∀ g : Nat, grossIsrCentavos g ≤ g` (ISR never exceeds gross income).
4. **Exact boundary continuity & B9→B10 rounding micro-cliff
   (`boundary_continuity_check`, `rmf_2026_b9_b10_micro_cliff`,
   `pure_art96_net_pay_almost_monotone`, `pure_art96_net_pay_raise_two_monotone`,
   `pure_art96_net_pay_strictly_monotone_3c`, `pure_art96_scaled_almost_strictly_monotone`)**:
   - In 9 of 10 bracket transitions, `grossIsrCentavos` changes by `0` or `1` centavo and
     `netPayArt96` is non-decreasing.
   - At `B9 → B10` (`$141,880.66 → $141,880.67`, i.e., `14188066 → 14188067`), SAT's
     2-decimal rounding of `cuota fija` (`$37,009.69` vs `$37,009.6812` extrapolated)
     combined with centavo truncation at `$141,880.66` (`$37,009.67`) creates a `2`-centavo
     tax jump and a **1-centavo net-pay drop** (`10487099 → 10487098`), which is the
     *unique* inversion across all `Nat × Nat` (even in `1/10000`-centavo scaled units).
   - Inside every bracket, `netPayArt96` is non-decreasing (rolling over flat on single
     centavos where truncated tax ticks by `1`, e.g., `52 → 53`) and strictly increasing for
     any `≥ 2`-centavo raise; globally, any `≥ 3`-centavo raise strictly increases `netPayArt96`.
5. **Subsidio al Empleo cliff (`subsidio_empleo_cliff_2026`)**:
   A `$0.01 MXN` gross raise from `$11,492.66` (`1149266`) to `$11,492.67` (`1149267`)
   causes an immediate **`$535.64 MXN` (`53564` centavos) drop** in net take-home pay
   (`$11,136.90 → $10,601.26`).
6. **Exact centavo-precise dead zone (`dead_zone_theorem_2026`)**:
   Universally over all `g : Nat`, every income in `[1149267, 1209369]` (`$11,492.67` to
   `$12,093.69`, a `60103`-centavo = `$601.03 MXN` dead zone) yields strictly less net pay
   than `$11,492.66`, breaking even at `$12,093.70` (`1209370`) and staying `≥ $11,136.90`
   for every `g ≥ 1209370`.
7. **Zero-tax ceiling (`subsidy_effective_zero_tax_band`)**:
   The flat credit completely zeroes out ISR for all `1 ≤ g ≤ 822283` (`$8,222.83 MXN`),
   with `netIsrWithSubsidy g > 0` for every `g ≥ 822284`.

This is a formal mathematical model of the published statutory tables and decree formulas,
not legal or tax advice.
-/

namespace MxLaw.IsrTarifas

/-! ## 1. Core Types & Official 2026 Statutory Data -/

/-- Exact monetary amount in centavos (`100 = $1.00 MXN`). -/
abbrev Centavos := Nat

/-- Exact rate in basis points (`10000 = 100.00%`, `192 = 1.92%`, `3500 = 35.00%`). -/
abbrev BasisPoints := Nat

/-- One bracket of the monthly LISR Art. 96 / 106 tariff (RMF 2026 Anexo 8). -/
structure Bracket where
  lower : Centavos
  upper : Option Centavos
  fixedFee : Centavos
  rateBps : BasisPoints
  deriving Repr, DecidableEq

/-- Indexed constructor for the 11 official monthly brackets of RMF 2026 Anexo 8
    (DOF 2025-12-28). -/
def bracketAt (i : Fin 11) : Bracket :=
  match i.val with
  | 0  => { lower := 1,        upper := some 84459,    fixedFee := 0,        rateBps := 192 }
  | 1  => { lower := 84460,    upper := some 716851,   fixedFee := 1622,     rateBps := 640 }
  | 2  => { lower := 716852,   upper := some 1259802,  fixedFee := 42095,    rateBps := 1088 }
  | 3  => { lower := 1259803,  upper := some 1464464,  fixedFee := 101168,   rateBps := 1600 }
  | 4  => { lower := 1464465,  upper := some 1753364,  fixedFee := 133914,   rateBps := 1792 }
  | 5  => { lower := 1753365,  upper := some 3536283,  fixedFee := 185684,   rateBps := 2136 }
  | 6  => { lower := 3536284,  upper := some 5573668,  fixedFee := 566516,   rateBps := 2352 }
  | 7  => { lower := 5573669,  upper := some 10641050, fixedFee := 1045709,  rateBps := 3000 }
  | 8  => { lower := 10641051, upper := some 14188066, fixedFee := 2565923,  rateBps := 3200 }
  | 9  => { lower := 14188067, upper := some 42564199, fixedFee := 3700969,  rateBps := 3400 }
  | _  => { lower := 42564200, upper := none,          fixedFee := 13348854, rateBps := 3500 }

/-- All 11 official monthly ISR brackets for 2026 in ascending order. -/
def brackets2026 : List Bracket :=
  (List.finRange 11).map bracketAt

/-- Upper bound check for an optional ceiling. -/
def upperOk (g : Centavos) : Option Centavos → Prop
  | some u => g ≤ u
  | none   => True

instance (g : Centavos) (u : Option Centavos) : Decidable (upperOk g u) :=
  match u with
  | some _ => inferInstanceAs (Decidable (g ≤ _))
  | none   => inferInstanceAs (Decidable True)

/-- Membership of gross income `g` in bracket `b`. -/
def inBracket (g : Centavos) (b : Bracket) : Prop :=
  b.lower ≤ g ∧ upperOk g b.upper

instance (g : Centavos) (b : Bracket) : Decidable (inBracket g b) :=
  inferInstanceAs (Decidable (b.lower ≤ g ∧ upperOk g b.upper))

/-- Locate the unique bracket matching `g` (if `g ≥ 1`). -/
def findBracket (g : Centavos) : Option Bracket :=
  brackets2026.find? (fun b => decide (inBracket g b))

/-- Scaled gross ISR in units of `1/10000` of a centavo (`0` when `g = 0`). -/
def grossIsrScaled (g : Centavos) : Nat :=
  match findBracket g with
  | none => 0
  | some b => 10000 * b.fixedFee + (g - b.lower) * b.rateBps

/-- Gross monthly ISR truncated to exact centavos (`grossIsrScaled g / 10000`). -/
def grossIsrCentavos (g : Centavos) : Centavos :=
  grossIsrScaled g / 10000

/-- Net monthly take-home pay under pure LISR Art. 96 (without Subsidio al Empleo). -/
def netPayArt96 (g : Centavos) : Centavos :=
  g - grossIsrCentavos g

/-- Net monthly take-home pay in `1/10000`-centavo scaled units under pure LISR Art. 96. -/
def netPayArt96Scaled (g : Centavos) : Nat :=
  10000 * g - grossIsrScaled g

/-- 2026 Subsidio para el Empleo monthly gross income ceiling: `$11,492.66 MXN`. -/
def subsidyLimit2026 : Centavos := 1149266

/-- 2026 Subsidio para el Empleo flat monthly credit (Feb–Dec 2026, 15.02% of monthly UMA):
    `$535.65 MXN`. -/
def flatSubsidy2026 : Centavos := 53565

/-- Applicable 2026 Subsidio para el Empleo for monthly gross income `g`. -/
def subsidy2026 (g : Centavos) : Centavos :=
  if 1 ≤ g ∧ g ≤ subsidyLimit2026 then flatSubsidy2026 else 0

/-- Net monthly ISR after applying Subsidio para el Empleo (truncated at `0`; excess subsidy
    is not paid in cash). -/
def netIsrWithSubsidy (g : Centavos) : Centavos :=
  grossIsrCentavos g - subsidy2026 g

/-- Net monthly take-home pay under LISR Art. 96 + 2026 Subsidio para el Empleo. -/
def netPayWithSubsidy (g : Centavos) : Centavos :=
  g - netIsrWithSubsidy g

/-! ## 2. Exact Statutory Partition & Structural Properties -/

private theorem bracketAt_mem (i : Fin 11) : bracketAt i ∈ brackets2026 :=
  List.mem_map.mpr ⟨i, List.mem_finRange i, rfl⟩

private theorem mem_brackets2026_iff (b : Bracket) :
    b ∈ brackets2026 ↔ ∃ i : Fin 11, bracketAt i = b := by
  simp only [brackets2026, List.mem_map, List.mem_finRange, true_and]

private theorem bracketIdx_exists (g : Nat) (hg : 1 ≤ g) :
    ∃ i : Fin 11, inBracket g (bracketAt i) := by
  by_cases h0 : g ≤ 84459
  · refine ⟨⟨0, by decide⟩, ?_⟩; change 1 ≤ g ∧ g ≤ 84459; exact ⟨hg, h0⟩
  · by_cases h1 : g ≤ 716851
    · refine ⟨⟨1, by decide⟩, ?_⟩; change 84460 ≤ g ∧ g ≤ 716851; exact ⟨by omega, h1⟩
    · by_cases h2 : g ≤ 1259802
      · refine ⟨⟨2, by decide⟩, ?_⟩; change 716852 ≤ g ∧ g ≤ 1259802; exact ⟨by omega, h2⟩
      · by_cases h3 : g ≤ 1464464
        · refine ⟨⟨3, by decide⟩, ?_⟩; change 1259803 ≤ g ∧ g ≤ 1464464; exact ⟨by omega, h3⟩
        · by_cases h4 : g ≤ 1753364
          · refine ⟨⟨4, by decide⟩, ?_⟩; change 1464465 ≤ g ∧ g ≤ 1753364; exact ⟨by omega, h4⟩
          · by_cases h5 : g ≤ 3536283
            · refine ⟨⟨5, by decide⟩, ?_⟩; change 1753365 ≤ g ∧ g ≤ 3536283; exact ⟨by omega, h5⟩
            · by_cases h6 : g ≤ 5573668
              · refine ⟨⟨6, by decide⟩, ?_⟩; change 3536284 ≤ g ∧ g ≤ 5573668; exact ⟨by omega, h6⟩
              · by_cases h7 : g ≤ 10641050
                · refine ⟨⟨7, by decide⟩, ?_⟩; change 5573669 ≤ g ∧ g ≤ 10641050; exact ⟨by omega, h7⟩
                · by_cases h8 : g ≤ 14188066
                  · refine ⟨⟨8, by decide⟩, ?_⟩; change 10641051 ≤ g ∧ g ≤ 14188066; exact ⟨by omega, h8⟩
                  · by_cases h9 : g ≤ 42564199
                    · refine ⟨⟨9, by decide⟩, ?_⟩; change 14188067 ≤ g ∧ g ≤ 42564199; exact ⟨by omega, h9⟩
                    · refine ⟨⟨10, by decide⟩, ?_⟩; change 42564200 ≤ g ∧ True; exact ⟨by omega, trivial⟩

/-- **Theorem 1a (`brackets_cover_all_positive`)**:
Every positive monthly income `g ≥ 1` falls in at least one bracket of `brackets2026`. -/
theorem brackets_cover_all_positive (g : Centavos) (hg : g ≥ 1) :
    ∃ b ∈ brackets2026, inBracket g b := by
  obtain ⟨i, hi⟩ := bracketIdx_exists g hg
  exact ⟨bracketAt i, bracketAt_mem i, hi⟩

private def upperLt : Option Centavos → Centavos → Prop
  | some u, lo => u < lo
  | none,   _  => False

private instance (u : Option Centavos) (lo : Centavos) : Decidable (upperLt u lo) :=
  match u with
  | some _ => inferInstanceAs (Decidable (_ < lo))
  | none   => inferInstanceAs (Decidable False)

private theorem brackets_strictly_separated :
    ∀ a b : Fin 11, a < b → upperLt (bracketAt a).upper (bracketAt b).lower := by
  decide

private theorem inBracket_lt_upper {g : Nat} {u : Option Centavos} {lo : Nat}
    (hu : upperOk g u) (hlt : upperLt u lo) : g < lo := by
  cases u with
  | none => exact False.elim hlt
  | some x => exact Nat.lt_of_le_of_lt hu hlt

private theorem inBracket_at_unique (g : Nat) (i j : Fin 11)
    (hi : inBracket g (bracketAt i)) (hj : inBracket g (bracketAt j)) : i = j := by
  rcases Nat.lt_trichotomy i.val j.val with hij | heq | hji
  · exact absurd (inBracket_lt_upper hi.2 (brackets_strictly_separated i j hij))
      (Nat.not_lt_of_le hj.1)
  · exact Fin.ext heq
  · exact absurd (inBracket_lt_upper hj.2 (brackets_strictly_separated j i hji))
      (Nat.not_lt_of_le hi.1)

/-- **Theorem 1b (`brackets_disjoint`)**:
No income `g` belongs to two distinct brackets of `brackets2026`. -/
theorem brackets_disjoint (g : Centavos) (b₁ b₂ : Bracket)
    (hb₁ : b₁ ∈ brackets2026) (hb₂ : b₂ ∈ brackets2026)
    (hin₁ : inBracket g b₁) (hin₂ : inBracket g b₂) : b₁ = b₂ := by
  obtain ⟨i, rfl⟩ := (mem_brackets2026_iff b₁).mp hb₁
  obtain ⟨j, rfl⟩ := (mem_brackets2026_iff b₂).mp hb₂
  exact congrArg bracketAt (inBracket_at_unique g i j hin₁ hin₂)

/-- `brackets2026` contains all 11 brackets. -/
theorem brackets2026_count : brackets2026.length = 11 := by
  decide

/-- **Theorem 2 (`marginal_rates_strictly_increasing`)**:
Marginal ISR rates strictly increase across all 11 brackets (`192 < 640 < ... < 3500` bps). -/
theorem marginal_rates_strictly_increasing :
    ∀ i : Fin 10, (bracketAt i.castSucc).rateBps < (bracketAt i.succ).rateBps := by
  decide

/-- Equivalent list-pairwise statement of strictly increasing marginal rates. -/
theorem marginal_rates_list_strictly_increasing :
    brackets2026.Pairwise (fun b₁ b₂ => b₁.rateBps < b₂.rateBps) := by
  decide

/-! ## 3. Bracket Evaluation Helpers & Tax Bounded by Income -/

private theorem list_find_eq_some_of_unique {α : Type} (p : α → Bool) :
    ∀ (xs : List α) (x : α), x ∈ xs → p x = true →
      (∀ y ∈ xs, p y = true → y = x) → xs.find? p = some x
  | [], _, hx, _, _ => by simp at hx
  | a :: as, x, hx, hpx, huniq => by
    simp only [List.find?]
    cases hpa : p a with
    | true =>
      have hax : a = x := huniq a (List.Mem.head _) hpa
      simp [hax]
    | false =>
      have hne : x ≠ a := fun h => by subst h; simp [hpx] at hpa
      have hx_as : x ∈ as := by
        rcases List.mem_cons.mp hx with h | h
        · exact absurd h hne
        · exact h
      exact list_find_eq_some_of_unique p as x hx_as hpx
        (fun y hy hpy => huniq y (List.Mem.tail _ hy) hpy)

private theorem findBracket_eq_some_iff_inBracket (g : Nat) (i : Fin 11) :
    inBracket g (bracketAt i) → findBracket g = some (bracketAt i) := by
  intro hi
  unfold findBracket
  apply list_find_eq_some_of_unique _ brackets2026 (bracketAt i) (bracketAt_mem i)
    (decide_eq_true hi)
  intro y hy hpy
  rw [decide_eq_true_iff] at hpy
  exact brackets_disjoint g y (bracketAt i) hy (bracketAt_mem i) hpy hi

private theorem grossIsrScaled_of_inBracket (g : Nat) (i : Fin 11)
    (hi : inBracket g (bracketAt i)) :
    grossIsrScaled g =
      10000 * (bracketAt i).fixedFee + (g - (bracketAt i).lower) * (bracketAt i).rateBps := by
  rw [grossIsrScaled, findBracket_eq_some_iff_inBracket g i hi]

private theorem all_brackets_fee_and_rate_bounded :
    ∀ i : Fin 11,
      (bracketAt i).fixedFee ≤ (bracketAt i).lower ∧
      (bracketAt i).rateBps ≤ 3500 := by
  decide

private theorem div_ten_thousand_le_of_lt_mul {a k : Nat} (h : a < 10000 * (k + 1)) :
    a / 10000 ≤ k := by
  have hlt : a / 10000 < k + 1 := Nat.div_lt_of_lt_mul h
  omega

private theorem grossIsrScaled_le_scaled_income (i : Fin 11) {g : Nat}
    (hi : inBracket g (bracketAt i)) :
    grossIsrScaled g ≤ 10000 * g := by
  let lo : Nat := (bracketAt i).lower
  let fee : Nat := (bracketAt i).fixedFee
  let r : Nat := (bracketAt i).rateBps
  have hlow : lo ≤ g := hi.1
  have hfee : fee ≤ lo := (all_brackets_fee_and_rate_bounded i).1
  have hrate : r ≤ 3500 := (all_brackets_fee_and_rate_bounded i).2
  rw [grossIsrScaled_of_inBracket g i hi]
  change 10000 * fee + (g - lo) * r ≤ 10000 * g
  have hmul : (g - lo) * r ≤ 10000 * (g - lo) := by
    rw [Nat.mul_comm 10000]
    exact Nat.mul_le_mul_left _ (Nat.le_trans hrate (by decide))
  have h1 : 10000 * fee ≤ 10000 * lo := Nat.mul_le_mul_left 10000 hfee
  have h2 : 10000 * lo + 10000 * (g - lo) = 10000 * g := by
    rw [← Nat.mul_add]
    congr 1
    omega
  omega

/-- **Theorem 3 (`gross_isr_le_income`)**:
For every `g : Nat`, gross ISR never exceeds gross income (`grossIsrCentavos g ≤ g`). -/
theorem gross_isr_le_income (g : Centavos) : grossIsrCentavos g ≤ g := by
  by_cases hg0 : g = 0
  · subst hg0; decide
  · have hg1 : 1 ≤ (g : Nat) := Nat.pos_of_ne_zero hg0
    obtain ⟨i, hi⟩ := bracketIdx_exists g hg1
    have hle := grossIsrScaled_le_scaled_income i hi
    exact div_ten_thousand_le_of_lt_mul
      (Nat.lt_of_le_of_lt hle (Nat.mul_lt_mul_of_pos_left (Nat.lt_succ_self g) (by decide)))

/-! ## 4. Global Monotonicity of Gross ISR, Boundary Continuity & B9→B10 Micro-Cliff -/

/-- Adjacent bracket upper bound (for `i : Fin 10`, every bracket `i` has a `some` upper bound). -/
def upperOf (i : Fin 10) : Centavos :=
  match (bracketAt i.castSucc).upper with
  | some u => u
  | none => 0

private theorem adjacent_bounds_contiguous :
    ∀ i : Fin 10,
      upperOf i + 1 = (bracketAt i.succ).lower ∧
      (bracketAt i.castSucc).upper = some (upperOf i) ∧
      (bracketAt i.castSucc).lower ≤ upperOf i := by
  decide

private theorem inBracket_upperOf_all :
    ∀ i : Fin 10, inBracket (upperOf i) (bracketAt i.castSucc) := by
  decide

private theorem inBracket_lower_all :
    ∀ i : Fin 11, inBracket (bracketAt i).lower (bracketAt i) := by
  decide

/-- Within any single bracket `i`, `grossIsrCentavos` is non-decreasing, `netPayArt96` is
    non-decreasing, `netPayArt96` strictly increases for any `≥ 2`-centavo raise, and
    `netPayArt96Scaled` strictly increases for any `≥ 1`-centavo raise. -/
private theorem within_bracket_monotone (i : Fin 11) {x y : Nat}
    (hx : inBracket x (bracketAt i)) (hy : inBracket y (bracketAt i)) (hxy : x ≤ y) :
    grossIsrCentavos x ≤ grossIsrCentavos y ∧
    netPayArt96 x ≤ netPayArt96 y ∧
    (x + 2 ≤ y → netPayArt96 x < netPayArt96 y) ∧
    (x < y → netPayArt96Scaled x < netPayArt96Scaled y) := by
  have hsx := grossIsrScaled_of_inBracket x i hx
  have hsy := grossIsrScaled_of_inBracket y i hy
  let lo : Nat := (bracketAt i).lower
  let r : Nat := (bracketAt i).rateBps
  have hlowx : lo ≤ x := hx.1
  have hrate : r ≤ 3500 := (all_brackets_fee_and_rate_bounded i).2
  let d : Nat := y - x
  have hdiff_sub : y - lo = (x - lo) + d := by omega
  have hs_step : grossIsrScaled y = grossIsrScaled x + d * r := by
    change grossIsrScaled y = grossIsrScaled x + d * (bracketAt i).rateBps
    rw [hsy, hsx]
    change 10000 * (bracketAt i).fixedFee + (y - lo) * r =
      10000 * (bracketAt i).fixedFee + (x - lo) * r + d * r
    rw [hdiff_sub, Nat.add_mul, Nat.add_assoc]
  have h_gross_le : grossIsrCentavos x ≤ grossIsrCentavos y := by
    apply Nat.div_le_div_right
    rw [hs_step]
    exact Nat.le_add_right _ _
  let gx : Nat := grossIsrScaled x / 10000
  let gy : Nat := grossIsrScaled y / 10000
  have hdiv : 10000 * gx + grossIsrScaled x % 10000 = grossIsrScaled x :=
    Nat.div_add_mod (grossIsrScaled x) 10000
  have hmod : grossIsrScaled x % 10000 < 10000 := Nat.mod_lt _ (by decide)
  have hgx_le : gx ≤ x := gross_isr_le_income x
  have hdr : d * r ≤ 3500 * d := by
    rw [Nat.mul_comm 3500 d]
    exact Nat.mul_le_mul_left d hrate
  have h_net_le : netPayArt96 x ≤ netPayArt96 y := by
    have hlt : grossIsrScaled y < 10000 * (gx + d + 1) := by
      rw [hs_step]
      omega
    have hdiv_y : gy ≤ gx + d := div_ten_thousand_le_of_lt_mul hlt
    change x - gx ≤ y - gy
    omega
  refine ⟨h_gross_le, h_net_le, ?_, ?_⟩
  · intro hxy2
    have hd2 : 2 ≤ d := by omega
    have hlt : grossIsrScaled y < 10000 * (gx + d) := by
      rw [hs_step]
      omega
    have hlt_div : gy < gx + d := Nat.div_lt_of_lt_mul hlt
    change x - gx < y - gy
    omega
  · intro hxy_lt
    have hd1 : 1 ≤ d := by omega
    have hsx_le : grossIsrScaled x ≤ 10000 * x := grossIsrScaled_le_scaled_income i hx
    have hsy_le : grossIsrScaled y ≤ 10000 * y := grossIsrScaled_le_scaled_income i hy
    unfold netPayArt96Scaled
    rw [hs_step]
    omega

/-- **Boundary continuity check across all 10 adjacent bracket pairs**:
    - In 9 of 10 boundaries (`i ≠ 8`, i.e., all except `B9 → B10`), `grossIsrCentavos` at
      `lower_{i+1}` exceeds `grossIsrCentavos` at `upper_i` by `0` or `1` centavo, and
      `netPayArt96` is non-decreasing (`netPayArt96 (upperOf i) ≤ netPayArt96 (bracketAt i.succ).lower`).
    - At `B9 → B10` (`i = 8`, `$141,880.66 → $141,880.67`), `grossIsrCentavos` jumps by
      `2` centavos (`3700967 → 3700969`). -/
theorem boundary_continuity_check :
    (∀ i : Fin 10,
      grossIsrCentavos (upperOf i) ≤ grossIsrCentavos (bracketAt i.succ).lower ∧
      (i.val ≠ 8 →
        grossIsrCentavos (bracketAt i.succ).lower ≤ grossIsrCentavos (upperOf i) + 1 ∧
        netPayArt96 (upperOf i) ≤ netPayArt96 (bracketAt i.succ).lower)) ∧
    (grossIsrCentavos (upperOf ⟨8, by decide⟩) = 3700967 ∧
     grossIsrCentavos (bracketAt ⟨9, by decide⟩).lower = 3700969) := by
  decide

/-- **RMF 2026 Anexo 8 B9→B10 micro-cliff**:
    At `$141,880.66 → $141,880.67` (`14188066 → 14188067`), SAT's 2-decimal `cuota fija`
    rounding (`$37,009.69` vs `$37,009.6812` extrapolated) + centavo truncation creates
    a 1-centavo drop in `netPayArt96` (`10487099 → 10487098`) and a `2000`-unit
    (`0.20`-centavo) drop in `netPayArt96Scaled`. -/
theorem rmf_2026_b9_b10_micro_cliff :
    netPayArt96 14188066 = 10487099 ∧
    netPayArt96 14188067 = 10487098 ∧
    netPayArt96 14188067 < netPayArt96 14188066 ∧
    netPayArt96Scaled 14188066 = 104870982000 ∧
    netPayArt96Scaled 14188067 = 104870980000 ∧
    netPayArt96Scaled 14188067 < netPayArt96Scaled 14188066 := by
  decide

/-- Single-centavo rollover example inside Bracket 1 showing why `x < y → netPayArt96 x < netPayArt96 y`
    is false even within a single bracket under integer centavo truncation. -/
theorem pure_art96_rollover_flat_example :
    53 < 54 ∧ netPayArt96 53 = 53 ∧ netPayArt96 54 = 53 := by
  decide

private theorem inBracket_le_upperOf {i : Fin 10} {x : Nat}
    (hx : inBracket x (bracketAt i.castSucc)) : x ≤ upperOf i := by
  have h_eq := (adjacent_bounds_contiguous i).2.1
  have hup := hx.2
  rw [h_eq] at hup
  exact hup

private theorem gross_isr_monotone_fin {i j : Fin 11} (hij : i ≤ j) {x y : Nat}
    (hx : inBracket x (bracketAt i)) (hy : inBracket y (bracketAt j)) (hxy : x ≤ y) :
    grossIsrCentavos x ≤ grossIsrCentavos y := by
  obtain ⟨k, hk⟩ := Nat.le.dest hij
  induction k generalizing i x with
  | zero =>
    have hij_eq : i = j := Fin.ext (by omega)
    subst hij_eq
    exact (within_bracket_monotone i hx hy hxy).1
  | succ k ih =>
    have hi_lt10 : i.val < 10 := by omega
    let i0 : Fin 10 := ⟨i.val, hi_lt10⟩
    have hi_eq : i = i0.castSucc := Fin.ext rfl
    have hx' : inBracket x (bracketAt i0.castSucc) := hi_eq ▸ hx
    have hx_le_u : x ≤ upperOf i0 := inBracket_le_upperOf hx'
    have h_step1 : grossIsrCentavos x ≤ grossIsrCentavos (upperOf i0) :=
      (within_bracket_monotone i0.castSucc hx' (inBracket_upperOf_all i0) hx_le_u).1
    have h_step2 : grossIsrCentavos (upperOf i0) ≤ grossIsrCentavos (bracketAt i0.succ).lower :=
      (boundary_continuity_check.1 i0).1
    have h_succ_le : i0.succ ≤ j := by change i.val + 1 ≤ j.val; omega
    have h_low_mono : ∀ a b : Fin 11, a ≤ b → (bracketAt a).lower ≤ (bracketAt b).lower := by
      decide
    have h_succ_xy : (bracketAt i0.succ).lower ≤ y :=
      Nat.le_trans (h_low_mono i0.succ j h_succ_le) hy.1
    have h_step3 : grossIsrCentavos (bracketAt i0.succ).lower ≤ grossIsrCentavos y :=
      ih h_succ_le (inBracket_lower_all i0.succ) h_succ_xy (by change i.val + 1 + k = j.val; omega)
    exact Nat.le_trans h_step1 (Nat.le_trans h_step2 h_step3)

private theorem inBracket_index_le {x y : Nat} {i j : Fin 11}
    (hx : inBracket x (bracketAt i)) (hy : inBracket y (bracketAt j)) (hxy : x ≤ y) :
    i ≤ j := by
  by_cases hij : i ≤ j
  · exact hij
  · have hji : j < i := Nat.lt_of_not_le hij
    have hlt_x := inBracket_lt_upper hy.2 (brackets_strictly_separated j i hji)
    exact absurd (Nat.lt_of_le_of_lt (Nat.le_trans hx.1 hxy) hlt_x) (Nat.lt_irrefl _)

/-- **Universal monotonicity of gross ISR (`gross_isr_monotone`)**:
    For every `x ≤ y`, `grossIsrCentavos x ≤ grossIsrCentavos y`. -/
theorem gross_isr_monotone {x y : Centavos} (hxy : x ≤ y) :
    grossIsrCentavos x ≤ grossIsrCentavos y := by
  by_cases hx0 : x = 0
  · subst hx0
    have h0 : grossIsrCentavos 0 = 0 := by decide
    rw [h0]
    exact Nat.zero_le _
  · have hx1 : 1 ≤ (x : Nat) := Nat.pos_of_ne_zero hx0
    have hy1 : 1 ≤ (y : Nat) := Nat.le_trans hx1 hxy
    obtain ⟨i, hxi⟩ := bracketIdx_exists x hx1
    obtain ⟨j, hyj⟩ := bracketIdx_exists y hy1
    exact gross_isr_monotone_fin (inBracket_index_le hxi hyj hxy) hxi hyj hxy

private theorem net_art96_monotone_below_b9 {i j : Fin 11} (hij : i ≤ j) (hj8 : j.val ≤ 8)
    {x y : Nat} (hx : inBracket x (bracketAt i)) (hy : inBracket y (bracketAt j))
    (hxy : x ≤ y) :
    netPayArt96 x ≤ netPayArt96 y := by
  obtain ⟨k, hk⟩ := Nat.le.dest hij
  induction k generalizing i x with
  | zero =>
    have hij_eq : i = j := Fin.ext (by omega)
    subst hij_eq
    exact (within_bracket_monotone i hx hy hxy).2.1
  | succ k ih =>
    have hi_lt8 : i.val < 8 := by omega
    let i0 : Fin 10 := ⟨i.val, by omega⟩
    have hi_eq : i = i0.castSucc := Fin.ext rfl
    have hx' : inBracket x (bracketAt i0.castSucc) := hi_eq ▸ hx
    have hx_le_u : x ≤ upperOf i0 := inBracket_le_upperOf hx'
    have h_step1 : netPayArt96 x ≤ netPayArt96 (upperOf i0) :=
      (within_bracket_monotone i0.castSucc hx' (inBracket_upperOf_all i0) hx_le_u).2.1
    have h_step2 : netPayArt96 (upperOf i0) ≤ netPayArt96 (bracketAt i0.succ).lower :=
      ((boundary_continuity_check.1 i0).2 (by change i.val ≠ 8; omega)).2
    have h_succ_le : i0.succ ≤ j := by change i.val + 1 ≤ j.val; omega
    have h_low_mono : ∀ a b : Fin 11, a ≤ b → (bracketAt a).lower ≤ (bracketAt b).lower := by
      decide
    have h_succ_xy : (bracketAt i0.succ).lower ≤ y :=
      Nat.le_trans (h_low_mono i0.succ j h_succ_le) hy.1
    have h_step3 : netPayArt96 (bracketAt i0.succ).lower ≤ netPayArt96 y :=
      ih h_succ_le (inBracket_lower_all i0.succ) h_succ_xy (by change i.val + 1 + k = j.val; omega)
    exact Nat.le_trans h_step1 (Nat.le_trans h_step2 h_step3)

private theorem net_art96_monotone_above_b10 {i j : Fin 11} (hi9 : 9 ≤ i.val) (hij : i ≤ j)
    {x y : Nat} (hx : inBracket x (bracketAt i)) (hy : inBracket y (bracketAt j))
    (hxy : x ≤ y) :
    netPayArt96 x ≤ netPayArt96 y := by
  by_cases heq : i = j
  · subst heq
    exact (within_bracket_monotone i hx hy hxy).2.1
  · rcases i with ⟨iv, hiv⟩
    rcases j with ⟨jv, hjv⟩
    change 9 ≤ iv at hi9
    change iv ≤ jv at hij
    have hne : iv ≠ jv := fun h => heq (Fin.ext h)
    have hiv9 : iv = 9 := by omega
    have hjv10 : jv = 10 := by omega
    subst hiv9; subst hjv10
    let i9 : Fin 10 := ⟨9, by decide⟩
    have hx_le_u : x ≤ upperOf i9 := inBracket_le_upperOf hx
    have h1 : netPayArt96 x ≤ netPayArt96 (upperOf i9) :=
      (within_bracket_monotone i9.castSucc hx (inBracket_upperOf_all i9) hx_le_u).2.1
    have h2 : netPayArt96 (upperOf i9) ≤ netPayArt96 (bracketAt i9.succ).lower :=
      ((boundary_continuity_check.1 i9).2 (by decide)).2
    have h3 : netPayArt96 (bracketAt i9.succ).lower ≤ netPayArt96 y :=
      (within_bracket_monotone i9.succ (inBracket_lower_all i9.succ) hy hy.1).2.1
    exact Nat.le_trans h1 (Nat.le_trans h2 h3)

private def upperLe : Option Centavos → Centavos → Prop
  | some u, bound => u ≤ bound
  | none,   _     => False

private instance (u : Option Centavos) (bound : Centavos) : Decidable (upperLe u bound) :=
  match u with
  | some _ => inferInstanceAs (Decidable (_ ≤ bound))
  | none   => inferInstanceAs (Decidable False)

private theorem inBracket_le_of_upperLe {g bound : Nat} {u : Option Centavos}
    (hu : upperOk g u) (hle : upperLe u bound) : g ≤ bound := by
  cases u with
  | none => exact False.elim hle
  | some x => exact Nat.le_trans hu hle

/-- **Theorem 4a (`pure_art96_net_pay_almost_monotone`)**:
Universally across all `x ≤ y : Nat`, pure Art. 96 net pay is non-decreasing everywhere
EXCEPT at the unique B9→B10 1-centavo rounding micro-cliff `(14188066, 14188067)`. -/
theorem pure_art96_net_pay_almost_monotone (x y : Centavos) (hxy : x ≤ y) :
    (x = 14188066 ∧ y = 14188067) ∨ netPayArt96 x ≤ netPayArt96 y := by
  let xn : Nat := x
  let yn : Nat := y
  have hxy_n : xn ≤ yn := hxy
  by_cases hx0 : xn = 0
  · have hxe : x = 0 := hx0
    subst hxe
    right
    have h0 : netPayArt96 0 = 0 := by decide
    rw [h0]
    exact Nat.zero_le _
  · have hx1 : 1 ≤ xn := Nat.pos_of_ne_zero hx0
    have hy1 : 1 ≤ yn := Nat.le_trans hx1 hxy_n
    obtain ⟨i, hxi⟩ := bracketIdx_exists xn hx1
    obtain ⟨j, hyj⟩ := bracketIdx_exists yn hy1
    have hij : i ≤ j := inBracket_index_le hxi hyj hxy_n
    by_cases hj8 : j.val ≤ 8
    · right
      exact net_art96_monotone_below_b9 hij hj8 hxi hyj hxy_n
    · have hj9 : 9 ≤ j.val := by omega
      by_cases hi9 : 9 ≤ i.val
      · right
        exact net_art96_monotone_above_b10 hi9 hij hxi hyj hxy_n
      · have hi8 : i.val ≤ 8 := by omega
        have h_upper_b8 : ∀ a : Fin 11, a.val ≤ 8 → upperLe (bracketAt a).upper 14188066 := by
          decide
        have h_lower_b9 : ∀ b : Fin 11, 9 ≤ b.val → 14188067 ≤ (bracketAt b).lower := by
          decide
        have hx_le : xn ≤ 14188066 := inBracket_le_of_upperLe hxi.2 (h_upper_b8 i hi8)
        have hy_ge : 14188067 ≤ yn := Nat.le_trans (h_lower_b9 j hj9) hyj.1
        have h_in_14188065 : inBracket 14188065 (bracketAt ⟨8, by decide⟩) := by decide
        have h_in_14188067 : inBracket 14188067 (bracketAt ⟨9, by decide⟩) := by decide
        have h_in_14188068 : inBracket 14188068 (bracketAt ⟨9, by decide⟩) := by decide
        by_cases hx_top : xn = 14188066
        · by_cases hy_bot : yn = 14188067
          · left; exact ⟨hx_top, hy_bot⟩
          · right
            have hy_ge68 : 14188068 ≤ yn := by omega
            have h_66_68 : netPayArt96 14188066 ≤ netPayArt96 14188068 := by decide
            have h_68_y : netPayArt96 14188068 ≤ netPayArt96 yn :=
              @net_art96_monotone_above_b10 ⟨9, by decide⟩ j (by decide) hj9
                14188068 yn h_in_14188068 hyj hy_ge68
            change netPayArt96 xn ≤ netPayArt96 yn
            rw [hx_top]
            exact Nat.le_trans h_66_68 h_68_y
        · right
          have hx_le65 : xn ≤ 14188065 := by omega
          have h_x_65 : netPayArt96 xn ≤ netPayArt96 14188065 :=
            @net_art96_monotone_below_b9 i ⟨8, by decide⟩ hi8 (by decide)
              xn 14188065 hxi h_in_14188065 hx_le65
          have h_65_67 : netPayArt96 14188065 ≤ netPayArt96 14188067 := by decide
          have h_67_y : netPayArt96 14188067 ≤ netPayArt96 yn :=
            @net_art96_monotone_above_b10 ⟨9, by decide⟩ j (by decide) hj9
              14188067 yn h_in_14188067 hyj hy_ge
          exact Nat.le_trans h_x_65 (Nat.le_trans h_65_67 h_67_y)

/-- **Theorem 4b (`pure_art96_net_pay_raise_two_monotone`)**:
For EVERY `x y : Nat`, any raise of `≥ 2` centavos (`x + 2 ≤ y`) never reduces net pay
under pure LISR Art. 96 (`netPayArt96 x ≤ netPayArt96 y`). -/
theorem pure_art96_net_pay_raise_two_monotone (x y : Centavos) (hxy : x + 2 ≤ y) :
    netPayArt96 x ≤ netPayArt96 y := by
  have hxy_nat : (x : Nat) ≤ (y : Nat) := Nat.le_trans (Nat.le_add_right _ 2) hxy
  rcases pure_art96_net_pay_almost_monotone x y hxy_nat with ⟨rfl, rfl⟩ | h
  · exact absurd hxy (by decide)
  · exact h

/-- **Theorem 4c (`pure_art96_net_pay_strictly_monotone_in_bracket`)**:
Within ANY single bracket `i : Fin 11`, any `≥ 2`-centavo raise strictly increases
centavo net pay (`netPayArt96 x < netPayArt96 y`), and any `≥ 1`-centavo raise strictly
increases scaled net pay (`netPayArt96Scaled x < netPayArt96Scaled y`). -/
theorem pure_art96_net_pay_strictly_monotone_in_bracket (i : Fin 11) {x y : Centavos}
    (hx : inBracket x (bracketAt i)) (hy : inBracket y (bracketAt i)) :
    (x + 2 ≤ y → netPayArt96 x < netPayArt96 y) ∧
    (x < y → netPayArt96Scaled x < netPayArt96Scaled y) :=
  ⟨fun h2 => (within_bracket_monotone i hx hy (Nat.le_trans (Nat.le_add_right _ 2) h2)).2.2.1 h2,
   fun h => (within_bracket_monotone i hx hy (Nat.le_of_lt h)).2.2.2 h⟩

/-- **Theorem 4d (`pure_art96_net_pay_strictly_monotone_3c`)**:
Universally across all `x y : Nat` and ALL 11 brackets (even crossing the B9→B10 rounding
micro-cliff), any raise of `≥ 3` centavos strictly increases net take-home pay:
`∀ x y : Nat, x + 3 ≤ y → netPayArt96 x < netPayArt96 y`. -/
theorem pure_art96_net_pay_strictly_monotone_3c (x y : Centavos) (hxy : x + 3 ≤ y) :
    netPayArt96 x < netPayArt96 y := by
  let xn : Nat := x
  let yn : Nat := y
  have hxy_nat : xn + 3 ≤ yn := hxy
  by_cases hx0 : xn = 0
  · have hx_eq : x = 0 := hx0
    subst hx_eq
    have h0 : netPayArt96 0 = 0 := by decide
    have h3 : netPayArt96 3 = 3 := by decide
    have h3y : netPayArt96 3 ≤ netPayArt96 y := by
      rcases pure_art96_net_pay_almost_monotone 3 y hxy_nat with ⟨h_eq, _⟩ | h
      · exact absurd h_eq (by decide)
      · exact h
    rw [h0]
    exact Nat.lt_of_lt_of_le (by rw [h3]; decide : 0 < netPayArt96 3) h3y
  · have hx1 : 1 ≤ xn := Nat.pos_of_ne_zero hx0
    have hy1 : 1 ≤ yn := by omega
    obtain ⟨i, hxi⟩ := bracketIdx_exists xn hx1
    obtain ⟨j, hyj⟩ := bracketIdx_exists yn hy1
    have hij : i ≤ j := inBracket_index_le hxi hyj (by omega)
    by_cases h_same : i = j
    · subst h_same
      exact (within_bracket_monotone i hxi hyj (by omega)).2.2.1 (by omega)
    · have hij_lt : i.val < j.val := Nat.lt_of_le_of_ne hij (fun h => h_same (Fin.ext h))
      have hi_lt10 : i.val < 10 := by omega
      let i0 : Fin 10 := ⟨i.val, hi_lt10⟩
      have hi_eq : i = i0.castSucc := Fin.ext rfl
      have hxi' : inBracket xn (bracketAt i0.castSucc) := hi_eq ▸ hxi
      let u : Nat := upperOf i0
      let lo1 : Nat := (bracketAt i0.succ).lower
      have hx_le_u : xn ≤ u := inBracket_le_upperOf hxi'
      have h_lo_le_y : lo1 ≤ yn := by
        have h_low_mono : ∀ a b : Fin 11, a ≤ b → (bracketAt a).lower ≤ (bracketAt b).lower := by
          decide
        have h_ij : i0.succ ≤ j := by change i.val + 1 ≤ j.val; omega
        exact Nat.le_trans (h_low_mono i0.succ j h_ij) hyj.1
      have h_contig : u + 1 = lo1 := (adjacent_bounds_contiguous i0).1
      by_cases hx_far : xn + 2 ≤ u
      · have h_x_lt_u : netPayArt96 xn < netPayArt96 u :=
          (within_bracket_monotone i0.castSucc hxi' (inBracket_upperOf_all i0) hx_le_u).2.2.1 hx_far
        by_cases h_special : u = 14188066 ∧ yn = 14188067
        · rcases h_special with ⟨hu_eq, hy_eq⟩
          have hx_le64 : xn ≤ 14188064 := by omega
          have h_in64 : inBracket 14188064 (bracketAt ⟨8, by decide⟩) := by decide
          have hi8 : i = ⟨8, by decide⟩ := by
            apply Fin.ext
            have h_u8 : ∀ a : Fin 10, upperOf a = 14188066 → a.val = 8 := by decide
            exact h_u8 i0 hu_eq
          have h_x_64 : netPayArt96 xn ≤ netPayArt96 14188064 := by
            rw [hi8] at hxi
            exact (within_bracket_monotone ⟨8, by decide⟩ hxi h_in64 hx_le64).2.1
          have h_64_67 : netPayArt96 14188064 < netPayArt96 14188067 := by decide
          change netPayArt96 xn < netPayArt96 yn
          rw [hy_eq]
          exact Nat.lt_of_le_of_lt h_x_64 h_64_67
        · have h_u_le_y : netPayArt96 u ≤ netPayArt96 yn := by
            have h_uy : u ≤ yn := by
              have h_lo := h_lo_le_y
              rw [← h_contig] at h_lo
              exact Nat.le_trans (Nat.le_succ u) h_lo
            rcases pure_art96_net_pay_almost_monotone u yn h_uy with ⟨h1, h2⟩ | h
            · exact absurd ⟨h1, h2⟩ h_special
            · exact h
          exact Nat.lt_of_lt_of_le h_x_lt_u h_u_le_y
      · have h_key_bounds :
            ∀ a : Fin 10,
              netPayArt96 (upperOf a - 1) < netPayArt96 ((bracketAt a.succ).lower + 1) ∧
              netPayArt96 (upperOf a) < netPayArt96 ((bracketAt a.succ).lower + 2) := by
          decide
        by_cases hx_eq_u : xn = u
        · have hy_ge2 : lo1 + 2 ≤ yn := by
            have : u + 1 = lo1 := h_contig
            omega
          have h_u_lt : netPayArt96 u < netPayArt96 (lo1 + 2) := (h_key_bounds i0).2
          have h_not_cliff : ¬ (lo1 + 2 = 14188066 ∧ yn = 14188067) := by
            have h_ne : ∀ a : Fin 10, (bracketAt a.succ).lower + 2 ≠ 14188066 := by decide
            intro ⟨h1, _⟩
            exact h_ne i0 h1
          have h_le_y : netPayArt96 (lo1 + 2) ≤ netPayArt96 yn := by
            rcases pure_art96_net_pay_almost_monotone (lo1 + 2) yn hy_ge2 with h_c | h
            · exact absurd h_c h_not_cliff
            · exact h
          change netPayArt96 xn < netPayArt96 yn
          rw [hx_eq_u]
          exact Nat.lt_of_lt_of_le h_u_lt h_le_y
        · have hx_eq_um1 : xn = u - 1 := by omega
          have hy_ge1 : lo1 + 1 ≤ yn := by omega
          have h_um1_lt : netPayArt96 (u - 1) < netPayArt96 (lo1 + 1) := (h_key_bounds i0).1
          have h_not_cliff : ¬ (lo1 + 1 = 14188066 ∧ yn = 14188067) := by
            have h_ne : ∀ a : Fin 10, (bracketAt a.succ).lower + 1 ≠ 14188066 := by decide
            intro ⟨h1, _⟩
            exact h_ne i0 h1
          have h_le_y : netPayArt96 (lo1 + 1) ≤ netPayArt96 yn := by
            rcases pure_art96_net_pay_almost_monotone (lo1 + 1) yn hy_ge1 with h_c | h
            · exact absurd h_c h_not_cliff
            · exact h
          change netPayArt96 xn < netPayArt96 yn
          rw [hx_eq_um1]
          exact Nat.lt_of_lt_of_le h_um1_lt h_le_y

private theorem scaled_boundary_lt :
    ∀ i : Fin 10, i.val ≠ 8 →
      netPayArt96Scaled (upperOf i) < netPayArt96Scaled (bracketAt i.succ).lower := by
  decide

private theorem net_scaled_lt_below_b9 {i j : Fin 11} (hij : i ≤ j) (hj8 : j.val ≤ 8)
    {x y : Nat} (hx : inBracket x (bracketAt i)) (hy : inBracket y (bracketAt j))
    (hxy : x < y) :
    netPayArt96Scaled x < netPayArt96Scaled y := by
  obtain ⟨k, hk⟩ := Nat.le.dest hij
  induction k generalizing i x with
  | zero =>
    have hij_eq : i = j := Fin.ext (by omega)
    subst hij_eq
    exact (within_bracket_monotone i hx hy (Nat.le_of_lt hxy)).2.2.2 hxy
  | succ k ih =>
    have hi_lt8 : i.val < 8 := by omega
    let i0 : Fin 10 := ⟨i.val, by omega⟩
    have hi_eq : i = i0.castSucc := Fin.ext rfl
    have hx' : inBracket x (bracketAt i0.castSucc) := hi_eq ▸ hx
    have hx_le_u : x ≤ upperOf i0 := inBracket_le_upperOf hx'
    have h_step1 : netPayArt96Scaled x ≤ netPayArt96Scaled (upperOf i0) := by
      by_cases hxu : x = upperOf i0
      · rw [hxu]; exact Nat.le_refl _
      · exact Nat.le_of_lt ((within_bracket_monotone i0.castSucc hx' (inBracket_upperOf_all i0) hx_le_u).2.2.2 (by omega))
    have h_step2 : netPayArt96Scaled (upperOf i0) < netPayArt96Scaled (bracketAt i0.succ).lower :=
      scaled_boundary_lt i0 (by change i.val ≠ 8; omega)
    have h_succ_le : i0.succ ≤ j := by change i.val + 1 ≤ j.val; omega
    have h_low_mono : ∀ a b : Fin 11, a ≤ b → (bracketAt a).lower ≤ (bracketAt b).lower := by
      decide
    have h_succ_xy : (bracketAt i0.succ).lower ≤ y :=
      Nat.le_trans (h_low_mono i0.succ j h_succ_le) hy.1
    have h_step3 : netPayArt96Scaled (bracketAt i0.succ).lower ≤ netPayArt96Scaled y := by
      by_cases heq : (bracketAt i0.succ).lower = y
      · rw [heq]; exact Nat.le_refl _
      · exact Nat.le_of_lt (ih h_succ_le (inBracket_lower_all i0.succ)
          (Nat.lt_of_le_of_ne h_succ_xy heq) (by change i.val + 1 + k = j.val; omega))
    exact Nat.lt_of_le_of_lt h_step1 (Nat.lt_of_lt_of_le h_step2 h_step3)

private theorem net_scaled_lt_above_b10 {i j : Fin 11} (hi9 : 9 ≤ i.val) (hij : i ≤ j)
    {x y : Nat} (hx : inBracket x (bracketAt i)) (hy : inBracket y (bracketAt j))
    (hxy : x < y) :
    netPayArt96Scaled x < netPayArt96Scaled y := by
  by_cases heq : i = j
  · subst heq
    exact (within_bracket_monotone i hx hy (Nat.le_of_lt hxy)).2.2.2 hxy
  · rcases i with ⟨iv, hiv⟩
    rcases j with ⟨jv, hjv⟩
    change 9 ≤ iv at hi9
    change iv ≤ jv at hij
    have hne : iv ≠ jv := fun h => heq (Fin.ext h)
    have hiv9 : iv = 9 := by omega
    have hjv10 : jv = 10 := by omega
    subst hiv9; subst hjv10
    let i9 : Fin 10 := ⟨9, by decide⟩
    have hx_le_u : x ≤ upperOf i9 := inBracket_le_upperOf hx
    have h1 : netPayArt96Scaled x ≤ netPayArt96Scaled (upperOf i9) := by
      by_cases hxu : x = upperOf i9
      · rw [hxu]; exact Nat.le_refl _
      · exact Nat.le_of_lt ((within_bracket_monotone i9.castSucc hx (inBracket_upperOf_all i9) hx_le_u).2.2.2 (by omega))
    have h2 : netPayArt96Scaled (upperOf i9) < netPayArt96Scaled (bracketAt i9.succ).lower :=
      scaled_boundary_lt i9 (by decide)
    have h3 : netPayArt96Scaled (bracketAt i9.succ).lower ≤ netPayArt96Scaled y := by
      by_cases hly : (bracketAt i9.succ).lower = y
      · rw [hly]; exact Nat.le_refl _
      · exact Nat.le_of_lt ((within_bracket_monotone i9.succ (inBracket_lower_all i9.succ) hy hy.1).2.2.2
          (Nat.lt_of_le_of_ne hy.1 hly))
    exact Nat.lt_of_le_of_lt h1 (Nat.lt_of_lt_of_le h2 h3)

/-- **Theorem 4e (`pure_art96_scaled_almost_strictly_monotone`)**:
In exact `1/10000`-centavo scaled units (before integer centavo truncation), pure LISR Art. 96
net pay is *strictly* increasing for every 1-centavo raise `x < y` EXCEPT at the single
B9→B10 `cuota fija` rounding anomaly `(14188066, 14188067)`. -/
theorem pure_art96_scaled_almost_strictly_monotone (x y : Centavos) (hxy : x < y) :
    (x = 14188066 ∧ y = 14188067) ∨ netPayArt96Scaled x < netPayArt96Scaled y := by
  let xn : Nat := x
  let yn : Nat := y
  have hxy_n : xn < yn := hxy
  by_cases hx0 : xn = 0
  · have hxe : x = 0 := hx0
    subst hxe
    right
    have h0 : netPayArt96Scaled 0 = 0 := by decide
    have h1 : 0 < netPayArt96Scaled 1 := by decide
    have hy1 : 1 ≤ yn := hxy_n
    obtain ⟨j, hyj⟩ := bracketIdx_exists yn hy1
    have h_in1 : inBracket 1 (bracketAt ⟨0, by decide⟩) := by decide
    by_cases hj8 : j.val ≤ 8
    · by_cases hy_eq1 : 1 = yn
      · change netPayArt96Scaled 0 < netPayArt96Scaled yn
        rw [h0, ← hy_eq1]; exact h1
      · have h_1_y := @net_scaled_lt_below_b9 ⟨0, by decide⟩ j (show (⟨0, by decide⟩ : Fin 11) ≤ j from Nat.zero_le _) hj8 1 yn h_in1 hyj
          (Nat.lt_of_le_of_ne hy1 hy_eq1)
        rw [h0]; exact Nat.lt_trans h1 h_1_y
    · have hj9 : 9 ≤ j.val := by omega
      have h_in67 : inBracket 14188067 (bracketAt ⟨9, by decide⟩) := by decide
      have h_lower_b9 : ∀ b : Fin 11, 9 ≤ b.val → 14188067 ≤ (bracketAt b).lower := by decide
      have hy_ge : 14188067 ≤ yn := Nat.le_trans (h_lower_b9 j hj9) hyj.1
      have h_1_67 : netPayArt96Scaled 1 < netPayArt96Scaled 14188067 := by decide
      have h_67_y : netPayArt96Scaled 14188067 ≤ netPayArt96Scaled yn := by
        by_cases h_eq : 14188067 = yn
        · rw [h_eq]; exact Nat.le_refl _
        · exact Nat.le_of_lt (@net_scaled_lt_above_b10 ⟨9, by decide⟩ j (by decide)
            (show (⟨9, by decide⟩ : Fin 11) ≤ j from hj9) 14188067 yn h_in67 hyj
            (Nat.lt_of_le_of_ne hy_ge h_eq))
      rw [h0]
      exact Nat.lt_trans h1 (Nat.lt_of_lt_of_le h_1_67 h_67_y)
  · have hx1 : 1 ≤ xn := Nat.pos_of_ne_zero hx0
    have hy1 : 1 ≤ yn := Nat.le_trans hx1 (Nat.le_of_lt hxy_n)
    obtain ⟨i, hxi⟩ := bracketIdx_exists xn hx1
    obtain ⟨j, hyj⟩ := bracketIdx_exists yn hy1
    have hij : i ≤ j := inBracket_index_le hxi hyj (Nat.le_of_lt hxy_n)
    by_cases hj8 : j.val ≤ 8
    · right
      exact net_scaled_lt_below_b9 hij hj8 hxi hyj hxy_n
    · have hj9 : 9 ≤ j.val := by omega
      by_cases hi9 : 9 ≤ i.val
      · right
        exact net_scaled_lt_above_b10 hi9 hij hxi hyj hxy_n
      · have hi8 : i.val ≤ 8 := by omega
        have h_upper_b8 : ∀ a : Fin 11, a.val ≤ 8 → upperLe (bracketAt a).upper 14188066 := by
          decide
        have h_lower_b9 : ∀ b : Fin 11, 9 ≤ b.val → 14188067 ≤ (bracketAt b).lower := by
          decide
        have hx_le : xn ≤ 14188066 := inBracket_le_of_upperLe hxi.2 (h_upper_b8 i hi8)
        have hy_ge : 14188067 ≤ yn := Nat.le_trans (h_lower_b9 j hj9) hyj.1
        have h_in_14188065 : inBracket 14188065 (bracketAt ⟨8, by decide⟩) := by decide
        have h_in_14188067 : inBracket 14188067 (bracketAt ⟨9, by decide⟩) := by decide
        have h_in_14188068 : inBracket 14188068 (bracketAt ⟨9, by decide⟩) := by decide
        by_cases hx_top : xn = 14188066
        · by_cases hy_bot : yn = 14188067
          · left; exact ⟨hx_top, hy_bot⟩
          · right
            have hy_ge68 : 14188068 ≤ yn := by omega
            have h_66_68 : netPayArt96Scaled 14188066 < netPayArt96Scaled 14188068 := by decide
            have h_68_y : netPayArt96Scaled 14188068 ≤ netPayArt96Scaled yn := by
              by_cases h_eq : 14188068 = yn
              · rw [h_eq]; exact Nat.le_refl _
              · exact Nat.le_of_lt (@net_scaled_lt_above_b10 ⟨9, by decide⟩ j (by decide)
                  (show (⟨9, by decide⟩ : Fin 11) ≤ j from hj9) 14188068 yn h_in_14188068 hyj
                  (Nat.lt_of_le_of_ne hy_ge68 h_eq))
            change netPayArt96Scaled xn < netPayArt96Scaled yn
            rw [hx_top]
            exact Nat.lt_of_lt_of_le h_66_68 h_68_y
        · right
          have hx_le65 : xn ≤ 14188065 := by omega
          have h_x_65 : netPayArt96Scaled xn ≤ netPayArt96Scaled 14188065 := by
            by_cases h_eq : xn = 14188065
            · rw [h_eq]; exact Nat.le_refl _
            · exact Nat.le_of_lt (@net_scaled_lt_below_b9 i ⟨8, by decide⟩ hi8 (by decide)
                xn 14188065 hxi h_in_14188065 (Nat.lt_of_le_of_ne hx_le65 h_eq))
          have h_65_67 : netPayArt96Scaled 14188065 < netPayArt96Scaled 14188067 := by decide
          have h_67_y : netPayArt96Scaled 14188067 ≤ netPayArt96Scaled yn := by
            by_cases h_eq : 14188067 = yn
            · rw [h_eq]; exact Nat.le_refl _
            · exact Nat.le_of_lt (@net_scaled_lt_above_b10 ⟨9, by decide⟩ j (by decide)
                (show (⟨9, by decide⟩ : Fin 11) ≤ j from hj9) 14188067 yn h_in_14188067 hyj
                (Nat.lt_of_le_of_ne hy_ge h_eq))
          exact Nat.lt_of_le_of_lt h_x_65 (Nat.lt_of_lt_of_le h_65_67 h_67_y)

/-! ## 5. Subsidio para el Empleo 2026: Cliff, Exact Dead Zone & Zero-Tax Band -/

/-- **Theorem 5 (`subsidio_empleo_cliff_2026`)**:
At the `$11,492.66 MXN` (`1149266`) monthly gross income ceiling of the 2026 Subsidio para
el Empleo decree:
- Gross `$11,492.66` receives `$535.65` credit → net ISR `$355.76` → net pay **`$11,136.90`** (`1113690`).
- Gross `$11,492.67` receives `$0.00` credit → net ISR `$891.41` → net pay **`$10,601.26`** (`1060126`).
- A `$0.01 MXN` gross raise causes a **`$535.64 MXN` (`53564` centavos) drop** in take-home pay. -/
theorem subsidio_empleo_cliff_2026 :
    grossIsrCentavos 1149266 = 89141 ∧
    subsidy2026 1149266 = 53565 ∧
    netIsrWithSubsidy 1149266 = 35576 ∧
    netPayWithSubsidy 1149266 = 1113690 ∧
    grossIsrCentavos 1149267 = 89141 ∧
    subsidy2026 1149267 = 0 ∧
    netIsrWithSubsidy 1149267 = 89141 ∧
    netPayWithSubsidy 1149267 = 1060126 ∧
    netPayWithSubsidy 1149267 < netPayWithSubsidy 1149266 ∧
    netPayWithSubsidy 1149266 - netPayWithSubsidy 1149267 = 53564 := by
  decide

/-- Exact upper centavo of the 2026 Subsidio para el Empleo dead zone (`$12,093.69 MXN`). -/
def breakEvenMinus1 : Centavos := 1209369

/-- Exact first gross income that recovers `$11,136.90` net pay after the cliff (`$12,093.70 MXN`). -/
def firstBreakEven : Centavos := 1209370

private theorem netPayWithSubsidy_eq_art96_above_limit {g : Nat} (hg : 1149266 < g) :
    netPayWithSubsidy g = netPayArt96 g := by
  have hsub : subsidy2026 g = 0 := by
    unfold subsidy2026
    rw [ite_eq_right_iff]
    intro h
    change 1 ≤ g ∧ g ≤ 1149266 at h
    omega
  simp only [netPayWithSubsidy, netIsrWithSubsidy, hsub, Nat.sub_zero, netPayArt96]

/-- **Theorem 6 (`dead_zone_theorem_2026`)**:
Universally over all `g : Nat`, Mexico's 2026 Subsidio para el Empleo creates an exact
`60103`-centavo (`$601.03 MXN`) dead zone `[1149267, 1209369]`:
1. `∀ g, 1149267 ≤ g ∧ g ≤ 1209369 → netPayWithSubsidy g < netPayWithSubsidy 1149266`
2. `netPayWithSubsidy 1209370 = 1113690 ≥ netPayWithSubsidy 1149266`
3. `∀ g, g ≥ 1209370 → netPayWithSubsidy g ≥ netPayWithSubsidy 1149266` -/
theorem dead_zone_theorem_2026 :
    (breakEvenMinus1 - subsidyLimit2026 = 60103) ∧
    (∀ g : Centavos, 1149267 ≤ g ∧ g ≤ breakEvenMinus1 →
      netPayWithSubsidy g < netPayWithSubsidy 1149266) ∧
    (netPayWithSubsidy (breakEvenMinus1 + 1) = 1113690 ∧
     netPayWithSubsidy (breakEvenMinus1 + 1) ≥ netPayWithSubsidy 1149266) ∧
    (∀ g : Centavos, g ≥ breakEvenMinus1 + 1 →
      netPayWithSubsidy g ≥ netPayWithSubsidy 1149266) := by
  refine ⟨by decide, ?_, by decide, ?_⟩
  · intro g ⟨hlo, hhi⟩
    have hlo_nat : 1149267 ≤ (g : Nat) := hlo
    have hhi_nat : (g : Nat) ≤ 1209369 := hhi
    rw [netPayWithSubsidy_eq_art96_above_limit (Nat.lt_of_lt_of_le (by decide : 1149266 < 1149267) hlo_nat)]
    have h_in_g : inBracket g (bracketAt ⟨2, by decide⟩) := by
      change 716852 ≤ (g : Nat) ∧ (g : Nat) ≤ 1259802
      exact ⟨Nat.le_trans (by decide : 716852 ≤ 1149267) hlo_nat,
        Nat.le_trans hhi_nat (by decide : 1209369 ≤ 1259802)⟩
    have h_in_be : inBracket 1209369 (bracketAt ⟨2, by decide⟩) := by decide
    have h_le : netPayArt96 g ≤ netPayArt96 1209369 :=
      (within_bracket_monotone ⟨2, by decide⟩ h_in_g h_in_be hhi_nat).2.1
    have h_lt : netPayArt96 1209369 < netPayWithSubsidy 1149266 := by decide
    exact Nat.lt_of_le_of_lt h_le h_lt
  · intro g hg
    have hg_nat : 1209370 ≤ (g : Nat) := hg
    rw [netPayWithSubsidy_eq_art96_above_limit (Nat.lt_of_lt_of_le (by decide : 1149266 < 1209370) hg_nat)]
    have h_not_cliff : ¬ ((1209370 : Nat) = 14188066 ∧ (g : Nat) = 14188067) := by
      intro ⟨h1, _⟩; exact absurd h1 (by decide)
    have h_mono : netPayArt96 1209370 ≤ netPayArt96 g := by
      rcases pure_art96_net_pay_almost_monotone 1209370 g hg_nat with h_c | h
      · exact absurd h_c h_not_cliff
      · exact h
    have h_eq1 : netPayArt96 1209370 = 1113690 := by decide
    have h_eq2 : netPayWithSubsidy 1149266 = 1113690 := by decide
    rw [h_eq1] at h_mono
    rw [h_eq2]
    exact h_mono

/-- Exact upper centavo up to which the 2026 Subsidio para el Empleo zeroes out ISR
    (`$8,222.83 MXN`). -/
def zeroTaxCeiling2026 : Centavos := 822283

/-- **Theorem 7 (`subsidy_effective_zero_tax_band`)**:
Universally over all `g : Nat`, the `$535.65 MXN` flat subsidy completely eliminates monthly
ISR up to `$8,222.83 MXN` (`822283` centavos), turning strictly positive at `$8,222.84 MXN`
(`822284`) and remaining strictly positive for every `g ≥ 822284`. -/
theorem subsidy_effective_zero_tax_band :
    (∀ g : Centavos, 1 ≤ g ∧ g ≤ zeroTaxCeiling2026 → netIsrWithSubsidy g = 0) ∧
    (netIsrWithSubsidy (zeroTaxCeiling2026 + 1) = 1) ∧
    (∀ g : Centavos, g ≥ zeroTaxCeiling2026 + 1 → 0 < netIsrWithSubsidy g) := by
  refine ⟨?_, by decide, ?_⟩
  · intro g ⟨hg1, hgle⟩
    have hg1_nat : 1 ≤ (g : Nat) := hg1
    have hgle_nat : (g : Nat) ≤ 822283 := hgle
    have h_sub : subsidy2026 g = flatSubsidy2026 := by
      unfold subsidy2026
      have h_lim : (g : Nat) ≤ subsidyLimit2026 :=
        Nat.le_trans hgle_nat (by decide : 822283 ≤ subsidyLimit2026)
      rw [ite_eq_left_iff]
      intro h_neg
      exact absurd ⟨hg1_nat, h_lim⟩ h_neg
    have h_gross_le : grossIsrCentavos g ≤ grossIsrCentavos zeroTaxCeiling2026 :=
      gross_isr_monotone hgle
    have h_ceil : grossIsrCentavos zeroTaxCeiling2026 = flatSubsidy2026 := by decide
    unfold netIsrWithSubsidy
    rw [h_sub, ← h_ceil]
    exact Nat.sub_eq_zero_of_le h_gross_le
  · intro g hg
    have h_gross_ge : grossIsrCentavos (zeroTaxCeiling2026 + 1) ≤ grossIsrCentavos g :=
      gross_isr_monotone hg
    have h_val : grossIsrCentavos (zeroTaxCeiling2026 + 1) = 53566 := by decide
    have h_ge : 53566 ≤ grossIsrCentavos g := h_val ▸ h_gross_ge
    have h_sub_le : subsidy2026 g ≤ 53565 := by
      unfold subsidy2026 flatSubsidy2026
      split
      · exact Nat.le_refl 53565
      · exact Nat.zero_le 53565
    unfold netIsrWithSubsidy
    exact Nat.sub_pos_of_lt (Nat.lt_of_le_of_lt h_sub_le (Nat.lt_of_lt_of_le (by decide : 53565 < 53566) h_ge))

end MxLaw.IsrTarifas
