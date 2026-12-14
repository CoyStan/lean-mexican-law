import MxLaw.Basic
import MxLaw.Gen.L_lfpc
import MxLaw.Gen.L_ley_sobre_el_contrato_de_seguro
import MxLaw.Gen.L_ley_de_instituciones_de_seguros_y_de_fianzas
import MxLaw.Gen.L_ley_de_proteccion_y_defensa_al_usuario_de_servicios_financieros
import MxLaw.Gen.L_lgs

/-!
# Reforma Integral de Seguros de Gastos Médicos Mayores (Minuta Final 2026-12-10)

Formal structural and behavioral audit of the five-statute decree ratified by the
Mexican Chamber of Deputies on **December 10, 2026** (314 in favor, 104 against,
0 abstentions) after Senate floor modifications of **December 9, 2026**, and
remitted to the Federal Executive for promulgation and publication in the
*Diario Oficial de la Federación* (DOF).

## Quarantine & Provenance

- **Legislative status:** `ratified_awaiting_dof` (quarantined in `Iniciativas/`
  until DOF publication and snapshot re-pin; never counted in the 824 enacted laws).
- **Primary official source (final ratified text):**
  *Gaceta Parlamentaria*, Año XXX, Número `7185-I-1`, Anexo I-1 (2026-12-10),
  SEGOB SIL `asun_5233261_20261210_1796932475.pdf`
  (`SHA-256: 73f3c358f10b08d28a3b4418a37da3d4777667061e4da43b99b00c77e3721ffc`,
  Senate Oficio `DGPL-1P3A.-5056`, 2026-12-09).
- **Comparison source (Chamber of Deputies original minuta):**
  Minuta `CD-LXVI-III-1P-151` (2026-12-02), SEGOB SIL
  `asun_5218388_20261202_1796228636.pdf`
  (`SHA-256: c3a24efab2f29a377e0d44355b453ae3bfaa545887e40bfcd65587f68b811f27`).
- **Enacted corpus baseline:** Pinned 824-law SCJN snapshot (`base_commit 46852ba75a7f`).
- **2026 UMA parameter:** `$117.31` MXN daily (`11,731` centavos, effective 2026-02-01).
- **Disclaimer:** Formal structural and arithmetic audit of the official legislative
  texts. Not legal, regulatory, or insurance advice, and not a statement of DOF
  promulgation or *vigencia*.
-/

namespace Iniciativas.ReformaSGMM_2026_12_10

open MxLaw

/-! ## Section 1: Quarantine Metadata & Anchoring to the 5 Enacted Federal Laws -/

def gacetaNumber : String := "7185-I-1 (Anexo I-1)"
def silAsuntoFinal : Nat := 5233261
def silAsuntoDiputadosV1 : Nat := 5218388
def ratifiedDate : String := "2026-12-10"
def crossInitiativeVerified : Bool := false
def umaDaily2026Centavos : Nat := 11731

def hasLiveArticle (l : Law) (k : String) : Bool :=
  l.articles.any fun u => u.key == k && !u.repealed

def articleParrafos? (l : Law) (k : String) : Option Nat :=
  (l.articles.find? fun u => u.key == k).map (·.parrafos)

def articleFracciones? (l : Law) (k : String) : Option (List String) :=
  (l.articles.find? fun u => u.key == k).map (·.fracciones)

