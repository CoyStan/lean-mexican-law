import EuLawLean.AIAct.Classification
import EuLawLean.AIAct.Timeline
import EuLawLean.AIAct.GPAI.Obligations
import EuMxAiCompare.MxAiBill2026

/-!
# EuMxAiCompare.StartupBridge

**Cross-jurisdictional comparative bridge (v2.1):**
- **EU side (imported directly from `ValentinStrach/eu-law-lean`, Apache-2.0, rev `b46e33036cfb`):**
  - `EuLawLean.AIAct.Classification` (Reg. (EU) 2024/1689 as amended by Reg. (EU) 2026/1744)
  - `EuLawLean.AIAct.Timeline` (Omnibus dates: Annex III 2 Dec 2027, Annex I 2 Aug 2028,
    Art. 111(2) grandfathering & 2 Aug 2030 public-authority deadline, Art. 50 2 Aug 2026 +
    Art. 111(4) 2 Dec 2026 legacy marking deadline, Art. 5(1)(ba)/(bb) 2 Dec 2026)
  - `EuLawLean.AIAct.GPAI.Obligations` (Arts. 53, 54, 55, open-source Arts. 53(2)/54(6),
    Art. 101(1) GPAI fine cap)
  - *Upstream provenance note:* as of `b46e33036cfb`, `eu-law-lean`'s AI Act module does not
    have a human-review entry in its own `reviews.json`, and its coverage file explicitly notes
    that Chapter III requirements, Art. 43 conformity assessment, and Art. 99 fines are not
    modeled upstream. Any Art. 43 or Art. 99(6) rule below is explicitly prefixed `bridgeEu*`
    to mark it as this bridge package's own local encoding, NOT an upstream definition.
- **Mexico side (quarantined proposed bill, NOT enacted law):**
  - Senate AI Bill `LXVI/3PPO-383/165643` (introduced `2026-12-10`), modeled in
    `EuMxAiCompare.MxAiBill2026` using pinned constants from `Iniciativas.LeyGeneralIA_2026_12_10`.

## Architecture
Every startup scenario is described **once** in a jurisdiction-neutral `SharedStartupFacts`
record and deterministically projected into BOTH `EuLaw.AIAct.System` / `GPAI.Provider` and
`MxSystem`. Genuine structural properties are proved with universal quantifiers (`∀`) or
explicit witness separation below; concrete startup archetypes live separately in
`EuMxAiCompare.StartupScenarios` as `#guard` worked examples.
-/

namespace EuMxAiCompare.StartupBridge

open EuLaw.Time
open EuLaw.AIAct
open EuLaw.AIAct.GPAI
open EuMxAiCompare.MxAiBill2026

/-- Jurisdiction-neutral domain of an AI startup product. -/
inductive StartupDomain where
  | generalSaas
  /-- EU Annex III point 5(b) expressly excludes financial fraud detection; MX Art. 165 fr. I-IV. -/
  | financialFraudAml
  | consumerCreditScoring
  /-- Class IIa+ medical device (MDR 3rd-party assessment) used for clinical triage. -/
  | clinicalTriageMedicalDevice
  | hrHiringScreening
  | biometricIdentification
  | gpaiModel
  deriving DecidableEq, Repr

/-- GPAI-specific facts (only when `domain = .gpaiModel`). -/
structure GpaiFacts where
  trainingFlops : Nat := 10 ^ 23
  openSourceNonMonetized : Bool := false
  /-- Whether the provider is established outside the EU when serving the EU market (Art. 54(1)). -/
  thirdCountryForEu : Bool := false
  /-- MX Art. 166 fr. I: marketed specifically for an Art. 164 high-risk purpose. -/
  marketedForArt164Purpose : Bool := false
  deriving DecidableEq, Repr

