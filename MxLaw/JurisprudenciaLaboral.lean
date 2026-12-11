import MxLaw.Params

/-!
# MxLaw.JurisprudenciaLaboral: Formal Analysis of Binding Mexican Labor & Social Security Jurisprudence

Level-4 formalization in pure core Lean 4 (zero imports, exact centavo arithmetic
`Centavos := Nat`, `$0.01 MXN = 1`) modeling competing statutory literal readings against
binding SCJN Segunda Sala jurisprudencia across two landmark labor and social-security
doctrines:

1. **Case A — LFT Art. 48 ¶2–3 Back-Pay Cap & Interest (`salarios caídos`):**
   - **Statutory text (reformed DOF `2012-11-30`):** Caps full `salarios caídos` at `12` months
     of salary, and after month 12 awards `"intereses que se generen sobre el importe de
     quince meses de salario, a razón del dos por ciento mensual, capitalizable al momento del
     pago"`.
   - **SCJN Segunda Sala Jurisprudencia `2a./J. 28/2016 (10a.)` (Registro digital `2011180`):**
     Upholds the constitutionality of the 12-month `salarios caídos` cap.
   - **SCJN Segunda Sala Jurisprudencia `2a./J. 165/2016 (10a.)` (Registro digital `2013286`):**
     *«SALARIOS VENCIDOS. CÁLCULO DE LOS INTERESES QUE SE GENERAN UNA VEZ AGOTADO EL
     PERIODO DE 12 MESES DE AQUÉLLOS.»* Holds that `"capitalizable al momento del pago"` does
     **not** mean monthly compound interest; rather, simple `2%/mo` interest accrues on the
     15-month salary base (`0.30 × monthlySal` per extra month) and is incorporated into the
     total once at payment.
   - **Verified arithmetic findings:**
     - Both readings agree identically through month 13 (`art48_readings_agree_up_to_13_months`).
     - For every whole-peso monthly salary and every duration, literal monthly compounding
       is bounded below by SCJN simple interest (`art48_compound_ge_simple`).
     - At `$15,000.00 MXN/mo`, literal monthly compounding overtakes even the pre-2012 uncapped
       `months * monthlySal` total at **month 118** (`$1,790,693.98` vs. `$1,770,000.00`,
       whereas SCJN simple interest is `$657,000.00`), formally illustrating the economic
       rationale against compounding.

2. **Case B — ISSSTE Pension Cap (`10 UMAs` vs. Literal `10 × Salario Mínimo`):**
   - **Statutory & constitutional framework:** Abrogated Ley del ISSSTE Art. 57 and Vigente Ley
     del ISSSTE Art. Décimo Transitorio specify a `"10 veces el salario mínimo"` daily pension
     cap, intersected with the Constitutional UMA de-indexation reform (DOF `2016-01-27`).
   - **SCJN Segunda Sala Jurisprudencia `2a./J. 30/2021 (10a.)` (Contradicción de Tesis
     `200/2020`, Registro digital `2023299`):** *«PENSIÓN JUBILATORIA. EL MONTO MÁXIMO
     PREVISTO EN LA LEY DEL INSTITUTO DE SEGURIDAD Y SERVICIOS SOCIALES DE LOS TRABAJADORES
     DEL ESTADO ABROGADA Y EN EL RÉGIMEN DEL ARTÍCULO DÉCIMO TRANSITORIO DE LA LEY DEL ISSSTE
     VIGENTE, DEBE CUANTIFICARSE CON BASE EN EL VALOR DE LA UNIDAD DE MEDIDA Y ACTUALIZACIÓN
     (UMA) Y NO EN EL SALARIO MÍNIMO.»*
   - **Official 2026 parameters:** INEGI UMA `11731` centavos (`$117.31/day`, eff. `2026-02-01`),
     CONASAMI SMG General `31504` centavos (`$315.04/day`, eff. `2026-01-01`), CONASAMI SMG
     ZLFN `44087` centavos (`$440.87/day`, eff. `2026-01-01`).
   - **Verified 2026 divergence:** `10 UMAs` (`$1,173.10/day`, `$35,193.00/mo`) vs. `10 SMG`
     (`$3,150.40/day`, `$94,512.00/mo`) yields a reduction strictly between `62%` and `63%`
     (`-$1,977.30/day`, `-$59,319.00/mo`, `-$711,828.00/yr`, `-$14,236,560.00` over 20 years)
     for any pensionable wage at or above `10 SMG`.

