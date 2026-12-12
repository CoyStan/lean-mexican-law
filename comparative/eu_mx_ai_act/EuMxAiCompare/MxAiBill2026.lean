import Iniciativas.LeyGeneralIA_2026_12_10

/-!
# EuMxAiCompare.MxAiBill2026

Formal startup-impact model of the proposed Mexican Senate AI Bill:
**Ley General para Regular y Fomentar el Uso de la Inteligencia Artificial en México**
(`LXVI/3PPO-383/165643`, introduced `2026-12-10`, PDF SHA-256
`3c1d8f48f56c9334fedb990afb5a20f42d89cb291faf9982501f2ea342abaabe`).

**Quarantine & limitations notice:**
- This is an unapproved Senate initiative (NOT enacted law). Kept in its own quarantined
  comparative package (`comparative/eu_mx_ai_act/`), separate from enacted `MxLaw/`.
- Certifies consequences strictly of this encoded reading of the bill; not legal advice.
- Sectoral regimes left intact by the bill (COFEPRIS health devices, CNBV/Banxico financial
  rules, LFPDPPP data protection, PROFECO consumer law) are outside this module.
- Open-source text check (corpus-level fact, not a Lean theorem): across all 257 PDF pages
  (240 articles + 11 transitorios), the phrases "código abierto", "software libre", and
  "open source" occur 0 times (Art. 143 and Art. 185 scale indirectly by accessibility and
  conditions of provision).

Key statutory rules modeled verbatim:
- **Horizontal duties (apply regardless of Art. 144 classification):**
  - `Art. 98` (pp. 128-129): abstain from deliberate grave harm and, upon actual knowledge
    ("conocimiento efectivo") of a grave, concrete, reasonably foreseeable risk within one's
    control, adopt reasonable measures (with reinforced attention to non-consensual intimate
    content).
  - `Art. 99` (pp. 129-130): prohibited digital-violence practices (including intimate deepfakes)
    for willful/knowing conduct, and developer/provider liability when omitting reasonable
    measures before a grave, repeated, documented pattern of abuse within its control.
  - `Art. 174 p.1`: notify users when AI directly affects a decision/recommendation/evaluation.
  - `Art. 174 p.2`: disclose sponsored/paid AI rankings or recommendations.
  - `Arts. 175-176`: accessible explanation and right to request meaningful human review.
  - `Art. 183` (p. 192): disclose direct AI / conversational-agent interaction when confusion
    with a human is reasonably possible.
  - `Art. 184`: legal entities (*personas morales*) publishing realistic synthetic audio,
    image, or video must label synthetic origin when cumulative prongs I-III hold.
  - `Arts. 216-222` & `Art. 227 fr. V`: citizen complaints and repeated transparency-breach fines.
- **Pre-launch EIA tension (`Arts. 19 p.3 & 138 p.1` vs. `Art. 144 last para`):**
  - `Art. 138 p.1` (p. 150) and `Art. 19 p.3` require elaborating an internal Algorithmic Impact
    Assessment and Human-Rights Evaluation *before* implementation whenever possible high-risk
    status is identifiable beforehand (`Art. 140 p.2`: no prior filing or approval required).
  - `Art. 144 last para` states an unnotified system is not considered high-risk for reinforced
    high-risk duties until definitive notice.
  - Modeled explicitly via `strictPreLaunchEia` so both readings stay visible.
- **High-risk classification (`Arts. 8, 143, 144, 164, 165, 166`):**
  - `Art. 164` contexts are explicitly non-automatic (`Art. 164` p. 176).
  - `Art. 165` (p. 177) excludes auxiliary/preventive functions ONLY while the system does not
    itself adopt or substantially determine an adverse final decision (`Art. 165` para. 2).
  - `Art. 166` (p. 177) excludes pure GPAI/foundation models from high-risk by general capacity
    alone, EXCEPT when placed on the market for an Art. 164 purpose or substantially modified for
    one (`Art. 166` fr. I-IV).
- **Mandatory certification (`Art. 150`, pp. 159-160):**
  - `Art. 150 p.4`: internal evaluation + declaration of conformity alone do not replace
    mandatory certification.
  - `Art. 150 p.5`: certification may be obtained via **four pathways**: (a) accredited body,
    (b) foreign equivalence (`Art. 152`), (c) sectoral equivalence (notably financial controls,
    `Arts. 169/170/213`), or (d) technical lineamientos (still undefined in the bill).
  - `Art. 150` penultimate para (p. 160): exigible only after definitive classification AND once
    applicable technical lineamientos exist.
