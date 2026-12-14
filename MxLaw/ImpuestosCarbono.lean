import MxLaw.Basic
import MxLaw.Params
import MxLaw.Gen.L_tamaulipas_ley_de_hacienda
import MxLaw.Gen.L_morelos_ley_de_hacienda
import MxLaw.Gen.L_queretaro_ley_de_hacienda
import MxLaw.Gen.L_guanajuato_ley_de_hacienda
import MxLaw.Gen.L_edomex_codigo_financiero
import MxLaw.Gen.L_cdmx_codigo_fiscal
import MxLaw.Gen.L_ley_del_impuesto_especial_sobre_produccion_y_servicios

/-!
# Mexican Subnational and Federal Carbon Taxes: 32-State Atlas, Cliffs, GWP Inversion, and EU CBAM Offset Model

Formalizes structural and arithmetic findings from scanning all 79 state fiscal/hacienda laws
across all 32 Mexican states plus Federal LIEPS (Arts. 2o fr. I inc. H, 5o, 8o, 13) in the
pinned 824-law SCJN snapshot (`base_commit = 46852ba75a7f9726650eefe7ed6dc04ad3d8cfa8`).
Verbatim statutory excerpts (with per-quote SHA-256 digests and raw SCJN invalidation checks)
live in `reviews/impuestos_carbono_mexico_audit.json` and are verified against this module by
`tools/check_evidence_parity.py`.

Key findings verified here:
1. **Complete 32-State Ledger (79 state fiscal laws scanned):** 11 states with GHG carbon-tax
   texts carrying no raw SCJN invalidation notice (`6` UMA-indexed + `5` fixed-MXN), 1 state
   whose GHG carbon tax was explicitly invalidated by the SCJN (`Baja California`,
   `Controversia Constitucional 119/2020`, effective `2024-03-15`, excluded from the active
   rate ranking), 9 states with non-GHG environmental/ecological/extraction taxes, and 11
   states with none in pinned fiscal laws (`11 + 1 + 9 + 11 = 32`).
2. **11.9x Statutory Price Spread (UMA effective `2026-02-01` = `$117.31`):** Across the 11
   uninvalidated states, list-derived minimum is `$58.00/tCO2e` (Estado de México) and maximum
   is `$692.13/tCO2e` (Querétaro, `5.9 UMA`).
3. **Tamaulipas `$8.80M MXN` Whole-Base Cliff (`Art. 52-quatertricies`):** Under an annual
   constant-UMA no-incentives model of literal `Art. 52-quatertricies` + `52-octovicies` +
   `52-quintricies` (`3 UMA/t`; monthly payment/reconciliation governed by `Art. 52-novovicies`),
   `25,000 t = $0` vs. `25,001 t = $8,798,601.93 MXN` (whereas a marginal excess rule owes
   `$351.93`).
4. **Morelos Dual-Branch SCE Model (`Art. 58-quinquies-4` + Dec 31, 2024 `Transitorio Tercero`):**
   Models both branches of the federal SCE operational-phase condition (`sceOperativo : Bool`).
   While `sceOperativo = false` (current pre-operational status), a non-SCE plant at `99,999 t`
   owes `$10,323,176.76` (floor centavos; `$10,323,176.77` nearest centavo; quarterly payment
   under `Art. 58-quinquies-5`), over 10x the `$1,000,000` flat fee of a `1,000,000 t` SCE
   plant, with `+$500,000` single-ton step cliffs at `1,000,001 t` and `2,000,001 t`. Once
   `sceOperativo = true`, `Transitorio Tercero` (`transitory:tercero#13`) excludes SCE
   participants from payment (`$0`).
5. **CDMX / Edomex 1-Ton Monthly Cliffs vs. Guanajuato Marginal Exemption:** Exact `999 kg ->
   1,000 kg` jumps in CDMX (`$60`) and Edomex (`$58`) vs. Guanajuato's continuous marginal
   `35 t` rule (`∀ t ≥ 35`).
6. **Cross-State IPCC GWP Inversion:** Proved directly over the structured state records:
   IPCC AR5 states (`CH4 = 28`, `N2O = 265`) weight methane strictly heavier than Morelos
   (`CH4 = 23`), while Morelos weights nitrous oxide (`N2O = 296`) strictly heavier than AR5.
7. **Conditional EU CBAM Art. 9 Offset Model:** Under the explicit economic-model assumption
   that `rState ≤ pCbam` and EU CBAM Art. 9 credits only cash tax effectively paid (`(T - k) * rState`)
   and not domestic offsets `k` priced at `cOff > 0`, offsetting strictly increases an EU
   exporter's combined cost by exact `k * cOff`, while strictly saving a domestic non-exporter
   `k * (rState - cOff)` whenever `0 < k` and `cOff < rState`.

