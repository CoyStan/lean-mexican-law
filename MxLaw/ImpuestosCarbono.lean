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
# Mexican Subnational and Federal Carbon Taxes: Rate Dispersion, Whole-Base Cliffs, GWP Inversion, and EU CBAM Offset Interaction

Formalizes structural and arithmetic findings from scanning all 79 state fiscal/hacienda laws
across all 32 Mexican states plus Federal LIEPS Art. 2o fr. I inc. H in the pinned 824-law
SCJN snapshot (`base_commit = 46852ba75a7f9726650eefe7ed6dc04ad3d8cfa8`). Verbatim statutory
excerpts live in `reviews/impuestos_carbono_mexico_audit.json` and are parity-checked against
this file by `tools/check_evidence_parity.py`.

Key findings verified here:
1. **32-State Partition (79 state fiscal laws scanned):** 12 states with enacted GHG/CO2e
   carbon taxes (6 UMA-indexed, 6 fixed-MXN), 2 states with non-GHG environmental taxes
   (Nuevo León criteria pollutants; Coahuila quarry extraction), and 18 states with no GHG
   carbon tax in pinned fiscal laws.
2. **11.9x Statutory Price Spread (2026 UMA = `$117.31`):** Ranges from `$58.00/tCO2e`
   (Estado de México) to `$692.13/tCO2e` (Querétaro, `5.9 UMA`).
3. **Tamaulipas `$8.80M MXN` Whole-Base Cliff (`Art. 52-quatertricies`):** Literal text
   exempts taxpayers *"mientras sus emisiones no excedan las 25,000 toneladas anuales"* without
   marginal *"por el excedente"* wording: `25,000 t = $0` vs. `25,001 t = $8,798,601.93 MXN`.
4. **Morelos Regressive SCE Inversion & `$500,000` Step Cliffs (`Art. 58-quinquies-4`):**
   A non-SCE plant at `99,999 t` owes `$10,323,176.76` (`0.88 UMA/t`), over 10x the flat
   `$1,000,000` fee of a federal SCE participant emitting `1,000,000 t`, while SCE brackets
   jump by `+$500,000` on a single ton at `1,000,001 t` and `2,000,001 t`.
5. **CDMX / Edomex 1-Ton Monthly Cliffs vs. Guanajuato Marginal Exemption:** Exact `999 kg -> 1,000 kg`
   jumps in CDMX (`$60`) and Edomex (`$58`) contrasted with Guanajuato's marginal `35 t` rule.
6. **Cross-State IPCC GWP Inversion:** Morelos (IPCC TAR: `CH4 = 23`, `N2O = 296`) weights
   methane strictly lighter and nitrous oxide strictly heavier than AR5 states (`CH4 = 28`,
   `N2O = 265`).
7. **EU CBAM Art. 9 Offset Double-Payment Law:** Under the model where EU CBAM deducts only
   cash carbon tax effectively paid in Mexico and not domestic offset certificates, using
   offsets increases combined MX+EU cost by exact `k * cOff` for CBAM-covered exporters while
   saving `k * (rState - cOff)` for domestic non-exporters when `cOff < rState`.

Epistemic boundary: certifies exact arithmetic consequences of the pinned statutory texts and
explicitly stated economic models. Effective collection may also depend on annual state
Leyes de Ingresos, administrative rules, or judicial amparo injunctions; this is not tax or
legal advice.
-/

namespace MxLaw.ImpuestosCarbono

open MxLaw.Params

/-- Rounded 2026 MXN centavos per ton for an UMA-indexed rate given in hundredths of an UMA. -/
def umaHundredthsToCentavos2026 (umaHundredths : Nat) : Centavos :=
  (umaHundredths * umaDaily2026 + 50) / 100

/-- How a state carbon tax indexes its statutory rate. -/
inductive TipoCuota where
  | pesosFijos (centavos : Centavos)
  | umaIndexada (umaHundredths : Nat)
  | combustiblePos (centavosPorTonCo2 : Centavos)
  deriving DecidableEq, Repr

/-- Status of the statutory GWP conversion table in the pinned SCJN plain-text capture. -/
inductive EstadoTablaGwp where
  | presenteEnTexto
  | omitidaEnTextoScjn
  | tablaFactorCombustible
  deriving DecidableEq, Repr

