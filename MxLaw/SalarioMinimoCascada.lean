import MxLaw.Params

/-!
# MxLaw.SalarioMinimoCascada

Formal centavo-precision arithmetic model of the statutory cascade triggered when a worker
crosses from exact `1.00 SMG` (salario mínimo general) to `SMG + $0.01`, together with the
UMA-erosion and `2 × SMG` scaling rules across Mexico's tax, labor, social security, and
housing statutes.

## Pinned Statutory Grounding (verbatim from `smg_cascade_statutes.json`)
All definitions and comments are grounded in the consolidated statutory texts:
1. **LISR Art. 93** (SCJN edition `2026-11-13`):
   - `fr. I` (párrafo 1): 100% ISR exemption for minimum-wage workers on overtime up to the LFT
     limit (*"las remuneraciones por concepto de tiempo extraordinario... hasta el límite
     establecido en la legislación laboral, que perciban dichos trabajadores"*); for all other
     workers, 50% exemption capped at 5 units per week (*"Tratándose de los demás trabajadores,
     el 50% de las remuneraciones por concepto de tiempo extraordinario... sin que esta exención
     exceda del equivalente de cinco veces el salario mínimo general... por cada semana de
     servicios"*, converted to 5 UMAs by the 2016 constitutional UMA reform).
   - `penúltimo párrafo`: Previsión social 7-unit cap with anti-cliff floor (*"se limitará cuando
     la suma... exceda de una cantidad equivalente a siete veces el salario mínimo general...
     solamente se considerará como ingreso no sujeto al pago del impuesto un monto hasta de un
     salario mínimo general... Esta limitación en ningún caso deberá dar como resultado que la
     suma... sea inferior a siete veces el salario mínimo general..."*).
2. **LISR Art. 96** (SCJN edition `2026-11-13`, párrafo 1):
   - No ISR withholding for workers earning solely one general minimum wage in the month
     (*"No se efectuará retención a las personas que en el mes únicamente perciban un salario
     mínimo general correspondiente al área geográfica del contribuyente"*).
3. **LFT Art. 90** (SCJN edition `2026-05-14`):
   - Definition of minimum wage as the floor payable in cash for a workday, with annual revision
     never below observed inflation.
4. **LFT Art. 97** vs. **LFT Art. 110** (SCJN edition `2026-05-14`):
   - **Art. 97** (exact SMG protections): prohibits deductions except alimony (`fr. I`), rent
     capped at `10%` (`fr. II`), INFONAVIT loans capped at `20%` and rents at `30%` (`fr. III`),
     and FONACOT credits (`Art. 103 Bis`) capped at `10%` (`fr. IV`).
   - **Art. 110** (above-SMG workers): rent cap rises to `15%` (`fr. II`), INFONAVIT loan/rent
     deductions require free acceptance with **no** statutory percentage ceiling (`fr. III`),
     and FONACOT credits (`Art. 103 Bis`) double to `20%` (`fr. VII`).
5. **LFT Art. 112** (SCJN edition `2026-05-14`):
   - Wage garnishment immunity except court-ordered alimony (`Art. 110 fr. V`).
6. **LFT Arts. 486, 495 & 502** (SCJN edition `2026-05-14`):
   - **Art. 486**: workplace-risk indemnity salary ceiling equal to `2 × SMG` of the applicable
     geographic zone (*"si el salario que percibe el trabajador excede del doble del salario mínimo
     del área geográfica de aplicación... se considerará esa cantidad como salario máximo"*).
   - **Art. 495**: permanent total disability indemnity of `1,095` days of Art. 486 salary.
   - **Art. 502**: workplace death indemnity of `5,000` days of Art. 486 salary.
7. **LSS Arts. 28, 36, 170** (SCJN edition `2026-01-15`) & **LSS Art. 168 fr. II a) / DOF 2020-12-16**:
   - **Art. 28**: SBC floor at `1.00 SMG` of the geographic zone; statutory ceiling (25 UMAs).
   - **Art. 36**: employer pays 100% of the worker's IMSS quota when the worker's daily wage is
     exact minimum wage (*"Corresponde al patrón pagar íntegramente la cuota señalada para los
     trabajadores, en los casos en que éstos perciban como cuota diaria el salario mínimo"*).
   - **Art. 170**: guaranteed pension (*pensión garantizada*) indexed to INPC based on average SBC.
   - **Art. 168**: employer CEAV pension band jump from `3.150%` (Row 1, `1.00 SM`) to UMA-indexed
     rows (`1.01 SM` through `4.01+ UMA`) across the 2023–2030 Transitorio Segundo ramp.
8. **Ley del INFONAVIT Arts. 29, 39 & 44** (SCJN edition `2025-02-21`):
   - **Art. 29 fr. II–III**: `5%` employer housing contribution using LSS Art. 28 SBC bounds, and
     mandatory loan withholding *"conforme a lo previsto en los artículos 97 y 110 de la Ley
     Federal del Trabajo"* (importing the `20%` statutory cap cliff into INFONAVIT payroll).
   - **Art. 39**: annual housing subaccount interest tied to operating surplus.
   - **Art. 44**: prohibition on principal/balance indexation updates for Art. 42 fr. II credits,
     with a 30-year maximum term.

## Disclaimer
This file is a formal arithmetic specification of stated statutory inputs and schedules. It is
NOT legal advice, tax advice, actuarial advice, or payroll compliance advice.
-/

namespace MxLaw.SalarioMinimoCascada

abbrev Centavos := Nat

/-! ## Pinned 2026 Constants (in centavos `Nat`) -/

/-- INEGI 2026 daily UMA: `$117.31/day`. -/
def uma2026 : Centavos := MxLaw.Params.umaDaily2026

/-- INEGI 2026 annual UMA: `$42,794.64/yr` (matching `MxLaw.PensionesLss2030`). -/
def umaAnnual2026 : Centavos := MxLaw.Params.umaAnnual2026

/-- CONASAMI 2026 Zona General SMG: `$315.04/day` (`945120` centavos per 30 days). -/
def smgGeneral2026 : Centavos := MxLaw.Params.smgGeneral2026

/-- CONASAMI 2026 Zona Libre de la Frontera Norte (ZLFN) SMG: `$440.87/day` (`1322610` / 30 days). -/
def smgZlfn2026 : Centavos := MxLaw.Params.smgZlfn2026

/-! ## Part 1 — LISR Art. 93 fr. I: Overtime Tax-Exemption Cliff & 2027–2030 Jornada Interaction -/

/-- Double-paid overtime within the legal cap at `1/8` daily wage per hour (LFT Arts. 67–68). -/
def weeklyOvertimePay (dailyWage hours : Nat) : Centavos :=
  (dailyWage * 2 * hours) / 8

/-- Exempt portion of legal-cap overtime under LISR Art. 93 fr. I:
    - Exact SMG workers (`isExactSmg = true`): `100%` exempt.
    - All other workers (`isExactSmg = false`): `50%` exempt, capped at `5 * uma2026` (`$586.55/wk`). -/
def overtimeExempt (isExactSmg : Bool) (pay : Centavos) : Centavos :=
  if isExactSmg then pay else min (pay / 2) (5 * uma2026)

/-- Taxable portion of legal-cap overtime under LISR Art. 93 fr. I. -/
def overtimeTaxable (isExactSmg : Bool) (pay : Centavos) : Centavos :=
  pay - overtimeExempt isExactSmg pay

/-- Exact SMG workers pay zero ISR on overtime within the legal cap. -/
theorem overtime_smg_fully_exempt (pay : Nat) :
    overtimeTaxable true pay = 0 := by
  unfold overtimeTaxable overtimeExempt
  simp

/-- Universal theorem: for any worker above exact SMG, every overtime payout of at least `2`
    centavos has strictly positive taxable overtime (`overtimeTaxable false pay > 0`). -/
theorem overtime_above_smg_always_taxable (pay : Nat) (hpay : pay ≥ 2) :
    overtimeTaxable false pay > 0 := by
  unfold overtimeTaxable overtimeExempt
  simp only [Bool.false_eq_true, ↓reduceIte]
  have hle : min (pay / 2) (5 * uma2026) ≤ pay / 2 := Nat.min_le_left _ _
  have hsub : pay - pay / 2 ≤ pay - min (pay / 2) (5 * uma2026) := Nat.sub_le_sub_left hle pay
  have hpos : 0 < pay - pay / 2 := by omega
  exact Nat.lt_of_lt_of_le hpos hsub

/-- Exact centavo witnesses at Zona General SMG (`31504`) vs `31505` for both `9 h/wk` (2026–2027
    cap) and `12 h/wk` (2030 Jornada cap): a `$0.01/day` raise flips taxable overtime from `0` to
    `$354.43/wk` (`9 h`) or `$472.58/wk` (`12 h`). -/
theorem overtime_cliff_general_9h_and_12h :
    (weeklyOvertimePay smgGeneral2026 9 = 70884 ∧
     overtimeTaxable true (weeklyOvertimePay smgGeneral2026 9) = 0 ∧
     weeklyOvertimePay (smgGeneral2026 + 1) 9 = 70886 ∧
     overtimeExempt false (weeklyOvertimePay (smgGeneral2026 + 1) 9) = 35443 ∧
     overtimeTaxable false (weeklyOvertimePay (smgGeneral2026 + 1) 9) = 35443 ∧
     overtimeTaxable false (weeklyOvertimePay (smgGeneral2026 + 1) 9) > 0) ∧
    (weeklyOvertimePay smgGeneral2026 12 = 94512 ∧
     overtimeTaxable true (weeklyOvertimePay smgGeneral2026 12) = 0 ∧
     weeklyOvertimePay (smgGeneral2026 + 1) 12 = 94515 ∧
     overtimeExempt false (weeklyOvertimePay (smgGeneral2026 + 1) 12) = 47257 ∧
     overtimeTaxable false (weeklyOvertimePay (smgGeneral2026 + 1) 12) = 47258 ∧
     overtimeTaxable false (weeklyOvertimePay (smgGeneral2026 + 1) 12) > 0) := by
  decide

/-- At ZLFN SMG (`44087`) vs `44088` under the `12 h/wk` 2030 Jornada cap, a `$0.01/day` raise
    triggers BOTH the `100% → 50%` cliff AND the `5-UMA` weekly cap (`58655` centavos), leaving
    `73609` centavos (`> 55%` of `132264`) taxable. -/
theorem overtime_cliff_zlfn_hits_5uma_cap_in_2030 :
    weeklyOvertimePay smgZlfn2026 12 = 132261 ∧
    overtimeTaxable true (weeklyOvertimePay smgZlfn2026 12) = 0 ∧
    weeklyOvertimePay (smgZlfn2026 + 1) 12 = 132264 ∧
    weeklyOvertimePay (smgZlfn2026 + 1) 12 / 2 = 66132 ∧
    5 * uma2026 = 58655 ∧
    weeklyOvertimePay (smgZlfn2026 + 1) 12 / 2 > 5 * uma2026 ∧
    overtimeExempt false (weeklyOvertimePay (smgZlfn2026 + 1) 12) = 58655 ∧
    overtimeTaxable false (weeklyOvertimePay (smgZlfn2026 + 1) 12) = 73609 ∧
    100 * overtimeTaxable false (weeklyOvertimePay (smgZlfn2026 + 1) 12) >
      55 * weeklyOvertimePay (smgZlfn2026 + 1) 12 := by
  decide

/-! ## Part 2 — LFT Art. 97 vs. Art. 110: Payroll-Deduction Ceiling Jumps -/

/-- Maximum FONACOT credit deduction percentage (LFT Art. 97 fr. IV vs. Art. 110 fr. VII). -/
def maxFonacotPct (isExactSmg : Bool) : Nat :=
  if isExactSmg then 10 else 20

/-- Maximum employer-provided rent deduction percentage (LFT Art. 97 fr. II vs. Art. 110 fr. II). -/
def maxRentPct (isExactSmg : Bool) : Nat :=
  if isExactSmg then 10 else 15

/-- Statutory INFONAVIT loan deduction percentage ceiling (LFT Art. 97 fr. III `20%` vs.
    Art. 110 fr. III `none`; imported into Ley del INFONAVIT Art. 29 fr. III). -/
def infonavitLoanPctCap (isExactSmg : Bool) : Option Nat :=
  if isExactSmg then some 20 else none

/-- Maximum monthly FONACOT payroll deduction in centavos (`monthlyWage * pct / 100`). -/
def maxFonacotMonthly (isExactSmg : Bool) (monthlyWage : Centavos) : Centavos :=
  (monthlyWage * maxFonacotPct isExactSmg) / 100

/-- Crossing exact 30-day SMG by `+$0.01` doubles the monthly FONACOT deduction cap in both
    General (`94512 → 189024`) and ZLFN (`132261 → 264522`), and `2 * cap_smg ≤ cap_above`
    holds universally for every monthly wage `w`. -/
theorem fonacot_cap_doubles_above_smg :
    (maxFonacotMonthly true 945120 = 94512 ∧
     maxFonacotMonthly false 945121 = 189024 ∧
     maxFonacotMonthly false 945121 = 2 * maxFonacotMonthly true 945120) ∧
    (maxFonacotMonthly true 1322610 = 132261 ∧
     maxFonacotMonthly false 1322611 = 264522 ∧
     maxFonacotMonthly false 1322611 = 2 * maxFonacotMonthly true 1322610) ∧
    (∀ w : Nat, 2 * maxFonacotMonthly true w ≤ maxFonacotMonthly false w) ∧
    (∀ w : Nat, w ≥ 100 → maxFonacotMonthly false w ≥ 2 * maxFonacotMonthly true w - 1) := by
  refine ⟨by decide, by decide, ?_, ?_⟩
  · intro w
    unfold maxFonacotMonthly maxFonacotPct
    simp only [↓reduceIte, Bool.false_eq_true]
    have hmul : (2 * (w * 10 / 100)) * 100 ≤ w * 20 := by
      have hdiv : (w * 10 / 100) * 100 ≤ w * 10 := Nat.div_mul_le_self (w * 10) 100
      omega
    exact (Nat.le_div_iff_mul_le (by decide : 0 < 100)).mpr hmul
  · intro w _
    unfold maxFonacotMonthly maxFonacotPct
    simp only [↓reduceIte, Bool.false_eq_true]
    have hmul : (2 * (w * 10 / 100)) * 100 ≤ w * 20 := by
      have hdiv : (w * 10 / 100) * 100 ≤ w * 10 := Nat.div_mul_le_self (w * 10) 100
      omega
    have hle : 2 * (w * 10 / 100) ≤ w * 20 / 100 :=
      (Nat.le_div_iff_mul_le (by decide : 0 < 100)).mpr hmul
    exact Nat.le_trans (Nat.sub_le _ 1) hle

/-- Above SMG, the statutory rent deduction cap jumps `10% → 15%` and the statutory `20%`
    INFONAVIT loan cap disappears (`some 20 → none`). -/
theorem rent_and_infonavit_caps_relax_above_smg :
    maxRentPct true = 10 ∧
    maxRentPct false = 15 ∧
    maxRentPct true < maxRentPct false ∧
    infonavitLoanPctCap true = some 20 ∧
    infonavitLoanPctCap false = none ∧
    infonavitLoanPctCap true ≠ infonavitLoanPctCap false := by
  decide

/-! ## Part 3 — LISR Art. 93 Penúltimo Párrafo: Previsión Social Anti-Cliff Guard vs. UMA Erosion -/

/-- Previsión social exemption under LISR Art. 93 penúltimo párrafo:
    - If `salary + prev ≤ cap7`, the entire `prev` is exempt.
    - Otherwise, exempt amount is capped at `cap1` (1 annual unit), EXCEPT that `salary + exempt`
      shall never fall below `cap7` (and never exceeds `prev`). -/
def previsionSocialExempt (cap7 cap1 salary prev : Nat) : Nat :=
  if salary + prev ≤ cap7 then prev
  else min prev (max cap1 (cap7 - salary))

/-- Universal monotonicity theorem: Congress's floor clause in LISR Art. 93 penúltimo párrafo
    mathematically prevents an `error de salto` cliff (`s₁ ≤ s₂ → s₁ + exempt(s₁) ≤ s₂ + exempt(s₂)`). -/
theorem prevision_social_floor_prevents_cliff :
    ∀ cap7 cap1 s₁ s₂ prev : Nat,
      cap1 ≤ cap7 →
      s₁ ≤ s₂ →
      s₁ + previsionSocialExempt cap7 cap1 s₁ prev ≤
        s₂ + previsionSocialExempt cap7 cap1 s₂ prev := by
  intro cap7 cap1 s₁ s₂ prev _ hle
  unfold previsionSocialExempt
  split <;> split <;> omega

/-- 2026 UMA desindexación compresses the LISR Art. 93 `7-unit` previsión social ceiling from
    `$804,927.20/yr` to `$299,562.48/yr` (`-$505,364.72/yr`, `>62%`) in Zona General and from
    `$1,126,422.85/yr` to `$299,562.48/yr` (`-$826,860.37/yr`, `>73%`) in ZLFN. -/
theorem prevision_social_uma_erosion_2026 :
    let cap7Uma := 7 * umaAnnual2026
    let cap7Gen := 7 * 365 * smgGeneral2026
    let cap7Zlfn := 7 * 365 * smgZlfn2026
    cap7Uma = 29956248 ∧
    cap7Gen = 80492720 ∧
    cap7Zlfn = 112642285 ∧
    cap7Gen - cap7Uma = 50536472 ∧
    100 * (cap7Gen - cap7Uma) > 62 * cap7Gen ∧
    cap7Zlfn - cap7Uma = 82686037 ∧
    100 * (cap7Zlfn - cap7Uma) > 73 * cap7Zlfn := by
  decide

/-! ## Part 4 — LFT Arts. 486, 495 & 502: Workplace-Injury & Death Indemnities (`2 × SMG`) -/

/-- LFT Art. 486 capped daily salary base: `min dailyWage (2 * smg)`. -/
def art486Base (smg dailyWage : Nat) : Centavos :=
  min dailyWage (2 * smg)

/-- LFT Art. 502 death indemnity: `5,000` days of Art. 486 capped salary. -/
def deathIndemnity (smg dailyWage : Nat) : Centavos :=
  5000 * art486Base smg dailyWage

/-- LFT Art. 495 permanent total disability indemnity: `1,095` days of Art. 486 capped salary. -/
def permanentTotalDisabilityIndemnity (smg dailyWage : Nat) : Centavos :=
  1095 * art486Base smg dailyWage

/-- 2026 statutory maximum workplace-death and permanent-total-disability indemnities scale
    linearly with `2 × SMG`, producing a `$1,258,300.00` death indemnity gap and `$275,567.70`
    permanent-total-disability gap between Zona General and ZLFN. -/
theorem workplace_death_indemnity_2026_general_vs_zlfn :
    deathIndemnity smgGeneral2026 (2 * smgGeneral2026) = 315040000 ∧
    deathIndemnity smgZlfn2026 (2 * smgZlfn2026) = 440870000 ∧
    deathIndemnity smgZlfn2026 (2 * smgZlfn2026) -
      deathIndemnity smgGeneral2026 (2 * smgGeneral2026) = 125830000 ∧
    permanentTotalDisabilityIndemnity smgGeneral2026 (2 * smgGeneral2026) = 68993760 ∧
    permanentTotalDisabilityIndemnity smgZlfn2026 (2 * smgZlfn2026) = 96550530 ∧
    permanentTotalDisabilityIndemnity smgZlfn2026 (2 * smgZlfn2026) -
      permanentTotalDisabilityIndemnity smgGeneral2026 (2 * smgGeneral2026) = 27556770 ∧
    (∀ w : Nat, 2 * smgZlfn2026 ≤ w →
      deathIndemnity smgGeneral2026 w = 315040000 ∧
      deathIndemnity smgZlfn2026 w = 440870000 ∧
      permanentTotalDisabilityIndemnity smgGeneral2026 w = 68993760 ∧
      permanentTotalDisabilityIndemnity smgZlfn2026 w = 96550530) := by
  refine ⟨by decide, by decide, by decide, by decide, by decide, by decide, ?_⟩
  intro w hw
  have hw' : 2 * 44087 ≤ w := hw
  unfold deathIndemnity permanentTotalDisabilityIndemnity art486Base smgGeneral2026 smgZlfn2026
  have h1 : min w (2 * 31504) = 2 * 31504 := Nat.min_eq_right (by omega)
  have h2 : min w (2 * 44087) = 2 * 44087 := Nat.min_eq_right (by omega)
  rw [h1, h2]
  decide

/-- Universal monotonicity: higher geographic SMG yields monotonically non-decreasing LFT
    Art. 502 death indemnity for every daily wage `w`. -/
theorem art486_scales_monotone_in_smg :
    ∀ smg₁ smg₂ w : Nat, smg₁ ≤ smg₂ → deathIndemnity smg₁ w ≤ deathIndemnity smg₂ w := by
  intro smg₁ smg₂ w hle
  unfold deathIndemnity art486Base
  exact Nat.mul_le_mul_left 5000 (by omega)

/-! ## Part 5 — Master Bundle: The `$0.01` SMG Quadruple Shock (2026) -/

/-- Self-contained Year-1 LFT SBC integration factor (`1.0493`, matching `MxLaw.ImssNomina2026`
    and `MxLaw.PensionesLss2030`). -/
def factorYr1Bps : Nat := 10493

/-- LSS Art. 36 worker monthly IMSS quota (30-day basis, matching `MxLaw.ImssNomina2026`):
    exact SMG workers (`isExactSmg = true`) pay `0` (employer absorbs 100%); above SMG, worker
    pays `2.375%` of capped SBC plus `0.400%` of excess over `3 UMAs`. -/
def lss36WorkerImss30 (isExactSmg : Bool) (monthlyGross : Centavos) : Centavos :=
  if isExactSmg then 0
  else
    let sbc := min ((monthlyGross * factorYr1Bps) / 10000) (30 * 25 * uma2026)
    let threeUma30 := 30 * 3 * uma2026
    (sbc * 2375) / 100000 + ((sbc - threeUma30) * 400) / 100000

/-- Net 30-day pay after worker IMSS deduction (note: in `MxLaw.ImssNomina2026`, monthly ISR
    with Subsidio al Empleo is `13365` centavos on both `945120` and `945121`, cancelling out). -/
def netPayAfterImss30 (isExactSmg : Bool) (monthlyGross : Centavos) : Centavos :=
  monthlyGross - lss36WorkerImss30 isExactSmg monthlyGross

/-- LSS Art. 168 fr. II a) + Transitorio Segundo employer CEAV rate (per 100,000) for Band 0
    (`1.00 SM`), Band 4 (`2.51–3.00 UMA`), and Band 6 (`3.51–4.00 UMA`) in 2026 and 2030. -/
def ceavRate100k (is2030 : Bool) (isExactSmg : Bool) (sbcDaily : Centavos) : Nat :=
  if isExactSmg then 3150
  else if sbcDaily ≤ (uma2026 * 300) / 100 then
    if is2030 then 8902 else 6026
  else if sbcDaily ≤ (uma2026 * 400) / 100 then
    if is2030 then 10077 else 6613
  else
    if is2030 then 11875 else 7513

/-- Employer 30-day CEAV pension contribution in centavos (`30 * sbcDaily * rate / 100000`). -/
def lss168EmployerCeav30 (is2030 : Bool) (isExactSmg : Bool) (dailyWage : Centavos) : Centavos :=
  let sbcDaily := (dailyWage * factorYr1Bps) / 10000
  (30 * sbcDaily * ceavRate100k is2030 isExactSmg sbcDaily) / 100000

/-- Master bundle theorem: crossing from `1.00 SMG` to `SMG + $0.01` simultaneously triggers
    four distinct statutory shocks across social security, pensions, income tax, and payroll caps:
    1. **LSS Art. 36**: Worker monthly IMSS exemption vanishes (`-$235.52` net pay drop at General).
    2. **LSS Art. 168**: Employer CEAV jumps `+$285.24/mo` (2026) / `+$570.46/mo` (2030) at General,
       and `+$480.62/mo` (2026) / `+$961.36/mo` (2030) at ZLFN.
    3. **LISR Art. 93 fr. I**: Overtime exemption drops from `100%` to `min(50%, 5 UMAs)` (`$0` →
       `$354.43/wk` at General 9h, `$0` → `$472.58/wk` at General 12h, `$0` → `$736.09/wk` at
       ZLFN 12h hitting the `$586.55/wk` 5-UMA ceiling).
    4. **LFT Art. 97 vs. 110**: FONACOT deduction cap doubles (`$945.12 → $1,890.24` General;
       `$1,322.61 → $2,645.22` ZLFN), rent cap jumps `10% → 15%`, and INFONAVIT `20%` statutory
       ceiling disappears (`some 20 → none`). -/
theorem smg_plus_one_cent_quadruple_shock_2026 :
    -- 1. LSS Art. 36 worker IMSS cliff (-$235.52 net pay drop)
    (lss36WorkerImss30 true 945120 = 0 ∧
     lss36WorkerImss30 false 945121 = 23553 ∧
     netPayAfterImss30 true 945120 - netPayAfterImss30 false 945121 = 23552) ∧
    -- 2. LSS Art. 168 employer CEAV pension cliff (2026 & 2030, General & ZLFN)
    (lss168EmployerCeav30 false false (smgGeneral2026 + 1) -
       lss168EmployerCeav30 false true smgGeneral2026 = 28524 ∧
     lss168EmployerCeav30 true false (smgGeneral2026 + 1) -
       lss168EmployerCeav30 true true smgGeneral2026 = 57046 ∧
     lss168EmployerCeav30 false false (smgZlfn2026 + 1) -
       lss168EmployerCeav30 false true smgZlfn2026 = 48062 ∧
     lss168EmployerCeav30 true false (smgZlfn2026 + 1) -
       lss168EmployerCeav30 true true smgZlfn2026 = 96136) ∧
    -- 3. LISR Art. 93 fr. I overtime exemption cliff
    (overtimeTaxable true (weeklyOvertimePay smgGeneral2026 9) = 0 ∧
     overtimeTaxable false (weeklyOvertimePay (smgGeneral2026 + 1) 9) = 35443 ∧
     overtimeTaxable true (weeklyOvertimePay smgGeneral2026 12) = 0 ∧
     overtimeTaxable false (weeklyOvertimePay (smgGeneral2026 + 1) 12) = 47258 ∧
     overtimeTaxable true (weeklyOvertimePay smgZlfn2026 12) = 0 ∧
     overtimeTaxable false (weeklyOvertimePay (smgZlfn2026 + 1) 12) = 73609) ∧
    -- 4. LFT Art. 97 vs. 110 payroll deduction ceiling jumps
    (maxFonacotMonthly true 945120 = 94512 ∧
     maxFonacotMonthly false 945121 = 189024 ∧
     maxFonacotMonthly true 1322610 = 132261 ∧
     maxFonacotMonthly false 1322611 = 264522 ∧
     maxRentPct true = 10 ∧ maxRentPct false = 15 ∧
     infonavitLoanPctCap true = some 20 ∧ infonavitLoanPctCap false = none) := by
  decide

end MxLaw.SalarioMinimoCascada
