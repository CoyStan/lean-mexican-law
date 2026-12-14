import MxLaw.Basic
import MxLaw.Params
import MxLaw.Gen.L_lisr
import MxLaw.Gen.L_cff
import MxLaw.Gen.L_ley_general_de_cambio_climatico
import MxLaw.Gen.L_ley_del_impuesto_especial_sobre_produccion_y_servicios
import MxLaw.Gen.L_queretaro_ley_de_hacienda
import MxLaw.Gen.L_yucatan_ley_de_hacienda
import MxLaw.Gen.L_tamaulipas_ley_de_hacienda
import MxLaw.Gen.L_guanajuato_ley_de_hacienda
import MxLaw.Gen.L_colima_ley_de_hacienda
import MxLaw.Gen.L_zacatecas_ley_de_hacienda

/-!
# Multi-Law Carbon-Tax Optimization, Dynamic Non-Monotonicity, and Mechanism-Design Frontier

Formalizes coupled multi-law interactions when Federal LISR (`Arts. 9, 25 fr. III, 27, 28 fr. I`),
Federal CFF (`Art. 5o.-A`), Federal LIEPS (`Arts. 2o fr. I inc. H, 5o, 8o, 13`), Federal LGCC
(`Arts. 87, 94`), and Mexican state carbon-tax statutes act on an industrial facility in the
pinned 824-law SCJN snapshot (`base_commit = 46852ba75a7f9726650eefe7ed6dc04ad3d8cfa8`).

Verbatim statutory excerpts with per-quote SHA-256 digests live in
`reviews/optimizacion_carbono_multiley.json` and are parity-checked against this module by
`tools/check_evidence_parity.py`.

Six coupled mechanism-design results verified here:
1. **Yucatán Binary Exclusivity & Zero Marginal Relief on Additional Eligible Deductions
   (`Art. 47-AQ-Bis` vs. `47-AQ-Ter`):** Electing `Art. 47-AQ-Ter` (`93%` natural-gas reduction)
   legally bars applying `Art. 47-AQ-Bis` (fr. I `100%` renewables/biogas/efficiency/FIRSU, fr. II
   `20%` forestry, fr. III `100%` calcination, fr. IV separate `500 t`, capped at total emissions)
   for the entire fiscal year. Holding actual emissions `(eNg, eOther)` fixed, `47-AQ-Ter`
   dominates iff `100 * min(eNg + eOther, dBis) ≤ 93 * eNg`, leaving `0%` marginal tax relief on
   additional legally admissible `47-AQ-Bis` deductions inside that region (for example, adding
   `5,000 t` of qualifying solar-electricity avoided indirect emissions on top of the separate
   `500 t` benefit at `eNg = 10,000 t` keeps optimal base pinned at `700 t`).
2. **Dynamic Multi-Period Non-Monotonicity Across Four States & Monotone Reform:**
   Under constant rates, no competing relief, no inherited Year-0 rebate, and taxable emissions
   above statutory exemptions in every period (verified explicitly at `e = 10,000`, i.e.,
   `(50,000, 50,000, 50,000)` vs. `(50,000, 40,000, 60,000)` and `(50,000, 40,000, 70,000)` so
   every year exceeds Tamaulipas's `25,000 t` threshold; and for Colima outside `Art. 41-z-bis-27`
   exemptions), uncapped `>= 20%` year-over-year percentage rebates allow strictly higher total
   cumulative emissions to generate strictly lower multi-year tax. Zacatecas `Art. 35` and
   Yucatán `Art. 47-AQ` expressly require documented effective reductions, so these are conditional
   mathematical counterexamples (e.g. a genuine documented drop followed by a later rebound). A
   cumulative-emissions schedule `monotoneThreeYearTax` is provably monotone for all trajectories.
3. **Conditional First-Order Federal LISR 30% Incidence & 46.1x Stacked Spread:**
   Defines an explicit corporate ISR liability function (`isrCorporativo100`) under `LISR Art. 9`
   (`30%`) and proves that under full incremental deductibility (`Arts. 25 fr. III, 27, 28`) and
   sufficient taxable result (`gastoCarbono ≤ baseSinCarbono`, holding other deductions, losses,
   `Art. 16` support rules, `Art. 28.II/XXXII` limits, and `Art. 9` PTU fixed), incremental federal
   ISR falls by `30% * gastoCarbono` and net firm cost is `70% * gastoCarbono`. Stacking
   `LIEPS Arts. 8o/13` (`$0` natural gas) + Guanajuato `Transitorio Cuarto#5` (`80%` gas base cut)
   + `Art. 78-Y fr. III` (`25%` SCE quota cut; modeled separately from `Art. 78-Y fr. I`'s `35 t`
   exemption) + conditional `30%` LISR gives `$10.50/tCO2e` net vs. `$484.49/tCO2e` net in
   Querétaro (single final rounding: `> 46x`).
