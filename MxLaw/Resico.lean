/-!
# MxLaw.Resico: Formal Analysis of Mexico's Régimen Simplificado de Confianza (RESICO) & 2027 Cap Reform

Level-3 formalization in pure Lean 4.36.0 (zero imports, zero `sorry`, zero `native_decide`) of:
1. **RESICO Personas Físicas — Monthly Provisional & Annual Tables**
   (LISR Arts. 113-E ¶5, 113-F, 113-I; SCJN `idOrdenamiento=96834`, `reformaId=10`,
   DOF `2026-11-13`, effective `2027-01-01`):
   - Prior 2022–2026 annual eligibility ceiling: `$3,500,000.00 MXN` (`350000000` centavos).
   - Reformed 2027+ annual eligibility ceiling: `$5,000,000.00 MXN` (`500000000` centavos).
   - Non-marginal flat-bracket structure: the applicable rate in basis points multiplies **100%
     of total gross revenue** (no deductions).
2. **RMF 2026 Anexo 8 Annual Art. 152 Tariff**
   (Persona Física con Actividad Empresarial y Profesional):
   11 progressive marginal brackets on net annual profit `profit := revenue - expenses`.

All monetary amounts are represented in exact centavos (`Centavos := Nat`, `100 = $1.00 MXN`)
and rates in basis points (`BasisPoints := Nat`, `10000 = 100.00%`).

What the Lean 4.36.0 kernel proves here:
1. **Tax bounded by 2.5% (`resico_monthly_tax_le_income`, `resico_annual_tax_le_income`)**:
   For all years and all `g : Nat`, RESICO tax never exceeds `g` and never exceeds `g / 40` (2.5%).
2. **All 4 monthly bracket cliffs (`resico_monthly_four_cliffs`)**:
   Exact centavo proof of the `$0.01`-raise net-pay drops at `$25,000.00` (`-$24.99`),
   `$50,000.00` (`-$199.99`), `$83,333.33` (`-$416.66`), and `$208,333.33` (`-$1,041.66`).
3. **All 4 annual bracket cliffs (`resico_annual_four_cliffs`)**:
   Exact centavo proof of the `$0.01`-invoice net-pay drops at `$300,000.00` (`-$299.99`),
   `$600,000.00` (`-$2,399.99`), `$1,000,000.00` (`-$4,999.99`), and `$2,500,000.00`
   (`-$12,499.99 MXN`).
4. **Universal top dead-zone theorems (`resico_monthly_top_dead_zone`,
   `resico_annual_top_dead_zone`)**:
   - Monthly: `[20833334, 20940170]` (`$1,068.37 MXN` wide) yields strictly less net pay than
     `$208,333.33`; exact break-even at `$209,401.71` (`20940171`), and `≥` through the cap.
   - Annual: `[250000001, 251282050]` (`$12,820.50 MXN` wide) yields strictly less net pay than
     `$2,500,000.00`; exact break-even at `$2,512,820.51` (`251282051`), and `≥` through the cap.
5. **Provisional withholding lumpiness penalty (`resico_lumpiness_penalty`)**:
   Constructive proof that two taxpayers with identical `$240,000.00/yr` revenue (steady
   `$20,000/mo × 12` vs. lumpy `$240,000 × 1 + $0 × 11`) owe identical `$2,400.00` annual
   Art. 113-F ISR yet suffer `$2,400.00` vs. `$6,000.00` monthly provisional withholding (`2.5×`
   cash-flow penalty until April annual reconciliation).
6. **RESICO vs. Art. 152 regimes (`resico_vs_art152_low_expense_advantage`,
   `resico_vs_art152_high_expense_crossover`)**:
   - At 20% expenses (80% margin), RESICO saves `$729,743.11` at `$3.5M` (2026 cap) and
     `$1,100,243.11` at `$5.0M` (2027 cap).
   - At 90% expenses (10% margin), Art. 152 beats RESICO by `$35,400.10` at `$3.5M` and
     `$39,226.14` at `$5.0M`.
7. **2027 statutory cap expansion savings (`resico_2027_cap_expansion_savings`)**:
   Exact annual ISR savings from the DOF `2026-11-13` cap increase (`$3.5M → $5.0M`) for an
   80%-margin taxpayer: `$976,743.11` at `$4,500,000.00` and `$1,100,243.11` at `$5,000,000.00`.

This is a formal mathematical model of published statutory tables and formulas, not legal,
accounting, or tax advice.
-/

namespace MxLaw.Resico

/-! ## 1. Core Types, Eligibility Ceilings & Statutory Tables -/

/-- Exact monetary amount in centavos (`100 = $1.00 MXN`). -/
abbrev Centavos := Nat

/-- Exact rate in basis points (`10000 = 100.00%`, `100 = 1.00%`, `250 = 2.50%`). -/
abbrev BasisPoints := Nat

/-- Statutory RESICO cap regime:
    - `y2026`: 2022–2026 regime (`$3,500,000.00 MXN` ceiling)
    - `y2027`: DOF `2026-11-13` reform effective `2027-01-01` (`$5,000,000.00 MXN` ceiling) -/
inductive ResicoYear where
  | y2026
  | y2027
  deriving Repr, DecidableEq

/-- Annual gross-revenue eligibility ceiling (LISR Art. 113-E ¶1 & ¶5) in centavos. -/
def resicoCeiling : ResicoYear → Centavos
  | .y2026 => 350000000
  | .y2027 => 500000000

/-- Positive gross revenue within the statutory RESICO ceiling for `yr`. -/
def resicoEligible (yr : ResicoYear) (g : Centavos) : Prop :=
  1 ≤ g ∧ g ≤ resicoCeiling yr

