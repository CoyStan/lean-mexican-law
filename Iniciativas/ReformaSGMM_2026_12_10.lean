import MxLaw.Basic
import MxLaw.Gen.L_lfpc
import MxLaw.Gen.L_ley_sobre_el_contrato_de_seguro
import MxLaw.Gen.L_ley_de_instituciones_de_seguros_y_de_fianzas
import MxLaw.Gen.L_ley_de_proteccion_y_defensa_al_usuario_de_servicios_financieros
import MxLaw.Gen.L_lgs

/-!
# Reforma Integral de Seguros de Gastos Médicos Mayores (Minuta Final 2026-12-10)

Formal structural and behavioral audit of the five-statute legislative decree
returned by the Senate on **December 9, 2026** (Oficio `DGPL-1P3A.-5056`, printed
in *Gaceta Parlamentaria* `7185-I-1`, Anexo I-1, `2026-12-10`), recorded in SEGOB
SIL (`asunto/5233261`, `diputadosCronica` pg. 6) as ratified by the Chamber of
Deputies on **December 10, 2026** (`314` in favor, `104` against, `0` abstentions)
and remitted to the Federal Executive for promulgation and publication in the
*Diario Oficial de la Federación* (DOF).

## Quarantine & Provenance

- **Legislative status:** `ratified_awaiting_dof` (quarantined in `Iniciativas/`
  until DOF publication and snapshot re-pin; never counted in the 824 enacted laws).
- **Primary official source (returned minuta ratified 2026-12-10):**
  SEGOB SIL `asun_5233261_20261210_1796932475.pdf`
  (`SHA-256: 73f3c358f10b08d28a3b4418a37da3d4777667061e4da43b99b00c77e3721ffc`, `106` physical PDF pages:
  physical p. `2` is the Senate cover letter, physical pp. `3`–`29` are printed decree pages `1`–`27`,
  physical p. `30` is the certification, and physical pp. `31`–`106` are Deputies' reservas — Gaceta
  annexes `7185-RA-1`, `RA-2`, `RA-4`, `RA-5` — rejected for admission to discussion per SIL
  `pp_TramitesAnteriores.php?Asunto=5233261` and NOT part of the approved decree).
- **Senate legislative file (committee dictamen & approved Dec 9 plenary reserva, 2026-12-09):**
  SEGOB SIL `asun_5231352_20261209_1796865830.pdf`
  (`SHA-256: e0dcf014799396fc7fe658655f83db478982ad03b1ebbbbb998b623914b932ff`;
  physical page `93` is inside the comparison table of a plenary reserva approved by the Senate on
  December 9 showing `LISF Art. 201 fr. II` ¶2 marked `"Se elimina"`).
- **Chamber of Deputies original minuta (2026-12-02):**
  Minuta `CD-LXVI-III-1P-151`, SEGOB SIL `asun_5218388_20261202_1796228636.pdf`
  (`SHA-256: c3a24efab2f29a377e0d44355b453ae3bfaa545887e40bfcd65587f68b811f27`).
- **Enacted corpus baseline:** Pinned 824-law SCJN snapshot (`base_commit 46852ba75a7f`).
- **Illustrative 2026 UMA valuation:** `$117.31` MXN daily (`11,731` centavos, effective
  `2026-02-01`). Under the 2016 constitutional UMA desindexación (`D.O.F. 2016-01-27`,
  Tercero Transitorio), legacy `"Días de Salario"` references in enacted penalty statutes
  generally already refer to UMA; peso amounts here are illustrative 2026 valuations, since
  provisions entering into force after a future DOF publication + 180 days will use the
  UMA value then in effect.
- **Disclaimer:** Formal structural and arithmetic audit of the official legislative
  texts. Not legal, regulatory, actuarial, or insurance advice, and not a statement of
  DOF promulgation or *vigencia*.
-/

namespace Iniciativas.ReformaSGMM_2026_12_10

open MxLaw

/-! ## Section 1: Quarantine Metadata & Anchoring to the 5 Enacted Federal Laws -/

def gacetaNumber : String := "7185-I-1 (Anexo I-1)"
def silAsuntoFinal : Nat := 5233261
def silAsuntoSenadoDictamen : Nat := 5231352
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
All five federal statutes amended by the December 10, 2026 decree (`LFPC`: `190`, `LSCS`:
`210`, `LISF`: `510`, `LPDUSF`: `129`, `LGS`: `733`, totaling `1,772` compiled articles)
and all `30` existing articles referenced in this audit are live (`repealed = false`) in
the pinned `MxLaw.Gen` corpus, together with exact pre-reform paragraph counts (`LFPC 96`,
`LISF 99`, `LISF 201`, `LISF 208`) and fraction lists (`LISF 208`, `LFPC 24`, `LPDUSF 94`).
-/
theorem decree_five_statutes_anchored_in_corpus :
    crossInitiativeVerified = false ∧
    MxLaw.Gen.L_lfpc.law.id = "lfpc" ∧
    MxLaw.Gen.L_lfpc.law.articles.length = 190 ∧
    MxLaw.Gen.L_ley_sobre_el_contrato_de_seguro.law.id = "ley-sobre-el-contrato-de-seguro" ∧
    MxLaw.Gen.L_ley_sobre_el_contrato_de_seguro.law.articles.length = 210 ∧
    MxLaw.Gen.L_ley_de_instituciones_de_seguros_y_de_fianzas.law.id =
      "ley-de-instituciones-de-seguros-y-de-fianzas" ∧
    MxLaw.Gen.L_ley_de_instituciones_de_seguros_y_de_fianzas.law.articles.length = 510 ∧
    MxLaw.Gen.L_ley_de_proteccion_y_defensa_al_usuario_de_servicios_financieros.law.id =
      "ley-de-proteccion-y-defensa-al-usuario-de-servicios-financieros" ∧
    MxLaw.Gen.L_ley_de_proteccion_y_defensa_al_usuario_de_servicios_financieros.law.articles.length = 129 ∧
    MxLaw.Gen.L_lgs.law.id = "lgs" ∧
    MxLaw.Gen.L_lgs.law.articles.length = 733 ∧
    190 + 210 + 510 + 129 + 733 = 1772 ∧
    (["5", "24", "96", "99"] : List String).all (hasLiveArticle MxLaw.Gen.L_lfpc.law) = true ∧
    (["20", "164", "203"] : List String).all
      (hasLiveArticle MxLaw.Gen.L_ley_sobre_el_contrato_de_seguro.law) = true ∧
    (["25", "73", "96", "99", "200", "201", "208", "294", "332", "485", "489"] : List String).all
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
      some ["I", "II", "III", "IV", "V"] ∧
    (articleFracciones? MxLaw.Gen.L_lfpc.law "24").map (·.getLast?) = some (some "XXVII") ∧
    (articleFracciones? MxLaw.Gen.L_ley_de_proteccion_y_defensa_al_usuario_de_servicios_financieros.law "94").map
      (·.getLast?) = some (some "XVII") := by
  decide +kernel