Epistemic boundary: certifies exact arithmetic consequences of the pinned statutory texts and
explicitly stated models. Absence of a raw SCJN invalidation notice does not establish
nationwide current collection without checking annual state Leyes de Ingresos, administrative
rules, or individual amparo injunctions. Not tax or legal advice.
-/

namespace MxLaw.ImpuestosCarbono

open MxLaw.Params

/-- Rounded 2026 MXN centavos per ton for display of an UMA-indexed rate given in hundredths
    of an UMA (using `umaDaily2026 = 11731` centavos, effective `2026-02-01`). -/
def umaHundredthsToCentavos2026 (umaHundredths : Nat) : Centavos :=
  (umaHundredths * umaDaily2026 + 50) / 100

/-- Classification of each of Mexico's 32 states across the 79 pinned state fiscal laws. -/
inductive ClasificacionEntidad where
  | geiVigenteSinNotaInvalidez
  | geiInvalidadoScjn
  | otroAmbientalOExtraccion
  | sinImpuestoAmbientalEnFiscales
  deriving DecidableEq, Repr

/-- One row of the exhaustive 32-state jurisdiction ledger. -/
structure RegistroEntidad32 where
  state : String
  fiscalLawCount : Nat
  clasificacion : ClasificacionEntidad
  deriving DecidableEq, Repr

/-- Exhaustive 32-state ledger derived from all 79 state fiscal/hacienda laws in our corpus. -/
def padron32Estados : List RegistroEntidad32 := [
  { state := "Aguascalientes", fiscalLawCount := 2, clasificacion := .sinImpuestoAmbientalEnFiscales },
  { state := "Baja California", fiscalLawCount := 3, clasificacion := .geiInvalidadoScjn },
  { state := "Baja California Sur", fiscalLawCount := 2, clasificacion := .sinImpuestoAmbientalEnFiscales },
  { state := "Campeche", fiscalLawCount := 3, clasificacion := .otroAmbientalOExtraccion },
  { state := "Chiapas", fiscalLawCount := 2, clasificacion := .otroAmbientalOExtraccion },
  { state := "Chihuahua", fiscalLawCount := 1, clasificacion := .sinImpuestoAmbientalEnFiscales },
  { state := "Ciudad de México", fiscalLawCount := 1, clasificacion := .geiVigenteSinNotaInvalidez },
  { state := "Coahuila", fiscalLawCount := 2, clasificacion := .otroAmbientalOExtraccion },
  { state := "Colima", fiscalLawCount := 2, clasificacion := .geiVigenteSinNotaInvalidez },
  { state := "Durango", fiscalLawCount := 3, clasificacion := .geiVigenteSinNotaInvalidez },
  { state := "Estado de México", fiscalLawCount := 1, clasificacion := .geiVigenteSinNotaInvalidez },
  { state := "Guanajuato", fiscalLawCount := 2, clasificacion := .geiVigenteSinNotaInvalidez },
  { state := "Guerrero", fiscalLawCount := 3, clasificacion := .otroAmbientalOExtraccion },
  { state := "Hidalgo", fiscalLawCount := 3, clasificacion := .sinImpuestoAmbientalEnFiscales },
  { state := "Jalisco", fiscalLawCount := 3, clasificacion := .sinImpuestoAmbientalEnFiscales },
  { state := "Michoacán", fiscalLawCount := 3, clasificacion := .sinImpuestoAmbientalEnFiscales },
  { state := "Morelos", fiscalLawCount := 3, clasificacion := .geiVigenteSinNotaInvalidez },
  { state := "Nayarit", fiscalLawCount := 3, clasificacion := .otroAmbientalOExtraccion },
  { state := "Nuevo León", fiscalLawCount := 3, clasificacion := .otroAmbientalOExtraccion },
  { state := "Oaxaca", fiscalLawCount := 3, clasificacion := .otroAmbientalOExtraccion },
  { state := "Puebla", fiscalLawCount := 3, clasificacion := .sinImpuestoAmbientalEnFiscales },
  { state := "Querétaro", fiscalLawCount := 3, clasificacion := .geiVigenteSinNotaInvalidez },
  { state := "Quintana Roo", fiscalLawCount := 3, clasificacion := .otroAmbientalOExtraccion },
  { state := "San Luis Potosí", fiscalLawCount := 3, clasificacion := .geiVigenteSinNotaInvalidez },
  { state := "Sinaloa", fiscalLawCount := 3, clasificacion := .sinImpuestoAmbientalEnFiscales },
  { state := "Sonora", fiscalLawCount := 3, clasificacion := .sinImpuestoAmbientalEnFiscales },
  { state := "Tabasco", fiscalLawCount := 3, clasificacion := .otroAmbientalOExtraccion },
  { state := "Tamaulipas", fiscalLawCount := 2, clasificacion := .geiVigenteSinNotaInvalidez },
  { state := "Tlaxcala", fiscalLawCount := 1, clasificacion := .sinImpuestoAmbientalEnFiscales },
  { state := "Veracruz", fiscalLawCount := 1, clasificacion := .sinImpuestoAmbientalEnFiscales },
  { state := "Yucatán", fiscalLawCount := 3, clasificacion := .geiVigenteSinNotaInvalidez },
  { state := "Zacatecas", fiscalLawCount := 3, clasificacion := .geiVigenteSinNotaInvalidez }
]

