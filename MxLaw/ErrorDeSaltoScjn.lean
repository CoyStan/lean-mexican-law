import MxLaw.IsrTarifas
import MxLaw.ImssNomina2026
import MxLaw.Resico

/-!
# MxLaw.ErrorDeSaltoScjn: Formalization of SCJN "Error de Salto" Jurisprudence (`P./J. 90/99`)

Formal mathematical specification and verification in pure Lean 4.36.0 (importing only
`MxLaw.IsrTarifas`, `MxLaw.ImssNomina2026`, and `MxLaw.Resico`; no Mathlib, all proofs
kernel-checked with standard Lean axioms only) of the constitutional **"error de salto"**
(bracket-jump inversion) criterion under:

- **CPEUM Art. 31 fr. IV** (*principios de proporcionalidad y equidad tributarias*).
- **SCJN Pleno Jurisprudencia `P./J. 90/99`** (Registro digital `193366`, Novena Época):
  *«IMPUESTOS. LAS DISPOSICIONES LEGALES QUE PARA SU PAGO ESTABLECEN TARIFAS EN LAS QUE EL
  AUMENTO DE LA BASE GRAVABLE, QUE PROVOCA UN CAMBIO DE RANGO, CONLLEVA UN INCREMENTO EN LA
  TASA APLICABLE QUE ELEVA EL MONTO DE LA CONTRIBUCIÓN EN UNA PROPORCIÓN MAYOR A LA QUE
  ACONTECE DENTRO DEL RANGO INMEDIATO INFERIOR, SON VIOLATORIAS DE LOS PRINCIPIOS DE
  PROPORCIONALIDAD Y EQUIDAD TRIBUTARIOS.»*
- **Complementary SCJN criteria**:
  - `P./J. 109/99` (Registro digital `192849`, Novena Época: *«CAPACIDAD CONTRIBUTIVA. CONSISTE EN LA
    POTENCIALIDAD REAL DE CONTRIBUIR A LOS GASTOS PÚBLICOS.»*).
  - `P./J. 10/2003` (Registro digital `184291`, Novena Época: *«PROPORCIONALIDAD TRIBUTARIA. DEBE
    EXISTIR CONGRUENCIA ENTRE EL TRIBUTO Y LA CAPACIDAD CONTRIBUTIVA DE LOS CAUSANTES.»*).

## Summary of Kernel-Verified Results

1. **Specification equivalence (`no_jump_error_iff_not_has_jump`)**:
   `SatisfiesNoJumpError net lo ↔ ¬ HasJumpError net lo`.
2. **Pure LISR Art. 96 (`pure_art96_satisfies_on_clean_range_and_unique_rounding_micro_cliff`)**:
   Satisfies `SatisfiesNoJumpError` across all 8 lower bracket transitions up to `$141,880.66/mo`
   (`14188066` centavos) — 9 of 10 bracket boundaries overall — and has a **unique** 1-centavo SAT
   2-decimal `cuota fija` rounding micro-cliff at `14188066 → 14188067` (`10487099 → 10487098`,
   drop `1` centavo).
3. **2026 Subsidio para el Empleo (`subsidio_empleo_2026_has_jump_error`)**:
   Fails `SatisfiesNoJumpError` with constructive witness `1149266 < 1149267`
   (a `+$0.01` raise drops net pay by `-$535.64`, i.e., `53564` centavos).
4. **2026 Formal Payroll with IMSS (`imss_nomina_2026_has_two_distinct_jump_errors`)**:
   Fails `SatisfiesNoJumpError` at **two** distinct statutory cliffs:
   - LSS Art. 36 SMG exemption cliff: `945120 < 945121` (`-$235.52`, `23552` centavos).
   - Combined Subsidio + IMSS cliff: `1149266 < 1149267` (`-$535.64`, `53564` centavos).
5. **RESICO Monthly & Annual Tables (`resico_violates_no_jump_error_all_years`)**:
   For both `ResicoYear.y2026` and `ResicoYear.y2027`, fails `SatisfiesNoJumpError` on both
   monthly (`20833333 < 20833334`, drop `-$1,041.66` = `104166` centavos) and annual
   (`250000000 < 250000001`, drop `-$12,499.99` = `1249999` centavos) schedules.