/-- Record of one enacted state GHG carbon tax in our 824-law corpus. -/
structure ImpuestoCarbonoEstatal where
  state : String
  lawId : String
  cuota : TipoCuota
  rateCentavos2026 : Centavos
  hasWholeBaseCliff : Bool
  hasOffsetMechanism : Bool
  naturalGasReduction2026Pct : Nat
  gwpTableStatus : EstadoTablaGwp
  deriving DecidableEq, Repr

/-- Exact 32-state partition from scanning all 79 state fiscal/hacienda laws in the corpus. -/
structure ParticionCarbonoEstados where
  totalStates : Nat := 32
  stateFiscalLawsScanned : Nat := 79
  ghgCarbonTaxStates : Nat := 12
  nonGhgEnvironmentalTaxStates : Nat := 2
  noGhgTaxInPinnedFiscalLaws : Nat := 18
  deriving DecidableEq, Repr

def particionEstados2026 : ParticionCarbonoEstados := {}

/-- All 12 enacted state GHG carbon taxes ordered by 2026 statutory rate (centavos/tCO2e),
    parity-checked against `reviews/impuestos_carbono_mexico_audit.json`. -/
def estadosCarbono2026 : List ImpuestoCarbonoEstatal := [
  { state := "Estado de México", lawId := "edomex-codigo-financiero",
    cuota := .pesosFijos 5800, rateCentavos2026 := 5800,
    hasWholeBaseCliff := true, hasOffsetMechanism := false, naturalGasReduction2026Pct := 0,
    gwpTableStatus := .presenteEnTexto },
  { state := "Ciudad de México", lawId := "cdmx-codigo-fiscal",
    cuota := .pesosFijos 6000, rateCentavos2026 := 6000,
    hasWholeBaseCliff := true, hasOffsetMechanism := false, naturalGasReduction2026Pct := 0,
    gwpTableStatus := .presenteEnTexto },
  { state := "Durango", lawId := "durango-ley-de-hacienda",
    cuota := .pesosFijos 10000, rateCentavos2026 := 10000,
    hasWholeBaseCliff := false, hasOffsetMechanism := false, naturalGasReduction2026Pct := 0,
    gwpTableStatus := .presenteEnTexto },
  { state := "Guanajuato", lawId := "guanajuato-ley-de-hacienda",
    cuota := .pesosFijos 10000, rateCentavos2026 := 10000,
    hasWholeBaseCliff := false, hasOffsetMechanism := false, naturalGasReduction2026Pct := 80,
    gwpTableStatus := .presenteEnTexto },
  { state := "Morelos", lawId := "morelos-ley-de-hacienda",
    cuota := .umaIndexada 88, rateCentavos2026 := umaHundredthsToCentavos2026 88,
    hasWholeBaseCliff := false, hasOffsetMechanism := false, naturalGasReduction2026Pct := 0,
    gwpTableStatus := .presenteEnTexto },
  { state := "Baja California", lawId := "baja-california-ley-de-hacienda",
    cuota := .combustiblePos 17000, rateCentavos2026 := 17000,
    hasWholeBaseCliff := false, hasOffsetMechanism := false, naturalGasReduction2026Pct := 0,
    gwpTableStatus := .tablaFactorCombustible },
  { state := "Zacatecas", lawId := "zacatecas-ley-de-hacienda",
    cuota := .pesosFijos 25000, rateCentavos2026 := 25000,
    hasWholeBaseCliff := false, hasOffsetMechanism := false, naturalGasReduction2026Pct := 0,
    gwpTableStatus := .omitidaEnTextoScjn },
  { state := "Yucatán", lawId := "yucatan-ley-de-hacienda",
    cuota := .umaIndexada 270, rateCentavos2026 := umaHundredthsToCentavos2026 270,
    hasWholeBaseCliff := false, hasOffsetMechanism := true, naturalGasReduction2026Pct := 93,
    gwpTableStatus := .omitidaEnTextoScjn },
  { state := "San Luis Potosí", lawId := "san-luis-potosi-ley-de-hacienda",
    cuota := .umaIndexada 300, rateCentavos2026 := umaHundredthsToCentavos2026 300,
    hasWholeBaseCliff := false, hasOffsetMechanism := false, naturalGasReduction2026Pct := 0,
    gwpTableStatus := .omitidaEnTextoScjn },
  { state := "Tamaulipas", lawId := "tamaulipas-ley-de-hacienda",
    cuota := .umaIndexada 300, rateCentavos2026 := umaHundredthsToCentavos2026 300,
    hasWholeBaseCliff := true, hasOffsetMechanism := true, naturalGasReduction2026Pct := 85,
    gwpTableStatus := .omitidaEnTextoScjn },
  { state := "Colima", lawId := "colima-ley-de-hacienda",
    cuota := .umaIndexada 500, rateCentavos2026 := umaHundredthsToCentavos2026 500,
    hasWholeBaseCliff := false, hasOffsetMechanism := true, naturalGasReduction2026Pct := 0,
    gwpTableStatus := .omitidaEnTextoScjn },
  { state := "Querétaro", lawId := "queretaro-ley-de-hacienda",
    cuota := .umaIndexada 590, rateCentavos2026 := umaHundredthsToCentavos2026 590,
    hasWholeBaseCliff := false, hasOffsetMechanism := true, naturalGasReduction2026Pct := 0,
    gwpTableStatus := .omitidaEnTextoScjn }
]

