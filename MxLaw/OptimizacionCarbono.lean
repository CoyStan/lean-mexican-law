import MxLaw.Basic
import MxLaw.Params
import MxLaw.Gen.L_lisr
import MxLaw.Gen.L_ley_general_de_cambio_climatico
import MxLaw.Gen.L_ley_del_impuesto_especial_sobre_produccion_y_servicios
import MxLaw.Gen.L_yucatan_ley_de_hacienda
import MxLaw.Gen.L_tamaulipas_ley_de_hacienda
import MxLaw.Gen.L_guanajuato_ley_de_hacienda
import MxLaw.Gen.L_colima_ley_de_hacienda
import MxLaw.Gen.L_zacatecas_ley_de_hacienda

/-!
# Multi-Law Carbon-Tax Optimization, Dynamic Non-Monotonicity, and Mechanism-Design Frontier

Formalizes coupled multi-law interactions when Federal LISR (`Arts. 9, 25 fr. III, 28 fr. I`),
Federal LIEPS (`Arts. 2o fr. I inc. H, 5o, 8o, 13`), Federal LGCC (`Arts. 87, 94` SCE), and
Mexican state carbon-tax statutes act simultaneously on one industrial facility in the pinned
824-law SCJN snapshot (`base_commit = 46852ba75a7f9726650eefe7ed6dc04ad3d8cfa8`).

Verbatim statutory excerpts with per-quote SHA-256 digests live in
`reviews/optimizacion_carbono_multiley.json` and are parity-checked against this module by
`tools/check_evidence_parity.py`.

Six coupled mechanism-design results verified here:
1. **Yucatán Binary Exclusivity & Clean-Energy Crowding-Out (`Art. 47-AQ-Bis` vs. `47-AQ-Ter`):**
   Because electing the `93%` natural-gas reduction (`Art. 47-AQ-Ter`) legally bars applying
   `Art. 47-AQ-Bis` (renewables, biogas, efficiency, forestry, calcination, `500 t`) for the entire
   fiscal year, the exact optimal switching boundary is `100 * min(eNg + eOther, dBis) ≤ 93 * eNg`,
   creating a `0%` marginal tax incentive zone for clean-energy / forestry investments up to `93%`
   of natural-gas emissions.
2. **Dynamic Non-Monotonicity Across Four States ("Pollute More to Pay Less Tax"):**
   Under uncapped `>= 20%` year-over-year percentage rebates in Colima (`Art. 41-z-bis-28`, `15%`
   same-year), Zacatecas (`Art. 35`, `20%` next-year), and Yucatán (`Art. 47-AQ`) / Tamaulipas
   (`Art. 52-duotricies`, `15%` next-year), emitting strictly MORE total CO₂e can strictly LOWER
   multi-year total tax (`(95e, 80e) -> (100e, 80e)` in Colima; `(5e, 5e, 5e) -> (5e, 4e, 6e)`
   zero-abatement sawtooth and `(5e, 4e, 7e)` `+6.7%` extra pollution in Zacatecas/Yucatán/Tamaulipas).
   A cumulative-cap monotone schedule provably eliminates both exploits for all emission paths.
3. **Federal LISR 30% Cross-Subsidy Conservation & 46.1x Net After-Tax Spread:**
   For a profitable corporate taxpayer under `LISR Art. 9` (`30%`) deducting state carbon taxes
   under `Art. 25 fr. III` & `Art. 28 fr. I` (subject to `Art. 27` requirements), exact `30%` of
   every state carbon-tax peso is shifted out of Federal ISR while the firm bears `70%` net.
   Stacking `LIEPS Arts. 8o/13` (`$0` natural gas) + Guanajuato `Transitorio Cuarto#5` (`80%` gas
   cut) + `Art. 78-Y fr. III` (`25%` SCE cut) + `LISR` (`30%`) yields `$10.50/tCO2e` net vs.
   `$484.49/tCO2e` net in Querétaro (`> 46x` after-tax spread on the same ton of CO₂e).
4. **Tamaulipas 2040 -> 2041 `2x` Natural-Gas Sunset Cliff & Entity-Splitting Impossibility:**
   `Art. 52-tertricies` steps down by `≤ 5` percentage points/year from `2024` to `2040` (`90%` to
   `50%`), then plunges `50` percentage points (`50% -> 0%`) on Jan 1, 2041 (exact `2x` overnight
   jump). Separately, for ANY positive per-entity threshold `T > 0`, splitting `k * T` emissions
   across `k ≥ 2` entities cuts tax to `$0`; two-entity splitting gain vanishes iff `T = 0`.
5. **Carbon-Tax Mechanism-Design Trilemma & Pareto Frontier:**
   Formalizes five structural objectives across enacted state archetypes, proves that a positive
   per-entity exemption threshold and zero entity-splitting arbitrage are mathematically
   incompatible, and constructs the exact Pareto-optimal reform profile.
6. **Generated-Corpus Statute & Active Article-Key Anchoring:**
   Anchors all 8 coupled federal and state statutes (`lisr`, `lgcc`, `lieps`, Yucatán, Tamaulipas,
   Guanajuato, Colima, Zacatecas) and 24 unrepealed articles in `MxLaw.Gen`.

