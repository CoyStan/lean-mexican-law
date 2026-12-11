import MxLaw.IsrTarifas
import MxLaw.Params

/-!
# MxLaw.ImssNomina2026

Formal centavo model of 2026 worker IMSS quotas under LSS Arts. 25, 28, 36, 106, 107, 147,
and 168, combined with monthly ISR and Subsidio al Empleo from `MxLaw.IsrTarifas` (RMF 2026
Anexo 8 and the 2026 Subsidio decree). UMA 2026 is `$117.31` daily effective 2026-02-01;
the 2026 general minimum wage is `$315.04` daily effective 2026-01-01. The first-year LFT
Arts. 76, 80, 87 integration factor is modeled as `1.0493`.

This is a formalization of stated inputs and arithmetic, not legal, payroll, tax, or compliance
advice. It does not determine legal applicability or validate a person's payroll facts.
-/

namespace MxLaw.ImssNomina2026

open MxLaw.IsrTarifas

abbrev Centavos := MxLaw.IsrTarifas.Centavos
abbrev Ppm10 := Nat

def umaDaily2026 : Centavos := MxLaw.Params.umaDaily2026
def threeUmaDaily2026 : Centavos := 3 * umaDaily2026
def cap25UmaDaily2026 : Centavos := 25 * umaDaily2026
def smgDaily2026 : Centavos := MxLaw.Params.smgGeneral2026
def monthDays : Nat := 30
def smgMonthly30 : Centavos := monthDays * smgDaily2026
def minIntegrationFactorBps : Nat := 10493

def emWorkerRate : Ppm10 := 250
def gmPensionWorkerRate : Ppm10 := 375
def ivWorkerRate : Ppm10 := 625
def cesantiaVejezWorkerRate : Ppm10 := 1125
def baseWorkerRate : Nat := emWorkerRate + gmPensionWorkerRate + ivWorkerRate + cesantiaVejezWorkerRate
def excess3UmaWorkerRate : Ppm10 := 400
def maxWorkerRate : Nat := baseWorkerRate + excess3UmaWorkerRate

def sbcDaily (dailyWage : Centavos) : Centavos :=
  dailyWage * minIntegrationFactorBps / 10000

def cappedSbcDaily (dailyWage : Centavos) : Centavos :=
  min (sbcDaily dailyWage) cap25UmaDaily2026

def workerImss30 (dailyWage : Centavos) : Centavos :=
  if dailyWage ≤ smgDaily2026 then 0 else
    (cappedSbcDaily dailyWage * monthDays * baseWorkerRate) / 100000 +
    ((cappedSbcDaily dailyWage - threeUmaDaily2026) * monthDays * excess3UmaWorkerRate) / 100000

def realNetPay30 (dailyWage : Centavos) : Centavos :=
  dailyWage * monthDays - netIsrWithSubsidy (dailyWage * monthDays) - workerImss30 dailyWage

def sbcMonthly (g : Centavos) : Centavos :=
  min (g * minIntegrationFactorBps / 10000) (monthDays * cap25UmaDaily2026)

def threeUmaMonthly30 : Centavos := monthDays * threeUmaDaily2026

def workerImssMonthlyFromGross (g : Centavos) : Centavos :=
  if g ≤ smgMonthly30 then 0 else
    (sbcMonthly g * baseWorkerRate) / 100000 +
    ((sbcMonthly g - threeUmaMonthly30) * excess3UmaWorkerRate) / 100000

def maxWorkerImss30 : Centavos :=
  (monthDays * cap25UmaDaily2026 * baseWorkerRate) / 100000 +
    ((monthDays * cap25UmaDaily2026 - threeUmaMonthly30) * excess3UmaWorkerRate) / 100000

def realNetPayMonthly (g : Centavos) : Centavos :=
  g - netIsrWithSubsidy g - workerImssMonthlyFromGross g

theorem worker_rate_sum :
    250 + 375 + 625 + 1125 = 2375 ∧ 2375 + 400 = 2775 := by decide

theorem maxWorkerImss30_eq : maxWorkerImss30 = 239927 := by decide

theorem sbcMonthly_le_cap (g : Nat) :
    sbcMonthly g ≤ monthDays * cap25UmaDaily2026 := by
  exact Nat.min_le_right _ _

theorem sbcMonthly_at_cap {g : Nat} (hg : 8384876 ≤ g) :
    sbcMonthly g = monthDays * cap25UmaDaily2026 := by
  unfold sbcMonthly minIntegrationFactorBps monthDays cap25UmaDaily2026 umaDaily2026
  have h : 30 * (25 * 11731) ≤ g * 10493 / 10000 := by omega
  exact Nat.min_eq_right h