/-- Tamaulipas literal Art. 52-octovicies (8.5 UMA) minus Art. 52-quintricies (5.5 UMA) = 3 UMA/t,
    with Art. 52-quatertricies whole-base exemption while `tons ≤ 25000`. -/
def tamaulipasTaxLiteral2026 (tons : Nat) : Centavos :=
  if tons ≤ 25000 then 0 else tons * (3 * umaDaily2026)

/-- Marginal counterfactual for Tamaulipas taxing only tons exceeding 25,000. -/
def tamaulipasTaxMarginal2026 (tons : Nat) : Centavos :=
  if tons ≤ 25000 then 0 else (tons - 25000) * (3 * umaDaily2026)

/-- Morelos Art. 58-quinquies-4 general rate (`0.88 UMA/t`, floor to centavos) for non-SCE taxpayers. -/
def morelosGeneralTax2026 (tons : Nat) : Centavos :=
  (tons * 88 * umaDaily2026) / 100

/-- Morelos Art. 58-quinquies-4 flat annual fee table (in centavos) for federal SCE participants
    emitting at least 100,000 tCO2e/year. -/
def morelosSceFlatTax (tons : Nat) : Centavos :=
  if tons ≤ 1000000 then 100000000
  else if tons ≤ 2000000 then 150000000
  else 200000000

/-- Whole-base monthly tax in centavos for emissions measured in kilograms (`1000 kg = 1 ton`),
    where `kg < 1000` pays 0 and `kg ≥ 1000` pays proportional rate on the whole mass. -/
def monthlyWholeBaseKgTax (rateCentavosPerTon : Centavos) (kg : Nat) : Centavos :=
  if kg < 1000 then 0 else (kg * rateCentavosPerTon) / 1000

/-- Guanajuato Art. 78-F + Art. 78-Y marginal exemption (`$100/t` only on tons exceeding 35). -/
def guanajuatoAnnualTax (tons : Nat) : Centavos :=
  if tons ≤ 35 then 0 else (tons - 35) * 10000

/-- Combined Mexico + EU CBAM cost when an exporter pays state carbon tax `rState` on `T - k`
    tons in cash, buys `k` domestic offset tons at unit price `cOff`, and EU CBAM Art. 9
    charges `pCbam` per ton minus only the cash state tax effectively paid (`(T - k) * rState`). -/
def combinedCostWithOffsets (T k pCbam rState cOff : Nat) : Nat :=
  let cashStateTax := (T - k) * rState
  let offsetSpend := k * cOff
  let cbamPayable := T * pCbam - cashStateTax
  cashStateTax + offsetSpend + cbamPayable

/-- Pure domestic non-exporter cost (zero CBAM exposure) when offsetting `k` of `T` tons. -/
def domesticCostWithOffsets (T k rState cOff : Nat) : Nat :=
  (T - k) * rState + k * cOff

/-- Theorem 1 (Tamaulipas `$8.80M` Single-Ton Whole-Base Cliff): Under literal Art. 52-quatertricies
    + 52-octovicies + 52-quintricies (`3 UMA = $351.93/t` in 2026), emitting `25,000 t` owes `$0`
    while emitting `25,001 t` owes `$8,798,601.93 MXN` (`879,860,193` centavos), whereas a
    marginal exemption on the excess ton owes `$351.93 MXN` (`25,001x` cliff jump). -/