Epistemic boundary: certifies exact mathematical consequences of the pinned statutory texts under
explicitly stated models (including corporate profitability and `LISR Art. 27` deductibility
compliance for Theorem 3, and literal statutory reading for dynamic and threshold models). Not tax
or legal advice.
-/

namespace MxLaw.OptimizacionCarbono

open MxLaw.Params

/-- Exact scaled Yucatán taxable base (in hundredths of a ton) under `Art. 47-AQ-Ter`
    (`93%` reduction on natural-gas emissions `eNg`, leaving `7%` of `eNg` plus `100%` of `eOther`). -/
def yucatanBaseTer100 (eNg eOther : Nat) : Nat :=
  7 * eNg + 100 * eOther

/-- Exact scaled Yucatán taxable base (in hundredths of a ton) under `Art. 47-AQ-Bis`
    (deducting `min (eNg + eOther) dBis` from total emissions `eNg + eOther`). -/
def yucatanBaseBis100 (eNg eOther dBis : Nat) : Nat :=
  100 * (eNg + eOther - min (eNg + eOther) dBis)

/-- Rational facility's minimum taxable base (hundredths of a ton) under Yucatán's statutory
    mutual exclusivity (`Art. 47-AQ-Ter` par. 4: cannot combine `47-AQ-Ter` and `47-AQ-Bis`). -/
def yucatanOptimalBase100 (eNg eOther dBis : Nat) : Nat :=
  min (yucatanBaseTer100 eNg eOther) (yucatanBaseBis100 eNg eOther dBis)

/-- Counterfactual additive Yucatán base (hundredths of a ton) if `47-AQ-Bis` clean-energy /
    forestry deductions could stack on top of `47-AQ-Ter` natural-gas relief. -/
def yucatanAdditiveBase100 (eNg eOther dBis : Nat) : Nat :=
  yucatanBaseTer100 eNg eOther - min (yucatanBaseTer100 eNg eOther) (100 * dBis)

/-- Two-year total tax (scaled by `100` to remain exact in `Nat`) for a same-year `>= 20%`
    reduction rebate of `discPct%` on Year 2 (`Colima Art. 41-z-bis-28 fr. I`: `discPct = 15`). -/
def twoYearSameYearTax100 (r discPct e1 e2 : Nat) : Nat :=
  100 * r * e1 +
    if 100 * e2 ≤ 80 * e1 then (100 - discPct) * r * e2 else 100 * r * e2

/-- Three-year total tax (scaled by `100`) for a next-year `>= 20%` reduction rebate of `discPct%`
    applied to Year 3 (`Zacatecas Art. 35`: `discPct = 20`; `Yucatán Art. 47-AQ` &
    `Tamaulipas Art. 52-duotricies`: `discPct = 15`). -/
def threeYearNextYearTax100 (r discPct e1 e2 e3 : Nat) : Nat :=
  100 * r * e1 + 100 * r * e2 +
    if 100 * e2 ≤ 80 * e1 then (100 - discPct) * r * e3 else 100 * r * e3

/-- Monotone reform schedule: taxes cumulative three-year emissions above an absolute cap `cap`
    with zero uncapped percentage rebate on future emissions. -/
def monotoneThreeYearTax (r cap e1 e2 e3 : Nat) : Nat :=
  let total := e1 + e2 + e3
  r * (total - min total cap)

/-- Tamaulipas `Art. 52-tertricies` statutory percentage reduction on natural-gas carbon tax
    by fiscal year (`2024` through `2041`). -/
def tamaulipasNgReductionPct (year : Nat) : Nat :=
  if year ≤ 2025 then 90
  else if year ≤ 2027 then 85
  else if year ≤ 2029 then 80
  else if year ≤ 2031 then 75
  else if year ≤ 2033 then 70
  else if year ≤ 2035 then 65
  else if year ≤ 2037 then 60
  else if year ≤ 2039 then 55
  else if year = 2040 then 50
  else 0

/-- Single-entity whole-base tax with exemption threshold `T` and unit rate `r`. -/
def wholeBaseTax (T r tons : Nat) : Nat :=
  if tons ≤ T then 0 else tons * r

/-- Single-entity marginal tax with exemption threshold `T` and unit rate `r`. -/
def marginalTax (T r tons : Nat) : Nat :=
  if tons ≤ T then 0 else (tons - T) * r

/-- Policy design profile for a subnational carbon tax coupled with Federal LISR. -/
structure DisenoImpuestoCarbono where
  nombre : String
  umbralPorEntidad : Nat
  baseCompleta : Bool
  rebajaInteranualSinTope : Bool
  gasExcluyenteDeLimpias : Bool
  deducibleEnLisr : Bool
  deriving DecidableEq, Repr

def esContinuoEnUmbral (d : DisenoImpuestoCarbono) : Prop :=
  d.baseCompleta = false ∨ d.umbralPorEntidad = 0

def sinArbitrajeDeFraccionamiento (d : DisenoImpuestoCarbono) : Prop :=
  d.umbralPorEntidad = 0

def monotonoIntertemporal (d : DisenoImpuestoCarbono) : Prop :=
  d.rebajaInteranualSinTope = false

def sinDesplazamientoDeLimpias (d : DisenoImpuestoCarbono) : Prop :=
  d.gasExcluyenteDeLimpias = false

