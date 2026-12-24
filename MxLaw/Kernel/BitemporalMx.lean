import MxLaw.Kernel.Bitemporal
import MxLaw.Gen.L_jalisco_codigo_penal
import MxLaw.ApologiaDelito33
import MxLaw.ImssBienestar2026
import MxLaw.Jornada2027
import MxLaw.Sgmm2026

/-!
# MxLaw.Kernel.BitemporalMx: the bitemporal kernel on four Mexican instruments

## Sources
- Jalisco penal code Art. 142, edition 2026-10-30, its reform note (P.O. 2026-03-07) and the official
  note on SCJN, acción de inconstitucionalidad 48/2026. Text and SHA-256 are in
  `reviews/apologia_delito_33_audit.json` and `reviews/kernel_2027_evidence.json`, and
  `tools/check_evidence_parity.py` compares the clauses below with that text.
- DOF 2026-12-23 (nota 5808800) and DOF 2026-12-22 (nota 5808618): `MxLaw.Sgmm2026` and
  `MxLaw.ImssBienestar2026`, whose hand-written phase functions are proved equal to the kernel.
- STPS rules on the electronic time record (LFT transitorio Quinto, DOF 2026-05-01): a search of the
  DOF daily indexes from 2026-05-01 to 2026-12-08 found none (`MxLaw.Jornada2027`).

## The two dates of AI 48/2026
The ruling is of 2026-09-28. Its effects go back to 2026-03-08, the day on which the reform of
Art. 142 entered into force, as CPEUM Art. 105 allows in criminal matters. The clause on "vicio"
therefore stops being active on 2026-09-28 only for someone who asks each day about that same day.
For a conduct of May 2026 the answer depends on when the question is asked. The theorems below state
both facts. Taking 2026-09-28 as the start of the effects would give the wrong text for every conduct
between 2026-03-08 and 2026-09-27.

## Limits
- The day on which the ruling was known is taken as the day it was issued. The record does not give
  the day of notification or publication.
- The text of Art. 142 before the reform of March 2026 is not in the repository. The kernel answers
  `undetermined` for those dates.
- What a judge must do with convictions, proceedings or the more favourable law is outside the model.
This is not legal advice and not a statement of *vigencia*.
-/

namespace MxLaw.Kernel.BitemporalMx

set_option maxRecDepth 100000

open MxLaw.Kernel.Bitemporal

/-! ## 1. Jalisco Art. 142 and AI 48/2026 (dates as `yyyymmdd`) -/

def decreePublished : Nat := 20260307
def decreeInForce : Nat := 20260308
def rulingIssued : Nat := 20260928

def decreeSource : String := "Decreto 30134/LXIV/26"
def rulingSource : String := "SCJN AI 48/2026"

/-- The clause struck, with the capitals that the official edition uses to mark it. -/
def vicioClause : String := " O DE ALGÚN TIPO DE VICIO"

/-- Art. 142 as printed in the edition of 2026-10-30, cut in three clauses. Joined, they are the full
    text of the article. -/
def art142Printed : List Clause :=
  [ ⟨"conducta", "Se impondrán de seis meses a un año de prisión y multa de treinta a sesenta veces el valor diario de la Unidad de Medida y Actualización al que induzca públicamente o en espectáculo público a cometer algún delito o haga apología de éste"⟩
  , ⟨"vicio", vicioClause⟩
  , ⟨"condicion", ", si el delito no se ejecutare; si se ejecuta se aplicará al provocador la sanción que le corresponda por su participación en el delito cometido."⟩ ]

def ai48 : Act :=
  { source := rulingSource, kind := .retrospectiveAnnulment
    effectiveOn := decreeInForce, knownOn := rulingIssued, edits := [.strike "vicio"] }

def art142 : UnitHistory :=
  { baseSource := decreeSource, baseKnownOn := decreePublished, baseEffectiveOn := decreeInForce
    base := art142Printed, acts := [ai48] }

/-- The ruling as it would be with effects only from its date. Used for comparison; it is not what the
    court decided. -/
def ai48IfProspective : Act :=
  { ai48 with kind := .prospectiveAnnulment, effectiveOn := rulingIssued }

def art142IfProspective : UnitHistory := { art142 with acts := [ai48IfProspective] }

/-- Pieces of the text for a question, or `none` if the record gives no text. -/
def textPieces (h : UnitHistory) (q : Query) : Option (List String) :=
  match h.textAt q with
  | .ok s => some s.pieces
  | .error _ => none