## Level-4 Boundary & Disclaimer

This module formalizes exact integer-centavo arithmetic differences between competing literal
statutory readings and binding SCJN Segunda Sala jurisprudencia. It does not constitute legal,
labor, or social-security advice, does not determine individual case entitlements or procedural
eligibility, and does not calculate individual case awards.
-/

namespace MxLaw.JurisprudenciaLaboral

/-- Exact monetary amount in centavos (`100 = $1.00 MXN`). -/
abbrev Centavos := Nat

/-! ## Part 1: LFT Art. 48 — SCJN 2a./J. 165/2016 (Simple) vs. Literal Compounding vs. Uncapped -/

/-- SCJN 2a./J. 165/2016 (Reg. 2013286): 12 months' salary + simple 2%/mo interest on 15-month base. -/
def backPayScjnSimple (monthlySal months : Nat) : Centavos :=
  if months ≤ 12 then months * monthlySal
  else 12 * monthlySal + ((months - 12) * 15 * monthlySal * 2) / 100

/-- Recursive monthly 2% compounding on a base amount (integer centavo truncation per month). -/
def compoundMonthly (base : Centavos) : Nat → Centavos
  | 0 => base
  | k + 1 =>
      let prev := compoundMonthly base k
      prev + (prev * 2) / 100

/-- Literal monthly-compounding reading rejected by SCJN 2a./J. 165/2016. -/
def backPayLiteralCompound (monthlySal months : Nat) : Centavos :=
  if months ≤ 12 then months * monthlySal
  else
    let base0 := 15 * monthlySal
    12 * monthlySal + (compoundMonthly base0 (months - 12) - base0)

/-- Pre-2012 uncapped back pay (`months * monthlySal`). -/
def backPayUncapped (monthlySal months : Nat) : Centavos :=
  months * monthlySal

/-- Compounded balance never drops below the starting base. -/
theorem compoundMonthly_ge_base (base k : Nat) : base ≤ compoundMonthly base k := by
  induction k with
  | zero => exact Nat.le_refl base
  | succ k ih =>
      simp only [compoundMonthly]
      exact Nat.le_trans ih (Nat.le_add_right _ _)

/-- Each monthly compounding step adds at least the first month's simple increment `(base * 2) / 100`. -/
theorem compoundMonthly_ge_linear (base k : Nat) :
    base + k * ((base * 2) / 100) ≤ compoundMonthly base k := by
  induction k with
  | zero => simp [compoundMonthly]
  | succ k ih =>
      simp only [compoundMonthly]
      have hBase : base ≤ compoundMonthly base k := compoundMonthly_ge_base base k
      have hMul : base * 2 ≤ compoundMonthly base k * 2 := Nat.mul_le_mul_right 2 hBase
      have hStep : (base * 2) / 100 ≤ (compoundMonthly base k * 2) / 100 :=
        Nat.div_le_div_right hMul
      have hSucc : (k + 1) * ((base * 2) / 100) = k * ((base * 2) / 100) + (base * 2) / 100 :=
        Nat.succ_mul k ((base * 2) / 100)
      omega

/-- Up to month 13, SCJN simple interest and literal monthly compounding produce identical centavos. -/
theorem art48_readings_agree_up_to_13_months :
    ∀ sal m : Nat, m ≤ 13 → backPayScjnSimple sal m = backPayLiteralCompound sal m := by
  intro sal m hm
  by_cases h12 : m ≤ 12
  · simp [backPayScjnSimple, backPayLiteralCompound, h12]
  · have hm13 : m = 13 := by omega
    subst hm13
    simp [backPayScjnSimple, backPayLiteralCompound, compoundMonthly]

/-- For every whole-peso monthly salary (`100 * pesos` centavos) and every duration `m`,
    SCJN simple interest never exceeds literal monthly compounding. -/
