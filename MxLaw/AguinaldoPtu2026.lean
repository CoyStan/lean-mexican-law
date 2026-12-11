import MxLaw.Params

/-!
# MxLaw.AguinaldoPtu2026

Self-contained centavo (`Centavos := Nat`, `$0.01 = 1`) formalization of 2026 Mexican statutory
labor benefits (aguinaldo, vacaciones dignas, prima vacacional, and PTU cap) and their ISR tax
exemption thresholds under the 2016 UMA de-indexation reform.

## Statutory Provenance
- **LFT Art. 87**: Minimum annual aguinaldo of 15 days' wage.
- **LFT Art. 76** (reformed DOF 2022-12-27, *Vacaciones Dignas*): Minimum paid vacation days
  starting at 12 days in year 1, increasing by 2 days per year through year 5 (20 days), and
  increasing by 2 days for every 5 subsequent years of service (years 6–10: 22 days, etc.).
- **LFT Art. 80**: Minimum prima vacacional of 25% of wages corresponding to the vacation period.
- **LFT Art. 127 fr. VIII** (added DOF 2021-04-23): Statutory cap on PTU (profit sharing) equal to
  the *maximum* (most favorable to the worker) of 3 months' salary or the average PTU received in
  the last 3 years.
- **LISR Art. 93 fr. XIV & DOF 2016-01-27 Transitorio Tercero**: Income tax exemptions of 30 units
  for aguinaldo and 15 units for prima vacacional and PTU. Although the un-updated literal text of
  LISR Art. 93 fr. XIV still reads *salario mínimo general*, Transitorio Tercero of the 2016
  constitutional UMA reform (DOF 2016-01-27) substitutes the UMA for every minimum-wage reference
  used as an index, unit, base, measure, or reference outside wage-setting.
- **LISR Art. 96 ¶1 caveat**: LISR Art. 96 ¶1 prohibits monthly ISR *withholding* for taxpayers
  whose sole monthly income is one general minimum wage (*salario mínimo general*). That
  withholding rule does not alter the Art. 93 fr. XIV exemption arithmetic modeled here, creating
  a practical mismatch between Art. 93 fr. XIV UMA-capped exemptions and Art. 96 ¶1 sole-SMG
  non-withholding.
- **2026 Official Monetary Constants**:
  - INEGI UMA 2026: `$117.31` daily (`11731` centavos, effective 2026-02-01).
  - CONASAMI SMG 2026: `$315.04` daily General (`31504` centavos) and `$440.87` daily Zona Libre
    de la Frontera Norte / ZLFN (`44087` centavos, effective 2026-01-01).

## Disclaimer
This is a formal verification of stated statutory formulas and integer centavo arithmetic, not
legal, tax, payroll, or compliance advice. It does not determine legal applicability, vigencia, or
individual tax withholding obligations.
-/

namespace MxLaw.AguinaldoPtu2026

/-- Exact integer centavos (`$0.01 = 1`). -/
abbrev Centavos := Nat

/-- INEGI 2026 daily UMA (`$117.31`). -/
def uma2026 : Centavos := MxLaw.Params.umaDaily2026

/-- CONASAMI 2026 daily General Minimum Wage (`$315.04`). -/
def smgGeneral2026 : Centavos := MxLaw.Params.smgGeneral2026

/-- CONASAMI 2026 daily ZLFN Minimum Wage (`$440.87`). -/
def smgZlfn2026 : Centavos := MxLaw.Params.smgZlfn2026

/-- LISR Art. 93 fr. XIV aguinaldo exemption under UMA substitution (`30 × $117.31 = $3,519.30`). -/
def aguinaldoExemptUma : Centavos := 30 * uma2026

/-- Literal (pre-UMA) aguinaldo exemption at 2026 General SMG (`30 × $315.04 = $9,451.20`). -/
def aguinaldoExemptLiteralGeneral : Centavos := 30 * smgGeneral2026

/-- Literal (pre-UMA) aguinaldo exemption at 2026 ZLFN SMG (`30 × $440.87 = $13,226.10`). -/
def aguinaldoExemptLiteralZlfn : Centavos := 30 * smgZlfn2026

/-- LISR Art. 93 fr. XIV PTU and prima vacacional exemption under UMA substitution (`15 × $117.31 = $1,759.65`). -/
def ptuPrimaExemptUma : Centavos := 15 * uma2026

