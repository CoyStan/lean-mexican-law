import MxLaw.Params

/-!
# MxLaw.LiquidacionLft: Formal Analysis of Mexican Employment Termination Rules (LFT & LISR)

Level-3 formalization of core Mexican severance, seniority premium, back-pay cap, and
tax-exemption rules in exact centavo arithmetic (`Centavos := Nat`, `$0.01 MXN = 1`):

1. **LFT Art. 162 & Art. 486 (Prima de Antigüedad):**
   - 12 days of salary per completed year of service, capped at `2 × Salario Mínimo`
     of the applicable wage zone (`$630.08/day` General, `$881.74/day` ZLFN in 2026).
   - **Art. 162 fr. III 15-Year Voluntary-Resignation Cliff:** Voluntary resignation pays
     `$0.00` below 15 years and immediately unlocks `180` days of capped salary at 15 years
     (`$113,414.40 MXN` General; `$158,713.20 MXN` ZLFN).
2. **LFT Art. 48 ¶2–3 (Constitutional Indemnity & 12-Month Back-Pay Cap, 2012 Reform):**
   - 3 months (`90` days) constitutional indemnity + back pay (`salarios caídos`) capped at
     `12` months of salary, plus `2%` monthly interest on a `15`-month base (`30%` of monthly
     salary per extra month — a `70%` drop in monthly accrual rate after month 12).
3. **LISR Art. 93 fr. XIII Severance Tax Exemption & ZLFN Crossover:**
   - Statutory text cites `90 × salario mínimo` per year of service, applied as `90 × UMA`
     (`$10,557.90/yr` in 2026) under DOF 2016-01-27 Transitorio Tercero.
   - **ZLFN Crossover Discovery:** In the General zone, capped prima de antigüedad
     (`$7,560.96/yr`) is always strictly below the `90-UMA` exemption (`$10,557.90/yr`).
     In the Border Zone (ZLFN), capped prima de antigüedad (`$10,580.88/yr`) now **exceeds**
     `90 UMAs` by `$22.98/yr` purely because ZLFN minimum wage outpaced the UMA.

Provenance: LFT Arts. 48, 50, 162, 486 (pinned SCJN consolidated edition); LISR Art. 93 fr. XIII;
DOF 2016-01-27 (UMA); INEGI UMA 2026 (`$117.31`/day, eff. 2026-02-01); CONASAMI SMG 2026
(`$315.04`/day General, `$440.87`/day ZLFN, eff. 2026-01-01).
This is a formal mathematical model, not legal, labor, or tax advice.
-/

namespace MxLaw.LiquidacionLft

/-- Exact monetary amount in centavos (`100 = $1.00 MXN`). -/
abbrev Centavos := Nat

/-- 2026 daily UMA (`$117.31 MXN`, eff. 2026-02-01). -/
def uma2026 : Centavos := MxLaw.Params.umaDaily2026

/-- 2026 daily General Minimum Wage (`$315.04 MXN`, eff. 2026-01-01). -/
def smgGeneral2026 : Centavos := MxLaw.Params.smgGeneral2026

/-- 2026 daily Border Zone Minimum Wage (`$440.87 MXN`, eff. 2026-01-01). -/
def smgZlfn2026 : Centavos := MxLaw.Params.smgZlfn2026

/-- Minimum wage geographic zone. -/
inductive WageZone where
  | general
  | zlfn
  deriving Repr, DecidableEq

/-- Applicable 2026 daily minimum wage by geographic zone. -/
def zoneSmg : WageZone → Centavos
  | .general => smgGeneral2026
  | .zlfn => smgZlfn2026

/-- LFT Art. 486 daily cap for prima de antigüedad: `2 × SMG` (`$630.08` General, `$881.74` ZLFN). -/
def primaCapDaily (z : WageZone) : Centavos :=
  2 * zoneSmg z

/-- Capped daily wage entering prima de antigüedad calculation. -/
def cappedPrimaDaily (z : WageZone) (dailyWage : Centavos) : Centavos :=
  min dailyWage (primaCapDaily z)

/-- Statutory separation categories governed by LFT Arts. 50, 51, 52 and 162 fr. III. -/
inductive SeparationKind where
  | voluntaryResignation
  | unjustifiedDismissal
  | justifiedDismissal
  | rescisionImputablePatron
  deriving Repr, DecidableEq

/-- LFT Art. 162 prima de antigüedad for `years` completed years of service.
    Voluntary resignation requires at least 15 completed years (fr. III); dismissals
    (justified or unjustified) and employer-attributable rescission (Arts. 51/52,
    *separación por causa justificada*) pay from year 1. -/
