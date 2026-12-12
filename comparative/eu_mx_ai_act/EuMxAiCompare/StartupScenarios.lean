import EuMxAiCompare.StartupBridge

/-!
# EuMxAiCompare.StartupScenarios

Worked `#guard` startup scenarios (following `ValentinStrach/eu-law-lean`'s `Tests.lean`
discipline: concrete fixtures are checked via `#guard`, NEVER inflated as "theorems").

All scenarios are defined once as `SharedStartupFacts` and evaluated simultaneously across:
1. EU AI Act (`EuLaw.AIAct.classify`, `Timeline.obligationsApply .omnibus`, `GPAI.obligations`)
   at BOTH `dateDec2026` (today) and `dateSteadyState2029` (post-Omnibus), including
   Art. 111(4) legacy synthetic-marking deadline (2 Dec 2026) and Art. 111(2) public-authority
   deadline (2 Aug 2030).
2. Mexico Senate AI Bill (`classifyMx`, `dutiesMx`) across launch (under both strict Art. 138
   pre-launch EIA and deferred Art. 144 readings) and post-Art. 144 notice (with lineamientos).
-/

namespace EuMxAiCompare.StartupScenarios

open EuLaw.Time
open EuLaw.AIAct
open EuLaw.AIAct.GPAI
open EuMxAiCompare.MxAiBill2026
open EuMxAiCompare.StartupBridge

def ctxLaunchStrictEia : MxProceduralContext :=
  { art144DefinitiveNotice := false, art150LineamientosIssued := false, strictPreLaunchEia := true }

def ctxLaunchDeferredEia : MxProceduralContext :=
  { art144DefinitiveNotice := false, art150LineamientosIssued := false, strictPreLaunchEia := false }

def ctxPostNoticeSteadyState : MxProceduralContext :=
  { art144DefinitiveNotice := true, art150LineamientosIssued := true, strictPreLaunchEia := true }

-- 1. Generative B2B / Customer-Support Chatbot (non-obvious AI interaction, generates text)
def s1_generativeSupportChatbot : SharedStartupFacts :=
  { domain := .generalSaas
    interactsDirectlyWithPersons := true
    interactionObvious := false
    generatesSyntheticContent := true }

-- 2. Fintech Anti-Fraud / AML (auxiliary monitoring, does NOT auto-block adversely)
def s2_fintechAntiFraudAuxiliary : SharedStartupFacts :=
  { domain := .financialFraudAml
    profilesNaturalPersons := true
    autonomousAdverseDecision := false
    meetsHighRiskMaterialImpact := false }

-- 3. Fintech Anti-Fraud that AUTO-BLOCKS accounts autonomously (loses MX Art. 165 safe harbor)
def s3_fintechAntiFraudAutoBlock : SharedStartupFacts :=
  { domain := .financialFraudAml
    profilesNaturalPersons := true
    autonomousAdverseDecision := true
    directlyAffectsUserDecisions := true
    meetsHighRiskMaterialImpact := true
    identifiableAsPossibleHighRiskPreLaunch := true }

-- 4. Fintech Consumer Credit Scoring (profiles natural persons, affects user credit decisions)
def s4_fintechCreditScoring : SharedStartupFacts :=
  { domain := .consumerCreditScoring
    profilesNaturalPersons := true
    directlyAffectsUserDecisions := true
    meetsHighRiskMaterialImpact := true
    identifiableAsPossibleHighRiskPreLaunch := true }

-- 5. Healthtech Emergency Clinical Triage (Class IIa+ MDR medical device + Annex III 5(d))
def s5_healthtechEmergencyTriage : SharedStartupFacts :=
  { domain := .clinicalTriageMedicalDevice
    isEmergencyClinicalTriage := true
    directlyAffectsUserDecisions := true
    meetsHighRiskMaterialImpact := true
    identifiableAsPossibleHighRiskPreLaunch := true }

-- 6. HR Automated CV Screening / Hiring
def s6_hrAutomatedHiring : SharedStartupFacts :=
  { domain := .hrHiringScreening
    profilesNaturalPersons := true
    directlyAffectsUserDecisions := true
    meetsHighRiskMaterialImpact := true
    identifiableAsPossibleHighRiskPreLaunch := true }