/-- Single shared factual description of an AI startup system projected into both laws. -/
structure SharedStartupFacts where
  domain : StartupDomain
  -- Interaction & synthetic media facts (EU Art. 50 vs. MX Arts. 174-176, 183, 184)
  interactsDirectlyWithPersons : Bool := false
  interactionObvious : Bool := false
  generatesSyntheticContent : Bool := false
  publishesRealisticMediaAsLegalEntity : Bool := false
  meetsMxArt184Prongs : Bool := false
  sponsoredRecommendations : Bool := false
  directlyAffectsUserDecisions : Bool := false
  -- Decision-making & risk facts
  profilesNaturalPersons : Bool := false
  autonomousAdverseDecision : Bool := false
  meetsHighRiskMaterialImpact : Bool := false
  identifiableAsPossibleHighRiskPreLaunch : Bool := false
  -- Emergency triage overlap (EU Annex III 5(d) in addition to Annex I)
  isEmergencyClinicalTriage : Bool := false
  -- GPAI config
  gpai : Option GpaiFacts := none
  -- Prohibited-practice facts
  workplaceEmotionRecognition : Bool := false
  emotionMedicalOrSafety : Bool := false
  /-- MX Art. 161 fr. V conditional prong (discriminatory, autonomy harm, or unverified science). -/
  emotionDiscriminatoryOrUnverified : Bool := false
  intimateDeepfakeIntended : Bool := false
  /-- EU Art. 5(1a) foreseeable reproducible output without adequate safeguards (non-deliberate). -/
  intimateDeepfakeForeseeableNoSafeguards : Bool := false
  deriving DecidableEq, Repr

-- ===========================================================================
-- DETERMINISTIC PROJECTIONS FROM ONE SHARED FACT MODEL INTO BOTH LAWS
-- ===========================================================================

/-- Project `SharedStartupFacts` into `ValentinStrach/eu-law-lean`'s `EuLaw.AIAct.System`. -/
def projectToEu (f : SharedStartupFacts) : EuLaw.AIAct.System :=
  let intimateOpt : Option HarmfulGeneration :=
    if f.intimateDeepfakeIntended then
      some { intendedPurpose := true }
    else if f.intimateDeepfakeForeseeableNoSafeguards then
      some { intendedPurpose := false, foreseeableOutcome := true, adequateSafeguards := false }
    else none
  let practices : Practices :=
    { f_emotionWorkplaceEducation := f.workplaceEmotionRecognition
      f_medicalOrSafety := f.emotionMedicalOrSafety
      ba_intimateImagery := intimateOpt }
  let annexI : Option AnnexIProduct :=
    match f.domain with
    | .clinicalTriageMedicalDevice => some { isProduct := true, thirdPartyAssessment := true }
    | _ => none
  -- financialFraudAml maps to `annexIII := none` because Annex III point 5(b) itself
  -- expressly excludes AI systems used to detect financial fraud (not via Art. 6(3)).
  let annexIII : Option AnnexIIIArea :=
    match f.domain with
    | .consumerCreditScoring => some .essentialServices
    | .hrHiringScreening => some .employment
    | .biometricIdentification => some .biometrics
    | .clinicalTriageMedicalDevice =>
        if f.isEmergencyClinicalTriage then some .essentialServices else none
    | _ => none
  let transparency : TransparencyFacts :=
    { interactsWithPersons := f.interactsDirectlyWithPersons
      interactionObvious := f.interactionObvious
      generatesSyntheticContent := f.generatesSyntheticContent }
  { practices := practices
    annexI := annexI
    annexIII := annexIII
    profiling := f.profilesNaturalPersons
    transparency := transparency }

/-- Project GPAI facts into `ValentinStrach/eu-law-lean`'s `EuLaw.AIAct.GPAI.Provider`. -/
def projectToEuGpai (f : SharedStartupFacts) : Option EuLaw.AIAct.GPAI.Provider :=
  match f.gpai with
  | none => none
  | some g =>
      some
        { thirdCountry := g.thirdCountryForEu
          openSource := if g.openSourceNonMonetized then some {} else none }