/-- How an uninvalidated state carbon tax indexes its statutory rate. -/
inductive TipoCuota where
  | pesosFijos (centavos : Centavos)
  | umaIndexada (umaHundredths : Nat)
  deriving DecidableEq, Repr

/-- Status of the statutory GWP conversion table in the pinned SCJN plain-text capture. -/
inductive EstadoTablaGwp where
  | presenteEnTexto
  | incorporadoExternamenteDof2015
  | omitidaEnTextoScjn
  deriving DecidableEq, Repr

/-- Structured record of one uninvalidated enacted state GHG carbon tax. -/
structure ImpuestoCarbonoEstatal where
  state : String
  lawId : String
  cuota : TipoCuota
  rateCentavos2026 : Centavos
  thresholdTons : Nat
  hasWholeBaseCliff : Bool
  hasOffsetMechanism : Bool
  naturalGasReduction2026Pct : Nat
  gwpTableStatus : EstadoTablaGwp
  gwpCh4 : Option Nat
  gwpN2o : Option Nat
  deriving DecidableEq, Repr

/-- Record of Baja California's SCJN-invalidated historical GHG provision (`CC 119/2020`). -/
structure ProvisionInvalidadaScjn where
  state : String := "Baja California"
  lawId : String := "baja-california-ley-de-hacienda"
  scjnRuling : String := "Controversia Constitucional 119/2020"
  effectiveDate : String := "2024-03-15"
  affectedArticleCount : Nat := 10
  deriving DecidableEq, Repr

def bajaCaliforniaInvalidadoScjn : ProvisionInvalidadaScjn := {}

/-- All 11 uninvalidated enacted state GHG carbon taxes ordered by 2026 statutory rate
    (centavos/tCO2e), parity-checked against `reviews/impuestos_carbono_mexico_audit.json`. -/