/-- Universal ceiling: worker IMSS never exceeds `maxWorkerImss30` ($2,399.27) or gross income. -/
theorem worker_imss_le_gross (g : Nat) :
    workerImssMonthlyFromGross g ≤ g ∧ workerImssMonthlyFromGross g ≤ maxWorkerImss30 := by
  unfold workerImssMonthlyFromGross maxWorkerImss30
  by_cases hsmg : g ≤ smgMonthly30
  · simp [hsmg]
  · simp only [hsmg, ↓reduceIte]
    have hcap := sbcMonthly_le_cap g
    have h1 : sbcMonthly g * baseWorkerRate / 100000 ≤
        monthDays * cap25UmaDaily2026 * baseWorkerRate / 100000 :=
      Nat.div_le_div_right (Nat.mul_le_mul_right _ hcap)
    have h2 : (sbcMonthly g - threeUmaMonthly30) * excess3UmaWorkerRate / 100000 ≤
        (monthDays * cap25UmaDaily2026 - threeUmaMonthly30) * excess3UmaWorkerRate / 100000 :=
      Nat.div_le_div_right (Nat.mul_le_mul_right _ (Nat.sub_le_sub_right hcap _))
    have hmax : sbcMonthly g * baseWorkerRate / 100000 +
        (sbcMonthly g - threeUmaMonthly30) * excess3UmaWorkerRate / 100000 ≤
        monthDays * cap25UmaDaily2026 * baseWorkerRate / 100000 +
        (monthDays * cap25UmaDaily2026 - threeUmaMonthly30) * excess3UmaWorkerRate / 100000 :=
      Nat.add_le_add h1 h2
    have hconst : monthDays * cap25UmaDaily2026 * baseWorkerRate / 100000 +
        (monthDays * cap25UmaDaily2026 - threeUmaMonthly30) * excess3UmaWorkerRate / 100000 = 239927 := by
      decide
    have hgt : 945120 < g := by
      unfold smgMonthly30 monthDays smgDaily2026 MxLaw.Params.smgGeneral2026 at hsmg
      omega
    have hle_g : monthDays * cap25UmaDaily2026 * baseWorkerRate / 100000 +
        (monthDays * cap25UmaDaily2026 - threeUmaMonthly30) * excess3UmaWorkerRate / 100000 ≤ g := by
      omega
    exact ⟨Nat.le_trans hmax hle_g, hmax⟩

/-- Universal 25-UMA cap: once monthly gross reaches $83,848.76, worker IMSS stays fixed at
    $2,399.27 (0.000% marginal IMSS rate above 25 UMAs). -/
theorem cap_25_uma_marginal_zero (g₁ g₂ : Nat) (h₁ : 8384876 ≤ g₁) (h₂ : 8384876 ≤ g₂) :
    workerImssMonthlyFromGross g₁ = maxWorkerImss30 ∧
    workerImssMonthlyFromGross g₂ = maxWorkerImss30 ∧
    workerImssMonthlyFromGross g₁ = workerImssMonthlyFromGross g₂ := by
  have hcap1 : workerImssMonthlyFromGross g₁ = maxWorkerImss30 := by
    unfold workerImssMonthlyFromGross maxWorkerImss30
    have hnot : ¬ g₁ ≤ smgMonthly30 := by unfold smgMonthly30 monthDays smgDaily2026 MxLaw.Params.smgGeneral2026; omega
    simp only [hnot, ↓reduceIte, sbcMonthly_at_cap h₁]
  have hcap2 : workerImssMonthlyFromGross g₂ = maxWorkerImss30 := by
    unfold workerImssMonthlyFromGross maxWorkerImss30
    have hnot : ¬ g₂ ≤ smgMonthly30 := by unfold smgMonthly30 monthDays smgDaily2026 MxLaw.Params.smgGeneral2026; omega
    simp only [hnot, ↓reduceIte, sbcMonthly_at_cap h₂]
  exact ⟨hcap1, hcap2, by rw [hcap1, hcap2]⟩

/-- Cliff #1 (LSS Art. 36): earning $0.01 above the 2026 minimum wage ($9,451.20/mo) eliminates
    the employer-absorbed worker IMSS exemption, dropping real net pay by -$235.52. -/
theorem lss_art36_smg_cliff_2026 :
    netIsrWithSubsidy 945120 = 13365 ∧
    workerImssMonthlyFromGross 945120 = 0 ∧
    realNetPayMonthly 945120 = 931755 ∧
    netIsrWithSubsidy 945121 = 13365 ∧
    workerImssMonthlyFromGross 945121 = 23553 ∧
    realNetPayMonthly 945121 = 908203 ∧
    realNetPayMonthly 945120 - realNetPayMonthly 945121 = 23552 := by decide

/-- Helper: exact algebraic form of `grossIsrCentavos` on Bracket 2 (`716852 ≤ g ≤ 1259802`). -/
private theorem grossIsr_b2 {g : Nat} (hlo : 716852 ≤ g) (hhi : g ≤ 1259802) :
    grossIsrCentavos g = (10000 * 42095 + (g - 716852) * 1088) / 10000 := by
  unfold grossIsrCentavos grossIsrScaled
  have hb : findBracket g = some (bracketAt 2) := by
    have hlist : brackets2026 =
        bracketAt 0 :: bracketAt 1 :: bracketAt 2 ::
        ((List.finRange 11).drop 3).map bracketAt := by decide
    unfold findBracket
    rw [hlist]
    have h0 : decide (inBracket g (bracketAt 0)) = false := by
      rw [decide_eq_false_iff_not]
      change ¬ (1 ≤ g ∧ g ≤ 84459)
      omega
    have h1 : decide (inBracket g (bracketAt 1)) = false := by
      rw [decide_eq_false_iff_not]
      change ¬ (84460 ≤ g ∧ g ≤ 716851)
      omega
    have h2 : decide (inBracket g (bracketAt 2)) = true := by
      rw [decide_eq_true_eq]
      change 716852 ≤ g ∧ g ≤ 1259802
      omega
    simp [List.find?, h0, h1, h2]
  rw [hb]
  rfl

