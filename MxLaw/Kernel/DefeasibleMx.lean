import MxLaw.Kernel.Defeasible
import MxLaw.ApologiaDelito33
import MxLaw.Jornada2027

/-!
# MxLaw.Kernel.DefeasibleMx: priorities in Morelos Arts. 246 and 246 BIS and in the 2027 workweek

The hand-written modules `MxLaw.ApologiaDelito33` and `MxLaw.Jornada2027` settle conflicts between
rules inside their definitions. Here the same rules are listed with their source, date and declared
speciality, and the kernel resolves them. The theorems prove that both give the same outcome, and
which declaration the outcome depends on.

## Sources
- Morelos penal code, edition 2026-11-18: Art. 246 (reform note P.O. 2009-07-29) and Art. 246 BIS
  (added, P.O. 2025-09-10). SHA-256 in `reviews/apologia_delito_33_audit.json` and
  `reviews/kernel_2027_evidence.json`.
- CPEUM Art. 123-A fr. XI (DOF 2026-03-03) and LFT Arts. 66 and 68 with transitorio Cuarto
  (DOF 2026-05-01), as pinned in `MxLaw.Jornada2027`.

## Limits
- That Art. 246 BIS is the special rule for music is a reading. The article opens with "Además de lo
  previsto en el artículo inmediato anterior", which can also be read as adding a second offence.
- The constitutional rule on overtime is only the weekly limit of twelve hours. Daily limits, rest
  days and the health of the worker are not modelled.
This is not legal advice, and a declared priority is not a holding of any court.
-/

namespace MxLaw.Kernel.DefeasibleMx

open MxLaw.Kernel.Defeasible

/-! ## 1. Morelos: a song and a book -/

section Morelos
open MxLaw.ApologiaDelito33

inductive MorelosFact where
  | isPublic
  | provokesOrPraises
  | musicAtPublicEvent
  /-- Informative, journalistic, critical or social denunciation purpose. -/
  | protectedPurpose
  | incites
  deriving Repr, DecidableEq

def morelosFacts (a : SpeechAct) : MorelosFact → Bool
  | .isPublic => a.isPublic
  | .provokesOrPraises => incites a || a.praisesCrime
  | .musicAtPublicEvent => a.isMusic && a.atPublicShow
  | .protectedPurpose => a.hasCriticalPurpose || a.isJournalism
  | .incites => incites a

/-- How Art. 246 BIS relates to Art. 246. -/
inductive BisReading where
  /-- Special rule for performed music. -/
  | special
  /-- No declaration of speciality. The dates still count: 2025 against 2009. -/
  | onlyLater
  /-- "Además de lo previsto": neither article displaces the other. -/
  | additional
  deriving Repr, DecidableEq

def displaces (r : BisReading) : List String :=
  match r with
  | .special => ["246"]
  | .onlyLater | .additional => []

def date246 : BisReading → Option Nat
  | .additional => none
  | _ => some 20090729

/-- The three rules, for any penalties `book` and `song` and any mark `free` of the exemption. The
    last paragraph of Art. 246 BIS is always special to its first paragraph. -/
def morelosRulesWith {C : Type} (r : BisReading) (book song free : C) : List (Rule MorelosFact C) :=
  [ { id := "246", authority := .codigoEstatal, enacted := date246 r
      conditions := [.isPublic, .provokesOrPraises], conclusion := book }
  , { id := "246-bis", authority := .codigoEstatal, enacted := some 20250910
      conditions := [.isPublic, .provokesOrPraises, .musicAtPublicEvent]
      specialTo := displaces r, conclusion := song }
  , { id := "246-bis-exemption", authority := .codigoEstatal, enacted := some 20250910
      conditions := [.isPublic, .provokesOrPraises, .musicAtPublicEvent, .protectedPurpose]
      exceptions := [.incites]
      specialTo := "246-bis" :: displaces r, conclusion := free } ]