instance (yr : ResicoYear) (g : Centavos) : Decidable (resicoEligible yr g) :=
  inferInstanceAs (Decidable (1 ≤ g ∧ g ≤ resicoCeiling yr))

/-- RESICO monthly effective rate in basis points (LISR Art. 113-E ¶5).
    Returns `0` when `g = 0` or `g > resicoCeiling yr`. -/
def resicoMonthlyRateBps (yr : ResicoYear) (g : Centavos) : BasisPoints :=
  if g = 0 then 0
  else if g ≤ 2500000 then 100
  else if g ≤ 5000000 then 110
  else if g ≤ 8333333 then 150
  else if g ≤ 20833333 then 200
  else if g ≤ resicoCeiling yr then 250
  else 0

/-- Monthly provisional RESICO ISR (non-marginal: rate applies to 100% of gross revenue `g`,
    truncated to exact centavos). -/
def resicoMonthlyTax (yr : ResicoYear) (g : Centavos) : Centavos :=
  (g * resicoMonthlyRateBps yr g) / 10000

/-- Net monthly revenue after RESICO provisional ISR. -/
def resicoMonthlyNet (yr : ResicoYear) (g : Centavos) : Centavos :=
  g - resicoMonthlyTax yr g

/-- RESICO annual effective rate in basis points (LISR Art. 113-F).
    Returns `0` when `g = 0` or `g > resicoCeiling yr`. -/
def resicoAnnualRateBps (yr : ResicoYear) (g : Centavos) : BasisPoints :=
  if g = 0 then 0
  else if g ≤ 30000000 then 100
  else if g ≤ 60000000 then 110
  else if g ≤ 100000000 then 150
  else if g ≤ 250000000 then 200
  else if g ≤ resicoCeiling yr then 250
  else 0

/-- Annual RESICO ISR (non-marginal: rate applies to 100% of gross revenue `g`,
    truncated to exact centavos). -/
def resicoAnnualTax (yr : ResicoYear) (g : Centavos) : Centavos :=
  (g * resicoAnnualRateBps yr g) / 10000

/-- Net annual revenue after RESICO ISR. -/
def resicoAnnualNet (yr : ResicoYear) (g : Centavos) : Centavos :=
  g - resicoAnnualTax yr g

/-- One bracket of the RMF 2026 Anexo 8 annual LISR Art. 152 tariff. -/
structure Art152Bracket where
  lower : Centavos
  upper : Option Centavos
  fixedFee : Centavos
  rateBps : BasisPoints
  deriving Repr, DecidableEq

/-- Indexed constructor for the 11 official annual brackets of RMF 2026 Anexo 8 (Art. 152). -/
def art152BracketAt (i : Fin 11) : Art152Bracket :=
  match i.val with
  | 0  => { lower := 1,         upper := some 1013511,   fixedFee := 0,         rateBps := 192 }
  | 1  => { lower := 1013512,   upper := some 8602211,   fixedFee := 19459,     rateBps := 640 }
  | 2  => { lower := 8602212,   upper := some 15117619,  fixedFee := 505137,    rateBps := 1088 }
  | 3  => { lower := 15117620,  upper := some 17573566,  fixedFee := 1214013,   rateBps := 1600 }
  | 4  => { lower := 17573567,  upper := some 21040369,  fixedFee := 1606964,   rateBps := 1792 }
  | 5  => { lower := 21040370,  upper := some 42435397,  fixedFee := 2228214,   rateBps := 2136 }
  | 6  => { lower := 42435398,  upper := some 66884014,  fixedFee := 6798192,   rateBps := 2352 }
  | 7  => { lower := 66884015,  upper := some 127692598, fixedFee := 12548507,  rateBps := 3000 }
  | 8  => { lower := 127692599, upper := some 170256797, fixedFee := 30791081,  rateBps := 3200 }
  | 9  => { lower := 170256798, upper := some 510770392, fixedFee := 44411623,  rateBps := 3400 }
  | _  => { lower := 510770393, upper := none,           fixedFee := 160186246, rateBps := 3500 }

/-- All 11 official annual Art. 152 brackets in ascending order. -/
def art152Brackets2026 : List Art152Bracket :=
  (List.finRange 11).map art152BracketAt

/-- Upper bound check for an optional bracket ceiling. -/
def upperOk (p : Centavos) : Option Centavos → Prop
  | some u => p ≤ u
  | none   => True

instance (p : Centavos) (u : Option Centavos) : Decidable (upperOk p u) :=
  match u with
  | some _ => inferInstanceAs (Decidable (p ≤ _))
  | none   => inferInstanceAs (Decidable True)

/-- Membership of net annual profit `p` in an Art. 152 bracket `b`. -/
def inArt152Bracket (p : Centavos) (b : Art152Bracket) : Prop :=
  b.lower ≤ p ∧ upperOk p b.upper

instance (p : Centavos) (b : Art152Bracket) : Decidable (inArt152Bracket p b) :=
  inferInstanceAs (Decidable (b.lower ≤ p ∧ upperOk p b.upper))

/-- Locate the unique Art. 152 bracket matching net profit `p` (if `p ≥ 1`). -/
def findArt152Bracket (p : Centavos) : Option Art152Bracket :=
  art152Brackets2026.find? (fun b => decide (inArt152Bracket p b))

/-- Scaled annual Art. 152 ISR in units of `1/10000` of a centavo (`0` when `profit = 0`). -/
def art152AnnualTaxScaled (profit : Centavos) : Nat :=
  match findArt152Bracket profit with
  | none   => 0
  | some b => 10000 * b.fixedFee + (profit - b.lower) * b.rateBps

