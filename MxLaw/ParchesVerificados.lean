import MxLaw.Params
import MxLaw.IsrTarifas
import MxLaw.Resico
import MxLaw.CffArt81_82
import MxLaw.CnppAuditoria
import MxLaw.ImssNomina2026

/-!
# MxLaw.ParchesVerificados: Formal Verification of Proposed Legislative Hygiene & Design Patches

Machine-checked verification in Lean 4.36.0 (core Lean only, kernel-verified with
standard axioms only) of the mathematical and structural properties of the legislative patch
proposals cataloged in `reviews/parches_legislativos.json`:

1. **Inventory (`parches_inventory`)**:
   15 unambiguous legislative hygiene patches (`5` broken cross-references, `4` polarity
   inversions / typographic errata, `6` orphan sanctions / defunct agencies / mis-anchored caps)
   plus `10` structural design alternatives (`25` proposals total).
2. **Subsidio al Empleo 2026 Linear Phase-Out (`subsidio_phaseout_eliminates_cliff`)**:
   Gradual `$1,500.00 MXN` (`150000`-centavo) phase-out (`$11,492.66 → $12,992.66`)
   eliminates the `-$535.64 MXN` notch at `$11,492.67` (`1113690 → 1113690`), reduces the
   `$601.03 MXN` dead zone to `$0.00` universally for all `g ≥ 1149266`, preserves strict
   centavo-scaled monotonicity across `[1000000, 1400000]`, and preserves non-decreasing
   centavo take-home pay for every `≥ 2`-centavo raise in `[1000000, 1400000]`.
3. **RESICO Marginal-Excess Tariff (`resico_marginal_eliminates_all_cliffs`)**:
   Applying the 5 statutory LISR Art. 113-F rates (`1.00%`–`2.50%`) solely to the excess
   in each bracket eliminates all 4 annual cliffs (including the `-$12,499.99 MXN` drop at
   `$2,500,000.00 → $2,500,000.01`) and yields universal monotonicity across all `Nat`.
4. **LSS Art. 168 Re-Anchored Pension Bands (`lss168_reanchored_bands_all_reachable`)**:
   Expressing all 8 employer-contribution bands in consistent multiples of `smgDaily`
   guarantees zero dead bands for any `smg ≥ 100` (`$1.00 MXN/day`), covering both
   General SMG and Border-Zone ZLFN.
5. **CFF Art. 82 Orphan Repeal (`cff82_after_repeal_zero_orphans`)**:
   Removing `cff82.xiii` and `cff82.xv` leaves `57` live brackets, `0` orphan sanctions,
   and full coverage of all `40` active Art. 81 infraction fractions.
6. **CNPP Art. 240 Negation Fix (`cnpp_art240_negation_fix`)**:
   Triggering vehicle seizure on `!(art239QualifiesForRelease v)` creates an exact
   mutually exclusive and exhaustive partition between release and seizure.
7. **CNPP Art. 476 Single-Window Fix (`cnpp_art476_single_window_nonempty`)**:
   Removing the conflicting paragraph 2 preserves an `11`-calendar-day valid appellate
   hearing window `[adhesionEnd + 5, adhesionEnd + 15]` for every appeal.
8. **CPEUM Art. 100 TDJ Pigeonhole Fix (`cpeum_art100_tdj_recusal_fix_iff`)**:
   Full recusal of the 3-judge instructing commission for a 4-vote appellate majority
   holds iff `total ≥ comm + votes`, satisfied by enlarging the Plenum to 7 (`7 - 3 ≥ 4`)
   or switching to single-judge first instance (`5 - 1 ≥ 4`).
9. **LSS Art. 36 Minimum-Wage IMSS Phase-Out (`lss_art36_phaseout_eliminates_cliff`)**:
   A `$500.00 MXN` (`50000`-centavo) phase-out (`$9,451.20 → $9,951.20`) eliminates the
   `-$235.52 MXN` Art. 36 notch at `$9,451.21` (`931755 → 908203`), shrinks the `$271.87 MXN`
   dead zone to `$0.00` across the entire `[945120, 1149266]` band, and preserves non-decreasing
   centavo take-home pay for every `≥ 4`-centavo raise in `[945120, 1149266]` (including
   `[945120, 1020000]`).
10. **Aguinaldo & ZLFN Prima de Antigüedad UMA Patches (`aguinaldo_and_zlfn_uma_patches_verified`)**:
    Re-anchoring the LISR Art. 93 fr. XIV aguinaldo exemption to `30 * smgGeneral2026` (`$9,451.20`)
    or `80 * umaDaily2026` (`$9,384.80`) zeroes out taxable aguinaldo on minimum wages, and
    raising the fr. XIII severance exemption from `90` to `100` UMA/year (`$11,731.00/yr`)
    eliminates the ZLFN *prima de antigüedad* tax crossover (`$10,580.88/yr`) for all service years.
11. **LISR Art. 151 & ISSSTE Cap Alignment (`lisr151_and_issste_cap_restoration_verified`)**:
    Raising the LISR Art. 151 deduction ceiling from `5` to `13` annual UMAs (`$556,330.32/yr`)
    restores `> 96%` of the literal 5-SMG cap (`$574,948.00/yr`), and harmonizing ISSSTE's
    pension cap with IMSS's `25`-UMA ceiling (`$87,982.50/mo`) multiplies the cap by `2.5×`
    and recovers `> 93%` of the literal 10-SMG ceiling (`$94,512.00/mo`).

Disclaimer: This module formalizes mathematical and structural properties of draft legislative
amendment proposals for analytical inspection only. It does not constitute legal, tax, or
accounting advice, nor an endorsement of any policy choice.
-/

namespace MxLaw.ParchesVerificados

/-! ## 1. Inventory (`reviews/parches_legislativos.json`) -/

def citasRotasPatches : Nat := 5
def polaridadErratasPatches : Nat := 4
def sancionesOrganosPatches : Nat := 6
def hygienePatchCount : Nat := 15
def designAlternativeCount : Nat := 10
def totalProposalsCount : Nat := 25

/-- **Theorem 1 (`parches_inventory`)**:
Exact catalog arithmetic for `reviews/parches_legislativos.json`:
`5 + 4 + 6 = 15` hygiene patches and `15 + 10 = 25` total proposals. -/
theorem parches_inventory :
    citasRotasPatches + polaridadErratasPatches + sancionesOrganosPatches = hygienePatchCount ∧
    hygienePatchCount + designAlternativeCount = totalProposalsCount ∧
    5 + 4 + 6 = 15 ∧
    15 + 10 = 25 := by
  decide

/-! ## 2. Subsidio al Empleo 2026 Linear Phase-Out -/

def phaseoutWidth : Nat := 150000
def subsidyPhaseoutEnd : Nat := MxLaw.IsrTarifas.subsidyLimit2026 + phaseoutWidth

def subsidyPhaseout2026 (g : Nat) : Nat :=
  if g ≤ MxLaw.IsrTarifas.subsidyLimit2026 then
    MxLaw.IsrTarifas.flatSubsidy2026
  else if g < subsidyPhaseoutEnd then
    (MxLaw.IsrTarifas.flatSubsidy2026 * (subsidyPhaseoutEnd - g)) / phaseoutWidth
  else
    0

def netIsrWithPhaseout (g : Nat) : Nat :=
  MxLaw.IsrTarifas.grossIsrCentavos g - subsidyPhaseout2026 g

def netPayWithPhaseout (g : Nat) : Nat :=
  g - netIsrWithPhaseout g

/-- Exact un-truncated phase-out credit in `1/150000`-centavo scaled units. -/
def subsidyPhaseoutScaled2026 (g : Nat) : Nat :=
  if g ≤ MxLaw.IsrTarifas.subsidyLimit2026 then
    150000 * MxLaw.IsrTarifas.flatSubsidy2026
  else if g < subsidyPhaseoutEnd then
    MxLaw.IsrTarifas.flatSubsidy2026 * (subsidyPhaseoutEnd - g)
  else
    0

/-- Exact un-truncated net pay in `1/150000`-centavo scaled units (`150000 = 15 * 10000`). -/
def netPayWithPhaseoutScaled (g : Nat) : Nat :=
  150000 * g - (15 * MxLaw.IsrTarifas.grossIsrScaled g - subsidyPhaseoutScaled2026 g)

private theorem finRange_11_explicit :
    List.finRange 11 = [
      ⟨0, by decide⟩, ⟨1, by decide⟩, ⟨2, by decide⟩, ⟨3, by decide⟩,
      ⟨4, by decide⟩, ⟨5, by decide⟩, ⟨6, by decide⟩, ⟨7, by decide⟩,
      ⟨8, by decide⟩, ⟨9, by decide⟩, ⟨10, by decide⟩
    ] := by
  decide

private theorem findBracket_b2 {g : Nat} (hlo : 716852 ≤ g) (hhi : g ≤ 1259802) :
    MxLaw.IsrTarifas.findBracket g = some (MxLaw.IsrTarifas.bracketAt ⟨2, by decide⟩) := by
  have h0 : ¬ MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨0, by decide⟩) := by
    change ¬ (1 ≤ g ∧ g ≤ 84459); omega
  have h1 : ¬ MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨1, by decide⟩) := by
    change ¬ (84460 ≤ g ∧ g ≤ 716851); omega
  have h2 : MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨2, by decide⟩) := by
    change 716852 ≤ g ∧ g ≤ 1259802; exact ⟨hlo, hhi⟩
  unfold MxLaw.IsrTarifas.findBracket MxLaw.IsrTarifas.brackets2026
  rw [finRange_11_explicit]
  simp only [List.map_cons, List.map_nil, List.find?_cons]
  have hd0 : decide (MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨0, by decide⟩)) = false :=
    decide_eq_false h0
  have hd1 : decide (MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨1, by decide⟩)) = false :=
    decide_eq_false h1
  have hd2 : decide (MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨2, by decide⟩)) = true :=
    decide_eq_true h2
  rw [hd0, hd1, hd2]

private theorem findBracket_b3 {g : Nat} (hlo : 1259803 ≤ g) (hhi : g ≤ 1464464) :
    MxLaw.IsrTarifas.findBracket g = some (MxLaw.IsrTarifas.bracketAt ⟨3, by decide⟩) := by
  have h0 : ¬ MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨0, by decide⟩) := by
    change ¬ (1 ≤ g ∧ g ≤ 84459); omega
  have h1 : ¬ MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨1, by decide⟩) := by
    change ¬ (84460 ≤ g ∧ g ≤ 716851); omega
  have h2 : ¬ MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨2, by decide⟩) := by
    change ¬ (716852 ≤ g ∧ g ≤ 1259802); omega
  have h3 : MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨3, by decide⟩) := by
    change 1259803 ≤ g ∧ g ≤ 1464464; exact ⟨hlo, hhi⟩
  unfold MxLaw.IsrTarifas.findBracket MxLaw.IsrTarifas.brackets2026
  rw [finRange_11_explicit]
  simp only [List.map_cons, List.map_nil, List.find?_cons]
  have hd0 : decide (MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨0, by decide⟩)) = false :=
    decide_eq_false h0
  have hd1 : decide (MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨1, by decide⟩)) = false :=
    decide_eq_false h1
  have hd2 : decide (MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨2, by decide⟩)) = false :=
    decide_eq_false h2
  have hd3 : decide (MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨3, by decide⟩)) = true :=
    decide_eq_true h3
  rw [hd0, hd1, hd2, hd3]

private theorem grossIsrScaled_region {g : Nat} (hlo : 1000000 ≤ g) (hhi : g ≤ 1400000) :
    MxLaw.IsrTarifas.grossIsrScaled g =
      if g ≤ 1259802 then 10000 * 42095 + (g - 716852) * 1088
      else 10000 * 101168 + (g - 1259803) * 1600 := by
  by_cases hb : g ≤ 1259802
  · simp only [hb, ↓reduceIte]
    unfold MxLaw.IsrTarifas.grossIsrScaled
    rw [findBracket_b2 (by omega) hb]
    rfl
  · simp only [hb, ↓reduceIte]
    unfold MxLaw.IsrTarifas.grossIsrScaled
    rw [findBracket_b3 (by omega) (by omega)]
    rfl

private theorem subsidyPhaseoutScaled_le_max (g : Nat) :
    subsidyPhaseoutScaled2026 g ≤ 150000 * 53565 := by
  unfold subsidyPhaseoutScaled2026
  dsimp only [MxLaw.IsrTarifas.subsidyLimit2026, MxLaw.IsrTarifas.flatSubsidy2026,
    subsidyPhaseoutEnd, phaseoutWidth]
  by_cases h1 : g ≤ 1149266
  · simp only [h1, ↓reduceIte]; exact Nat.le_refl _
  · by_cases h2 : g < 1149266 + 150000
    · simp only [h1, h2, ↓reduceIte]; omega
    · simp only [h1, h2, ↓reduceIte]; omega

private theorem subsidyPhaseoutScaled_step (g : Nat) :
    subsidyPhaseoutScaled2026 g ≤ subsidyPhaseoutScaled2026 (g + 1) + 53565 := by
  unfold subsidyPhaseoutScaled2026
  dsimp only [MxLaw.IsrTarifas.subsidyLimit2026, MxLaw.IsrTarifas.flatSubsidy2026,
    subsidyPhaseoutEnd, phaseoutWidth]
  by_cases h1 : g ≤ 1149266 <;> by_cases h2 : g < 1149266 + 150000 <;>
    by_cases h3 : g + 1 ≤ 1149266 <;> by_cases h4 : g + 1 < 1149266 + 150000 <;>
    simp only [h1, h2, h3, h4, ↓reduceIte] <;> omega

private theorem grossIsrScaled_step_bound {g : Nat} (hlo : 1000000 ≤ g) (hhi : g + 1 ≤ 1400000) :
    MxLaw.IsrTarifas.grossIsrScaled (g + 1) ≤ MxLaw.IsrTarifas.grossIsrScaled g + 1600 ∧
    150000 * 53565 ≤ 15 * MxLaw.IsrTarifas.grossIsrScaled g := by
  have hg := grossIsrScaled_region hlo (by omega)
  have hg1 := grossIsrScaled_region (by omega) hhi
  by_cases hb : g ≤ 1259802 <;> by_cases hb1 : g + 1 ≤ 1259802
  · simp only [hb, hb1, ↓reduceIte] at hg hg1; rw [hg, hg1]; omega
  · have h_eq : g = 1259802 := by omega
    subst h_eq
    decide
  · omega
  · simp only [hb, hb1, ↓reduceIte] at hg hg1; rw [hg, hg1]; omega

private theorem grossIsrScaled_le_10000_mul {g : Nat} (hlo : 1000000 ≤ g) (hhi : g ≤ 1400000) :
    MxLaw.IsrTarifas.grossIsrScaled g ≤ 10000 * g := by
  rw [grossIsrScaled_region hlo hhi]
  by_cases hb : g ≤ 1259802
  · simp only [hb, ↓reduceIte]; omega
  · simp only [hb, ↓reduceIte]; omega

private theorem netPayWithPhaseoutScaled_step {g : Nat} (hlo : 1000000 ≤ g) (hhi : g + 1 ≤ 1400000) :
    netPayWithPhaseoutScaled g < netPayWithPhaseoutScaled (g + 1) := by
  have hsub_le := subsidyPhaseoutScaled_le_max g
  have hsub_step := subsidyPhaseoutScaled_step g
  have hsub_mono : subsidyPhaseoutScaled2026 (g + 1) ≤ subsidyPhaseoutScaled2026 g := by
    unfold subsidyPhaseoutScaled2026
    dsimp only [MxLaw.IsrTarifas.subsidyLimit2026, MxLaw.IsrTarifas.flatSubsidy2026,
      subsidyPhaseoutEnd, phaseoutWidth]
    by_cases h1 : g ≤ 1149266 <;> by_cases h2 : g < 1149266 + 150000 <;>
      by_cases h3 : g + 1 ≤ 1149266 <;> by_cases h4 : g + 1 < 1149266 + 150000 <;>
      simp only [h1, h2, h3, h4, ↓reduceIte] <;> omega
  obtain ⟨hg_step, hg_min⟩ := grossIsrScaled_step_bound hlo hhi
  have hg_le := grossIsrScaled_le_10000_mul hlo (by omega)
  have hg1_le := grossIsrScaled_le_10000_mul (by omega) hhi
  have hg_mono : MxLaw.IsrTarifas.grossIsrScaled g ≤ MxLaw.IsrTarifas.grossIsrScaled (g + 1) := by
    have hr := grossIsrScaled_region hlo (by omega)
    have hr1 := grossIsrScaled_region (by omega) hhi
    by_cases hb : g ≤ 1259802 <;> by_cases hb1 : g + 1 ≤ 1259802
    · simp only [hb, hb1, ↓reduceIte] at hr hr1; rw [hr, hr1]; omega
    · have h_eq : g = 1259802 := by omega
      subst h_eq; decide
    · omega
    · simp only [hb, hb1, ↓reduceIte] at hr hr1; rw [hr, hr1]; omega
  unfold netPayWithPhaseoutScaled
  omega

private theorem netPayWithPhaseoutScaled_monotone_region :
    ∀ k g₁ : Nat, 1000000 ≤ g₁ → g₁ + 1 + k ≤ 1400000 →
      netPayWithPhaseoutScaled g₁ < netPayWithPhaseoutScaled (g₁ + 1 + k)
  | 0, g₁, hlo, hhi => netPayWithPhaseoutScaled_step hlo hhi
  | k + 1, g₁, hlo, hhi =>
    Nat.lt_trans
      (netPayWithPhaseoutScaled_monotone_region k g₁ hlo (by omega))
      (netPayWithPhaseoutScaled_step (by omega) (by omega))