/--
**Theorem 1 (Five-Statute Structural Anchoring):**
All five federal statutes amended by the December 10, 2026 decree (`LFPC`, `LSCS`,
`LISF`, `LPDUSF`, `LGS`, totaling `1,772` compiled articles) and the `20` existing
articles audited below are live (`repealed = false`) in the pinned `MxLaw.Gen`
corpus, with exact pre-reform paragraph and fraction counts verified by the kernel.
-/
theorem decree_five_statutes_anchored_in_corpus :
    crossInitiativeVerified = false ∧
    MxLaw.Gen.L_lfpc.law.id = "lfpc" ∧
    MxLaw.Gen.L_ley_sobre_el_contrato_de_seguro.law.id = "ley-sobre-el-contrato-de-seguro" ∧
    MxLaw.Gen.L_ley_de_instituciones_de_seguros_y_de_fianzas.law.id =
      "ley-de-instituciones-de-seguros-y-de-fianzas" ∧
    MxLaw.Gen.L_ley_de_proteccion_y_defensa_al_usuario_de_servicios_financieros.law.id =
      "ley-de-proteccion-y-defensa-al-usuario-de-servicios-financieros" ∧
    MxLaw.Gen.L_lgs.law.id = "lgs" ∧
    MxLaw.Gen.L_lfpc.law.articles.length +
      MxLaw.Gen.L_ley_sobre_el_contrato_de_seguro.law.articles.length +
      MxLaw.Gen.L_ley_de_instituciones_de_seguros_y_de_fianzas.law.articles.length +
      MxLaw.Gen.L_ley_de_proteccion_y_defensa_al_usuario_de_servicios_financieros.law.articles.length +
      MxLaw.Gen.L_lgs.law.articles.length = 1772 ∧
    (["5", "24", "96", "99"] : List String).all (hasLiveArticle MxLaw.Gen.L_lfpc.law) = true ∧
    (["20", "164", "203"] : List String).all
      (hasLiveArticle MxLaw.Gen.L_ley_sobre_el_contrato_de_seguro.law) = true ∧
    (["25", "73", "96", "99", "200", "201", "208", "294", "332", "485"] : List String).all
      (hasLiveArticle MxLaw.Gen.L_ley_de_instituciones_de_seguros_y_de_fianzas.law) = true ∧
    (["11", "52", "68-bis", "68-bis-1", "92-bis", "94", "96", "108"] : List String).all
      (hasLiveArticle MxLaw.Gen.L_ley_de_proteccion_y_defensa_al_usuario_de_servicios_financieros.law) = true ∧
    (["43", "51-bis-1", "421-ter", "422"] : List String).all
      (hasLiveArticle MxLaw.Gen.L_lgs.law) = true ∧
    articleParrafos? MxLaw.Gen.L_lfpc.law "96" = some 2 ∧
    articleParrafos? MxLaw.Gen.L_ley_de_instituciones_de_seguros_y_de_fianzas.law "99" = some 2 ∧
    articleParrafos? MxLaw.Gen.L_ley_de_instituciones_de_seguros_y_de_fianzas.law "201" = some 4 ∧
    articleParrafos? MxLaw.Gen.L_ley_de_instituciones_de_seguros_y_de_fianzas.law "208" = some 5 ∧
    articleFracciones? MxLaw.Gen.L_ley_de_instituciones_de_seguros_y_de_fianzas.law "208" =
      some ["I", "II", "III", "IV", "V"] := by
  decide +kernel

/-! ## Section 2: LISF Art. 201 fr. II Accidental Deletion of Mandatory Dictamen Jurídico -/

/-- Structural elements contained inside `LISF Art. 201` fractions `I`, `II`, `III`. -/
inductive Art201Element where
  | notaTecnica
  | actuarialCatchAllClause
  | premiumAdjustmentMethods
  | preventivePrograms
  | contractualDocsSpanishLegible
  | contractualDocsPortabilityRules
  | dictamenJuridicoMandate
  | dictamenCongruenciaActuaryAndJuridicoSignatory
  deriving DecidableEq, Repr

structure Art201Spec where
  frI : List Art201Element
  frII : List Art201Element
  frIII : List Art201Element
  frIIIRefersToFrIIDictamenJuridico : Bool
  deriving DecidableEq, Repr

/-- Pre-reform enacted `LISF Art. 201` (2025-11-14 edition). -/
def art201Before : Art201Spec :=
  { frI := [.notaTecnica, .actuarialCatchAllClause]
  , frII := [.contractualDocsSpanishLegible, .dictamenJuridicoMandate]
  , frIII := [.dictamenCongruenciaActuaryAndJuridicoSignatory]
  , frIIIRefersToFrIIDictamenJuridico := true }

/--
Post-reform `LISF Art. 201` under the December 10, 2026 ratified decree (`Artículo Tercero`,
pp. 6, 10-11): reforms the entirety of `fracción II` with only `incisos a)` and `b)`
(ending in an orphan `, y` with no ellipses for paragraph 2), dropping the mandatory
`dictamen jurídico` paragraph while leaving `fracción III` intact.
-/
def art201AfterDec10 : Art201Spec :=
  { frI := [.notaTecnica, .premiumAdjustmentMethods, .preventivePrograms]
  , frII := [.contractualDocsPortabilityRules, .contractualDocsSpanishLegible]
  , frIII := [.dictamenCongruenciaActuaryAndJuridicoSignatory]
  , frIIIRefersToFrIIDictamenJuridico := true }