def estadosCarbonoVigentes2026 : List ImpuestoCarbonoEstatal := [
  { state := "Estado de México", lawId := "edomex-codigo-financiero",
    cuota := .pesosFijos 5800, rateCentavos2026 := 5800, thresholdTons := 1,
    hasWholeBaseCliff := true, hasOffsetMechanism := false, naturalGasReduction2026Pct := 0,
    gwpTableStatus := .presenteEnTexto, gwpCh4 := some 28, gwpN2o := some 265 },
  { state := "Ciudad de México", lawId := "cdmx-codigo-fiscal",
    cuota := .pesosFijos 6000, rateCentavos2026 := 6000, thresholdTons := 1,
    hasWholeBaseCliff := true, hasOffsetMechanism := false, naturalGasReduction2026Pct := 0,
    gwpTableStatus := .presenteEnTexto, gwpCh4 := some 28, gwpN2o := some 265 },
  { state := "Durango", lawId := "durango-ley-de-hacienda",
    cuota := .pesosFijos 10000, rateCentavos2026 := 10000, thresholdTons := 0,
    hasWholeBaseCliff := false, hasOffsetMechanism := false, naturalGasReduction2026Pct := 0,
    gwpTableStatus := .presenteEnTexto, gwpCh4 := some 28, gwpN2o := some 265 },
  { state := "Guanajuato", lawId := "guanajuato-ley-de-hacienda",
    cuota := .pesosFijos 10000, rateCentavos2026 := 10000, thresholdTons := 35,
    hasWholeBaseCliff := false, hasOffsetMechanism := false, naturalGasReduction2026Pct := 80,
    gwpTableStatus := .presenteEnTexto, gwpCh4 := some 28, gwpN2o := some 265 },
  { state := "Morelos", lawId := "morelos-ley-de-hacienda",
    cuota := .umaIndexada 88, rateCentavos2026 := umaHundredthsToCentavos2026 88, thresholdTons := 0,
    hasWholeBaseCliff := false, hasOffsetMechanism := false, naturalGasReduction2026Pct := 0,
    gwpTableStatus := .presenteEnTexto, gwpCh4 := some 23, gwpN2o := some 296 },
  { state := "Zacatecas", lawId := "zacatecas-ley-de-hacienda",
    cuota := .pesosFijos 25000, rateCentavos2026 := 25000, thresholdTons := 0,
    hasWholeBaseCliff := false, hasOffsetMechanism := false, naturalGasReduction2026Pct := 0,
    gwpTableStatus := .omitidaEnTextoScjn, gwpCh4 := none, gwpN2o := none },
  { state := "Yucatán", lawId := "yucatan-ley-de-hacienda",
    cuota := .umaIndexada 270, rateCentavos2026 := umaHundredthsToCentavos2026 270, thresholdTons := 0,
    hasWholeBaseCliff := false, hasOffsetMechanism := true, naturalGasReduction2026Pct := 93,
    gwpTableStatus := .omitidaEnTextoScjn, gwpCh4 := none, gwpN2o := none },
  { state := "San Luis Potosí", lawId := "san-luis-potosi-ley-de-hacienda",
    cuota := .umaIndexada 300, rateCentavos2026 := umaHundredthsToCentavos2026 300, thresholdTons := 0,
    hasWholeBaseCliff := false, hasOffsetMechanism := false, naturalGasReduction2026Pct := 0,
    gwpTableStatus := .omitidaEnTextoScjn, gwpCh4 := none, gwpN2o := none },
  { state := "Tamaulipas", lawId := "tamaulipas-ley-de-hacienda",
    cuota := .umaIndexada 300, rateCentavos2026 := umaHundredthsToCentavos2026 300, thresholdTons := 25000,
    hasWholeBaseCliff := true, hasOffsetMechanism := true, naturalGasReduction2026Pct := 85,
    gwpTableStatus := .omitidaEnTextoScjn, gwpCh4 := none, gwpN2o := none },
  { state := "Colima", lawId := "colima-ley-de-hacienda",
    cuota := .umaIndexada 500, rateCentavos2026 := umaHundredthsToCentavos2026 500, thresholdTons := 0,
    hasWholeBaseCliff := false, hasOffsetMechanism := true, naturalGasReduction2026Pct := 0,
    gwpTableStatus := .omitidaEnTextoScjn, gwpCh4 := none, gwpN2o := none },
  { state := "Querétaro", lawId := "queretaro-ley-de-hacienda",
    cuota := .umaIndexada 590, rateCentavos2026 := umaHundredthsToCentavos2026 590, thresholdTons := 0,
    hasWholeBaseCliff := false, hasOffsetMechanism := true, naturalGasReduction2026Pct := 0,
    gwpTableStatus := .incorporadoExternamenteDof2015, gwpCh4 := none, gwpN2o := none }
]

/-- Minimum statutory rate across a non-empty list of state carbon-tax records. -/
def minRateCentavos (xs : List ImpuestoCarbonoEstatal) : Option Centavos :=
  match xs with
  | [] => none
  | h :: t => some (t.foldl (fun acc x => min acc x.rateCentavos2026) h.rateCentavos2026)

/-- Maximum statutory rate across a non-empty list of state carbon-tax records. -/
def maxRateCentavos (xs : List ImpuestoCarbonoEstatal) : Option Centavos :=
  match xs with
  | [] => none
  | h :: t => some (t.foldl (fun acc x => max acc x.rateCentavos2026) h.rateCentavos2026)

/-- Tamaulipas annual constant-UMA no-incentives model of literal Art. 52-quatertricies +
    Art. 52-octovicies (8.5 UMA) minus Art. 52-quintricies (5.5 UMA) = 3 UMA/t (`35,193`
    centavos/t from `2026-02-01`). Monthly payment/reconciliation is governed by Art. 52-novovicies. -/
def tamaulipasTaxLiteral2026 (tons : Nat) : Centavos :=
  if tons ≤ 25000 then 0 else tons * (3 * umaDaily2026)

/-- Marginal counterfactual for Tamaulipas taxing only tons exceeding 25,000. -/
def tamaulipasTaxMarginal2026 (tons : Nat) : Centavos :=
  if tons ≤ 25000 then 0 else (tons - 25000) * (3 * umaDaily2026)

/-- Morelos Art. 58-quinquies-4 general rate (`0.88 UMA/t`, exact integer centavo floor using
    `umaDaily2026 = 11731` effective `2026-02-01`; quarterly payments under Art. 58-quinquies-5). -/
def morelosGeneralTaxFloor2026 (tons : Nat) : Centavos :=
  (tons * 88 * umaDaily2026) / 100