theorem art48_compound_ge_simple :
    ∀ pesos m : Nat,
      backPayScjnSimple (100 * pesos) m ≤ backPayLiteralCompound (100 * pesos) m := by
  intro pesos m
  by_cases h12 : m ≤ 12
  · simp [backPayScjnSimple, backPayLiteralCompound, h12]
  · simp only [backPayScjnSimple, backPayLiteralCompound, h12, ite_false]
    have h30 : 30 = 15 * 2 := rfl
    have hSimpleDiv : ((m - 12) * 15 * (100 * pesos) * 2) / 100 = (m - 12) * (30 * pesos) := by
      have hEq : (m - 12) * 15 * (100 * pesos) * 2 = ((m - 12) * (30 * pesos)) * 100 := by
        rw [h30]
        ac_rfl
      rw [hEq, Nat.mul_div_cancel _ (by decide : 0 < 100)]
    have hBaseDiv : (15 * (100 * pesos) * 2) / 100 = 30 * pesos := by
      have hEq : 15 * (100 * pesos) * 2 = (30 * pesos) * 100 := by
        rw [h30]
        ac_rfl
      rw [hEq, Nat.mul_div_cancel _ (by decide : 0 < 100)]
    have hLin := compoundMonthly_ge_linear (15 * (100 * pesos)) (m - 12)
    rw [hBaseDiv] at hLin
    rw [hSimpleDiv]
    have hSub : (m - 12) * (30 * pesos) ≤
        compoundMonthly (15 * (100 * pesos)) (m - 12) - 15 * (100 * pesos) :=
      Nat.le_sub_of_add_le (by rw [Nat.add_comm]; exact hLin)
    exact Nat.add_le_add_left hSub (12 * (100 * pesos))

/-- Exact centavo witnesses at `$15,000.00 MXN/mo` (`1500000` centavos) for 24, 36, and 60 months. -/
theorem art48_scjn_vs_compound_witnesses_15k :
    (backPayScjnSimple 1500000 24 = 23400000 ∧
     backPayLiteralCompound 1500000 24 = 24035436 ∧
     backPayLiteralCompound 1500000 24 - backPayScjnSimple 1500000 24 = 635436 ∧
     backPayUncapped 1500000 24 = 36000000) ∧
    (backPayScjnSimple 1500000 36 = 28800000 ∧
     backPayLiteralCompound 1500000 36 = 31689825 ∧
     backPayLiteralCompound 1500000 36 - backPayScjnSimple 1500000 36 = 2889825 ∧
     backPayUncapped 1500000 36 = 54000000) ∧
    (backPayScjnSimple 1500000 60 = 39600000 ∧
     backPayLiteralCompound 1500000 60 = 53709044 ∧
     backPayLiteralCompound 1500000 60 - backPayScjnSimple 1500000 60 = 14109044 ∧
     backPayUncapped 1500000 60 = 90000000) := by
  decide

/-- SCJN economic rationale witness at `$15,000.00 MXN/mo`:
    literal monthly compounding remains below pre-2012 uncapped back pay at month 117,
    and overtakes uncapped full salary at month 118 by `$20,693.98 MXN` (`2069398` centavos),
    while SCJN simple interest stays at `$657,000.00 MXN` (`65700000` centavos). -/
theorem art48_compound_overtakes_uncapped_at_month_118 :
    (backPayLiteralCompound 1500000 117 = 175469999 ∧
     backPayUncapped 1500000 117 = 175500000 ∧
     backPayLiteralCompound 1500000 117 ≤ backPayUncapped 1500000 117) ∧
    (backPayLiteralCompound 1500000 118 = 179069398 ∧
     backPayUncapped 1500000 118 = 177000000 ∧
     backPayUncapped 1500000 118 < backPayLiteralCompound 1500000 118 ∧
     backPayLiteralCompound 1500000 118 - backPayUncapped 1500000 118 = 2069398 ∧
     backPayScjnSimple 1500000 118 = 65700000) := by
  decide

/-! ## Part 2: ISSSTE Pension Cap — SCJN 2a./J. 30/2021 (10 UMAs) vs. Literal 10 × SMG -/

/-- 2026 daily UMA (`$117.31 MXN`, INEGI, eff. `2026-02-01`). -/
def uma2026 : Centavos := MxLaw.Params.umaDaily2026