def primaAntiguedad (z : WageZone) (k : SeparationKind) (dailyWage : Centavos) (years : Nat) : Centavos :=
  match k with
  | .voluntaryResignation =>
    if years < 15 then 0 else 12 * years * cappedPrimaDaily z dailyWage
  | .unjustifiedDismissal => 12 * years * cappedPrimaDaily z dailyWage
  | .justifiedDismissal => 12 * years * cappedPrimaDaily z dailyWage
  | .rescisionImputablePatron => 12 * years * cappedPrimaDaily z dailyWage

/-- LFT Art. 48 / Art. 50 constitutional indemnity: 3 months (`90` days of integrated daily wage). -/
def constitutionalIndemnity (dailyIntegratedWage : Centavos) : Centavos :=
  90 * dailyIntegratedWage

/-- LFT Art. 48 ¶2–3 capped back pay (`salarios caídos`) for a lawsuit lasting `months` full months:
    full monthly salary for up to 12 months, plus `2%` monthly interest on a 15-month salary base
    (`30%` of monthly salary per extra month) beyond month 12. -/
def backPayArt48 (monthlySalary : Centavos) (months : Nat) : Centavos :=
  min months 12 * monthlySalary + ((months - 12) * 15 * monthlySalary * 2) / 100

/-- LISR Art. 93 fr. XIII severance exemption applied in UMAs (`90 × UMA` per year of service). -/
def severanceExemptUma (years : Nat) : Centavos :=
  90 * uma2026 * years

/-- LISR Art. 93 fr. XIII literal un-updated text (`90 × SMG` per year of service). -/
def severanceExemptLiteral (z : WageZone) (years : Nat) : Centavos :=
  90 * zoneSmg z * years

/-! ## 1. Voluntary Resignation 15-Year Cliff (LFT Art. 162 fr. III) -/

/-- Leaving voluntarily at 14 completed years yields `$0.00` prima de antigüedad for any wage,
    while reaching 15 years unlocks `$113,414.40 MXN` (at the General zone `2 × SMG` cap). -/
theorem voluntary_resignation_15yr_cliff_general (w : Nat) :
    primaAntiguedad .general .voluntaryResignation w 14 = 0 ∧
    (63008 ≤ w → primaAntiguedad .general .voluntaryResignation w 15 = 11341440) := by
  constructor
  · simp [primaAntiguedad]
  · intro hw
    have hcap : cappedPrimaDaily .general w = 63008 := by
      unfold cappedPrimaDaily primaCapDaily zoneSmg smgGeneral2026
      exact Nat.min_eq_right (by omega)
    simp [primaAntiguedad, hcap]

/-- In the Border Zone (ZLFN), reaching 15 years unlocks `$158,713.20 MXN` at the `2 × ZLFN` cap. -/
theorem voluntary_resignation_15yr_cliff_zlfn (w : Nat) :
    primaAntiguedad .zlfn .voluntaryResignation w 14 = 0 ∧
    (88174 ≤ w → primaAntiguedad .zlfn .voluntaryResignation w 15 = 15871320) := by
  constructor
  · simp [primaAntiguedad]
  · intro hw
    have hcap : cappedPrimaDaily .zlfn w = 88174 := by
      unfold cappedPrimaDaily primaCapDaily zoneSmg smgZlfn2026
      exact Nat.min_eq_right (by omega)
    simp [primaAntiguedad, hcap]

/-! ## 2. Universal `2 × SMG` Cap on Prima de Antigüedad (LFT Art. 486) -/

/-- Prima de antigüedad never exceeds `12 × years × (2 × SMG)`, and for any dismissal at or above
    `2 × SMG`, higher wages add `$0.00` marginal prima de antigüedad. -/