/-- Helper: exact algebraic form of `netIsrWithSubsidy` on Bracket 2 with active subsidy
    (`822284 ≤ g ≤ 1149266`). -/
private theorem netIsr_b2_sub {g : Nat} (hlo : 822284 ≤ g) (hhi : g ≤ 1149266) :
    netIsrWithSubsidy g = (10000 * 42095 + (g - 716852) * 1088) / 10000 - 53565 := by
  unfold netIsrWithSubsidy subsidy2026 subsidyLimit2026 flatSubsidy2026
  rw [grossIsr_b2 (by omega) (by omega)]
  have hcond : 1 ≤ g ∧ g ≤ 1149266 := ⟨by omega, hhi⟩
  simp [hcond]

/-- Helper: exact algebraic form of `netIsrWithSubsidy` on Bracket 2 without subsidy
    (`1149267 ≤ g ≤ 1259802`). -/
private theorem netIsr_b2_nosub {g : Nat} (hlo : 1149267 ≤ g) (hhi : g ≤ 1259802) :
    netIsrWithSubsidy g = (10000 * 42095 + (g - 716852) * 1088) / 10000 := by
  unfold netIsrWithSubsidy subsidy2026 subsidyLimit2026 flatSubsidy2026
  rw [grossIsr_b2 (by omega) hhi]
  have hcond : ¬ (1 ≤ g ∧ g ≤ 1149266) := by omega
  simp [hcond]

/-- Helper: exact algebraic form of `workerImssMonthlyFromGross` in the uncapped zone above SMG
    (`945121 ≤ g ≤ 8384875`). -/
private theorem workerImss_mid {g : Nat} (hlo : 945121 ≤ g) (hhi : g ≤ 8384875) :
    workerImssMonthlyFromGross g =
      (g * 10493 / 10000) * 2375 / 100000 +
      ((g * 10493 / 10000) - 1055790) * 400 / 100000 := by
  have hnot : ¬ g ≤ smgMonthly30 := by
    change ¬ g ≤ 945120
    omega
  have hmin : sbcMonthly g = g * 10493 / 10000 := by
    unfold sbcMonthly
    have hle : g * 10493 / 10000 ≤ 8798250 := by omega
    exact Nat.min_eq_left hle
  unfold workerImssMonthlyFromGross
  simp only [hnot, ↓reduceIte, hmin]
  rfl

private theorem div_mul_bounds (n d : Nat) (hd : 0 < d) :
    d * (n / d) ≤ n ∧ n < d * (n / d) + d := by
  have h1 := Nat.div_add_mod n d
  have h2 := Nat.mod_lt n hd
  omega

private theorem dead_zone_1_arith (g s tax imssBase : Nat)
    (hlo : 945121 ≤ g) (hhi : g < 972304)
    (hs2 : g * 10493 < 10000 * s + 10000)
    (ht2 : 10000 * 42095 + (g - 716852) * 1088 < 10000 * tax + 10000)
    (hb2 : s * 2375 < 100000 * imssBase + 100000) :
    g - (tax - 53565) - (imssBase + (s - 1055790) * 400 / 100000) < 931755 := by
  have htax_ge : 53565 ≤ tax := by
    have : 716852 ≤ g := by omega
    omega
  have h1 : 1088 * g ≤ 10000 * tax + 358994976 := by omega
  have h2 : 10493 * g < 10000 * s + 10000 := by omega
  have h3 : 2375 * s < 100000 * imssBase + 100000 := by omega
  -- Pure addition-only linear combination (zero Nat subtraction):
  have h_imss : 2492 * g < 100000 * imssBase + 100000 + 237500 := by
    have ha : 19 * (10493 * g) < 19 * (10000 * s + 10000) := Nat.mul_lt_mul_of_pos_left h2 (by decide)
    have hb : 19 * s < 800 * imssBase + 800 := by omega
    have hc : 10000 * (19 * s) < 10000 * (800 * imssBase + 800) := Nat.mul_lt_mul_of_pos_left hb (by decide)
    have hd : 199367 * g < 8000000 * imssBase + 8190000 := by
      have : 19 * (10493 * g) = 199367 * g := by omega
      have : 19 * (10000 * s + 10000) = 10000 * (19 * s) + 190000 := by omega
      omega
    omega
  have hsum : g + 53565 < 931755 + tax + imssBase := by omega
  omega

/-- Universal Dead Zone #1 (LSS Art. 36): every monthly gross salary in `$9,451.21–$9,723.07`
    (a `$271.87` dead zone) leaves strictly less real net pay than minimum wage `$9,451.20`,
    breaking even at `$9,723.08` (`972308`). -/