def morelosRules (r : BisReading) (a : SpeechAct) : List (Rule MorelosFact Outcome) :=
  morelosRulesWith r (sanction (rule .morelos) a) (sanction morelosMusicRule a) .exempt

/-- An unreached act is no crime. `none` stands for a conflict that the rules do not settle. -/
def toOutcome : Resolution Outcome → Option Outcome
  | .noRule => some .noCrime
  | .decided o => some o
  | .escalationNeeded => none

private theorem morelos_resolution {C : Type} [DecidableEq C] (r : BisReading)
    (hr : r ≠ .additional) (facts : MorelosFact → Bool) (book song free : C) :
    resolve facts (morelosRulesWith r book song free) =
      if facts .isPublic && facts .provokesOrPraises then
        if facts .musicAtPublicEvent then
          if facts .protectedPurpose && !facts .incites then .decided free else .decided song
        else .decided book
      else .noRule := by
  by_cases h1 : (facts .isPublic && facts .provokesOrPraises) = true
  · obtain ⟨p1, p2⟩ := (Bool.and_eq_true _ _).mp h1
    by_cases h3 : facts .musicAtPublicEvent = true
    · by_cases h4 : (facts .protectedPurpose && !facts .incites) = true
      · obtain ⟨p4, p5⟩ := (Bool.and_eq_true _ _).mp h4
        simp only [h1, h3, h4, ↓reduceIte]
        refine prevailing_rule_decides facts _
          { id := "246-bis-exemption", authority := .codigoEstatal, enacted := some 20250910
            conditions := [.isPublic, .provokesOrPraises, .musicAtPublicEvent, .protectedPurpose]
            exceptions := [.incites]
            specialTo := "246-bis" :: displaces r, conclusion := free }
          (by simp [morelosRulesWith]) (by simp_all [Rule.applies]) ?_
        intro s hs _ hc
        simp only [morelosRulesWith, List.mem_cons, List.not_mem_nil, or_false] at hs
        rcases hs with rfl | rfl | rfl
        · cases r <;> first | rfl | exact absurd rfl hr
        · cases r <;> rfl
        · exact absurd rfl hc
      · simp only [h1, h3, h4, ↓reduceIte]
        refine prevailing_rule_decides facts _
          { id := "246-bis", authority := .codigoEstatal, enacted := some 20250910
            conditions := [.isPublic, .provokesOrPraises, .musicAtPublicEvent]
            specialTo := displaces r, conclusion := song }
          (by simp [morelosRulesWith]) (by simp_all [Rule.applies]) ?_
        intro s hs ha hc
        simp only [morelosRulesWith, List.mem_cons, List.not_mem_nil, or_false] at hs
        rcases hs with rfl | rfl | rfl
        · cases r <;> first | rfl | exact absurd rfl hr
        · exact absurd rfl hc
        · simp_all [Rule.applies]
    · simp only [h1, h3, ↓reduceIte]
      refine prevailing_rule_decides facts _
        { id := "246", authority := .codigoEstatal, enacted := date246 r
          conditions := [.isPublic, .provokesOrPraises], conclusion := book }
        (by simp [morelosRulesWith]) (by simp_all [Rule.applies]) ?_
      intro s hs ha hc
      simp only [morelosRulesWith, List.mem_cons, List.not_mem_nil, or_false] at hs
      rcases hs with rfl | rfl | rfl
      · exact absurd rfl hc
      · simp_all [Rule.applies]
      · simp_all [Rule.applies]
  · simp only [h1]
    refine (resolve_noRule_iff facts _).mpr ?_
    intro s hs
    simp only [morelosRulesWith, List.mem_cons, List.not_mem_nil, or_false] at hs
    rcases hs with rfl | rfl | rfl <;> simp_all [Rule.applies]

/-- **Agreement with the hand-written module.** For every act, with Art. 246 BIS read as the special
    rule, the kernel gives the outcome of `MxLaw.ApologiaDelito33.byText`. -/
