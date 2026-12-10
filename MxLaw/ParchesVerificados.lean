import MxLaw.IsrTarifas
import MxLaw.Resico
import MxLaw.CffArt81_82
import MxLaw.CnppAuditoria

/-!
# MxLaw.ParchesVerificados: Formal Verification of Proposed Legislative Hygiene & Design Patches

Machine-checked verification in Lean 4.36.0 (core Lean only, kernel-verified with
standard axioms only) of the mathematical and structural properties of the legislative patch
proposals cataloged in `reviews/parches_legislativos.json`:

1. **Inventory (`parches_inventory`)**:
   12 unambiguous legislative hygiene patches (`5` broken cross-references, `4` polarity
   inversions / typographic errata, `3` orphan sanctions / defunct agencies) plus `5`
   structural design alternatives (`17` proposals total).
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

Disclaimer: This module formalizes mathematical and structural properties of draft legislative
amendment proposals for analytical inspection only. It does not constitute legal, tax, or
accounting advice, nor an endorsement of any policy choice.
-/

namespace MxLaw.ParchesVerificados

/-! ## 1. Inventory (`reviews/parches_legislativos.json`) -/

def citasRotasPatches : Nat := 5
def polaridadErratasPatches : Nat := 4
def sancionesOrganosPatches : Nat := 3
def hygienePatchCount : Nat := 12
def designAlternativeCount : Nat := 5
def totalProposalsCount : Nat := 17

/-- **Theorem 1 (`parches_inventory`)**:
Exact catalog arithmetic for `reviews/parches_legislativos.json`:
`5 + 4 + 3 = 12` hygiene patches and `12 + 5 = 17` total proposals. -/
theorem parches_inventory :
    citasRotasPatches + polaridadErratasPatches + sancionesOrganosPatches = hygienePatchCount ∧
    hygienePatchCount + designAlternativeCount = totalProposalsCount ∧
    5 + 4 + 3 = 12 ∧
    12 + 5 = 17 := by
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

end MxLaw.ParchesVerificados