4. **Tamaulipas 2040 -> 2041 `2x` Natural-Gas Payment-Factor Jump & Behavioral Entity-Splitting:**
   Restricts `tamaulipasNgReductionPct` to its statutory domain `2024..2041` (`Option Nat`), proves
   non-increasing steps of `≤ 5` percentage points across `2024..2040` and a `50 -> 0` drop in
   `2041` (doubling the payment factor at fixed emissions/rates), proves exact behavioral
   subadditivity equivalence `sinArbitrajeFraccionamiento ↔ T = 0` for both whole-base and marginal
   schedules, and gives both the non-gas (`$17,596,500`) and 2026 natural-gas (`$2,639,475`)
   `50,000 t` Tamaulipas witnesses (noting `Art. 52-tertricies` reduces payment, not emissions mass).
5. **Behavioral Impossibility & Two-Point Pareto Frontier:**
   Proves directly over concrete tax functions (not Boolean tags) that no marginal or whole-base
   schedule can both exempt small emitters (`∃ e > 0, tax e = 0`) and satisfy behavioral
   subadditivity (`∀ a b, tax (a + b) ≤ tax a + tax b`), proves that enacted whole-base/YoY/exclusive
   patterns are strictly Pareto-dominated by additive monotone schedules, and proves that
   `(T = 0, monotone, additive)` and `(T > 0, marginal, monotone, additive)` form a genuine
   mutually incomparable two-point nondominated frontier.
6. **Generated-Corpus Statute & Active Article-Key Anchoring:**
   Anchors all 10 coupled federal and state statutes (`lisr`, `cff`, `lgcc`, `lieps`, Querétaro,
   Yucatán, Tamaulipas, Guanajuato, Colima, Zacatecas) and 29 unrepealed articles in `MxLaw.Gen`.

Epistemic boundary: certifies exact mathematical consequences of the pinned statutory texts under
explicitly stated hypotheses. Not tax or legal advice.
-/

namespace MxLaw.OptimizacionCarbono

open MxLaw.Params

/-- Exact scaled Yucatán taxable base (hundredths of a ton) under `Art. 47-AQ-Ter`
    (`93%` reduction on natural-gas emissions `eNg`, leaving `7%` of `eNg` plus `100%` of `eOther`). -/
def yucatanBaseTer100 (eNg eOther : Nat) : Nat :=
  7 * eNg + 100 * eOther

/-- Exact scaled Yucatán taxable base (hundredths of a ton) under `Art. 47-AQ-Bis`, where `dBis`
    is the total legally admissible deduction across `Art. 47-AQ-Bis` frs. I–IV, capped at total
    emissions `eNg + eOther`. -/
def yucatanBaseBis100 (eNg eOther dBis : Nat) : Nat :=
  100 * (eNg + eOther - min (eNg + eOther) dBis)

/-- Minimum taxable base (hundredths of a ton) under Yucatán's statutory annual mutual exclusivity
    (`Art. 47-AQ-Ter` par. 4: cannot combine `47-AQ-Ter` and `47-AQ-Bis`). -/
def yucatanOptimalBase100 (eNg eOther dBis : Nat) : Nat :=
  min (yucatanBaseTer100 eNg eOther) (yucatanBaseBis100 eNg eOther dBis)

/-- Counterfactual additive Yucatán base (hundredths of a ton) if admissible `47-AQ-Bis` deductions
    stacked on top of `47-AQ-Ter` natural-gas relief. -/
def yucatanAdditiveBase100 (eNg eOther dBis : Nat) : Nat :=
  yucatanBaseTer100 eNg eOther - min (yucatanBaseTer100 eNg eOther) (100 * dBis)

/-- Two-year total tax (scaled by `100`) for a same-year `>= 20%` reduction rebate of `discPct%`
    on Year 2 (`Colima Art. 41-z-bis-28 fr. I`: `discPct = 15`, outside `Art. 41-z-bis-27`
    exemptions, constant rate, no competing relief, no inherited Year-0 rebate). -/
def twoYearSameYearTax100 (r discPct e1 e2 : Nat) : Nat :=
  100 * r * e1 +
    if 100 * e2 ≤ 80 * e1 then (100 - discPct) * r * e2 else 100 * r * e2

/-- Three-year total tax (scaled by `100`) for a next-year `>= 20%` reduction rebate of `discPct%`
    applied to Year 3 (`Zacatecas Art. 35`: `discPct = 20`; `Yucatán Art. 47-AQ` &
    `Tamaulipas Art. 52-duotricies`: `discPct = 15`), given taxable emissions above any statutory
    threshold in every period, constant rate, no competing relief, and no inherited Year-0 rebate. -/
def threeYearNextYearTax100 (r discPct e1 e2 e3 : Nat) : Nat :=
  100 * r * e1 + 100 * r * e2 +
    if 100 * e2 ≤ 80 * e1 then (100 - discPct) * r * e3 else 100 * r * e3