-- 7a. Commercial GPAI Lab (domestic EU startup vs. domestic MX startup, < 10^25 FLOPs)
def s7a_commercialGpaiDomestic : SharedStartupFacts :=
  { domain := .gpaiModel
    gpai := some { thirdCountryForEu := false, openSourceNonMonetized := false } }

-- 7b. Commercial GPAI Lab (Mexican startup exporting to EU: Art. 54(1) authorised rep triggers)
def s7b_commercialGpaiMxExportToEu : SharedStartupFacts :=
  { domain := .gpaiModel
    gpai := some { thirdCountryForEu := true, openSourceNonMonetized := false } }

-- 8. Non-Monetized Open-Weights GPAI Lab (< 10^25 FLOPs)
def s8_openSourceGpaiLab : SharedStartupFacts :=
  { domain := .gpaiModel
    gpai := some { thirdCountryForEu := true, openSourceNonMonetized := true } }

-- 9. Workplace Emotion Recognition (unverified science -> prohibited in BOTH)
def s9_workplaceEmotionUnverified : SharedStartupFacts :=
  { domain := .generalSaas
    workplaceEmotionRecognition := true
    emotionMedicalOrSafety := false
    emotionDiscriminatoryOrUnverified := true }

-- 10. Purpose-built Non-Consensual Intimate Deepfake App (prohibited in BOTH)
def s10_intimateDeepfakeIntended : SharedStartupFacts :=
  { domain := .generalSaas
    intimateDeepfakeIntended := true }

-- ===========================================================================
-- EXECUTABLE `#guard` VERIFICATION OF ALL WORKED SCENARIOS
-- ===========================================================================

-- S1: Generative chatbot triggers EU Art. 50 (.transparency, active in Dec 2026, with Art. 111(4)
--     grace period for legacy marking ended 2 Dec 2026) AND MX Art. 183.
#guard EuLaw.AIAct.classify (projectToEu s1_generativeSupportChatbot) == .transparency
#guard EuLaw.AIAct.obligationsApply .omnibus .transparency dateDec2026 { placedOn := dateDec2026 } == true
#guard EuLaw.AIAct.art50Applies .omnibus .markSyntheticOutput ⟨2026, 12, 2⟩ { placedOn := ⟨2026, 7, 1⟩ } == true
#guard EuLaw.AIAct.art50Applies .omnibus .markSyntheticOutput ⟨2026, 12, 1⟩ { placedOn := ⟨2026, 7, 1⟩ } == false
#guard classifyMx ctxLaunchStrictEia (projectToMx s1_generativeSupportChatbot) == .generalNonHighRisk
#guard MxDuty.art183_aiInteractionDisclosure ∈ dutiesMx ctxLaunchStrictEia (projectToMx s1_generativeSupportChatbot)

-- S2: Auxiliary anti-fraud is minimal in EU (Annex III 5(b) carve-out, even with profiling=true)
--     and stays generalNonHighRisk in MX (Art. 165 I safe harbor).
#guard EuLaw.AIAct.classify (projectToEu s2_fintechAntiFraudAuxiliary) == .minimal
#guard classifyMx ctxPostNoticeSteadyState (projectToMx s2_fintechAntiFraudAuxiliary) == .generalNonHighRisk

-- S3: Auto-blocking anti-fraud loses MX Art. 165 p.2 safe harbor and becomes highRiskNotified post-Art.144.
#guard classifyMx ctxPostNoticeSteadyState (projectToMx s3_fintechAntiFraudAutoBlock) == .highRiskNotified