theorem prima_antiguedad_cap_universal (z : WageZone) (k : SeparationKind) (w y : Nat) :
    primaAntiguedad z k w y ≤ 12 * y * primaCapDaily z ∧
    (primaCapDaily z ≤ w → k ≠ .voluntaryResignation →
      primaAntiguedad z k w y = 12 * y * primaCapDaily z) := by
  constructor
  · have hle : cappedPrimaDaily z w ≤ primaCapDaily z := Nat.min_le_right _ _
    cases k with
    | voluntaryResignation =>
      unfold primaAntiguedad
      by_cases hy : y < 15
      · simp [hy]
      · simp only [hy, ↓reduceIte]
        exact Nat.mul_le_mul_left (12 * y) hle
    | unjustifiedDismissal => exact Nat.mul_le_mul_left (12 * y) hle
    | justifiedDismissal => exact Nat.mul_le_mul_left (12 * y) hle
    | rescisionImputablePatron => exact Nat.mul_le_mul_left (12 * y) hle
  · intro hw hk
    have hcap : cappedPrimaDaily z w = primaCapDaily z := Nat.min_eq_right hw
    cases k with
    | voluntaryResignation => exact absurd rfl hk
    | unjustifiedDismissal => simp [primaAntiguedad, hcap]
    | justifiedDismissal => simp [primaAntiguedad, hcap]
    | rescisionImputablePatron => simp [primaAntiguedad, hcap]

/-! ## 3. Border-Zone Tax Crossover (LFT Art. 486 vs. LISR Art. 93 fr. XIII) -/

/-- In the General zone, standalone capped prima de antigüedad (`$7,560.96/yr`) is ALWAYS
    100% exempt under the `90-UMA` LISR Art. 93 fr. XIII ceiling (`$10,557.90/yr`).
    In the Border Zone (ZLFN), capped prima de antigüedad (`$10,580.88/yr`) EXCEEDS `90 UMAs`
    by `$22.98/yr` (`2298` centavos) for every year of service. -/
theorem prima_antiguedad_general_exempt_vs_zlfn_taxable :
    (∀ w y : Nat, primaAntiguedad .general .unjustifiedDismissal w y ≤ severanceExemptUma y) ∧
    (∀ w y : Nat, 88174 ≤ w → 1 ≤ y →
      primaAntiguedad .zlfn .unjustifiedDismissal w y > severanceExemptUma y ∧
      primaAntiguedad .zlfn .unjustifiedDismissal w y - severanceExemptUma y = 2298 * y) := by
  constructor
  · intro w y
    have hcap := (prima_antiguedad_cap_universal .general .unjustifiedDismissal w y).1
    have hzone : 12 * y * primaCapDaily .general ≤ severanceExemptUma y := by
      change 12 * y * 63008 ≤ 1055790 * y
      have hmul : 12 * y * 63008 = 756096 * y := by
        rw [Nat.mul_right_comm]
      rw [hmul]
      omega
    exact Nat.le_trans hcap hzone
  · intro w y hw hy
    have hcap : primaAntiguedad .zlfn .unjustifiedDismissal w y = 12 * y * primaCapDaily .zlfn := by
      exact (prima_antiguedad_cap_universal .zlfn .unjustifiedDismissal w y).2
        (by change 88174 ≤ w; exact hw) (by decide)
    rw [hcap]
    change 12 * y * 88174 > 1055790 * y ∧ 12 * y * 88174 - 1055790 * y = 2298 * y
    have hmul : 12 * y * 88174 = 1058088 * y := by
      rw [Nat.mul_right_comm]
    rw [hmul]
    constructor <;> omega

/-! ## 4. LFT Art. 48 12-Month Back-Pay Cap (`salarios caídos`) -/

/-- Up to 12 months, Art. 48 back pay equals full uncapped monthly salaries. Beyond 12 months,
    for any monthly salary `≥ 100` centavos (`$1.00`), Art. 48 strictly trails uncapped back pay;
    on a 24-month lawsuit at `$15,000/mo`, capped back pay is `$234,000` vs. `$360,000` uncapped
    (`-$126,000`, a `35%` reduction). -/
theorem art48_backpay_cap_vs_uncapped :
    (∀ sal m : Nat, m ≤ 12 → backPayArt48 sal m = m * sal) ∧
    (∀ sal m : Nat, 100 ≤ sal → 12 < m → backPayArt48 sal m < m * sal) ∧
    (backPayArt48 1500000 24 = 23400000 ∧
     24 * 1500000 = 36000000 ∧
     24 * 1500000 - backPayArt48 1500000 24 = 12600000) := by
  refine ⟨?_, ?_, by decide⟩
  · intro sal m hm
    unfold backPayArt48
    have hmin : min m 12 = m := Nat.min_eq_left hm
    have hsub : m - 12 = 0 := by omega
    simp [hmin, hsub]
  · intro sal m hsal hm
    unfold backPayArt48
    have hmin : min m 12 = 12 := Nat.min_eq_right (by omega)
    rw [hmin]
    have hk : 1 ≤ m - 12 := by omega
    have hrhs : m * sal = 12 * sal + (m - 12) * sal := by
      rw [← Nat.add_mul]
      congr 1
      omega
    rw [hrhs]
    have hnum : (m - 12) * 15 * sal * 2 = 30 * ((m - 12) * sal) := by
      calc
        (m - 12) * 15 * sal * 2 = 2 * ((m - 12) * 15 * sal) := by rw [Nat.mul_comm]
        _ = 2 * (15 * ((m - 12) * sal)) := by rw [Nat.mul_assoc, Nat.mul_left_comm (m - 12) 15 sal]
        _ = 30 * ((m - 12) * sal) := by rw [← Nat.mul_assoc]
    rw [hnum]
    have hpos : 100 ≤ (m - 12) * sal := by
      calc
        100 ≤ 1 * sal := by omega
        _ ≤ (m - 12) * sal := Nat.mul_le_mul_right sal hk
    have hdiv : 30 * ((m - 12) * sal) / 100 < (m - 12) * sal := by omega
    exact Nat.add_lt_add_left hdiv (12 * sal)