/-! ## Section 2: LISF Art. 201 fr. II Textual Deletion of Dictamen Jurídico & Surviving fr. III Reference -/

/-- Structural elements contained inside `LISF Art. 201` fractions `I`, `II`, `III`. -/
inductive Art201Element where
  | notaTecnica
  | actuarialCatchAllClause
  | premiumAdjustmentMethods
  | preventivePrograms
  | contractualDocsSpanishLegible
  | contractualDocsPortabilityRules
  | dictamenJuridicoMandate
  | cnsfSignatoryQualificationDelegation
  | dictamenCongruenciaCitingFrIIDictamen
  deriving DecidableEq, Repr

structure Art201Spec where
  frI : List Art201Element
  frII : List Art201Element
  frIII : List Art201Element
  frIIIRefersToFrIIDictamenJuridico : Bool
  deriving DecidableEq, Repr

/-- Pre-reform enacted `LISF Art. 201` (`2025-11-14` edition). -/
def art201Before : Art201Spec :=
  { frI := [.notaTecnica, .actuarialCatchAllClause]
  , frII := [.contractualDocsSpanishLegible, .dictamenJuridicoMandate,
             .cnsfSignatoryQualificationDelegation]
  , frIII := [.dictamenCongruenciaCitingFrIIDictamen]
  , frIIIRefersToFrIIDictamenJuridico := true }

/--
Post-reform `LISF Art. 201` under the December 10, 2026 returned minuta (`Artículo Tercero`,
printed pp. 6, 10–11; physical PDF pp. 8, 12–13): reforms the entirety of `fracción II`
with only `incisos a)` and `b)` (ending with an orphan `, y` and no ellipses for ¶2),
matching physical p. 93 of a comparison table in the Senate file `asun_5231352` where ¶2 is struck through with
`"Se elimina"`. This removes both the `dictamen jurídico` mandate and CNSF's delegation to
set signatory requirements from `fr. II`, while leaving `fr. III` intact and replacing `fr. I`
`inc. j`'s general technical catch-all with premium-adjustment methods.
-/
def art201AfterDec10 : Art201Spec :=
  { frI := [.notaTecnica, .premiumAdjustmentMethods, .preventivePrograms]
  , frII := [.contractualDocsPortabilityRules, .contractualDocsSpanishLegible]
  , frIII := [.dictamenCongruenciaCitingFrIIDictamen]
  , frIIIRefersToFrIIDictamenJuridico := true }

def art201ReferentiallyIntact (s : Art201Spec) : Bool :=
  !s.frIIIRefersToFrIIDictamenJuridico || (s.frII.contains .dictamenJuridicoMandate)