def neutroParaIsrFederal (d : DisenoImpuestoCarbono) : Prop :=
  d.deducibleEnLisr = false

def perfilTamaulipas : DisenoImpuestoCarbono :=
  { nombre := "Tamaulipas", umbralPorEntidad := 25000, baseCompleta := true,
    rebajaInteranualSinTope := true, gasExcluyenteDeLimpias := false, deducibleEnLisr := true }

def perfilYucatan : DisenoImpuestoCarbono :=
  { nombre := "Yucatán", umbralPorEntidad := 0, baseCompleta := false,
    rebajaInteranualSinTope := true, gasExcluyenteDeLimpias := true, deducibleEnLisr := true }

def perfilGuanajuato : DisenoImpuestoCarbono :=
  { nombre := "Guanajuato", umbralPorEntidad := 35, baseCompleta := false,
    rebajaInteranualSinTope := false, gasExcluyenteDeLimpias := false, deducibleEnLisr := true }

def perfilQueretaro : DisenoImpuestoCarbono :=
  { nombre := "Querétaro", umbralPorEntidad := 0, baseCompleta := false,
    rebajaInteranualSinTope := false, gasExcluyenteDeLimpias := false, deducibleEnLisr := true }

def perfilParetoReforma : DisenoImpuestoCarbono :=
  { nombre := "Reforma coordinada", umbralPorEntidad := 0, baseCompleta := false,
    rebajaInteranualSinTope := false, gasExcluyenteDeLimpias := false, deducibleEnLisr := false }

/-- Helper: true iff `law` contains an unrepealed compiled article with exact key `k`. -/
def hasActiveArticle (law : MxLaw.Law) (k : String) : Bool :=
  law.articles.any (fun u => u.key == k && !u.repealed)

/-- Theorem 1 (Yucatán Binary Optimization & Clean-Energy Crowding-Out, `Art. 47-AQ-Bis` vs. `47-AQ-Ter`):
    1. Exact switching boundary (`∀ eNg eOther dBis`): electing `47-AQ-Ter` yields a lower or equal
       taxable base than `47-AQ-Bis` iff `100 * min(eNg + eOther, dBis) ≤ 93 * eNg`.
    2. Crowding-out (`∀ eNg eOther d1 d2`): inside the `47-AQ-Ter` dominance zone
       (`100 * d1 ≤ 93 * eNg` and `100 * d2 ≤ 93 * eNg`), changing clean-energy / forestry
       deductions from `d1` to `d2` leaves optimal Yucatán taxable base completely unchanged
       (`0%` marginal tax incentive).
    3. Additive counterfactual strictly dominates mutual exclusivity whenever `eNg > 0`, `dBis > 0`,
       and `100 * dBis ≤ 93 * eNg`.
    4. Worked 2026 witness (`10,000 t` natural gas, `5,000 t` solar/forestry): optimal base stays
       pinned at `700 t` (`$221,715.90` at `2.70 UMA`, `UMA = $117.31`), zero marginal tax relief
       from the `5,000 t` project, whereas an additive rule drops taxable base to `0`. -/
theorem yucatan_exclusividad_desplaza_energia_limpia :
    (∀ eNg eOther dBis : Nat,
      yucatanBaseTer100 eNg eOther ≤ yucatanBaseBis100 eNg eOther dBis ↔
        100 * min (eNg + eOther) dBis ≤ 93 * eNg) ∧
    (∀ eNg eOther d1 d2 : Nat,
      100 * d1 ≤ 93 * eNg → 100 * d2 ≤ 93 * eNg →
      yucatanOptimalBase100 eNg eOther d2 = yucatanOptimalBase100 eNg eOther d1) ∧
    (∀ eNg eOther dBis : Nat,
      0 < eNg → 0 < dBis → 100 * dBis ≤ 93 * eNg →
      yucatanAdditiveBase100 eNg eOther dBis < yucatanOptimalBase100 eNg eOther dBis) ∧
    (yucatanOptimalBase100 10000 0 0 = 70000 ∧
     yucatanOptimalBase100 10000 0 5000 = 70000 ∧
     yucatanBaseBis100 10000 0 5000 = 500000 ∧
     yucatanAdditiveBase100 10000 0 5000 = 0 ∧
     (700 * 270 * umaDaily2026) / 100 = 22171590) := by
  refine ⟨?_, ?_, ?_, by decide⟩
  · intro eNg eOther dBis
    unfold yucatanBaseTer100 yucatanBaseBis100
    omega
  · intro eNg eOther d1 d2 hd1 hd2
    unfold yucatanOptimalBase100 yucatanBaseTer100 yucatanBaseBis100
    omega
  · intro eNg eOther dBis hNg hD hLe
    unfold yucatanAdditiveBase100 yucatanOptimalBase100 yucatanBaseTer100 yucatanBaseBis100
    omega