/-- Literal (pre-UMA) PTU/prima vacacional exemption at 2026 General SMG (`15 × $315.04 = $4,725.60`). -/
def ptuPrimaExemptLiteralGeneral : Centavos := 15 * smgGeneral2026

/-- LFT Art. 87 minimum annual aguinaldo (15 days of daily wage). -/
def minAguinaldo (dailyWage : Centavos) : Centavos := 15 * dailyWage

/-- Taxable excess above a statutory exemption threshold (saturating at 0 in `Nat`). -/
def taxablePart (amount exempt : Centavos) : Centavos := amount - exempt

/-- LFT Art. 76 *Vacaciones Dignas* statutory minimum vacation days by completed years of service. -/
def vacationDays (years : Nat) : Nat :=
  if years == 0 then 0
  else if years ≤ 5 then 10 + 2 * years
  else 20 + 2 * ((years - 1) / 5)

/-- LFT Art. 80 minimum prima vacacional (25% of vacation-period wages, integer centavo floor). -/
def minPrimaVacacional (dailyWage : Centavos) (years : Nat) : Centavos :=
  (dailyWage * vacationDays years) / 4

/-- First branch of the LFT Art. 127 fr. VIII PTU cap: 3 months of monthly salary. -/
def threeMonthsSalary (monthlySalary : Centavos) : Centavos := 3 * monthlySalary

/-- Second branch of the LFT Art. 127 fr. VIII PTU cap: 3-year average PTU (integer centavo floor). -/
def avg3Years (p1 p2 p3 : Centavos) : Centavos := (p1 + p2 + p3) / 3

/-- LFT Art. 127 fr. VIII PTU cap: maximum (more favorable to worker) of 3 months' salary and 3-year average PTU. -/
def ptuCap (monthlySalary p1 p2 p3 : Centavos) : Centavos :=
  max (threeMonthsSalary monthlySalary) (avg3Years p1 p2 p3)

/-- Statutory PTU payable after applying the LFT Art. 127 fr. VIII ceiling. -/
def cappedPtu (uncapped monthlySalary p1 p2 p3 : Centavos) : Centavos :=
  min uncapped (ptuCap monthlySalary p1 p2 p3)

/--
1. **2016–2026 UMA Drift on Minimum Aguinaldo**:
   Because 30 UMAs (`$3,519.30`) is far below 30 days of 2026 minimum wage (`$9,451.20` General /
   `$13,226.10` ZLFN), even the statutory 15-day minimum aguinaldo at minimum wage exceeds the UMA
   exemption, generating `$1,206.30` of taxable base (General) and `$3,093.75` (ZLFN), whereas the
   literal `30 × SMG` reading yields `$0.00` taxable base. The `30 UMA` exemption now covers
   strictly between 11 and 12 General SMG days, and strictly between 7 and 8 ZLFN SMG days.
-/
theorem uma_drift_aguinaldo_2026 :
    minAguinaldo smgGeneral2026 = 472560 ∧
    aguinaldoExemptUma = 351930 ∧
    aguinaldoExemptLiteralGeneral = 945120 ∧
    taxablePart (minAguinaldo smgGeneral2026) aguinaldoExemptUma = 120630 ∧
    taxablePart (minAguinaldo smgGeneral2026) aguinaldoExemptLiteralGeneral = 0 ∧
    minAguinaldo smgZlfn2026 = 661305 ∧
    aguinaldoExemptLiteralZlfn = 1322610 ∧
    taxablePart (minAguinaldo smgZlfn2026) aguinaldoExemptUma = 309375 ∧
    taxablePart (minAguinaldo smgZlfn2026) aguinaldoExemptLiteralZlfn = 0 ∧
    (11 * smgGeneral2026 < aguinaldoExemptUma ∧ aguinaldoExemptUma < 12 * smgGeneral2026) ∧
    (7 * smgZlfn2026 < aguinaldoExemptUma ∧ aguinaldoExemptUma < 8 * smgZlfn2026) := by
  decide

/--
2. **Universal Aguinaldo Taxability Above `$234.63/day`**:
   For *every* daily wage `w ≥ 23463` centavos (`$234.63`, which is already below the 2026 General
   SMG of `$315.04`), the statutory 15-day aguinaldo leaves a strictly positive taxable base above
   `30 UMAs`, and for every `w ≥ smgGeneral2026` the taxable base is at least `120630` centavos
   (`$1,206.30`).