/--
**Theorem 2 (LISF Art. 201 fr. II Textual Deletion Breaks Art. 201 fr. III's Reference):**
Certifies the purely textual inconsistency without attributing legislative intent:
1. Pre-reform `LISF Art. 201` is referentially intact (`fr. II` ¶2 establishes both the
   `dictamen jurídico` mandate and CNSF signatory qualification delegation cited by `fr. III`).
2. Post-reform `LISF Art. 201` omits both elements from `fr. II`, breaking `fr. III`'s
   intra-article reference, and replaces `fr. I inc. j`'s general technical catch-all clause.
(Whether a court or regulator preserves the requirement by systematic interpretation — cf.
SCJN ejecutoria 7351 on ellipsis conventions — is an interpretive question outside the text.)
-/
theorem lisf_art201_frII_dictamen_juridico_deletion_breaks_frIII :
    art201ReferentiallyIntact art201Before = true ∧
    art201ReferentiallyIntact art201AfterDec10 = false ∧
    art201Before.frII.contains .dictamenJuridicoMandate = true ∧
    art201AfterDec10.frII.contains .dictamenJuridicoMandate = false ∧
    art201Before.frII.contains .cnsfSignatoryQualificationDelegation = true ∧
    art201AfterDec10.frII.contains .cnsfSignatoryQualificationDelegation = false ∧
    art201Before.frI.contains .actuarialCatchAllClause = true ∧
    art201AfterDec10.frI.contains .actuarialCatchAllClause = false := by
  decide

/-! ## Section 3: Cross-Law Sanction Mismatch, LFPC Art. 96 Shift & Contradictory Renumbering Clauses -/

/-- Granular regulatory topics appearing in `LISF Art. 200 fr. VI` and `LPDUSF Art. 94 fr. XV Bis`. -/
inductive RegulatoryTopic where
  | networkChangeNotice10Days
  | outOfNetworkDifferentialPlan
  | inAndOutOfNetworkCostDisclosure
  | freeChoiceAndCommissionInContract
  | portabilityMechanisms
  | senior60ModificationOptions
  | voluntaryPreventionNonRetaliation
  | unilateralCoverageChangeInTerm
  | unjustifiedPremiumAdjustmentInTerm
  | uncontractedCancellationInTerm
  deriving DecidableEq, Repr

/-- Exact topic set covered by each inciso `a`–`g` of `LISF Art. 200 fr. VI` in the final text. -/
def lisfArt200FrVITopics : Char → List RegulatoryTopic
  | 'a' => [.networkChangeNotice10Days]
  | 'b' => [.outOfNetworkDifferentialPlan]
  | 'c' => [.inAndOutOfNetworkCostDisclosure]
  | 'd' => [.freeChoiceAndCommissionInContract]
  | 'e' => [.portabilityMechanisms]
  | 'f' => [.senior60ModificationOptions]
  | 'g' => [.voluntaryPreventionNonRetaliation]
  | _   => []

/-- The three conducts penalized by `LPDUSF Art. 94 fr. XV Bis` while citing `LISF Art. 200 fr. VI inc. c)`. -/
def lpdusf94XvBisSanctionedTopics : List RegulatoryTopic :=
  [.unilateralCoverageChangeInTerm, .unjustifiedPremiumAdjustmentInTerm, .uncontractedCancellationInTerm]

def topicsOverlap (a b : List RegulatoryTopic) : Bool :=
  a.any fun x => b.contains x

/-- Triggering mode of a PROFECO verification paragraph in `LFPC Art. 96`. -/
inductive VerificationTrigger where
  | generalConsumerPlaces
  | onCondusefRequest
  | exOfficioReferringToPrevParagraph
  deriving DecidableEq, Repr

def lfpcArt96Before : List VerificationTrigger :=
  [.generalConsumerPlaces, .exOfficioReferringToPrevParagraph]

def lfpcArt96After : List VerificationTrigger :=
  [.generalConsumerPlaces, .onCondusefRequest, .exOfficioReferringToPrevParagraph]

def resolvePrevParagraph (pars : List VerificationTrigger) (oneBasedPos : Nat) :
    Option VerificationTrigger :=
  if oneBasedPos ≥ 2 then pars[oneBasedPos - 2]? else none

/--
A decree enacting clause that orders `"recorriéndose en su orden las subsecuentes"` while
inserting `Bis`/`Ter`/`Quater`/`Quinquies` fractions is self-contradictory whenever the
printed body keeps the subsequent Roman numerals unchanged.
-/
structure RenumberingClauseCheck where
  enactingOrdersShift : Bool
  insertedLabels : List String
  subsequentFirstBefore : String
  subsequentFirstPrintedAfter : String
  deriving DecidableEq, Repr

def lfpc24Check : RenumberingClauseCheck :=
  { enactingOrdersShift := true
  , insertedLabels := ["IX Quater", "IX Quinquies"]
  , subsequentFirstBefore := "X"
  , subsequentFirstPrintedAfter := "X" }

def lpdusf94Check : RenumberingClauseCheck :=
  { enactingOrdersShift := true
  , insertedLabels := ["XV Bis", "XV Ter"]
  , subsequentFirstBefore := "XVI"
  , subsequentFirstPrintedAfter := "XVI" }

def renumberingClauseContradictsBody (c : RenumberingClauseCheck) : Bool :=
  c.enactingOrdersShift && (c.subsequentFirstBefore == c.subsequentFirstPrintedAfter)

/--
**Theorem 3 (Cross-Law Sanction Mismatch, LFPC Art. 96 Predecessor Shift & Contradictory Renumbering):**
1. `LPDUSF Art. 94 fr. XV Bis` penalizes three in-term conducts (unilateral coverage change,
   unjustified premium adjustment, uncontracted cancellation) while citing `LISF Art. 200
   fr. VI inc. c)`, whose topic set (`[inAndOutOfNetworkCostDisclosure]`) has zero overlap
   with those conducts; and no single inciso `a`–`g` of `Art. 200 fr. VI` covers all three
   (even noting `inc. g`'s narrower prevention-program non-retaliation rule).
2. In `LFPC Art. 96`, inserting `¶2` (`onCondusefRequest`) shifts old `¶2` (`exOfficio`
   referring to `"el párrafo anterior"`) to `¶3`, redirecting `"el párrafo anterior"` from
   `generalConsumerPlaces` (`¶1`) to `onCondusefRequest` (`¶2`).
3. Both `LFPC Art. 24` (`IX Quater`/`IX Quinquies`) and `LPDUSF Art. 94` (`XV Bis`/`XV Ter`)
   carry enacting-clause shift instructions contradicted by their own printed fraction labels.
-/
theorem cross_law_sanction_mismatch_and_lfpc96_shift :
    topicsOverlap (lisfArt200FrVITopics 'c') lpdusf94XvBisSanctionedTopics = false ∧
    (['a', 'b', 'c', 'd', 'e', 'f', 'g'] : List Char).all
      (fun ch => !(lpdusf94XvBisSanctionedTopics.all (fun t => (lisfArt200FrVITopics ch).contains t))) = true ∧
    resolvePrevParagraph lfpcArt96Before 2 = some .generalConsumerPlaces ∧
    resolvePrevParagraph lfpcArt96After 3 = some .onCondusefRequest ∧
    resolvePrevParagraph lfpcArt96Before 2 ≠ resolvePrevParagraph lfpcArt96After 3 ∧
    renumberingClauseContradictsBody lfpc24Check = true ∧
    renumberingClauseContradictsBody lpdusf94Check = true := by
  decide

/-! ## Section 4: Behavioral Emergency Protocol State Machine — Diputados v1 vs. Final Dec 10 -/

/-- Diputados v1 (`CD-LXVI-III-1P-151`, `2026-12-02`, `LPDUSF Arts. 109–117`): CONDUSEF summary procedure. -/
structure DiputadosSummaryTrace where
  baseResolutionHours : Nat
  extensionHours : Nat
  hBase : baseResolutionHours ≤ 72
  hExt : extensionHours ≤ 24

def diputadosTotalHours (t : DiputadosSummaryTrace) : Nat :=
  t.baseResolutionHours + t.extensionHours

/-- Operative branch under final ratified `LPDUSF Art. 50 Ter` & `Art. 114` (continuous hours, `Art. 118`). -/
inductive FinalEmergencyBranch where
  | ordinaryInsurer               -- Art. 50 Ter ¶2–3: measures ≤ 4h, determination ≤ 24h
  | exceptionalMissingElement     -- Art. 50 Ter ¶3: objectively indispensable missing element, updates every 24h, ≤ 4h after receipt
  | condusefBefore24hExpiry       -- Art. 114 ¶2: original 24h determination deadline preserved
  | condusefAfter24hExpiry        -- Art. 114 ¶2: determination within 4h of CONDUSEF notification
  | condusefFromFirstContact      -- Art. 114 ¶2 + Art. 112: Art. 50 Ter deadlines start upon notification
  deriving DecidableEq, Repr

/-- Explicit behavioral trace for the insurer + CONDUSEF emergency management protocol (`Arts. 50 Ter, 112, 114, 118, 119`). -/
structure FinalEmergencyTrace where
  branch : FinalEmergencyBranch
  initialMeasuresHours : Nat
  determinationHoursFromStart : Nat
  condusefNotifyHour : Nat
  missingElementObjIndispensable : Bool
  justifiedWithin24h : Bool
  documentedEfforts : Bool
  updatesAtLeastEvery24h : Bool
  noRestartOnExtraRequests : Bool
  waitCycles24h : Nat
  hoursAfterElementReceipt : Nat
  postExpiryHoursFromNotify : Nat

/--
Statutory compliance predicate modeling `LPDUSF Art. 50 Ter` + `Art. 114` ¶2 + `Art. 118`:
- Ordinary / pre-expiry / first-contact branches enforce `≤ 4h` measures and `≤ 24h` determination.
- Post-expiry CONDUSEF intervention (`Art. 114` ¶2) enforces `≤ 4h` from notification.
- Exceptional branch (`Art. 50 Ter` ¶3, non-intervened or where `Art. 114` ¶2 does not override
  the missing-element exception) requires objective indispensability, justification within 24h,
  documented efforts, updates at least every 24h, no deadline restart on extra requests, and
  determination within `4h` after element receipt — with **no explicit numeric cap on `waitCycles24h`**.
Note: An unfounded claim (`missingElementObjIndispensable = false`) fails this predicate and is
sanctionable under `Art. 119` -> `Art. 94 fr. XV Ter`.
-/
def isCompliantFinalTrace (tr : FinalEmergencyTrace) : Prop :=
  match tr.branch with
  | .ordinaryInsurer =>
      tr.initialMeasuresHours ≤ 4 ∧ tr.determinationHoursFromStart ≤ 24
  | .condusefBefore24hExpiry =>
      tr.initialMeasuresHours ≤ 4 ∧ tr.condusefNotifyHour ≤ 24 ∧ tr.determinationHoursFromStart ≤ 24
  | .condusefAfter24hExpiry =>
      tr.condusefNotifyHour > 24 ∧
      tr.postExpiryHoursFromNotify ≤ 4 ∧
      tr.determinationHoursFromStart = tr.condusefNotifyHour + tr.postExpiryHoursFromNotify
  | .condusefFromFirstContact =>
      tr.condusefNotifyHour ≤ tr.initialMeasuresHours ∧
      tr.initialMeasuresHours ≤ tr.condusefNotifyHour + 4 ∧
      tr.condusefNotifyHour ≤ tr.determinationHoursFromStart ∧
      tr.determinationHoursFromStart ≤ tr.condusefNotifyHour + 24
  | .exceptionalMissingElement =>
      tr.initialMeasuresHours ≤ 4 ∧
      tr.missingElementObjIndispensable = true ∧
      tr.justifiedWithin24h = true ∧
      tr.documentedEfforts = true ∧
      tr.updatesAtLeastEvery24h = true ∧
      tr.noRestartOnExtraRequests = true ∧
      tr.hoursAfterElementReceipt ≤ 4 ∧
      tr.determinationHoursFromStart = 24 + 24 * tr.waitCycles24h + tr.hoursAfterElementReceipt

/-- Comparative institutional powers & emergency-network terms (Diputados v1 vs. Final Dec 10). -/
structure EmergencyInstitutionalDiff where
  condusefCanAuthorizeUrgentInSpecialProc : Bool
  condusefCanRuleBindingInSpecialProc : Bool
  condusefCanOrderOrGuaranteePayInSpecialProc : Bool
  preservesOtherCondusefProcedures : Bool
  emergencyCareWithoutNetworkRestrictions : Bool  -- LSCS Art. 203 Ter fr. IV
  art68BisDelayDamageAddition : Bool              -- Proposed addition (existing Art. 68 Bis remains intact)
  art68Bis1Art25IIDictamenBusinessDays : Nat
  deriving DecidableEq, Repr

def diputadosInstitutional : EmergencyInstitutionalDiff :=
  { condusefCanAuthorizeUrgentInSpecialProc := true     -- Diputados v1 Art. 113
  , condusefCanRuleBindingInSpecialProc := false
  , condusefCanOrderOrGuaranteePayInSpecialProc := false
  , preservesOtherCondusefProcedures := true            -- Diputados v1 Art. 116
  , emergencyCareWithoutNetworkRestrictions := true     -- Diputados v1 LSCS Art. 203 Ter fr. IV ("sin restricciones de red")
  , art68BisDelayDamageAddition := true                 -- Diputados v1 Art. 68 Bis ¶3
  , art68Bis1Art25IIDictamenBusinessDays := 15 }        -- Diputados v1 Art. 68 Bis 1 ¶4

def finalDec10Institutional : EmergencyInstitutionalDiff :=
  { condusefCanAuthorizeUrgentInSpecialProc := false    -- Final Art. 116 ¶2 ("no faculta ... autorizar tratamientos")
  , condusefCanRuleBindingInSpecialProc := false        -- Final Art. 116 ¶2 ("resolver con efectos vinculantes")
  , condusefCanOrderOrGuaranteePayInSpecialProc := false -- Final Art. 116 ¶2 ("ordenar ... el pago ... ni para garantizar")
  , preservesOtherCondusefProcedures := true            -- Final Art. 116 ¶2 ("sin perjuicio de ... en otros procedimientos")
  , emergencyCareWithoutNetworkRestrictions := false    -- Final LSCS Art. 203 Ter fr. IV ("y a lo señalado en la fracción III")
  , art68BisDelayDamageAddition := false                -- Proposed Art. 68 Bis addition dropped (existing general Art. 68 Bis unchanged)
  , art68Bis1Art25IIDictamenBusinessDays := 30 }        -- Final Art. 68 Bis 1 ¶4 (down from 60, doubled from Diputados's 15)

/--
**Theorem 4 (Behavioral Emergency-Protocol Bounds, Unfounded-Claim Rejection & Institutional Diff):**
1. Every Diputados v1 CONDUSEF summary-procedure trace completes in `≤ 96` hours.
2. Under the Final Dec 10 insurer protocol (`Art. 50 Ter` + `Art. 114`):
   - Every compliant `ordinaryInsurer` trace completes in `≤ 24` hours.
   - Every compliant `condusefAfter24hExpiry` trace completes within `≤ 4` hours of notification.
   - An unfounded missing-element claim (`missingElementObjIndispensable = false`) is **never**
     compliant (`¬ isCompliantFinalTrace`), matching `Art. 119` sanctionability.
   - Conditionally in the `exceptionalMissingElement` branch (non-intervened, objectively
     indispensable element still unreceived), for every horizon `H` there exists a **compliant**
     trace whose elapsed determination hours strictly exceed `H` (no explicit statutory ceiling).
3. Institutional diff: `Art. 116` ¶2 denies CONDUSEF urgent-treatment authorization, binding
   coverage rulings, and payment orders **within the special procedure** (preserving other
   procedures), `LSCS Art. 203 Ter fr. IV` replaces `"sin restricciones de red"` with `fr. III`
   tabulator conditions, and `Art. 68 Bis 1` moves `LISF Art. 25 fr. II` dictámenes from `15`
   (Diputados v1) to `30` business days (vs. `60` enacted).
-/
theorem emergency_protocol_diputados_bounded_vs_senado_unbounded :
    (∀ t : DiputadosSummaryTrace, diputadosTotalHours t ≤ 96) ∧
    (∀ tr : FinalEmergencyTrace,
      tr.branch = .ordinaryInsurer → isCompliantFinalTrace tr → tr.determinationHoursFromStart ≤ 24) ∧
    (∀ tr : FinalEmergencyTrace,
      tr.branch = .condusefAfter24hExpiry → isCompliantFinalTrace tr → tr.postExpiryHoursFromNotify ≤ 4) ∧
    (∀ tr : FinalEmergencyTrace,
      tr.branch = .condusefFromFirstContact → isCompliantFinalTrace tr →
      tr.condusefNotifyHour ≤ tr.initialMeasuresHours ∧
      tr.initialMeasuresHours ≤ tr.condusefNotifyHour + 4 ∧
      tr.condusefNotifyHour ≤ tr.determinationHoursFromStart ∧
      tr.determinationHoursFromStart ≤ tr.condusefNotifyHour + 24) ∧
    (∀ tr : FinalEmergencyTrace,
      tr.branch = .exceptionalMissingElement → tr.missingElementObjIndispensable = false →
      ¬ isCompliantFinalTrace tr) ∧
    (∀ H : Nat, ∃ tr : FinalEmergencyTrace,
      tr.branch = .exceptionalMissingElement ∧ isCompliantFinalTrace tr ∧
      tr.determinationHoursFromStart > H) ∧
    diputadosInstitutional.condusefCanAuthorizeUrgentInSpecialProc = true ∧
    finalDec10Institutional.condusefCanAuthorizeUrgentInSpecialProc = false ∧
    finalDec10Institutional.condusefCanRuleBindingInSpecialProc = false ∧
    finalDec10Institutional.condusefCanOrderOrGuaranteePayInSpecialProc = false ∧
    finalDec10Institutional.preservesOtherCondusefProcedures = true ∧
    diputadosInstitutional.emergencyCareWithoutNetworkRestrictions = true ∧
    finalDec10Institutional.emergencyCareWithoutNetworkRestrictions = false ∧
    finalDec10Institutional.art68Bis1Art25IIDictamenBusinessDays =
      2 * diputadosInstitutional.art68Bis1Art25IIDictamenBusinessDays := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩
  · intro t; unfold diputadosTotalHours; have := t.hBase; have := t.hExt; omega
  · intro tr hb hc; unfold isCompliantFinalTrace at hc; rw [hb] at hc; exact hc.2
  · intro tr hb hc; unfold isCompliantFinalTrace at hc; rw [hb] at hc; exact hc.2.1
  · intro tr hb hc; unfold isCompliantFinalTrace at hc; rw [hb] at hc; exact hc
  · intro tr hb hfalse hc; unfold isCompliantFinalTrace at hc; rw [hb] at hc; exact Bool.false_ne_true (hfalse ▸ hc.2.1)
  · intro H
    refine ⟨{ branch := .exceptionalMissingElement
            , initialMeasuresHours := 4
            , determinationHoursFromStart := 24 + 24 * H + 4
            , condusefNotifyHour := 0
            , missingElementObjIndispensable := true
            , justifiedWithin24h := true
            , documentedEfforts := true
            , updatesAtLeastEvery24h := true
            , noRestartOnExtraRequests := true
            , waitCycles24h := H
            , hoursAfterElementReceipt := 4
            , postExpiryHoursFromNotify := 0 }, rfl, ?_, ?_⟩
    · simp [isCompliantFinalTrace]
    · dsimp only; omega

/-! ## Section 5: The 60 / 70 / 80 Senior Rules (`LISF 208 fr. IV, 208 Quinquies, 200 VI(f)` & `LSCS 203 Quinquies`) -/

inductive PolicyProductKind where
  | standardizedSenior60Plus   -- LISF Art. 208 fr. IV + Art. 208 Quinquies
  | commercialGeneral          -- Commercial SGMM outside Art. 208 fr. IV
  deriving DecidableEq, Repr

structure SeniorPolicyRules where
  kind : PolicyProductKind
  maxEntryAgeCap : Nat
  maxRenewalAgeCap : Nat

/-- `LISF Art. 208 Quinquies fr. II & III`: minimum floors on maximum entry/renewal age caps (`≥ 70`, `≥ 80`). -/
def compliesWithArt208QuinquiesAgeFloors (p : SeniorPolicyRules) : Prop :=
  p.kind = .standardizedSenior60Plus →
    p.maxEntryAgeCap ≥ 70 ∧ p.maxRenewalAgeCap ≥ 80

/-- Age eligibility alone (separate from underwriting/contracting requirements under `Art. 208 Quinquies I & V`). -/
def ageEligibleForEntry (p : SeniorPolicyRules) (ageAtSigning : Nat) : Prop :=
  ageAtSigning ≤ p.maxEntryAgeCap

def ageEligibleForRenewal (p : SeniorPolicyRules) (ageAtRenewalStart : Nat) : Prop :=
  ageAtRenewalStart ≤ p.maxRenewalAgeCap

/-- Full acceptance requires BOTH age eligibility AND satisfying the product's contracting/renewal rules (`fr. I & V`). -/
def acceptedForEntry (p : SeniorPolicyRules) (ageAtSigning : Nat) (meetsContractingReqs : Bool) : Prop :=
  ageEligibleForEntry p ageAtSigning ∧ meetsContractingReqs = true

/-- Individual vs. collective policy requester scope (`LSCS Art. 203 Quinquies` vs. `LISF Art. 200 fr. VI inc. f`). -/
inductive PolicyModRequester where
  | individualInsured (age : Nat)
  | collectiveContratante
  deriving DecidableEq, Repr

/-- `LSCS Art. 203 Quinquies` right to *request* an enumerated sum-insured decrease before renewal without coverage gap. -/
def lscs203QuinquiesDecreaseRequestEligible
    (req : PolicyModRequester) (beforeRenewal continuousCoverage : Bool) (oldSum newSum : Nat) : Prop :=
  beforeRenewal = true ∧ continuousCoverage = true ∧ newSum < oldSum ∧
  match req with
  | .individualInsured age => age ≥ 60
  | .collectiveContratante => True

/-- `LISF Art. 200 fr. VI inc. f)` expressly refers to `"en los seguros individuales"` (unlike `LSCS 203 Quinquies`). -/
def lisf200FrVIfCoversRequester : PolicyModRequester → Bool
  | .individualInsured age => decide (age ≥ 60)
  | .collectiveContratante => false

/--
**Theorem 5 (Senior 60 / 70 / 80 Rules — Cap Floors, Eligibility vs. Acceptance & Collective Scope Divergence):**
1. A standardized 60+ policy with `maxEntryAgeCap = 75, maxRenewalAgeCap = 90` complies with
   `Art. 208 Quinquies` (`70`/`80` are floors on caps, not upper bans).
2. Under a statutory-minimum `70`/`80` standardized 60+ policy, age `70` is age-eligible while
   age `71` is not; age `80` is renewal-age-eligible while age `81` is not; yet age `70` still
   fails `acceptedForEntry` if `Art. 208 Quinquies fr. I` contracting requirements are unmet.
3. A commercial general policy outside `Art. 208 fr. IV` with a `64`-year entry cap does not
   violate `Art. 208 Quinquies`.
4. `LSCS Art. 203 Quinquies` grants both individual insureds (`≥ 60`) and collective
   `contratantes` the pre-renewal right to *request* an enumerated sum decrease (`newSum < oldSum`,
   without guaranteeing insurer approval or sum increases), whereas `LISF Art. 200 fr. VI inc. f)`
   expressly restricts its offering mandate to individual policies (`collectiveContratante → false`).
-/
theorem senior_age_floors_60_70_80_scope_and_boundaries :
    let generousSenior : SeniorPolicyRules :=
      { kind := .standardizedSenior60Plus, maxEntryAgeCap := 75, maxRenewalAgeCap := 90 }
    let minStatutorySenior : SeniorPolicyRules :=
      { kind := .standardizedSenior60Plus, maxEntryAgeCap := 70, maxRenewalAgeCap := 80 }
    let commercialCapped64 : SeniorPolicyRules :=
      { kind := .commercialGeneral, maxEntryAgeCap := 64, maxRenewalAgeCap := 74 }
    compliesWithArt208QuinquiesAgeFloors generousSenior ∧
    compliesWithArt208QuinquiesAgeFloors minStatutorySenior ∧
    compliesWithArt208QuinquiesAgeFloors commercialCapped64 ∧
    ageEligibleForEntry minStatutorySenior 70 ∧
    ¬ ageEligibleForEntry minStatutorySenior 71 ∧
    ¬ acceptedForEntry minStatutorySenior 70 false ∧
    ageEligibleForRenewal minStatutorySenior 80 ∧
    ¬ ageEligibleForRenewal minStatutorySenior 81 ∧
    lscs203QuinquiesDecreaseRequestEligible (.individualInsured 65) true true 10000000 5000000 ∧
    lscs203QuinquiesDecreaseRequestEligible .collectiveContratante true true 10000000 5000000 ∧
    ¬ lscs203QuinquiesDecreaseRequestEligible (.individualInsured 65) true true 5000000 10000000 ∧
    lisf200FrVIfCoversRequester (.individualInsured 65) = true ∧
    lisf200FrVIfCoversRequester .collectiveContratante = false := by
  dsimp only [compliesWithArt208QuinquiesAgeFloors, ageEligibleForEntry, ageEligibleForRenewal,
    acceptedForEntry, lscs203QuinquiesDecreaseRequestEligible, lisf200FrVIfCoversRequester]
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, rfl, rfl⟩
  · intro _; omega
  · intro _; omega
  · intro h; cases h
  · omega
  · intro h; omega
  · intro ⟨_, h⟩; cases h
  · omega
  · intro h; omega
  · exact ⟨rfl, rfl, by omega, by omega⟩
  · exact ⟨rfl, rfl, by omega, trivial⟩
  · intro ⟨_, _, h, _⟩; omega

/-! ## Section 6: Complete Fine-Band Arithmetic (`LISF 485 & 489`, `LPDUSF 94`, `LGS 421 Quáter & 422`) -/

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

/-- Illustrative 2026 UMA valuation in centavos (`$117.31` = `11,731` centavos). -/
def umaToCentavos2026 (umas : Nat) : Nat := umas * umaDaily2026Centavos

/-- Obligations created/amended in `LISF` and whether `Art. 485 fr. IV inc. t)` expressly cites them. -/
inductive NewLisfObligation where
  | art99P3CommissionReceipt
  | art200FrVIcToG
  | art208TerPortability
  | art294FrXXIICoercion
  | art200FrVII20DayRenewalNotice
  | art208QuaterIndividualFund
  | art208QuinquiesSeniorProduct
  deriving DecidableEq, Repr

def lisf485FrIVtCovers : NewLisfObligation → Bool
  | .art99P3CommissionReceipt | .art200FrVIcToG | .art208TerPortability | .art294FrXXIICoercion => true
  | .art200FrVII20DayRenewalNotice | .art208QuaterIndividualFund | .art208QuinquiesSeniorProduct => false

/--
**Theorem 6 (Complete 10-Endpoint LISF Art. 485 Surge, Enforcement-Scope Gap & Accurate LPDUSF Art. 94 Comparators):**
1. All **10** `LISF Art. 485` band endpoints increase by exact multipliers:
   - `I`: `7.5x` / `7.5x`; `II`: `7x` / `8x`; `III`: `7⅓x` / `7⅓x`; `IV`: `8x` / `7.5x`; `V`: `7.5x` / `8x`
     (up to `$93,848,000.00` MXN at illustrative 2026 UMA).
2. Transferring `fr. III inc. f–k` to `fr. IV inc. n–s` multiplies their floor by `13⅓x` and cap by `10x`.
3. `LISF Art. 485 fr. IV inc. t)` (`40,000–150,000` UMA) omits `Art. 200 fr. VII`, `Art. 208 Quater`,
   and `Art. 208 Quinquies`, leaving them to `LISF Art. 489`'s residual `200–5,000` band (`30x` lower cap,
   `200x` lower floor).
4. In `LPDUSF Art. 94`, `fr. XV Ter` (`22,000–110,000` UMA = `$2,580,820`–`$12,904,100` at 2026 UMA)
   is **`36⅔x`** of enacted `fr. VI`'s `3,000`-unit ordinary band (`110,000 * 3 = 3,000 * 110`), **`55x`**
   of the `2,000`-unit bands (`fr. III, VIII, XI–XV, XVII`), and **`22x`** of `fr. XV Bis` (`5,000` UMA)
   — separately noting `fr. IV` (claim-linked up to `10,000` UDI), `fr. IX` (`Art. 84`), and recidivism doubling.
5. `LGS Art. 421 Quáter` (`500–2,000` UMA = up to `$234,620` for `Art. 43`) vs. conditional `LGS Art. 422`
   residual ceiling (`16,000` units = `$1,876,960`, `8x` higher, zero statutory minimum).
-/
theorem lisf_art485_and_lpdusf_art94_fine_surge_2026 :
    -- All 10 LISF Art. 485 endpoint multipliers
    lisf485BandI.newMinUma * 2 = lisf485BandI.oldMinUnits * 15 ∧
    lisf485BandI.newMaxUma * 2 = lisf485BandI.oldMaxUnits * 15 ∧
    lisf485BandII.newMinUma = lisf485BandII.oldMinUnits * 7 ∧
    lisf485BandII.newMaxUma = lisf485BandII.oldMaxUnits * 8 ∧
    lisf485BandIII.newMinUma * 3 = lisf485BandIII.oldMinUnits * 22 ∧
    lisf485BandIII.newMaxUma * 3 = lisf485BandIII.oldMaxUnits * 22 ∧
    lisf485BandIV.newMinUma = lisf485BandIV.oldMinUnits * 8 ∧
    lisf485BandIV.newMaxUma * 2 = lisf485BandIV.oldMaxUnits * 15 ∧
    lisf485BandV.newMinUma * 2 = lisf485BandV.oldMinUnits * 15 ∧
    lisf485BandV.newMaxUma = lisf485BandV.oldMaxUnits * 8 ∧
    -- Illustrative 2026 UMA valuations (centavos)
    umaToCentavos2026 lisf485BandIV.newMinUma = 469240000 ∧
    umaToCentavos2026 lisf485BandIV.newMaxUma = 1759650000 ∧
    umaToCentavos2026 lisf485BandV.newMaxUma = 9384800000 ∧
    -- Transfer of fr. III inc. f..k -> fr. IV inc. n..s (13⅓x floor, 10x cap)
    lisf485BandIV.newMinUma * 3 = lisf485BandIII.oldMinUnits * 40 ∧
    lisf485BandIV.newMaxUma = lisf485BandIII.oldMaxUnits * 10 ∧
    -- Art. 485 fr. IV inc. t) coverage gap -> Art. 489 residual (200-5,000: 200x floor, 30x cap)
    lisf485FrIVtCovers .art99P3CommissionReceipt = true ∧
    lisf485FrIVtCovers .art200FrVII20DayRenewalNotice = false ∧
    lisf485FrIVtCovers .art208QuaterIndividualFund = false ∧
    lisf485FrIVtCovers .art208QuinquiesSeniorProduct = false ∧
    lisf485BandIV.newMinUma = 200 * 200 ∧
    lisf485BandIV.newMaxUma = 5000 * 30 ∧
    -- LPDUSF Art. 94 fr. XV Ter (110,000 UMA) vs. fr. VI (3,000 -> 36⅔x), 2,000-unit bands (55x), XV Bis (22x)
    110000 * 3 = 3000 * 110 ∧
    110000 = 2000 * 55 ∧
    110000 = 5000 * 22 ∧
    umaToCentavos2026 5000 = 58655000 ∧
    umaToCentavos2026 22000 = 258082000 ∧
    umaToCentavos2026 110000 = 1290410000 ∧
    -- LGS Art. 421 Quáter vs. conditional Art. 422 residual ceiling
    16000 = 2000 * 8 ∧
    umaToCentavos2026 2000 = 23462000 ∧
    umaToCentavos2026 16000 = 187696000 := by
  decide

/-! ## Section 7: Separated Transitory Clocks (`Transitorios Primero–Séptimo`) -/

/--
Four distinct statutory time origins (taking DOF publication as Day `0`):
- `Primero`: general entry into force = `pubDay + 1 = 1`.
- `Segundo` & `Tercero`: secondary rulemaking deadline = `generalEffDay + 180 = 181`.
- `Cuarto`: regulated-entity adaptation deadline for a given secondary rule that enters
  into force on `regEffDay` = `regEffDay + 180` (equals Day `361` when `regEffDay = 181`).
- `Séptimo`: `LPDUSF Arts. 50 Ter, 94 fr. XV Ter`, and `Título Noveno` enter into force
  strictly at `pubDay + 180 = 180`, independently of `Transitorio Cuarto`.
-/
def pubDay : Nat := 0
def generalEffDay : Nat := pubDay + 1
def regMandateDeadlineDay : Nat := generalEffDay + 180
def cuartoComplianceDay (regEffDay : Nat) : Nat := regEffDay + 180
def septimoActivationDay : Nat := pubDay + 180

/-- Topics explicitly enumerated in `Transitorio Segundo` (CNSF 180-day mandate). -/
inductive CnsfSecondaryRuleTopic where
  | portability
  | portabilityCertificateContents
  | homogeneousDefinitions
  | commissionTransparency
  | individualizedSeniorFundArt208Quater
  | senior60PlusProductArt208Quinquies
  deriving DecidableEq, Repr

def listedInTransitorioSegundo : CnsfSecondaryRuleTopic → Bool
  | .portability | .portabilityCertificateContents
  | .homogeneousDefinitions | .commissionTransparency => true
  | .individualizedSeniorFundArt208Quater | .senior60PlusProductArt208Quinquies => false

/--
**Theorem 7 (Separated Transitory Origins, Chained Clock & Transitorio Segundo Scope Gap):**
1. Taking publication as Day `0`, `Primero` = Day `1`, `Séptimo` = Day `180`, `Segundo`/`Tercero`
   statutory deadline = Day `181`, and conditional on a secondary rule taking effect on Day `181`,
   `Cuarto` compliance falls on Day `361`.
2. Because `Cuarto` chains on each secondary rule's entry into force with no statutory backstop,
   late rulemaking pushes compliance past any horizon `D` (`∀ D, ∃ regEffDay, cuartoComplianceDay regEffDay > D`).
3. For every non-retroactive secondary rule effective date (`regEffDay ≥ 1`), `Transitorio Séptimo`
   (Day `180`) activates strictly before `Transitorio Cuarto`'s deadline (`180 < regEffDay + 180`).
4. `Transitorio Segundo` expressly names 4 CNSF topics while omitting `Art. 208 Quater` (individual
   fund) and `Art. 208 Quinquies` (60/70/80 senior rules), leaving any timeline for them to `Tercero`'s
   broader implementing mandate or general authority.
-/
theorem transitorios_chained_clock_and_split_enforcement :
    generalEffDay = 1 ∧
    septimoActivationDay = 180 ∧
    regMandateDeadlineDay = 181 ∧
    cuartoComplianceDay regMandateDeadlineDay = 361 ∧
    (∀ D : Nat, ∃ regEffDay : Nat, cuartoComplianceDay regEffDay > D) ∧
    (∀ regEffDay : Nat, regEffDay ≥ 1 → septimoActivationDay < cuartoComplianceDay regEffDay) ∧
    listedInTransitorioSegundo .portability = true ∧
    listedInTransitorioSegundo .individualizedSeniorFundArt208Quater = false ∧
    listedInTransitorioSegundo .senior60PlusProductArt208Quinquies = false := by
  refine ⟨rfl, rfl, rfl, rfl, ?_, ?_, rfl, rfl, rfl⟩
  · intro D
    refine ⟨D, ?_⟩
    unfold cuartoComplianceDay
    omega
  · intro regEffDay h
    unfold septimoActivationDay cuartoComplianceDay pubDay
    omega

end Iniciativas.ReformaSGMM_2026_12_10