private theorem subsidyPhaseout_le_max (g : Nat) :
    subsidyPhaseout2026 g ≤ 53565 := by
  unfold subsidyPhaseout2026
  dsimp only [MxLaw.IsrTarifas.subsidyLimit2026, MxLaw.IsrTarifas.flatSubsidy2026,
    subsidyPhaseoutEnd, phaseoutWidth]
  by_cases h1 : g ≤ 1149266
  · simp only [h1, ↓reduceIte]; exact Nat.le_refl _
  · by_cases h2 : g < 1149266 + 150000
    · simp only [h1, h2, ↓reduceIte]; omega
    · simp only [h1, h2, ↓reduceIte]; omega

private theorem subsidyPhaseout_step1 (g : Nat) :
    subsidyPhaseout2026 g ≤ subsidyPhaseout2026 (g + 1) + 1 := by
  unfold subsidyPhaseout2026
  dsimp only [MxLaw.IsrTarifas.subsidyLimit2026, MxLaw.IsrTarifas.flatSubsidy2026,
    subsidyPhaseoutEnd, phaseoutWidth]
  by_cases h1 : g ≤ 1149266 <;> by_cases h2 : g < 1149266 + 150000 <;>
    by_cases h3 : g + 1 ≤ 1149266 <;> by_cases h4 : g + 1 < 1149266 + 150000 <;>
    simp only [h1, h2, h3, h4, ↓reduceIte] <;> omega

private theorem subsidyPhaseout_step2 (g : Nat) :
    subsidyPhaseout2026 g ≤ subsidyPhaseout2026 (g + 2) + 1 := by
  unfold subsidyPhaseout2026
  dsimp only [MxLaw.IsrTarifas.subsidyLimit2026, MxLaw.IsrTarifas.flatSubsidy2026,
    subsidyPhaseoutEnd, phaseoutWidth]
  by_cases h1 : g ≤ 1149266 <;> by_cases h2 : g < 1149266 + 150000 <;>
    by_cases h3 : g + 2 ≤ 1149266 <;> by_cases h4 : g + 2 < 1149266 + 150000 <;>
    simp only [h1, h2, h3, h4, ↓reduceIte] <;> omega

private theorem subsidyPhaseout_step3 (g : Nat) :
    subsidyPhaseout2026 g ≤ subsidyPhaseout2026 (g + 3) + 2 := by
  unfold subsidyPhaseout2026
  dsimp only [MxLaw.IsrTarifas.subsidyLimit2026, MxLaw.IsrTarifas.flatSubsidy2026,
    subsidyPhaseoutEnd, phaseoutWidth]
  by_cases h1 : g ≤ 1149266 <;> by_cases h2 : g < 1149266 + 150000 <;>
    by_cases h3 : g + 3 ≤ 1149266 <;> by_cases h4 : g + 3 < 1149266 + 150000 <;>
    simp only [h1, h2, h3, h4, ↓reduceIte] <;> omega

private theorem grossIsrCentavos_min_region {g : Nat} (hlo : 1000000 ≤ g) (hhi : g ≤ 1400000) :
    53565 ≤ MxLaw.IsrTarifas.grossIsrCentavos g := by
  unfold MxLaw.IsrTarifas.grossIsrCentavos
  rw [grossIsrScaled_region hlo hhi]
  dsimp only [MxLaw.IsrTarifas.Centavos]
  by_cases hb : g ≤ 1259802
  · simp only [hb, ↓reduceIte]; omega
  · simp only [hb, ↓reduceIte]; omega

private theorem grossIsrCentavos_step1 {g : Nat} (hlo : 1000000 ≤ g) (hhi : g + 1 ≤ 1400000) :
    MxLaw.IsrTarifas.grossIsrCentavos (g + 1) ≤ MxLaw.IsrTarifas.grossIsrCentavos g + 1 := by
  unfold MxLaw.IsrTarifas.grossIsrCentavos
  rw [grossIsrScaled_region hlo (by omega), grossIsrScaled_region (by omega) hhi]
  dsimp only [MxLaw.IsrTarifas.Centavos]
  by_cases hb : g ≤ 1259802 <;> by_cases hb1 : g + 1 ≤ 1259802
  · simp only [hb, hb1, ↓reduceIte]; omega
  · have h_eq : g = 1259802 := by omega
    subst h_eq; decide
  · omega
  · simp only [hb, hb1, ↓reduceIte]; omega

private theorem grossIsrCentavos_step2 {g : Nat} (hlo : 1000000 ≤ g) (hhi : g + 2 ≤ 1400000) :
    MxLaw.IsrTarifas.grossIsrCentavos (g + 2) ≤ MxLaw.IsrTarifas.grossIsrCentavos g + 1 := by
  unfold MxLaw.IsrTarifas.grossIsrCentavos
  rw [grossIsrScaled_region hlo (by omega), grossIsrScaled_region (by omega) hhi]
  dsimp only [MxLaw.IsrTarifas.Centavos]
  by_cases hb : g ≤ 1259802 <;> by_cases hb1 : g + 2 ≤ 1259802
  · simp only [hb, hb1, ↓reduceIte]; omega
  · have h_cases : g = 1259801 ∨ g = 1259802 := by omega
    rcases h_cases with h_eq | h_eq <;> (subst h_eq; decide)
  · omega
  · simp only [hb, hb1, ↓reduceIte]; omega

private theorem grossIsrCentavos_step3 {g : Nat} (hlo : 1000000 ≤ g) (hhi : g + 3 ≤ 1400000) :
    MxLaw.IsrTarifas.grossIsrCentavos (g + 3) ≤ MxLaw.IsrTarifas.grossIsrCentavos g + 1 := by
  unfold MxLaw.IsrTarifas.grossIsrCentavos
  rw [grossIsrScaled_region hlo (by omega), grossIsrScaled_region (by omega) hhi]
  dsimp only [MxLaw.IsrTarifas.Centavos]
  by_cases hb : g ≤ 1259802 <;> by_cases hb1 : g + 3 ≤ 1259802
  · simp only [hb, hb1, ↓reduceIte]; omega
  · have h_cases : g = 1259800 ∨ g = 1259801 ∨ g = 1259802 := by omega
    rcases h_cases with h_eq | h_eq | h_eq <;> (subst h_eq; decide)
  · omega
  · simp only [hb, hb1, ↓reduceIte]; omega

private theorem netPayWithPhaseout_step1_bound {g : Nat} (hlo : 1000000 ≤ g) (hhi : g + 1 ≤ 1400000) :
    netPayWithPhaseout g ≤ netPayWithPhaseout (g + 1) + 1 := by
  have h1 := grossIsrCentavos_min_region hlo (by omega)
  have h2 := grossIsrCentavos_min_region (by omega) hhi
  have hle := MxLaw.IsrTarifas.gross_isr_le_income g
  have hle' := MxLaw.IsrTarifas.gross_isr_le_income (g + 1)
  have h3 := subsidyPhaseout_le_max g
  have h4 := subsidyPhaseout_le_max (g + 1)
  have hg := grossIsrCentavos_step1 hlo hhi
  have hs := subsidyPhaseout_step1 g
  dsimp only [MxLaw.IsrTarifas.Centavos] at *
  unfold netPayWithPhaseout netIsrWithPhaseout
  omega

private theorem netPayWithPhaseout_step2 {g : Nat} (hlo : 1000000 ≤ g) (hhi : g + 2 ≤ 1400000) :
    netPayWithPhaseout g ≤ netPayWithPhaseout (g + 2) := by
  have h1 := grossIsrCentavos_min_region hlo (by omega)
  have h2 := grossIsrCentavos_min_region (by omega) hhi
  have hle := MxLaw.IsrTarifas.gross_isr_le_income g
  have hle' := MxLaw.IsrTarifas.gross_isr_le_income (g + 2)
  have h3 := subsidyPhaseout_le_max g
  have h4 := subsidyPhaseout_le_max (g + 2)
  have hg := grossIsrCentavos_step2 hlo hhi
  have hs := subsidyPhaseout_step2 g
  dsimp only [MxLaw.IsrTarifas.Centavos] at *
  unfold netPayWithPhaseout netIsrWithPhaseout
  omega

private theorem netPayWithPhaseout_step3 {g : Nat} (hlo : 1000000 ≤ g) (hhi : g + 3 ≤ 1400000) :
    netPayWithPhaseout g ≤ netPayWithPhaseout (g + 3) := by
  have h1 := grossIsrCentavos_min_region hlo (by omega)
  have h2 := grossIsrCentavos_min_region (by omega) hhi
  have hle := MxLaw.IsrTarifas.gross_isr_le_income g
  have hle' := MxLaw.IsrTarifas.gross_isr_le_income (g + 3)
  have h3 := subsidyPhaseout_le_max g
  have h4 := subsidyPhaseout_le_max (g + 3)
  have hg := grossIsrCentavos_step3 hlo hhi
  have hs := subsidyPhaseout_step3 g
  dsimp only [MxLaw.IsrTarifas.Centavos] at *
  unfold netPayWithPhaseout netIsrWithPhaseout
  omega

private theorem netPayWithPhaseout_raise2_aux :
    ∀ k g₁ : Nat, 1000000 ≤ g₁ → g₁ + 2 + k ≤ 1400000 →
      netPayWithPhaseout g₁ ≤ netPayWithPhaseout (g₁ + 2 + k)
  | 0, g₁, hlo, hhi => netPayWithPhaseout_step2 hlo hhi
  | 1, g₁, hlo, hhi => netPayWithPhaseout_step3 hlo hhi
  | k + 2, g₁, hlo, hhi =>
    Nat.le_trans
      (netPayWithPhaseout_raise2_aux k g₁ hlo (by omega))
      (netPayWithPhaseout_step2 (by omega) (by omega))

private theorem netPayWithPhaseout_eq_art96_above {g : Nat} (hg : 1299266 ≤ g) :
    netPayWithPhaseout g = MxLaw.IsrTarifas.netPayArt96 g := by
  have hsub : subsidyPhaseout2026 g = 0 := by
    unfold subsidyPhaseout2026
    have h1 : ¬ g ≤ MxLaw.IsrTarifas.subsidyLimit2026 := by
      change ¬ g ≤ 1149266; omega
    have h2 : ¬ g < subsidyPhaseoutEnd := by
      change ¬ g < 1299266; omega
    simp only [h1, h2, ↓reduceIte]
  simp only [netPayWithPhaseout, netIsrWithPhaseout, hsub, Nat.sub_zero,
    MxLaw.IsrTarifas.netPayArt96]

/-- **Theorem 2 (`subsidio_phaseout_eliminates_cliff`)**:
1. Under current law, `$11,492.66 → $11,492.67` drops net pay by `$535.64` (`1060126 < 1113690`).
2. Under the linear phase-out patch (`phaseoutWidth = 150000`), `$11,492.66` preserves
   `1113690` and `$11,492.67` does NOT drop (`1113690 ≤ 1113690`).
3. **Zero dead zone universally for all `g ≥ 1149266`**: `1113690 ≤ netPayWithPhaseout g`.
4. **Universal monotonicity across `[1000000, 1400000]`**:
   - In exact `1/150000`-centavo scaled units, `netPayWithPhaseoutScaled` is strictly
     increasing for every 1-centavo raise `g₁ < g₂`.
   - In truncated centavos, any `≥ 2`-centavo raise (`g₁ + 2 ≤ g₂`) never reduces net pay
     (and any `g₁ ≤ g₂` drops at most `1` centavo from independent integer divisions). -/
theorem subsidio_phaseout_eliminates_cliff :
    (MxLaw.IsrTarifas.netPayWithSubsidy 1149267 < MxLaw.IsrTarifas.netPayWithSubsidy 1149266 ∧
     MxLaw.IsrTarifas.netPayWithSubsidy 1149266 = 1113690 ∧
     MxLaw.IsrTarifas.netPayWithSubsidy 1149267 = 1060126) ∧
    (netPayWithPhaseout 1149266 = 1113690 ∧
     netPayWithPhaseout 1149267 = 1113690 ∧
     netPayWithPhaseout 1149266 ≤ netPayWithPhaseout 1149267) ∧
    (∀ g : Nat, 1149266 ≤ g → netPayWithPhaseout 1149266 ≤ netPayWithPhaseout g) ∧
    (∀ g₁ g₂ : Nat, 1000000 ≤ g₁ → g₁ < g₂ → g₂ ≤ 1400000 →
      netPayWithPhaseoutScaled g₁ < netPayWithPhaseoutScaled g₂) ∧
    (∀ g₁ g₂ : Nat, 1000000 ≤ g₁ → g₁ + 2 ≤ g₂ → g₂ ≤ 1400000 →
      netPayWithPhaseout g₁ ≤ netPayWithPhaseout g₂) ∧
    (∀ g₁ g₂ : Nat, 1000000 ≤ g₁ → g₁ ≤ g₂ → g₂ ≤ 1400000 →
      netPayWithPhaseout g₁ ≤ netPayWithPhaseout g₂ + 1) := by
  refine ⟨by decide, by decide, ?_, ?_, ?_, ?_⟩
  · intro g hg
    by_cases h66 : g = 1149266
    · subst h66; exact Nat.le_refl _
    · by_cases h67 : g = 1149267
      · subst h67; decide
      · by_cases h_in : g ≤ 1299266
        · have h_step := netPayWithPhaseout_raise2_aux (g - 1149268) 1149266 (by decide) (by omega)
          have h_eq : 1149266 + 2 + (g - 1149268) = g := by omega
          rw [h_eq] at h_step
          exact h_step
        · have h_ge : 1299266 ≤ g := by omega
          rw [netPayWithPhaseout_eq_art96_above h_ge]
          have h_1209 : 1209370 ≤ g := by omega
          have h_not_cliff : ¬ ((1209370 : Nat) = 14188066 ∧ g = 14188067) := by
            intro ⟨h1, _⟩; exact absurd h1 (by decide)
          have h_mono : MxLaw.IsrTarifas.netPayArt96 1209370 ≤ MxLaw.IsrTarifas.netPayArt96 g := by
            rcases MxLaw.IsrTarifas.pure_art96_net_pay_almost_monotone 1209370 g h_1209 with hc | h
            · exact absurd hc h_not_cliff
            · exact h
          have h_eq1 : MxLaw.IsrTarifas.netPayArt96 1209370 = 1113690 := by decide
          have h_eq2 : netPayWithPhaseout 1149266 = 1113690 := by decide
          rw [h_eq1] at h_mono
          rw [h_eq2]
          exact h_mono
  · intro g₁ g₂ hlo hlt hhi
    have h_step := netPayWithPhaseoutScaled_monotone_region (g₂ - (g₁ + 1)) g₁ hlo (by omega)
    have h_eq : g₁ + 1 + (g₂ - (g₁ + 1)) = g₂ := by omega
    rw [h_eq] at h_step
    exact h_step
  · intro g₁ g₂ hlo hle2 hhi
    have h_step := netPayWithPhaseout_raise2_aux (g₂ - (g₁ + 2)) g₁ hlo (by omega)
    have h_eq : g₁ + 2 + (g₂ - (g₁ + 2)) = g₂ := by omega
    rw [h_eq] at h_step
    exact h_step
  · intro g₁ g₂ hlo hle hhi
    by_cases hle2 : g₁ + 2 ≤ g₂
    · have h_step := netPayWithPhaseout_raise2_aux (g₂ - (g₁ + 2)) g₁ hlo (by omega)
      have h_eq : g₁ + 2 + (g₂ - (g₁ + 2)) = g₂ := by omega
      rw [h_eq] at h_step
      omega
    · by_cases heq : g₁ = g₂
      · subst heq; omega
      · have h1 : g₂ = g₁ + 1 := by omega
        subst h1
        exact netPayWithPhaseout_step1_bound hlo hhi

/-! ## 3. RESICO Marginal-Excess Tariff -/

/-- Annual RESICO tax applying LISR Art. 113-F rates (`100`, `110`, `150`, `200`, `250` bps)
    solely to the marginal excess within each bracket (`0` remainder at every threshold). -/
def resicoAnnualMarginalTax (g : Nat) : Nat :=
  if g ≤ 30000000 then
    (g * 100) / 10000
  else if g ≤ 60000000 then
    300000 + ((g - 30000000) * 110) / 10000
  else if g ≤ 100000000 then
    630000 + ((g - 60000000) * 150) / 10000
  else if g ≤ 250000000 then
    1230000 + ((g - 100000000) * 200) / 10000
  else
    4230000 + ((g - 250000000) * 250) / 10000

def resicoAnnualMarginalNet (g : Nat) : Nat :=
  g - resicoAnnualMarginalTax g

private theorem resicoAnnualMarginalTax_le (g : Nat) :
    resicoAnnualMarginalTax g ≤ g := by
  unfold resicoAnnualMarginalTax
  by_cases h1 : g ≤ 30000000
  · simp only [h1, ↓reduceIte]; omega
  · by_cases h2 : g ≤ 60000000
    · simp only [h1, h2, ↓reduceIte]; omega
    · by_cases h3 : g ≤ 100000000
      · simp only [h1, h2, h3, ↓reduceIte]; omega
      · by_cases h4 : g ≤ 250000000
        · simp only [h1, h2, h3, h4, ↓reduceIte]; omega
        · simp only [h1, h2, h3, h4, ↓reduceIte]; omega