6. **Universal Constitutional Design Theorems**:
   - `marginal_bracket_structure_prevents_jump_error`: Any continuous two-bracket marginal-excess
     tariff (`exactMarginalNetScaled`) with rates `< 10000` bps satisfies `SatisfiesNoJumpError`
     universally.
   - `whole_base_rate_jump_forces_jump_error`: Any whole-base jump table (`wholeBaseNetScaled`)
     with `r₁ < r₂ ≤ 10000` and `(r₂ - r₁) * t > 10000` necessarily exhibits `HasJumpError`
     at `(t, t + 1)`.

## Explicit Level-4 Boundary Disclaimer

Lean proves the mathematical monotonicity predicate (`SatisfiesNoJumpError`) and constructive
jump-error witnesses over the modeled statutory formulas; whether a court declares an opt-in
regime (such as RESICO) or a tax credit/subsidy (such as Subsidio al Empleo) unconstitutional under
holistic systemic scrutiny is a **judicial (Level-4) judgment**, not an automated legal advice
determination.
-/

namespace MxLaw.ErrorDeSaltoScjn

/-! ## 1. Formal SCJN `P./J. 90/99` Specification Predicates -/

/-- Mathematical formalization of SCJN P./J. 90/99 (Reg. 193366): no jump error ("error de salto")
    for incomes `≥ lo` means a strictly higher gross income (`x < y`) never leaves strictly less
    net take-home income (`net y < net x`). -/
def SatisfiesNoJumpError (net : Nat → Nat) (lo : Nat) : Prop :=
  ∀ x y : Nat, lo ≤ x → x < y → net x ≤ net y

/-- Constructive witness of an "error de salto": `lo ≤ x < y` with `net y < net x`. -/
def HasJumpError (net : Nat → Nat) (lo : Nat) : Prop :=
  ∃ x y : Nat, lo ≤ x ∧ x < y ∧ net y < net x

/-- **Theorem 1a (`no_jump_error_iff_not_has_jump`)**:
`SatisfiesNoJumpError net lo` holds if and only if there is no constructive jump-error witness
`HasJumpError net lo`. -/
theorem no_jump_error_iff_not_has_jump :
    ∀ (net : Nat → Nat) (lo : Nat),
      SatisfiesNoJumpError net lo ↔ ¬ HasJumpError net lo := by
  intro net lo
  constructor
  · intro hsat ⟨x, y, hlo, hxy, hlt⟩
    exact Nat.not_lt_of_le (hsat x y hlo hxy) hlt
  · intro hnot x y hlo hxy
    exact Classical.byContradiction fun hlt =>
      hnot ⟨x, y, hlo, hxy, Nat.lt_of_not_le hlt⟩

/-- **Theorem 1b (`has_jump_error_implies_not_satisfies`)**:
Any constructive jump-error witness immediately refutes `SatisfiesNoJumpError`. -/
theorem has_jump_error_implies_not_satisfies (net : Nat → Nat) (lo : Nat) :
    HasJumpError net lo → ¬ SatisfiesNoJumpError net lo := by
  intro hjump hsat
  exact ((no_jump_error_iff_not_has_jump net lo).mp hsat) hjump

/-! ## 2. Pure LISR Art. 96: Clean Lower Range & Unique Rounding Micro-Cliff -/

/-- **Theorem 2 (`pure_art96_satisfies_on_clean_range_and_unique_rounding_micro_cliff`)**:
Under pure 2026 LISR Art. 96 (`MxLaw.IsrTarifas.netPayArt96`):
1. `HasJumpError` holds on `[1, ∞)` ONLY because of SAT's 1-centavo 2-decimal `cuota fija`
   rounding anomaly at `B9 → B10` (`14188066 → 14188067`, `10487099 → 10487098`, drop `1` centavo).