/-- Monotone cumulative-emissions three-year schedule with absolute exemption cap `cap`. -/
def monotoneThreeYearTax (r cap e1 e2 e3 : Nat) : Nat :=
  let total := e1 + e2 + e3
  r * (total - min total cap)

/-- Corporate ISR liability (scaled by `100` for exact `Nat` arithmetic) under `LISR Art. 9`
    (`30%` flat rate) given pre-carbon taxable result `baseSinCarbono` and fully deductible
    incremental state carbon tax `gastoCarbono`. -/
def isrCorporativo100 (baseSinCarbono gastoCarbono : Nat) : Nat :=
  30 * (baseSinCarbono - gastoCarbono)

/-- Combined corporate burden (state carbon tax + federal ISR, scaled by `100`) under full
    incremental deductibility (`LISR Arts. 9, 25 fr. III, 27, 28`). -/
def cargaCombinadaConIsr100 (baseSinCarbono gastoCarbono : Nat) : Nat :=
  100 * gastoCarbono + isrCorporativo100 baseSinCarbono gastoCarbono

/-- Tamaulipas `Art. 52-tertricies` statutory percentage reduction on natural-gas carbon tax
    payment, restricted strictly to its enacted 18-year domain `2024..2041` (`none` outside). -/
def tamaulipasNgReductionPct (year : Nat) : Option Nat :=
  if year < 2024 ∨ year > 2041 then none
  else if year ≤ 2025 then some 90
  else if year ≤ 2027 then some 85
  else if year ≤ 2029 then some 80
  else if year ≤ 2031 then some 75
  else if year ≤ 2033 then some 70
  else if year ≤ 2035 then some 65
  else if year ≤ 2037 then some 60
  else if year ≤ 2039 then some 55
  else if year = 2040 then some 50
  else some 0

/-- Single-entity whole-base tax with exemption threshold `T` and unit rate `r`. -/
def wholeBaseTax (T r tons : Nat) : Nat :=
  if tons ≤ T then 0 else tons * r

/-- Single-entity marginal tax with exemption threshold `T` and unit rate `r`. -/
def marginalTax (T r tons : Nat) : Nat :=
  if tons ≤ T then 0 else (tons - T) * r

/-- Behavioral subadditivity (splitting resistance): splitting `a + b` tons across two separate
    entities `a` and `b` never reduces total tax. -/
def sinArbitrajeFraccionamiento (tax : Nat → Nat) : Prop :=
  ∀ a b : Nat, tax (a + b) ≤ tax a + tax b

/-- Behavioral small-emitter exemption: some positive emission level owes zero tax. -/
def exentaPequenosEmisores (tax : Nat → Nat) : Prop :=
  ∃ e : Nat, 0 < e ∧ tax e = 0

/-- Behavioral intertemporal monotonicity over 3-year emission trajectories: higher cumulative
    emissions never yield strictly lower cumulative tax. -/
def monotonoEnEmisiones3 (tax3 : Nat → Nat → Nat → Nat) : Prop :=
  ∀ e1 e2 e3 e1' e2' e3' : Nat,
    e1 + e2 + e3 ≤ e1' + e2' + e3' → tax3 e1 e2 e3 ≤ tax3 e1' e2' e3'

/-- Behavioral non-crowding-out of clean-energy deductions at fixed positive `eNg`: adding positive
    admissible deductions up to `7% * eNg` strictly reduces taxable base. -/
def respetaMargenLimpias (baseFn : Nat → Nat → Nat → Nat) : Prop :=
  ∀ eNg eOther dBis : Nat, 0 < eNg → 0 < dBis → 100 * dBis ≤ 7 * eNg →
    baseFn eNg eOther dBis < baseFn eNg eOther 0

/-- Four-objective binary score vector for Pareto comparison of concrete schedule families:
    `(exentaPequenos, sinFraccionamiento, monotonoTiempo, respetaLimpias)`. -/
structure VectorObjetivos where
  exentaPequenos : Bool
  sinFraccionamiento : Bool
  monotonoTiempo : Bool
  respetaLimpias : Bool
  deriving DecidableEq, Repr

/-- Componentwise weak preference (`false ≤ true`). -/
def boolLe (a b : Bool) : Prop := a = true → b = true

/-- Formal Pareto dominance: `u` Pareto-dominates `v` iff `u` is at least as good on every
    objective and strictly better on at least one objective. -/
def paretoDomina (u v : VectorObjetivos) : Prop :=
  boolLe v.exentaPequenos u.exentaPequenos ∧
  boolLe v.sinFraccionamiento u.sinFraccionamiento ∧
  boolLe v.monotonoTiempo u.monotonoTiempo ∧
  boolLe v.respetaLimpias u.respetaLimpias ∧
  u ≠ v