/-- Theorem 2 (Dynamic Multi-Period Non-Monotonicity Across 4 States & Monotone Reform):
    For ALL positive tax rates `r > 0` and ALL positive emission scales `e > 0`:
    1. **Colima (`Art. 41-z-bis-28 fr. I`, `15%` same-year rebate):** Increasing Year-1 emissions
       from `95 * e` to `100 * e` (`+5 * e` extra pollution) strictly LOWERS 2-year total tax
       (`16800 * r * e < 17500 * r * e`).
    2. **Zacatecas (`Art. 35`, `20%` next-year) & Yucatán (`Art. 47-AQ`) / Tamaulipas
       (`Art. 52-duotricies`, `15%` next-year) zero-abatement sawtooth:** Shifting `20%` of Year-2
       emissions into Year 3 (`(5e, 4e, 6e)` vs `(5e, 5e, 5e)`, exact same `15e` total CO₂e)
       strictly cuts 3-year total tax (`1380 < 1500` in Zacatecas; `1410 < 1500` in Yucatán/Tamaulipas).
    3. **Strictly-more-pollution tax cut:** Emitting `(5e, 4e, 7e) = 16e > 15e` (`+6.7%` MORE total
       CO₂e!) STILL yields strictly LOWER 3-year total tax in BOTH Zacatecas (`1460 < 1500`) AND
       Yucatán/Tamaulipas (`1495 < 1500`).
    4. **Monotone Reform (`∀`):** A cumulative-cap schedule `monotoneThreeYearTax` is provably
       monotone in total 3-year emissions (`e1 + e2 + e3 ≤ e1' + e2' + e3' → tax ≤ tax'`). -/