theorem morelos_kernel_agrees (a : SpeechAct) (vicioCounts : Bool) :
    toOutcome (resolve (morelosFacts a) (morelosRules .special a)) =
      some (byText vicioCounts a .morelos) := by
  rw [morelosRules, morelos_resolution _ (by decide)]
  simp only [byText, morelosFacts]
  rcases Bool.eq_false_or_eq_true (a.isPublic && (incites a || a.praisesCrime)) with h1 | h1
  · rcases Bool.eq_false_or_eq_true (a.isMusic && a.atPublicShow) with h2 | h2
    · rcases Bool.eq_false_or_eq_true ((a.hasCriticalPurpose || a.isJournalism) && !incites a)
        with h3 | h3
      · simp only [h1, h2, h3, ↓reduceIte, toOutcome]
      · simp only [h1, h2, h3, Bool.false_eq_true, ↓reduceIte, toOutcome]
    · simp only [h1, h2, Bool.false_eq_true, ↓reduceIte, toOutcome]
  · simp only [h1, Bool.false_eq_true, ↓reduceIte, toOutcome]

/-- **The date is enough.** Without declaring any speciality, the later article prevails where both
    reach the act, and the result is the same for every act. -/
theorem morelos_later_rule_gives_same_result (a : SpeechAct) :
    resolve (morelosFacts a) (morelosRules .onlyLater a) =
      resolve (morelosFacts a) (morelosRules .special a) := by
  rw [morelosRules, morelosRules, morelos_resolution _ (by decide), morelos_resolution _ (by decide)]

/-- **What the reading decides.** If neither article displaces the other, a critical song at a public
    event has no settled answer for any crime: Art. 246 punishes it and the last paragraph of
    Art. 246 BIS exempts it. Read as the special rule, it is exempt. -/
theorem morelos_critical_song_depends_on_reading (lo hi : Nat) :
    let a := songAtEvent true lo hi
    resolve (morelosFacts a) (morelosRules .additional a) = .escalationNeeded ∧
    resolve (morelosFacts a) (morelosRules .special a) = .decided .exempt := by
  refine ⟨?_, ?_⟩
  · simp [resolve, undefeated, defeated, morelosRules, morelosRulesWith, Rule.applies, conflict,
      beats, priority, displaces, date246, Authority.above, later, morelosFacts, songAtEvent, incites,
      sanction, rule, morelosMusicRule]
  · rw [morelosRules, morelos_resolution _ (by decide)]
    rfl

/-- The text of a code, with no condition, and the constitutional rule, whose only fact is that direct
    incitement is missing. -/
def withSuperior {C : Type} (level : Authority) (text superior : C) : List (Rule _root_.Unit C) :=
  [ { id := "code", authority := level, conditions := [], conclusion := text }
  , { id := "cpeum-6-14", authority := .cpeum, conditions := [()], conclusion := superior } ]

private theorem superior_resolution {C : Type} [DecidableEq C] (level : Authority)
    (hl : level ≠ .cpeum) (text superior : C) (missing : Bool) :
    resolve (fun _ => missing) (withSuperior level text superior) =
      .decided (if missing then superior else text) := by
  cases missing
  · refine prevailing_rule_decides _ _
      { id := "code", authority := level, conditions := [], conclusion := text }
      (by simp [withSuperior]) rfl ?_
    intro s hs ha hc
    simp only [withSuperior, List.mem_cons, List.not_mem_nil, or_false] at hs
    rcases hs with rfl | rfl
    · exact absurd rfl hc
    · cases ha
  · refine prevailing_rule_decides _ _
      { id := "cpeum-6-14", authority := .cpeum, conditions := [()], conclusion := superior }
      (by simp [withSuperior]) rfl ?_
    intro s hs _ hc
    simp only [withSuperior, List.mem_cons, List.not_mem_nil, or_false] at hs
    rcases hs with rfl | rfl
    · cases level <;> first | rfl | exact absurd rfl hl
    · exact absurd rfl hc

def codeLevel (j : Jurisdiction) : Authority := if j = .federal then .leyFederal else .codigoEstatal