def art201ReferentiallyIntact (s : Art201Spec) : Bool :=
  !s.frIIIRefersToFrIIDictamenJuridico || (s.frII.contains .dictamenJuridicoMandate)

/--
**Theorem 2 (LISF Art. 201 fr. II Accidental Deletion Breaks Art. 201 fr. III):**
Before the reform, `LISF Art. 201` is referentially intact because `fr. II` ¶2 creates the
mandatory `dictamen jurídico` certifying that insurance contracts do not contain abusive or
inequitable clauses, which `fr. III` cites for co-signing the `dictamen de congruencia`.
Under the December 10 decree's replacement of `fr. II` without preserving ¶2, `fr. II` loses
`dictamenJuridicoMandate`, breaking `fr. III`'s intra-article reference (while `fr. I inc. j`
also drops the general actuarial catch-all clause).
-/
theorem lisf_art201_frII_dictamen_juridico_deletion_breaks_frIII :
    art201ReferentiallyIntact art201Before = true ∧
    art201ReferentiallyIntact art201AfterDec10 = false ∧
    art201Before.frII.contains .dictamenJuridicoMandate = true ∧
    art201AfterDec10.frII.contains .dictamenJuridicoMandate = false ∧
    art201Before.frI.contains .actuarialCatchAllClause = true ∧
    art201AfterDec10.frI.contains .actuarialCatchAllClause = false := by
  decide

/-! ## Section 3: Cross-Law Sanction Mismatch (LPDUSF Art. 94 fr. XV Bis) & LFPC Art. 96 Shift -/

/-- Subject-matter tags for `LISF Art. 200 fr. VI` subclauses and `LPDUSF Art. 94 fr. XV Bis`. -/
inductive RegulatorySubject where
  | networkChangeNotice10Days
  | outOfNetworkDifferentialPlan
  | inAndOutOfNetworkCostDisclosure
  | freeChoiceAndCommissionInContract
  | portabilityMechanisms
  | senior60ModificationOptions
  | voluntaryPreventionPrograms
  | unilateralCoverageChangeOrPremiumHikeOrCancellation
  deriving DecidableEq, Repr

/-- Exact subject assigned to each inciso of `LISF Art. 200 fr. VI` in the Dec 10 ratified text. -/
def lisfArt200FrVISubject : Char → Option RegulatorySubject
  | 'a' => some .networkChangeNotice10Days
  | 'b' => some .outOfNetworkDifferentialPlan
  | 'c' => some .inAndOutOfNetworkCostDisclosure
  | 'd' => some .freeChoiceAndCommissionInContract
  | 'e' => some .portabilityMechanisms
  | 'f' => some .senior60ModificationOptions
  | 'g' => some .voluntaryPreventionPrograms
  | _   => none

/-- Conduct penalized by `LPDUSF Art. 94 fr. XV Bis` while expressly citing `LISF Art. 200 fr. VI inc. c)`. -/
def lpdusf94XvBisCitedInciso : Char := 'c'
def lpdusf94XvBisSanctionedConduct : RegulatorySubject :=
  .unilateralCoverageChangeOrPremiumHikeOrCancellation

/-- Triggering mode of a PROFECO verification paragraph in `LFPC Art. 96`. -/
inductive VerificationTrigger where
  | generalConsumerPlaces
  | onCondusefRequest
  | exOfficioReferringToPrevParagraph
  deriving DecidableEq, Repr

/-- Pre-reform `LFPC Art. 96`: 2 paragraphs (`¶1` general places, `¶2` ex officio referring to `¶1`). -/
def lfpcArt96Before : List VerificationTrigger :=
  [.generalConsumerPlaces, .exOfficioReferringToPrevParagraph]

/-- Post-reform `LFPC Art. 96`: inserts `onCondusefRequest` at `¶2`, shifting old `¶2` to `¶3`. -/
def lfpcArt96After : List VerificationTrigger :=
  [.generalConsumerPlaces, .onCondusefRequest, .exOfficioReferringToPrevParagraph]

/-- Resolve `"el párrafo anterior"` from a 1-indexed paragraph position `p` (`p ≥ 2`). -/
def resolvePrevParagraph (pars : List VerificationTrigger) (oneBasedPos : Nat) :
    Option VerificationTrigger :=
  if oneBasedPos ≥ 2 then pars[oneBasedPos - 2]? else none

