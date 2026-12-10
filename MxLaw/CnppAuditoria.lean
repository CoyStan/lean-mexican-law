/-
  Complete 490-Article Audit of the Código Nacional de Procedimientos Penales (CNPP)
  ==================================================================================

  Pinned provenance:
    - Base snapshot commit : a0ff5837f796c6f241fb40e164b31f0f5b206db9
    - Statute              : Código Nacional de Procedimientos Penales (cnpp)
    - SCJN consolidated ed.: idOrdenamiento = 99314, reformaId = 14, published 2025-11-28
    - Scope                : 490 articles (404,651 chars), 158 extracted deadlines & thresholds,
                             12 second-reading-verified findings (reviews/cnpp_audit.json)

  Disclaimer: This module formalizes exact mathematical, boolean, and structural
  consequences of the verbatim CNPP text as pinned. It does not constitute legal advice,
  a binding procedural ruling, or a determination of vigencia.
-/

namespace MxLaw.CnppAuditoria

-- ---------------------------------------------------------------------------
-- 1. Audit Inventory (reviews/cnpp_audit.json)
-- ---------------------------------------------------------------------------

def cnppArticleCount : Nat := 490
def cnppDeadlinesExtracted : Nat := 158
def cnppVerifiedFindings : Nat := 12
def cnppLogicalFindings : Nat := 6
def cnppBrokenCitationFindings : Nat := 3
def cnppResidualAbolishedFindings : Nat := 3

theorem cnpp_audit_counts :
    cnppArticleCount = 490 ∧
    cnppDeadlinesExtracted = 158 ∧
    cnppLogicalFindings + cnppBrokenCitationFindings + cnppResidualAbolishedFindings =
      cnppVerifiedFindings ∧
    cnppVerifiedFindings = 12 := by
  decide

-- ---------------------------------------------------------------------------
-- 2. Art. 476 ¶1 vs. ¶2: Disjoint Appellate Hearing Windows (No Valid Day Exists)
-- ---------------------------------------------------------------------------
-- Art. 476 ¶1: hearing must take place between 5 and 15 days AFTER adhesion ends:
--   adhesionEnd + 5 ≤ hearingDay ≤ adhesionEnd + 15
-- Art. 476 ¶2: hearing must take place within 5 days AFTER appeal admission:
--   admissionDay ≤ hearingDay ≤ admissionDay + 5
-- Whenever adhesion ends strictly after admission (Art. 473 grants 3 days for adhesion),
-- the two statutory windows are strictly disjoint: no calendar day satisfies both.

def satisfiesArt476Para1 (adhesionEnd hearingDay : Nat) : Prop :=
  adhesionEnd + 5 ≤ hearingDay ∧ hearingDay ≤ adhesionEnd + 15

def satisfiesArt476Para2 (admissionDay hearingDay : Nat) : Prop :=
  admissionDay ≤ hearingDay ∧ hearingDay ≤ admissionDay + 5

theorem art476_hearing_windows_disjoint :
    ∀ (admissionDay adhesionEnd hearingDay : Nat),
      admissionDay < adhesionEnd →
      ¬ (satisfiesArt476Para1 adhesionEnd hearingDay ∧
         satisfiesArt476Para2 admissionDay hearingDay) := by
  intro admissionDay adhesionEnd hearingDay hlt hboth
  rcases hboth with ⟨⟨hlo1, _⟩, ⟨_, hhi2⟩⟩
  omega

-- ---------------------------------------------------------------------------
-- 3. Art. 82 fr. I b) & ¶final vs. Art. 87 ¶1: Electronic Notification Offset Clash
-- ---------------------------------------------------------------------------
-- Art. 82: personal notifications (including technological means, fr. I b) take effect
--   the FOLLOWING day (+1).
-- Art. 87: electronic notifications take effect the SAME day (+0).
-- For any notification day d and any appeal window w (e.g. 3 days under Art. 471),
-- the resulting statutory deadlines differ by exactly 1 day.

def art82EffectOffset : Nat := 1
def art87EffectOffset : Nat := 0

def deadlineFromOffset (notifDay offset windowDays : Nat) : Nat :=
  notifDay + offset + windowDays

theorem electronic_notification_art82_vs_art87_clash :
    art82EffectOffset ≠ art87EffectOffset ∧
    ∀ (notifDay windowDays : Nat),
      deadlineFromOffset notifDay art82EffectOffset windowDays =
        deadlineFromOffset notifDay art87EffectOffset windowDays + 1 := by
  refine ⟨by decide, ?_⟩
  intro notifDay windowDays
  simp [deadlineFromOffset, art82EffectOffset, art87EffectOffset]
  omega

-- ---------------------------------------------------------------------------
-- 4. Art. 417 ¶2: Exact Predicate Inversion ("imputable" vs. "inimputable")
-- ---------------------------------------------------------------------------