theorem lss_art36_dead_zone_2026 :
    (∀ g : Nat, 945121 ≤ g → g ≤ 972307 → realNetPayMonthly g < realNetPayMonthly 945120) ∧
    realNetPayMonthly 972308 = 931755 ∧
    realNetPayMonthly 972308 ≥ realNetPayMonthly 945120 ∧
    972307 - 945120 = 27187 := by
  refine ⟨?_, by decide, by decide, by decide⟩
  intro g hlo hhi
  have htarget : realNetPayMonthly 945120 = 931755 := by decide
  rw [htarget]
  by_cases hlast : g ≥ 972304
  · have hcases : g = 972304 ∨ g = 972305 ∨ g = 972306 ∨ g = 972307 := by omega
    rcases hcases with rfl | rfl | rfl | rfl <;> decide
  · unfold realNetPayMonthly
    rw [netIsr_b2_sub (by omega) (by omega), workerImss_mid hlo (by omega)]
    exact dead_zone_1_arith g (g * 10493 / 10000)
      ((10000 * 42095 + (g - 716852) * 1088) / 10000)
      ((g * 10493 / 10000) * 2375 / 100000)
      hlo (by omega)
      (div_mul_bounds (g * 10493) 10000 (by decide)).2
      (div_mul_bounds (10000 * 42095 + (g - 716852) * 1088) 10000 (by decide)).2
      (div_mul_bounds ((g * 10493 / 10000) * 2375) 100000 (by decide)).2

/-- Cliff #2 (Combined ISR + Subsidio + IMSS): at `$11,492.66 → $11,492.67`, real pocket net pay
    drops by `-$535.64` (`$10,844.50 → $10,308.86`). -/
theorem combined_subsidio_cliff_2026 :
    netIsrWithSubsidy 1149266 = 35576 ∧
    workerImssMonthlyFromGross 1149266 = 29240 ∧
    realNetPayMonthly 1149266 = 1084450 ∧
    netIsrWithSubsidy 1149267 = 89141 ∧
    workerImssMonthlyFromGross 1149267 = 29240 ∧
    realNetPayMonthly 1149267 = 1030886 ∧
    realNetPayMonthly 1149266 - realNetPayMonthly 1149267 = 53564 := by decide

private theorem dead_zone_2_arith (g s tax imssBase imssExc : Nat)
    (hlo : 1149267 ≤ g) (hhi : g < 1211396)
    (hs2 : g * 10493 < 10000 * s + 10000)
    (ht2 : 10000 * 42095 + (g - 716852) * 1088 < 10000 * tax + 10000)
    (hb2 : s * 2375 < 100000 * imssBase + 100000)
    (he2 : (s - 1055790) * 400 < 100000 * imssExc + 100000) :
    g - tax - (imssBase + imssExc) < 1084450 := by
  have h1 : 1088 * g ≤ 10000 * tax + 358994976 := by omega
  have h2 : 10493 * g < 10000 * s + 10000 := by omega
  have hs_ge : 1055790 ≤ s := by omega
  have h_imss1 : 2492 * g < 100000 * imssBase + 337500 := by
    have ha : 19 * (10493 * g) < 19 * (10000 * s + 10000) := Nat.mul_lt_mul_of_pos_left h2 (by decide)
    have hb : 19 * s < 800 * imssBase + 800 := by omega
    have hc : 10000 * (19 * s) < 10000 * (800 * imssBase + 800) := Nat.mul_lt_mul_of_pos_left hb (by decide)
    have hd : 199367 * g < 8000000 * imssBase + 8190000 := by
      have : 19 * (10493 * g) = 199367 * g := by omega
      have : 19 * (10000 * s + 10000) = 10000 * (19 * s) + 190000 := by omega
      omega
    omega
  have h_imss2 : 419 * g < 100000 * imssExc + 422417000 := by
    have he : s < 250 * imssExc + 1056040 := by omega
    have hf : 10000 * s + 10000 < 2500000 * imssExc + 10560410000 := by omega
    have hg : 10493 * g < 2500000 * imssExc + 10560410000 := Nat.lt_trans h2 hf
    -- Divide down cleanly by 25: 25 * 419 = 10475 ≤ 10493, 25 * 100000 = 2500000, 25 * 422417000 = 10560425000
    have hmul : 25 * (419 * g) < 25 * (100000 * imssExc + 422417000) := by omega
    exact Nat.lt_of_mul_lt_mul_left hmul
  have hsum : g < 1084450 + tax + imssBase + imssExc := by omega
  omega

/-- Universal Dead Zone #2 (Combined ISR + Subsidio + IMSS): including IMSS widens the
    Subsidio al Empleo dead zone from `$601.03` (ISR-only) to `$621.34` (`$11,492.67–$12,114.00`),
    breaking even at `$12,114.01` (`1211401`). -/