2. Across all 8 lower bracket boundaries (`1 ≤ x < y ≤ 14188066`, and 9 of 10 overall), there are zero jump errors.
3. Uniquely across all `x < y`, `netPayArt96 y < netPayArt96 x` forces `x = 14188066 ∧ y = 14188067`. -/
theorem pure_art96_satisfies_on_clean_range_and_unique_rounding_micro_cliff :
    HasJumpError MxLaw.IsrTarifas.netPayArt96 1 ∧
    ¬ SatisfiesNoJumpError MxLaw.IsrTarifas.netPayArt96 1 ∧
    (MxLaw.IsrTarifas.netPayArt96 14188066 = 10487099 ∧
     MxLaw.IsrTarifas.netPayArt96 14188067 = 10487098 ∧
     MxLaw.IsrTarifas.netPayArt96 14188066 - MxLaw.IsrTarifas.netPayArt96 14188067 = 1) ∧
    (∀ x y : Nat, 1 ≤ x → x < y → y ≤ 14188066 →
      MxLaw.IsrTarifas.netPayArt96 x ≤ MxLaw.IsrTarifas.netPayArt96 y) ∧
    (∀ x y : Nat, x < y →
      MxLaw.IsrTarifas.netPayArt96 y < MxLaw.IsrTarifas.netPayArt96 x →
      x = 14188066 ∧ y = 14188067) := by
  obtain ⟨h66, h67, hlt, _, _, _⟩ := MxLaw.IsrTarifas.rmf_2026_b9_b10_micro_cliff
  have hjump : HasJumpError MxLaw.IsrTarifas.netPayArt96 1 :=
    ⟨14188066, 14188067, by decide, by decide, hlt⟩
  refine ⟨hjump, has_jump_error_implies_not_satisfies _ _ hjump, ⟨h66, h67, ?_⟩, ?_, ?_⟩
  · rw [h66, h67]
  · intro x y _ hxy hy_le
    rcases MxLaw.IsrTarifas.pure_art96_net_pay_almost_monotone x y (Nat.le_of_lt hxy) with
      ⟨_, hy_eq⟩ | hle
    · rw [hy_eq] at hy_le
      exact absurd hy_le (by decide)
    · exact hle
  · intro x y hxy hdrop
    rcases MxLaw.IsrTarifas.pure_art96_net_pay_almost_monotone x y (Nat.le_of_lt hxy) with
      h_cliff | hle
    · exact h_cliff
    · exact absurd hdrop (Nat.not_lt_of_le hle)

/-! ## 3. 2026 Subsidio para el Empleo Jump Error -/

/-- **Theorem 3 (`subsidio_empleo_2026_has_jump_error`)**:
Combining LISR Art. 96 with the 2026 Subsidio para el Empleo decree creates a jump error at
`1149266 < 1149267` (`$11,492.66 → $11,492.67`), where a `+$0.01` raise causes a `-$535.64`
(`53564` centavos) drop in net take-home pay. -/
theorem subsidio_empleo_2026_has_jump_error :
    HasJumpError MxLaw.IsrTarifas.netPayWithSubsidy 1 ∧
    ¬ SatisfiesNoJumpError MxLaw.IsrTarifas.netPayWithSubsidy 1 ∧
    (1 ≤ 1149266 ∧ 1149266 < 1149267 ∧
     MxLaw.IsrTarifas.netPayWithSubsidy 1149267 < MxLaw.IsrTarifas.netPayWithSubsidy 1149266 ∧
     MxLaw.IsrTarifas.netPayWithSubsidy 1149266 - MxLaw.IsrTarifas.netPayWithSubsidy 1149267 = 53564) := by
  have hcliff := MxLaw.IsrTarifas.subsidio_empleo_cliff_2026
  have hlt : MxLaw.IsrTarifas.netPayWithSubsidy 1149267 <
      MxLaw.IsrTarifas.netPayWithSubsidy 1149266 := hcliff.2.2.2.2.2.2.2.2.1
  have hdrop : MxLaw.IsrTarifas.netPayWithSubsidy 1149266 -
      MxLaw.IsrTarifas.netPayWithSubsidy 1149267 = 53564 := hcliff.2.2.2.2.2.2.2.2.2
  have hjump : HasJumpError MxLaw.IsrTarifas.netPayWithSubsidy 1 :=
    ⟨1149266, 1149267, by decide, by decide, hlt⟩
  exact ⟨hjump, has_jump_error_implies_not_satisfies _ _ hjump,
    ⟨by decide, by decide, hlt, hdrop⟩⟩

/-! ## 4. 2026 Formal Payroll (ISR + Subsidio + IMSS): Two Distinct Jump Errors -/