/-- **The filter of the 33 codes is *lex superior*.** For every act and every code, resolving the text
    of the code against the constitutional rule "no direct incitement, no crime" gives `decideAct`
    under `incitementStandard`. -/
theorem incitement_filter_is_lex_superior (a : SpeechAct) (j : Jurisdiction) :
    resolve (fun _ => a.incitement != .direct)
        (withSuperior (codeLevel j) (byText false a j) .noCrime) =
      .decided (decideAct a j .incitementStandard) := by
  rw [superior_resolution _ (by unfold codeLevel; split <;> simp)]
  cases h : a.incitement <;> simp [decideAct, h]

end Morelos

/-! ## 2. Workweek: the constitutional limit and the two readings of LFT Art. 68 -/

section Jornada
open MxLaw.Jornada2027

inductive OvertimeFact where
  | overConstitutionalLimit
  | withinStatutoryFigure
  | overStatutoryFigure
  deriving Repr, DecidableEq

inductive LimitVerdict where
  | withinLimit
  | overLimit
  deriving Repr, DecidableEq

/-- Facts of a week with `h` half-hours of overtime under a statutory figure `cap`. -/
def overtimeFacts (cap h : Nat) : OvertimeFact → Bool
  | .overConstitutionalLimit => decide (24 < h)
  | .withinStatutoryFigure => decide (h ≤ cap)
  | .overStatutoryFigure => decide (cap < h)

def overtimeLimitRules : List (Rule OvertimeFact LimitVerdict) :=
  [ { id := "cpeum-123-a-xi", authority := .cpeum, enacted := some 20260303
      conditions := [.overConstitutionalLimit], conclusion := .overLimit }
  , { id := "lft-within-figure", authority := .leyFederal, enacted := some 20260501
      conditions := [.withinStatutoryFigure], conclusion := .withinLimit }
  , { id := "lft-over-figure", authority := .leyFederal, enacted := some 20260501
      conditions := [.overStatutoryFigure], conclusion := .overLimit } ]

/-- **The Constitution caps any statutory figure**, although the statute is later. Whatever figure a
    statute sets, the limit that results is the lower of that figure and twelve hours. -/
theorem overtime_limit_is_min_with_constitution (cap h : Nat) :
    resolve (overtimeFacts cap h) overtimeLimitRules =
      .decided (if h ≤ min cap cpeumOvertimeCeiling then .withinLimit else .overLimit) := by
  have hc : (cpeumOvertimeCeiling : Nat) = 24 := rfl
  rw [hc]
  by_cases h1 : 24 < h <;> by_cases h2 : h ≤ cap
  · have h3 : ¬ cap < h := by omega
    have h4 : ¬ h ≤ min cap 24 := by omega
    simp [resolve, undefeated, defeated, overtimeLimitRules, Rule.applies, conflict, beats, priority,
      Authority.above, overtimeFacts, h1, h2, h3, h4]
  · have h3 : cap < h := by omega
    have h4 : ¬ h ≤ min cap 24 := by omega
    simp [resolve, undefeated, defeated, overtimeLimitRules, Rule.applies, conflict, overtimeFacts,
      h1, h2, h3, h4]
  · have h3 : ¬ cap < h := by omega
    have h4 : h ≤ min cap 24 := by omega
    simp [resolve, undefeated, defeated, overtimeLimitRules, Rule.applies, conflict, overtimeFacts,
      h1, h2, h3, h4]
  · have h3 : cap < h := by omega
    have h4 : ¬ h ≤ min cap 24 := by omega
    simp [resolve, undefeated, defeated, overtimeLimitRules, Rule.applies, conflict, overtimeFacts,
      h1, h2, h3, h4]

/-- **From 2026 to 2030 the Constitution does not change the figure of transitorio Cuarto.** The kernel
    agrees with `MxLaw.Jornada2027.constitutional_compatibility`. -/