/-- Morelos Art. 58-quinquies-4 nearest-centavo rounding (`+ 50 / 100`). -/
def morelosGeneralTaxNearest2026 (tons : Nat) : Centavos :=
  (tons * 88 * umaDaily2026 + 50) / 100

/-- Morelos Art. 58-quinquies-4 SCE flat-fee schedule combined with Dec 31, 2024 Transitorio
    Tercero (`transitory:tercero#13`). Restricted to eligible SCE participants emitting at
    least `100,000` tCO2e/year (`none` below `100,000`). Once `sceOperativo = true`,
    Transitorio Tercero excludes SCE participants (`some 0`). -/
def morelosSceTax (sceOperativo : Bool) (tons : Nat) : Option Centavos :=
  if tons < 100000 then none
  else if sceOperativo then some 0
  else if tons ≤ 1000000 then some 100000000
  else if tons ≤ 2000000 then some 150000000
  else some 200000000

/-- Whole-base monthly tax in centavos for emissions measured in kilograms (`1000 kg = 1 ton`),
    where `kg < 1000` pays 0 and `kg ≥ 1000` pays proportional rate on the whole mass. -/
def monthlyWholeBaseKgTax (rateCentavosPerTon : Centavos) (kg : Nat) : Centavos :=
  if kg < 1000 then 0 else (kg * rateCentavosPerTon) / 1000

/-- Guanajuato Art. 78-F + Art. 78-Y marginal exemption (`$100/t` only on tons exceeding 35). -/
def guanajuatoAnnualTax (tons : Nat) : Centavos :=
  if tons ≤ 35 then 0 else (tons - 35) * 10000

/-- Conditional economic model of combined Mexico + EU CBAM cost assuming `rState ≤ pCbam` and
    that EU CBAM Art. 9 deducts only the cash state carbon tax effectively paid (`(T - k) * rState`)
    and does not credit domestic offset certificates `k` purchased at unit cost `cOff`. -/
def combinedCostWithOffsets (T k pCbam rState cOff : Nat) : Nat :=
  let cashStateTax := (T - k) * rState
  let offsetSpend := k * cOff
  let cbamPayable := T * pCbam - cashStateTax
  cashStateTax + offsetSpend + cbamPayable

/-- Pure domestic non-exporter cost (zero CBAM exposure) when offsetting `k` of `T` tons. -/
def domesticCostWithOffsets (T k rState cOff : Nat) : Nat :=
  (T - k) * rState + k * cOff

/-- Helper: true iff `law` contains an unrepealed compiled article with exact key `k`. -/
def hasActiveArticle (law : MxLaw.Law) (k : String) : Bool :=
  law.articles.any (fun u => u.key == k && !u.repealed)

/-- Theorem 1 (Tamaulipas `$8.80M` Single-Ton Whole-Base Cliff): Under the annual constant-UMA
    no-incentives model of literal Art. 52-quatertricies + 52-octovicies + 52-quintricies
    (`3 UMA = $351.93/t` from `2026-02-01`), emitting `25,000 t` owes `$0` while emitting
    `25,001 t` owes `$8,798,601.93 MXN` (`879,860,193` centavos), whereas a marginal exemption
    on the excess ton owes `$351.93 MXN` (`25,001x` cliff jump). -/
theorem tamaulipas_25000t_whole_base_cliff_2026 :
    tamaulipasTaxLiteral2026 25000 = 0 ∧
    tamaulipasTaxLiteral2026 25001 = 879860193 ∧
    tamaulipasTaxMarginal2026 25001 = 35193 ∧
    tamaulipasTaxLiteral2026 25001 = 25001 * tamaulipasTaxMarginal2026 25001 := by
  decide

/-- Theorem 2 (Morelos Dual-Branch SCE Model & `$500,000` Step Cliffs):
    - Below `100,000 t`, `morelosSceTax` returns `none` (outside the SCE flat-fee table).
    - While `sceOperativo = false` (pre-operational phase), a non-SCE plant at `99,999 t` owes
      `$10,323,176.76` (floor) / `$10,323,176.77` (nearest centavo), over `10x` the `$1,000,000`
      flat fee of a `1,000,000 t` SCE plant, and crossing `1,000,000 -> 1,000,001 t` or
      `2,000,000 -> 2,000,001 t` jumps by `+$500,000 MXN` on one ton.
    - Once `sceOperativo = true`, Dec 31, 2024 `Transitorio Tercero` (`transitory:tercero#13`)
      excludes SCE participants completely (`some 0`). -/
