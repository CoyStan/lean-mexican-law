import MxLaw.Params

/-!
# MxLaw.PensionesLss2030

Formal centavo-precision model of employer Cesantía en Edad Avanzada y Vejez (CEAV)
pension contributions under LSS Art. 168 fr. II inc. a) & fr. IV and Transitorio Segundo
of the reform published in the Diario Oficial de la Federación (DOF `2020-12-16`,
2023–2030 gradual employer CEAV rate ramp), together with the personal deductions ceiling
under LISR Art. 151 último párrafo (`min(5 UMAs anuales, 15% total income)`).

## Official 2026 Pinned Inputs (in centavos unless noted)
- INEGI 2026 daily UMA: `11731` (`$117.31` MXN)
- INEGI 2026 annual UMA: `4279464` (`$42,794.64` MXN)
- CONASAMI 2026 SMG General: `31504` (`$315.04` MXN)
- CONASAMI 2026 SMG Zona Libre de la Frontera Norte (ZLFN): `44087` (`$440.87` MXN)
- LFT Year-1 minimum SBC integration factor: `10493` (`1.0493`, from 15 days aguinaldo
  and 12 days vacation at 25% prima vacacional)

## Disclaimer
This file is a formal arithmetic specification of stated statutory inputs and rate
schedules. It is NOT legal advice, actuarial advice, tax advice, or payroll compliance
advice, and does not determine legal applicability or validate any person's facts.
-/

namespace MxLaw.PensionesLss2030

abbrev Centavos := Nat

def umaDaily2026 : Centavos := MxLaw.Params.umaDaily2026
def umaAnnual2026 : Centavos := MxLaw.Params.umaAnnual2026
def smgGeneral2026 : Centavos := MxLaw.Params.smgGeneral2026
def smgZlfn2026 : Centavos := MxLaw.Params.smgZlfn2026
def factorYr1 : Nat := 10493              -- 1.0493 (Year-1 LFT SBC integration factor)

def umaMultiple (multPct : Nat) : Centavos := (umaDaily2026 * multPct) / 100
-- 150 -> 17596, 200 -> 23462, 250 -> 29327, 300 -> 35193, 350 -> 41058, 400 -> 46924

inductive CeavYear where
  | y2026
  | y2030
  deriving Repr, DecidableEq

/-- Employer CEAV rate in 1/1000 of a percent (i.e. per 100,000; e.g. 3150 = 3.150%, 11875 = 11.875%)
    for band index `0..7` corresponding to LSS Art. 168 fr. II a) rows 1..8. -/
def bandRate100k (yr : CeavYear) (band : Nat) : Nat :=
  match yr, band with
  | .y2026, 0 => 3150   | .y2030, 0 => 3150    -- 1.00 SM
  | .y2026, 1 => 3676   | .y2030, 1 => 4202    -- 1.01 SM a 1.50 UMA
  | .y2026, 2 => 4851   | .y2030, 2 => 6552    -- 1.51 a 2.00 UMA
  | .y2026, 3 => 5556   | .y2030, 3 => 7962    -- 2.01 a 2.50 UMA
  | .y2026, 4 => 6026   | .y2030, 4 => 8902    -- 2.51 a 3.00 UMA
  | .y2026, 5 => 6361   | .y2030, 5 => 9573    -- 3.01 a 3.50 UMA
  | .y2026, 6 => 6613   | .y2030, 6 => 10077   -- 3.51 a 4.00 UMA
  | .y2026, _ => 7513   | .y2030, _ => 11875   -- 4.01 UMA en adelante

/-- Statutory band index for a daily integrated SBC `sbcDaily` given whether the worker earns
    exactly `1.00 SM` (`isExactMinWage = true` -> Band 0; otherwise placed by UMA upper thresholds). -/
def ceavBand (isExactMinWage : Bool) (sbcDaily : Centavos) : Nat :=
  if isExactMinWage then 0
  else if sbcDaily ≤ umaMultiple 150 then 1
  else if sbcDaily ≤ umaMultiple 200 then 2
  else if sbcDaily ≤ umaMultiple 250 then 3
  else if sbcDaily ≤ umaMultiple 300 then 4
  else if sbcDaily ≤ umaMultiple 350 then 5
  else if sbcDaily ≤ umaMultiple 400 then 6
  else 7

/-- Employer 30-day CEAV contribution in centavos (`30 * sbcDaily * rate / 100000`). -/
def employerCeav30 (yr : CeavYear) (isExactMinWage : Bool) (sbcDaily : Centavos) : Centavos :=
  (30 * sbcDaily * bandRate100k yr (ceavBand isExactMinWage sbcDaily)) / 100000