-/
theorem aguinaldo_taxable_for_all_above_smg :
    (∀ w : Centavos, 23463 ≤ w → 0 < taxablePart (minAguinaldo w) aguinaldoExemptUma) ∧
    (∀ w : Centavos, smgGeneral2026 ≤ w → 120630 ≤ taxablePart (minAguinaldo w) aguinaldoExemptUma) := by
  constructor
  · intro w hw
    dsimp [Centavos] at *
    unfold taxablePart minAguinaldo aguinaldoExemptUma uma2026 MxLaw.Params.umaDaily2026
    omega
  · intro w hw
    dsimp [Centavos] at *
    unfold taxablePart minAguinaldo aguinaldoExemptUma uma2026 smgGeneral2026 MxLaw.Params.umaDaily2026 MxLaw.Params.smgGeneral2026 at *
    omega

/--
3. **Vacaciones Dignas Schedule & Universal Monotonicity (LFT Art. 76)**:
   Verifies the exact statutory day counts across all tiers (`y ∈ {1,2,3,4,5,6,10,11,15,16,20,21,25,26,30,31}`)
   and proves universally that `vacationDays` is monotone non-decreasing in years of service and
   at least 12 days for every worker with `years ≥ 1`.
-/
theorem vacaciones_dignas_schedule_and_monotone :
    (vacationDays 1 = 12 ∧ vacationDays 2 = 14 ∧ vacationDays 3 = 16 ∧
     vacationDays 4 = 18 ∧ vacationDays 5 = 20 ∧
     vacationDays 6 = 22 ∧ vacationDays 10 = 22 ∧
     vacationDays 11 = 24 ∧ vacationDays 15 = 24 ∧
     vacationDays 16 = 26 ∧ vacationDays 20 = 26 ∧
     vacationDays 21 = 28 ∧ vacationDays 25 = 28 ∧
     vacationDays 26 = 30 ∧ vacationDays 30 = 30 ∧
     vacationDays 31 = 32) ∧
    (∀ y₁ y₂ : Nat, y₁ ≤ y₂ → vacationDays y₁ ≤ vacationDays y₂) ∧
    (∀ y : Nat, 1 ≤ y → 12 ≤ vacationDays y) := by
  refine ⟨by decide, ?_, ?_⟩
  · intro y₁ y₂ hle
    unfold vacationDays
    by_cases h0₁ : y₁ == 0
    · simp [h0₁]
    · have hy₁ : 1 ≤ y₁ := by
        cases y₁ with
        | zero => simp at h0₁
        | succ _ => exact Nat.succ_le_succ (Nat.zero_le _)
      have hy₂ : 1 ≤ y₂ := Nat.le_trans hy₁ hle
      have h0₂ : (y₂ == 0) = false := by
        cases y₂ with
        | zero => omega
        | succ _ => rfl
      simp only [h0₁, h0₂, Bool.false_eq_true, ↓reduceIte]
      by_cases h5₁ : y₁ ≤ 5 <;> by_cases h5₂ : y₂ ≤ 5
      · simp only [h5₁, h5₂, ↓reduceIte]
        omega
      · simp only [h5₁, h5₂, ↓reduceIte]
        have hdiv : 1 ≤ (y₂ - 1) / 5 := by omega
        omega
      · omega
      · simp only [h5₁, h5₂, ↓reduceIte]
        have hsub : y₁ - 1 ≤ y₂ - 1 := Nat.sub_le_sub_right hle 1
        have hdiv : (y₁ - 1) / 5 ≤ (y₂ - 1) / 5 := Nat.div_le_div_right hsub
        omega
  · intro y hy
    unfold vacationDays
    have h0 : (y == 0) = false := by
      cases y with
      | zero => omega
      | succ _ => rfl
    simp only [h0, Bool.false_eq_true, ↓reduceIte]
    by_cases h5 : y ≤ 5
    · simp only [h5, ↓reduceIte]
      omega
    · simp only [h5, ↓reduceIte]
      omega