theorem combined_subsidio_dead_zone_2026 :
    (∀ g : Nat, 1149267 ≤ g → g ≤ 1211400 → realNetPayMonthly g < realNetPayMonthly 1149266) ∧
    realNetPayMonthly 1211401 = 1084450 ∧
    realNetPayMonthly 1211401 ≥ realNetPayMonthly 1149266 ∧
    1211400 - 1149266 = 62134 := by
  refine ⟨?_, by decide, by decide, by decide⟩
  intro g hlo hhi
  have htarget : realNetPayMonthly 1149266 = 1084450 := by decide
  rw [htarget]
  by_cases hlast : g ≥ 1211396
  · have hcases : g = 1211396 ∨ g = 1211397 ∨ g = 1211398 ∨ g = 1211399 ∨ g = 1211400 := by omega
    rcases hcases with rfl | rfl | rfl | rfl | rfl <;> decide
  · unfold realNetPayMonthly
    rw [netIsr_b2_nosub hlo (by omega), workerImss_mid (by omega) (by omega)]
    exact dead_zone_2_arith g (g * 10493 / 10000)
      ((10000 * 42095 + (g - 716852) * 1088) / 10000)
      ((g * 10493 / 10000) * 2375 / 100000)
      (((g * 10493 / 10000) - 1055790) * 400 / 100000)
      hlo (by omega)
      (div_mul_bounds (g * 10493) 10000 (by decide)).2
      (div_mul_bounds (10000 * 42095 + (g - 716852) * 1088) 10000 (by decide)).2
      (div_mul_bounds ((g * 10493 / 10000) * 2375) 100000 (by decide)).2
      (div_mul_bounds (((g * 10493 / 10000) - 1055790) * 400) 100000 (by decide)).2

/-- Bundled summary theorem: 2026 formal payroll contains two distinct net-pay cliffs
    (`$9,451.20 → $9,451.21` via LSS Art. 36 and `$11,492.66 → $11,492.67` via Subsidio)
    plus the 25-UMA IMSS contribution ceiling (`$2,399.27/mo`). -/
theorem two_cliffs_in_2026_payroll :
    realNetPayMonthly 945121 < realNetPayMonthly 945120 ∧
    realNetPayMonthly 1149267 < realNetPayMonthly 1149266 ∧
    (∀ g : Nat, 8384876 ≤ g → workerImssMonthlyFromGross g = 239927) := by
  refine ⟨by decide, by decide, ?_⟩
  intro g hg
  have h := (cap_25_uma_marginal_zero g g hg hg).1
  simpa [maxWorkerImss30_eq] using h

/-! ## LISR Art. 96 para. 1 Minimum-Wage Withholding Shield (Combined SMG Double Cliff)

LISR Art. 96, párrafo primero prohibits ISR withholding for workers who receive solely one
general minimum wage in the month (`g ≤ smgMonthly30`). Because 2026 30-day SMG (`$9,451.20`)
exceeds the zero-tax ceiling of the flat Subsidio (`$8,222.83`), `netIsrWithSubsidy 945120 =
$133.65` is zeroed out at exact SMG and turns on abruptly at `$9,451.21` simultaneously with
LSS Art. 36 (`$235.53`). -/

/-- Monthly ISR withheld incorporating LISR Art. 96, párrafo primero (`0` at or below 1 SMG). -/
def netIsrWithArt96Shield (g : Centavos) : Centavos :=
  if g ≤ smgMonthly30 then 0 else netIsrWithSubsidy g

/-- Real monthly net pay incorporating both LSS Art. 36 and LISR Art. 96, párrafo primero. -/
def realNetPayWithArt96Shield (g : Centavos) : Centavos :=
  g - netIsrWithArt96Shield g - workerImssMonthlyFromGross g

private theorem dead_zone_1_combined_arith (g s tax imssBase : Nat)
    (hlo : 945121 ≤ g) (hhi : g < 987732)
    (hs2 : g * 10493 < 10000 * s + 10000)
    (ht2 : 10000 * 42095 + (g - 716852) * 1088 < 10000 * tax + 10000)
    (hb2 : s * 2375 < 100000 * imssBase + 100000) :
    g - (tax - 53565) - (imssBase + (s - 1055790) * 400 / 100000) < 945120 := by
  have htax_ge : 53565 ≤ tax := by
    have : 716852 ≤ g := by omega
    omega
  have h1 : 1088 * g ≤ 10000 * tax + 358994976 := by omega
  have h2 : 10493 * g < 10000 * s + 10000 := by omega
  have h3 : 2375 * s < 100000 * imssBase + 100000 := by omega
  have h_imss : 2492 * g < 100000 * imssBase + 100000 + 237500 := by
    have ha : 19 * (10493 * g) < 19 * (10000 * s + 10000) := Nat.mul_lt_mul_of_pos_left h2 (by decide)
    have hb : 19 * s < 800 * imssBase + 800 := by omega
    have hc : 10000 * (19 * s) < 10000 * (800 * imssBase + 800) := Nat.mul_lt_mul_of_pos_left hb (by decide)
    have hd : 199367 * g < 8000000 * imssBase + 8190000 := by
      have : 19 * (10493 * g) = 199367 * g := by omega
      have : 19 * (10000 * s + 10000) = 10000 * (19 * s) + 190000 := by omega
      omega
    omega
  have hsum : g + 53565 < 945120 + tax + imssBase := by omega
  omega

/-- Combined SMG Cliff (LSS Art. 36 + LISR Art. 96 para. 1): earning `$0.01` above 2026 SMG
    (`$9,451.20 → $9,451.21`) turns on both `$235.53` worker IMSS and `$133.65` net ISR,
    dropping real net pay by `-$369.17` (`$9,451.20 → $9,082.03`). -/