/-- Project the EXACT SAME `SharedStartupFacts` into Mexico's Senate AI Bill (`MxSystem`). -/
def projectToMx (f : SharedStartupFacts) : MxSystem :=
  let art164 : Option Art164Context :=
    match f.domain with
    | .financialFraudAml => some .VII_creditFinancialInsurance
    | .consumerCreditScoring => some .VII_creditFinancialInsurance
    | .clinicalTriageMedicalDevice => some .I_healthClinical
    | .hrHiringScreening => some .VI_employmentHr
    | .biometricIdentification => some .IX_biometricSensitiveProfiling
    | _ => none
  let art165 : Option Art165Exclusion :=
    match f.domain with
    | .generalSaas => some .VI_assistiveNonSubstantial
    | .financialFraudAml => some .I_antiFraud
    | _ => none
  let proh : Option ProhibitedPractice :=
    if f.workplaceEmotionRecognition then some .V_emotionWorkEduMigrationPolice
    else if f.intimateDeepfakeIntended || f.intimateDeepfakeForeseeableNoSafeguards then
      some .VIIb_nonConsensualIntimate
    else none
  { directHumanInteractionConfusable := f.interactsDirectlyWithPersons && !f.interactionObvious
    legalEntityPublishesSyntheticMediaArt184 :=
      f.publishesRealisticMediaAsLegalEntity && f.meetsMxArt184Prongs
    sponsoredRankingsArt174 := f.sponsoredRecommendations
    directlyAffectsUserDecisionsArt174_176 := f.directlyAffectsUserDecisions
    isGpaiOrFoundationModel := f.gpai.isSome
    gpaiMarketedForArt164Purpose := f.gpai.any (·.marketedForArt164Purpose)
    art164Context := art164
    meetsArt143Criteria := f.meetsHighRiskMaterialImpact
    identifiableAsPossibleHighRiskPreLaunch := f.identifiableAsPossibleHighRiskPreLaunch
    art165Exclusion := art165
    art165AutonomousAdverseDecision := f.autonomousAdverseDecision
    prohibitedPractice := proh
    art161VConditionMet := f.emotionDiscriminatoryOrUnverified
    -- Art. 161 fr. VII requires "deliberadamente" (ex-post Arts. 98-99 duties live outside Art. 161)
    art161VIIDeliberate := f.intimateDeepfakeIntended }

-- ===========================================================================
-- EXPLICIT REFERENCE DATES (USING UPSTREAM `EuLawLean.AIAct.Timeline`)
-- ===========================================================================

/-- Review / publication snapshot date: 12 December 2026 (Digital Omnibus in force). -/
def dateDec2026 : Date := ⟨2026, 12, 12⟩

/-- Steady-state post-Omnibus date: 1 January 2029 (after 2 Dec 2027 Annex III & 2 Aug 2028 Annex I). -/
def dateSteadyState2029 : Date := ⟨2029, 1, 1⟩

-- ===========================================================================
-- BRIDGE-LOCAL EU RULES (NOT MODELED IN UPSTREAM `eu-law-lean`)
-- Explicitly prefixed `bridgeEu*` so nothing is misattributed to ValentinStrach.
-- ===========================================================================

/-- Bridge-local encoding of EU AI Act Art. 43(1)-(2) conformity assessment:
    Annex III points 2-8 (non-biometrics, without Annex I) allow Annex VI internal control
    without a notified body; Annex III point 1 (biometrics without harmonised standards) and
    Annex I require a notified body. -/
def bridgeEuAllowsAnnexVIInternalControl (f : SharedStartupFacts) : Bool :=
  let s := projectToEu f
  match s.annexIII with
  | none => false
  | some .biometrics => false
  | some _ => !s.art6_1

/-- Bridge-local encoding of EU AI Act Art. 99(4) + Art. 99(6) SME fine ceiling (EUR):
    for SMEs/startups, "whichever thereof is lower" of EUR 15,000,000 or 3% of global turnover. -/
def bridgeEuArt99_6_HighRiskSmeCapEur (turnoverEur : Nat) : Nat :=
  min (turnoverEur * 3 / 100) 15000000