theorem morelos_sce_regressive_inversion_and_cliffs_2026 :
    morelosSceTax false 0 = none ∧
    morelosSceTax false 99999 = none ∧
    morelosGeneralTaxFloor2026 99999 = 1032317676 ∧
    morelosGeneralTaxNearest2026 99999 = 1032317677 ∧
    morelosSceTax false 100000 = some 100000000 ∧
    morelosSceTax false 1000000 = some 100000000 ∧
    morelosSceTax false 1000001 = some 150000000 ∧
    morelosSceTax false 2000000 = some 150000000 ∧
    morelosSceTax false 2000001 = some 200000000 ∧
    morelosGeneralTaxFloor2026 99999 > 10 * 100000000 ∧
    morelosSceTax true 1000000 = some 0 ∧
    morelosSceTax true 2500000 = some 0 := by
  decide

/-- Theorem 3 (CDMX / Edomex 1-Ton Monthly Cliffs vs. Guanajuato Marginal Exemption):
    Crossing from `999 kg` to `1,000 kg` jumps tax from `$0` to `$60.00` in CDMX and `$58.00`
    in Estado de México, whereas Guanajuato's `35 t` exemption is strictly marginal (`+$100/t`
    for every integer ton `t ≥ 35`, zero cliff). -/
theorem cdmx_edomex_monthly_cliff_vs_guanajuato_marginal :
    monthlyWholeBaseKgTax 6000 999 = 0 ∧
    monthlyWholeBaseKgTax 6000 1000 = 6000 ∧
    monthlyWholeBaseKgTax 5800 999 = 0 ∧
    monthlyWholeBaseKgTax 5800 1000 = 5800 ∧
    guanajuatoAnnualTax 35 = 0 ∧
    guanajuatoAnnualTax 36 = 10000 ∧
    (∀ t : Nat, 35 ≤ t → guanajuatoAnnualTax (t + 1) = guanajuatoAnnualTax t + 10000) := by
  refine ⟨by decide, by decide, by decide, by decide, by decide, by decide, ?_⟩
  intro t ht
  unfold guanajuatoAnnualTax
  by_cases h1 : t + 1 ≤ 35
  · omega
  · by_cases h2 : t ≤ 35
    · have hEq : t = 35 := by omega
      subst hEq
      decide
    · have hSub : t + 1 - 35 = (t - 35) + 1 := by omega
      simp [h1, h2, hSub, Nat.add_mul]

/-- Theorem 4 (Cross-State IPCC GWP Inversion over Structured State Records):
    Directly over `estadosCarbonoVigentes2026`, all four AR5 states (`Estado de México`,
    `Ciudad de México`, `Durango`, `Guanajuato`) record `gwpCh4 = some 28` and `gwpN2o = some 265`,
    whereas `Morelos` records `gwpCh4 = some 23` and `gwpN2o = some 296`: methane is weighted
    strictly heavier in AR5 states (`28 > 23`) while nitrous oxide is weighted strictly heavier
    in Morelos (`296 > 265`). -/
theorem gwp_cross_state_inversion_ch4_vs_n2o :
    (estadosCarbonoVigentes2026.filter (fun s => s.gwpCh4 == some 28 && s.gwpN2o == some 265)).length = 4 ∧
    (estadosCarbonoVigentes2026.filter (fun s => s.state == "Morelos" && s.gwpCh4 == some 23 && s.gwpN2o == some 296)).length = 1 ∧
    (estadosCarbonoVigentes2026.filter (fun s =>
      match s.gwpCh4, s.gwpN2o with
      | some ch4, some n2o => ch4 > 23 && 296 > n2o
      | _, _ => false)).length = 4 := by
  decide

/-- Theorem 5 (Conditional Economic Model: EU CBAM Art. 9 Offset Double-Payment vs. Domestic Split):
    Under the explicit model assumptions `k ≤ T`, `rState ≤ pCbam`, and cash-only CBAM Art. 9
    deduction of `(T - k) * rState`, offsetting `k > 0` tons at `cOff > 0` strictly INCREASES
    an EU exporter's combined (Mexico + EU CBAM) cost by exact `k * cOff`, while for a domestic
    non-exporter with `cOff < rState` the exact same offset strictly SAVES `k * (rState - cOff)`. -/