theorem combined_smg_art36_art96_cliff_2026 :
    netIsrWithArt96Shield 945120 = 0 ∧
    workerImssMonthlyFromGross 945120 = 0 ∧
    realNetPayWithArt96Shield 945120 = 945120 ∧
    netIsrWithArt96Shield 945121 = 13365 ∧
    workerImssMonthlyFromGross 945121 = 23553 ∧
    realNetPayWithArt96Shield 945121 = 908203 ∧
    realNetPayWithArt96Shield 945120 - realNetPayWithArt96Shield 945121 = 36917 := by decide

/-- Universal Combined SMG Dead Zone (LSS Art. 36 + LISR Art. 96 para. 1): every monthly gross
    salary in `$9,451.21–$9,877.36` (a `$426.16` dead zone, 56.7% wider than LSS Art. 36 alone)
    leaves strictly less real net pay than minimum wage `$9,451.20`, breaking even at `$9,877.37`. -/
theorem combined_smg_art36_art96_dead_zone_2026 :
    (∀ g : Nat, 945121 ≤ g → g ≤ 987736 →
      realNetPayWithArt96Shield g < realNetPayWithArt96Shield 945120) ∧
    realNetPayWithArt96Shield 987737 = 945120 ∧
    realNetPayWithArt96Shield 987737 ≥ realNetPayWithArt96Shield 945120 ∧
    987736 - 945120 = 42616 := by
  refine ⟨?_, by decide, by decide, by decide⟩
  intro g hlo hhi
  have htarget : realNetPayWithArt96Shield 945120 = 945120 := by decide
  rw [htarget]
  by_cases hlast : g ≥ 987732
  · have hcases : g = 987732 ∨ g = 987733 ∨ g = 987734 ∨ g = 987735 ∨ g = 987736 := by omega
    rcases hcases with rfl | rfl | rfl | rfl | rfl <;> decide
  · unfold realNetPayWithArt96Shield netIsrWithArt96Shield
    have hnot : ¬ g ≤ smgMonthly30 := by
      unfold smgMonthly30 monthDays smgDaily2026 MxLaw.Params.smgGeneral2026
      omega
    simp only [hnot, ↓reduceIte]
    rw [netIsr_b2_sub (by omega) (by omega), workerImss_mid hlo (by omega)]
    exact dead_zone_1_combined_arith g (g * 10493 / 10000)
      ((10000 * 42095 + (g - 716852) * 1088) / 10000)
      ((g * 10493 / 10000) * 2375 / 100000)
      hlo (by omega)
      (div_mul_bounds (g * 10493) 10000 (by decide)).2
      (div_mul_bounds (10000 * 42095 + (g - 716852) * 1088) 10000 (by decide)).2
      (div_mul_bounds ((g * 10493 / 10000) * 2375) 100000 (by decide)).2

/-! ## Zona Libre de la Frontera Norte (ZLFN) Combined SMG Double Cliff

In ZLFN, 2026 daily SMG is `$440.87` (`$13,226.10` for 30 days), which already exceeds the
`$11,492.66` Subsidio al Empleo ceiling. Consequently, crossing `1 SMG + $0.01` (`$13,226.11`)
exposes the worker to full Bracket-4 ISR (`$1,112.17`, zero Subsidio) plus worker IMSS (`$342.88`),
dropping monthly pocket pay by `-$1,455.04` (`-11.0%`) with a `$1,803.51` dead zone. -/

def smgZlfnDaily2026 : Centavos := MxLaw.Params.smgZlfn2026
def smgZlfnMonthly30 : Centavos := monthDays * smgZlfnDaily2026

def workerImssZlfnMonthlyFromGross (g : Centavos) : Centavos :=
  if g ≤ smgZlfnMonthly30 then 0 else
    (sbcMonthly g * baseWorkerRate) / 100000 +
    ((sbcMonthly g - threeUmaMonthly30) * excess3UmaWorkerRate) / 100000

def netIsrWithArt96ShieldZlfn (g : Centavos) : Centavos :=
  if g ≤ smgZlfnMonthly30 then 0 else netIsrWithSubsidy g

def realNetPayWithArt96ShieldZlfn (g : Centavos) : Centavos :=
  g - netIsrWithArt96ShieldZlfn g - workerImssZlfnMonthlyFromGross g

private theorem grossIsr_b3 {g : Nat} (hlo : 1259803 ≤ g) (hhi : g ≤ 1464464) :
    grossIsrCentavos g = (10000 * 101168 + (g - 1259803) * 1600) / 10000 := by
  unfold grossIsrCentavos grossIsrScaled
  have hb : findBracket g = some (bracketAt 3) := by
    have hlist : brackets2026 =
        bracketAt 0 :: bracketAt 1 :: bracketAt 2 :: bracketAt 3 ::
        ((List.finRange 11).drop 4).map bracketAt := by decide
    unfold findBracket
    rw [hlist]
    have h0 : decide (inBracket g (bracketAt 0)) = false := by
      rw [decide_eq_false_iff_not]; change ¬ (1 ≤ g ∧ g ≤ 84459); omega
    have h1 : decide (inBracket g (bracketAt 1)) = false := by
      rw [decide_eq_false_iff_not]; change ¬ (84460 ≤ g ∧ g ≤ 716851); omega
    have h2 : decide (inBracket g (bracketAt 2)) = false := by
      rw [decide_eq_false_iff_not]; change ¬ (716852 ≤ g ∧ g ≤ 1259802); omega
    have h3 : decide (inBracket g (bracketAt 3)) = true := by
      rw [decide_eq_true_iff]; change 1259803 ≤ g ∧ g ≤ 1464464; exact ⟨hlo, hhi⟩
    simp [h0, h1, h2, h3]
  rw [hb]; rfl