def integratedSbc (dailyWage : Centavos) : Centavos :=
  (dailyWage * factorYr1) / 10000

def sbcGen0 : Centavos := integratedSbc smgGeneral2026
def sbcGen1 : Centavos := integratedSbc (smgGeneral2026 + 1)
def sbcZlfn0 : Centavos := integratedSbc smgZlfn2026
def sbcZlfn1 : Centavos := integratedSbc (smgZlfn2026 + 1)

def lisr151UmaCap : Centavos := 5 * umaAnnual2026            -- 21397320 ($213,973.20)
def lisr151Smg365Cap : Centavos := 5 * 365 * smgGeneral2026  -- 57494800 ($574,948.00)
def lisr151CrossoverIncome : Centavos := 142648800           -- $1,426,488.00/yr ($118,874.00/mo)

def lisr151MaxDeduction (annualIncome : Centavos) : Centavos :=
  min lisr151UmaCap ((15 * annualIncome) / 100)

/-- Theorem 1: In 2026 under SMG General, statutory Row 2 `[1.01 SM, 1.50 UMA]` is inverted
    and empty (`17596 < 31819`), and no full-time worker earning at or above `smgGeneral2026`
    can land in statutory Rows 2, 3, or 4 (`band ∈ {1, 2, 3}`). -/
theorem lss168_dead_bands_general_2026 :
    umaMultiple 150 < (smgGeneral2026 * 101) / 100 ∧
    (∀ sbc : Nat, ¬ ((smgGeneral2026 * 101) / 100 ≤ sbc ∧ sbc ≤ umaMultiple 150)) ∧
    (∀ sbc : Nat, smgGeneral2026 ≤ sbc → 4 ≤ ceavBand false sbc) := by
  refine ⟨by decide, ?_, ?_⟩
  · intro sbc ⟨hlo, hhi⟩
    have hlt : umaMultiple 150 < (smgGeneral2026 * 101) / 100 := by decide
    exact Nat.not_le_of_gt hlt (Nat.le_trans hlo hhi)
  · intro sbc hsbc
    unfold ceavBand umaMultiple umaDaily2026 smgGeneral2026 MxLaw.Params.umaDaily2026 MxLaw.Params.smgGeneral2026 at *
    dsimp only [Centavos] at *
    simp only [Bool.false_eq_true, ↓reduceIte]
    split
    · omega
    · split
      · omega
      · split
        · omega
        · split
          · omega
          · split
            · omega
            · split <;> omega

/-- Theorem 2: In 2026 under SMG ZLFN (`$440.87`), five statutory bands (`band ∈ {1, 2, 3, 4, 5}`,
    Rows 2–6) are unreachable for every full-time worker earning at or above `smgZlfn2026`. -/
theorem lss168_dead_bands_zlfn_2026 :
    ∀ sbc : Nat, smgZlfn2026 ≤ sbc → 6 ≤ ceavBand false sbc := by
  intro sbc hsbc
  unfold ceavBand umaMultiple umaDaily2026 smgZlfn2026 MxLaw.Params.umaDaily2026 MxLaw.Params.smgZlfn2026 at *
  dsimp only [Centavos] at *
  simp only [Bool.false_eq_true, ↓reduceIte]
  split
  · omega
  · split
    · omega
    · split
      · omega
      · split
        · omega
        · split
          · omega
          · split <;> omega

/-- Theorem 3: Crossing from exact `1.00 SM` to `SM + $0.01` creates a massive employer CEAV
    cliff in both 2026 and 2030 under both SMG General and SMG ZLFN. -/
theorem lss168_smg_employer_cliff_2026_and_2030 :
    (sbcGen0 = 33057 ∧ sbcGen1 = 33058 ∧ ceavBand false sbcGen1 = 4) ∧
    (sbcZlfn0 = 46260 ∧ sbcZlfn1 = 46261 ∧ ceavBand false sbcZlfn1 = 6) ∧
    (employerCeav30 .y2026 true sbcGen0 = 31238 ∧
     employerCeav30 .y2026 false sbcGen1 = 59762 ∧
     employerCeav30 .y2026 false sbcGen1 - employerCeav30 .y2026 true sbcGen0 = 28524) ∧
    (employerCeav30 .y2030 true sbcGen0 = 31238 ∧
     employerCeav30 .y2030 false sbcGen1 = 88284 ∧
     employerCeav30 .y2030 false sbcGen1 - employerCeav30 .y2030 true sbcGen0 = 57046) ∧
    (employerCeav30 .y2026 true sbcZlfn0 = 43715 ∧
     employerCeav30 .y2026 false sbcZlfn1 = 91777 ∧
     employerCeav30 .y2026 false sbcZlfn1 - employerCeav30 .y2026 true sbcZlfn0 = 48062) ∧
    (employerCeav30 .y2030 true sbcZlfn0 = 43715 ∧
     employerCeav30 .y2030 false sbcZlfn1 = 139851 ∧
     employerCeav30 .y2030 false sbcZlfn1 - employerCeav30 .y2030 true sbcZlfn0 = 96136) := by
  decide