/-- Annual LISR Art. 152 ISR truncated to exact centavos on net profit `profit = revenue - expenses`. -/
def art152AnnualTax (profit : Centavos) : Centavos :=
  art152AnnualTaxScaled profit / 10000

/-- Net annual profit after Art. 152 ISR. -/
def art152AnnualNet (profit : Centavos) : Centavos :=
  profit - art152AnnualTax profit

/-- Regime-effective annual ISR for a taxpayer otherwise meeting RESICO requirements:
    uses RESICO Art. 113-F while `revenue` is eligible under `yr`, and falls back to
    Art. 152 on `revenue - expenses` once the statutory cap is exceeded. -/
def effectiveAnnualIsr (yr : ResicoYear) (revenue expenses : Centavos) : Centavos :=
  if resicoEligible yr revenue then resicoAnnualTax yr revenue
  else art152AnnualTax (revenue - expenses)

/-! ## 2. Art. 152 Partition & RESICO Tax-Bound Theorems -/

private theorem art152BracketAt_mem (i : Fin 11) : art152BracketAt i ∈ art152Brackets2026 :=
  List.mem_map.mpr ⟨i, List.mem_finRange i, rfl⟩

private theorem mem_art152Brackets2026_iff (b : Art152Bracket) :
    b ∈ art152Brackets2026 ↔ ∃ i : Fin 11, art152BracketAt i = b := by
  simp only [art152Brackets2026, List.mem_map, List.mem_finRange, true_and]

private theorem art152BracketIdx_exists (p : Nat) (hp : 1 ≤ p) :
    ∃ i : Fin 11, inArt152Bracket p (art152BracketAt i) := by
  by_cases h0 : p ≤ 1013511
  · refine ⟨⟨0, by decide⟩, ?_⟩; change 1 ≤ p ∧ p ≤ 1013511; exact ⟨hp, h0⟩
  · by_cases h1 : p ≤ 8602211
    · refine ⟨⟨1, by decide⟩, ?_⟩; change 1013512 ≤ p ∧ p ≤ 8602211; exact ⟨by omega, h1⟩
    · by_cases h2 : p ≤ 15117619
      · refine ⟨⟨2, by decide⟩, ?_⟩; change 8602212 ≤ p ∧ p ≤ 15117619; exact ⟨by omega, h2⟩
      · by_cases h3 : p ≤ 17573566
        · refine ⟨⟨3, by decide⟩, ?_⟩; change 15117620 ≤ p ∧ p ≤ 17573566; exact ⟨by omega, h3⟩
        · by_cases h4 : p ≤ 21040369
          · refine ⟨⟨4, by decide⟩, ?_⟩; change 17573567 ≤ p ∧ p ≤ 21040369; exact ⟨by omega, h4⟩
          · by_cases h5 : p ≤ 42435397
            · refine ⟨⟨5, by decide⟩, ?_⟩; change 21040370 ≤ p ∧ p ≤ 42435397; exact ⟨by omega, h5⟩
            · by_cases h6 : p ≤ 66884014
              · refine ⟨⟨6, by decide⟩, ?_⟩; change 42435398 ≤ p ∧ p ≤ 66884014; exact ⟨by omega, h6⟩
              · by_cases h7 : p ≤ 127692598
                · refine ⟨⟨7, by decide⟩, ?_⟩; change 66884015 ≤ p ∧ p ≤ 127692598; exact ⟨by omega, h7⟩
                · by_cases h8 : p ≤ 170256797
                  · refine ⟨⟨8, by decide⟩, ?_⟩; change 127692599 ≤ p ∧ p ≤ 170256797; exact ⟨by omega, h8⟩
                  · by_cases h9 : p ≤ 510770392
                    · refine ⟨⟨9, by decide⟩, ?_⟩; change 170256798 ≤ p ∧ p ≤ 510770392; exact ⟨by omega, h9⟩
                    · refine ⟨⟨10, by decide⟩, ?_⟩; change 510770393 ≤ p ∧ True; exact ⟨by omega, trivial⟩

/-- Every positive annual profit `p ≥ 1` belongs to at least one bracket of `art152Brackets2026`. -/
theorem art152_brackets_cover_all_positive (p : Centavos) (hp : 1 ≤ p) :
    ∃ b ∈ art152Brackets2026, inArt152Bracket p b := by
  obtain ⟨i, hi⟩ := art152BracketIdx_exists p hp
  exact ⟨art152BracketAt i, art152BracketAt_mem i, hi⟩

private def upperLt : Option Centavos → Centavos → Prop
  | some u, lo => u < lo
  | none,   _  => False

private instance (u : Option Centavos) (lo : Centavos) : Decidable (upperLt u lo) :=
  match u with
  | some _ => inferInstanceAs (Decidable (_ < lo))
  | none   => inferInstanceAs (Decidable False)

private theorem art152_strictly_separated :
    ∀ a b : Fin 11, a < b → upperLt (art152BracketAt a).upper (art152BracketAt b).lower := by
  decide

private theorem inArt152Bracket_lt_upper {p : Nat} {u : Option Centavos} {lo : Nat}
    (hu : upperOk p u) (hlt : upperLt u lo) : p < lo := by
  cases u with
  | none => exact False.elim hlt
  | some x => exact Nat.lt_of_le_of_lt hu hlt