private theorem grossIsr_b4 {g : Nat} (hlo : 1464465 ≤ g) (hhi : g ≤ 1753364) :
    grossIsrCentavos g = (10000 * 133914 + (g - 1464465) * 1792) / 10000 := by
  unfold grossIsrCentavos grossIsrScaled
  have hb : findBracket g = some (bracketAt 4) := by
    have hlist : brackets2026 =
        bracketAt 0 :: bracketAt 1 :: bracketAt 2 :: bracketAt 3 :: bracketAt 4 ::
        ((List.finRange 11).drop 5).map bracketAt := by decide
    unfold findBracket
    rw [hlist]
    have h0 : decide (inBracket g (bracketAt 0)) = false := by
      rw [decide_eq_false_iff_not]; change ¬ (1 ≤ g ∧ g ≤ 84459); omega
    have h1 : decide (inBracket g (bracketAt 1)) = false := by
      rw [decide_eq_false_iff_not]; change ¬ (84460 ≤ g ∧ g ≤ 716851); omega
    have h2 : decide (inBracket g (bracketAt 2)) = false := by
      rw [decide_eq_false_iff_not]; change ¬ (716852 ≤ g ∧ g ≤ 1259802); omega
    have h3 : decide (inBracket g (bracketAt 3)) = false := by
      rw [decide_eq_false_iff_not]; change ¬ (1259803 ≤ g ∧ g ≤ 1464464); omega
    have h4 : decide (inBracket g (bracketAt 4)) = true := by
      rw [decide_eq_true_iff]; change 1464465 ≤ g ∧ g ≤ 1753364; exact ⟨hlo, hhi⟩
    simp [h0, h1, h2, h3, h4]
  rw [hb]; rfl

private theorem workerImssZlfn_mid {g : Nat} (hlo : 1322611 ≤ g) (hhi : g ≤ 1753364) :
    workerImssZlfnMonthlyFromGross g =
      ((g * 10493 / 10000) * 2375) / 100000 +
      (((g * 10493 / 10000) - 1055790) * 400) / 100000 := by
  have hnot : ¬ g ≤ smgZlfnMonthly30 := by
    unfold smgZlfnMonthly30 monthDays smgZlfnDaily2026 MxLaw.Params.smgZlfn2026
    omega
  have hmin : sbcMonthly g = g * 10493 / 10000 := by
    unfold sbcMonthly minIntegrationFactorBps monthDays cap25UmaDaily2026 umaDaily2026 MxLaw.Params.umaDaily2026
    have hle : g * 10493 / 10000 ≤ 8798250 := by omega
    exact Nat.min_eq_left hle
  unfold workerImssZlfnMonthlyFromGross
  simp only [hnot, ↓reduceIte, hmin]
  rfl

private theorem zlfn_imss_bounds (g s imssBase imssExc : Nat)
    (hlo : 1322611 ≤ g)
    (hs2 : g * 10493 < 10000 * s + 10000)
    (hb2 : s * 2375 < 100000 * imssBase + 100000)
    (he2 : (s - 1055790) * 400 < 100000 * imssExc + 100000) :
    2492 * g < 100000 * imssBase + 337500 ∧
    419 * g < 100000 * imssExc + 422417000 := by
  have h2 : 10493 * g < 10000 * s + 10000 := by omega
  have hs_ge : 1055790 ≤ s := by omega
  have h_imss1 : 2492 * g < 100000 * imssBase + 337500 := by
    have ha : 19 * (10493 * g) < 19 * (10000 * s + 10000) := Nat.mul_lt_mul_of_pos_left h2 (by decide)
    have hb : 19 * s < 800 * imssBase + 800 := by omega
    have hc : 10000 * (19 * s) < 10000 * (800 * imssBase + 800) := Nat.mul_lt_mul_of_pos_left hb (by decide)
    have hd : 199367 * g < 8000000 * imssBase + 8190000 := by
      have : 19 * (10493 * g) = 199367 * g := by omega
      have : 19 * (10000 * s + 10000) = 10000 * (19 * s) + 190000 := by omega
      omega
    omega
  have h_imss2 : 419 * g < 100000 * imssExc + 422417000 := by
    have he : s < 250 * imssExc + 1056040 := by omega
    have hf : 10000 * s + 10000 < 2500000 * imssExc + 10560410000 := by omega
    have hg : 10493 * g < 2500000 * imssExc + 10560410000 := Nat.lt_trans h2 hf
    have hmul : 25 * (419 * g) < 25 * (100000 * imssExc + 422417000) := by omega
    exact Nat.lt_of_mul_lt_mul_left hmul
  exact ⟨h_imss1, h_imss2⟩