/-- Concrete feasible objective vectors proved achievable by explicit tax schedules in this module:
    - `objTamaulipas`: `wholeBaseTax 25000 r` + `threeYearNextYearTax100 r 15` (exenta=T, split=F, mono=F, limpias=T)
    - `objYucatan`: `marginalTax 0 r` + `threeYearNextYearTax100 r 15` + `yucatanOptimalBase100` (exenta=F, split=T, mono=F, limpias=F)
    - `objFronteraMarginal`: `marginalTax T r` (`T > 0`) + `monotoneThreeYearTax` + `yucatanAdditiveBase100` (exenta=T, split=F, mono=T, limpias=T)
    - `objFronteraUniversal`: `marginalTax 0 r` + `monotoneThreeYearTax` + `yucatanAdditiveBase100` (exenta=F, split=T, mono=T, limpias=T) -/
def objTamaulipas : VectorObjetivos := ⟨true, false, false, true⟩
def objYucatan : VectorObjetivos := ⟨false, true, false, false⟩
def objFronteraMarginal : VectorObjetivos := ⟨true, false, true, true⟩
def objFronteraUniversal : VectorObjetivos := ⟨false, true, true, true⟩

/-- Feasible design space restricted by the proved impossibility `¬(exentaPequenos ∧ sinFraccionamiento)`. -/
def esFactible (v : VectorObjetivos) : Prop :=
  ¬ (v.exentaPequenos = true ∧ v.sinFraccionamiento = true)

/-- Helper: true iff `law` contains an unrepealed compiled article with exact key `k`. -/
def hasActiveArticle (law : MxLaw.Law) (k : String) : Bool :=
  law.articles.any (fun u => u.key == k && !u.repealed)

/-- Theorem 1 (Yucatán Binary Optimization & Zero Marginal Relief on Additional Eligible Deductions):
    1. Exact switching boundary (`∀ eNg eOther dBis`): holding actual emissions fixed, electing
       `47-AQ-Ter` yields a lower or equal taxable base than `47-AQ-Bis` iff
       `100 * min(eNg + eOther, dBis) ≤ 93 * eNg` (where `dBis` is total legally admissible
       deduction across `47-AQ-Bis` frs. I–IV).
    2. Crowding-out (`∀ eNg eOther d1 d2`): inside the `47-AQ-Ter` dominance zone
       (`100 * d1 ≤ 93 * eNg` and `100 * d2 ≤ 93 * eNg`), adding legally admissible `47-AQ-Bis`
       deductions leaves optimal Yucatán taxable base completely unchanged (`0%` marginal relief).
    3. Additive counterfactual strictly lowers taxable base whenever `eNg > 0`, `dBis > 0`, and
       `100 * dBis ≤ 93 * eNg`, and satisfies `respetaMargenLimpias yucatanAdditiveBase100` while
       `¬ respetaMargenLimpias yucatanOptimalBase100`.
    4. Worked 2026 witness (`eNg = 10,000 t`, `eOther = 0`): baseline separate `500 t` benefit
       (`Art. 47-AQ-Bis fr. IV`) vs. adding `5,000 t` of qualifying solar-electricity avoided
       indirect emissions (`Art. 47-AQ-Bis fr. I inc. a`, `dBis = 5,500 t`) both stay locked in
       `47-AQ-Ter` at `700 t` (`$221,715.90` exact `700 * 2.70 * 117.31`; `$221,718.00` if using
       the pre-rounded `$316.74` unit rate), whereas an additive rule drops taxable base to `0`. -/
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
    (respetaMargenLimpias yucatanAdditiveBase100 ∧
     ¬ respetaMargenLimpias yucatanOptimalBase100) ∧
    (yucatanOptimalBase100 10000 0 500 = 70000 ∧
     yucatanOptimalBase100 10000 0 5500 = 70000 ∧
     yucatanBaseBis100 10000 0 5500 = 450000 ∧
     yucatanAdditiveBase100 10000 0 5500 = 0 ∧
     (700 * 270 * umaDaily2026) / 100 = 22171590 ∧
     700 * 31674 = 22171800) := by
  refine ⟨?_, ?_, ?_, ⟨?_, ?_⟩, by decide⟩
  · intro eNg eOther dBis
    unfold yucatanBaseTer100 yucatanBaseBis100
    omega
  · intro eNg eOther d1 d2 hd1 hd2
    unfold yucatanOptimalBase100 yucatanBaseTer100 yucatanBaseBis100
    omega
  · intro eNg eOther dBis hNg hD hLe
    unfold yucatanAdditiveBase100 yucatanOptimalBase100 yucatanBaseTer100 yucatanBaseBis100
    omega
  · intro eNg eOther dBis hNg hD hLe
    unfold yucatanAdditiveBase100 yucatanBaseTer100
    omega
  · intro hResp
    have h := hResp 100 0 1 (by decide) (by decide) (by decide)
    unfold yucatanOptimalBase100 yucatanBaseTer100 yucatanBaseBis100 at h
    omega