/-- No annual profit `p` belongs to two distinct Art. 152 brackets. -/
theorem art152_brackets_disjoint (p : Centavos) (b₁ b₂ : Art152Bracket)
    (hb₁ : b₁ ∈ art152Brackets2026) (hb₂ : b₂ ∈ art152Brackets2026)
    (hin₁ : inArt152Bracket p b₁) (hin₂ : inArt152Bracket p b₂) : b₁ = b₂ := by
  obtain ⟨i, rfl⟩ := (mem_art152Brackets2026_iff b₁).mp hb₁
  obtain ⟨j, rfl⟩ := (mem_art152Brackets2026_iff b₂).mp hb₂
  have hij_eq : i = j := by
    rcases Nat.lt_trichotomy i.val j.val with hij | heq | hji
    · exact absurd (inArt152Bracket_lt_upper hin₁.2 (art152_strictly_separated i j hij))
        (Nat.not_lt_of_le hin₂.1)
    · exact Fin.ext heq
    · exact absurd (inArt152Bracket_lt_upper hin₂.2 (art152_strictly_separated j i hji))
        (Nat.not_lt_of_le hin₁.1)
  exact congrArg art152BracketAt hij_eq

/-- Marginal rates strictly increase across all 11 brackets of RMF 2026 Art. 152. -/
theorem art152_marginal_rates_strictly_increasing :
    ∀ i : Fin 10, (art152BracketAt i.castSucc).rateBps < (art152BracketAt i.succ).rateBps := by
  decide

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

private theorem art152_rate_le_3500 (i : Fin 11) : (art152BracketAt i).rateBps ≤ 3500 := by
  revert i; decide

private theorem art152_fixed_le_lower (i : Fin 11) :
    (art152BracketAt i).fixedFee ≤ (art152BracketAt i).lower := by
  revert i; decide

/-- Annual Art. 152 ISR never exceeds net annual profit `p`. -/
theorem art152_tax_le_profit (p : Centavos) : art152AnnualTax p ≤ p := by
  dsimp only [Centavos] at *
  by_cases hp : p = 0
  · subst hp; decide
  · have hp1 : 1 ≤ p := Nat.pos_of_ne_zero hp
    obtain ⟨i, hi⟩ := art152BracketIdx_exists p hp1
    have hfind : findArt152Bracket p = some (art152BracketAt i) := by
      unfold findArt152Bracket
      apply list_find_eq_some_of_unique _ art152Brackets2026 (art152BracketAt i)
        (art152BracketAt_mem i) (decide_eq_true hi)
      intro y hy hpy
      rw [decide_eq_true_iff] at hpy
      exact art152_brackets_disjoint p y (art152BracketAt i) hy (art152BracketAt_mem i) hpy hi
    have hscaled : art152AnnualTaxScaled p ≤ 10000 * p := by
      unfold art152AnnualTaxScaled
      rw [hfind]
      dsimp only
      have hrate10 : (art152BracketAt i).rateBps ≤ 10000 :=
        Nat.le_trans (art152_rate_le_3500 i) (by decide)
      have h1 : (p - (art152BracketAt i).lower) * (art152BracketAt i).rateBps ≤
          (p - (art152BracketAt i).lower) * 10000 :=
        Nat.mul_le_mul_left _ hrate10
      have h2 : 10000 * (art152BracketAt i).fixedFee ≤ 10000 * (art152BracketAt i).lower :=
        Nat.mul_le_mul_left 10000 (art152_fixed_le_lower i)
      have h3 : 10000 * (art152BracketAt i).lower +
          (p - (art152BracketAt i).lower) * 10000 = 10000 * p := by
        rw [Nat.mul_comm (p - (art152BracketAt i).lower) 10000, ← Nat.mul_add,
          Nat.add_sub_of_le hi.1]
      exact Nat.le_trans (Nat.add_le_add h2 h1) (Nat.le_of_eq h3)
    unfold art152AnnualTax
    exact Nat.div_le_of_le_mul hscaled

private theorem resicoMonthlyRateBps_le_250 (yr : ResicoYear) (g : Centavos) :
    resicoMonthlyRateBps yr g ≤ 250 := by
  unfold resicoMonthlyRateBps
  repeat' split
  all_goals decide

private theorem resicoAnnualRateBps_le_250 (yr : ResicoYear) (g : Centavos) :
    resicoAnnualRateBps yr g ≤ 250 := by
  unfold resicoAnnualRateBps
  repeat' split
  all_goals decide

/-- **Theorem 1a (`resico_monthly_tax_le_income`)**:
For every cap regime and gross income `g`, monthly RESICO ISR never exceeds `g` and never
exceeds `g / 40` (2.5% statutory ceiling). -/
theorem resico_monthly_tax_le_income (yr : ResicoYear) (g : Centavos) :
    resicoMonthlyTax yr g ≤ g ∧ resicoMonthlyTax yr g ≤ g / 40 := by
  have hrate : resicoMonthlyRateBps yr g ≤ 250 := resicoMonthlyRateBps_le_250 yr g
  have hmul : g * resicoMonthlyRateBps yr g ≤ g * 250 := Nat.mul_le_mul_left g hrate
  have hdiv : (g * resicoMonthlyRateBps yr g) / 10000 ≤ (g * 250) / 10000 :=
    Nat.div_le_div_right hmul
  have h40 : (g * 250) / 10000 = g / 40 := by
    have hten : (10000 : Nat) = 40 * 250 := by decide
    rw [hten, Nat.mul_div_mul_right g 40 (by decide : 0 < 250)]
  have hle40 : resicoMonthlyTax yr g ≤ g / 40 := by
    unfold resicoMonthlyTax
    rw [← h40]
    exact hdiv
  exact ⟨Nat.le_trans hle40 (Nat.div_le_self g 40), hle40⟩