/--
**Theorem 3 (Cross-Law Sanction Mismatch & LFPC Art. 96 Paragraph-Shift Collision):**
1. `LPDUSF Art. 94 fr. XV Bis` penalizes unilateral coverage changes, unjustified premium
   hikes, or cancellations by citing `LISF Art. 200 fr. VI inc. c)`, whose actual text governs
   only prior disclosure of in-network vs. out-of-network differences and fee schedules — and
   no inciso `a`–`g` of `LISF Art. 200 fr. VI` governs unilateral changes or premium hikes.
2. In `LFPC Art. 96`, inserting the new CONDUSEF-request `¶2` shifts old `¶2` (*"Para la
   verificación y vigilancia a que se refiere el párrafo anterior, la Procuraduría actuará de
   oficio..."*) to `¶3`, redirecting `"el párrafo anterior"` from `generalConsumerPlaces` (`¶1`)
   to `onCondusefRequest` (`¶2`) — a direct *de oficio* vs. *a solicitud de CONDUSEF* clash.
-/
theorem cross_law_sanction_mismatch_and_lfpc96_shift :
    lisfArt200FrVISubject lpdusf94XvBisCitedInciso = some .inAndOutOfNetworkCostDisclosure ∧
    lisfArt200FrVISubject lpdusf94XvBisCitedInciso ≠ some lpdusf94XvBisSanctionedConduct ∧
    (['a', 'b', 'c', 'd', 'e', 'f', 'g'] : List Char).all
      (fun ch => lisfArt200FrVISubject ch != some lpdusf94XvBisSanctionedConduct) = true ∧
    resolvePrevParagraph lfpcArt96Before 2 = some .generalConsumerPlaces ∧
    resolvePrevParagraph lfpcArt96After 3 = some .onCondusefRequest ∧
    resolvePrevParagraph lfpcArt96Before 2 ≠ resolvePrevParagraph lfpcArt96After 3 := by
  decide

/-! ## Section 4: Emergency Protocol State Machine — Diputados v1 (Bounded) vs. Final Dec 10 (Unbounded) -/

/--
Diputados v1 (`CD-LXVI-III-1P-151`, 2026-12-02, `LPDUSF Arts. 109-117`):
CONDUSEF notifies insurer within `4h`, holds conciliation within `16h`, resolves within `72h`
plus an optional extension of at most `24h` (`ext ≤ 24`), and under `Art. 113` may authorize
urgent care after CONAMED technical opinion.
-/
structure DiputadosEmergencyTrace where
  baseResolutionHours : Nat
  extensionHours : Nat
  hBase : baseResolutionHours ≤ 72
  hExt : extensionHours ≤ 24

def diputadosTotalHours (t : DiputadosEmergencyTrace) : Nat :=
  t.baseResolutionHours + t.extensionHours

/--
Final ratified Dec 10 decree (`LPDUSF Art. 50 Ter` ¶3 & `Arts. 109-119`):
An insurer may invoke a missing *"elemento objetivamente indispensable"* within the initial
`24h`, send compliant status updates every `24h` for `k` cycles (`k : Nat`), and decide
within `4h` after receiving that element — with **no statutory cap on `k`**.
-/
def senadoCompliantDeferralHours (deferralCycles : Nat) : Nat :=
  24 + 24 * deferralCycles + 4

/-- Statutory authority flags for CONDUSEF during urgent-care intervention. -/
structure CondusefEmergencyPowers where
  canAuthorizeUrgentTreatment : Bool
  canRuleBindingCoverage : Bool
  canOrderOrGuaranteePayment : Bool
  dictamenDeadlineBusinessDays : Nat
  delayDamageTituloEjecutivo : Bool
  deriving DecidableEq, Repr

def diputadosCondusefPowers : CondusefEmergencyPowers :=
  { canAuthorizeUrgentTreatment := true    -- Diputados v1 Art. 113
  , canRuleBindingCoverage := false
  , canOrderOrGuaranteePayment := false
  , dictamenDeadlineBusinessDays := 15     -- Diputados v1 Art. 68 Bis 1
  , delayDamageTituloEjecutivo := true }   -- Diputados v1 Art. 68 Bis

def senadoFinalCondusefPowers : CondusefEmergencyPowers :=
  { canAuthorizeUrgentTreatment := false   -- Final Art. 116 ¶2 ("no faculta ... autorizar tratamientos")
  , canRuleBindingCoverage := false        -- Final Art. 116 ¶2 ("resolver con efectos vinculantes")
  , canOrderOrGuaranteePayment := false    -- Final Art. 116 ¶2 ("ordenar ... el pago ... ni garantizar")
  , dictamenDeadlineBusinessDays := 30     -- Final Art. 68 Bis 1 (doubled from 15 to 30; down from 60)
  , delayDamageTituloEjecutivo := false }  -- Art. 68 Bis reform deleted by Senate

/--
**Theorem 4 (Bounded vs. Unbounded Emergency Protocol & Stripped CONDUSEF Powers):**
1. Every compliant trace under Diputados v1 (`Dec 2`) finishes in at most **`96` hours**.
2. Under the Final Dec 10 text (`LPDUSF Art. 50 Ter` ¶3), for **every** time horizon `H`
   there exists a compliant deferral run lasting strictly more than `H` hours (no upper bound
   on 24-hour "missing element" cycles), while `Art. 116` ¶2 explicitly bars CONDUSEF from
   authorizing treatment, ruling binding coverage, or ordering/guaranteeing payment, and
   `Art. 68 Bis 1` doubles the dictamen deadline from `15` to `30` business days.
-/
theorem emergency_protocol_diputados_bounded_vs_senado_unbounded :
    (∀ t : DiputadosEmergencyTrace, diputadosTotalHours t ≤ 96) ∧
    (∀ H : Nat, ∃ k : Nat, senadoCompliantDeferralHours k > H) ∧
    diputadosCondusefPowers.canAuthorizeUrgentTreatment = true ∧
    senadoFinalCondusefPowers.canAuthorizeUrgentTreatment = false ∧
    senadoFinalCondusefPowers.canRuleBindingCoverage = false ∧
    senadoFinalCondusefPowers.canOrderOrGuaranteePayment = false ∧
    senadoFinalCondusefPowers.delayDamageTituloEjecutivo = false ∧
    senadoFinalCondusefPowers.dictamenDeadlineBusinessDays =
      2 * diputadosCondusefPowers.dictamenDeadlineBusinessDays := by
  refine ⟨?_, ?_, rfl, rfl, rfl, rfl, rfl, rfl⟩
  · intro t
    unfold diputadosTotalHours
    have hb := t.hBase
    have he := t.hExt
    omega
  · intro H
    refine ⟨H, ?_⟩
    unfold senadoCompliantDeferralHours
    omega

/-! ## Section 5: The 60 / 70 / 80 Senior Age Rules (`LISF Arts. 208 fr. IV, 208 Quinquies` & `LSCS 203 Quinquies`) -/

inductive PolicyProductKind where
  | standardizedSenior60Plus   -- LISF Art. 208 fr. IV + Art. 208 Quinquies
  | commercialGeneral          -- Commercial SGMM outside Art. 208 fr. IV
  deriving DecidableEq, Repr

structure SeniorPolicyRules where
  kind : PolicyProductKind
  maxEntryAgeCap : Nat
  maxRenewalAgeCap : Nat

/--
Compliance with `LISF Art. 208 Quinquies fr. II & III`:
Applies to `standardizedSenior60Plus` (`Art. 208 fr. IV`) and sets **minimum floors**
on the insurer's maximum age caps (`maxEntryAgeCap ≥ 70` and `maxRenewalAgeCap ≥ 80`),
NOT an upper prohibition against insuring persons over 80.
-/
def compliesWithArt208Quinquies (p : SeniorPolicyRules) : Prop :=
  p.kind = .standardizedSenior60Plus →
    p.maxEntryAgeCap ≥ 70 ∧ p.maxRenewalAgeCap ≥ 80

def canEnterUnderRules (p : SeniorPolicyRules) (ageAtSigning : Nat) : Prop :=
  (p.kind = .standardizedSenior60Plus → ageAtSigning ≥ 60) ∧
  ageAtSigning ≤ p.maxEntryAgeCap

def canRenewUnderRules (p : SeniorPolicyRules) (ageAtRenewalStart : Nat) : Prop :=
  ageAtRenewalStart ≤ p.maxRenewalAgeCap

/-- `LSCS Art. 203 Quinquies` (Dec 10 final text): allows `"disminución de suma asegurada"`. -/
def art203QuinquiesSumChangeAllowed (age oldSum newSum : Nat) : Prop :=
  age ≥ 60 ∧ newSum ≤ oldSum

/--
**Theorem 5 (Exact Scope, Inequality Direction, and Boundaries of the 60 / 70 / 80 Rules):**
1. A standardized 60+ policy offering `maxEntryAgeCap = 75` and `maxRenewalAgeCap = 90`
   **complies** with `Art. 208 Quinquies` (proving `70`/`80` are floors on caps, not bans).
2. Conversely, a compliant statutory-minimum 60+ policy (`70`/`80`) admits age `70` and
   renews age `80`, yet **lawfully excludes** a first-time applicant aged `71` and has no
   statutory renewal obligation at age `81`.
3. A commercial general policy outside `Art. 208 fr. IV` with a `64`-year entry cap does not
   violate `Art. 208 Quinquies` (narrow product scope).
4. Under `LSCS Art. 203 Quinquies` (final Senate text), a 65-year-old may request a sum
   decrease (`10,000,000 → 5,000,000`), but has no statutory right to a sum increase.
-/
theorem senior_age_floors_60_70_80_scope_and_boundaries :
    let generousSenior : SeniorPolicyRules :=
      { kind := .standardizedSenior60Plus, maxEntryAgeCap := 75, maxRenewalAgeCap := 90 }
    let minStatutorySenior : SeniorPolicyRules :=
      { kind := .standardizedSenior60Plus, maxEntryAgeCap := 70, maxRenewalAgeCap := 80 }
    let commercialCapped64 : SeniorPolicyRules :=
      { kind := .commercialGeneral, maxEntryAgeCap := 64, maxRenewalAgeCap := 74 }
    compliesWithArt208Quinquies generousSenior ∧
    compliesWithArt208Quinquies minStatutorySenior ∧
    compliesWithArt208Quinquies commercialCapped64 ∧
    canEnterUnderRules minStatutorySenior 70 ∧
    ¬ canEnterUnderRules minStatutorySenior 71 ∧
    canRenewUnderRules minStatutorySenior 80 ∧
    ¬ canRenewUnderRules minStatutorySenior 81 ∧
    art203QuinquiesSumChangeAllowed 65 10000000 5000000 ∧
    ¬ art203QuinquiesSumChangeAllowed 65 5000000 10000000 := by
  dsimp only [compliesWithArt208Quinquies, canEnterUnderRules, canRenewUnderRules,
    art203QuinquiesSumChangeAllowed]
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro _; omega
  · intro _; omega
  · intro h; cases h
  · constructor
    · intro _; omega
    · omega
  · intro ⟨_, h⟩; omega
  · omega
  · intro h; omega
  · omega
  · intro ⟨_, h⟩; omega

/-! ## Section 6: LISF Art. 485 & LPDUSF Art. 94 Fine Surge (2026 UMA = $117.31) -/

structure FineBand where
  oldMinUnits : Nat
  oldMaxUnits : Nat
  newMinUma : Nat
  newMaxUma : Nat
  deriving DecidableEq, Repr

def lisf485BandI   : FineBand := ⟨200, 2000, 1500, 15000⟩
def lisf485BandII  : FineBand := ⟨1000, 5000, 7000, 40000⟩
def lisf485BandIII : FineBand := ⟨3000, 15000, 22000, 110000⟩
def lisf485BandIV  : FineBand := ⟨5000, 20000, 40000, 150000⟩
def lisf485BandV   : FineBand := ⟨20000, 100000, 150000, 800000⟩

/-- Centavos at 2026 daily UMA (`$117.31` = `11,731` centavos). -/
def umaToCentavos2026 (umas : Nat) : Nat := umas * umaDaily2026Centavos

/--
**Theorem 6 (Exact 2026 Fine-Band Surge Across LISF Art. 485 & LPDUSF Art. 94):**
- Every `LISF Art. 485` band jumps by `7x`–`8x` in numeric UMA multiples, reaching
  **`$93,848,000.00` MXN** (`800,000` UMA) for `fr. V` and **`$17,596,500.00` MXN**
  (`150,000` UMA) for `fr. IV`.
- Moving the 6 product-registration offenses (`LISF Art. 485 fr. III inc. f-k` → `fr. IV inc. n-s`)
  multiplies their minimum fine by **`13.33x`** (`3,000 → 40,000`) and cap by **`10x`**
  (`15,000 → 150,000` UMA).
- `LPDUSF Art. 94 fr. XV Ter` (`22,000–110,000` UMA = **`$2,580,820.00`–`$12,904,100.00`**)
  sets a ceiling **`55x`** higher than the `2,000`-day ceiling of every existing `Art. 94`
  fraction, and `22x` higher than `fr. XV Bis` (`5,000` UMA = `$586,550.00`).
-/
theorem lisf_art485_and_lpdusf_art94_fine_surge_2026 :
    lisf485BandI.newMaxUma * 2 = lisf485BandI.oldMaxUnits * 15 ∧
    lisf485BandII.newMaxUma = lisf485BandII.oldMaxUnits * 8 ∧
    lisf485BandIV.newMinUma = lisf485BandIV.oldMinUnits * 8 ∧
    lisf485BandV.newMaxUma = lisf485BandV.oldMaxUnits * 8 ∧
    umaToCentavos2026 lisf485BandIV.newMinUma = 469240000 ∧
    umaToCentavos2026 lisf485BandIV.newMaxUma = 1759650000 ∧
    umaToCentavos2026 lisf485BandV.newMaxUma = 9384800000 ∧
    -- Upgrade of repealed fr. III inc. f..k -> fr. IV inc. n..s
    lisf485BandIV.newMinUma * 3 = lisf485BandIII.oldMinUnits * 40 ∧
    lisf485BandIV.newMaxUma = lisf485BandIII.oldMaxUnits * 10 ∧
    -- LPDUSF Art. 94 fr. XV Bis & XV Ter vs. existing 2,000 ceiling
    110000 = 2000 * 55 ∧
    110000 = 5000 * 22 ∧
    umaToCentavos2026 5000 = 58655000 ∧
    umaToCentavos2026 22000 = 258082000 ∧
    umaToCentavos2026 110000 = 1290410000 ∧
    -- LGS Art. 421 Quáter (Art. 43 catalog) vs. Art. 422 residual ceiling (Arts. 43 Bis / 43 Ter)
    16000 = 2000 * 8 ∧
    umaToCentavos2026 2000 = 23462000 ∧
    umaToCentavos2026 16000 = 187696000 := by
  decide

/-! ## Section 7: Chained Transitory Clock & Split Enforcement (`Transitorios Primero–Séptimo`) -/

/--
Under `Transitorio Cuarto`, insurers and private hospitals have `180` natural days
**counted from the entry into force of the secondary regulations** (`Transitorios Segundo`
and `Tercero`), with no statutory fallback if CNSF or SSA exceeds its `180`-day mandate.
-/
def transitorioCuartoComplianceDay (secondaryRuleDay : Nat) : Nat :=
  secondaryRuleDay + 180

/-- Under `Transitorio Séptimo`, `LPDUSF Arts. 50 Ter, 94 fr. XV Ter`, and `Título Noveno`
enter into force strictly at Day `180` after DOF publication, independently of `Transitorio Cuarto`. -/
def transitorioSeptimoActivationDay : Nat := 180

/--
**Theorem 7 (Chained Clock & Split-Enforcement Window):**
1. If CNSF/SSA publish secondary rules on their exact statutory deadline (Day `180`),
   `Transitorio Cuarto` compliance does not arrive until **Day `360`**.
2. Because `Transitorio Cuarto` chains on secondary rule entry into force with no statutory
   backstop, for **every** target day `D`, late secondary rulemaking pushes compliance past `D`.
3. For every non-retroactive secondary rule date (`secondaryRuleDay ≥ 1`), the `Transitorio
   Séptimo` emergency channel & `$2.58M–$12.90M` CONDUSEF fine (`Day 180`) activates strictly
   before `Transitorio Cuarto`'s portability/commission/hospital compliance deadline.
-/
theorem transitorios_chained_clock_and_split_enforcement :
    transitorioCuartoComplianceDay 180 = 360 ∧
    (∀ D : Nat, ∃ regDay : Nat, transitorioCuartoComplianceDay regDay > D) ∧
    (∀ regDay : Nat, regDay ≥ 1 →
      transitorioSeptimoActivationDay < transitorioCuartoComplianceDay regDay) := by
  refine ⟨rfl, ?_, ?_⟩
  · intro D
    refine ⟨D, ?_⟩
    unfold transitorioCuartoComplianceDay
    omega
  · intro regDay h
    unfold transitorioSeptimoActivationDay transitorioCuartoComplianceDay
    omega

end Iniciativas.ReformaSGMM_2026_12_10