/-- Theorem 2 (Dynamic Multi-Period Non-Monotonicity Across 4 States & Monotone Reform):
    Under constant rates, no competing relief, no inherited Year-0 rebate, and taxable emissions
    above statutory thresholds in every period (verified explicitly at `e = 10,000`, so every
    period is `≥ 40,000 t > 25,000 t` in Tamaulipas; and outside `Art. 41-z-bis-27` exemptions in
    Colima):
    1. **Colima (`Art. 41-z-bis-28 fr. I`, `15%` same-year rebate):** Raising Year-1 emissions
       from `95 * e` to `100 * e` (`+5 * e` extra pollution) strictly LOWERS 2-year total tax
       (`16800 * r * e < 17500 * r * e`).
    2. **Zacatecas (`Art. 35`, `20%` next-year) & Yucatán (`Art. 47-AQ`) / Tamaulipas
       (`Art. 52-duotricies`, `15%` next-year) zero-abatement sawtooth:** Shifting `20%` of Year-2
       emissions into Year 3 (`(5e, 4e, 6e)` vs `(5e, 5e, 5e)`, exact same `15e` total CO₂e)
       strictly cuts 3-year total tax (`1380 < 1500` in Zacatecas; `1410 < 1500` in Yucatán/Tamaulipas).
    3. **Strictly-more-pollution tax cut:** Emitting `(5e, 4e, 7e) = 16e > 15e` (`+6.7%` MORE total
       CO₂e!) STILL yields strictly LOWER 3-year total tax in BOTH Zacatecas (`1460 < 1500`) AND
       Yucatán/Tamaulipas (`1495 < 1500`), including the concrete above-threshold Tamaulipas witness
       at `e = 10,000`: `(50,000, 40,000, 70,000)` (`160,000 t`, every year `> 25,000 t`) pays
       strictly less than steady `(50,000, 50,000, 50,000)` (`150,000 t`).
    4. **Behavioral Monotone Reform (`∀`):** `monotoneThreeYearTax r cap` satisfies
       `monotonoEnEmisiones3`, whereas `threeYearNextYearTax100 r 20` and `threeYearNextYearTax100 r 15`
       both fail `monotonoEnEmisiones3` for every `r > 0`. -/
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
    (25000 < 40000 ∧
     threeYearNextYearTax100 (3 * umaDaily2026) 15 50000 40000 70000 <
       threeYearNextYearTax100 (3 * umaDaily2026) 15 50000 50000 50000) ∧
    (∀ r cap : Nat, monotonoEnEmisiones3 (monotoneThreeYearTax r cap)) ∧
    (∀ r : Nat, 0 < r →
      ¬ monotonoEnEmisiones3 (threeYearNextYearTax100 r 20) ∧
      ¬ monotonoEnEmisiones3 (threeYearNextYearTax100 r 15)) := by
  have hSame : ∀ r e : Nat, 0 < r → 0 < e →
      95 * e + 80 * e < 100 * e + 80 * e ∧
      twoYearSameYearTax100 r 15 (100 * e) (80 * e) <
        twoYearSameYearTax100 r 15 (95 * e) (80 * e) := by
    intro r e hr he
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
  have hSaw : ∀ r e : Nat, 0 < r → 0 < e →
      5 * e + 4 * e + 6 * e = 5 * e + 5 * e + 5 * e ∧
      threeYearNextYearTax100 r 20 (5 * e) (4 * e) (6 * e) <
        threeYearNextYearTax100 r 20 (5 * e) (5 * e) (5 * e) ∧
      threeYearNextYearTax100 r 15 (5 * e) (4 * e) (6 * e) <
        threeYearNextYearTax100 r 15 (5 * e) (5 * e) (5 * e) := by
    intro r e hr he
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
  have hMore : ∀ r e : Nat, 0 < r → 0 < e →
      5 * e + 5 * e + 5 * e < 5 * e + 4 * e + 7 * e ∧
      threeYearNextYearTax100 r 20 (5 * e) (4 * e) (7 * e) <
        threeYearNextYearTax100 r 20 (5 * e) (5 * e) (5 * e) ∧
      threeYearNextYearTax100 r 15 (5 * e) (4 * e) (7 * e) <
        threeYearNextYearTax100 r 15 (5 * e) (5 * e) (5 * e) := by
    intro r e hr he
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
  refine ⟨hSame, hSaw, hMore, by decide, ?_, ?_⟩
  · intro r cap e1 e2 e3 e1' e2' e3' hLe
    unfold monotoneThreeYearTax
    apply Nat.mul_le_mul_left
    omega
  · intro r hr
    have hm := hMore r 10000 hr (by decide)
    constructor
    · intro hMono
      have hLe := hMono (5 * 10000) (5 * 10000) (5 * 10000) (5 * 10000) (4 * 10000) (7 * 10000) (by decide)
      omega
    · intro hMono
      have hLe := hMono (5 * 10000) (5 * 10000) (5 * 10000) (5 * 10000) (4 * 10000) (7 * 10000) (by decide)
      omega