/-! ## 5. Severance Exemption UMA Erosion (LISR Art. 93 fr. XIII) -/

/-- Per year of service, applying `90 UMAs` (`$10,557.90`) instead of literal `90 × SMG`
    (`$28,353.60` General; `$39,678.30` ZLFN) reduces tax-exempt severance by `$17,795.70/yr`
    (General) and `$29,120.40/yr` (ZLFN). -/
theorem severance_uma_erosion_2026 :
    severanceExemptUma 1 = 1055790 ∧
    severanceExemptLiteral .general 1 = 2835360 ∧
    severanceExemptLiteral .zlfn 1 = 3967830 ∧
    severanceExemptLiteral .general 1 - severanceExemptUma 1 = 1779570 ∧
    severanceExemptLiteral .zlfn 1 - severanceExemptUma 1 = 2912040 := by decide

/-! ## 6. Employer-Attributable Rescission (LFT Arts. 51, 52, 50 frs. II & III, 162 fr. III) -/

/-- LFT Art. 50 fr. II indemnity for indefinite-term contracts: 20 days of integrated daily
    salary per completed year of service. -/
def indemnity20DaysPerYear (dailyIntegratedWage : Centavos) (years : Nat) : Centavos :=
  20 * years * dailyIntegratedWage

/-- Total statutory separation payout (indemnities + prima de antigüedad) under LFT Art. 52 ->
    Art. 50 frs. II & III (indefinite contract) + Art. 162 fr. III (*separación por causa
    justificada*, no 15-year minimum). -/
def totalSeparationRescisionPatron (z : WageZone) (dailyWage dailyIntegratedWage : Centavos)
    (years : Nat) : Centavos :=
  constitutionalIndemnity dailyIntegratedWage +
    indemnity20DaysPerYear dailyIntegratedWage years +
    primaAntiguedad z .rescisionImputablePatron dailyWage years

/-- Under LFT Arts. 51, 52, 50 frs. II & III, and 162 fr. III, employer-attributable rescission
    on an indefinite-term contract yields at least `90` days SDI + `20` days/year SDI +
    prima de antigüedad (with no 15-year minimum), strictly exceeding voluntary resignation
    under 15 years (`$0.00`) for any positive integrated daily wage. -/
theorem rescision_imputable_patron_exceeds_voluntary_under_15
    (z : WageZone) (w sdi years : Nat) (hsdi : 0 < sdi) (hy : years < 15) :
    primaAntiguedad z .voluntaryResignation w years = 0 ∧
    totalSeparationRescisionPatron z w sdi years =
      90 * sdi + 20 * years * sdi + primaAntiguedad z .rescisionImputablePatron w years ∧
    90 * sdi + 20 * years * sdi ≤ totalSeparationRescisionPatron z w sdi years ∧
    primaAntiguedad z .voluntaryResignation w years <
      totalSeparationRescisionPatron z w sdi years := by
  have hvol : primaAntiguedad z .voluntaryResignation w years = 0 := by
    simp [primaAntiguedad, hy]
  refine ⟨hvol, rfl, Nat.le_add_right _ _, ?_⟩
  rw [hvol]
  unfold totalSeparationRescisionPatron constitutionalIndemnity indemnity20DaysPerYear
  have h90 : 0 < 90 * sdi := Nat.mul_pos (by decide) hsdi
  exact Nat.lt_of_lt_of_le h90 (Nat.le_trans (Nat.le_add_right _ _) (Nat.le_add_right _ _))

end MxLaw.LiquidacionLft