/-- **Theorem 1b (`resico_annual_tax_le_income`)**:
For every cap regime and gross income `g`, annual RESICO ISR never exceeds `g` and never
exceeds `g / 40` (2.5% statutory ceiling). -/
theorem resico_annual_tax_le_income (yr : ResicoYear) (g : Centavos) :
    resicoAnnualTax yr g ≤ g ∧ resicoAnnualTax yr g ≤ g / 40 := by
  have hrate : resicoAnnualRateBps yr g ≤ 250 := resicoAnnualRateBps_le_250 yr g
  have hmul : g * resicoAnnualRateBps yr g ≤ g * 250 := Nat.mul_le_mul_left g hrate
  have hdiv : (g * resicoAnnualRateBps yr g) / 10000 ≤ (g * 250) / 10000 :=
    Nat.div_le_div_right hmul
  have h40 : (g * 250) / 10000 = g / 40 := by
    have hten : (10000 : Nat) = 40 * 250 := by decide
    rw [hten, Nat.mul_div_mul_right g 40 (by decide : 0 < 250)]
  have hle40 : resicoAnnualTax yr g ≤ g / 40 := by
    unfold resicoAnnualTax
    rw [← h40]
    exact hdiv
  exact ⟨Nat.le_trans hle40 (Nat.div_le_self g 40), hle40⟩

/-! ## 3. Exact Centavo Proofs of All Four Monthly & Annual Cliffs -/

/-- **Theorem 2 (`resico_monthly_four_cliffs`)**:
Exact centavo verification of all four LISR Art. 113-E ¶5 monthly bracket cliffs under both
2026 and 2027 ceilings. A `$0.01 MXN` revenue increase triggers immediate net-pay drops of:
- `$25,000.00 → $25,000.01`: `-$24.99` (`2499` centavos)
- `$50,000.00 → $50,000.01`: `-$199.99` (`19999` centavos)
- `$83,333.33 → $83,333.34`: `-$416.66` (`41666` centavos)
- `$208,333.33 → $208,333.34`: `-$1,041.66` (`104166` centavos) -/
theorem resico_monthly_four_cliffs (yr : ResicoYear) :
    (resicoMonthlyTax yr 2500000 = 25000 ∧ resicoMonthlyTax yr 2500001 = 27500 ∧
     resicoMonthlyNet yr 2500000 = 2475000 ∧ resicoMonthlyNet yr 2500001 = 2472501 ∧
     resicoMonthlyNet yr 2500001 < resicoMonthlyNet yr 2500000 ∧
     resicoMonthlyNet yr 2500000 - resicoMonthlyNet yr 2500001 = 2499) ∧
    (resicoMonthlyTax yr 5000000 = 55000 ∧ resicoMonthlyTax yr 5000001 = 75000 ∧
     resicoMonthlyNet yr 5000000 = 4945000 ∧ resicoMonthlyNet yr 5000001 = 4925001 ∧
     resicoMonthlyNet yr 5000001 < resicoMonthlyNet yr 5000000 ∧
     resicoMonthlyNet yr 5000000 - resicoMonthlyNet yr 5000001 = 19999) ∧
    (resicoMonthlyTax yr 8333333 = 124999 ∧ resicoMonthlyTax yr 8333334 = 166666 ∧
     resicoMonthlyNet yr 8333333 = 8208334 ∧ resicoMonthlyNet yr 8333334 = 8166668 ∧
     resicoMonthlyNet yr 8333334 < resicoMonthlyNet yr 8333333 ∧
     resicoMonthlyNet yr 8333333 - resicoMonthlyNet yr 8333334 = 41666) ∧
    (resicoMonthlyTax yr 20833333 = 416666 ∧ resicoMonthlyTax yr 20833334 = 520833 ∧
     resicoMonthlyNet yr 20833333 = 20416667 ∧ resicoMonthlyNet yr 20833334 = 20312501 ∧
     resicoMonthlyNet yr 20833334 < resicoMonthlyNet yr 20833333 ∧
     resicoMonthlyNet yr 20833333 - resicoMonthlyNet yr 20833334 = 104166) := by
  cases yr <;> decide

/-- **Theorem 3 (`resico_annual_four_cliffs`)**:
Exact centavo verification of all four LISR Art. 113-F annual bracket cliffs under both 2026
and 2027 ceilings. A `$0.01 MXN` invoice triggers immediate net-pay drops of:
- `$300,000.00 → $300,000.01`: `-$299.99` (`29999` centavos)
- `$600,000.00 → $600,000.01`: `-$2,399.99` (`239999` centavos)
- `$1,000,000.00 → $1,000,000.01`: `-$4,999.99` (`499999` centavos)
- `$2,500,000.00 → $2,500,000.01`: `-$12,499.99 MXN` (`1249999` centavos) -/
theorem resico_annual_four_cliffs (yr : ResicoYear) :
    (resicoAnnualTax yr 30000000 = 300000 ∧ resicoAnnualTax yr 30000001 = 330000 ∧
     resicoAnnualNet yr 30000000 = 29700000 ∧ resicoAnnualNet yr 30000001 = 29670001 ∧
     resicoAnnualNet yr 30000001 < resicoAnnualNet yr 30000000 ∧
     resicoAnnualNet yr 30000000 - resicoAnnualNet yr 30000001 = 29999) ∧
    (resicoAnnualTax yr 60000000 = 660000 ∧ resicoAnnualTax yr 60000001 = 900000 ∧
     resicoAnnualNet yr 60000000 = 59340000 ∧ resicoAnnualNet yr 60000001 = 59100001 ∧
     resicoAnnualNet yr 60000001 < resicoAnnualNet yr 60000000 ∧
     resicoAnnualNet yr 60000000 - resicoAnnualNet yr 60000001 = 239999) ∧
    (resicoAnnualTax yr 100000000 = 1500000 ∧ resicoAnnualTax yr 100000001 = 2000000 ∧
     resicoAnnualNet yr 100000000 = 98500000 ∧ resicoAnnualNet yr 100000001 = 98000001 ∧
     resicoAnnualNet yr 100000001 < resicoAnnualNet yr 100000000 ∧
     resicoAnnualNet yr 100000000 - resicoAnnualNet yr 100000001 = 499999) ∧
    (resicoAnnualTax yr 250000000 = 5000000 ∧ resicoAnnualTax yr 250000001 = 6250000 ∧
     resicoAnnualNet yr 250000000 = 245000000 ∧ resicoAnnualNet yr 250000001 = 243750001 ∧
     resicoAnnualNet yr 250000001 < resicoAnnualNet yr 250000000 ∧
     resicoAnnualNet yr 250000000 - resicoAnnualNet yr 250000001 = 1249999) := by
  cases yr <;> decide