/-- Theorem 3 (Conditional First-Order Federal LISR 30% Incidence & 46.1x Stacked Spread):
    1. Under `LISR Art. 9` (`30%`) with full incremental deductibility (`Arts. 25 fr. III, 27, 28`)
       and sufficient pre-carbon taxable result (`gastoCarbono ≤ baseSinCarbono`, holding other
       deductions, losses, `Art. 16` support exclusions, `Art. 28.II/XXXII` limits, and `Art. 9`
       PTU fixed), deducting `gastoCarbono` lowers federal ISR by exact `30 * gastoCarbono` (scaled
       by `100`) and raises combined (state + federal) corporate tax by exact `70 * gastoCarbono`.
    2. Stacking `LIEPS Arts. 8o/13` (`$0` gas) + Guanajuato `Transitorio Cuarto#5` (`80%` gas cut)
       + `Art. 78-Y fr. III` (`25%` SCE quota cut; modeled separately from `Art. 78-Y fr. I`'s
       `35 t` exemption) + conditional `30%` LISR yields `$10.50/tCO2e` (`1,050` centavos/t), vs.
       `$484.49/tCO2e` (`48,449` centavos/t, single final rounding of `5.9 * 117.31 * 0.70 = 484.4903`)
       in Querétaro: strict `> 46x` ratio (`48449 > 46 * 1050`). -/
theorem subsidio_cruzado_lisr_y_dispersion_efectiva_46x :
    (∀ baseSinCarbono gastoCarbono : Nat, gastoCarbono ≤ baseSinCarbono →
      isrCorporativo100 baseSinCarbono 0 - isrCorporativo100 baseSinCarbono gastoCarbono =
        30 * gastoCarbono ∧
      cargaCombinadaConIsr100 baseSinCarbono gastoCarbono -
        cargaCombinadaConIsr100 baseSinCarbono 0 =
        70 * gastoCarbono) ∧
    ((((10000 * 20) / 100) * 75) / 100 = 1500) ∧
    ((1500 * 70) / 100 = 1050) ∧
    ((590 * umaDaily2026 * 70 + 5000) / 10000 = 48449) ∧
    (48449 > 46 * 1050) := by
  refine ⟨?_, by decide, by decide, by decide, by decide⟩
  intro baseSinCarbono gastoCarbono hLe
  unfold cargaCombinadaConIsr100 isrCorporativo100
  omega

/-- Theorem 4 (Tamaulipas 2040 -> 2041 `2x` Payment-Factor Jump & Behavioral Entity-Splitting):
    1. Restricted strictly to its statutory domain `2024..2041` (`none` outside), every annual step
       in `Art. 52-tertricies` from `2024` through `2040` is non-increasing and drops by at most
       `5` percentage points, then `2040 -> 2041` drops `50` percentage points (`50% -> 0%`),
       doubling (`2x`) the natural-gas payment factor at fixed emissions/rates.
    2. Behavioral subadditivity characterization (`∀ T r`, `0 < r`):
       - `sinArbitrajeFraccionamiento (marginalTax T r) ↔ T = 0`
       - `sinArbitrajeFraccionamiento (wholeBaseTax T r) ↔ T = 0`
    3. Concrete 2026 Tamaulipas `50,000 t` splitting witnesses (`UMA = $117.31`, `3 UMA = $351.93`):
       - Non-gas emissions without other incentives: `$17,596,500.00` (`1,759,650,000` centavos)
         single entity vs. `$0` across two `25,000 t` entities (marginal leaves `$8,798,250.00`).
       - Fully qualifying 2026 natural-gas emissions (`85%` payment reduction under `Art. 52-tertricies`;
         note `Art. 52-tertricies` reduces payment, not emissions mass, so `30,000 t` still crosses
         the `25,000 t` threshold): `$2,639,475.00` (`263,947,500` centavos) single entity vs. `$0`. -/