/-- **Theorem 4 (`imss_nomina_2026_has_two_distinct_jump_errors`)**:
Combined 2026 formal monthly payroll (`MxLaw.ImssNomina2026.realNetPayMonthly`) violates
`SatisfiesNoJumpError` at two distinct statutory cliffs:
1. LSS Art. 36 SMG exemption cliff: `945120 < 945121` with drop `23552` (`-$235.52`).
2. Combined Subsidio + IMSS cliff: `1149266 < 1149267` with drop `53564` (`-$535.64`). -/
theorem imss_nomina_2026_has_two_distinct_jump_errors :
    HasJumpError MxLaw.ImssNomina2026.realNetPayMonthly 1 ∧
    ¬ SatisfiesNoJumpError MxLaw.ImssNomina2026.realNetPayMonthly 1 ∧
    (1 ≤ 945120 ∧ 945120 < 945121 ∧
     MxLaw.ImssNomina2026.realNetPayMonthly 945121 < MxLaw.ImssNomina2026.realNetPayMonthly 945120 ∧
     MxLaw.ImssNomina2026.realNetPayMonthly 945120 - MxLaw.ImssNomina2026.realNetPayMonthly 945121 = 23552) ∧
    (1 ≤ 1149266 ∧ 1149266 < 1149267 ∧
     MxLaw.ImssNomina2026.realNetPayMonthly 1149267 < MxLaw.ImssNomina2026.realNetPayMonthly 1149266 ∧
     MxLaw.ImssNomina2026.realNetPayMonthly 1149266 - MxLaw.ImssNomina2026.realNetPayMonthly 1149267 = 53564) := by
  have hsmg := MxLaw.ImssNomina2026.lss_art36_smg_cliff_2026
  have hsub := MxLaw.ImssNomina2026.combined_subsidio_cliff_2026
  have hlt_smg : MxLaw.ImssNomina2026.realNetPayMonthly 945121 <
      MxLaw.ImssNomina2026.realNetPayMonthly 945120 := by
    have h1 : MxLaw.ImssNomina2026.realNetPayMonthly 945120 = 931755 := hsmg.2.2.1
    have h2 : MxLaw.ImssNomina2026.realNetPayMonthly 945121 = 908203 := hsmg.2.2.2.2.2.1
    rw [h1, h2]
    decide
  have hdrop_smg : MxLaw.ImssNomina2026.realNetPayMonthly 945120 -
      MxLaw.ImssNomina2026.realNetPayMonthly 945121 = 23552 := hsmg.2.2.2.2.2.2
  have hlt_sub : MxLaw.ImssNomina2026.realNetPayMonthly 1149267 <
      MxLaw.ImssNomina2026.realNetPayMonthly 1149266 := by
    have h1 : MxLaw.ImssNomina2026.realNetPayMonthly 1149266 = 1084450 := hsub.2.2.1
    have h2 : MxLaw.ImssNomina2026.realNetPayMonthly 1149267 = 1030886 := hsub.2.2.2.2.2.1
    rw [h1, h2]
    decide
  have hdrop_sub : MxLaw.ImssNomina2026.realNetPayMonthly 1149266 -
      MxLaw.ImssNomina2026.realNetPayMonthly 1149267 = 53564 := hsub.2.2.2.2.2.2
  have hjump : HasJumpError MxLaw.ImssNomina2026.realNetPayMonthly 1 :=
    ⟨945120, 945121, by decide, by decide, hlt_smg⟩
  exact ⟨hjump, has_jump_error_implies_not_satisfies _ _ hjump,
    ⟨by decide, by decide, hlt_smg, hdrop_smg⟩,
    ⟨by decide, by decide, hlt_sub, hdrop_sub⟩⟩

/-! ## 5. RESICO Monthly & Annual Jump Errors Across All Years -/