theorem cbam_art9_offset_double_payment_and_domestic_split
    (T k pCbam rState cOff : Nat)
    (hk : k ≤ T) (hLe : rState ≤ pCbam) :
    combinedCostWithOffsets T k pCbam rState cOff =
      combinedCostWithOffsets T 0 pCbam rState cOff + k * cOff ∧
    (0 < k → 0 < cOff →
      combinedCostWithOffsets T 0 pCbam rState cOff <
        combinedCostWithOffsets T k pCbam rState cOff) ∧
    (cOff ≤ rState →
      domesticCostWithOffsets T k rState cOff + k * (rState - cOff) =
        domesticCostWithOffsets T 0 rState cOff) ∧
    (0 < k → cOff < rState →
      domesticCostWithOffsets T k rState cOff <
        domesticCostWithOffsets T 0 rState cOff) := by
  have hCashLe : (T - k) * rState ≤ T * pCbam := by
    calc
      (T - k) * rState ≤ T * rState := Nat.mul_le_mul_right rState (Nat.sub_le T k)
      _ ≤ T * pCbam := Nat.mul_le_mul_left T hLe
  have hCash0Le : T * rState ≤ T * pCbam := Nat.mul_le_mul_left T hLe
  have hCombEq :
      combinedCostWithOffsets T k pCbam rState cOff =
        combinedCostWithOffsets T 0 pCbam rState cOff + k * cOff := by
    unfold combinedCostWithOffsets
    simp only [Nat.sub_zero, Nat.zero_mul, Nat.add_zero]
    omega
  have hDomEq : cOff ≤ rState →
      domesticCostWithOffsets T k rState cOff + k * (rState - cOff) =
        domesticCostWithOffsets T 0 rState cOff := by
    intro hcLe
    unfold domesticCostWithOffsets
    simp only [Nat.sub_zero, Nat.zero_mul, Nat.add_zero]
    have hSplit : (T - k) * rState + k * rState = T * rState := by
      rw [← Nat.add_mul, Nat.sub_add_cancel hk]
    have hK : k * cOff + k * (rState - cOff) = k * rState := by
      rw [← Nat.mul_add, Nat.add_sub_of_le hcLe]
    omega
  refine ⟨hCombEq, ?_, hDomEq, ?_⟩
  · intro hkPos hcPos
    rw [hCombEq]
    have hProdPos : 0 < k * cOff := Nat.mul_pos hkPos hcPos
    omega
  · intro hkPos hcLt
    have hEq := hDomEq (Nat.le_of_lt hcLt)
    have hDiffPos : 0 < rState - cOff := Nat.sub_pos_of_lt hcLt
    have hProdPos : 0 < k * (rState - cOff) := Nat.mul_pos hkPos hDiffPos
    omega

/-- Theorem 6 (Exhaustive 32-State Ledger & List-Derived 2026 Price Spread):
    All 32 rows of `padron32Estados` have distinct state names and sum to 79 state fiscal laws:
    11 uninvalidated GHG states (`6` UMA-indexed + `5` fixed-MXN), 1 SCJN-invalidated GHG state
    (`Baja California`, `CC 119/2020`), 9 other environmental/extraction states, and 11 with none.
    List-derived minimum (`5,800` centavos) and maximum (`69,213` centavos) across the 11
    uninvalidated states satisfy `max > 11 * min`. -/
theorem carbon_tax_atlas_partition_and_spread_2026 :
    padron32Estados.length = 32 ∧
    (padron32Estados.map (·.state)).eraseDups.length = 32 ∧
    (padron32Estados.map (·.fiscalLawCount)).sum = 79 ∧
    (padron32Estados.filter (fun r => r.clasificacion == .geiVigenteSinNotaInvalidez)).length = 11 ∧
    (padron32Estados.filter (fun r => r.clasificacion == .geiInvalidadoScjn)).length = 1 ∧
    (padron32Estados.filter (fun r => r.clasificacion == .otroAmbientalOExtraccion)).length = 9 ∧
    (padron32Estados.filter (fun r => r.clasificacion == .sinImpuestoAmbientalEnFiscales)).length = 11 ∧
    estadosCarbonoVigentes2026.length = 11 ∧
    (estadosCarbonoVigentes2026.filter (fun s => match s.cuota with | .umaIndexada _ => true | _ => false)).length = 6 ∧
    (estadosCarbonoVigentes2026.filter (fun s => s.hasWholeBaseCliff)).length = 3 ∧
    (estadosCarbonoVigentes2026.filter (fun s => s.hasOffsetMechanism)).length = 4 ∧
    (estadosCarbonoVigentes2026.filter (fun s => s.naturalGasReduction2026Pct > 0)).length = 3 ∧
    (estadosCarbonoVigentes2026.filter (fun s => s.gwpTableStatus == .presenteEnTexto)).length = 5 ∧
    (estadosCarbonoVigentes2026.filter (fun s => s.gwpTableStatus == .incorporadoExternamenteDof2015)).length = 1 ∧
    (estadosCarbonoVigentes2026.filter (fun s => s.gwpTableStatus == .omitidaEnTextoScjn)).length = 5 ∧
    bajaCaliforniaInvalidadoScjn.state = "Baja California" ∧
    minRateCentavos estadosCarbonoVigentes2026 = some 5800 ∧
    maxRateCentavos estadosCarbonoVigentes2026 = some 69213 ∧
    69213 > 11 * 5800 := by
  decide