- **Prohibitions (`Art. 161`, pp. 171-172 + `Arts. 158, 162`):**
  - `Art. 161 fr. V` (emotion recognition) is wider in contexts than EU Art. 5(1)(f) (adds
    migration, policing, and recruitment) and narrower in its condition (requires discrimination,
    autonomy harm, or lack of verifiable scientific basis).
  - `Art. 161 fr. VII` (deceptive synthetic content / intimate deepfakes) requires
    `"deliberadamente"`. Note: this prohibition gate models `Art. 161` only; ex-post conduct and
    pattern-of-abuse duties under `Arts. 98-99` apply separately.
  - `Arts. 158, 162`: determination requires a reasoned authority resolution with hearing.
- **Fines (`Arts. 235-236`, pp. 242-243):**
  - `Art. 235 fr. II`: 100-160,000 UMA (`Art. 227`) and 200-320,000 UMA (`Art. 228`), non-cumulative.
  - `Art. 236`: no fixed percentage cap for startups; the amount is individualized using mandatory
    criteria (`Art. 236`, second list, frs. I-III: economic capacity, size/maturity/resources,
    MiPyME or startup status) and may not produce or foster closure (`Art. 236` para. 4, p. 243).
-/

namespace EuMxAiCompare.MxAiBill2026

open Iniciativas.LeyGeneralIA_2026_12_10

/-- Art. 161 exclusive catalog of prohibited applications (I-VIII). -/
inductive ProhibitedPractice where
  | I_subliminalManipulation
  | II_socialScoring
  | III_massPublicBiometrics
  | IV_massSurveillance
  | V_emotionWorkEduMigrationPolice
  | VI_lethalAutonomous
  | VIIa_fraudDeepfake
  | VIIb_nonConsensualIntimate
  | VIIc_csam
  | VIId_electoralIllicit
  | VIII_malwareBackdoors
  deriving DecidableEq, Repr

/-- Art. 164 candidate high-risk contexts (non-automatic by Art. 164 p. 176). -/
inductive Art164Context where
  | I_healthClinical
  | II_justicePublicSafety
  | III_criticalInfrastructure
  | IV_electoralAdministration
  | V_educationAdmissions
  | VI_employmentHr
  | VII_creditFinancialInsurance
  | VIII_environmentCivilProtection
  | IX_biometricSensitiveProfiling
  deriving DecidableEq, Repr

/-- Art. 165 auxiliary/preventive exclusions (disqualified by Art. 165 p.2 on adverse decisions). -/
inductive Art165Exclusion where
  | I_antiFraud
  | II_antiMoneyLaundering
  | III_securityMonitoring
  | IV_identityAuth
  | V_internalTestingQa
  | VI_assistiveNonSubstantial
  | VII_adminComplianceCyber
  | VIII_incidentResponse
  deriving DecidableEq, Repr

/-- Procedural posture under Art. 144 and Art. 150 (p. 160). -/
structure MxProceduralContext where
  /-- Whether the Autoridad Nacional has notified a definitive Art. 144 classification. -/
  art144DefinitiveNotice : Bool := false
  /-- Whether technical certification lineamientos required by Art. 150 (p. 160) exist. -/
  art150LineamientosIssued : Bool := false
  /-- Interpretive switch for the Art. 138 p.1 / Art. 19 p.3 vs. Art. 144 last para tension. -/
  strictPreLaunchEia : Bool := true
  deriving DecidableEq, Repr

/-- Verbatim factual profile of an AI system under Mexico's Senate AI Bill. -/
structure MxSystem where
  -- Horizontal non-high-risk triggers (Arts. 98, 174-176, 183, 184)
  directHumanInteractionConfusable : Bool := false
  legalEntityPublishesSyntheticMediaArt184 : Bool := false
  sponsoredRankingsArt174 : Bool := false
  directlyAffectsUserDecisionsArt174_176 : Bool := false
  -- GPAI / foundation model posture (Arts. 166, 185)
  isGpaiOrFoundationModel : Bool := false
  gpaiMarketedForArt164Purpose : Bool := false
  -- High-risk candidate posture (Arts. 143, 164, 165)
  art164Context : Option Art164Context := none
  meetsArt143Criteria : Bool := false
  identifiableAsPossibleHighRiskPreLaunch : Bool := false
  art165Exclusion : Option Art165Exclusion := none
  art165AutonomousAdverseDecision : Bool := false
  -- Prohibited practices (Art. 161 only; Arts. 98-99 ex-post duties handled separately)
  prohibitedPractice : Option ProhibitedPractice := none
  /-- Art. 161 fr. V conditional prong (discrimination / autonomy / no scientific basis). -/
  art161VConditionMet : Bool := false
  /-- Art. 161 fr. VII deliberate mens rea ("deliberadamente"). -/
  art161VIIDeliberate : Bool := false
  /-- Art. 161 last paragraph lawful carve-out applies. -/
  art161CarveOut : Bool := false
  deriving DecidableEq, Repr