/-- Theorem 4: Crossing the `4.00 UMA` threshold (`46924` → `46925` centavos/day, Band 6 → Band 7)
    produces a `$126.72/mo` cliff in 2026 and a `$253.15/mo` cliff in 2030. -/
theorem lss168_4_uma_cliff_2026_and_2030 :
    (umaMultiple 400 = 46924 ∧ ceavBand false 46924 = 6 ∧ ceavBand false 46925 = 7) ∧
    (employerCeav30 .y2026 false 46924 = 93092 ∧
     employerCeav30 .y2026 false 46925 = 105764 ∧
     employerCeav30 .y2026 false 46925 - employerCeav30 .y2026 false 46924 = 12672) ∧
    (employerCeav30 .y2030 false 46924 = 141855 ∧
     employerCeav30 .y2030 false 46925 = 167170 ∧
     employerCeav30 .y2030 false 46925 - employerCeav30 .y2030 false 46924 = 25315) := by
  decide

/-- Theorem 5: Employer CEAV rates are strictly increasing across bands `0..7` in both 2026 and
    2030, and monotonically non-decreasing from 2026 to 2030 (strictly increasing for bands `1..7`). -/
theorem lss168_rates_strictly_increasing_across_bands :
    (∀ yr : CeavYear, ∀ b : Nat, b < 7 → bandRate100k yr b < bandRate100k yr (b + 1)) ∧
    (∀ b : Nat, b ≤ 7 → bandRate100k .y2026 b ≤ bandRate100k .y2030 b) ∧
    (∀ b : Nat, 1 ≤ b → b ≤ 7 → bandRate100k .y2026 b < bandRate100k .y2030 b) := by
  refine ⟨?_, ?_, ?_⟩
  · intro yr b hb
    cases yr <;> rcases b with _ | _ | _ | _ | _ | _ | _ | b <;> first | decide | omega
  · intro b hb
    rcases b with _ | _ | _ | _ | _ | _ | _ | _ | b <;> first | decide | omega
  · intro b hb1 hb7
    rcases b with _ | _ | _ | _ | _ | _ | _ | _ | b <;> first | decide | omega

/-- Theorem 6: Under LISR Art. 151 último párrafo, switching the 5-unit cap from SMG to UMA
    erodes the personal deduction ceiling by `$360,974.80/yr` in 2026, and the dual cap
    `min(5 UMAs anuales, 15% income)` freezes identically at `$213,973.20` for every annual
    income at or above `$1,426,488.00`. -/
theorem lisr151_deduction_cap_crossover_and_erosion :
    (lisr151UmaCap = 21397320 ∧
     lisr151Smg365Cap = 57494800 ∧
     lisr151Smg365Cap - lisr151UmaCap = 36097480) ∧
    (∀ y : Centavos, y ≤ lisr151CrossoverIncome → lisr151MaxDeduction y = (15 * y) / 100) ∧
    (∀ y : Centavos, lisr151CrossoverIncome ≤ y → lisr151MaxDeduction y = lisr151UmaCap) := by
  refine ⟨by decide, ?_, ?_⟩
  · intro y hy
    unfold lisr151MaxDeduction lisr151UmaCap umaAnnual2026 lisr151CrossoverIncome at *
    have h1 : (15 * y) / 100 ≤ (15 * 142648800) / 100 :=
      Nat.div_le_div_right (Nat.mul_le_mul_left 15 hy)
    exact Nat.min_eq_right (Nat.le_trans h1 (by decide))
  · intro y hy
    unfold lisr151MaxDeduction lisr151UmaCap umaAnnual2026 lisr151CrossoverIncome at *
    have h1 : (15 * 142648800) / 100 ≤ (15 * y) / 100 :=
      Nat.div_le_div_right (Nat.mul_le_mul_left 15 hy)
    exact Nat.min_eq_left (Nat.le_trans (by decide) h1)

end MxLaw.PensionesLss2030