inductive LegalCapacity where
  | inimputable
  | imputable
  deriving DecidableEq, Repr

def art417ChapterSubject : LegalCapacity := .inimputable
def art417Para2LiteralWord : LegalCapacity := .imputable

theorem art417_imputable_polarity_inversion :
    art417ChapterSubject ≠ art417Para2LiteralWord := by
  decide

-- ---------------------------------------------------------------------------
-- 5. Arts. 239 & 240: Inverted Boolean Polarity on Traffic Vehicle Seizure
-- ---------------------------------------------------------------------------
-- Art. 239 defines four conditions P1..P4 that must ALL hold before RELEASING a vehicle:
--   P1: no theft report, P2: not linked to another crime,
--   P3: opportunity for expert exams, P4: no founded opposition.
-- Art. 240 triggers SEIZURE ("aseguramiento") literally "En caso de que se presente
-- alguno de los supuestos anteriores" (P1 ∨ P2 ∨ P3 ∨ P4).
-- Therefore, any vehicle qualifying for release simultaneously triggers seizure!

structure VehicleCheck where
  noTheftReport : Bool
  noOtherCrimeLink : Bool
  expertExamOpportunity : Bool
  noFoundedOpposition : Bool
  deriving DecidableEq, Repr

def art239QualifiesForRelease (v : VehicleCheck) : Bool :=
  v.noTheftReport && v.noOtherCrimeLink && v.expertExamOpportunity && v.noFoundedOpposition

def art240LiteralTriggersSeizure (v : VehicleCheck) : Bool :=
  v.noTheftReport || v.noOtherCrimeLink || v.expertExamOpportunity || v.noFoundedOpposition

theorem art239_art240_seizure_polarity_inversion :
    ∀ (v : VehicleCheck),
      art239QualifiesForRelease v = true →
      art240LiteralTriggersSeizure v = true := by
  intro v h
  cases v with
  | mk a b c d =>
    cases a <;> cases b <;> cases c <;> cases d <;> simp_all [art239QualifiesForRelease, art240LiteralTriggersSeizure]

-- ---------------------------------------------------------------------------
-- 6. Art. 337 (Discovery Cost) & Arts. 410 vs. 422 (Corporate Culpability)
-- ---------------------------------------------------------------------------

inductive DiscoveryCostBearer where
  | defenseAtOwnCost
  | ministerioPublicoPays
  deriving DecidableEq, Repr

def art337Para1DefenseCost : DiscoveryCostBearer := .defenseAtOwnCost
def art337Para3DefenseCost : DiscoveryCostBearer := .ministerioPublicoPays

inductive CorporateIndividualizationRule where
  | onlyGravityOfAct
  | gravityAndCulpability
  deriving DecidableEq, Repr

def art410Para2Rule : CorporateIndividualizationRule := .onlyGravityOfAct
def art422Para2Rule : CorporateIndividualizationRule := .gravityAndCulpability

theorem art337_cost_bearer_and_art410_422_contradictions :
    art337Para1DefenseCost ≠ art337Para3DefenseCost ∧
    art410Para2Rule ≠ art422Para2Rule := by
  decide

-- ---------------------------------------------------------------------------
-- 7. Paragraph Off-By-One Shifts (Arts. 187/192 → 167, Art. 471 ¶5) & Core Timelines
-- ---------------------------------------------------------------------------

def art187And192CitedParaOf167 : Nat := 7
def art167ActualTaxFracsPara : Nat := 6
def art167Para7FracCount : Nat := 0
def art167Para6FracCount : Nat := 3

def art471Para5CitedPara : Nat := 2
def art471ActualAddressPara : Nat := 3

-- Core criminal-procedure constitutional/CNPP timeline bounds (hours / months)
def mpDetentionMaxHours : Nat := 48
def mpDetentionOrgCrimeMaxHours : Nat := 96
def vinculacionBaseHours : Nat := 72
def vinculacionDuplicatedHours : Nat := 144
def invCompShortMaxMonths : Nat := 2
def invCompLongMaxMonths : Nat := 6
def prisionPreventivaMaxMonths : Nat := 24

theorem art187_192_art471_shifts_and_core_timelines :
    art187And192CitedParaOf167 ≠ art167ActualTaxFracsPara ∧
    art167Para7FracCount = 0 ∧
    art167Para6FracCount = 3 ∧
    art471Para5CitedPara ≠ art471ActualAddressPara ∧
    mpDetentionMaxHours * 2 = mpDetentionOrgCrimeMaxHours ∧
    vinculacionBaseHours * 2 = vinculacionDuplicatedHours ∧
    invCompShortMaxMonths < invCompLongMaxMonths ∧
    invCompLongMaxMonths < prisionPreventivaMaxMonths := by
  decide

end MxLaw.CnppAuditoria