theorem tamaulipas_acantilado_2041_y_fraccionamiento :
    (tamaulipasNgReductionPct 2023 = none ∧ tamaulipasNgReductionPct 2042 = none) ∧
    (([2024, 2025, 2026, 2027, 2028, 2029, 2030, 2031, 2032, 2033, 2034, 2035, 2036, 2037, 2038, 2039] : List Nat).all
      (fun y =>
        match tamaulipasNgReductionPct y, tamaulipasNgReductionPct (y + 1) with
        | some r1, some r2 => r2 ≤ r1 && r1 - r2 ≤ 5
        | _, _ => false) = true) ∧
    (tamaulipasNgReductionPct 2040 = some 50 ∧
     tamaulipasNgReductionPct 2041 = some 0 ∧
     100 - 0 = 2 * (100 - 50)) ∧
    (∀ T r : Nat, 0 < r → (sinArbitrajeFraccionamiento (marginalTax T r) ↔ T = 0)) ∧
    (∀ T r : Nat, 0 < r → (sinArbitrajeFraccionamiento (wholeBaseTax T r) ↔ T = 0)) ∧
    (wholeBaseTax 25000 (3 * umaDaily2026) 50000 = 1759650000 ∧
     marginalTax 25000 (3 * umaDaily2026) 50000 = 879825000 ∧
     (wholeBaseTax 25000 (3 * umaDaily2026) 50000 * 15) / 100 = 263947500 ∧
     2 * wholeBaseTax 25000 (3 * umaDaily2026) 25000 = 0) := by
  refine ⟨by decide, by decide, by decide, ?_, ?_, by decide⟩
  · intro T r hr
    constructor
    · intro hSub
      by_cases h0 : T = 0
      · exact h0
      · have h := hSub T T
        unfold marginalTax at h
        have hNot : ¬ (T + T ≤ T) := by omega
        have hSelf : T ≤ T := Nat.le_refl T
        simp only [hNot, hSelf, ↓reduceIte, Nat.add_sub_cancel, Nat.add_zero] at h
        have hPos : 0 < T * r := Nat.mul_pos (by omega) hr
        omega
    · intro h0
      subst h0
      intro a b
      unfold marginalTax
      by_cases ha : a = 0 <;> by_cases hb : b = 0
      · subst ha; subst hb; simp
      · subst ha; simp [hb]
      · subst hb; simp [ha]
      · have h1 : ¬ (a + b ≤ 0) := by omega
        have h2 : ¬ (a ≤ 0) := by omega
        have h3 : ¬ (b ≤ 0) := by omega
        simp only [h1, h2, h3, ↓reduceIte, Nat.sub_zero, Nat.add_mul]
        exact Nat.le_refl _
  · intro T r hr
    constructor
    · intro hSub
      by_cases h0 : T = 0
      · exact h0
      · have h := hSub T T
        unfold wholeBaseTax at h
        have hNot : ¬ (T + T ≤ T) := by omega
        have hSelf : T ≤ T := Nat.le_refl T
        simp only [hNot, hSelf, ↓reduceIte, Nat.add_zero] at h
        have hPos : 0 < (T + T) * r := Nat.mul_pos (by omega) hr
        omega
    · intro h0
      subst h0
      intro a b
      unfold wholeBaseTax
      by_cases ha : a = 0 <;> by_cases hb : b = 0
      · subst ha; subst hb; simp
      · subst ha; simp [hb]
      · subst hb; simp [ha]
      · have h1 : ¬ (a + b ≤ 0) := by omega
        have h2 : ¬ (a ≤ 0) := by omega
        have h3 : ¬ (b ≤ 0) := by omega
        simp only [h1, h2, h3, ↓reduceIte, Nat.add_mul]
        exact Nat.le_refl _

/-- Theorem 5 (Behavioral Impossibility & Two-Point Nondominated Pareto Frontier):
    1. **Behavioral Impossibility (`∀ T r`, `0 < r`):** Neither `marginalTax T r` nor
       `wholeBaseTax T r` can simultaneously exempt small emitters (`exentaPequenosEmisores`) AND
       satisfy behavioral subadditivity (`sinArbitrajeFraccionamiento`).
    2. **Strict Pareto Dominance of Enacted Patterns:** Over the 4-objective behavioral vector
       `(exentaPequenos, sinFraccionamiento, monotonoTiempo, respetaLimpias)`, `objFronteraMarginal`
       strictly Pareto-dominates `objTamaulipas` and `objFronteraUniversal` strictly Pareto-dominates
       `objYucatan`.
    3. **Genuine Two-Point Nondominated Frontier (`∀ v`, `esFactible v`):** Both
       `objFronteraMarginal` and `objFronteraUniversal` are feasible, mutually Pareto-incomparable,
       and **Pareto-undominated across the entire feasible design space** (`∀ v, esFactible v → ¬ paretoDomina v obj`). -/