/-- Whether an Art. 161 prohibited practice is actually triggered on the bill's text.
    Note: covers Art. 161 only; ex-post conduct and pattern-of-abuse duties live in Arts. 98-99. -/
def MxSystem.triggersArt161 (s : MxSystem) : Bool :=
  if s.art161CarveOut then false
  else match s.prohibitedPractice with
  | none => false
  | some .V_emotionWorkEduMigrationPolice => s.art161VConditionMet
  | some .VIIa_fraudDeepfake
  | some .VIIb_nonConsensualIntimate
  | some .VIIc_csam
  | some .VIId_electoralIllicit => s.art161VIIDeliberate
  | some _ => true

/-- Art. 165 safe harbor holds only while the system does not adopt/determine adverse final decisions. -/
def MxSystem.art165SafeHarborHolds (s : MxSystem) : Bool :=
  s.art165Exclusion.isSome && !s.art165AutonomousAdverseDecision

/-- Art. 166: pure GPAI models are excluded from high-risk unless marketed/adapted for an Art. 164 purpose. -/
def MxSystem.pureGpaiShielded (s : MxSystem) : Bool :=
  s.isGpaiOrFoundationModel && !s.gpaiMarketedForArt164Purpose

/-- Whether the system is eligible for Art. 144 high-risk classification. -/
def MxSystem.eligibleForHighRisk (s : MxSystem) : Bool :=
  !s.pureGpaiShielded &&
  s.art164Context.isSome &&
  s.meetsArt143Criteria &&
  !s.art165SafeHarborHolds

/-- Effective regulatory tier under Mexico's Senate AI Bill. -/
inductive MxTier where
  /-- Subject to horizontal general duties (Arts. 98, 174-176, 183, 184), not Art. 145. -/
  | generalNonHighRisk
  /-- Pure GPAI / foundation model: Art. 166 shielded from high-risk; Art. 185 diligence applies. -/
  | gpaiDiligenceTier
  /-- Formally notified high-risk system under Art. 144: Art. 145 reinforced regime applies. -/
  | highRiskNotified
  /-- Prohibited under Art. 161 (subject to Art. 158/162 reasoned resolution). -/
  | prohibitedArt161
  deriving DecidableEq, Repr

def classifyMx (ctx : MxProceduralContext) (s : MxSystem) : MxTier :=
  if s.triggersArt161 then
    .prohibitedArt161
  else if s.pureGpaiShielded then
    .gpaiDiligenceTier
  else if s.eligibleForHighRisk && ctx.art144DefinitiveNotice then
    .highRiskNotified
  else
    .generalNonHighRisk

/-- Named legal duties under Mexico's Senate AI Bill. -/
inductive MxDuty where
  | art98_abstainGraveHarm
  | art183_aiInteractionDisclosure
  | art184_syntheticMediaLabeling
  | art174_sponsoredRankingDisclosure
  | art174_176_userNoticeExplanationHumanReview
  | art185_gpaiReasonableDiligenceMeans
  | art138_internalImpactAssessment
  | art19_humanRightsEvaluation
  | art145_riskLifecycleValidationOversightTraceability
  | art145_viii_internalExternalAudits
  | art195_nationalRegistry
  | art150_mandatoryCertificationFourPathways
  | art161_prohibitionSubjectToArt158Resolution
  deriving DecidableEq, Repr

/-- Horizontal duties applicable to any private AI system regardless of Art. 144 classification. -/
def horizontalDutiesMx (s : MxSystem) : List MxDuty :=
  [.art98_abstainGraveHarm]
  ++ (if s.directHumanInteractionConfusable then [.art183_aiInteractionDisclosure] else [])
  ++ (if s.legalEntityPublishesSyntheticMediaArt184 then [.art184_syntheticMediaLabeling] else [])
  ++ (if s.sponsoredRankingsArt174 then [.art174_sponsoredRankingDisclosure] else [])
  ++ (if s.directlyAffectsUserDecisionsArt174_176 then [.art174_176_userNoticeExplanationHumanReview] else [])