/-- Bridge-local encoding of EU AI Act Art. 99(3) + Art. 99(6) SME prohibited-practice ceiling (EUR):
    for SMEs/startups, "whichever thereof is lower" of EUR 35,000,000 or 7% of global turnover. -/
def bridgeEuArt99_6_ProhibitedSmeCapEur (turnoverEur : Nat) : Nat :=
  min (turnoverEur * 7 / 100) 35000000

-- ===========================================================================
-- GENUINE UNIVERSALLY QUANTIFIED & WITNESS-SEPARATION CROSS-LAW THEOREMS
-- ===========================================================================

/-- Theorem 1 (Universal, Timeline-grounded): Under Regulation (EU) 2026/1744 (Digital Omnibus),
    NO private Annex III high-risk startup placed on the market on 12 December 2026 is subject to
    Chapter III obligations on 12 December 2026, and absent a significant design change (or
    public-authority deployment, whose compliance deadline is 2 August 2030), Art. 111(2) still
    grandfathers it on 1 January 2029. -/
theorem eu_omnibus_defers_and_grandfathers_dec2026_annexIII_startups
    (f : SharedStartupFacts)
    (hHR : EuLaw.AIAct.classify (projectToEu f) = .highRisk .annexIII) :
    let pl : Placement := { placedOn := dateDec2026 }
    EuLaw.AIAct.obligationsApply .omnibus (EuLaw.AIAct.classify (projectToEu f)) dateDec2026 pl = false ∧
    EuLaw.AIAct.obligationsApply .omnibus (EuLaw.AIAct.classify (projectToEu f)) dateSteadyState2029 pl = false := by
  rw [hHR]
  decide

/-- Theorem 2 (Universal, Steady-State Design Contrast): For ANY startup placed on the market in
    steady state (1 Jan 2029) whose EU classification is Annex III high-risk, EU Chapter III
    applies immediately upon placement, whereas under Mexico's bill an unnotified startup never
    enters `highRiskNotified` until a definitive Art. 144 resolution is notified. -/
theorem steady_state_2029_eu_ex_ante_vs_mx_art144_notice_gate
    (f : SharedStartupFacts) (ctx : MxProceduralContext)
    (hHR : EuLaw.AIAct.classify (projectToEu f) = .highRisk .annexIII)
    (hUnnotified : ctx.art144DefinitiveNotice = false) :
    let pl : Placement := { placedOn := dateSteadyState2029 }
    EuLaw.AIAct.obligationsApply .omnibus (EuLaw.AIAct.classify (projectToEu f)) dateSteadyState2029 pl = true ∧
    classifyMx ctx (projectToMx f) ≠ .highRiskNotified := by
  refine ⟨?_, mx_unnotified_never_high_risk_notified ctx (projectToMx f) hUnnotified⟩
  rw [hHR]
  decide

/-- Theorem 3 (Universal, Horizontal Duties): Under Mexico's Senate AI Bill, EVERY projected
    startup always carries at least `art98_abstainGraveHarm`, and any confusable direct-interaction
    chatbot always carries `art183_aiInteractionDisclosure`. -/
theorem mx_horizontal_duties_hold_for_every_startup
    (ctx : MxProceduralContext) (f : SharedStartupFacts) :
    MxDuty.art98_abstainGraveHarm ∈ dutiesMx ctx (projectToMx f) ∧
    (f.interactsDirectlyWithPersons = true → f.interactionObvious = false →
      MxDuty.art183_aiInteractionDisclosure ∈ dutiesMx ctx (projectToMx f)) := by
  refine ⟨mx_duties_always_include_art98 ctx (projectToMx f), ?_⟩
  intro hInt hNotObv
  have hBase : MxDuty.art183_aiInteractionDisclosure ∈ horizontalDutiesMx (projectToMx f) := by
    simp [horizontalDutiesMx, projectToMx, hInt, hNotObv]
  unfold dutiesMx
  cases classifyMx ctx (projectToMx f) <;> simp [hBase]