/-! ## 4. Universal Top Dead-Zone Theorems -/

/-- Upper centavo of the 4th monthly RESICO bracket (`$208,333.33 MXN`). -/
def monthlyTopThreshold : Centavos := 20833333

/-- Exact first break-even monthly revenue after the `$208,333.33` cliff (`$209,401.71 MXN`). -/
def monthlyTopBreakEven : Centavos := 20940171

/-- Upper centavo of the 4th annual RESICO bracket (`$2,500,000.00 MXN`). -/
def annualTopThreshold : Centavos := 250000000

/-- Exact first break-even annual revenue after the `$2,500,000.00` cliff (`$2,512,820.51 MXN`). -/
def annualTopBreakEven : Centavos := 251282051

private theorem resicoMonthlyRateBps_top_band {yr : ResicoYear} {g : Nat}
    (hlo : 20833334 ≤ g) (hhi : g ≤ resicoCeiling yr) :
    resicoMonthlyRateBps yr g = 250 := by
  unfold resicoMonthlyRateBps
  have h0 : ¬ g = 0 := by omega
  have h1 : ¬ g ≤ 2500000 := by omega
  have h2 : ¬ g ≤ 5000000 := by omega
  have h3 : ¬ g ≤ 8333333 := by omega
  have h4 : ¬ g ≤ 20833333 := by omega
  simp only [h0, h1, h2, h3, h4, hhi, ↓reduceIte]

private theorem resicoAnnualRateBps_top_band {yr : ResicoYear} {g : Nat}
    (hlo : 250000001 ≤ g) (hhi : g ≤ resicoCeiling yr) :
    resicoAnnualRateBps yr g = 250 := by
  unfold resicoAnnualRateBps
  have h0 : ¬ g = 0 := by omega
  have h1 : ¬ g ≤ 30000000 := by omega
  have h2 : ¬ g ≤ 60000000 := by omega
  have h3 : ¬ g ≤ 100000000 := by omega
  have h4 : ¬ g ≤ 250000000 := by omega
  simp only [h0, h1, h2, h3, h4, hhi, ↓reduceIte]

/-- **Theorem 4a (`resico_monthly_top_dead_zone`)**:
Universally over all `yr : ResicoYear` and `g : Centavos`:
1. The top monthly dead zone `[20833334, 20940170]` spans `106837` centavos (`$1,068.37 MXN`).
2. Every `g` in `[20833334, 20940170]` yields strictly less net revenue than `$208,333.33`
   (`20416667` centavos).
3. `20940171` (`$209,401.71 MXN`) breaks even exactly (`20416667` centavos).
4. Every `g` from `20940171` up to `resicoCeiling yr` yields `≥ 20416667` centavos net. -/
theorem resico_monthly_top_dead_zone (yr : ResicoYear) :
    (monthlyTopBreakEven - 1 - monthlyTopThreshold = 106837) ∧
    (∀ g : Centavos, 20833334 ≤ g ∧ g ≤ 20940170 →
      resicoMonthlyNet yr g < resicoMonthlyNet yr monthlyTopThreshold) ∧
    (resicoMonthlyNet yr monthlyTopBreakEven = 20416667 ∧
     resicoMonthlyNet yr monthlyTopBreakEven ≥ resicoMonthlyNet yr monthlyTopThreshold) ∧
    (∀ g : Centavos, monthlyTopBreakEven ≤ g ∧ g ≤ resicoCeiling yr →
      resicoMonthlyNet yr g ≥ resicoMonthlyNet yr monthlyTopThreshold) := by
  have hthresh : resicoMonthlyNet yr monthlyTopThreshold = 20416667 := by cases yr <;> decide
  have hbe : resicoMonthlyNet yr monthlyTopBreakEven = 20416667 := by cases yr <;> decide
  have hceil_ge : 20940170 ≤ resicoCeiling yr := by cases yr <;> decide
  refine ⟨by decide, ?_, ⟨hbe, by rw [hbe, hthresh]; exact Nat.le_refl _⟩, ?_⟩
  · intro g ⟨hlo, hhi⟩
    dsimp only [resicoMonthlyNet, resicoMonthlyTax, Centavos] at *
    have hhi_ceil : g ≤ resicoCeiling yr := Nat.le_trans hhi hceil_ge
    have hrate : resicoMonthlyRateBps yr g = 250 := resicoMonthlyRateBps_top_band hlo hhi_ceil
    rw [hrate, hthresh]
    omega
  · intro g ⟨hlo, hhi⟩
    dsimp only [resicoMonthlyNet, resicoMonthlyTax, monthlyTopBreakEven, Centavos] at *
    have hlo_top : 20833334 ≤ g := Nat.le_trans (by decide : 20833334 ≤ 20940171) hlo
    have hrate : resicoMonthlyRateBps yr g = 250 := resicoMonthlyRateBps_top_band hlo_top hhi
    rw [hrate, hthresh]
    omega