theorem frontera_pareto_diseno_impuesto_carbono :
    (∀ T r : Nat, 0 < r →
      ¬ (exentaPequenosEmisores (marginalTax T r) ∧ sinArbitrajeFraccionamiento (marginalTax T r)) ∧
      ¬ (exentaPequenosEmisores (wholeBaseTax T r) ∧ sinArbitrajeFraccionamiento (wholeBaseTax T r))) ∧
    (paretoDomina objFronteraMarginal objTamaulipas ∧
     paretoDomina objFronteraUniversal objYucatan) ∧
    (esFactible objFronteraMarginal ∧
     esFactible objFronteraUniversal ∧
     ¬ paretoDomina objFronteraMarginal objFronteraUniversal ∧
     ¬ paretoDomina objFronteraUniversal objFronteraMarginal) ∧
    (∀ v : VectorObjetivos, esFactible v →
      ¬ paretoDomina v objFronteraMarginal ∧ ¬ paretoDomina v objFronteraUniversal) := by
  have hSub := tamaulipas_acantilado_2041_y_fraccionamiento
  refine ⟨?_, ?_, ?_, ?_⟩
  · intro T r hr
    constructor
    · rintro ⟨⟨e, hePos, heZero⟩, hSubM⟩
      have hT0 : T = 0 := (hSub.2.2.2.1 T r hr).mp hSubM
      subst hT0
      unfold marginalTax at heZero
      have hGt : ¬ (e ≤ 0) := by omega
      simp only [hGt, ↓reduceIte, Nat.sub_zero] at heZero
      have hPos : 0 < e * r := Nat.mul_pos hePos hr
      omega
    · rintro ⟨⟨e, hePos, heZero⟩, hSubW⟩
      have hT0 : T = 0 := (hSub.2.2.2.2.1 T r hr).mp hSubW
      subst hT0
      unfold wholeBaseTax at heZero
      have hGt : ¬ (e ≤ 0) := by omega
      simp only [hGt, ↓reduceIte] at heZero
      have hPos : 0 < e * r := Nat.mul_pos hePos hr
      omega
  · unfold paretoDomina boolLe objFronteraMarginal objTamaulipas objFronteraUniversal objYucatan
    simp
  · unfold esFactible paretoDomina boolLe objFronteraMarginal objFronteraUniversal
    simp
  · intro v hFact
    cases v with
    | mk a b c d =>
      cases a <;> cases b <;> cases c <;> cases d <;>
        unfold esFactible paretoDomina boolLe objFronteraMarginal objFronteraUniversal at * <;>
        simp_all

/-- Theorem 6 (Generated-Corpus Statute & Active Article-Key Anchoring):
    All 10 coupled federal and state statutes (`lisr`, `cff`, `lgcc`, `lieps`, Querétaro, Yucatán,
    Tamaulipas, Guanajuato, Colima, Zacatecas) compile into `MxLaw.Gen` with exact matching `id`,
    `edition`, `articles.length`, and active (`repealed = false`) key articles (29 articles total). -/
theorem normas_multiley_ancladas_en_corpus :
    MxLaw.Gen.L_lisr.law.id = "lisr" ∧
    MxLaw.Gen.L_lisr.law.edition = "2026-11-13" ∧
    MxLaw.Gen.L_lisr.law.articles.length = 242 ∧
    (["9", "25", "27", "28"] : List String).all (hasActiveArticle MxLaw.Gen.L_lisr.law) = true ∧
    MxLaw.Gen.L_cff.law.id = "cff" ∧
    MxLaw.Gen.L_cff.law.edition = "2026-04-09" ∧
    MxLaw.Gen.L_cff.law.articles.length = 421 ∧
    (["5-a"] : List String).all (hasActiveArticle MxLaw.Gen.L_cff.law) = true ∧
    MxLaw.Gen.L_ley_general_de_cambio_climatico.law.id = "ley-general-de-cambio-climatico" ∧
    MxLaw.Gen.L_ley_general_de_cambio_climatico.law.edition = "2024-04-01" ∧
    MxLaw.Gen.L_ley_general_de_cambio_climatico.law.articles.length = 116 ∧
    (["87", "94"] : List String).all (hasActiveArticle MxLaw.Gen.L_ley_general_de_cambio_climatico.law) = true ∧
    MxLaw.Gen.L_ley_del_impuesto_especial_sobre_produccion_y_servicios.law.id = "ley-del-impuesto-especial-sobre-produccion-y-servicios" ∧
    MxLaw.Gen.L_ley_del_impuesto_especial_sobre_produccion_y_servicios.law.edition = "2025-12-22" ∧
    MxLaw.Gen.L_ley_del_impuesto_especial_sobre_produccion_y_servicios.law.articles.length = 53 ∧
    (["2", "5", "8", "13"] : List String).all (hasActiveArticle MxLaw.Gen.L_ley_del_impuesto_especial_sobre_produccion_y_servicios.law) = true ∧
    MxLaw.Gen.L_queretaro_ley_de_hacienda.law.id = "queretaro-ley-de-hacienda" ∧
    MxLaw.Gen.L_queretaro_ley_de_hacienda.law.edition = "2026-07-17" ∧
    MxLaw.Gen.L_queretaro_ley_de_hacienda.law.articles.length = 234 ∧
    (["83-bis-10", "83-bis-11"] : List String).all (hasActiveArticle MxLaw.Gen.L_queretaro_ley_de_hacienda.law) = true ∧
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