/-- Theorem 4 (Universal, Bridge EU Art. 43(1)-(2) boundary): Under the bridge-local Art. 43 model,
    Annex III point 1 (biometrics without harmonised standards) and Annex I medical devices are
    never permitted Annex VI internal control alone. (The Mexican Art. 150 p.4 rule that internal
    evaluation and declaration alone do not replace mandatory certification is documented verbatim
    from pp. 159-160 and paired with `mx_art150_cert_requires_lineamientos`.) -/
theorem eu_annexVI_excludes_biometrics_and_annexI
    (f : SharedStartupFacts)
    (h : f.domain = .biometricIdentification ∨ f.domain = .clinicalTriageMedicalDevice) :
    bridgeEuAllowsAnnexVIInternalControl f = false := by
  unfold bridgeEuAllowsAnnexVIInternalControl projectToEu
  rcases h with hBio | hMed
  · simp [hBio]
  · simp [hMed, EuLaw.AIAct.System.art6_1, EuLaw.AIAct.AnnexIProduct.highRisk]
    cases f.isEmergencyClinicalTriage <;> simp

/-- Theorem 5 (Universal, GPAI Structural Contrast): For ANY non-systemic GPAI provider in the EU
    (domestic or third-country, proprietary or open-source), upstream `EuLaw.AIAct.GPAI.obligations`
    ALWAYS mandates both `copyrightPolicy` and `trainingSummary`; in Mexico, any pure GPAI startup
    (not marketed for an Art. 164 purpose and not Art. 161 prohibited) stays in `gpaiDiligenceTier`. -/
theorem gpai_eu_mandatory_copyright_summary_vs_mx_diligence_tier
    (p : EuLaw.AIAct.GPAI.Provider) (sr : Bool)
    (ctx : MxProceduralContext) (f : SharedStartupFacts) (g : GpaiFacts)
    (hGpai : f.gpai = some g)
    (hNot164 : g.marketedForArt164Purpose = false)
    (hNotProh : (projectToMx f).triggersArt161 = false) :
    (Obligation.copyrightPolicy ∈ EuLaw.AIAct.GPAI.obligations p sr ∧
     Obligation.trainingSummary ∈ EuLaw.AIAct.GPAI.obligations p sr) ∧
    classifyMx ctx (projectToMx f) = .gpaiDiligenceTier := by
  refine ⟨EuLaw.AIAct.GPAI.copyright_always p sr, ?_⟩
  apply mx_pure_gpai_without_art164_purpose_not_high_risk ctx (projectToMx f) hNotProh
  · simp [projectToMx, hGpai]
  · simp [projectToMx, hGpai, hNot164]

/-- Theorem 6 (Witness Separation, Workplace Emotion Recognition): While Mexico Art. 161 fr. V is
    wider in contexts than EU Art. 5(1)(f) (also naming migration, policing, and recruitment), it
    is narrower in its condition (requiring discrimination, autonomy harm, or lack of verifiable
    scientific basis). There exists a shared startup fact instance that EU Art. 5(1)(f) prohibits
    per se while Mexico Art. 161 fr. V does not prohibit. -/
theorem eu_prohibits_workplace_emotion_where_mx_conditional_prong_fails :
    ∃ f : SharedStartupFacts,
      EuLaw.AIAct.classify (projectToEu f) = .prohibited .f ∧
      ∀ ctx : MxProceduralContext, classifyMx ctx (projectToMx f) ≠ .prohibitedArt161 := by
  refine ⟨{ domain := .generalSaas
            workplaceEmotionRecognition := true
            emotionMedicalOrSafety := false
            emotionDiscriminatoryOrUnverified := false }, rfl, ?_⟩
  intro ctx
  unfold classifyMx projectToMx MxSystem.triggersArt161 MxSystem.pureGpaiShielded MxSystem.eligibleForHighRisk
  simp