/-- Theorem 7 (Generated-Corpus Statute & Article-Key Anchoring): Six headline state fiscal
    codes plus Federal LIEPS compile into `MxLaw.Gen` with exact matching `id`, `edition`,
    `articles.length`, AND active (`repealed = false`) key carbon-tax article identifiers. -/
theorem carbon_tax_statutes_anchored_in_generated_corpus :
    MxLaw.Gen.L_tamaulipas_ley_de_hacienda.law.id = "tamaulipas-ley-de-hacienda" ∧
    MxLaw.Gen.L_tamaulipas_ley_de_hacienda.law.edition = "2026-08-18" ∧
    MxLaw.Gen.L_tamaulipas_ley_de_hacienda.law.articles.length = 185 ∧
    (["52-octovicies", "52-quatertricies", "52-quintricies"] : List String).all
      (hasActiveArticle MxLaw.Gen.L_tamaulipas_ley_de_hacienda.law) = true ∧
    MxLaw.Gen.L_morelos_ley_de_hacienda.law.id = "morelos-ley-de-hacienda" ∧
    MxLaw.Gen.L_morelos_ley_de_hacienda.law.edition = "2026-03-02" ∧
    MxLaw.Gen.L_morelos_ley_de_hacienda.law.articles.length = 246 ∧
    (["58-quinquies-3", "58-quinquies-4"] : List String).all
      (hasActiveArticle MxLaw.Gen.L_morelos_ley_de_hacienda.law) = true ∧
    MxLaw.Gen.L_queretaro_ley_de_hacienda.law.id = "queretaro-ley-de-hacienda" ∧
    MxLaw.Gen.L_queretaro_ley_de_hacienda.law.edition = "2026-07-17" ∧
    MxLaw.Gen.L_queretaro_ley_de_hacienda.law.articles.length = 234 ∧
    (["83-bis-10", "83-bis-11"] : List String).all
      (hasActiveArticle MxLaw.Gen.L_queretaro_ley_de_hacienda.law) = true ∧
    MxLaw.Gen.L_guanajuato_ley_de_hacienda.law.id = "guanajuato-ley-de-hacienda" ∧
    MxLaw.Gen.L_guanajuato_ley_de_hacienda.law.edition = "2025-12-31" ∧
    MxLaw.Gen.L_guanajuato_ley_de_hacienda.law.articles.length = 165 ∧
    (["78-e", "78-f", "78-y"] : List String).all
      (hasActiveArticle MxLaw.Gen.L_guanajuato_ley_de_hacienda.law) = true ∧
    MxLaw.Gen.L_edomex_codigo_financiero.law.id = "edomex-codigo-financiero" ∧
    MxLaw.Gen.L_edomex_codigo_financiero.law.edition = "2026-10-01" ∧
    MxLaw.Gen.L_edomex_codigo_financiero.law.articles.length = 654 ∧
    (["69-s", "69-s-bis", "69-s-ter"] : List String).all
      (hasActiveArticle MxLaw.Gen.L_edomex_codigo_financiero.law) = true ∧
    MxLaw.Gen.L_cdmx_codigo_fiscal.law.id = "cdmx-codigo-fiscal" ∧
    MxLaw.Gen.L_cdmx_codigo_fiscal.law.edition = "2026-10-08" ∧
    MxLaw.Gen.L_cdmx_codigo_fiscal.law.articles.length = 624 ∧
    (["164-ter-1", "164-ter-2", "164-ter-3"] : List String).all
      (hasActiveArticle MxLaw.Gen.L_cdmx_codigo_fiscal.law) = true ∧
    MxLaw.Gen.L_ley_del_impuesto_especial_sobre_produccion_y_servicios.law.id = "ley-del-impuesto-especial-sobre-produccion-y-servicios" ∧
    MxLaw.Gen.L_ley_del_impuesto_especial_sobre_produccion_y_servicios.law.edition = "2025-12-22" ∧
    MxLaw.Gen.L_ley_del_impuesto_especial_sobre_produccion_y_servicios.law.articles.length = 53 ∧
    (["2", "5", "8", "13"] : List String).all
      (hasActiveArticle MxLaw.Gen.L_ley_del_impuesto_especial_sobre_produccion_y_servicios.law) = true := by
  decide +kernel

end MxLaw.ImpuestosCarbono