/-- Complete named duty list for a system under the given procedural context. -/
def dutiesMx (ctx : MxProceduralContext) (s : MxSystem) : List MxDuty :=
  let base := horizontalDutiesMx s
  let preLaunchEia :=
    if ctx.strictPreLaunchEia && s.eligibleForHighRisk && s.identifiableAsPossibleHighRiskPreLaunch && !ctx.art144DefinitiveNotice then
      [.art138_internalImpactAssessment, .art19_humanRightsEvaluation]
    else []
  match classifyMx ctx s with
  | .prohibitedArt161 => base ++ [.art161_prohibitionSubjectToArt158Resolution]
  | .gpaiDiligenceTier => base ++ [.art185_gpaiReasonableDiligenceMeans]
  | .generalNonHighRisk => base ++ preLaunchEia
  | .highRiskNotified =>
      base
      ++ [ .art138_internalImpactAssessment
         , .art19_humanRightsEvaluation
         , .art145_riskLifecycleValidationOversightTraceability
         , .art145_viii_internalExternalAudits
         , .art195_nationalRegistry ]
      ++ (if ctx.art150LineamientosIssued then [.art150_mandatoryCertificationFourPathways] else [])

/-- Exact 2026 statutory fine maxima in MXN centavos (pinned from `Iniciativas.LeyGeneralIA_2026_12_10`). -/
def regularMaxFineCentavos : Nat := art227MaxUma * uma2026Centavos
def graveMaxFineCentavos : Nat := art228MaxUma * uma2026Centavos

-- ===========================================================================
-- QUANTIFIED STRUCTURAL INVARIANTS OF THE MEXICAN MODEL
-- ===========================================================================

/-- Every private AI system always carries at least Art. 98 (never literally "0 duties"). -/
theorem mx_duties_always_include_art98 (ctx : MxProceduralContext) (s : MxSystem) :
    MxDuty.art98_abstainGraveHarm ∈ dutiesMx ctx s := by
  unfold dutiesMx horizontalDutiesMx
  cases classifyMx ctx s <;> simp

/-- Art. 144 last para + Art. 164 p. 176: without a definitive Art. 144 notice, no system
    enters the `highRiskNotified` tier (even if in an Art. 164 context). -/
theorem mx_unnotified_never_high_risk_notified (ctx : MxProceduralContext) (s : MxSystem)
    (hUnnotified : ctx.art144DefinitiveNotice = false) :
    classifyMx ctx s ≠ .highRiskNotified := by
  unfold classifyMx
  simp [hUnnotified]
  cases s.triggersArt161 <;> cases s.pureGpaiShielded <;> simp

/-- Art. 150 (p. 160): mandatory certification is not exigible until technical lineamientos exist. -/
theorem mx_art150_cert_requires_lineamientos (ctx : MxProceduralContext) (s : MxSystem)
    (hNoLin : ctx.art150LineamientosIssued = false) :
    MxDuty.art150_mandatoryCertificationFourPathways ∉ dutiesMx ctx s := by
  unfold dutiesMx horizontalDutiesMx
  simp [hNoLin]
  cases classifyMx ctx s <;>
    cases s.directHumanInteractionConfusable <;>
    cases s.legalEntityPublishesSyntheticMediaArt184 <;>
    cases s.sponsoredRankingsArt174 <;>
    cases s.directlyAffectsUserDecisionsArt174_176 <;>
    simp <;>
    (try (cases ctx.strictPreLaunchEia <;> cases s.eligibleForHighRisk <;>
      cases s.identifiableAsPossibleHighRiskPreLaunch <;> cases ctx.art144DefinitiveNotice <;> simp))

/-- Art. 166: a pure GPAI model not marketed for an Art. 164 purpose (and not Art. 161 prohibited)
    lands in `gpaiDiligenceTier`, never `highRiskNotified`. -/
theorem mx_pure_gpai_without_art164_purpose_not_high_risk (ctx : MxProceduralContext) (s : MxSystem)
    (hNotProh : s.triggersArt161 = false)
    (hGpai : s.isGpaiOrFoundationModel = true)
    (hNot164 : s.gpaiMarketedForArt164Purpose = false) :
    classifyMx ctx s = .gpaiDiligenceTier := by
  unfold classifyMx MxSystem.pureGpaiShielded
  simp [hNotProh, hGpai, hNot164]

end EuMxAiCompare.MxAiBill2026