/-- Combined ZLFN SMG Cliff (LSS Art. 36 + LISR Art. 96 para. 1, zero Subsidio):
    earning `$0.01` above the 2026 Northern Border minimum wage (`$13,226.10 → $13,226.11`)
    turns on `$1,112.17` ISR (no Subsidio since `1322611 > 1149266`) and `$342.88` worker IMSS,
    dropping real monthly pocket pay by `-$1,455.04` (`$13,226.10 → $11,771.06`). -/
theorem combined_zlfn_art36_art96_cliff_2026 :
    netIsrWithArt96ShieldZlfn 1322610 = 0 ∧
    workerImssZlfnMonthlyFromGross 1322610 = 0 ∧
    realNetPayWithArt96ShieldZlfn 1322610 = 1322610 ∧
    netIsrWithArt96ShieldZlfn 1322611 = 111217 ∧
    workerImssZlfnMonthlyFromGross 1322611 = 34288 ∧
    realNetPayWithArt96ShieldZlfn 1322611 = 1177106 ∧
    realNetPayWithArt96ShieldZlfn 1322610 - realNetPayWithArt96ShieldZlfn 1322611 = 145504 := by decide

/-- Universal Combined ZLFN SMG Dead Zone (LSS Art. 36 + LISR Art. 96 para. 1):
    every monthly gross salary in `$13,226.11–$15,029.61` (a `$1,803.51` dead zone, requiring
    a `+13.64%` raise just to break even) leaves strictly less real net pay than 1 ZLFN SMG
    (`$13,226.10`), breaking even at `$15,029.62` (`1502962`). -/
theorem combined_zlfn_art36_art96_dead_zone_2026 :
    (∀ g : Nat, 1322611 ≤ g → g ≤ 1502961 →
      realNetPayWithArt96ShieldZlfn g < realNetPayWithArt96ShieldZlfn 1322610) ∧
    realNetPayWithArt96ShieldZlfn 1502962 = 1322610 ∧
    realNetPayWithArt96ShieldZlfn 1502962 ≥ realNetPayWithArt96ShieldZlfn 1322610 ∧
    1502961 - 1322610 = 180351 := by
  refine ⟨?_, by decide, by decide, by decide⟩
  intro g hlo hhi
  have htarget : realNetPayWithArt96ShieldZlfn 1322610 = 1322610 := by decide
  rw [htarget]
  by_cases hlast : g ≥ 1502955
  · have hcases : g = 1502955 ∨ g = 1502956 ∨ g = 1502957 ∨ g = 1502958 ∨
        g = 1502959 ∨ g = 1502960 ∨ g = 1502961 := by omega
    rcases hcases with rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> decide
  · unfold realNetPayWithArt96ShieldZlfn netIsrWithArt96ShieldZlfn
    have hnot : ¬ g ≤ smgZlfnMonthly30 := by
      unfold smgZlfnMonthly30 monthDays smgZlfnDaily2026 MxLaw.Params.smgZlfn2026
      omega
    have hnosub : netIsrWithSubsidy g = grossIsrCentavos g := by
      unfold netIsrWithSubsidy subsidy2026 subsidyLimit2026 flatSubsidy2026
      have hcond : ¬ (1 ≤ g ∧ g ≤ 1149266) := by omega
      simp [hcond]
    simp only [hnot, ↓reduceIte, hnosub]
    rw [workerImssZlfn_mid hlo (by omega)]
    have ⟨h_imss1, h_imss2⟩ := zlfn_imss_bounds g (g * 10493 / 10000)
      ((g * 10493 / 10000) * 2375 / 100000)
      (((g * 10493 / 10000) - 1055790) * 400 / 100000)
      hlo
      (div_mul_bounds (g * 10493) 10000 (by decide)).2
      (div_mul_bounds ((g * 10493 / 10000) * 2375) 100000 (by decide)).2
      (div_mul_bounds (((g * 10493 / 10000) - 1055790) * 400) 100000 (by decide)).2
    by_cases hb3 : g ≤ 1464464
    · rw [grossIsr_b3 (by omega) hb3]
      have ht := (div_mul_bounds (10000 * 101168 + (g - 1259803) * 1600) 10000 (by decide)).2
      have hsum : g < 1322610 + (10000 * 101168 + (g - 1259803) * 1600) / 10000 +
          ((g * 10493 / 10000) * 2375) / 100000 +
          (((g * 10493 / 10000) - 1055790) * 400) / 100000 := by omega
      exact (fun {a b c d : Nat} (h : a < 1322610 + b + c + d) => (by omega : a - b - (c + d) < 1322610)) hsum
    · rw [grossIsr_b4 (by omega) (by omega)]
      have ht := (div_mul_bounds (10000 * 133914 + (g - 1464465) * 1792) 10000 (by decide)).2
      have hsum : g < 1322610 + (10000 * 133914 + (g - 1464465) * 1792) / 10000 +
          ((g * 10493 / 10000) * 2375) / 100000 +
          (((g * 10493 / 10000) - 1055790) * 400) / 100000 := by omega
      exact (fun {a b c d : Nat} (h : a < 1322610 + b + c + d) => (by omega : a - b - (c + d) < 1322610)) hsum

end MxLaw.ImssNomina2026