/--
4. **Universal Prima Vacacional UMA Thresholds (LFT Art. 80 & LISR Art. 93 fr. XIV)**:
   - In Year 1 (12 vacation days → 3 days' prima), every daily wage `w ≥ 58656` (`$586.56/day`)
     produces a strictly positive taxable prima vacacional above `15 UMAs` (`$1,759.65`).
   - In Year 5 (20 vacation days → 5 days' prima), every daily wage `w ≥ 35194` (`$351.94/day`)
     produces a strictly positive taxable prima vacacional above `15 UMAs`.
-/
theorem prima_vacacional_uma_threshold :
    ptuPrimaExemptUma = 175965 ∧
    (∀ w : Centavos, 58656 ≤ w → 0 < taxablePart (minPrimaVacacional w 1) ptuPrimaExemptUma) ∧
    (∀ w : Centavos, 35194 ≤ w → 0 < taxablePart (minPrimaVacacional w 5) ptuPrimaExemptUma) := by
  refine ⟨by decide, ?_, ?_⟩
  · intro w hw
    dsimp [Centavos] at *
    unfold taxablePart minPrimaVacacional ptuPrimaExemptUma uma2026 MxLaw.Params.umaDaily2026
    have hv : vacationDays 1 = 12 := by decide
    rw [hv]
    omega
  · intro w hw
    dsimp [Centavos] at *
    unfold taxablePart minPrimaVacacional ptuPrimaExemptUma uma2026 MxLaw.Params.umaDaily2026
    have hv : vacationDays 5 = 20 := by decide
    rw [hv]
    omega

/--
5. **Universal PTU Cap Bounds & "Más Favorable al Trabajador" (LFT Art. 127 fr. VIII)**:
   For every uncapped PTU, monthly salary, and 3-year PTU history:
   - `cappedPtu` never exceeds the uncapped profit share;
   - `cappedPtu` is always at least `min uncapped (3 * monthlySalary)`;
   - `cappedPtu` is always at least `min uncapped ((p1 + p2 + p3) / 3)`.
-/
theorem ptu_cap_bounds_and_favorability :
    ∀ uncapped sal p1 p2 p3 : Centavos,
      cappedPtu uncapped sal p1 p2 p3 ≤ uncapped ∧
      min uncapped (threeMonthsSalary sal) ≤ cappedPtu uncapped sal p1 p2 p3 ∧
      min uncapped (avg3Years p1 p2 p3) ≤ cappedPtu uncapped sal p1 p2 p3 := by
  intro uncapped sal p1 p2 p3
  unfold cappedPtu ptuCap threeMonthsSalary avg3Years
  dsimp [Centavos] at *
  omega

/--
6. **Constructive PTU Divergence: New Hire vs. Senior Worker**:
   Two workers with identical monthly salary (`$20,000.00` = `2000000` centavos) and identical
   uncapped profit share (`$90,000.00` = `9000000` centavos) receive `$60,000.00` (new hire with
   zero prior PTU) versus `$85,000.00` (senior worker with a `$85,000.00` 3-year average PTU) —
   a `$25,000.00` gap generated solely by LFT Art. 127 fr. VIII history.
-/
theorem ptu_new_hire_vs_senior_divergence :
    let sal : Centavos := 2000000
    let uncapped : Centavos := 9000000
    let newHirePtu := cappedPtu uncapped sal 0 0 0
    let seniorPtu := cappedPtu uncapped sal 8500000 8500000 8500000
    newHirePtu = 6000000 ∧
    seniorPtu = 8500000 ∧
    newHirePtu < seniorPtu ∧
    seniorPtu - newHirePtu = 2500000 := by
  decide

/--
7. **Universal Monotonicity of PTU Cap in Prior-Year History**:
   Increasing any of the three prior PTU years never lowers `cappedPtu`.
-/
theorem ptu_cap_monotone_in_history :
    ∀ uncapped sal p1 p2 p3 p1' p2' p3' : Centavos,
      p1 ≤ p1' → p2 ≤ p2' → p3 ≤ p3' →
      cappedPtu uncapped sal p1 p2 p3 ≤ cappedPtu uncapped sal p1' p2' p3' := by
  intro uncapped sal p1 p2 p3 p1' p2' p3' h1 h2 h3
  unfold cappedPtu ptuCap avg3Years threeMonthsSalary
  dsimp [Centavos] at *
  have hsum : p1 + p2 + p3 ≤ p1' + p2' + p3' :=
    Nat.add_le_add (Nat.add_le_add h1 h2) h3
  have hdiv : (p1 + p2 + p3) / 3 ≤ (p1' + p2' + p3') / 3 := Nat.div_le_div_right hsum
  omega

end MxLaw.AguinaldoPtu2026