theorem estimulo_interanual_premia_contaminar_mas :
    (∀ r e : Nat, 0 < r → 0 < e →
      95 * e + 80 * e < 100 * e + 80 * e ∧
      twoYearSameYearTax100 r 15 (100 * e) (80 * e) <
        twoYearSameYearTax100 r 15 (95 * e) (80 * e)) ∧
    (∀ r e : Nat, 0 < r → 0 < e →
      5 * e + 4 * e + 6 * e = 5 * e + 5 * e + 5 * e ∧
      threeYearNextYearTax100 r 20 (5 * e) (4 * e) (6 * e) <
        threeYearNextYearTax100 r 20 (5 * e) (5 * e) (5 * e) ∧
      threeYearNextYearTax100 r 15 (5 * e) (4 * e) (6 * e) <
        threeYearNextYearTax100 r 15 (5 * e) (5 * e) (5 * e)) ∧
    (∀ r e : Nat, 0 < r → 0 < e →
      5 * e + 5 * e + 5 * e < 5 * e + 4 * e + 7 * e ∧
      threeYearNextYearTax100 r 20 (5 * e) (4 * e) (7 * e) <
        threeYearNextYearTax100 r 20 (5 * e) (5 * e) (5 * e) ∧
      threeYearNextYearTax100 r 15 (5 * e) (4 * e) (7 * e) <
        threeYearNextYearTax100 r 15 (5 * e) (5 * e) (5 * e)) ∧
    (∀ r cap e1 e2 e3 e1' e2' e3' : Nat,
      e1 + e2 + e3 ≤ e1' + e2' + e3' →
      monotoneThreeYearTax r cap e1 e2 e3 ≤ monotoneThreeYearTax r cap e1' e2' e3') := by
  refine ⟨?_, ?_, ?_, ?_⟩
  · intro r e hr he
    have hPos : 0 < r * e := Nat.mul_pos hr he
    have h1 : 100 * (80 * e) ≤ 80 * (100 * e) := by omega
    have h2 : ¬ (100 * (80 * e) ≤ 80 * (95 * e)) := by omega
    refine ⟨by omega, ?_⟩
    unfold twoYearSameYearTax100
    simp only [h1, h2, ↓reduceIte]
    have hA : 100 * r * (100 * e) + (100 - 15) * r * (80 * e) = 16800 * (r * e) := by
      have : 100 - 15 = 85 := by decide
      rw [this]
      calc 100 * r * (100 * e) + 85 * r * (80 * e)
          = (100 * 100) * (r * e) + (85 * 80) * (r * e) := by
            simp only [Nat.mul_assoc, Nat.mul_left_comm, Nat.mul_comm]
        _ = (100 * 100 + 85 * 80) * (r * e) := by rw [← Nat.add_mul]
        _ = 16800 * (r * e) := by rfl
    have hB : 100 * r * (95 * e) + 100 * r * (80 * e) = 17500 * (r * e) := by
      calc 100 * r * (95 * e) + 100 * r * (80 * e)
          = (100 * 95) * (r * e) + (100 * 80) * (r * e) := by
            simp only [Nat.mul_assoc, Nat.mul_left_comm, Nat.mul_comm]
        _ = (100 * 95 + 100 * 80) * (r * e) := by rw [← Nat.add_mul]
        _ = 17500 * (r * e) := by rfl
    rw [hA, hB]
    exact Nat.mul_lt_mul_of_pos_right (by decide) hPos
  · intro r e hr he
    have hPos : 0 < r * e := Nat.mul_pos hr he
    have hDrop : 100 * (4 * e) ≤ 80 * (5 * e) := by omega
    have hNoDrop : ¬ (100 * (5 * e) ≤ 80 * (5 * e)) := by omega
    refine ⟨by omega, ?_, ?_⟩
    · unfold threeYearNextYearTax100
      simp only [hDrop, hNoDrop, ↓reduceIte]
      have hL : 100 * r * (5 * e) + 100 * r * (4 * e) + (100 - 20) * r * (6 * e) = 1380 * (r * e) := by
        have : 100 - 20 = 80 := by decide
        rw [this]
        calc 100 * r * (5 * e) + 100 * r * (4 * e) + 80 * r * (6 * e)
            = (100 * 5) * (r * e) + (100 * 4) * (r * e) + (80 * 6) * (r * e) := by
              simp only [Nat.mul_assoc, Nat.mul_left_comm, Nat.mul_comm]
          _ = (100 * 5 + 100 * 4 + 80 * 6) * (r * e) := by rw [← Nat.add_mul, ← Nat.add_mul]
          _ = 1380 * (r * e) := by rfl
      have hR : 100 * r * (5 * e) + 100 * r * (5 * e) + 100 * r * (5 * e) = 1500 * (r * e) := by
        calc 100 * r * (5 * e) + 100 * r * (5 * e) + 100 * r * (5 * e)
            = (100 * 5) * (r * e) + (100 * 5) * (r * e) + (100 * 5) * (r * e) := by
              simp only [Nat.mul_assoc, Nat.mul_left_comm, Nat.mul_comm]
          _ = (100 * 5 + 100 * 5 + 100 * 5) * (r * e) := by rw [← Nat.add_mul, ← Nat.add_mul]
          _ = 1500 * (r * e) := by rfl
      rw [hL, hR]
      exact Nat.mul_lt_mul_of_pos_right (by decide) hPos
    · unfold threeYearNextYearTax100
      simp only [hDrop, hNoDrop, ↓reduceIte]
      have hL : 100 * r * (5 * e) + 100 * r * (4 * e) + (100 - 15) * r * (6 * e) = 1410 * (r * e) := by
        have : 100 - 15 = 85 := by decide
        rw [this]
        calc 100 * r * (5 * e) + 100 * r * (4 * e) + 85 * r * (6 * e)
            = (100 * 5) * (r * e) + (100 * 4) * (r * e) + (85 * 6) * (r * e) := by
              simp only [Nat.mul_assoc, Nat.mul_left_comm, Nat.mul_comm]
          _ = (100 * 5 + 100 * 4 + 85 * 6) * (r * e) := by rw [← Nat.add_mul, ← Nat.add_mul]
          _ = 1410 * (r * e) := by rfl
      have hR : 100 * r * (5 * e) + 100 * r * (5 * e) + 100 * r * (5 * e) = 1500 * (r * e) := by
        calc 100 * r * (5 * e) + 100 * r * (5 * e) + 100 * r * (5 * e)
            = (100 * 5) * (r * e) + (100 * 5) * (r * e) + (100 * 5) * (r * e) := by
              simp only [Nat.mul_assoc, Nat.mul_left_comm, Nat.mul_comm]
          _ = (100 * 5 + 100 * 5 + 100 * 5) * (r * e) := by rw [← Nat.add_mul, ← Nat.add_mul]
          _ = 1500 * (r * e) := by rfl
      rw [hL, hR]
      exact Nat.mul_lt_mul_of_pos_right (by decide) hPos
  · intro r e hr he
    have hPos : 0 < r * e := Nat.mul_pos hr he
    have hDrop : 100 * (4 * e) ≤ 80 * (5 * e) := by omega
    have hNoDrop : ¬ (100 * (5 * e) ≤ 80 * (5 * e)) := by omega
    refine ⟨by omega, ?_, ?_⟩
    · unfold threeYearNextYearTax100
      simp only [hDrop, hNoDrop, ↓reduceIte]
      have hL : 100 * r * (5 * e) + 100 * r * (4 * e) + (100 - 20) * r * (7 * e) = 1460 * (r * e) := by
        have : 100 - 20 = 80 := by decide
        rw [this]
        calc 100 * r * (5 * e) + 100 * r * (4 * e) + 80 * r * (7 * e)
            = (100 * 5) * (r * e) + (100 * 4) * (r * e) + (80 * 7) * (r * e) := by
              simp only [Nat.mul_assoc, Nat.mul_left_comm, Nat.mul_comm]
          _ = (100 * 5 + 100 * 4 + 80 * 7) * (r * e) := by rw [← Nat.add_mul, ← Nat.add_mul]
          _ = 1460 * (r * e) := by rfl
      have hR : 100 * r * (5 * e) + 100 * r * (5 * e) + 100 * r * (5 * e) = 1500 * (r * e) := by
        calc 100 * r * (5 * e) + 100 * r * (5 * e) + 100 * r * (5 * e)
            = (100 * 5) * (r * e) + (100 * 5) * (r * e) + (100 * 5) * (r * e) := by
              simp only [Nat.mul_assoc, Nat.mul_left_comm, Nat.mul_comm]
          _ = (100 * 5 + 100 * 5 + 100 * 5) * (r * e) := by rw [← Nat.add_mul, ← Nat.add_mul]
          _ = 1500 * (r * e) := by rfl
      rw [hL, hR]
      exact Nat.mul_lt_mul_of_pos_right (by decide) hPos
    · unfold threeYearNextYearTax100
      simp only [hDrop, hNoDrop, ↓reduceIte]
      have hL : 100 * r * (5 * e) + 100 * r * (4 * e) + (100 - 15) * r * (7 * e) = 1495 * (r * e) := by
        have : 100 - 15 = 85 := by decide
        rw [this]
        calc 100 * r * (5 * e) + 100 * r * (4 * e) + 85 * r * (7 * e)
            = (100 * 5) * (r * e) + (100 * 4) * (r * e) + (85 * 7) * (r * e) := by
              simp only [Nat.mul_assoc, Nat.mul_left_comm, Nat.mul_comm]
          _ = (100 * 5 + 100 * 4 + 85 * 7) * (r * e) := by rw [← Nat.add_mul, ← Nat.add_mul]
          _ = 1495 * (r * e) := by rfl
      have hR : 100 * r * (5 * e) + 100 * r * (5 * e) + 100 * r * (5 * e) = 1500 * (r * e) := by
        calc 100 * r * (5 * e) + 100 * r * (5 * e) + 100 * r * (5 * e)
            = (100 * 5) * (r * e) + (100 * 5) * (r * e) + (100 * 5) * (r * e) := by
              simp only [Nat.mul_assoc, Nat.mul_left_comm, Nat.mul_comm]
          _ = (100 * 5 + 100 * 5 + 100 * 5) * (r * e) := by rw [← Nat.add_mul, ← Nat.add_mul]
          _ = 1500 * (r * e) := by rfl
      rw [hL, hR]
      exact Nat.mul_lt_mul_of_pos_right (by decide) hPos
  · intro r cap e1 e2 e3 e1' e2' e3' hLe
    unfold monotoneThreeYearTax
    apply Nat.mul_le_mul_left
    omega

/-- Theorem 3 (Federal LISR 30% Cross-Subsidy Conservation & 46.1x Net After-Tax Spread):
    1. Under `LISR Art. 9` (`30%` rate) + `Art. 25 fr. III` & `Art. 28 fr. I` (assuming corporate
       profitability and `Art. 27` deductibility compliance), every state carbon-tax peso splits
       exact `70%` net firm burden + `30%` Federal ISR reduction (`∀ stateTax`).
    2. Stacking `LIEPS Arts. 8o/13` (`$0` gas) + Guanajuato `Transitorio Cuarto#5` (`80%` gas cut)
       + `Art. 78-Y fr. III` (`25%` SCE rate cut) + `LISR` (`30%`) produces a net after-tax carbon
       price of `$10.50/tCO2e` (`1,050` centavos/t), compared to `$484.49/tCO2e` (`48,449`
       centavos/t) in Querétaro (`5.9 UMA` × `70%`): a strict `> 46x` after-tax price spread on
       the same ton of CO₂e. -/
theorem subsidio_cruzado_lisr_y_dispersion_efectiva_46x :
    (∀ stateTax : Nat, 70 * stateTax + 30 * stateTax = 100 * stateTax) ∧
    (∀ stateTax : Nat, 0 < stateTax → 0 < 30 * stateTax ∧ 70 * stateTax < 100 * stateTax) ∧
    ((((10000 * 20) / 100) * 75) / 100 = 1500) ∧
    ((1500 * 70) / 100 = 1050) ∧
    ((((590 * umaDaily2026 + 50) / 100) * 70 + 50) / 100 = 48449) ∧
    (48449 > 46 * 1050) := by
  refine ⟨?_, ?_, by decide, by decide, by decide, by decide⟩
  · intro stateTax; omega
  · intro stateTax hPos; omega

/-- Theorem 4 (Tamaulipas 2040 -> 2041 `2x` Natural-Gas Sunset Cliff & Entity-Splitting Impossibility):
    1. Under `Art. 52-tertricies`, every annual step from `2024` to `2040` drops the natural-gas
       reduction by at most `5` percentage points, then `2040 -> 2041` drops `50` percentage points
       (`50% -> 0%`), doubling (`2x`) the effective natural-gas tax factor overnight.
    2. For ANY `k ≥ 2`, `T > 0`, `r > 0`, splitting `k * T` tons across `k` legal entities of `T`
       tons each yields `0` tax (`k * wholeBaseTax T r T = 0` and `k * marginalTax T r T = 0`),
       saving exact `k * T * r` under whole-base and `(k - 1) * T * r` under marginal.
    3. Concrete 2026 Tamaulipas witness (`k = 2, T = 25000, r = 3 * 11731 = 35193` centavos/t):
       one `50,000 t` entity owes `$17,596,500.00` (`1,759,650,000` centavos) vs. `$0` for two
       `25,000 t` entities (marginal rule still leaves `$8,798,250.00` splitting gain).
    4. Exact characterization (`∀ T r`, `0 < r`): two-entity splitting gain at `2 * T` is zero
       iff `T = 0`. -/
theorem tamaulipas_acantilado_2041_y_fraccionamiento :
    (([2024, 2025, 2026, 2027, 2028, 2029, 2030, 2031, 2032, 2033, 2034, 2035, 2036, 2037, 2038, 2039] : List Nat).all
      (fun y => tamaulipasNgReductionPct y - tamaulipasNgReductionPct (y + 1) ≤ 5) = true) ∧
    (tamaulipasNgReductionPct 2040 - tamaulipasNgReductionPct 2041 = 50 ∧
     100 - tamaulipasNgReductionPct 2041 = 2 * (100 - tamaulipasNgReductionPct 2040)) ∧
    (∀ k T r : Nat, 2 ≤ k → 0 < T → 0 < r →
      wholeBaseTax T r (k * T) = k * T * r ∧
      marginalTax T r (k * T) = (k - 1) * T * r ∧
      k * wholeBaseTax T r T = 0 ∧
      k * marginalTax T r T = 0 ∧
      0 < wholeBaseTax T r (k * T) ∧
      0 < marginalTax T r (k * T)) ∧
    (wholeBaseTax 25000 (3 * umaDaily2026) 50000 = 1759650000 ∧
     marginalTax 25000 (3 * umaDaily2026) 50000 = 879825000 ∧
     2 * wholeBaseTax 25000 (3 * umaDaily2026) 25000 = 0) ∧
    (∀ T r : Nat, 0 < r →
      (marginalTax T r (2 * T) = 2 * marginalTax T r T ↔ T = 0)) := by
  refine ⟨by decide, by decide, ?_, by decide, ?_⟩
  · intro k T r hk hT hr
    have hGt : ¬ (k * T ≤ T) := by
      have h2T : 2 * T ≤ k * T := Nat.mul_le_mul_right T hk
      omega
    have hSelf : T ≤ T := Nat.le_refl T
    have hSub : k * T - T = (k - 1) * T := by
      cases k with
      | zero => omega
      | succ m =>
        simp only [Nat.succ_mul, Nat.add_sub_cancel, Nat.succ_sub_one]
    have hPos1 : 0 < k * T * r := Nat.mul_pos (Nat.mul_pos (by omega) hT) hr
    have hPos2 : 0 < (k - 1) * T * r := Nat.mul_pos (Nat.mul_pos (by omega) hT) hr
    unfold wholeBaseTax marginalTax
    simp only [hGt, hSelf, ↓reduceIte, Nat.mul_zero, hSub, true_and]
    exact ⟨hPos1, hPos2⟩
  · intro T r hr
    unfold marginalTax
    have hSelf : T ≤ T := Nat.le_refl T
    simp only [hSelf, ↓reduceIte, Nat.mul_zero]
    constructor
    · intro hEq
      by_cases h0 : T = 0
      · exact h0
      · have hGt : ¬ (2 * T ≤ T) := by omega
        simp only [hGt, ↓reduceIte] at hEq
        have hSub : 2 * T - T = T := by omega
        rw [hSub] at hEq
        have hPos : 0 < T * r := Nat.mul_pos (by omega) hr
        omega
    · intro h0
      subst h0
      simp

/-- Theorem 5 (Carbon-Tax Mechanism-Design Trilemma & Pareto Frontier):
    1. **Structural Impossibility (`∀ d`):** No single-entity carbon-tax design can simultaneously
       exempt small emitters via a positive per-entity threshold (`umbralPorEntidad > 0`) AND
       eliminate entity-splitting arbitrage (`sinArbitrajeDeFraccionamiento`).
    2. **Enacted State Archetypes:** Tamaulipas fails continuity, anti-splitting, intertemporal
       monotonicity, and federal-ISR neutrality; Yucatán fails clean-energy non-crowding-out,
       intertemporal monotonicity, and federal-ISR neutrality; Guanajuato achieves continuity yet
       fails anti-splitting and federal-ISR neutrality; Querétaro satisfies all four local
       structural properties yet still fails federal-ISR neutrality under `LISR Art. 25`.
    3. **Constructive Pareto Optimum:** `perfilParetoReforma` simultaneously satisfies all five
       formal properties. -/
theorem trilema_diseno_impuesto_carbono :
    (∀ d : DisenoImpuestoCarbono, ¬ (0 < d.umbralPorEntidad ∧ sinArbitrajeDeFraccionamiento d)) ∧
    (¬ esContinuoEnUmbral perfilTamaulipas ∧
     ¬ sinArbitrajeDeFraccionamiento perfilTamaulipas ∧
     ¬ monotonoIntertemporal perfilTamaulipas ∧
     ¬ neutroParaIsrFederal perfilTamaulipas) ∧
    (¬ sinDesplazamientoDeLimpias perfilYucatan ∧
     ¬ monotonoIntertemporal perfilYucatan ∧
     ¬ neutroParaIsrFederal perfilYucatan) ∧
    (esContinuoEnUmbral perfilGuanajuato ∧
     ¬ sinArbitrajeDeFraccionamiento perfilGuanajuato ∧
     ¬ neutroParaIsrFederal perfilGuanajuato) ∧
    (esContinuoEnUmbral perfilQueretaro ∧
     sinArbitrajeDeFraccionamiento perfilQueretaro ∧
     monotonoIntertemporal perfilQueretaro ∧
     sinDesplazamientoDeLimpias perfilQueretaro ∧
     ¬ neutroParaIsrFederal perfilQueretaro) ∧
    (esContinuoEnUmbral perfilParetoReforma ∧
     sinArbitrajeDeFraccionamiento perfilParetoReforma ∧
     monotonoIntertemporal perfilParetoReforma ∧
     sinDesplazamientoDeLimpias perfilParetoReforma ∧
     neutroParaIsrFederal perfilParetoReforma) := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro d ⟨hPos, hZero⟩
    unfold sinArbitrajeDeFraccionamiento at hZero
    omega
  · unfold esContinuoEnUmbral sinArbitrajeDeFraccionamiento monotonoIntertemporal neutroParaIsrFederal perfilTamaulipas
    simp
  · unfold sinDesplazamientoDeLimpias monotonoIntertemporal neutroParaIsrFederal perfilYucatan
    simp
  · unfold esContinuoEnUmbral sinArbitrajeDeFraccionamiento neutroParaIsrFederal perfilGuanajuato
    simp
  · unfold esContinuoEnUmbral sinArbitrajeDeFraccionamiento monotonoIntertemporal sinDesplazamientoDeLimpias neutroParaIsrFederal perfilQueretaro
    simp
  · unfold esContinuoEnUmbral sinArbitrajeDeFraccionamiento monotonoIntertemporal sinDesplazamientoDeLimpias neutroParaIsrFederal perfilParetoReforma
    simp

/-- Theorem 6 (Generated-Corpus Statute & Active Article-Key Anchoring):
    All 8 coupled federal and state statutes compile into `MxLaw.Gen` with exact matching `id`,
    `edition`, `articles.length`, and active (`repealed = false`) key articles. -/
theorem normas_multiley_ancladas_en_corpus :
    MxLaw.Gen.L_lisr.law.id = "lisr" ∧
    MxLaw.Gen.L_lisr.law.edition = "2026-11-13" ∧
    MxLaw.Gen.L_lisr.law.articles.length = 242 ∧
    (["9", "25", "28"] : List String).all (hasActiveArticle MxLaw.Gen.L_lisr.law) = true ∧
    MxLaw.Gen.L_ley_general_de_cambio_climatico.law.id = "ley-general-de-cambio-climatico" ∧
    MxLaw.Gen.L_ley_general_de_cambio_climatico.law.edition = "2024-04-01" ∧
    MxLaw.Gen.L_ley_general_de_cambio_climatico.law.articles.length = 116 ∧
    (["87", "94"] : List String).all (hasActiveArticle MxLaw.Gen.L_ley_general_de_cambio_climatico.law) = true ∧
    MxLaw.Gen.L_ley_del_impuesto_especial_sobre_produccion_y_servicios.law.id = "ley-del-impuesto-especial-sobre-produccion-y-servicios" ∧
    MxLaw.Gen.L_ley_del_impuesto_especial_sobre_produccion_y_servicios.law.edition = "2025-12-22" ∧
    MxLaw.Gen.L_ley_del_impuesto_especial_sobre_produccion_y_servicios.law.articles.length = 53 ∧
    (["2", "5", "8", "13"] : List String).all (hasActiveArticle MxLaw.Gen.L_ley_del_impuesto_especial_sobre_produccion_y_servicios.law) = true ∧
    MxLaw.Gen.L_yucatan_ley_de_hacienda.law.id = "yucatan-ley-de-hacienda" ∧
    MxLaw.Gen.L_yucatan_ley_de_hacienda.law.edition = "2025-12-31" ∧
    MxLaw.Gen.L_yucatan_ley_de_hacienda.law.articles.length = 243 ∧
    (["47-ak", "47-aq", "47-aq-bis", "47-aq-ter"] : List String).all (hasActiveArticle MxLaw.Gen.L_yucatan_ley_de_hacienda.law) = true ∧
    MxLaw.Gen.L_tamaulipas_ley_de_hacienda.law.id = "tamaulipas-ley-de-hacienda" ∧
    MxLaw.Gen.L_tamaulipas_ley_de_hacienda.law.edition = "2026-08-18" ∧
    MxLaw.Gen.L_tamaulipas_ley_de_hacienda.law.articles.length = 185 ∧
    (["52-octovicies", "52-duotricies", "52-tertricies", "52-quatertricies", "52-quintricies"] : List String).all (hasActiveArticle MxLaw.Gen.L_tamaulipas_ley_de_hacienda.law) = true ∧
    MxLaw.Gen.L_guanajuato_ley_de_hacienda.law.id = "guanajuato-ley-de-hacienda" ∧
    MxLaw.Gen.L_guanajuato_ley_de_hacienda.law.edition = "2025-12-31" ∧
    MxLaw.Gen.L_guanajuato_ley_de_hacienda.law.articles.length = 165 ∧
    (["78-f", "78-y"] : List String).all (hasActiveArticle MxLaw.Gen.L_guanajuato_ley_de_hacienda.law) = true ∧
    MxLaw.Gen.L_colima_ley_de_hacienda.law.id = "colima-ley-de-hacienda" ∧
    MxLaw.Gen.L_colima_ley_de_hacienda.law.edition = "2026-06-30" ∧
    MxLaw.Gen.L_colima_ley_de_hacienda.law.articles.length = 175 ∧
    (["41-z-bis-23", "41-z-bis-27", "41-z-bis-28"] : List String).all (hasActiveArticle MxLaw.Gen.L_colima_ley_de_hacienda.law) = true ∧
    MxLaw.Gen.L_zacatecas_ley_de_hacienda.law.id = "zacatecas-ley-de-hacienda" ∧
    MxLaw.Gen.L_zacatecas_ley_de_hacienda.law.edition = "2026-08-22" ∧
    MxLaw.Gen.L_zacatecas_ley_de_hacienda.law.articles.length = 153 ∧
    (["17", "35"] : List String).all (hasActiveArticle MxLaw.Gen.L_zacatecas_ley_de_hacienda.law) = true := by
  decide +kernel

end MxLaw.OptimizacionCarbono