-- S4: Credit scoring is Annex III high-risk in EU (deferred in Dec 2026 under Omnibus, active in 2029,
--     and Art. 111(2) public-authority deadline 2 Aug 2030); in MX it triggers pre-launch internal EIA
--     under strict Art. 138 and 4-pathway Art. 150 certification only post-Art. 144 + lineamientos.
#guard EuLaw.AIAct.classify (projectToEu s4_fintechCreditScoring) == .highRisk .annexIII
#guard EuLaw.AIAct.obligationsApply .omnibus (.highRisk .annexIII) dateDec2026 { placedOn := dateDec2026 } == false
#guard EuLaw.AIAct.obligationsApply .omnibus (.highRisk .annexIII) dateSteadyState2029 { placedOn := dateSteadyState2029 } == true
#guard EuLaw.AIAct.obligationsApply .omnibus (.highRisk .annexIII) ⟨2030, 8, 2⟩ { placedOn := dateDec2026, publicAuthority := true } == true
#guard bridgeEuAllowsAnnexVIInternalControl s4_fintechCreditScoring == true
#guard MxDuty.art138_internalImpactAssessment ∈ dutiesMx ctxLaunchStrictEia (projectToMx s4_fintechCreditScoring)
#guard MxDuty.art138_internalImpactAssessment ∉ dutiesMx ctxLaunchDeferredEia (projectToMx s4_fintechCreditScoring)
#guard MxDuty.art150_mandatoryCertificationFourPathways ∈ dutiesMx ctxPostNoticeSteadyState (projectToMx s4_fintechCreditScoring)

-- S5: Emergency clinical triage medical device has `.both` EU bases (pulled to 2 Dec 2027 Omnibus date).
#guard EuLaw.AIAct.classify (projectToEu s5_healthtechEmergencyTriage) == .highRisk .both
#guard EuLaw.AIAct.highRiskDate .omnibus .both == ⟨2027, 12, 2⟩
#guard bridgeEuAllowsAnnexVIInternalControl s5_healthtechEmergencyTriage == false

-- S6: HR hiring
#guard EuLaw.AIAct.classify (projectToEu s6_hrAutomatedHiring) == .highRisk .annexIII
#guard bridgeEuAllowsAnnexVIInternalControl s6_hrAutomatedHiring == true
#guard classifyMx ctxPostNoticeSteadyState (projectToMx s6_hrAutomatedHiring) == .highRiskNotified

-- S7a vs S7b: Domestic EU GPAI lab = 4 obligations; Mexican GPAI lab exporting to EU = 5 (+ authorised rep)
#guard (projectToEuGpai s7a_commercialGpaiDomestic).map (fun p => EuLaw.AIAct.GPAI.obligations p false) ==
  some [.technicalDocumentation, .downstreamInformation, .copyrightPolicy, .trainingSummary]
#guard (projectToEuGpai s7b_commercialGpaiMxExportToEu).map (fun p => EuLaw.AIAct.GPAI.obligations p false) ==
  some [.technicalDocumentation, .downstreamInformation, .copyrightPolicy, .trainingSummary, .authorisedRepresentative]
#guard classifyMx ctxPostNoticeSteadyState (projectToMx s7a_commercialGpaiDomestic) == .gpaiDiligenceTier

-- S8: Non-monetized open-source GPAI lab keeps copyrightPolicy + trainingSummary in EU
#guard (projectToEuGpai s8_openSourceGpaiLab).map (fun p => EuLaw.AIAct.GPAI.obligations p false) ==
  some [.copyrightPolicy, .trainingSummary]
#guard classifyMx ctxPostNoticeSteadyState (projectToMx s8_openSourceGpaiLab) == .gpaiDiligenceTier

-- S9 & S10: Prohibited in both jurisdictions (and active in EU on 12 Dec 2026)
#guard EuLaw.AIAct.classify (projectToEu s9_workplaceEmotionUnverified) == .prohibited .f
#guard EuLaw.AIAct.obligationsApply .omnibus (.prohibited .f) dateDec2026 { placedOn := dateDec2026 } == true
#guard classifyMx ctxLaunchStrictEia (projectToMx s9_workplaceEmotionUnverified) == .prohibitedArt161
#guard EuLaw.AIAct.classify (projectToEu s10_intimateDeepfakeIntended) == .prohibited .ba
#guard EuLaw.AIAct.obligationsApply .omnibus (.prohibited .ba) dateDec2026 { placedOn := dateDec2026 } == true
#guard classifyMx ctxLaunchStrictEia (projectToMx s10_intimateDeepfakeIntended) == .prohibitedArt161

end EuMxAiCompare.StartupScenarios