private theorem resicoAnnualMarginalTax_step (g : Nat) :
    resicoAnnualMarginalTax (g + 1) ≤ resicoAnnualMarginalTax g + 1 := by
  unfold resicoAnnualMarginalTax
  by_cases h1 : g + 1 ≤ 30000000
  · have h1' : g ≤ 30000000 := by omega
    simp only [h1, h1', ↓reduceIte]; omega
  · by_cases eq1 : g = 30000000
    · subst eq1; decide
    · have g1 : ¬ g ≤ 30000000 := by omega
      by_cases h2 : g + 1 ≤ 60000000
      · have h2' : g ≤ 60000000 := by omega
        simp only [h1, g1, h2, h2', ↓reduceIte]; omega
      · by_cases eq2 : g = 60000000
        · subst eq2; decide
        · have g2 : ¬ g ≤ 60000000 := by omega
          by_cases h3 : g + 1 ≤ 100000000
          · have h3' : g ≤ 100000000 := by omega
            simp only [h1, g1, h2, g2, h3, h3', ↓reduceIte]; omega
          · by_cases eq3 : g = 100000000
            · subst eq3; decide
            · have g3 : ¬ g ≤ 100000000 := by omega
              by_cases h4 : g + 1 ≤ 250000000
              · have h4' : g ≤ 250000000 := by omega
                simp only [h1, g1, h2, g2, h3, g3, h4, h4', ↓reduceIte]; omega
              · by_cases eq4 : g = 250000000
                · subst eq4; decide
                · have g4 : ¬ g ≤ 250000000 := by omega
                  simp only [h1, g1, h2, g2, h3, g3, h4, g4, ↓reduceIte]; omega

private theorem resicoAnnualMarginalNet_step (g : Nat) :
    resicoAnnualMarginalNet g ≤ resicoAnnualMarginalNet (g + 1) := by
  have h_le := resicoAnnualMarginalTax_le g
  have h_le1 := resicoAnnualMarginalTax_le (g + 1)
  have h_step := resicoAnnualMarginalTax_step g
  unfold resicoAnnualMarginalNet
  omega

private theorem resicoAnnualMarginalNet_monotone_aux :
    ∀ k g₁ : Nat, resicoAnnualMarginalNet g₁ ≤ resicoAnnualMarginalNet (g₁ + k)
  | 0, _ => Nat.le_refl _
  | k + 1, g₁ =>
    Nat.le_trans
      (resicoAnnualMarginalNet_monotone_aux k g₁)
      (resicoAnnualMarginalNet_step (g₁ + k))

/-- **Theorem 3 (`resico_marginal_eliminates_all_cliffs`)**:
1. Current law (`MxLaw.Resico`) drops by `$12,499.99` (`1249999` centavos) at
   `$2,500,000.00 → $2,500,000.01` (`245000000 → 243750001`).
2. Marginal-excess RESICO is universally non-decreasing across ALL `Nat` (`0` cliffs, `0` dead zone).
3. Concrete boundary values at `$2,500,000.00 → $2,500,000.01`: `245770000 ≤ 245770001`. -/
theorem resico_marginal_eliminates_all_cliffs :
    (MxLaw.Resico.resicoAnnualNet .y2026 250000000 = 245000000 ∧
     MxLaw.Resico.resicoAnnualNet .y2026 250000001 = 243750001 ∧
     MxLaw.Resico.resicoAnnualNet .y2026 250000001 <
       MxLaw.Resico.resicoAnnualNet .y2026 250000000) ∧
    (∀ g₁ g₂ : Nat, g₁ ≤ g₂ → resicoAnnualMarginalNet g₁ ≤ resicoAnnualMarginalNet g₂) ∧
    (resicoAnnualMarginalNet 250000000 = 245770000 ∧
     resicoAnnualMarginalNet 250000001 = 245770001 ∧
     resicoAnnualMarginalNet 250000000 ≤ resicoAnnualMarginalNet 250000001) := by
  refine ⟨by decide, ?_, by decide⟩
  intro g₁ g₂ hle
  have h := resicoAnnualMarginalNet_monotone_aux (g₂ - g₁) g₁
  have heq : g₁ + (g₂ - g₁) = g₂ := by omega
  rw [heq] at h
  exact h

/-! ## 4. LSS Art. 168 Re-Anchored Pension Bands -/

/-- Re-anchored LSS Art. 168 fr. II a) bands expressed solely in consistent multiples of
    `smgDaily` (`0`: `≤ 1.00 SM`, `1`: `≤ 1.50 SM`, `2`: `≤ 2.00 SM`, `3`: `≤ 2.50 SM`,
    `4`: `≤ 3.00 SM`, `5`: `≤ 3.50 SM`, `6`: `≤ 4.00 SM`, `7`: `> 4.00 SM`). -/
def reanchoredBand (smgDaily sbcDaily : Nat) : Nat :=
  if sbcDaily ≤ smgDaily then 0
  else if 2 * sbcDaily ≤ 3 * smgDaily then 1
  else if sbcDaily ≤ 2 * smgDaily then 2
  else if 2 * sbcDaily ≤ 5 * smgDaily then 3
  else if sbcDaily ≤ 3 * smgDaily then 4
  else if 2 * sbcDaily ≤ 7 * smgDaily then 5
  else if sbcDaily ≤ 4 * smgDaily then 6
  else 7

/-- **Theorem 4 (`lss168_reanchored_bands_all_reachable`)**:
For ANY daily minimum wage `smg ≥ 100` (`$1.00 MXN`, covering General SMG, Border-Zone ZLFN,
and any future indexation), every single one of the 8 bands is reachable (`0` dead bands). -/
theorem lss168_reanchored_bands_all_reachable :
    ∀ (smg : Nat), 100 ≤ smg →
      ∀ (b : Fin 8), ∃ (sbc : Nat), smg ≤ sbc ∧ reanchoredBand smg sbc = b.val := by
  intro smg hsmg b
  rcases b with ⟨bv, hbv⟩
  match bv with
  | 0 =>
    refine ⟨smg, Nat.le_refl _, ?_⟩
    unfold reanchoredBand
    simp
  | 1 =>
    refine ⟨smg + 1, by omega, ?_⟩
    unfold reanchoredBand
    have h0 : ¬ smg + 1 ≤ smg := by omega
    have h1 : 2 * (smg + 1) ≤ 3 * smg := by omega
    simp [h0, h1]
  | 2 =>
    refine ⟨2 * smg, by omega, ?_⟩
    unfold reanchoredBand
    have h0 : ¬ 2 * smg ≤ smg := by omega
    have h1 : ¬ 2 * (2 * smg) ≤ 3 * smg := by omega
    simp [h0, h1]
  | 3 =>
    refine ⟨2 * smg + 1, by omega, ?_⟩
    unfold reanchoredBand
    have h0 : ¬ 2 * smg + 1 ≤ smg := by omega
    have h1 : ¬ 2 * (2 * smg + 1) ≤ 3 * smg := by omega
    have h2 : ¬ 2 * smg + 1 ≤ 2 * smg := by omega
    have h3 : 2 * (2 * smg + 1) ≤ 5 * smg := by omega
    simp [h0, h1, h2, h3]
  | 4 =>
    refine ⟨3 * smg, by omega, ?_⟩
    unfold reanchoredBand
    have h0 : ¬ 3 * smg ≤ smg := by omega
    have h1 : ¬ 2 * (3 * smg) ≤ 3 * smg := by omega
    have h2 : ¬ 3 * smg ≤ 2 * smg := by omega
    have h3 : ¬ 2 * (3 * smg) ≤ 5 * smg := by omega
    simp [h0, h1, h2, h3]
  | 5 =>
    refine ⟨3 * smg + 1, by omega, ?_⟩
    unfold reanchoredBand
    have h0 : ¬ 3 * smg + 1 ≤ smg := by omega
    have h1 : ¬ 2 * (3 * smg + 1) ≤ 3 * smg := by omega
    have h2 : ¬ 3 * smg + 1 ≤ 2 * smg := by omega
    have h3 : ¬ 2 * (3 * smg + 1) ≤ 5 * smg := by omega
    have h4 : ¬ 3 * smg + 1 ≤ 3 * smg := by omega
    have h5 : 2 * (3 * smg + 1) ≤ 7 * smg := by omega
    simp [h0, h1, h2, h3, h4, h5]
  | 6 =>
    refine ⟨4 * smg, by omega, ?_⟩
    unfold reanchoredBand
    have h0 : ¬ 4 * smg ≤ smg := by omega
    have h1 : ¬ 2 * (4 * smg) ≤ 3 * smg := by omega
    have h2 : ¬ 4 * smg ≤ 2 * smg := by omega
    have h3 : ¬ 2 * (4 * smg) ≤ 5 * smg := by omega
    have h4 : ¬ 4 * smg ≤ 3 * smg := by omega
    have h5 : ¬ 2 * (4 * smg) ≤ 7 * smg := by omega
    simp [h0, h1, h2, h3, h4, h5]
  | 7 =>
    refine ⟨4 * smg + 1, by omega, ?_⟩
    unfold reanchoredBand
    have h0 : ¬ 4 * smg + 1 ≤ smg := by omega
    have h1 : ¬ 2 * (4 * smg + 1) ≤ 3 * smg := by omega
    have h2 : ¬ 4 * smg + 1 ≤ 2 * smg := by omega
    have h3 : ¬ 2 * (4 * smg + 1) ≤ 5 * smg := by omega
    have h4 : ¬ 4 * smg + 1 ≤ 3 * smg := by omega
    have h5 : ¬ 2 * (4 * smg + 1) ≤ 7 * smg := by omega
    have h6 : ¬ 4 * smg + 1 ≤ 4 * smg := by omega
    simp [h0, h1, h2, h3, h4, h5, h6]
  | n + 8 => exact absurd hbv (by omega)

/-! ## 5. CFF Art. 82 Orphan Repeal -/

def art82BracketsPatched : List MxLaw.CffArt81_82.FineBracket :=
  MxLaw.CffArt81_82.art82Brackets.filter
    (fun b => b.paramId != "cff82.xiii" && b.paramId != "cff82.xv")

/-- **Theorem 5 (`cff82_after_repeal_zero_orphans`)**:
Repealing `cff82.xiii` and `cff82.xv` reduces orphan brackets from `2` to `0`, leaves `57`
active brackets, and preserves coverage of every active Art. 81 infraction fraction. -/
theorem cff82_after_repeal_zero_orphans :
    MxLaw.CffArt81_82.orphanBrackets MxLaw.CffArt81_82.art81Fractions art82BracketsPatched = [] ∧
    (∀ f ∈ MxLaw.CffArt81_82.art81Fractions,
      f.repealed = false → f.marker ∈ MxLaw.CffArt81_82.coveredMarkers art82BracketsPatched) ∧
    art82BracketsPatched.length = 57 := by
  decide

/-! ## 6. CNPP Art. 240 Negation Fix -/

def art240FixedTriggersSeizure (v : MxLaw.CnppAuditoria.VehicleCheck) : Bool :=
  !(MxLaw.CnppAuditoria.art239QualifiesForRelease v)

/-- **Theorem 6 (`cnpp_art240_negation_fix`)**:
Negating the Art. 239 release predicate in Art. 240 produces an exact partition:
release and seizure are mutually exclusive and exhaustive for every `VehicleCheck`. -/
theorem cnpp_art240_negation_fix :
    ∀ (v : MxLaw.CnppAuditoria.VehicleCheck),
      MxLaw.CnppAuditoria.art239QualifiesForRelease v = true ↔
        art240FixedTriggersSeizure v = false := by
  intro v
  unfold art240FixedTriggersSeizure
  cases MxLaw.CnppAuditoria.art239QualifiesForRelease v <;> simp

/-! ## 7. CNPP Art. 476 Single-Window Fix -/

/-- **Theorem 7 (`cnpp_art476_single_window_nonempty`)**:
Removing the duplicated paragraph 2 from CNPP Art. 476 restores a non-empty `11`-calendar-day
hearing window `[adhesionEnd + 5, adhesionEnd + 15]` for every appeal. -/
theorem cnpp_art476_single_window_nonempty :
    ∀ (adhesionEnd : Nat),
      MxLaw.CnppAuditoria.satisfiesArt476Para1 adhesionEnd (adhesionEnd + 5) ∧
      (adhesionEnd + 15) - (adhesionEnd + 5) + 1 = 11 := by
  intro adhesionEnd
  unfold MxLaw.CnppAuditoria.satisfiesArt476Para1
  omega

/-! ## 8. CPEUM Art. 100 TDJ Pigeonhole Fix -/

/-- **Theorem 8 (`cpeum_art100_tdj_recusal_fix_iff`)**:
Full recusal of the instructing commission (`comm ≤ total`) while achieving an appellate
majority (`votes`) holds iff `total ≥ comm + votes`. Current law (`5 - 3 < 4`) fails,
whereas enlarging the Plenum to 7 (`7 - 3 ≥ 4`) and single-judge first instance (`5 - 1 ≥ 4`)
both satisfy full recusal (`0` conflicted votes). -/
theorem cpeum_art100_tdj_recusal_fix_iff :
    (∀ (total comm votes : Nat), comm ≤ total →
      (total - comm ≥ votes ↔ total ≥ comm + votes)) ∧
    ¬ (5 - 3 ≥ 4) ∧
    (7 - 3 ≥ 4) ∧
    (5 - 1 ≥ 4) := by
  refine ⟨fun total comm votes h => by omega, by decide, by decide, by decide⟩

/-! ## 9. LSS Art. 36 Minimum-Wage IMSS Phase-Out -/

def lss36PhaseoutWidth : Nat := 50000
def lss36PhaseoutEnd : Nat := MxLaw.ImssNomina2026.smgMonthly30 + lss36PhaseoutWidth

def workerImssWithLss36Phaseout (g : Nat) : Nat :=
  if g ≤ MxLaw.ImssNomina2026.smgMonthly30 then
    0
  else if g < lss36PhaseoutEnd then
    (MxLaw.ImssNomina2026.workerImssMonthlyFromGross g *
      (g - MxLaw.ImssNomina2026.smgMonthly30)) / lss36PhaseoutWidth
  else
    MxLaw.ImssNomina2026.workerImssMonthlyFromGross g

def realNetPayWithLss36Phaseout (g : Nat) : Nat :=
  g - MxLaw.IsrTarifas.netIsrWithSubsidy g - workerImssWithLss36Phaseout g

private theorem netIsrWithSubsidy_b2 {g : Nat} (hlo : 822284 ≤ g) (hhi : g ≤ 1149266) :
    MxLaw.IsrTarifas.netIsrWithSubsidy g =
      (10000 * 42095 + (g - 716852) * 1088) / 10000 - 53565 := by
  unfold MxLaw.IsrTarifas.netIsrWithSubsidy MxLaw.IsrTarifas.subsidy2026
    MxLaw.IsrTarifas.subsidyLimit2026 MxLaw.IsrTarifas.flatSubsidy2026
  have hcond : 1 ≤ g ∧ g ≤ 1149266 := ⟨by omega, hhi⟩
  simp only [hcond, and_self, ↓reduceIte]
  unfold MxLaw.IsrTarifas.grossIsrCentavos MxLaw.IsrTarifas.grossIsrScaled
  rw [findBracket_b2 (by omega) (by omega)]
  rfl

private theorem div_mul_lt_bound (n d : Nat) (hd : 0 < d) :
    n < d * (n / d) + d := by
  have h1 := Nat.div_add_mod n d
  have h2 := Nat.mod_lt n hd
  omega

private theorem div_add_le_one (n d delta : Nat) (hd : 0 < d) (hdelta : delta < d) :
    (n + delta) / d ≤ n / d + 1 := by
  have hrem := div_mul_lt_bound n d hd
  have hlt : n + delta < d * (n / d + 2) := by
    rw [Nat.mul_add]
    omega
  exact Nat.lt_succ_iff.mp (Nat.div_lt_of_lt_mul hlt)

private theorem div_add_le_eight (n d delta : Nat) (hd : 0 < d) (hdelta : delta < 8 * d) :
    (n + delta) / d ≤ n / d + 8 := by
  have hrem := div_mul_lt_bound n d hd
  have hlt : n + delta < d * (n / d + 9) := by
    rw [Nat.mul_add]
    omega
  exact Nat.lt_succ_iff.mp (Nat.div_lt_of_lt_mul hlt)

private theorem netIsrWithSubsidy_step_lss36 {g k : Nat} (hlo : 945120 ≤ g)
    (hhi : g + k ≤ 1149266) (hk : k ≤ 9) :
    MxLaw.IsrTarifas.netIsrWithSubsidy (g + k) ≤ MxLaw.IsrTarifas.netIsrWithSubsidy g + 1 ∧
    MxLaw.IsrTarifas.netIsrWithSubsidy g ≤ 100000 := by
  refine ⟨?_, ?_⟩
  · rw [netIsrWithSubsidy_b2 (by omega) hhi, netIsrWithSubsidy_b2 (by omega) (by omega)]
    have hsub : g + k - 716852 = (g - 716852) + k := by omega
    have hmul : 10000 * 42095 + (g + k - 716852) * 1088 =
        (10000 * 42095 + (g - 716852) * 1088) + k * 1088 := by
      rw [hsub, Nat.add_mul, Nat.add_assoc]
    have hk_mul : k * 1088 < 10000 := by
      have : k * 1088 ≤ 9 * 1088 := Nat.mul_le_mul_right 1088 hk
      omega
    have hdiv := div_add_le_one (10000 * 42095 + (g - 716852) * 1088) 10000 (k * 1088)
      (by decide) hk_mul
    rw [hmul]
    exact Nat.le_trans (Nat.sub_le_sub_right hdiv 53565) (by omega)
  · rw [netIsrWithSubsidy_b2 (by omega) (by omega)]
    have hle : 10000 * 42095 + (g - 716852) * 1088 ≤
        10000 * 42095 + (1149266 - 716852) * 1088 :=
      Nat.add_le_add_left (Nat.mul_le_mul_right 1088 (by omega)) _
    have hdiv := Nat.div_lt_of_lt_mul (Nat.lt_of_le_of_lt hle (by decide : _ < 10000 * 153566))
    exact Nat.le_trans (Nat.sub_le_sub_right (Nat.lt_succ_iff.mp hdiv) 53565) (by decide)

private theorem workerImss_b2_eq {g : Nat} (hlo : 945121 ≤ g) (hhi : g ≤ 1149266) :
    MxLaw.ImssNomina2026.workerImssMonthlyFromGross g =
      (g * 10493 / 10000) * 2375 / 100000 +
      ((g * 10493 / 10000) - 1055790) * 400 / 100000 := by
  unfold MxLaw.ImssNomina2026.workerImssMonthlyFromGross MxLaw.ImssNomina2026.sbcMonthly
    MxLaw.ImssNomina2026.smgMonthly30 MxLaw.ImssNomina2026.monthDays
    MxLaw.ImssNomina2026.smgDaily2026 MxLaw.ImssNomina2026.minIntegrationFactorBps
    MxLaw.ImssNomina2026.cap25UmaDaily2026 MxLaw.ImssNomina2026.umaDaily2026
    MxLaw.ImssNomina2026.baseWorkerRate MxLaw.ImssNomina2026.emWorkerRate
    MxLaw.ImssNomina2026.gmPensionWorkerRate MxLaw.ImssNomina2026.ivWorkerRate
    MxLaw.ImssNomina2026.cesantiaVejezWorkerRate MxLaw.ImssNomina2026.threeUmaMonthly30
    MxLaw.ImssNomina2026.threeUmaDaily2026 MxLaw.ImssNomina2026.excess3UmaWorkerRate
  have hnot : ¬ g ≤ 30 * 31504 := by omega
  have hmin : min (g * 10493 / 10000) (30 * (25 * 11731)) = g * 10493 / 10000 := by omega
  simp only [hnot, ↓reduceIte, hmin]
  rfl

private theorem workerImss_arith (s s' : Nat) (hs_le : s ≤ s') (hs_step : s' ≤ s + 8)
    (hs_max : s ≤ 1205924) :
    s * 2375 / 100000 + (s - 1055790) * 400 / 100000 ≤
      s' * 2375 / 100000 + (s' - 1055790) * 400 / 100000 ∧
    s' * 2375 / 100000 + (s' - 1055790) * 400 / 100000 ≤
      s * 2375 / 100000 + (s - 1055790) * 400 / 100000 + 2 ∧
    s * 2375 / 100000 + (s - 1055790) * 400 / 100000 ≤ 30000 ∧
    (s' ≤ 1044186 →
      s' * 2375 / 100000 + (s' - 1055790) * 400 / 100000 ≤
        s * 2375 / 100000 + (s - 1055790) * 400 / 100000 + 1 ∧
      s * 2375 / 100000 + (s - 1055790) * 400 / 100000 ≤ 24800) := by
  have hbase_le : s * 2375 / 100000 ≤ s' * 2375 / 100000 :=
    Nat.div_le_div_right (Nat.mul_le_mul_right 2375 hs_le)
  have hbase_step : s' * 2375 / 100000 ≤ s * 2375 / 100000 + 1 := by
    have hmul : s' * 2375 ≤ s * 2375 + 8 * 2375 := by
      have := Nat.mul_le_mul_right 2375 hs_step
      rwa [Nat.add_mul] at this
    have hdiv := div_add_le_one (s * 2375) 100000 (8 * 2375) (by decide) (by decide)
    exact Nat.le_trans (Nat.div_le_div_right hmul) hdiv
  have hexc_le : (s - 1055790) * 400 / 100000 ≤ (s' - 1055790) * 400 / 100000 :=
    Nat.div_le_div_right (Nat.mul_le_mul_right 400 (Nat.sub_le_sub_right hs_le 1055790))
  have hexc_step : (s' - 1055790) * 400 / 100000 ≤ (s - 1055790) * 400 / 100000 + 1 := by
    have hmul : (s' - 1055790) * 400 ≤ (s - 1055790) * 400 + 8 * 400 := by
      have := Nat.mul_le_mul_right 400 (by omega : s' - 1055790 ≤ (s - 1055790) + 8)
      rwa [Nat.add_mul] at this
    have hdiv := div_add_le_one ((s - 1055790) * 400) 100000 (8 * 400) (by decide) (by decide)
    exact Nat.le_trans (Nat.div_le_div_right hmul) hdiv
  refine ⟨Nat.add_le_add hbase_le hexc_le,
    Nat.le_trans (Nat.add_le_add hbase_step hexc_step) (by omega), ?_, ?_⟩
  · have h1 : s * 2375 / 100000 < 28642 :=
      Nat.div_lt_of_lt_mul (Nat.lt_of_le_of_lt (Nat.mul_le_mul_right 2375 hs_max)
        (by decide : 1205924 * 2375 < 100000 * 28642))
    have h2 : (s - 1055790) * 400 / 100000 < 1359 :=
      Nat.div_lt_of_lt_mul (Nat.lt_of_le_of_lt
        (Nat.mul_le_mul_right 400 (by omega : s - 1055790 ≤ 1205924 - 1055790))
        (by decide : (1205924 - 1055790) * 400 < 100000 * 1359))
    omega
  · intro hsmall
    have hs_small : s ≤ 1044186 := by omega
    have hs'_le : s' ≤ 1055790 := by omega
    have hexc_0 : (s - 1055790) * 400 / 100000 = 0 := by
      have : s - 1055790 = 0 := by omega
      rw [this]
    have hexc'_0 : (s' - 1055790) * 400 / 100000 = 0 := by
      have : s' - 1055790 = 0 := by omega
      rw [this]
    rw [hexc_0, hexc'_0, Nat.add_zero, Nat.add_zero]
    have hdiv := Nat.div_lt_of_lt_mul (Nat.lt_of_le_of_lt
      (Nat.mul_le_mul_right 2375 hs_small) (by decide : 1044186 * 2375 < 100000 * 24801))
    exact ⟨hbase_step, Nat.lt_succ_iff.mp hdiv⟩

private theorem workerImss_step_bounds {g k : Nat} (hlo : 945121 ≤ g)
    (hhi : g + k ≤ 1149266) (hk : k ≤ 7) :
    MxLaw.ImssNomina2026.workerImssMonthlyFromGross g ≤
      MxLaw.ImssNomina2026.workerImssMonthlyFromGross (g + k) ∧
    MxLaw.ImssNomina2026.workerImssMonthlyFromGross (g + k) ≤
      MxLaw.ImssNomina2026.workerImssMonthlyFromGross g + 2 ∧
    MxLaw.ImssNomina2026.workerImssMonthlyFromGross g ≤ 30000 ∧
    (g + k ≤ 995127 →
      MxLaw.ImssNomina2026.workerImssMonthlyFromGross (g + k) ≤
        MxLaw.ImssNomina2026.workerImssMonthlyFromGross g + 1 ∧
      MxLaw.ImssNomina2026.workerImssMonthlyFromGross g ≤ 24800) := by
  rw [workerImss_b2_eq hlo (by omega), workerImss_b2_eq (by omega) hhi]
  have hsbc_le : g * 10493 / 10000 ≤ (g + k) * 10493 / 10000 :=
    Nat.div_le_div_right (Nat.mul_le_mul_right 10493 (by omega))
  have hsbc_step : (g + k) * 10493 / 10000 ≤ g * 10493 / 10000 + 8 := by
    have hk_mul : k * 10493 < 8 * 10000 := by
      have := Nat.mul_le_mul_right 10493 hk
      omega
    rw [Nat.add_mul]
    exact div_add_le_eight (g * 10493) 10000 (k * 10493) (by decide) hk_mul
  have hs_max : g * 10493 / 10000 ≤ 1205924 := by
    have hmul : g * 10493 ≤ 1149266 * 10493 := Nat.mul_le_mul_right 10493 (by omega)
    have hdiv := Nat.div_lt_of_lt_mul (Nat.lt_of_le_of_lt hmul (by decide : _ < 10000 * 1205925))
    exact Nat.lt_succ_iff.mp hdiv
  have hres := workerImss_arith (g * 10493 / 10000) ((g + k) * 10493 / 10000)
    hsbc_le hsbc_step hs_max
  refine ⟨hres.1, hres.2.1, hres.2.2.1, ?_⟩
  intro hsmall
  have hs'_small : (g + k) * 10493 / 10000 ≤ 1044186 := by
    have hmul : (g + k) * 10493 ≤ 995127 * 10493 := Nat.mul_le_mul_right 10493 hsmall
    have hdiv := Nat.div_lt_of_lt_mul (Nat.lt_of_le_of_lt hmul (by decide : _ < 10000 * 1044187))
    exact Nat.lt_succ_iff.mp hdiv
  exact hres.2.2.2 hs'_small

private theorem workerImssWithLss36Phaseout_le_30000 {g : Nat} (hhi : g ≤ 1149266) :
    workerImssWithLss36Phaseout g ≤ 30000 := by
  unfold workerImssWithLss36Phaseout lss36PhaseoutEnd lss36PhaseoutWidth
    MxLaw.ImssNomina2026.smgMonthly30 MxLaw.ImssNomina2026.monthDays
    MxLaw.ImssNomina2026.smgDaily2026
  by_cases h1 : g ≤ 30 * 31504
  · simp only [h1, ↓reduceIte]; omega
  · have h_w : MxLaw.ImssNomina2026.workerImssMonthlyFromGross g ≤ 30000 :=
      (workerImss_step_bounds (k := 0) (by omega) hhi (by decide)).2.2.1
    by_cases h2 : g < 30 * 31504 + 50000
    · simp only [h1, h2, ↓reduceIte]
      have hmul : MxLaw.ImssNomina2026.workerImssMonthlyFromGross g * (g - 30 * 31504) ≤
          30000 * 50000 := Nat.mul_le_mul h_w (by omega)
      have hdiv := Nat.div_lt_of_lt_mul
        (Nat.lt_of_le_of_lt hmul (by decide : 30000 * 50000 < 50000 * 30001))
      exact Nat.lt_succ_iff.mp hdiv
    · simp only [h1, h2, ↓reduceIte]
      exact h_w

private theorem po_in_arith4to7 (w w' x q k : Nat) (hw_step : w' ≤ w + 1) (hw_max : w ≤ 24800)
    (hx : x < 50000) (hk4 : 4 ≤ k) (hrem : w * x < 50000 * q + 50000) :
    (w' * (x + k)) / 50000 ≤ q + (k - 1) := by
  have hmul1 : w' * (x + k) ≤ (w + 1) * (x + k) := Nat.mul_le_mul_right (x + k) hw_step
  have hmul2 : (w + 1) * (x + k) = w * x + k * w + x + k := by
    rw [Nat.add_mul, Nat.mul_add, Nat.mul_add, Nat.one_mul, Nat.mul_comm w k]
    omega
  have hkw : k * w ≤ k * 24800 := Nat.mul_le_mul_left k hw_max
  have hlt : w' * (x + k) < 50000 * (q + k) := by omega
  have hdiv : w' * (x + k) / 50000 < q + k := Nat.div_lt_of_lt_mul hlt
  omega

private theorem po_cross_arith4to7 (w w' x q k : Nat) (hw_step : w' ≤ w + 1) (hw_max : w ≤ 24800)
    (hx_le : x ≤ 50000) (hdiff : 50000 - x ≤ k) (hk4 : 4 ≤ k)
    (hrem : w * x < 50000 * q + 50000) :
    w' ≤ q + (k - 1) := by
  have h50k_eq : 50000 * w = w * x + w * (50000 - x) := by
    rw [Nat.mul_comm 50000 w, ← Nat.mul_add]
    have : x + (50000 - x) = 50000 := by omega
    rw [this]
  have hrem_x : w * (50000 - x) ≤ 24800 * k := Nat.mul_le_mul hw_max hdiff
  have hmul_w' : 50000 * w' ≤ 50000 * (w + 1) := Nat.mul_le_mul_left 50000 hw_step
  have hlt : 50000 * w' < 50000 * (q + k) := by omega
  have hw'_lt : w' < q + k := Nat.lt_of_mul_lt_mul_left hlt
  omega

private theorem po_in_arith1to3 (w w' x q k : Nat) (hw_step : w' ≤ w + 1) (hw_max : w ≤ 24800)
    (hx : x < 50000) (hrem : w * x < 50000 * q + 50000) :
    (w' * (x + k)) / 50000 ≤ q + (k + 1) := by
  have hmul1 : w' * (x + k) ≤ (w + 1) * (x + k) := Nat.mul_le_mul_right (x + k) hw_step
  have hmul2 : (w + 1) * (x + k) = w * x + k * w + x + k := by
    rw [Nat.add_mul, Nat.mul_add, Nat.mul_add, Nat.one_mul, Nat.mul_comm w k]
    omega
  have hkw : k * w ≤ k * 24800 := Nat.mul_le_mul_left k hw_max
  have hlt : w' * (x + k) < 50000 * (q + k + 2) := by omega
  have hdiv : w' * (x + k) / 50000 < q + k + 2 := Nat.div_lt_of_lt_mul hlt
  omega

private theorem po_cross_arith1to3 (w w' x q k : Nat) (hw_step : w' ≤ w + 1) (hw_max : w ≤ 24800)
    (hx_le : x ≤ 50000) (hdiff : 50000 - x ≤ k) (hrem : w * x < 50000 * q + 50000) :
    w' ≤ q + (k + 1) := by
  have h50k_eq : 50000 * w = w * x + w * (50000 - x) := by
    rw [Nat.mul_comm 50000 w, ← Nat.mul_add]
    have : x + (50000 - x) = 50000 := by omega
    rw [this]
  have hrem_x : w * (50000 - x) ≤ 24800 * k := Nat.mul_le_mul hw_max hdiff
  have hmul_w' : 50000 * w' ≤ 50000 * (w + 1) := Nat.mul_le_mul_left 50000 hw_step
  have hlt : 50000 * w' < 50000 * (q + k + 2) := by omega
  have hw'_lt : w' < q + k + 2 := Nat.lt_of_mul_lt_mul_left hlt
  omega

private theorem workerImssWithLss36Phaseout_step4to7 {g k : Nat} (hlo : 945120 ≤ g)
    (hhi : g + k ≤ 1149266) (hk4 : 4 ≤ k) (hk7 : k ≤ 7) :
    workerImssWithLss36Phaseout (g + k) ≤ workerImssWithLss36Phaseout g + (k - 1) := by
  by_cases hg0 : g = 945120
  · subst hg0
    have hk_cases : k = 4 ∨ k = 5 ∨ k = 6 ∨ k = 7 := by omega
    rcases hk_cases with rfl | rfl | rfl | rfl <;> decide
  · have hg1 : 945121 ≤ g := by omega
    have hsmg_eq : MxLaw.ImssNomina2026.smgMonthly30 = 945120 := rfl
    have hpow_eq : lss36PhaseoutWidth = 50000 := rfl
    have hend_eq : lss36PhaseoutEnd = 995120 := rfl
    have ⟨_, hw_step2, _, hsmall⟩ := workerImss_step_bounds hg1 hhi hk7
    by_cases h_hi_band : 995120 ≤ g
    · unfold workerImssWithLss36Phaseout
      rw [hsmg_eq, hend_eq]
      have hn1 : ¬ g ≤ 945120 := by omega
      have hn2 : ¬ g < 995120 := by omega
      have hn3 : ¬ g + k ≤ 945120 := by omega
      have hn4 : ¬ g + k < 995120 := by omega
      simp only [hn1, hn2, hn3, hn4, ↓reduceIte]
      exact Nat.le_trans hw_step2 (by omega)
    · have hg_lt : g < 995120 := by omega
      obtain ⟨hw_step1, hw_24800⟩ := hsmall (by omega)
      have hx_eq : g + k - 945120 = (g - 945120) + k := by omega
      have hrem := div_mul_lt_bound
        (MxLaw.ImssNomina2026.workerImssMonthlyFromGross g * (g - 945120)) 50000 (by decide)
      by_cases h_in_po : g + k < 995120
      · unfold workerImssWithLss36Phaseout
        rw [hsmg_eq, hpow_eq, hend_eq]
        have hn1 : ¬ g ≤ 945120 := by omega
        have hn2 : ¬ g + k ≤ 945120 := by omega
        simp only [hn1, hg_lt, hn2, h_in_po, ↓reduceIte]
        rw [hx_eq]
        exact po_in_arith4to7 _ _ (g - 945120) _ k hw_step1 hw_24800 (by omega) hk4 hrem
      · unfold workerImssWithLss36Phaseout
        rw [hsmg_eq, hpow_eq, hend_eq]
        have hn1 : ¬ g ≤ 945120 := by omega
        have hn2 : ¬ g + k ≤ 945120 := by omega
        simp only [hn1, hg_lt, hn2, h_in_po, ↓reduceIte]
        exact po_cross_arith4to7 _ _ (g - 945120) _ k hw_step1 hw_24800
          (by omega) (by omega) hk4 hrem

private theorem workerImssWithLss36Phaseout_step1to3 {g k : Nat} (hlo : 945120 ≤ g)
    (hhi : g + k ≤ 1149266) (hk1 : 1 ≤ k) (hk3 : k ≤ 3) :
    workerImssWithLss36Phaseout (g + k) ≤ workerImssWithLss36Phaseout g + (k + 1) := by
  by_cases hg0 : g = 945120
  · subst hg0
    have hk_cases : k = 1 ∨ k = 2 ∨ k = 3 := by omega
    rcases hk_cases with rfl | rfl | rfl <;> decide
  · have hg1 : 945121 ≤ g := by omega
    have hsmg_eq : MxLaw.ImssNomina2026.smgMonthly30 = 945120 := rfl
    have hpow_eq : lss36PhaseoutWidth = 50000 := rfl
    have hend_eq : lss36PhaseoutEnd = 995120 := rfl
    obtain ⟨_, hw_step2, _, hsmall⟩ := workerImss_step_bounds hg1 hhi (by omega)
    by_cases h_hi_band : 995120 ≤ g
    · unfold workerImssWithLss36Phaseout
      rw [hsmg_eq, hend_eq]
      have hn1 : ¬ g ≤ 945120 := by omega
      have hn2 : ¬ g < 995120 := by omega
      have hn3 : ¬ g + k ≤ 945120 := by omega
      have hn4 : ¬ g + k < 995120 := by omega
      simp only [hn1, hn2, hn3, hn4, ↓reduceIte]
      exact Nat.le_trans hw_step2 (by omega)
    · have hg_lt : g < 995120 := by omega
      obtain ⟨hw_step1, hw_24800⟩ := hsmall (by omega)
      have hx_eq : g + k - 945120 = (g - 945120) + k := by omega
      have hrem := div_mul_lt_bound
        (MxLaw.ImssNomina2026.workerImssMonthlyFromGross g * (g - 945120)) 50000 (by decide)
      by_cases h_in_po : g + k < 995120
      · unfold workerImssWithLss36Phaseout
        rw [hsmg_eq, hpow_eq, hend_eq]
        have hn1 : ¬ g ≤ 945120 := by omega
        have hn2 : ¬ g + k ≤ 945120 := by omega
        simp only [hn1, hg_lt, hn2, h_in_po, ↓reduceIte]
        rw [hx_eq]
        exact po_in_arith1to3 _ _ (g - 945120) _ k hw_step1 hw_24800 (by omega) hrem
      · unfold workerImssWithLss36Phaseout
        rw [hsmg_eq, hpow_eq, hend_eq]
        have hn1 : ¬ g ≤ 945120 := by omega
        have hn2 : ¬ g + k ≤ 945120 := by omega
        simp only [hn1, hg_lt, hn2, h_in_po, ↓reduceIte]
        exact po_cross_arith1to3 _ _ (g - 945120) _ k hw_step1 hw_24800
          (by omega) (by omega) hrem

private theorem realNetPayWithLss36Phaseout_add_eq {g : Nat} (hlo : 945120 ≤ g)
    (hhi : g ≤ 1149266) :
    realNetPayWithLss36Phaseout g + MxLaw.IsrTarifas.netIsrWithSubsidy g +
      workerImssWithLss36Phaseout g = g := by
  obtain ⟨_, hisr_le⟩ := netIsrWithSubsidy_step_lss36 (k := 0) hlo hhi (by decide)
  have himss_le := workerImssWithLss36Phaseout_le_30000 hhi
  dsimp only [MxLaw.IsrTarifas.Centavos] at *
  unfold realNetPayWithLss36Phaseout
  omega

private theorem realNetPayWithLss36Phaseout_step4to7 {g k : Nat} (hlo : 945120 ≤ g)
    (hhi : g + k ≤ 1149266) (hk4 : 4 ≤ k) (hk7 : k ≤ 7) :
    realNetPayWithLss36Phaseout g ≤ realNetPayWithLss36Phaseout (g + k) := by
  obtain ⟨hisr_step, _⟩ := netIsrWithSubsidy_step_lss36 hlo hhi (by omega : k ≤ 9)
  have himss_step := workerImssWithLss36Phaseout_step4to7 hlo hhi hk4 hk7
  have hsum1 := realNetPayWithLss36Phaseout_add_eq hlo (by omega)
  have hsum2 := realNetPayWithLss36Phaseout_add_eq (by omega : 945120 ≤ g + k) hhi
  dsimp only [MxLaw.IsrTarifas.Centavos] at *
  omega

private theorem realNetPayWithLss36Phaseout_step1to3_bound {g k : Nat} (hlo : 945120 ≤ g)
    (hhi : g + k ≤ 1149266) (hk1 : 1 ≤ k) (hk3 : k ≤ 3) :
    realNetPayWithLss36Phaseout g ≤ realNetPayWithLss36Phaseout (g + k) + 2 := by
  obtain ⟨hisr_step, _⟩ := netIsrWithSubsidy_step_lss36 hlo hhi (by omega : k ≤ 9)
  have himss_step := workerImssWithLss36Phaseout_step1to3 hlo hhi hk1 hk3
  have hsum1 := realNetPayWithLss36Phaseout_add_eq hlo (by omega)
  have hsum2 := realNetPayWithLss36Phaseout_add_eq (by omega : 945120 ≤ g + k) hhi
  dsimp only [MxLaw.IsrTarifas.Centavos] at *
  omega

private theorem realNetPayWithLss36Phaseout_raise4_aux :
    ∀ k g₁ : Nat, 945120 ≤ g₁ → g₁ + 4 + k ≤ 1149266 →
      realNetPayWithLss36Phaseout g₁ ≤ realNetPayWithLss36Phaseout (g₁ + 4 + k)
  | 0, g₁, hlo, hhi =>
    realNetPayWithLss36Phaseout_step4to7 (k := 4) hlo hhi (by decide) (by decide)
  | 1, g₁, hlo, hhi =>
    realNetPayWithLss36Phaseout_step4to7 (k := 5) hlo hhi (by decide) (by decide)
  | 2, g₁, hlo, hhi =>
    realNetPayWithLss36Phaseout_step4to7 (k := 6) hlo hhi (by decide) (by decide)
  | 3, g₁, hlo, hhi =>
    realNetPayWithLss36Phaseout_step4to7 (k := 7) hlo hhi (by decide) (by decide)
  | k + 4, g₁, hlo, hhi => by
    have heq : g₁ + 4 + (k + 4) = (g₁ + 4 + k) + 4 := by omega
    rw [heq]
    exact Nat.le_trans
      (realNetPayWithLss36Phaseout_raise4_aux k g₁ hlo (by omega))
      (realNetPayWithLss36Phaseout_step4to7 (k := 4) (by omega) (by omega) (by decide) (by decide))

/-- **Theorem 9 (`lss_art36_phaseout_eliminates_cliff`)**:
1. Under current law (`MxLaw.ImssNomina2026`), earning `$0.01` above SMG (`$9,451.20 → $9,451.21`)
   drops real pocket net pay by `-$235.52` (`931755 → 908203`).
2. Under the `$500.00` linear phase-out (`lss36PhaseoutWidth = 50000`, `$9,451.20 → $9,951.20`),
   exact SMG net pay is preserved (`931755`) and `$9,451.21` does NOT drop (`931755 ≤ 931756`).
3. **Zero dead zone across the entire Art. 36 band**: for every `g` in `[945120, 1149266]`,
   `931755 ≤ realNetPayWithLss36Phaseout g` (the `$271.87` dead zone shrinks to `$0.00`).
4. **Monotonicity across `[945120, 1149266]` (covering `[945120, 1020000]`)**:
   every `≥ 4`-centavo raise never reduces net pay (and any `g₁ ≤ g₂` drops at most `2` centavos
   due to independent integer divisions inside the phase-out). -/
theorem lss_art36_phaseout_eliminates_cliff :
    (MxLaw.ImssNomina2026.realNetPayMonthly 945121 <
       MxLaw.ImssNomina2026.realNetPayMonthly 945120 ∧
     MxLaw.ImssNomina2026.realNetPayMonthly 945120 = 931755 ∧
     MxLaw.ImssNomina2026.realNetPayMonthly 945121 = 908203) ∧
    (realNetPayWithLss36Phaseout 945120 = 931755 ∧
     realNetPayWithLss36Phaseout 945121 = 931756 ∧
     931755 ≤ realNetPayWithLss36Phaseout 945121) ∧
    (∀ g : Nat, 945120 ≤ g → g ≤ 1149266 → 931755 ≤ realNetPayWithLss36Phaseout g) ∧
    (∀ g₁ g₂ : Nat, 945120 ≤ g₁ → g₁ + 4 ≤ g₂ → g₂ ≤ 1149266 →
      realNetPayWithLss36Phaseout g₁ ≤ realNetPayWithLss36Phaseout g₂) ∧
    (∀ g₁ g₂ : Nat, 945120 ≤ g₁ → g₁ ≤ g₂ → g₂ ≤ 1149266 →
      realNetPayWithLss36Phaseout g₁ ≤ realNetPayWithLss36Phaseout g₂ + 2) := by
  refine ⟨by decide, by decide, ?_, ?_, ?_⟩
  · intro g hlo hhi
    by_cases hsmall : g ≤ 945123
    · have hcases : g = 945120 ∨ g = 945121 ∨ g = 945122 ∨ g = 945123 := by omega
      rcases hcases with rfl | rfl | rfl | rfl <;> decide
    · have h4 := realNetPayWithLss36Phaseout_raise4_aux (g - 945124) 945120 (by decide) (by omega)
      have heq : 945120 + 4 + (g - 945124) = g := by omega
      rw [heq] at h4
      have h0 : realNetPayWithLss36Phaseout 945120 = 931755 := by decide
      rw [h0] at h4
      exact h4
  · intro g₁ g₂ hlo hle4 hhi
    have h4 := realNetPayWithLss36Phaseout_raise4_aux (g₂ - (g₁ + 4)) g₁ hlo (by omega)
    have heq : g₁ + 4 + (g₂ - (g₁ + 4)) = g₂ := by omega
    rw [heq] at h4
    exact h4
  · intro g₁ g₂ hlo hle hhi
    by_cases hle4 : g₁ + 4 ≤ g₂
    · have h4 := realNetPayWithLss36Phaseout_raise4_aux (g₂ - (g₁ + 4)) g₁ hlo (by omega)
      have heq : g₁ + 4 + (g₂ - (g₁ + 4)) = g₂ := by omega
      rw [heq] at h4
      omega
    · by_cases heq : g₁ = g₂
      · subst heq; omega
      · have hk1 : 1 ≤ g₂ - g₁ := by omega
        have hk3 : g₂ - g₁ ≤ 3 := by omega
        have hstep := realNetPayWithLss36Phaseout_step1to3_bound (k := g₂ - g₁) hlo (by omega) hk1 hk3
        have hsum : g₁ + (g₂ - g₁) = g₂ := by omega
        rw [hsum] at hstep
        exact hstep

/-! ## 10. Aguinaldo & ZLFN Prima de Antigüedad UMA Patches -/

def smgZlfn2026 : Nat := MxLaw.Params.smgZlfn2026
def aguinaldoExempt30Uma : Nat := 30 * MxLaw.ImssNomina2026.umaDaily2026
def aguinaldoExempt30Smg : Nat := 30 * MxLaw.ImssNomina2026.smgDaily2026
def aguinaldoExempt80Uma : Nat := 80 * MxLaw.ImssNomina2026.umaDaily2026
def primaAntiguedadExempt90Uma : Nat := 90 * MxLaw.ImssNomina2026.umaDaily2026
def primaAntiguedadExempt100Uma : Nat := 100 * MxLaw.ImssNomina2026.umaDaily2026

/-- **Theorem 10 (`aguinaldo_and_zlfn_uma_patches_verified`)**:
1. Under current 30-UMA exemption (`$3,519.30`), 15-day SMG leaves `$1,206.30` taxable and
   30-day SMG leaves `$5,931.90` taxable.
2. Option A (`30 * smgGeneral2026 = $9,451.20`) zeroes out taxable aguinaldo for both 15-day
   and 30-day minimum wage; Option B (`80 * umaDaily2026 = $9,384.80`) zeroes out both
   15-day General SMG and 15-day ZLFN (`$6,613.05 ≤ $9,384.80`).
3. ZLFN capped *prima de antigüedad* (`12 * 2 * 44087 = $10,580.88/yr`) exceeds current
   `90 * 11731` (`$10,557.90/yr`) by `$22.98/yr`, whereas raising the cap to `100 * 11731`
   (`$11,731.00/yr`) eliminates the ZLFN tax crossover for all service years `y : Nat`. -/
theorem aguinaldo_and_zlfn_uma_patches_verified :
    (aguinaldoExempt30Uma = 351930 ∧
     15 * MxLaw.ImssNomina2026.smgDaily2026 - aguinaldoExempt30Uma = 120630 ∧
     30 * MxLaw.ImssNomina2026.smgDaily2026 - aguinaldoExempt30Uma = 593190) ∧
    (aguinaldoExempt30Smg = 945120 ∧
     15 * MxLaw.ImssNomina2026.smgDaily2026 - aguinaldoExempt30Smg = 0 ∧
     30 * MxLaw.ImssNomina2026.smgDaily2026 - aguinaldoExempt30Smg = 0) ∧
    (aguinaldoExempt80Uma = 938480 ∧
     15 * MxLaw.ImssNomina2026.smgDaily2026 - aguinaldoExempt80Uma = 0 ∧
     15 * smgZlfn2026 = 661305 ∧
     15 * smgZlfn2026 ≤ aguinaldoExempt80Uma ∧
     15 * smgZlfn2026 - aguinaldoExempt80Uma = 0) ∧
    (12 * 2 * smgZlfn2026 = 1058088 ∧
     primaAntiguedadExempt90Uma = 1055790 ∧
     12 * 2 * smgZlfn2026 - primaAntiguedadExempt90Uma = 2298 ∧
     primaAntiguedadExempt100Uma = 1173100 ∧
     ∀ y : Nat, 12 * 2 * smgZlfn2026 * y ≤ primaAntiguedadExempt100Uma * y) := by
  refine ⟨by decide, by decide, by decide, by decide, by decide, by decide, by decide, ?_⟩
  intro y
  have hle : 12 * 2 * smgZlfn2026 ≤ primaAntiguedadExempt100Uma := by decide
  exact Nat.mul_le_mul_right y hle

/-! ## 11. LISR Art. 151 & ISSSTE Cap Alignment -/

def umaAnnual2026 : Nat := MxLaw.Params.umaAnnual2026
def lisr151CurrentCap : Nat := 5 * umaAnnual2026
def lisr151Literal5SmgCap : Nat := 5 * 365 * MxLaw.ImssNomina2026.smgDaily2026
def lisr151Patched13UmaCap : Nat := 13 * umaAnnual2026

def isssteCurrent10UmaCap : Nat :=
  10 * MxLaw.ImssNomina2026.monthDays * MxLaw.ImssNomina2026.umaDaily2026
def isssteLiteral10SmgCap : Nat :=
  10 * MxLaw.ImssNomina2026.monthDays * MxLaw.ImssNomina2026.smgDaily2026
def issstePatched25UmaCap : Nat :=
  25 * MxLaw.ImssNomina2026.monthDays * MxLaw.ImssNomina2026.umaDaily2026

/-- **Theorem 11 (`lisr151_and_issste_cap_restoration_verified`)**:
1. LISR Art. 151 current 5-UMA ceiling (`$213,973.20/yr`) lags literal 5-SMG (`$574,948.00/yr`)
   by `$360,974.80/yr`; raising it to `13` annual UMAs (`$556,330.32/yr`) restores `> 96%`.
2. ISSSTE current 10-UMA monthly pension cap (`$35,193.00/mo`) lags literal 10-SMG
   (`$94,512.00/mo`) by `$59,319.00/mo`; harmonizing with IMSS's `25`-UMA ceiling
   (`$87,982.50/mo`) adds `+$52,789.50/mo` (`2.5×`) and recovers `> 93%`. -/
theorem lisr151_and_issste_cap_restoration_verified :
    (lisr151CurrentCap = 21397320 ∧
     lisr151Literal5SmgCap = 57494800 ∧
     lisr151Literal5SmgCap - lisr151CurrentCap = 36097480 ∧
     lisr151Patched13UmaCap = 55633032 ∧
     lisr151Patched13UmaCap * 100 > lisr151Literal5SmgCap * 96) ∧
    (isssteCurrent10UmaCap = 3519300 ∧
     isssteLiteral10SmgCap = 9451200 ∧
     isssteLiteral10SmgCap - isssteCurrent10UmaCap = 5931900 ∧
     issstePatched25UmaCap = 8798250 ∧
     issstePatched25UmaCap - isssteCurrent10UmaCap = 5278950 ∧
     2 * issstePatched25UmaCap = 5 * isssteCurrent10UmaCap ∧
     issstePatched25UmaCap * 100 > isssteLiteral10SmgCap * 93) := by
  decide

/-! ## 12. 3-Cliff Payroll Patch: Why 2-Cliff Patches Fail & Universal Zero-Loser / EMTR ≤ 40% Proof -/

/-- Partial 2-cliff patch (smooths LSS Art. 36 + Subsidio while leaving LISR Art. 96 para. 1
    unpatched at exact SMG). -/
def realNetPayPartialTwoCliffPatch (g : Nat) : Nat :=
  g - MxLaw.ImssNomina2026.netIsrWithArt96Shield g - workerImssWithLss36Phaseout g

/-- **Theorem 12 (`partial_two_cliff_patch_still_fails_at_smg`)**:
    Smoothing LSS Art. 36 and Subsidio al Empleo WITHOUT also smoothing LISR Art. 96 para. 1
    still leaves a `-$133.64` net-pay cliff at `$9,451.20 → $9,451.21` in Zona General
    (and a `-$1,112.16` cliff at `$13,226.10 → $13,226.11` in ZLFN). -/
theorem partial_two_cliff_patch_still_fails_at_smg :
    (realNetPayPartialTwoCliffPatch 945120 = 945120 ∧
     realNetPayPartialTwoCliffPatch 945121 = 931756 ∧
     realNetPayPartialTwoCliffPatch 945120 - realNetPayPartialTwoCliffPatch 945121 = 13364) ∧
    (1322610 - (1322611 - MxLaw.ImssNomina2026.netIsrWithArt96ShieldZlfn 1322611) = 111216) := by
  decide

def ramp2k : Nat := 200000
def ramp3k : Nat := 300000
def smgRamp2kEnd : Nat := MxLaw.ImssNomina2026.smgMonthly30 + ramp2k
def subsidyRamp3kEnd : Nat := MxLaw.IsrTarifas.subsidyLimit2026 + ramp3k

def subsidyRamp3k (g : Nat) : Nat :=
  if g ≤ MxLaw.IsrTarifas.subsidyLimit2026 then MxLaw.IsrTarifas.flatSubsidy2026
  else if g < subsidyRamp3kEnd then
    (MxLaw.IsrTarifas.flatSubsidy2026 * (subsidyRamp3kEnd - g)) / ramp3k
  else 0

def art96ShieldRamp2k (g : Nat) : Nat :=
  if g ≤ MxLaw.ImssNomina2026.smgMonthly30 then 13365
  else if g < smgRamp2kEnd then
    (13365 * (smgRamp2kEnd - g)) / ramp2k
  else 0

def workerImssRamp2k (g : Nat) : Nat :=
  if g ≤ MxLaw.ImssNomina2026.smgMonthly30 then 0
  else if g < smgRamp2kEnd then
    (MxLaw.ImssNomina2026.workerImssMonthlyFromGross g * (g - MxLaw.ImssNomina2026.smgMonthly30)) / ramp2k
  else MxLaw.ImssNomina2026.workerImssMonthlyFromGross g

def netIsrThreeCliffPatch (g : Nat) : Nat :=
  (MxLaw.IsrTarifas.grossIsrCentavos g - subsidyRamp3k g) - art96ShieldRamp2k g

def realNetPayThreeCliffPatch (g : Nat) : Nat :=
  g - netIsrThreeCliffPatch g - workerImssRamp2k g

private theorem grossIsr_corridor {g : Nat} (hlo : 945120 ≤ g) (hhi : g ≤ 1450000) :
    MxLaw.IsrTarifas.grossIsrCentavos g =
      if g ≤ 1259802 then (10000 * 42095 + (g - 716852) * 1088) / 10000
      else (10000 * 101168 + (g - 1259803) * 1600) / 10000 := by
  by_cases hb : g ≤ 1259802
  · simp only [hb, ↓reduceIte]
    unfold MxLaw.IsrTarifas.grossIsrCentavos MxLaw.IsrTarifas.grossIsrScaled
    rw [findBracket_b2 (by omega) hb]; rfl
  · simp only [hb, ↓reduceIte]
    unfold MxLaw.IsrTarifas.grossIsrCentavos MxLaw.IsrTarifas.grossIsrScaled
    rw [findBracket_b3 (by omega) (by omega)]; rfl

private theorem grossIsr_step100_corridor {g : Nat} (hlo : 945120 ≤ g) (hhi : g + 100 ≤ 1450000) :
    (g + 100 ≤ 1149266 → MxLaw.IsrTarifas.grossIsrCentavos (g + 100) ≤ MxLaw.IsrTarifas.grossIsrCentavos g + 12) ∧
    MxLaw.IsrTarifas.grossIsrCentavos (g + 100) ≤ MxLaw.IsrTarifas.grossIsrCentavos g + 17 ∧
    66930 ≤ MxLaw.IsrTarifas.grossIsrCentavos g ∧
    MxLaw.IsrTarifas.grossIsrCentavos g ≤ 140000 := by
  have hg := grossIsr_corridor hlo (by omega)
  have hg1 := grossIsr_corridor (by omega) hhi
  dsimp only [MxLaw.IsrTarifas.Centavos] at *
  refine ⟨?_, ?_, ?_, ?_⟩
  · intro hsub
    have hb1 : g ≤ 1259802 := by omega
    have hb2 : g + 100 ≤ 1259802 := by omega
    simp only [hb1, hb2, ↓reduceIte] at hg hg1
    rw [hg, hg1]; omega
  · by_cases hb1 : g ≤ 1259802 <;> by_cases hb2 : g + 100 ≤ 1259802
    · simp only [hb1, hb2, ↓reduceIte] at hg hg1
      rw [hg, hg1]; omega
    · simp only [hb1, hb2, ↓reduceIte] at hg hg1
      rw [hg, hg1]; omega
    · omega
    · simp only [hb1, hb2, ↓reduceIte] at hg hg1
      rw [hg, hg1]; omega
  · by_cases hb1 : g ≤ 1259802
    · simp only [hb1, ↓reduceIte] at hg; rw [hg]; omega
    · simp only [hb1, ↓reduceIte] at hg; rw [hg]; omega
  · by_cases hb1 : g ≤ 1259802
    · simp only [hb1, ↓reduceIte] at hg; rw [hg]; omega
    · simp only [hb1, ↓reduceIte] at hg; rw [hg]; omega

private theorem subsidyRamp3k_bounds {g : Nat} :
    subsidyRamp3k g ≤ 53565 ∧
    (g + 100 ≤ 1149266 → subsidyRamp3k g = 53565 ∧ subsidyRamp3k (g + 100) = 53565) ∧
    subsidyRamp3k g ≤ subsidyRamp3k (g + 100) + 19 := by
  unfold subsidyRamp3k
  dsimp only [MxLaw.IsrTarifas.subsidyLimit2026, MxLaw.IsrTarifas.flatSubsidy2026,
    subsidyRamp3kEnd, ramp3k]
  refine ⟨?_, ?_, ?_⟩
  · by_cases h1 : g ≤ 1149266
    · simp only [h1, ↓reduceIte]; omega
    · by_cases h2 : g < 1149266 + 300000
      · simp only [h1, h2, ↓reduceIte]; omega
      · simp only [h1, h2, ↓reduceIte]; omega
  · intro hsub
    have h1 : g ≤ 1149266 := by omega
    simp [h1, hsub]
  · by_cases h1 : g ≤ 1149266 <;> by_cases h2 : g < 1149266 + 300000 <;>
      by_cases h3 : g + 100 ≤ 1149266 <;> by_cases h4 : g + 100 < 1149266 + 300000 <;>
      simp only [h1, h2, h3, h4, ↓reduceIte] <;> omega

private theorem art96ShieldRamp2k_bounds {g : Nat} :
    art96ShieldRamp2k g ≤ 13365 ∧
    (1145120 ≤ g → art96ShieldRamp2k g = 0 ∧ art96ShieldRamp2k (g + 100) = 0) ∧
    art96ShieldRamp2k g ≤ art96ShieldRamp2k (g + 100) + 8 := by
  unfold art96ShieldRamp2k
  dsimp only [MxLaw.ImssNomina2026.smgMonthly30, MxLaw.ImssNomina2026.monthDays,
    MxLaw.ImssNomina2026.smgDaily2026, MxLaw.Params.smgGeneral2026, smgRamp2kEnd, ramp2k]
  refine ⟨?_, ?_, ?_⟩
  · by_cases h1 : g ≤ 945120
    · simp only [h1, ↓reduceIte]; omega
    · by_cases h2 : g < 945120 + 200000
      · simp only [h1, h2, ↓reduceIte]; omega
      · simp only [h1, h2, ↓reduceIte]; omega
  · intro hge
    have hn1 : ¬ g ≤ 945120 := by omega
    have hn2 : ¬ g < 945120 + 200000 := by omega
    have hn3 : ¬ g + 100 ≤ 945120 := by omega
    have hn4 : ¬ g + 100 < 945120 + 200000 := by omega
    simp [hn1, hn2, hn3, hn4]
  · by_cases h1 : g ≤ 945120 <;> by_cases h2 : g < 945120 + 200000 <;>
      by_cases h3 : g + 100 ≤ 945120 <;> by_cases h4 : g + 100 < 945120 + 200000 <;>
      simp only [h1, h2, h3, h4, ↓reduceIte] <;> omega

private theorem workerImss_corridor_eq {x : Nat} (hx1 : 945121 ≤ x) (hx2 : x ≤ 1450000) :
    MxLaw.ImssNomina2026.workerImssMonthlyFromGross x =
      (x * 10493 / 10000) * 2375 / 100000 +
      ((x * 10493 / 10000) - 1055790) * 400 / 100000 := by
  unfold MxLaw.ImssNomina2026.workerImssMonthlyFromGross MxLaw.ImssNomina2026.sbcMonthly
  dsimp only [MxLaw.ImssNomina2026.smgMonthly30, MxLaw.ImssNomina2026.monthDays,
    MxLaw.ImssNomina2026.smgDaily2026, MxLaw.Params.smgGeneral2026,
    MxLaw.ImssNomina2026.minIntegrationFactorBps, MxLaw.ImssNomina2026.cap25UmaDaily2026,
    MxLaw.ImssNomina2026.umaDaily2026, MxLaw.Params.umaDaily2026,
    MxLaw.ImssNomina2026.baseWorkerRate, MxLaw.ImssNomina2026.emWorkerRate,
    MxLaw.ImssNomina2026.gmPensionWorkerRate, MxLaw.ImssNomina2026.ivWorkerRate,
    MxLaw.ImssNomina2026.cesantiaVejezWorkerRate, MxLaw.ImssNomina2026.threeUmaMonthly30,
    MxLaw.ImssNomina2026.threeUmaDaily2026, MxLaw.ImssNomina2026.excess3UmaWorkerRate]
  have hnot : ¬ x ≤ 30 * 31504 := by omega
  have hmin : min (x * 10493 / 10000) (30 * (25 * 11731)) = x * 10493 / 10000 :=
    Nat.min_eq_left (by omega)
  simp only [hnot, ↓reduceIte, hmin]

private theorem workerImss_corridor_step100 {g : Nat} (hlo : 945121 ≤ g) (hhi : g + 100 ≤ 1450000) :
    MxLaw.ImssNomina2026.workerImssMonthlyFromGross (g + 100) ≤
      MxLaw.ImssNomina2026.workerImssMonthlyFromGross g + 4 ∧
    MxLaw.ImssNomina2026.workerImssMonthlyFromGross g ≤ 40000 ∧
    (g ≤ 1145120 → MxLaw.ImssNomina2026.workerImssMonthlyFromGross g ≤ 30000) := by
  dsimp only [MxLaw.ImssNomina2026.Centavos, MxLaw.IsrTarifas.Centavos]
  rw [workerImss_corridor_eq hlo (by omega), workerImss_corridor_eq (by omega) hhi]
  refine ⟨by omega, by omega, fun hle => by omega⟩

private theorem ramp2k_mul_step_arith {w w' x : Nat}
    (hw_step : w' ≤ w + 4) (hw_cap : w ≤ 30000) (hx : x ≤ 200000) :
    (w' * (x + 100)) / 200000 ≤ (w * x) / 200000 + 20 := by
  have h1 : w' * (x + 100) ≤ (w + 4) * (x + 100) := Nat.mul_le_mul_right _ hw_step
  have h2 : (w + 4) * (x + 100) = w * x + 100 * w + 4 * x + 400 := by
    rw [Nat.add_mul, Nat.mul_add, Nat.mul_add]
    omega
  have h3 : 100 * w + 4 * x + 400 ≤ 100 * 30000 + 4 * 200000 + 400 := by omega
  have h4 : w' * (x + 100) ≤ w * x + 3800400 := by omega
  omega

private theorem ramp2k_cross_arith {w w' x : Nat}
    (hw_step : w' ≤ w + 4) (hw_cap : w ≤ 30000) (hx_lo : 199900 ≤ x) (hx_hi : x < 200000) :
    w' ≤ (w * x) / 200000 + 20 := by
  have h200k : 200000 * w = w * x + w * (200000 - x) := by
    rw [Nat.mul_comm 200000 w, ← Nat.mul_add]
    have : x + (200000 - x) = 200000 := by omega
    rw [this]
  have hrem : w * (200000 - x) ≤ 30000 * 100 := Nat.mul_le_mul hw_cap (by omega)
  omega

private theorem workerImssRamp2k_step100 {g : Nat} (hlo : 945120 ≤ g) (hhi : g + 100 ≤ 1450000) :
    (g + 100 ≤ 1149266 → workerImssRamp2k (g + 100) ≤ workerImssRamp2k g + 20) ∧
    (1145120 ≤ g → workerImssRamp2k (g + 100) ≤ workerImssRamp2k g + 4) ∧
    workerImssRamp2k g ≤ 40000 := by
  have hle_raw (x : Nat) (hx : x ≤ 1450000) : workerImssRamp2k x ≤ 40000 := by
    unfold workerImssRamp2k
    dsimp only [MxLaw.ImssNomina2026.smgMonthly30, MxLaw.ImssNomina2026.monthDays,
      MxLaw.ImssNomina2026.smgDaily2026, MxLaw.Params.smgGeneral2026, smgRamp2kEnd, ramp2k]
    by_cases h1 : x ≤ 945120
    · simp only [h1, ↓reduceIte]; omega
    · have hraw_le : MxLaw.ImssNomina2026.workerImssMonthlyFromGross x ≤ 40000 := by
        dsimp only [MxLaw.ImssNomina2026.Centavos, MxLaw.IsrTarifas.Centavos]
        rw [workerImss_corridor_eq (by omega) hx]
        omega
      by_cases h2 : x < 945120 + 200000
      · simp only [h1, h2, ↓reduceIte]
        have hmul : MxLaw.ImssNomina2026.workerImssMonthlyFromGross x * (x - 945120) ≤ 200000 * 40000 := by
          have := Nat.mul_le_mul hraw_le (by omega : x - 945120 ≤ 200000)
          omega
        exact Nat.div_le_of_le_mul hmul
      · simp only [h1, h2, ↓reduceIte]; exact hraw_le
  refine ⟨?_, ?_, hle_raw g (by omega)⟩
  · intro _
    by_cases hg0 : g = 945120
    · subst hg0; decide
    · have hg1 : 945121 ≤ g := by omega
      obtain ⟨hw_step, _, hw_30k⟩ := workerImss_corridor_step100 hg1 hhi
      unfold workerImssRamp2k
      dsimp only [MxLaw.ImssNomina2026.smgMonthly30, MxLaw.ImssNomina2026.monthDays,
        MxLaw.ImssNomina2026.smgDaily2026, MxLaw.Params.smgGeneral2026, smgRamp2kEnd, ramp2k,
        MxLaw.ImssNomina2026.Centavos, MxLaw.IsrTarifas.Centavos] at *
      have hn1 : ¬ g ≤ 945120 := by omega
      have hn2 : ¬ g + 100 ≤ 945120 := by omega
      by_cases ha : g < 945120 + 200000
      · have h30 : MxLaw.ImssNomina2026.workerImssMonthlyFromGross g ≤ 30000 := hw_30k (by omega)
        by_cases hb : g + 100 < 945120 + 200000
        · simp only [hn1, ha, hn2, hb, ↓reduceIte]
          have hx_eq : g + 100 - 945120 = (g - 945120) + 100 := by omega
          rw [hx_eq]
          exact ramp2k_mul_step_arith hw_step h30 (by omega)
        · simp only [hn1, ha, hn2, hb, ↓reduceIte]
          exact ramp2k_cross_arith hw_step h30 (by omega) (by omega)
      · have hnb : ¬ g + 100 < 945120 + 200000 := by omega
        simp only [hn1, ha, hn2, hnb, ↓reduceIte]
        exact Nat.le_trans hw_step (by omega)
  · intro hge
    obtain ⟨hw_step, _, _⟩ := workerImss_corridor_step100 (by omega) hhi
    unfold workerImssRamp2k
    dsimp only [MxLaw.ImssNomina2026.smgMonthly30, MxLaw.ImssNomina2026.monthDays,
      MxLaw.ImssNomina2026.smgDaily2026, MxLaw.Params.smgGeneral2026, smgRamp2kEnd, ramp2k]
    have hn1 : ¬ g ≤ 945120 := by omega
    have hn2 : ¬ g < 945120 + 200000 := by omega
    have hn3 : ¬ g + 100 ≤ 945120 := by omega
    have hn4 : ¬ g + 100 < 945120 + 200000 := by omega
    simp only [hn1, hn2, hn3, hn4, ↓reduceIte]
    exact hw_step

/-- **Theorem 13 (`three_cliff_phaseout_zero_losers_and_emtr_bound_2026`)**:
    Phasing out all three colliding statutory edges simultaneously (`LSS Art. 36` over `$2,000`,
    `LISR Art. 96 para. 1` shield over `$2,000`, and `Subsidio` over `$3,000`):
    1. **Zero notch at SMG (`$9,451.20 → $9,451.21`)** and **Zero notch at Subsidio (`$11,492.66 → $11,492.67`)**.
    2. **Universal Zero-Loser Guarantee (`∀ g ∈ [945120, 1450000]`):** every worker receives at least
       as much net take-home pay as under current 2026 law (`realNetPayWithArt96Shield g ≤ realNetPayThreeCliffPatch g`).
    3. **Universal EMTR ≤ 40.0% (`∀ g ∈ [945120, 1449900]`):** every `$1.00` gross raise increases
       pocket take-home pay by at least `+$0.60` (`realNetPayThreeCliffPatch g + 60 ≤ realNetPayThreeCliffPatch (g + 100)`),
       collapsing peak EMTR from `53,579%` to `≤ 40.0%` universally (distribution-free). -/
theorem three_cliff_phaseout_zero_losers_and_emtr_bound_2026 :
    (realNetPayThreeCliffPatch 945120 = 945120 ∧
     realNetPayThreeCliffPatch 945121 = 945120 ∧
     realNetPayThreeCliffPatch 1149266 = 1084450 ∧
     realNetPayThreeCliffPatch 1149267 = 1084450) ∧
    (∀ g : Nat, 945120 ≤ g → g ≤ 1450000 →
      MxLaw.ImssNomina2026.realNetPayWithArt96Shield g ≤ realNetPayThreeCliffPatch g) ∧
    (∀ g : Nat, 945120 ≤ g → g + 100 ≤ 1450000 →
      realNetPayThreeCliffPatch g + 60 ≤ realNetPayThreeCliffPatch (g + 100)) := by
  refine ⟨by decide, ?_, ?_⟩
  · intro g hlo hhi
    by_cases hg0 : g = 945120
    · subst hg0; decide
    · have h_sub_ge : MxLaw.IsrTarifas.subsidy2026 g ≤ subsidyRamp3k g := by
        unfold MxLaw.IsrTarifas.subsidy2026 subsidyRamp3k
        dsimp only [MxLaw.IsrTarifas.subsidyLimit2026, MxLaw.IsrTarifas.flatSubsidy2026,
          subsidyRamp3kEnd, ramp3k]
        by_cases h1 : g ≤ 1149266
        · have hc : 1 ≤ g ∧ g ≤ 1149266 := ⟨by omega, h1⟩
          simp only [hc, ↓reduceIte]; exact Nat.le_refl _
        · have hc : ¬ (1 ≤ g ∧ g ≤ 1149266) := by omega
          simp only [hc, ↓reduceIte]; exact Nat.zero_le _
      have h_isr_le : netIsrThreeCliffPatch g ≤ MxLaw.ImssNomina2026.netIsrWithArt96Shield g := by
        unfold netIsrThreeCliffPatch MxLaw.ImssNomina2026.netIsrWithArt96Shield
          MxLaw.IsrTarifas.netIsrWithSubsidy
        have hnot : ¬ g ≤ MxLaw.ImssNomina2026.smgMonthly30 := by
          unfold MxLaw.ImssNomina2026.smgMonthly30 MxLaw.ImssNomina2026.monthDays
            MxLaw.ImssNomina2026.smgDaily2026 MxLaw.Params.smgGeneral2026
          omega
        simp only [hnot, ↓reduceIte]
        dsimp only [MxLaw.ImssNomina2026.Centavos, MxLaw.IsrTarifas.Centavos] at *
        omega
      have h_imss_le : workerImssRamp2k g ≤ MxLaw.ImssNomina2026.workerImssMonthlyFromGross g := by
        unfold workerImssRamp2k
        dsimp only [MxLaw.ImssNomina2026.smgMonthly30, MxLaw.ImssNomina2026.monthDays,
          MxLaw.ImssNomina2026.smgDaily2026, MxLaw.Params.smgGeneral2026, smgRamp2kEnd, ramp2k,
          MxLaw.ImssNomina2026.Centavos, MxLaw.IsrTarifas.Centavos] at *
        have hn1 : ¬ g ≤ 945120 := by omega
        by_cases h2 : g < 945120 + 200000
        · simp only [hn1, h2, ↓reduceIte]
          have hmul : MxLaw.ImssNomina2026.workerImssMonthlyFromGross g * (g - 945120) ≤
              200000 * MxLaw.ImssNomina2026.workerImssMonthlyFromGross g := by
            rw [Nat.mul_comm 200000]
            exact Nat.mul_le_mul_left _ (by omega)
          exact Nat.div_le_of_le_mul hmul
        · simp only [hn1, h2, ↓reduceIte]; exact Nat.le_refl _
      unfold MxLaw.ImssNomina2026.realNetPayWithArt96Shield realNetPayThreeCliffPatch
      exact (fun {a b c d e : Nat} (h1 : c ≤ b) (h2 : e ≤ d) => (by omega : a - b - d ≤ a - c - e))
        h_isr_le h_imss_le
  · intro g hlo hhi
    obtain ⟨hisr_sub, hisr_all, hisr_lo, hisr_hi⟩ := grossIsr_step100_corridor hlo hhi
    have hisr1_lo : 66930 ≤ MxLaw.IsrTarifas.grossIsrCentavos (g + 100) := by
      dsimp only [MxLaw.IsrTarifas.Centavos]
      have hg1 := grossIsr_corridor (g := g + 100) (by omega) hhi
      by_cases hb : g + 100 ≤ 1259802
      · simp only [hb, ↓reduceIte] at hg1; rw [hg1]; omega
      · simp only [hb, ↓reduceIte] at hg1; rw [hg1]; omega
    have hisr1_hi : MxLaw.IsrTarifas.grossIsrCentavos (g + 100) ≤ 140000 := by
      dsimp only [MxLaw.IsrTarifas.Centavos]
      have hg1 := grossIsr_corridor (g := g + 100) (by omega) hhi
      by_cases hb : g + 100 ≤ 1259802
      · simp only [hb, ↓reduceIte] at hg1; rw [hg1]; omega
      · simp only [hb, ↓reduceIte] at hg1; rw [hg1]; omega
    obtain ⟨hsub_le, hsub_eq, hsub_step⟩ := subsidyRamp3k_bounds (g := g)
    obtain ⟨hsub1_le, _, _⟩ := subsidyRamp3k_bounds (g := g + 100)
    obtain ⟨hsh_le, hsh_zero, hsh_step⟩ := art96ShieldRamp2k_bounds (g := g)
    obtain ⟨hsh1_le, _, _⟩ := art96ShieldRamp2k_bounds (g := g + 100)
    obtain ⟨himss_lo, himss_hi, himss_cap⟩ := workerImssRamp2k_step100 hlo hhi
    unfold realNetPayThreeCliffPatch netIsrThreeCliffPatch
    dsimp only [MxLaw.IsrTarifas.Centavos] at *
    by_cases hlow : g + 100 ≤ 1149266
    · have h1 := hisr_sub hlow
      obtain ⟨hs0, hs1⟩ := hsub_eq hlow
      have h2 := himss_lo hlow
      rw [hs0, hs1]
      omega
    · have hge : 1145120 ≤ g := by omega
      obtain ⟨hsh0, hsh1⟩ := hsh_zero hge
      have h2 := himss_hi hge
      rw [hsh0, hsh1]
      omega

/-! ## 13. ZLFN Northern Border Smooth Phase-Out (`$8,000` ramp, Zero Losers, Universal EMTR ≤ 50%) -/

def ramp8k : Nat := 800000
def zlfnRamp8kEnd : Nat := MxLaw.ImssNomina2026.smgZlfnMonthly30 + ramp8k

def art96ShieldZlfnRamp8k (g : Nat) : Nat :=
  if g ≤ MxLaw.ImssNomina2026.smgZlfnMonthly30 then 111217
  else if g < zlfnRamp8kEnd then
    (111217 * (zlfnRamp8kEnd - g)) / ramp8k
  else 0

def workerImssZlfnRamp8k (g : Nat) : Nat :=
  if g ≤ MxLaw.ImssNomina2026.smgZlfnMonthly30 then 0
  else if g < zlfnRamp8kEnd then
    (MxLaw.ImssNomina2026.workerImssZlfnMonthlyFromGross g *
      (g - MxLaw.ImssNomina2026.smgZlfnMonthly30)) / ramp8k
  else MxLaw.ImssNomina2026.workerImssZlfnMonthlyFromGross g

def netIsrZlfnPatch (g : Nat) : Nat :=
  MxLaw.IsrTarifas.grossIsrCentavos g - art96ShieldZlfnRamp8k g

def realNetPayZlfnPatch (g : Nat) : Nat :=
  g - netIsrZlfnPatch g - workerImssZlfnRamp8k g

private theorem findBracket_b4 {g : Nat} (hlo : 1464465 ≤ g) (hhi : g ≤ 1753364) :
    MxLaw.IsrTarifas.findBracket g = some (MxLaw.IsrTarifas.bracketAt ⟨4, by decide⟩) := by
  have h0 : ¬ MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨0, by decide⟩) := by
    change ¬ (1 ≤ g ∧ g ≤ 84459); omega
  have h1 : ¬ MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨1, by decide⟩) := by
    change ¬ (84460 ≤ g ∧ g ≤ 716851); omega
  have h2 : ¬ MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨2, by decide⟩) := by
    change ¬ (716852 ≤ g ∧ g ≤ 1259802); omega
  have h3 : ¬ MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨3, by decide⟩) := by
    change ¬ (1259803 ≤ g ∧ g ≤ 1464464); omega
  have h4 : MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨4, by decide⟩) := by
    change 1464465 ≤ g ∧ g ≤ 1753364; exact ⟨hlo, hhi⟩
  unfold MxLaw.IsrTarifas.findBracket MxLaw.IsrTarifas.brackets2026
  rw [finRange_11_explicit]
  simp only [List.map_cons, List.map_nil, List.find?_cons]
  rw [decide_eq_false h0, decide_eq_false h1, decide_eq_false h2, decide_eq_false h3, decide_eq_true h4]

private theorem findBracket_b5 {g : Nat} (hlo : 1753365 ≤ g) (hhi : g ≤ 3536283) :
    MxLaw.IsrTarifas.findBracket g = some (MxLaw.IsrTarifas.bracketAt ⟨5, by decide⟩) := by
  have h0 : ¬ MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨0, by decide⟩) := by
    change ¬ (1 ≤ g ∧ g ≤ 84459); omega
  have h1 : ¬ MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨1, by decide⟩) := by
    change ¬ (84460 ≤ g ∧ g ≤ 716851); omega
  have h2 : ¬ MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨2, by decide⟩) := by
    change ¬ (716852 ≤ g ∧ g ≤ 1259802); omega
  have h3 : ¬ MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨3, by decide⟩) := by
    change ¬ (1259803 ≤ g ∧ g ≤ 1464464); omega
  have h4 : ¬ MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨4, by decide⟩) := by
    change ¬ (1464465 ≤ g ∧ g ≤ 1753364); omega
  have h5 : MxLaw.IsrTarifas.inBracket g (MxLaw.IsrTarifas.bracketAt ⟨5, by decide⟩) := by
    change 1753365 ≤ g ∧ g ≤ 3536283; exact ⟨hlo, hhi⟩
  unfold MxLaw.IsrTarifas.findBracket MxLaw.IsrTarifas.brackets2026
  rw [finRange_11_explicit]
  simp only [List.map_cons, List.map_nil, List.find?_cons]
  rw [decide_eq_false h0, decide_eq_false h1, decide_eq_false h2, decide_eq_false h3,
      decide_eq_false h4, decide_eq_true h5]

private theorem grossIsr_zlfn_corridor {g : Nat} (hlo : 1322610 ≤ g) (hhi : g ≤ 2150000) :
    MxLaw.IsrTarifas.grossIsrCentavos g =
      if g ≤ 1464464 then (10000 * 101168 + (g - 1259803) * 1600) / 10000
      else if g ≤ 1753364 then (10000 * 133914 + (g - 1464465) * 1792) / 10000
      else (10000 * 185684 + (g - 1753365) * 2136) / 10000 := by
  by_cases hb3 : g ≤ 1464464
  · simp only [hb3, ↓reduceIte]
    unfold MxLaw.IsrTarifas.grossIsrCentavos MxLaw.IsrTarifas.grossIsrScaled
    rw [findBracket_b3 (by omega) hb3]; rfl
  · by_cases hb4 : g ≤ 1753364
    · simp only [hb3, hb4, ↓reduceIte]
      unfold MxLaw.IsrTarifas.grossIsrCentavos MxLaw.IsrTarifas.grossIsrScaled
      rw [findBracket_b4 (by omega) hb4]; rfl
    · simp only [hb3, hb4, ↓reduceIte]
      unfold MxLaw.IsrTarifas.grossIsrCentavos MxLaw.IsrTarifas.grossIsrScaled
      rw [findBracket_b5 (by omega) (by omega)]; rfl

private theorem grossIsr_zlfn_step100 {g : Nat} (hlo : 1322610 ≤ g) (hhi : g + 100 ≤ 2150000) :
    MxLaw.IsrTarifas.grossIsrCentavos (g + 100) ≤ MxLaw.IsrTarifas.grossIsrCentavos g + 22 ∧
    111217 ≤ MxLaw.IsrTarifas.grossIsrCentavos g ∧
    111217 ≤ MxLaw.IsrTarifas.grossIsrCentavos (g + 100) ∧
    MxLaw.IsrTarifas.grossIsrCentavos g ≤ 280000 ∧
    MxLaw.IsrTarifas.grossIsrCentavos (g + 100) ≤ 280000 := by
  have hg := grossIsr_zlfn_corridor hlo (by omega)
  have hg1 := grossIsr_zlfn_corridor (by omega) hhi
  dsimp only [MxLaw.IsrTarifas.Centavos] at *
  by_cases a3 : g ≤ 1464464 <;> by_cases a4 : g ≤ 1753364 <;>
    by_cases b3 : g + 100 ≤ 1464464 <;> by_cases b4 : g + 100 ≤ 1753364 <;>
    simp only [a3, a4, b3, b4, ↓reduceIte] at hg hg1
  all_goals try (rw [hg, hg1]; refine ⟨by omega, by omega, by omega, by omega, by omega⟩)
  all_goals omega

private theorem art96ShieldZlfnRamp8k_bounds {g : Nat} :
    art96ShieldZlfnRamp8k g ≤ 111217 ∧
    art96ShieldZlfnRamp8k g ≤ art96ShieldZlfnRamp8k (g + 100) + 15 := by
  unfold art96ShieldZlfnRamp8k
  dsimp only [MxLaw.ImssNomina2026.smgZlfnMonthly30, MxLaw.ImssNomina2026.monthDays,
    MxLaw.ImssNomina2026.smgZlfnDaily2026, MxLaw.Params.smgZlfn2026, zlfnRamp8kEnd, ramp8k]
  constructor
  · by_cases h1 : g ≤ 1322610
    · simp only [h1, ↓reduceIte]; omega
    · by_cases h2 : g < 1322610 + 800000
      · simp only [h1, h2, ↓reduceIte]; omega
      · simp only [h1, h2, ↓reduceIte]; omega
  · by_cases h1 : g ≤ 1322610 <;> by_cases h2 : g < 1322610 + 800000 <;>
      by_cases h3 : g + 100 ≤ 1322610 <;> by_cases h4 : g + 100 < 1322610 + 800000 <;>
      simp only [h1, h2, h3, h4, ↓reduceIte] <;> omega

private theorem workerImssZlfn_corridor_eq {x : Nat} (hx1 : 1322611 ≤ x) (hx2 : x ≤ 2150000) :
    MxLaw.ImssNomina2026.workerImssZlfnMonthlyFromGross x =
      (x * 10493 / 10000) * 2375 / 100000 +
      ((x * 10493 / 10000) - 1055790) * 400 / 100000 := by
  unfold MxLaw.ImssNomina2026.workerImssZlfnMonthlyFromGross MxLaw.ImssNomina2026.sbcMonthly
  dsimp only [MxLaw.ImssNomina2026.smgZlfnMonthly30, MxLaw.ImssNomina2026.monthDays,
    MxLaw.ImssNomina2026.smgZlfnDaily2026, MxLaw.Params.smgZlfn2026,
    MxLaw.ImssNomina2026.minIntegrationFactorBps, MxLaw.ImssNomina2026.cap25UmaDaily2026,
    MxLaw.ImssNomina2026.umaDaily2026, MxLaw.Params.umaDaily2026,
    MxLaw.ImssNomina2026.baseWorkerRate, MxLaw.ImssNomina2026.emWorkerRate,
    MxLaw.ImssNomina2026.gmPensionWorkerRate, MxLaw.ImssNomina2026.ivWorkerRate,
    MxLaw.ImssNomina2026.cesantiaVejezWorkerRate, MxLaw.ImssNomina2026.threeUmaMonthly30,
    MxLaw.ImssNomina2026.threeUmaDaily2026, MxLaw.ImssNomina2026.excess3UmaWorkerRate]
  have hnot : ¬ x ≤ 30 * 44087 := by omega
  have hmin : min (x * 10493 / 10000) (30 * (25 * 11731)) = x * 10493 / 10000 :=
    Nat.min_eq_left (by omega)
  simp only [hnot, ↓reduceIte, hmin]

private theorem workerImssZlfn_step100 {g : Nat} (hlo : 1322611 ≤ g) (hhi : g + 100 ≤ 2150000) :
    MxLaw.ImssNomina2026.workerImssZlfnMonthlyFromGross (g + 100) ≤
      MxLaw.ImssNomina2026.workerImssZlfnMonthlyFromGross g + 4 ∧
    MxLaw.ImssNomina2026.workerImssZlfnMonthlyFromGross g ≤ 60000 := by
  dsimp only [MxLaw.ImssNomina2026.Centavos, MxLaw.IsrTarifas.Centavos]
  rw [workerImssZlfn_corridor_eq hlo (by omega), workerImssZlfn_corridor_eq (by omega) hhi]
  exact ⟨by omega, by omega⟩

private theorem ramp8k_mul_step_arith {w w' x : Nat}
    (hw_step : w' ≤ w + 4) (hw_cap : w ≤ 60000) (hx : x ≤ 800000) :
    (w' * (x + 100)) / 800000 ≤ (w * x) / 800000 + 13 := by
  have h1 : w' * (x + 100) ≤ (w + 4) * (x + 100) := Nat.mul_le_mul_right _ hw_step
  have h2 : (w + 4) * (x + 100) = w * x + 100 * w + 4 * x + 400 := by
    rw [Nat.add_mul, Nat.mul_add, Nat.mul_add]; omega
  have h3 : 100 * w + 4 * x + 400 ≤ 100 * 60000 + 4 * 800000 + 400 := by omega
  have h4 : w' * (x + 100) ≤ w * x + 9200400 := by omega
  omega

private theorem ramp8k_cross_arith {w w' x : Nat}
    (hw_step : w' ≤ w + 4) (hw_cap : w ≤ 60000) (hx_lo : 799900 ≤ x) (hx_hi : x < 800000) :
    w' ≤ (w * x) / 800000 + 13 := by
  have h800k : 800000 * w = w * x + w * (800000 - x) := by
    rw [Nat.mul_comm 800000 w, ← Nat.mul_add]
    have : x + (800000 - x) = 800000 := by omega
    rw [this]
  have hrem : w * (800000 - x) ≤ 60000 * 100 := Nat.mul_le_mul hw_cap (by omega)
  omega

private theorem workerImssZlfnRamp8k_step100 {g : Nat} (hlo : 1322610 ≤ g) (hhi : g + 100 ≤ 2150000) :
    workerImssZlfnRamp8k (g + 100) ≤ workerImssZlfnRamp8k g + 13 ∧
    workerImssZlfnRamp8k g ≤ 60000 := by
  have hle_cap : workerImssZlfnRamp8k g ≤ 60000 := by
    unfold workerImssZlfnRamp8k
    dsimp only [MxLaw.ImssNomina2026.smgZlfnMonthly30, MxLaw.ImssNomina2026.monthDays,
      MxLaw.ImssNomina2026.smgZlfnDaily2026, MxLaw.Params.smgZlfn2026, zlfnRamp8kEnd, ramp8k]
    by_cases h1 : g ≤ 1322610
    · simp only [h1, ↓reduceIte]; omega
    · have hraw_le : MxLaw.ImssNomina2026.workerImssZlfnMonthlyFromGross g ≤ 60000 :=
        (workerImssZlfn_step100 (by omega) hhi).2
      by_cases h2 : g < 1322610 + 800000
      · simp only [h1, h2, ↓reduceIte]
        have hmul : MxLaw.ImssNomina2026.workerImssZlfnMonthlyFromGross g * (g - 1322610) ≤
            800000 * 60000 := by
          have := Nat.mul_le_mul hraw_le (by omega : g - 1322610 ≤ 800000)
          omega
        exact Nat.div_le_of_le_mul hmul
      · simp only [h1, h2, ↓reduceIte]; exact hraw_le
  refine ⟨?_, hle_cap⟩
  by_cases hg0 : g = 1322610
  · subst hg0; decide
  · obtain ⟨hw_step, hw_60k⟩ := workerImssZlfn_step100 (by omega) hhi
    unfold workerImssZlfnRamp8k
    dsimp only [MxLaw.ImssNomina2026.smgZlfnMonthly30, MxLaw.ImssNomina2026.monthDays,
      MxLaw.ImssNomina2026.smgZlfnDaily2026, MxLaw.Params.smgZlfn2026, zlfnRamp8kEnd, ramp8k,
      MxLaw.ImssNomina2026.Centavos, MxLaw.IsrTarifas.Centavos] at *
    have hn1 : ¬ g ≤ 1322610 := by omega
    have hn2 : ¬ g + 100 ≤ 1322610 := by omega
    by_cases ha : g < 1322610 + 800000
    · by_cases hb : g + 100 < 1322610 + 800000
      · simp only [hn1, ha, hn2, hb, ↓reduceIte]
        have hx_eq : g + 100 - 1322610 = (g - 1322610) + 100 := by omega
        rw [hx_eq]
        exact ramp8k_mul_step_arith hw_step hw_60k (by omega)
      · simp only [hn1, ha, hn2, hb, ↓reduceIte]
        exact ramp8k_cross_arith hw_step hw_60k (by omega) (by omega)
    · have hnb : ¬ g + 100 < 1322610 + 800000 := by omega
      simp only [hn1, ha, hn2, hnb, ↓reduceIte]
      exact Nat.le_trans hw_step (by omega)

/-- **Theorem 14 (`zlfn_phaseout_zero_losers_and_emtr_bound_2026`)**:
    Because the ZLFN border SMG cliff (`-$1,455.04`) is ~4x larger than Zona General's (`-$369.17`),
    smoothing both `LSS Art. 36` and `LISR Art. 96 para. 1` linearly over an `$8,000.00` ramp
    (`$13,226.10 → $21,226.10`):
    1. **Zero notch at ZLFN SMG (`$13,226.10 → $13,226.11`)**: `1322610 → 1322610`.
    2. **Universal Zero-Loser Guarantee (`∀ g ∈ [1322610, 2150000]`):** every border worker takes
       home at least as much as under current 2026 law (`realNetPayWithArt96ShieldZlfn g ≤ realNetPayZlfnPatch g`).
    3. **Universal EMTR ≤ 50.0% (`∀ g ∈ [1322610, 2149900]`):** every `$1.00` gross raise increases
       pocket pay by at least `+$0.50` (`realNetPayZlfnPatch g + 50 ≤ realNetPayZlfnPatch (g + 100)`),
       collapsing peak ZLFN EMTR from `145,505%` to `≤ 50.0%` universally (distribution-free). -/
theorem zlfn_phaseout_zero_losers_and_emtr_bound_2026 :
    (realNetPayZlfnPatch 1322610 = 1322610 ∧
     realNetPayZlfnPatch 1322611 = 1322610) ∧
    (∀ g : Nat, 1322610 ≤ g → g ≤ 2150000 →
      MxLaw.ImssNomina2026.realNetPayWithArt96ShieldZlfn g ≤ realNetPayZlfnPatch g) ∧
    (∀ g : Nat, 1322610 ≤ g → g + 100 ≤ 2150000 →
      realNetPayZlfnPatch g + 50 ≤ realNetPayZlfnPatch (g + 100)) := by
  refine ⟨by decide, ?_, ?_⟩
  · intro g hlo hhi
    by_cases hg0 : g = 1322610
    · subst hg0; decide
    · have h_isr_le : netIsrZlfnPatch g ≤ MxLaw.ImssNomina2026.netIsrWithArt96ShieldZlfn g := by
        unfold netIsrZlfnPatch MxLaw.ImssNomina2026.netIsrWithArt96ShieldZlfn
          MxLaw.IsrTarifas.netIsrWithSubsidy MxLaw.IsrTarifas.subsidy2026
          MxLaw.IsrTarifas.subsidyLimit2026 MxLaw.IsrTarifas.flatSubsidy2026
        have hnot : ¬ g ≤ MxLaw.ImssNomina2026.smgZlfnMonthly30 := by
          unfold MxLaw.ImssNomina2026.smgZlfnMonthly30 MxLaw.ImssNomina2026.monthDays
            MxLaw.ImssNomina2026.smgZlfnDaily2026 MxLaw.Params.smgZlfn2026
          omega
        have hnosub : ¬ (1 ≤ g ∧ g ≤ 1149266) := by omega
        simp only [hnot, hnosub, ↓reduceIte]
        dsimp only [MxLaw.ImssNomina2026.Centavos, MxLaw.IsrTarifas.Centavos] at *
        omega
      have h_imss_le : workerImssZlfnRamp8k g ≤ MxLaw.ImssNomina2026.workerImssZlfnMonthlyFromGross g := by
        unfold workerImssZlfnRamp8k
        dsimp only [MxLaw.ImssNomina2026.smgZlfnMonthly30, MxLaw.ImssNomina2026.monthDays,
          MxLaw.ImssNomina2026.smgZlfnDaily2026, MxLaw.Params.smgZlfn2026, zlfnRamp8kEnd, ramp8k,
          MxLaw.ImssNomina2026.Centavos, MxLaw.IsrTarifas.Centavos] at *
        have hn1 : ¬ g ≤ 1322610 := by omega
        by_cases h2 : g < 1322610 + 800000
        · simp only [hn1, h2, ↓reduceIte]
          have hmul : MxLaw.ImssNomina2026.workerImssZlfnMonthlyFromGross g * (g - 1322610) ≤
              800000 * MxLaw.ImssNomina2026.workerImssZlfnMonthlyFromGross g := by
            rw [Nat.mul_comm 800000]
            exact Nat.mul_le_mul_left _ (by omega)
          exact Nat.div_le_of_le_mul hmul
        · simp only [hn1, h2, ↓reduceIte]; exact Nat.le_refl _
      unfold MxLaw.ImssNomina2026.realNetPayWithArt96ShieldZlfn realNetPayZlfnPatch
      exact (fun {a b c d e : Nat} (h1 : c ≤ b) (h2 : e ≤ d) => (by omega : a - b - d ≤ a - c - e))
        h_isr_le h_imss_le
  · intro g hlo hhi
    obtain ⟨hisr_step, hisr_lo, hisr1_lo, hisr_hi, hisr1_hi⟩ := grossIsr_zlfn_step100 hlo hhi
    obtain ⟨hsh_le, hsh_step⟩ := art96ShieldZlfnRamp8k_bounds (g := g)
    obtain ⟨hsh1_le, _⟩ := art96ShieldZlfnRamp8k_bounds (g := g + 100)
    obtain ⟨himss_step, himss_cap⟩ := workerImssZlfnRamp8k_step100 hlo hhi
    unfold realNetPayZlfnPatch netIsrZlfnPatch
    dsimp only [MxLaw.IsrTarifas.Centavos] at *
    omega

/-! ## 14. Additional Curve Definitions for Direct Lean Export -/

/-- Symmetric revenue-neutral Subsidio taper (`$9,500.00 → $12,950.00`, `$3,450.00` ramp). -/
def subsidySymmetricNeutralTaper (g : Nat) : Nat :=
  if g ≤ 950000 then MxLaw.IsrTarifas.flatSubsidy2026
  else if g < 950000 + 345000 then
    (MxLaw.IsrTarifas.flatSubsidy2026 * (950000 + 345000 - g)) / 345000
  else 0

def netIsrRevNeutralSymmetricTaper (g : Nat) : Nat :=
  (MxLaw.IsrTarifas.grossIsrCentavos g - subsidySymmetricNeutralTaper g) - art96ShieldRamp2k g

/-- Revenue-neutral symmetric taper (`rev_neutral_symmetric_taper`): `$2,000` SMG ramp +
    `$9,500 → $12,950` Subsidio taper. -/
def realNetPayRevNeutralSymmetricTaper (g : Nat) : Nat :=
  g - netIsrRevNeutralSymmetricTaper g - workerImssRamp2k g

/-- Partial ZLFN patch: smooths LSS Art. 36 over `$8,000` while leaving LISR Art. 96 para. 1
    unpatched at exact ZLFN SMG (`-$1,112.16` drop still fires at `$13,226.11`). -/
def realNetPayPartialTwoCliffPatchZlfn (g : Nat) : Nat :=
  g - MxLaw.ImssNomina2026.netIsrWithArt96ShieldZlfn g - workerImssZlfnRamp8k g

/-! ## 15. Self-Indexing 2-Step Reform (Executive Decree + 1-Sentence LSS Art. 36, Any Future SMG) -/

/-- Self-indexing Executive Decree Subsidio: anchors base credit to `ISR(S)` for any geographic
    minimum wage `S` and tapers linearly to `0` across width `ramp`. -/
def selfIndexingSubsidy (S ramp g : Nat) : Nat :=
  if g ≤ S then MxLaw.IsrTarifas.grossIsrCentavos S
  else if g < S + ramp then
    (MxLaw.IsrTarifas.grossIsrCentavos S * (S + ramp - g)) / ramp
  else 0

/-- Net monthly ISR under the self-indexing Executive Decree (`CFF Art. 39 fr. III`). -/
def selfIndexingNetIsr (S ramp g : Nat) : Nat :=
  MxLaw.IsrTarifas.grossIsrCentavos g - selfIndexingSubsidy S ramp g

/-- Self-indexing 1-sentence `LSS Art. 36` worker IMSS ramp: `0%` at `1.00 * S`, scaling
    linearly to `100%` at `1.20 * S` (`width = S / 5`). -/
def selfIndexingWorkerImss (S : Nat) (imssFull : Nat → Nat) (g : Nat) : Nat :=
  if g ≤ S then 0
  else if g < S + S / 5 then
    (imssFull g * (g - S)) / (S / 5)
  else imssFull g

/-- **Theorem 15 (`self_indexing_decree_and_art36_for_any_smg`)**:
    Universal future-proof verification of the 2-step self-indexing reform for **any** future
    minimum wage `S` (2026, 2027, 2030+, Zona General or ZLFN):
    1. **Executive Decree neutralizes `LISR Art. 96 para. 1` for every `S`:** setting
       `Subsidio_base(S) = ISR(S)` makes `selfIndexingNetIsr S ramp S = 0` universally,
       eliminating the `Art. 96` withholding cliff and the December `Art. 97` gap without
       amending `LISR`.
    2. **Executive Decree zero-cliff step at `S → S + 1`:** for any `ramp ≥ ISR(S) > 0`,
       stepping `$0.01` above `S` reduces the subsidy by at most `$0.01`, so net ISR rises by at
       most normal marginal ISR plus `$0.01`.
    3. **1-sentence `LSS Art. 36` ramp (`1.00 S → 1.20 S`) zero-cliff step for every `S`:**
       `1.00 S` stays `100%` exempt (`= 0`) and for any `imssFull (S + 1) ≤ S / 5`, worker IMSS
       at `S + $0.01` is at most `$0.01`.
    4. **Concrete 2026 verification (Zona General & ZLFN):** exact `$0` ISR and `$0` IMSS at
       `1.00 SMG`, and zero net-pay drop at `1.00 SMG + $0.01` in both zones (`$669.30` and
       `$1,112.17` base Subsidio). -/
theorem self_indexing_decree_and_art36_for_any_smg :
    (∀ S ramp : Nat, selfIndexingNetIsr S ramp S = 0) ∧
    (∀ S ramp : Nat, 1 ≤ ramp → MxLaw.IsrTarifas.grossIsrCentavos S ≤ ramp →
      selfIndexingSubsidy S ramp S ≤ selfIndexingSubsidy S ramp (S + 1) + 1) ∧
    (∀ (S : Nat) (imssFull : Nat → Nat), 10 ≤ S → imssFull (S + 1) ≤ S / 5 →
      selfIndexingWorkerImss S imssFull S = 0 ∧
      selfIndexingWorkerImss S imssFull (S + 1) ≤ 1) ∧
    (MxLaw.IsrTarifas.grossIsrCentavos 945120 = 66930 ∧
     MxLaw.IsrTarifas.grossIsrCentavos 1322610 = 111217 ∧
     selfIndexingNetIsr 945120 300000 945120 = 0 ∧
     selfIndexingNetIsr 945120 300000 945121 ≤ 1 ∧
     selfIndexingWorkerImss 945120 MxLaw.ImssNomina2026.workerImssMonthlyFromGross 945120 = 0 ∧
     selfIndexingWorkerImss 945120 MxLaw.ImssNomina2026.workerImssMonthlyFromGross 945121 = 0 ∧
     selfIndexingNetIsr 1322610 800000 1322610 = 0 ∧
     selfIndexingNetIsr 1322610 800000 1322611 ≤ 1 ∧
     selfIndexingWorkerImss 1322610 MxLaw.ImssNomina2026.workerImssZlfnMonthlyFromGross 1322610 = 0 ∧
     selfIndexingWorkerImss 1322610 MxLaw.ImssNomina2026.workerImssZlfnMonthlyFromGross 1322611 = 0) := by
  refine ⟨?_, ?_, ?_, by decide⟩
  · intro S ramp
    unfold selfIndexingNetIsr selfIndexingSubsidy
    simp
  · intro S ramp hramp hle
    unfold selfIndexingSubsidy
    have h1 : S ≤ S := Nat.le_refl S
    have hn : ¬ S + 1 ≤ S := by omega
    by_cases hlt : S + 1 < S + ramp
    · simp only [h1, hn, hlt, ↓reduceIte]
      have hsub : S + ramp - (S + 1) = ramp - 1 := by omega
      rw [hsub]
      dsimp only [MxLaw.IsrTarifas.Centavos] at *
      have hcore : ∀ t r : Nat, 1 ≤ r → t ≤ r → t ≤ t * (r - 1) / r + 1 := by
        intro t r hr htr
        by_cases ht0 : t = 0
        · subst ht0; simp
        · have hmul : t * (r - 1) + t = t * r := by
            have : (r - 1) + 1 = r := by omega
            calc t * (r - 1) + t = t * (r - 1) + t * 1 := by rw [Nat.mul_one]
              _ = t * ((r - 1) + 1) := by rw [← Nat.mul_add]
              _ = t * r := by rw [this]
          have h1' : r * (t - 1) + r = t * r := by
            have : (t - 1) + 1 = t := by omega
            calc r * (t - 1) + r = r * (t - 1) + r * 1 := by rw [Nat.mul_one]
              _ = r * ((t - 1) + 1) := by rw [← Nat.mul_add]
              _ = r * t := by rw [this]
              _ = t * r := Nat.mul_comm r t
          have hge : r * (t - 1) ≤ t * (r - 1) := by omega
          have hdiv : t - 1 ≤ t * (r - 1) / r :=
            (Nat.le_div_iff_mul_le (by omega)).mpr (by rw [Nat.mul_comm]; exact hge)
          omega
      exact hcore (MxLaw.IsrTarifas.grossIsrCentavos S) ramp hramp hle
    · have hreq : ramp = 1 := by omega
      subst hreq
      simp only [h1, hn, hlt, ↓reduceIte]
      dsimp only [MxLaw.IsrTarifas.Centavos] at *
      omega
  · intro S imssFull hS himss
    constructor
    · unfold selfIndexingWorkerImss
      simp
    · unfold selfIndexingWorkerImss
      have hn : ¬ S + 1 ≤ S := by omega
      have hlt : S + 1 < S + S / 5 := by omega
      simp only [hn, hlt, ↓reduceIte]
      have hsub : S + 1 - S = 1 := by omega
      rw [hsub, Nat.mul_one]
      exact Nat.div_le_of_le_mul (by omega)

end MxLaw.ParchesVerificados