/-- 2026 daily General Minimum Wage (`$315.04 MXN`, CONASAMI, eff. `2026-01-01`). -/
def smgGeneral2026 : Centavos := MxLaw.Params.smgGeneral2026

/-- 2026 daily Border Zone (ZLFN) Minimum Wage (`$440.87 MXN`, CONASAMI, eff. `2026-01-01`). -/
def smgZlfn2026 : Centavos := MxLaw.Params.smgZlfn2026

/-- Binding SCJN 2a./J. 30/2021 daily ISSSTE pension cap: `10 × UMA` (`$1,173.10/day`). -/
def isssteCapDailyUma : Centavos := 10 * uma2026

/-- Literal statutory-text daily ISSSTE pension cap: `10 × SMG` (`$3,150.40/day`). -/
def isssteCapDailySmg : Centavos := 10 * smgGeneral2026

/-- Daily ISSSTE pension capped at `10 UMAs` under SCJN `2a./J. 30/2021`. -/
def issstePensionDailyUma (dailyWage : Centavos) : Centavos := min dailyWage isssteCapDailyUma

/-- Daily ISSSTE pension capped at literal `10 × SMG`. -/
def issstePensionDailySmg (dailyWage : Centavos) : Centavos := min dailyWage isssteCapDailySmg

/-- Exact 2026 divergence between `10 UMAs` and `10 SMG` across daily, 30-day monthly,
    360-day annual, and 20-year horizons, plus exact percentage-cut bounds (`62%`–`63%`). -/
theorem issste_2026_cap_divergence :
    isssteCapDailyUma = 117310 ∧
    isssteCapDailySmg = 315040 ∧
    isssteCapDailySmg - isssteCapDailyUma = 197730 ∧
    30 * isssteCapDailyUma = 3519300 ∧
    30 * isssteCapDailySmg = 9451200 ∧
    30 * isssteCapDailySmg - 30 * isssteCapDailyUma = 5931900 ∧
    360 * (isssteCapDailySmg - isssteCapDailyUma) = 71182800 ∧
    7200 * isssteCapDailyUma = 844632000 ∧
    7200 * isssteCapDailySmg = 2268288000 ∧
    7200 * isssteCapDailySmg - 7200 * isssteCapDailyUma = 1423656000 ∧
    (62 * isssteCapDailySmg < 100 * (isssteCapDailySmg - isssteCapDailyUma) ∧
     100 * (isssteCapDailySmg - isssteCapDailyUma) < 63 * isssteCapDailySmg) := by
  decide

/-- Universal structural comparison across all pensionable daily wages `w`:
    no impact at or below `10 UMAs`, strict reduction everywhere above `10 UMAs`,
    and a constant `-$1,977.30/day` (`197730` centavos) gap at or above `10 SMG`. -/
theorem issste_uma_cap_universal_impact :
    ∀ w : Centavos,
      (w ≤ isssteCapDailyUma → issstePensionDailyUma w = issstePensionDailySmg w) ∧
      (isssteCapDailyUma < w → issstePensionDailyUma w < issstePensionDailySmg w) ∧
      (isssteCapDailySmg ≤ w → issstePensionDailySmg w - issstePensionDailyUma w = 197730) := by
  intro w
  refine ⟨?_, ?_, ?_⟩
  · intro hw
    simp only [issstePensionDailyUma, issstePensionDailySmg]
    rw [Nat.min_eq_left hw,
        Nat.min_eq_left (Nat.le_trans hw (by decide : isssteCapDailyUma ≤ isssteCapDailySmg))]
  · intro hw
    simp only [issstePensionDailyUma, issstePensionDailySmg]
    rw [Nat.min_eq_right (Nat.le_of_lt hw)]
    by_cases h2 : w ≤ isssteCapDailySmg
    · rw [Nat.min_eq_left h2]
      exact hw
    · rw [Nat.min_eq_right (Nat.le_of_not_ge h2)]
      decide
  · intro hw
    simp only [issstePensionDailyUma, issstePensionDailySmg]
    rw [Nat.min_eq_right hw,
        Nat.min_eq_right (Nat.le_trans (by decide : isssteCapDailyUma ≤ isssteCapDailySmg) hw)]
    decide

end MxLaw.JurisprudenciaLaboral