theorem tamaulipas_25000t_whole_base_cliff_2026 :
    tamaulipasTaxLiteral2026 25000 = 0 ∧
    tamaulipasTaxLiteral2026 25001 = 879860193 ∧
    tamaulipasTaxMarginal2026 25001 = 35193 ∧
    tamaulipasTaxLiteral2026 25001 = 25001 * tamaulipasTaxMarginal2026 25001 := by
  decide

/-- Theorem 2 (Morelos Regressive SCE Inversion & `$500,000` Step Cliffs): Under Art. 58-quinquies-4,
    a non-SCE plant emitting `99,999 t` owes `$10,323,176.76` (more than `10x` the `$1,000,000`
    flat fee of a federal SCE participant emitting `1,000,000 t`, i.e., over `10x` more CO2),
    and the SCE flat-fee table jumps by `+$500,000 MXN` on a single extra ton at both `1,000,001 t`
    and `2,000,001 t`. -/
theorem morelos_sce_regressive_inversion_and_cliffs_2026 :
    morelosGeneralTax2026 99999 = 1032317676 ∧
    morelosSceFlatTax 1000000 = 100000000 ∧
    morelosGeneralTax2026 99999 > 10 * morelosSceFlatTax 1000000 ∧
    morelosSceFlatTax 1000001 - morelosSceFlatTax 1000000 = 50000000 ∧
    morelosSceFlatTax 2000001 - morelosSceFlatTax 2000000 = 50000000 := by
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

/-- Theorem 4 (Cross-State IPCC GWP Inversion): Enacted state carbon statutes assign opposite
    relative weights to the same physical molecules: IPCC AR5 states (CDMX, Edomex, Durango,
    Guanajuato) weight methane strictly heavier than Morelos (`28 > 23`), while Morelos (IPCC
    TAR) weights nitrous oxide strictly heavier than AR5 states (`296 > 265`). -/
theorem gwp_cross_state_inversion_ch4_vs_n2o :
    let ch4_ar5 := 28
    let ch4_morelos := 23
    let n2o_ar5 := 265
    let n2o_morelos := 296
    ch4_ar5 > ch4_morelos ∧ n2o_morelos > n2o_ar5 := by
  decide

/-- Theorem 5 (Universal EU CBAM Art. 9 Offset Double-Payment vs. Domestic Arbitrage Split):
    Under the model where `rState ≤ pCbam` and EU CBAM Art. 9 credits only cash carbon tax
    effectively paid (`(T - k) * rState`), offsetting `k > 0` tons at positive unit price `cOff`
    strictly INCREASES an EU exporter's combined (Mexico + EU CBAM) carbon cost by exact
    `k * cOff`, whereas for a non-exporting domestic facility with `cOff < rState` the exact
    same offset strictly SAVES `k * (rState - cOff)`. -/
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
  refine ⟨hCombEq, ?_, ?_⟩
  · intro hkPos hcPos
    rw [hCombEq]
    have hProdPos : 0 < k * cOff := Nat.mul_pos hkPos hcPos
    omega
  · intro hcLe
    unfold domesticCostWithOffsets
    simp only [Nat.sub_zero, Nat.zero_mul, Nat.add_zero]
    have hSplit : (T - k) * rState + k * rState = T * rState := by
      rw [← Nat.add_mul, Nat.sub_add_cancel hk]
    have hK : k * cOff + k * (rState - cOff) = k * rState := by
      rw [← Nat.mul_add, Nat.add_sub_of_le hcLe]
    omega

/-- Theorem 6 (Atlas Partition & 2026 Price Spread): Exact partition across all 32 Mexican states
    (`79` fiscal laws scanned: `12` GHG carbon-tax states = `6` UMA-indexed + `6` fixed/POS,
    `2` non-GHG environmental-tax states, `18` without GHG tax), GWP-table coverage (`5` in text,
    `6` omitted in SCJN text, `1` fuel-factor table), and Querétaro (`$692.13`) exceeds `11x`
    Estado de México (`$58.00`). -/