/-- Theorem 7 (Witness Separation, Intimate Deepfake Mens Rea — Art. 161 scope only):
    EU Art. 5(1)(ba) + Art. 5(1a)(a)(ii) (Reg. 2026/1744) prohibits placing a system on the market
    when generating non-consensual intimate imagery is a reasonably foreseeable and reproducible
    outcome without adequate safeguards. Mexico Art. 161 fr. VII requires "deliberadamente".
    Scope note: the Mexican model here covers Art. 161 only; ex-post conduct and provider liability
    for actual knowledge or a grave, repeated, documented pattern of abuse within its control are
    governed separately by Arts. 98 and 99 (pp. 128-130). -/
theorem eu_prohibits_foreseeable_intimate_deepfake_where_mx_requires_intent :
    ∃ f : SharedStartupFacts,
      EuLaw.AIAct.classify (projectToEu f) = .prohibited .ba ∧
      ∀ ctx : MxProceduralContext, classifyMx ctx (projectToMx f) ≠ .prohibitedArt161 := by
  refine ⟨{ domain := .generalSaas
            intimateDeepfakeIntended := false
            intimateDeepfakeForeseeableNoSafeguards := true }, rfl, ?_⟩
  intro ctx
  unfold classifyMx projectToMx MxSystem.triggersArt161 MxSystem.pureGpaiShielded MxSystem.eligibleForHighRisk
  simp

/-- Theorem 8 (Universal, Seed-Startup Fine-Cap Structure — each jurisdiction in its own currency):
    For ANY seed startup with annual turnover between EUR 1 and EUR 500,000:
    - In the EU, the Art. 99(4)+(6) SME cap is at most EUR 15,000 (and Art. 99(3)+(6) prohibited
      SME cap is at most EUR 35,000), whereas upstream `EuLaw.AIAct.GPAI.fineCap` under Art. 101(1)
      (no SME cap) is EUR 15,000,000: at least 1,000x the EU's own SME high-risk ceiling.
    - In Mexico, Art. 235 sets no fixed percentage SME cap: statutory maxima are MXN 18,769,600
      (160,000 UMA, Art. 227 band) and MXN 37,539,200 (320,000 UMA, Art. 228 band) at 2026 UMA
      ($117.31 MXN), individualized using mandatory criteria (Art. 236 second list frs. I-III:
      economic capacity, size/maturity, MiPyME or startup status) and barred from producing or
      fostering enterprise closure (Art. 236 para. 4, p. 243). -/
theorem inverted_seed_startup_fine_cap_asymmetry
    (turnoverEur : Nat) (hPos : 0 < turnoverEur) (hSeed : turnoverEur ≤ 500000) :
    bridgeEuArt99_6_HighRiskSmeCapEur turnoverEur ≤ 15000 ∧
    bridgeEuArt99_6_ProhibitedSmeCapEur turnoverEur ≤ 35000 ∧
    EuLaw.AIAct.GPAI.fineCap turnoverEur = 15000000 ∧
    1000 * bridgeEuArt99_6_HighRiskSmeCapEur turnoverEur ≤ EuLaw.AIAct.GPAI.fineCap turnoverEur ∧
    regularMaxFineCentavos = 1876960000 ∧
    graveMaxFineCentavos = 3753920000 := by
  have h1 : turnoverEur * 3 / 100 ≤ 15000 := by omega
  have h2 : turnoverEur * 7 / 100 ≤ 35000 := by omega
  unfold bridgeEuArt99_6_HighRiskSmeCapEur bridgeEuArt99_6_ProhibitedSmeCapEur
  unfold EuLaw.AIAct.GPAI.fineCap EuLaw.AIAct.GPAI.fixedFineCap
  unfold regularMaxFineCentavos graveMaxFineCentavos
  unfold Iniciativas.LeyGeneralIA_2026_12_10.art227MaxUma Iniciativas.LeyGeneralIA_2026_12_10.art228MaxUma
  unfold Iniciativas.LeyGeneralIA_2026_12_10.uma2026Centavos
  omega

end EuMxAiCompare.StartupBridge