/-- **Theorem 4b (`resico_annual_top_dead_zone`)**:
Universally over all `yr : ResicoYear` and `g : Centavos`:
1. The top annual dead zone `[250000001, 251282050]` spans `1282050` centavos (`$12,820.50 MXN`).
2. Every `g` in `[250000001, 251282050]` yields strictly less net revenue than `$2,500,000.00`
   (`245000000` centavos).
3. `251282051` (`$2,512,820.51 MXN`) breaks even exactly (`245000000` centavos).
4. Every `g` from `251282051` up to `resicoCeiling yr` yields `≥ 245000000` centavos net. -/
theorem resico_annual_top_dead_zone (yr : ResicoYear) :
    (annualTopBreakEven - 1 - annualTopThreshold = 1282050) ∧
    (∀ g : Centavos, 250000001 ≤ g ∧ g ≤ 251282050 →
      resicoAnnualNet yr g < resicoAnnualNet yr annualTopThreshold) ∧
    (resicoAnnualNet yr annualTopBreakEven = 245000000 ∧
     resicoAnnualNet yr annualTopBreakEven ≥ resicoAnnualNet yr annualTopThreshold) ∧
    (∀ g : Centavos, annualTopBreakEven ≤ g ∧ g ≤ resicoCeiling yr →
      resicoAnnualNet yr g ≥ resicoAnnualNet yr annualTopThreshold) := by
  have hthresh : resicoAnnualNet yr annualTopThreshold = 245000000 := by cases yr <;> decide
  have hbe : resicoAnnualNet yr annualTopBreakEven = 245000000 := by cases yr <;> decide
  have hceil_ge : 251282050 ≤ resicoCeiling yr := by cases yr <;> decide
  refine ⟨by decide, ?_, ⟨hbe, by rw [hbe, hthresh]; exact Nat.le_refl _⟩, ?_⟩
  · intro g ⟨hlo, hhi⟩
    dsimp only [resicoAnnualNet, resicoAnnualTax, Centavos] at *
    have hhi_ceil : g ≤ resicoCeiling yr := Nat.le_trans hhi hceil_ge
    have hrate : resicoAnnualRateBps yr g = 250 := resicoAnnualRateBps_top_band hlo hhi_ceil
    rw [hrate, hthresh]
    omega
  · intro g ⟨hlo, hhi⟩
    dsimp only [resicoAnnualNet, resicoAnnualTax, annualTopBreakEven, Centavos] at *
    have hlo_top : 250000001 ≤ g := Nat.le_trans (by decide : 250000001 ≤ 251282051) hlo
    have hrate : resicoAnnualRateBps yr g = 250 := resicoAnnualRateBps_top_band hlo_top hhi
    rw [hrate, hthresh]
    omega

/-! ## 5. Monthly Provisional Withholding Lumpiness Penalty -/

/-- Sum of a list of centavo amounts. -/
def listSum : List Centavos → Centavos
  | []      => 0
  | x :: xs => x + listSum xs

/-- Taxpayer A: steady `$20,000.00 MXN` billed each month for 12 months (`$240,000.00/yr`). -/
def steadyMonthlySchedule : List Centavos :=
  List.replicate 12 2000000

/-- Taxpayer B: lumpy `$240,000.00 MXN` billed in a single month and `$0.00` in the other 11
    (`$240,000.00/yr`). -/
def lumpyMonthlySchedule : List Centavos :=
  24000000 :: List.replicate 11 0

/-- Total annual cash withheld across 12 monthly provisional RESICO filings (LISR Art. 113-E ¶5). -/
def annualProvisionalMonthlyTax (yr : ResicoYear) (months : List Centavos) : Centavos :=
  listSum (months.map (resicoMonthlyTax yr))

/-- **Theorem 5 (`resico_lumpiness_penalty`)**:
Constructive proof that two taxpayers with identical `$240,000.00 MXN` annual revenue and
identical `$2,400.00 MXN` annual Art. 113-F liability suffer strictly different monthly
provisional withholding: `$2,400.00` (`240000`) for steady monthly billing vs. `$6,000.00`
(`600000`) for single-month lumpy billing — a `2.5×` cash-flow withholding penalty (`$3,600.00`
excess held until April annual reconciliation). -/
theorem resico_lumpiness_penalty (yr : ResicoYear) :
    steadyMonthlySchedule.length = 12 ∧
    lumpyMonthlySchedule.length = 12 ∧
    listSum steadyMonthlySchedule = 24000000 ∧
    listSum lumpyMonthlySchedule = 24000000 ∧
    resicoAnnualTax yr (listSum steadyMonthlySchedule) = 240000 ∧
    resicoAnnualTax yr (listSum lumpyMonthlySchedule) = 240000 ∧
    annualProvisionalMonthlyTax yr steadyMonthlySchedule = 240000 ∧
    annualProvisionalMonthlyTax yr lumpyMonthlySchedule = 600000 ∧
    annualProvisionalMonthlyTax yr steadyMonthlySchedule <
      annualProvisionalMonthlyTax yr lumpyMonthlySchedule ∧
    2 * annualProvisionalMonthlyTax yr lumpyMonthlySchedule =
      5 * annualProvisionalMonthlyTax yr steadyMonthlySchedule ∧
    annualProvisionalMonthlyTax yr lumpyMonthlySchedule -
      annualProvisionalMonthlyTax yr steadyMonthlySchedule = 360000 := by
  cases yr <;> decide