theorem carbon_tax_atlas_partition_and_spread_2026 :
    particionEstados2026.ghgCarbonTaxStates +
      particionEstados2026.nonGhgEnvironmentalTaxStates +
      particionEstados2026.noGhgTaxInPinnedFiscalLaws = particionEstados2026.totalStates ∧
    estadosCarbono2026.length = 12 ∧
    (estadosCarbono2026.filter (fun s => match s.cuota with | .umaIndexada _ => true | _ => false)).length = 6 ∧
    (estadosCarbono2026.filter (fun s => s.hasWholeBaseCliff)).length = 3 ∧
    (estadosCarbono2026.filter (fun s => s.hasOffsetMechanism)).length = 4 ∧
    (estadosCarbono2026.filter (fun s => s.naturalGasReduction2026Pct > 0)).length = 3 ∧
    (estadosCarbono2026.filter (fun s => s.gwpTableStatus == .presenteEnTexto)).length = 5 ∧
    (estadosCarbono2026.filter (fun s => s.gwpTableStatus == .omitidaEnTextoScjn)).length = 6 ∧
    (estadosCarbono2026.filter (fun s => s.gwpTableStatus == .tablaFactorCombustible)).length = 1 ∧
    umaHundredthsToCentavos2026 590 = 69213 ∧
    umaHundredthsToCentavos2026 590 > 11 * 5800 := by
  decide

/-- Theorem 7 (Generated-Corpus Structural Anchoring): Six headline state fiscal codes plus
    Federal LIEPS compile into `MxLaw.Gen` with exact matching `id`, `edition`, and
    `articles.length` metadata. (Verbatim carbon-tax excerpts are verified separately against
    `reviews/impuestos_carbono_mexico_audit.json` by `tools/check_evidence_parity.py`.) -/
theorem carbon_tax_statutes_anchored_in_generated_corpus :
    MxLaw.Gen.L_tamaulipas_ley_de_hacienda.law.id = "tamaulipas-ley-de-hacienda" ∧
    MxLaw.Gen.L_tamaulipas_ley_de_hacienda.law.edition = "2026-08-18" ∧
    MxLaw.Gen.L_tamaulipas_ley_de_hacienda.law.articles.length = 185 ∧
    MxLaw.Gen.L_morelos_ley_de_hacienda.law.id = "morelos-ley-de-hacienda" ∧
    MxLaw.Gen.L_morelos_ley_de_hacienda.law.edition = "2026-03-02" ∧
    MxLaw.Gen.L_morelos_ley_de_hacienda.law.articles.length = 246 ∧
    MxLaw.Gen.L_queretaro_ley_de_hacienda.law.id = "queretaro-ley-de-hacienda" ∧
    MxLaw.Gen.L_queretaro_ley_de_hacienda.law.edition = "2026-07-17" ∧
    MxLaw.Gen.L_queretaro_ley_de_hacienda.law.articles.length = 234 ∧
    MxLaw.Gen.L_guanajuato_ley_de_hacienda.law.id = "guanajuato-ley-de-hacienda" ∧
    MxLaw.Gen.L_guanajuato_ley_de_hacienda.law.edition = "2025-12-31" ∧
    MxLaw.Gen.L_guanajuato_ley_de_hacienda.law.articles.length = 165 ∧
    MxLaw.Gen.L_edomex_codigo_financiero.law.id = "edomex-codigo-financiero" ∧
    MxLaw.Gen.L_edomex_codigo_financiero.law.edition = "2026-10-01" ∧
    MxLaw.Gen.L_edomex_codigo_financiero.law.articles.length = 654 ∧
    MxLaw.Gen.L_cdmx_codigo_fiscal.law.id = "cdmx-codigo-fiscal" ∧
    MxLaw.Gen.L_cdmx_codigo_fiscal.law.edition = "2026-10-08" ∧
    MxLaw.Gen.L_cdmx_codigo_fiscal.law.articles.length = 624 ∧
    MxLaw.Gen.L_ley_del_impuesto_especial_sobre_produccion_y_servicios.law.id = "ley-del-impuesto-especial-sobre-produccion-y-servicios" ∧
    MxLaw.Gen.L_ley_del_impuesto_especial_sobre_produccion_y_servicios.law.edition = "2025-12-22" ∧
    MxLaw.Gen.L_ley_del_impuesto_especial_sobre_produccion_y_servicios.law.articles.length = 53 := by
  decide +kernel

end MxLaw.ImpuestosCarbono