/-- **Theorem 5 (`resico_violates_no_jump_error_all_years`)**:
For every statutory RESICO year (`y2026` and `y2027`), both monthly provisional (`resicoMonthlyNet`)
and annual (`resicoAnnualNet`) schedules exhibit jump errors:
- Monthly top cliff: `20833333 < 20833334` (`-$1,041.66` = `104166` centavos drop).
- Annual top cliff: `250000000 < 250000001` (`-$12,499.99` = `1249999` centavos drop). -/
theorem resico_violates_no_jump_error_all_years (yr : MxLaw.Resico.ResicoYear) :
    (HasJumpError (MxLaw.Resico.resicoMonthlyNet yr) 1 ∧
     ¬ SatisfiesNoJumpError (MxLaw.Resico.resicoMonthlyNet yr) 1 ∧
     1 ≤ 20833333 ∧ 20833333 < 20833334 ∧
     MxLaw.Resico.resicoMonthlyNet yr 20833334 < MxLaw.Resico.resicoMonthlyNet yr 20833333 ∧
     MxLaw.Resico.resicoMonthlyNet yr 20833333 - MxLaw.Resico.resicoMonthlyNet yr 20833334 = 104166) ∧
    (HasJumpError (MxLaw.Resico.resicoAnnualNet yr) 1 ∧
     ¬ SatisfiesNoJumpError (MxLaw.Resico.resicoAnnualNet yr) 1 ∧
     1 ≤ 250000000 ∧ 250000000 < 250000001 ∧
     MxLaw.Resico.resicoAnnualNet yr 250000001 < MxLaw.Resico.resicoAnnualNet yr 250000000 ∧
     MxLaw.Resico.resicoAnnualNet yr 250000000 - MxLaw.Resico.resicoAnnualNet yr 250000001 = 1249999) := by
  have hm := (MxLaw.Resico.resico_monthly_four_cliffs yr).2.2.2
  have ha := (MxLaw.Resico.resico_annual_four_cliffs yr).2.2.2
  have hm_lt : MxLaw.Resico.resicoMonthlyNet yr 20833334 <
      MxLaw.Resico.resicoMonthlyNet yr 20833333 := hm.2.2.2.2.1
  have hm_drop : MxLaw.Resico.resicoMonthlyNet yr 20833333 -
      MxLaw.Resico.resicoMonthlyNet yr 20833334 = 104166 := hm.2.2.2.2.2
  have ha_lt : MxLaw.Resico.resicoAnnualNet yr 250000001 <
      MxLaw.Resico.resicoAnnualNet yr 250000000 := ha.2.2.2.2.1
  have ha_drop : MxLaw.Resico.resicoAnnualNet yr 250000000 -
      MxLaw.Resico.resicoAnnualNet yr 250000001 = 1249999 := ha.2.2.2.2.2
  have hm_jump : HasJumpError (MxLaw.Resico.resicoMonthlyNet yr) 1 :=
    ⟨20833333, 20833334, by decide, by decide, hm_lt⟩
  have ha_jump : HasJumpError (MxLaw.Resico.resicoAnnualNet yr) 1 :=
    ⟨250000000, 250000001, by decide, by decide, ha_lt⟩
  exact ⟨⟨hm_jump, has_jump_error_implies_not_satisfies _ _ hm_jump,
      by decide, by decide, hm_lt, hm_drop⟩,
    ⟨ha_jump, has_jump_error_implies_not_satisfies _ _ ha_jump,
      by decide, by decide, ha_lt, ha_drop⟩⟩

/-! ## 6. Universal Constitutional Design Theorems -/

/-- Exact continuous two-bracket marginal-excess tax scaled by `10000`:
    rate `r₁ < 10000` below threshold `t`, marginal rate `r₂ < 10000` on excess above `t`,
    with exact continuous `cuota fija = r₁ * t`. -/
def exactMarginalNetScaled (t r₁ r₂ g : Nat) : Nat :=
  if g ≤ t then 10000 * g - r₁ * g
  else 10000 * g - (r₁ * t + r₂ * (g - t))

/-- Whole-base jump-rate tax (RESICO style): applies `r₂` to 100% of `g` once `g > t`. -/
def wholeBaseNetScaled (t r₁ r₂ g : Nat) : Nat :=
  if g ≤ t then 10000 * g - r₁ * g
  else 10000 * g - r₂ * g

private theorem exactMarginalNetScaled_le_thresh {t r₁ r₂ g : Nat}
    (hg : g ≤ t) :
    exactMarginalNetScaled t r₁ r₂ g = (10000 - r₁) * g := by
  unfold exactMarginalNetScaled
  simp only [hg, ↓reduceIte]
  rw [Nat.sub_mul]