def clauseActive (h : UnitHistory) (id : String) (q : Query) : Option Bool :=
  match h.textAt q with
  | .ok s => some (s.has id)
  | .error _ => none

def printedPieces : List String := art142Printed.map (·.text)
def operativeAfterRuling : List String := printedPieces.filter (· != vicioClause)

private theorem textAt_before (d k : Nat) (hd : decreeInForce ≤ d) (hk : decreePublished ≤ k)
    (hk' : k < rulingIssued) : art142.textAt ⟨d, k⟩ = .ok (baseState decreeSource art142Printed) := by
  have h1 : ¬ k < 20260307 := by simpa [decreePublished] using hk
  have h2 : ¬ d < 20260308 := by simpa [decreeInForce] using hd
  have h3 : ¬ 20260928 ≤ k := by simp only [rulingIssued] at hk'; omega
  simp [UnitHistory.textAt, UnitHistory.gap, art142, applyAmendments, actsFor, Act.applies, ai48,
    decreePublished, decreeInForce, rulingIssued, h1, h2, h3, sortActs]

private theorem textAt_after (d k : Nat) (hd : decreeInForce ≤ d) (hk : rulingIssued ≤ k) :
    art142.textAt ⟨d, k⟩ =
      art142.textAt ⟨decreeInForce, rulingIssued⟩ := by
  have h1 : ¬ k < 20260307 := by simp only [rulingIssued] at hk; omega
  have h2 : ¬ d < 20260308 := by simpa [decreeInForce] using hd
  have h3 : 20260928 ≤ k := hk
  have h4 : 20260308 ≤ d := hd
  simp [UnitHistory.textAt, UnitHistory.gap, art142, applyAmendments, actsFor, Act.applies, ai48,
    decreePublished, decreeInForce, rulingIssued, h1, h2, h3, h4, sortActs]

/-- **The model is tied to the corpus.** Edition of the code, live article, and ruling labelled in
    agreement with its dates. -/
theorem art142_anchored :
    MxLaw.Gen.L_jalisco_codigo_penal.law.edition = "2026-10-30" ∧
    (MxLaw.Gen.L_jalisco_codigo_penal.law.articles.any fun u => u.key == "142" && !u.repealed) =
      true ∧
    ai48.wellFormed = true ∧ ai48IfProspective.wellFormed = true ∧
    ai48.effectiveOn < ai48.knownOn := by
  refine ⟨by decide +kernel, by decide +kernel, by decide, by decide, by decide⟩

/-- **Asked before the ruling.** For every date from 2026-03-08 on, the clause on "vicio" is part of
    the text and the article is in force in full. -/
theorem jalisco142_as_known_before_ruling (d k : Nat) (hd : decreeInForce ≤ d)
    (hk : decreePublished ≤ k) (hk' : k < rulingIssued) :
    art142.status ⟨d, k⟩ = .inForce ∧ textPieces art142 ⟨d, k⟩ = some printedPieces ∧
      clauseActive art142 "vicio" ⟨d, k⟩ = some true := by
  simp only [UnitHistory.status, textPieces, clauseActive, textAt_before d k hd hk hk']
  decide

/-- **Asked from the ruling on.** For every date from 2026-03-08 on, only the clause on "vicio" is
    annulled. The rest of the article is in force, with the words it had. -/
theorem jalisco142_as_known_after_ruling (d k : Nat) (hd : decreeInForce ≤ d)
    (hk : rulingIssued ≤ k) :
    art142.status ⟨d, k⟩ =
      .partiallyAnnulled [⟨"vicio", rulingSource, .retrospectiveAnnulment⟩] ∧
    textPieces art142 ⟨d, k⟩ = some operativeAfterRuling ∧
    clauseActive art142 "vicio" ⟨d, k⟩ = some false ∧
    clauseActive art142 "conducta" ⟨d, k⟩ = some true ∧
    clauseActive art142 "condicion" ⟨d, k⟩ = some true := by
  simp only [UnitHistory.status, textPieces, clauseActive, textAt_after d k hd hk]
  decide

/-- **Asked each day about that same day**, the clause is active exactly before 2026-09-28. -/
theorem jalisco142_same_day_switch (d : Nat) (hd : decreeInForce ≤ d) :
    clauseActive art142 "vicio" ⟨d, d⟩ = some (decide (d < rulingIssued)) := by
  by_cases h : d < rulingIssued
  · have hp : decreePublished ≤ d := by simp only [decreeInForce, decreePublished] at *; omega
    simp [h, (jalisco142_as_known_before_ruling d d hd hp h).2.2]
  · simp [h, (jalisco142_as_known_after_ruling d d hd (by omega)).2.2.1]

/-- **Conduct before the ruling, question after it.** With the retroactive effects that the court
    gave, the clause is gone for every date from 2026-03-08 to 2026-09-27. With effects only from the
    ruling it would still apply to all of them. -/
theorem jalisco142_past_conduct_depends_on_effects (d k : Nat) (hd : decreeInForce ≤ d)
    (hd' : d < rulingIssued) (hk : rulingIssued ≤ k) :
    clauseActive art142 "vicio" ⟨d, k⟩ = some false ∧
    clauseActive art142IfProspective "vicio" ⟨d, k⟩ = some true := by
  refine ⟨(jalisco142_as_known_after_ruling d k hd hk).2.2.1, ?_⟩
  have h1 : ¬ k < 20260307 := by simp only [rulingIssued] at hk; omega
  have h2 : ¬ d < 20260308 := by simpa [decreeInForce] using hd
  have h3 : ¬ 20260928 ≤ d := by simp only [rulingIssued] at hd'; omega
  simp [clauseActive, UnitHistory.textAt, UnitHistory.gap, art142IfProspective, art142,
    applyAmendments, actsFor, Act.applies, ai48IfProspective, ai48, decreePublished, decreeInForce,
    rulingIssued, h1, h2, h3, sortActs]
  decide

/-- **The printed text is not the text that remains.** The edition of 2026-10-30, later than the
    ruling, prints the three clauses. The replay gives two, and names the ruling as the act that
    removed the other one and the decree as the act that wrote the rest. -/
theorem jalisco142_printed_text_diverges :
    printedPieces ≠ operativeAfterRuling ∧
    (∃ s, art142.textAt ⟨20261030, 20261030⟩ = .ok s ∧
      s.pieces = operativeAfterRuling ∧ s.pieces ≠ printedPieces ∧
      s.responsible "vicio" = some rulingSource ∧
      s.responsible "conducta" = some decreeSource ∧
      s.responsible "condicion" = some decreeSource) := by
  refine ⟨by decide, _, rfl, by decide, by decide, by decide, by decide, by decide⟩

/-- **No text before the reform.** The answer for earlier dates is a gap in the record, also after
    the ruling. -/
theorem jalisco142_undetermined_before_decree (d k : Nat) (hd : d < decreeInForce) :
    ∃ g, art142.status ⟨d, k⟩ = .undetermined g := by
  rcases undetermined_without_text art142 ⟨d, k⟩ (.inr hd) with h | h <;> exact ⟨_, h⟩

/-- **Agreement with `MxLaw.ApologiaDelito33`.** That module has a filter for the printed text and one
    for the text after the ruling. Choosing the filter by the clause that the replay leaves active
    gives the same outcome as choosing it by the day of the question, for every act. -/
theorem jalisco142_agrees_with_apologia (a : MxLaw.ApologiaDelito33.SpeechAct) (d k : Nat)
    (hd : decreeInForce ≤ d) (hk : decreePublished ≤ k) :
    (clauseActive art142 "vicio" ⟨d, k⟩).map
        (fun active => MxLaw.ApologiaDelito33.byText active a .jalisco) =
      some (MxLaw.ApologiaDelito33.decideAct a .jalisco
        (if k < rulingIssued then .printedText else .afterScjn48)) := by
  by_cases h : k < rulingIssued
  · rw [(jalisco142_as_known_before_ruling d k hd hk h).2.2]
    simp only [h, ↓reduceIte, Option.map_some]
    rfl
  · rw [(jalisco142_as_known_after_ruling d k hd (by omega)).2.2.1]
    simp only [h, ↓reduceIte, Option.map_some]
    rfl

/-! ## 2. Insurance decree (DOF 2026-12-23): provisions that wait for rules of the CNSF -/

section Sgmm
open MxLaw.Sgmm2026

/-- Length of the adaptation period under each way of counting the 180 days of Transitorio Cuarto. -/
def adaptationDays : DayCount → Nat
  | .firstDayCounts => 180
  | .firstDayExcluded => 181

def sgmmProvision (r : Readings) (c : DayCount) (p : MxLaw.Sgmm2026.Provision) :
    Bitemporal.Provision :=
  { publishedOn := publicationDay
    commencement := match gateUnder r p with
      | .ownText => .fixed generalStart
      | .septimo => .fixed septimoStart
      | .secondaryRules => .onTrigger generalStart (adaptationDays c) }

/-- Phase of the kernel for each phase of `MxLaw.Sgmm2026`. -/
def ofSgmmPhase : MxLaw.Sgmm2026.Phase → Bitemporal.Phase
  | .notInForce => .notInForce
  | .awaitingRules => .awaitingTrigger
  | .adaptation => .grace
  | .operative => .operative

/-- Complete evidence about the rules: the day they took effect, or a search that covers the date. -/
def completeRecord (rules : Option Nat) (q : Query) : TriggerRecord :=
  match rules with
  | some day => { occurred := some (day, q.knownOn) }
  | none => { absentThrough := some (q.effectiveOn, q.knownOn) }

/-- **With complete evidence the kernel agrees with the hand-written model**, for every provision,
    date, reading of the transitorios and way of counting days. -/
theorem sgmm_phase_agrees (r : Readings) (c : DayCount) (rules : Option Nat) (q : Query)
    (p : MxLaw.Sgmm2026.Provision) (hk : publicationDay ≤ q.knownOn) :
    (sgmmProvision r c p).phase (completeRecord rules q) q =
      ofSgmmPhase (MxLaw.Sgmm2026.phase r c rules q.effectiveOn p) := by
  have h1 : ¬ q.knownOn < publicationDay := by omega
  unfold Bitemporal.Provision.phase MxLaw.Sgmm2026.phase sgmmProvision
  cases gateUnder r p with
  | ownText => simp only [h1, ↓reduceIte]; split <;> rfl
  | septimo => simp only [h1, ↓reduceIte]; split <;> rfl
  | secondaryRules =>
    simp only [h1, ↓reduceIte]
    split
    · rfl
    · cases rules with
      | none => simp [completeRecord, TriggerRecord.read, absenceReading, ofSgmmPhase]
      | some day =>
        simp only [completeRecord, TriggerRecord.read, Nat.le_refl, ↓reduceIte]
        have hgrace : (q.effectiveOn < day + adaptationDays c) =
            (q.effectiveOn ≤ lastAdaptationDay c day) := by
          cases c <;> simp only [adaptationDays, lastAdaptationDay, eq_iff_iff] <;> omega
        simp only [hgrace]
        split
        · rfl
        · split <;> rfl

/-- **Without evidence the kernel does not answer `awaitingRules`.** For the provisions that depend on
    rules of the CNSF, an empty record gives `undetermined` on every date from 2026-12-24 on. The hand
    model takes `none` as "not in force yet"; the kernel asks who checked. -/
theorem sgmm_missing_rules_evidence (r : Readings) (c : DayCount) (q : Query)
    (p : MxLaw.Sgmm2026.Provision) (hp : gateUnder r p = .secondaryRules)
    (hk : publicationDay ≤ q.knownOn) (hd : generalStart ≤ q.effectiveOn) :
    (sgmmProvision r c p).phase {} q = .undetermined ∧
    (sgmmProvision r c p).phase { absentThrough := some (q.effectiveOn, q.knownOn) } q =
      .awaitingTrigger := by
  have h1 : ¬ q.knownOn < publicationDay := by omega
  have h2 : ¬ q.effectiveOn < generalStart := by omega
  simp [Bitemporal.Provision.phase, sgmmProvision, hp, h1, h2, TriggerRecord.read, absenceReading]

/-- **Dated example**: the seniority rule of LSCS Art. 203 Quater, with rules that took effect on
    2027-06-22 and are known since that day. The day before publication it is unpublished; on
    2026-12-23 it is published and not in force; on 2027-01-15 the state depends on whether somebody
    searched; and it is operative from 2027-12-20 only for whoever knows the rules. -/
theorem sgmm_seniority_dated_example :
    let p := sgmmProvision ⟨false, false⟩ .firstDayExcluded .lscs203Quater_seniorityKept
    let rules : TriggerRecord := { occurred := some (ordinal 2027 6 22, ordinal 2027 6 22) }
    let searched : TriggerRecord :=
      { absentThrough := some (ordinal 2027 1 15, ordinal 2027 1 15) }
    p.phase {} ⟨ordinal 2026 12 24, ordinal 2026 12 22⟩ = .unpublished ∧
    p.phase {} ⟨ordinal 2026 12 23, ordinal 2026 12 23⟩ = .notInForce ∧
    p.phase {} ⟨ordinal 2027 1 15, ordinal 2027 1 15⟩ = .undetermined ∧
    p.phase searched ⟨ordinal 2027 1 15, ordinal 2027 1 15⟩ = .awaitingTrigger ∧
    p.phase searched ⟨ordinal 2027 1 16, ordinal 2027 1 16⟩ = .undetermined ∧
    p.phase rules ⟨ordinal 2027 6 21, ordinal 2027 7 1⟩ = .awaitingTrigger ∧
    p.phase rules ⟨ordinal 2027 12 19, ordinal 2027 12 31⟩ = .grace ∧
    p.phase rules ⟨ordinal 2027 12 20, ordinal 2027 12 31⟩ = .operative ∧
    p.phase rules ⟨ordinal 2027 12 20, ordinal 2027 6 21⟩ = .undetermined := by
  decide

end Sgmm

/-! ## 3. IMSS-Bienestar decree (DOF 2026-12-22): two fixed dates -/

section Imss
open MxLaw.ImssBienestar2026

def imssProvision (b : Block) : Bitemporal.Provision :=
  { publishedOn := 20261222, commencement := .fixed (startOf b).key }

/-- **Agreement with `MxLaw.ImssBienestar2026.inForce`** for both blocks and every date, once the
    decree is published. -/
theorem imss_phase_agrees (b : Block) (d : CalendarDate) (k : Nat) (hk : 20261222 ≤ k)
    (r : TriggerRecord) :
    (imssProvision b).phase r ⟨d.key, k⟩ = .operative ↔ inForce b d := by
  have h1 : ¬ k < 20261222 := by omega
  simp only [Bitemporal.Provision.phase, imssProvision, h1, ↓reduceIte, inForce]
  split
  · simp only [reduceCtorEq, false_iff]; omega
  · simp only [true_iff]; omega

/-- **Between 2026-12-23 and 2026-12-31 only one block is in force**: the exit procedure is, and the
    financing rules are not until 2027-01-01. -/
theorem imss_staged_commencement :
    let at_ (b : Block) (d : Nat) := (imssProvision b).phase {} ⟨d, d⟩
    at_ .general 20261221 = .unpublished ∧
    at_ .general 20261222 = .notInForce ∧ at_ .financing 20261222 = .notInForce ∧
    at_ .general 20261223 = .operative ∧ at_ .financing 20261223 = .notInForce ∧
    at_ .general 20261231 = .operative ∧ at_ .financing 20261231 = .notInForce ∧
    at_ .financing 20270101 = .operative := by
  decide

end Imss

/-! ## 4. Electronic time record (LFT Art. 132 fr. XXXIV): a search with a last day -/

section Registro
open MxLaw.Jornada2027

/-- Obligation in force since 2026-05-01; its details wait for rules of the STPS. -/
def timeRecordRules : Bitemporal.Provision :=
  { publishedOn := decreeInForceDate, commencement := .onTrigger decreeInForceDate 0 }

/-- The search of the DOF indexes covered 2026-05-01 to 2026-12-08 and found no rules. -/
def stpsSearch : TriggerRecord := { absentThrough := some (cutoffDate, cutoffDate) }

/-- **The search stops being evidence on 2026-12-09.** Up to 2026-12-08 the rules are awaited. For any
    later date, 2027-01-01 included, the record gives `undetermined`: neither that the STPS published
    them nor that it did not. -/
theorem time_record_rules_undetermined_after_search (d k : Nat) (hk : cutoffDate ≤ k) :
    (decreeInForceDate ≤ d → d ≤ cutoffDate →
      timeRecordRules.phase stpsSearch ⟨d, k⟩ = .awaitingTrigger) ∧
    (cutoffDate < d → timeRecordRules.phase stpsSearch ⟨d, k⟩ = .undetermined) := by
  have hk' : (20261208 : Nat) ≤ k := hk
  have h1 : ¬ k < 20260501 := by omega
  constructor
  · intro h2 h3
    have h2' : (20260501 : Nat) ≤ d := h2
    have h3' : d ≤ (20261208 : Nat) := h3
    have h4 : ¬ d < 20260501 := by omega
    simp [Bitemporal.Provision.phase, timeRecordRules, stpsSearch, TriggerRecord.read,
      absenceReading, cutoffDate, decreeInForceDate, h1, h3', h4, hk']
  · intro h2
    have h2' : (20261208 : Nat) < d := h2
    have h3 : ¬ d < 20260501 := by omega
    have h4 : ¬ d ≤ 20261208 := by omega
    simp [Bitemporal.Provision.phase, timeRecordRules, stpsSearch, TriggerRecord.read,
      absenceReading, cutoffDate, decreeInForceDate, h1, h3, h4]

end Registro

end MxLaw.Kernel.BitemporalMx