/-! ## 6. RESICO vs. Art. 152 Comparison & 2027 Cap-Expansion Savings -/

/-- **Theorem 6a (`resico_vs_art152_low_expense_advantage`)**:
For a low-expense service provider (20% deductible expenses, 80% net profit margin):
- At `$3,500,000.00` (2026 cap, `$2,800,000.00` profit): RESICO ISR is `$87,500.00` (`8750000`)
  vs. Art. 152 ISR `$817,243.11` (`81724311`), a **`$729,743.11` (`72974311`)** advantage.
- At `$5,000,000.00` (2027 cap, `$4,000,000.00` profit): RESICO ISR is `$125,000.00` (`12500000`)
  vs. Art. 152 ISR `$1,225,243.11` (`122524311`), a **`$1,100,243.11` (`110024311`)** advantage. -/
theorem resico_vs_art152_low_expense_advantage :
    (resicoAnnualTax .y2026 350000000 = 8750000 ∧
     art152AnnualTax (350000000 - 70000000) = 81724311 ∧
     resicoAnnualTax .y2026 350000000 < art152AnnualTax (350000000 - 70000000) ∧
     art152AnnualTax (350000000 - 70000000) - resicoAnnualTax .y2026 350000000 = 72974311) ∧
    (resicoAnnualTax .y2027 500000000 = 12500000 ∧
     art152AnnualTax (500000000 - 100000000) = 122524311 ∧
     resicoAnnualTax .y2027 500000000 < art152AnnualTax (500000000 - 100000000) ∧
     art152AnnualTax (500000000 - 100000000) - resicoAnnualTax .y2027 500000000 = 110024311) := by
  decide

/-- **Theorem 6b (`resico_vs_art152_high_expense_crossover`)**:
For a high-expense business (90% deductible expenses, 10% net profit margin), Art. 152 beats
gross-revenue RESICO because Art. 152 taxes only net profit:
- At `$3,500,000.00` (2026 cap, `$350,000.00` profit): Art. 152 ISR is `$52,099.90` (`5209990`)
  vs. RESICO ISR `$87,500.00` (`8750000`), beating RESICO by **`$35,400.10` (`3540010`)**.
- At `$5,000,000.00` (2027 cap, `$500,000.00` profit): Art. 152 ISR is `$85,773.86` (`8577386`)
  vs. RESICO ISR `$125,000.00` (`12500000`), beating RESICO by **`$39,226.14` (`3922614`)**. -/
theorem resico_vs_art152_high_expense_crossover :
    (resicoAnnualTax .y2026 350000000 = 8750000 ∧
     art152AnnualTax (350000000 - 315000000) = 5209990 ∧
     art152AnnualTax (350000000 - 315000000) < resicoAnnualTax .y2026 350000000 ∧
     resicoAnnualTax .y2026 350000000 - art152AnnualTax (350000000 - 315000000) = 3540010) ∧
    (resicoAnnualTax .y2027 500000000 = 12500000 ∧
     art152AnnualTax (500000000 - 450000000) = 8577386 ∧
     art152AnnualTax (500000000 - 450000000) < resicoAnnualTax .y2027 500000000 ∧
     resicoAnnualTax .y2027 500000000 - art152AnnualTax (500000000 - 450000000) = 3922614) := by
  decide

/-- **Theorem 7 (`resico_2027_cap_expansion_savings`)**:
Exact annual ISR savings created by the DOF `2026-11-13` reform (effective `2027-01-01`) raising
the RESICO cap from `$3,500,000.00` to `$5,000,000.00` for an 80%-margin (20%-expense) taxpayer:
- At `$4,500,000.00` (`$3,600,000.00` profit): disqualified under 2026 cap (Art. 152 =
  `$1,089,243.11`) vs. eligible under 2027 cap (RESICO = `$112,500.00`), saving
  **`$976,743.11 MXN` (`97674311` centavos)**.
- At `$5,000,000.00` (`$4,000,000.00` profit): disqualified under 2026 cap (Art. 152 =
  `$1,225,243.11`) vs. eligible under 2027 cap (RESICO = `$125,000.00`), saving
  **`$1,100,243.11 MXN` (`110024311` centavos)**. -/
theorem resico_2027_cap_expansion_savings :
    (¬ resicoEligible .y2026 450000000 ∧
     resicoEligible .y2027 450000000 ∧
     effectiveAnnualIsr .y2026 450000000 90000000 = 108924311 ∧
     effectiveAnnualIsr .y2027 450000000 90000000 = 11250000 ∧
     effectiveAnnualIsr .y2026 450000000 90000000 -
       effectiveAnnualIsr .y2027 450000000 90000000 = 97674311) ∧
    (¬ resicoEligible .y2026 500000000 ∧
     resicoEligible .y2027 500000000 ∧
     effectiveAnnualIsr .y2026 500000000 100000000 = 122524311 ∧
     effectiveAnnualIsr .y2027 500000000 100000000 = 12500000 ∧
     effectiveAnnualIsr .y2026 500000000 100000000 -
       effectiveAnnualIsr .y2027 500000000 100000000 = 110024311) := by
  decide

end MxLaw.Resico