private theorem exactMarginalNetScaled_gt_thresh {t r₁ r₂ g : Nat}
    (hr₁ : r₁ < 10000) (hr₂ : r₂ < 10000) (hg : t < g) :
    exactMarginalNetScaled t r₁ r₂ g = (10000 - r₁) * t + (10000 - r₂) * (g - t) := by
  unfold exactMarginalNetScaled
  have hnot : ¬ g ≤ t := Nat.not_le_of_gt hg
  simp only [hnot, ↓reduceIte]
  have hle_t : t ≤ g := Nat.le_of_lt hg
  have hr₁_le : r₁ ≤ 10000 := Nat.le_of_lt hr₁
  have hr₂_le : r₂ ≤ 10000 := Nat.le_of_lt hr₂
  have hsum :
      ((10000 - r₁) * t + (10000 - r₂) * (g - t)) + (r₁ * t + r₂ * (g - t)) = 10000 * g := by
    have h1 : (10000 - r₁) * t + r₁ * t = 10000 * t := by
      rw [← Nat.add_mul, Nat.sub_add_cancel hr₁_le]
    have h2 : (10000 - r₂) * (g - t) + r₂ * (g - t) = 10000 * (g - t) := by
      rw [← Nat.add_mul, Nat.sub_add_cancel hr₂_le]
    have h3 : 10000 * t + 10000 * (g - t) = 10000 * g := by
      rw [← Nat.mul_add, Nat.add_sub_of_le hle_t]
    omega
  exact Nat.sub_eq_of_eq_add hsum.symm

/-- **Theorem 6a (`marginal_bracket_structure_prevents_jump_error`)**:
Universal Constitutional Design Theorem (Positive): Any exact marginal-excess bracket tariff
with continuous `cuota fija = r₁ * t` and rates `r₁ < 10000`, `r₂ < 10000` satisfies
`SatisfiesNoJumpError` for all `0 ≤ x < y`. -/
theorem marginal_bracket_structure_prevents_jump_error (t r₁ r₂ : Nat)
    (hr₁ : r₁ < 10000) (hr₂ : r₂ < 10000) :
    SatisfiesNoJumpError (exactMarginalNetScaled t r₁ r₂) 0 := by
  intro x y _ hxy
  by_cases hx : x ≤ t
  · rw [exactMarginalNetScaled_le_thresh hx]
    by_cases hy : y ≤ t
    · rw [exactMarginalNetScaled_le_thresh hy]
      exact Nat.mul_le_mul_left _ (Nat.le_of_lt hxy)
    · have hy_gt : t < y := Nat.lt_of_not_le hy
      rw [exactMarginalNetScaled_gt_thresh hr₁ hr₂ hy_gt]
      exact Nat.le_trans (Nat.mul_le_mul_left _ hx) (Nat.le_add_right _ _)
  · have hx_gt : t < x := Nat.lt_of_not_le hx
    have hy_gt : t < y := Nat.lt_trans hx_gt hxy
    rw [exactMarginalNetScaled_gt_thresh hr₁ hr₂ hx_gt,
        exactMarginalNetScaled_gt_thresh hr₁ hr₂ hy_gt]
    exact Nat.add_le_add_left
      (Nat.mul_le_mul_left _ (Nat.sub_le_sub_right (Nat.le_of_lt hxy) t)) _

/-- **Theorem 6b (`whole_base_rate_jump_forces_jump_error`)**:
Universal Constitutional Design Theorem (Negative): Every whole-base rate jump (`r₁ < r₂ ≤ 10000`)
at threshold `t` with `(r₂ - r₁) * t > 10000` necessarily produces a constructive `HasJumpError`
at `x = t, y = t + 1`. -/
theorem whole_base_rate_jump_forces_jump_error (t r₁ r₂ : Nat)
    (hr : r₁ < r₂) (hr₂ : r₂ ≤ 10000) (hgap : 10000 < (r₂ - r₁) * t) :
    HasJumpError (wholeBaseNetScaled t r₁ r₂) 0 := by
  refine ⟨t, t + 1, Nat.zero_le t, Nat.lt_succ_self t, ?_⟩
  unfold wholeBaseNetScaled
  have hle : t ≤ t := Nat.le_refl t
  have hnot : ¬ (t + 1 ≤ t) := Nat.not_succ_le_self t
  simp only [hle, ↓reduceIte, hnot]
  rw [← Nat.sub_mul, ← Nat.sub_mul]
  have hsplit : (10000 - r₁) * t = (10000 - r₂) * t + (r₂ - r₁) * t := by
    rw [← Nat.add_mul]
    congr 1
    omega
  have hstep : (10000 - r₂) * (t + 1) = (10000 - r₂) * t + (10000 - r₂) := by
    rw [Nat.mul_add, Nat.mul_one]
  rw [hsplit, hstep]
  omega

end MxLaw.ErrorDeSaltoScjn