theorem overtime_limit_agrees_with_transition (y : TransitionYear) (h : Nat) :
    resolve (overtimeFacts (cuartoWeeklyOvertime y) h) overtimeLimitRules =
      .decided (if h ≤ cuartoWeeklyOvertime y then .withinLimit else .overLimit) := by
  rw [overtime_limit_is_min_with_constitution, Nat.min_eq_left (constitutional_compatibility y)]

/-- Rules on the pay of the overtime of a week, one for each reading of "lo establecido en el artículo
    66" in LFT Art. 68. Both have the source and the date of the same decree. If `cuartoIsSpecial`,
    the reader declares transitorio Cuarto to be the special rule. -/
def payRules (cuartoIsSpecial : Bool) (w : WeekSchedule) (y : TransitionYear) (r : Art58Reading) :
    List (Rule _root_.Unit Nat) :=
  [ { id := "cuarto-figure", authority := .leyFederal, enacted := some 20260501, conditions := []
      specialTo := if cuartoIsSpecial then ["art66-literal"] else []
      conclusion := overtimePay w y r .cuartoFigure }
  , { id := "art66-literal", authority := .leyFederal, enacted := some 20260501, conditions := []
      conclusion := overtimePay w y r .art66Literal } ]

/-- **The kernel answers exactly when the readings agree.** Otherwise it asks for a decision. If the
    reader declares transitorio Cuarto to be special, its figure is the answer. -/
theorem pay_decided_iff_readings_agree (w : WeekSchedule) (y : TransitionYear) (r : Art58Reading) :
    resolve (fun _ => true) (payRules false w y r) =
      (if overtimePay w y r .cuartoFigure = overtimePay w y r .art66Literal then
        .decided (overtimePay w y r .cuartoFigure) else .escalationNeeded) ∧
    resolve (fun _ => true) (payRules true w y r) =
      .decided (overtimePay w y r .cuartoFigure) := by
  unfold payRules
  generalize (overtimePay w y r .cuartoFigure : Nat) = p
  generalize (overtimePay w y r .art66Literal : Nat) = q
  have e : (q = p) = (p = q) := propext eq_comm
  by_cases h : p = q <;>
    simp_all [resolve, undefeated, defeated, Rule.applies, conflict, beats, priority,
      Authority.above, later]

/-- **2030 needs no decision, 2027 to 2029 can need one.** In 2030 the answer exists for every week. In
    each year from 2027 to 2029 some week that respects the limit of twelve hours a day has none. -/
theorem pay_escalates_until_2030 :
    (∀ (w : WeekSchedule) (r : Art58Reading),
      resolve (fun _ => true) (payRules false w .y2030 r) =
        .decided (overtimePay w .y2030 r .cuartoFigure)) ∧
    (∀ y : TransitionYear, y = .y2027 ∨ y = .y2028 ∨ y = .y2029 →
      ∃ w, validDailyCeiling w ∧
        resolve (fun _ => true) (payRules false w y .dailyCapBinds) = .escalationNeeded) := by
  refine ⟨?_, ?_⟩
  · intro w r
    rw [(pay_decided_iff_readings_agree w .y2030 r).1, ite_eq_left (transition_convergence_2030 w r)]
  · intro y hy
    rcases hy with rfl | rfl | rfl
    · obtain ⟨w, hv, hne, _⟩ := art68_threshold_ambiguity_2027
      exact ⟨w, hv, by rw [(pay_decided_iff_readings_agree w _ _).1, ite_eq_right hne]⟩
    · obtain ⟨w, hv, hne, _⟩ := art68_threshold_ambiguity_2028
      exact ⟨w, hv, by rw [(pay_decided_iff_readings_agree w _ _).1, ite_eq_right hne]⟩
    · obtain ⟨w, hv, hne, _⟩ := art68_threshold_ambiguity_2029
      exact ⟨w, hv, by rw [(pay_decided_iff_readings_agree w _ _).1, ite_eq_right hne]⟩

end Jornada

end MxLaw.Kernel.DefeasibleMx
