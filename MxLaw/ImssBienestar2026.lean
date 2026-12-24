import MxLaw.Basic
import MxLaw.Gen.L_lgs
import MxLaw.Gen.L_ley_de_coordinacion_fiscal

/-!
# MxLaw.ImssBienestar2026: IMSS-Bienestar law (DOF 2026-12-22, nota 5808618)

Structural formalization of the "Decreto por el que se reforman, adicionan y derogan diversas
disposiciones de la Ley General de Salud y se expide la Ley de Servicios de Salud del Instituto
Mexicano del Seguro Social para el Bienestar", as published in the *Diario Oficial de la
Federación* on 2026-12-22, morning edition. "Ley" below means the new law issued by its Artículo
Segundo; LGS is the Ley General de Salud as amended by its Artículo Primero; LCF is the Ley de
Coordinación Fiscal.

## Sources
- Enacted text: `reviews/dof_2026_12/nota_5808618.txt` (hash pinned below), extracted from
  `https://dof.gob.mx/nota_detalle.php?codigo=5808618&fecha=22/12/2026` and compared line by line
  with the PDF of the morning edition (`reviews/dof_2026_12/sources_manifest.json`).
- LCF Art. 9: `MxLaw.Gen` module, edition 2024-01-03 (the decree does not amend it).
- Verbatim quotes with SHA-256: `reviews/imss_bienestar_2026_audit.json`.

## What is proved
1. Early termination of a coordination agreement (Ley Arts. 56 and 57) as a state machine: no
   sequence of acts completes the procedure without authorization by the Junta de Gobierno and a
   transition of at least ten calendar years counted from the filing of the plan.
2. State contribution (LGS Art. 77 bis 13, Ley Art. 63): same proportion as federal resources, and
   never below the previous year. If federal resources do not fall, any amount that keeps the
   proportion also respects the floor. If they fall and the previous contribution was positive, no
   amount meets both.
3. Offset against federal shares (LGS Art. 77 bis 13 fr. I, Ley Art. 68, LCF Art. 9 last
   paragraph): amounts, discretion, and two readings of the reference to the LCF.

## Scope of the model
- It covers early termination under this law. It does not model termination clauses inside existing
  agreements (kept in force by Transitorio Décimo), litigation, or a later amendment of the law.
- Art. 57 does not say on what date the agreement stops having effects: on the resolution of the
  board, on a date fixed by it, or at the end of the transition. The model speaks of completing the
  procedure, which includes the transition.
- The amount of the state contribution is set every year by IMSS-BIENESTAR with an open list of
  factors ("entre otros factores", LGS Art. 77 bis 13 fr. I). The law gives no formula. The model
  covers only the two rules that compare one year with the previous one, and applies the proportion
  to one state and one federal base. The text does not say whether that base is national or by state.
- LGS Art. 77 bis 13 and Ley Art. 71 also make access to federal resources conditional on the prior
  and timely payment of the state contribution. That condition is not modelled.
- Amounts are whole units without a rounding rule. Those in the examples are illustrative and are not
  figures of any state.

## Disclaimer
This module documents the structure of the published text. It is not legal, fiscal or compliance
advice, it does not state how a court or authority will read these provisions, and it is not an
official determination of *vigencia*.
-/

namespace MxLaw.ImssBienestar2026

/-! ## 1. Source pins, dates and coverage -/

def dofCodNota : Nat := 5808618
def dofPublicationDate : String := "2026-12-22"
def dofUrl : String := "https://dof.gob.mx/nota_detalle.php?codigo=5808618&fecha=22/12/2026"
/-- SHA-256 of the normalized decree text in `reviews/dof_2026_12/nota_5808618.txt`. -/
def dofTextSha256 : String := "35e020d9f4fcdca4db2b127459ebb878dd5f21bb583e06e642f82cc713cbccc5"

structure CalendarDate where
  year : Nat
  month : Nat
  day : Nat
  deriving Repr, DecidableEq

/-- `yyyymmdd` as a number. For dates written with month 1 to 12 and day 1 to 31, the order of keys
    is the order of the calendar. -/
def CalendarDate.key (d : CalendarDate) : Nat := 10000 * d.year + 100 * d.month + d.day

/-- Month 1 to 12 and day 1 to 31. -/
def CalendarDate.wellFormed (d : CalendarDate) : Bool :=
  decide (1 ≤ d.month) && decide (d.month ≤ 12) && decide (1 ≤ d.day) && decide (d.day ≤ 31)

def CalendarDate.addYears (d : CalendarDate) (n : Nat) : CalendarDate :=
  { d with year := d.year + n }

/-- Transitorio Primero, first paragraph: "el día siguiente al de su publicación". -/
def generalStart : CalendarDate := ⟨2026, 12, 23⟩
/-- Transitorio Primero, second paragraph: "Las disposiciones relativas al financiamiento [...]
    entrarán en vigor el 01 de enero de 2027". -/
def financingStart : CalendarDate := ⟨2027, 1, 1⟩

/-- The transitorio does not list which articles are "relativas al financiamiento". This module
    places in that block the rules on state contribution and offset (LGS Art. 77 bis 13, Ley Arts. 63
    to 68, inside the Título "Patrimonio, presupuesto y financiamiento"). -/
inductive Block where
  | general      -- includes Ley Arts. 56 and 57
  | financing
  deriving Repr, DecidableEq

def startOf : Block → CalendarDate
  | .general => generalStart
  | .financing => financingStart

def inForce (b : Block) (d : CalendarDate) : Prop := (startOf b).key ≤ d.key

instance (b : Block) (d : CalendarDate) : Decidable (inForce b d) :=
  inferInstanceAs (Decidable (_ ≤ _))

/--
**Two starting dates, and the first annual publication of amounts.**
The exit procedure is in force from 2026-12-23 and the financing rules from 2027-01-01. The amounts
of the state contribution must be published "a más tardar el 31 de diciembre de cada año" (LGS
Art. 77 bis 13 fr. I, Ley Art. 65). With those articles placed in the financing block, the first 31
December on which the rule is in force is that of 2027. The same transitorio orders the authorities to
take "las acciones presupuestarias, administrativas y jurídicas necesarias durante el presente
ejercicio" so that the rules can apply from their start; it does not say how the amounts for 2027 are
set.
-/
theorem two_starting_dates_and_first_amount_deadline :
    ¬ inForce .general ⟨2026, 12, 22⟩ ∧ inForce .general ⟨2026, 12, 23⟩ ∧
    ¬ inForce .financing ⟨2026, 12, 31⟩ ∧ inForce .financing ⟨2027, 1, 1⟩ ∧
    (∀ y : Nat, inForce .financing ⟨y, 12, 31⟩ ↔ 2027 ≤ y) := by
  refine ⟨by decide, by decide, by decide, by decide, ?_⟩
  intro y
  simp only [inForce, startOf, financingStart, CalendarDate.key]
  omega

/-- The 32 federal entities. -/
def allStates : List String :=
  [ "Aguascalientes", "Baja California", "Baja California Sur", "Campeche", "Chiapas", "Chihuahua"
  , "Ciudad de México", "Coahuila", "Colima", "Durango", "Guanajuato", "Guerrero", "Hidalgo"
  , "Jalisco", "México", "Michoacán", "Morelos", "Nayarit", "Nuevo León", "Oaxaca", "Puebla"
  , "Querétaro", "Quintana Roo", "San Luis Potosí", "Sinaloa", "Sonora", "Tabasco", "Tamaulipas"
  , "Tlaxcala", "Veracruz", "Yucatán", "Zacatecas" ]

/-- Ley Art. 7 fr. I to XXIV (short names). Fr. XXV adds "Las demás entidades federativas que
    suscriban el Convenio de Coordinación". -/
def statesNamedInArt7 : List String :=
  [ "Baja California", "Baja California Sur", "Campeche", "Chiapas", "Ciudad de México", "Colima"
  , "Guerrero", "Hidalgo", "México", "Michoacán", "Morelos", "Nayarit", "Oaxaca", "Puebla"
  , "Quintana Roo", "San Luis Potosí", "Sinaloa", "Sonora", "Tabasco", "Tamaulipas", "Tlaxcala"
  , "Veracruz", "Yucatán", "Zacatecas" ]

theorem art7_names_24_of_32_states :
    allStates.length = 32 ∧ allStates.Nodup ∧
    statesNamedInArt7.length = 24 ∧ statesNamedInArt7.Nodup ∧
    statesNamedInArt7.all allStates.contains = true ∧
    allStates.filter (fun s => !statesNamedInArt7.contains s) =
      ["Aguascalientes", "Chihuahua", "Coahuila", "Durango", "Guanajuato", "Jalisco",
       "Nuevo León", "Querétaro"] := by
  decide +kernel

/-! ## 2. Early termination of a coordination agreement (Ley Arts. 56 and 57) -/

inductive Party where
  | state
  | imssBienestar
  deriving Repr, DecidableEq

/-- Ley Art. 56. The punctuation of the article leaves open whether "razones de interés general" and
    "de común acuerdo" are one ground or two. They are kept apart here; nothing below depends on
    it. -/
inductive Ground where
  | generalInterest
  | mutualAgreement
  | graveHarmToHealth
  deriving Repr, DecidableEq

inductive Answer where
  | accepts
  | refuses
  deriving Repr, DecidableEq

/-- Position of an agreement within the procedure of Ley Art. 57. -/
inductive Stage where
  | agreementInForce
  | notified (by_ : Party)
  | answered (a : Answer)
  | fileAtBoard
  | analysed
  | opinionDrafted
  | authorized
  | inTransition (transitionEnd : CalendarDate)
  | completed          -- the transition has ended
  deriving Repr, DecidableEq

/-- Acts of the procedure. `bd` is the number of business days the act took. It is recorded and has no
    effect on `step`, because Art. 57 attaches no consequence to a late act. Only the state files the
    plan (fr. VII), also when IMSS-BIENESTAR started the procedure, and Art. 57 sets no term for it. -/
inductive Event where
  | notify (by_ : Party) (ground : Ground)                    -- fr. I
  | answer (a : Answer) (bd : Nat)                            -- fr. II
  | sendFile (bd : Nat)                                       -- fr. III; Art. 17 fr. XXI
  | analyse (bd : Nat)                                        -- fr. IV
  | draftOpinion (bd : Nat)                                   -- fr. V
  | boardDecides (authorizes : Bool)                          -- fr. VI
  | filePlan (filed transitionEnd : CalendarDate)
      (keepsCare keepsLaborRights : Bool)                     -- fr. VII and VIII
  | completeTransition (on : CalendarDate)                    -- end of the term of fr. VIII
  deriving Repr, DecidableEq

/-- Fr. VIII: "un plazo mínimo de transición de diez años calendario a la fecha de la presentación
    de este". -/
def minTransitionYears : Nat := 10

/-- Requirements of the plan: fr. VII (continuity of care, labor rights), fr. VIII (minimum term),
    and that it is filed when Art. 57 is already in force. -/
def planMeetsArt57 (filed transitionEnd : CalendarDate) (keepsCare keepsLaborRights : Bool) : Bool :=
  keepsCare && keepsLaborRights && filed.wellFormed && transitionEnd.wellFormed &&
    decide (generalStart.key ≤ filed.key) &&
    decide ((filed.addYears minTransitionYears).key ≤ transitionEnd.key)

/-- One act of the procedure, or `none` if the law does not provide for it at that point. After a
    refusal by the board the agreement simply remains in force. The file can reach the board without
    an answer: fr. III counts from the answer, but Art. 17 fr. XXI lets the Director General present
    termination requests without that condition. Admitting it makes the results below stronger. -/
def step : Stage → Event → Option Stage
  | .agreementInForce, .notify p _ => some (.notified p)
  | .notified _, .answer a _ => some (.answered a)
  | .notified _, .sendFile _ => some .fileAtBoard
  | .answered _, .sendFile _ => some .fileAtBoard
  | .fileAtBoard, .analyse _ => some .analysed
  | .analysed, .draftOpinion _ => some .opinionDrafted
  | .opinionDrafted, .boardDecides true => some .authorized
  | .opinionDrafted, .boardDecides false => some .agreementInForce
  | .authorized, .filePlan f t care labor =>
      if planMeetsArt57 f t care labor then some (.inTransition t) else none
  | .inTransition t, .completeTransition on =>
      if on.wellFormed && decide (t.key ≤ on.key) then some .completed else none
  | _, _ => none

def run : Stage → List Event → Option Stage
  | s, [] => some s
  | s, e :: es => (step s e).bind (run · es)

/-- What the remaining events must contain for an agreement at stage `s` to reach the end. -/
private def owed (s : Stage) (es : List Event) : Prop :=
  match s with
  | .completed => True
  | .inTransition t => ∃ on, Event.completeTransition on ∈ es ∧ t.key ≤ on.key
  | .authorized => ∃ f t on, Event.filePlan f t true true ∈ es ∧
      Event.completeTransition on ∈ es ∧ generalStart.key ≤ f.key ∧
      (f.addYears minTransitionYears).key ≤ on.key
  | _ => Event.boardDecides true ∈ es ∧ ∃ f t on, Event.filePlan f t true true ∈ es ∧
      Event.completeTransition on ∈ es ∧ generalStart.key ≤ f.key ∧
      (f.addYears minTransitionYears).key ≤ on.key

private theorem owed_mono {s : Stage} {es : List Event} (e : Event) (h : owed s es) :
    owed s (e :: es) := by
  cases s <;> simp only [owed] at h ⊢ <;>
    first
    | trivial
    | (obtain ⟨on, h1, h2⟩ := h; exact ⟨on, List.mem_cons_of_mem _ h1, h2⟩)
    | (obtain ⟨f, t, on, h1, h2, h3⟩ := h
       exact ⟨f, t, on, List.mem_cons_of_mem _ h1, List.mem_cons_of_mem _ h2, h3⟩)
    | (obtain ⟨h0, f, t, on, h1, h2, h3⟩ := h
       exact ⟨List.mem_cons_of_mem _ h0, f, t, on, List.mem_cons_of_mem _ h1,
         List.mem_cons_of_mem _ h2, h3⟩)

private theorem owed_of_run : ∀ (es : List Event) (s : Stage),
    run s es = some .completed → owed s es
  | [], s, h => by
      simp only [run, Option.some.injEq] at h
      subst h
      trivial
  | e :: es, s, h => by
      simp only [run] at h
      cases hs : step s e with
      | none => simp [hs] at h
      | some s' =>
        simp only [hs, Option.bind_some] at h
        have ih := owed_mono e (owed_of_run es s' h)
        cases s <;> cases e <;> simp only [step] at hs <;>
          first
          | (cases hs; done)
          | (simp only [Option.some.injEq] at hs; subst hs; exact ih)
          | (rename_i b
             cases b <;> simp only [Option.some.injEq] at hs <;> subst hs
             · exact ih
             · exact ⟨List.mem_cons_self .., ih⟩)
          | (rename_i f t care labor
             split at hs
             · rename_i hplan
               simp only [Option.some.injEq] at hs
               subst hs
               simp only [planMeetsArt57, Bool.and_eq_true, decide_eq_true_eq] at hplan
               obtain ⟨⟨⟨⟨⟨rfl, rfl⟩, _⟩, _⟩, h3⟩, h4⟩ := hplan
               obtain ⟨on, hon, hle⟩ := ih
               exact ⟨f, t, on, List.mem_cons_self .., hon, h3, Nat.le_trans h4 hle⟩
             · cases hs)
          | (rename_i t on
             split at hs
             · rename_i hle
               simp only [Bool.and_eq_true, decide_eq_true_eq] at hle
               exact ⟨on, List.mem_cons_self .., hle.2⟩
             · cases hs)

/--
**The procedure is not completed without the board and without ten years.**
Whatever the sequence of acts, whoever starts it, whatever the ground and whatever the other party
answers: if the procedure of Ley Art. 57 is completed, then the Junta de Gobierno authorized the
termination, a plan that keeps care and labor rights was filed, and the transition ended at least ten
calendar years after the filing.
-/
theorem termination_requires_board_and_ten_year_transition (es : List Event)
    (h : run .agreementInForce es = some .completed) :
    Event.boardDecides true ∈ es ∧
    ∃ filed transitionEnd on,
      Event.filePlan filed transitionEnd true true ∈ es ∧
      Event.completeTransition on ∈ es ∧
      generalStart.key ≤ filed.key ∧
      (filed.addYears 10).key ≤ on.key :=
  owed_of_run es _ h

/-- **No exit without the board.** Without an authorization by the board, no sequence of acts, with or
    without the consent of the other party, completes the procedure. For a state this excludes a
    unilateral exit. It does not exclude one for IMSS-BIENESTAR, because the board is its own
    governing body (Ley Arts. 10 and 11): see `ten_year_boundary_and_counterparty_answer`. -/
theorem no_exit_without_board_authorization (es : List Event)
    (h : Event.boardDecides true ∉ es) :
    run .agreementInForce es ≠ some .completed :=
  fun hr => h (termination_requires_board_and_ten_year_transition es hr).1

/-- **No immediate exit.** No procedure under Art. 57 is completed before 2036-12-23, ten calendar
    years after the article entered into force. This is a lower bound: it counts no time for the
    steps before the plan, so an actual procedure ends later. -/
theorem no_exit_completed_before_2036_12_23 (es : List Event)
    (h : run .agreementInForce es = some .completed) :
    ∃ on, Event.completeTransition on ∈ es ∧ (CalendarDate.mk 2036 12 23).key ≤ on.key := by
  obtain ⟨_, f, _, on, _, hon, hf, hle⟩ :=
    termination_requires_board_and_ten_year_transition es h
  refine ⟨on, hon, ?_⟩
  simp only [CalendarDate.key, CalendarDate.addYears, generalStart] at hf hle ⊢
  omega

/-- A procedure in which every act takes the longest term of Art. 57, with a plan filed on
    2027-10-01 (illustrative date). -/
def slowProcedure (p : Party) (a : Answer) (transitionEnd on : CalendarDate) : List Event :=
  [ .notify p .generalInterest, .answer a 60, .sendFile 10, .analyse 90, .draftOpinion 20
  , .boardDecides true, .filePlan ⟨2027, 10, 1⟩ transitionEnd true true, .completeTransition on ]

/--
**Boundary of the ten years, and the weight of the other party's answer.**
With a plan filed on 2027-10-01 a transition that ends on 2037-10-01 is admitted and one that ends a
day earlier is not. The board can authorize over a refusal of the other party, also when
IMSS-BIENESTAR asks and the state refuses. Acceptance by the other party does not replace the board.
-/
theorem ten_year_boundary_and_counterparty_answer :
    (∀ (p : Party) (a : Answer),
      run .agreementInForce (slowProcedure p a ⟨2037, 10, 1⟩ ⟨2037, 10, 1⟩) = some .completed ∧
      run .agreementInForce (slowProcedure p a ⟨2037, 9, 30⟩ ⟨2037, 9, 30⟩) = none ∧
      run .agreementInForce (slowProcedure p a ⟨2037, 10, 1⟩ ⟨2037, 9, 30⟩) = none) ∧
    run .agreementInForce
      [ .notify .state .mutualAgreement, .answer .accepts 1
      , .completeTransition ⟨2027, 1, 1⟩ ] = none := by
  refine ⟨?_, by decide⟩
  intro p a
  cases p <;> cases a <;> decide

/-- Longest term that Art. 57 fr. II to V gives to each act, in business days. -/
def maxAnswer : Nat := 60
def maxSendFile : Nat := 10
def boardAnalysis : Nat := 90
def maxDraftOpinion : Nat := 20

/-- **The four terms add up to 180 business days.** Arithmetic on the terms of fr. II to V. If each one
    starts when the previous act ends, the draft opinion is ready within 180 business days of the
    notice; frs. II and IV do not state their starting point. Fr. VI then refers to the ordinary
    session that corresponds, whose date the law does not fix, plus five business days to notify. -/
theorem terms_before_plenary_add_up_to_180_business_days :
    (∀ a b c d : Nat, a ≤ maxAnswer → b ≤ maxSendFile → c ≤ boardAnalysis → d ≤ maxDraftOpinion →
      a + b + c + d ≤ 180) ∧
    maxAnswer + maxSendFile + boardAnalysis + maxDraftOpinion = 180 := by
  refine ⟨?_, by decide⟩
  intro a b c d ha hb hc hd
  simp only [maxAnswer, maxSendFile, boardAnalysis, maxDraftOpinion] at *
  omega

/-- **Silence of the other party.** Once notice is given, the model moves in two ways: the other party
    answers, or the Director General sends the request to the board without an answer (Art. 17
    fr. XXI). Art. 57 sets sixty business days for the answer and does not say what follows if there
    is none. Whether the second way is available then, or the laws that Art. 1 names as supplementary
    solve it, is left open. No consent or refusal is presumed. -/
theorem notified_termination_moves_by_answer_or_by_filing (p : Party) (e : Event) (s : Stage)
    (h : step (.notified p) e = some s) :
    (∃ a bd, e = .answer a bd ∧ s = .answered a) ∨ (∃ bd, e = .sendFile bd ∧ s = .fileAtBoard) := by
  cases e <;> simp only [step, Option.some.injEq] at h <;>
    first
    | (exact Or.inl ⟨_, _, rfl, h.symm⟩)
    | (exact Or.inr ⟨_, rfl, h.symm⟩)
    | (cases h)

/-- Seats with voice and vote in the Junta de Gobierno (Ley Art. 12). -/
inductive BoardSeat where
  | secretariaDeSalud                    -- presides, casting vote
  | secretariaDeHacienda                 -- fr. I
  | secretariaDeBienestar                -- fr. II
  | subsecretariaAtencionMedica          -- fr. III
  | subsecretariaPoliticasDeSalud        -- fr. IV
  | subsecretariaEgresos                 -- fr. V
  | unidadDisenoPresupuestario           -- fr. VI
  | sindicatoMayoritario                 -- fr. VII
  deriving Repr, DecidableEq

def boardSeats : List BoardSeat :=
  [ .secretariaDeSalud, .secretariaDeHacienda, .secretariaDeBienestar, .subsecretariaAtencionMedica
  , .subsecretariaPoliticasDeSalud, .subsecretariaEgresos, .unidadDisenoPresupuestario
  , .sindicatoMayoritario ]

inductive SeatOrigin where
  | federalExecutive
  | union
  | stateGovernment
  deriving Repr, DecidableEq

def seatOrigin : BoardSeat → SeatOrigin
  | .sindicatoMayoritario => .union
  | _ => .federalExecutive

/-- **The states have no vote on the exit.** The board that decides has eight voting seats, seven of
    the federal executive and one of the union, and none of a state government. -/
theorem board_that_decides_exit_has_no_state_seat :
    boardSeats.length = 8 ∧ boardSeats.Nodup ∧
    (∀ s : BoardSeat, s ∈ boardSeats ∧ seatOrigin s ≠ .stateGovernment) ∧
    (boardSeats.filter (seatOrigin · == .federalExecutive)).length = 7 := by
  refine ⟨by decide, by decide, ?_, by decide⟩
  intro s
  cases s <;> decide

/-! ## 3. State contribution: same proportion and never below the previous year -/

/-- Two consecutive fiscal years. `federal` stands for the resources of LGS Art. 77 bis 12 and
    `state` for the Aportación Estatal, in the same unit. -/
structure TwoYears where
  federalPrev : Nat
  federalNow : Nat
  statePrev : Nat
  stateNow : Nat
  deriving Repr, DecidableEq

/-- LGS Art. 77 bis 13, last paragraph: "deberá calcularse e incrementarse en la misma proporción en
    que lo hagan los recursos referidos en el artículo 77 bis 12", as a cross product. -/
def sameProportion (t : TwoYears) : Prop :=
  t.stateNow * t.federalPrev = t.statePrev * t.federalNow

/-- Ley Art. 63, second paragraph: "sin que la misma pueda ser inferior a la del ejercicio fiscal
    inmediato anterior". -/
def notBelowPreviousYear (t : TwoYears) : Prop := t.statePrev ≤ t.stateNow

/-- Narrower reading of the same paragraph: the proportion governs increases only. -/
def sameProportionOnlyIfFederalRises (t : TwoYears) : Prop :=
  t.federalPrev ≤ t.federalNow → sameProportion t

/--
**The proportion implies the floor unless federal resources fall, and then excludes it.**
1. If federal resources were positive and do not fall, any amount that keeps the proportion is at or
   above that of the previous year.
2. If they fall and the previous state contribution was positive, no amount satisfies both rules.
3. If the proportion governs increases only, keeping last year's amount satisfies both.

LGS Art. 77 bis 12 says the federal amount "no deberá ser inferior al del ejercicio fiscal inmediato
anterior" and, in the same sentence, "sujeto a la disponibilidad presupuestaria". Ley Art. 62 repeats
the federal floor without that last phrase. The theorem does not decide whether a fall is lawful; it
states what follows if there is one.
-/
theorem proportion_implies_floor_unless_federal_falls :
    (∀ t : TwoYears, 0 < t.federalPrev → t.federalPrev ≤ t.federalNow → sameProportion t →
      notBelowPreviousYear t) ∧
    (∀ t : TwoYears, 0 < t.statePrev → t.federalNow < t.federalPrev →
      ¬ (sameProportion t ∧ notBelowPreviousYear t)) ∧
    (∀ t : TwoYears, t.federalNow < t.federalPrev → t.stateNow = t.statePrev →
      sameProportionOnlyIfFederalRises t ∧ notBelowPreviousYear t) := by
  refine ⟨?_, ?_, ?_⟩
  · intro t hpos hle hprop
    have h1 : t.statePrev * t.federalPrev ≤ t.stateNow * t.federalPrev := by
      rw [hprop]
      exact Nat.mul_le_mul_left _ hle
    exact Nat.le_of_mul_le_mul_right h1 hpos
  · intro t hpos hlt ⟨hprop, hfloor⟩
    have h1 : t.statePrev * t.federalPrev ≤ t.stateNow * t.federalPrev :=
      Nat.mul_le_mul_right _ hfloor
    have h2 : t.statePrev * t.federalNow < t.statePrev * t.federalPrev :=
      Nat.mul_lt_mul_of_pos_left hlt hpos
    rw [hprop] at h1
    omega
  · intro t hlt heq
    refine ⟨fun hle => absurd hle (by omega), ?_⟩
    unfold notBelowPreviousYear
    omega

/-- Boundary with illustrative integers: federal resources 100, state contribution 50. At 104 the
    proportion gives exactly 52 and at 100 it gives 50, and both respect the floor. At 98 it gives
    exactly 49, which is below the floor. -/
theorem state_contribution_boundary_example :
    (∀ s : Nat, sameProportion ⟨100, 104, 50, s⟩ ↔ s = 52) ∧
    (∀ s : Nat, sameProportion ⟨100, 100, 50, s⟩ ↔ s = 50) ∧
    (∀ s : Nat, sameProportion ⟨100, 98, 50, s⟩ ↔ s = 49) ∧
    notBelowPreviousYear ⟨100, 104, 50, 52⟩ ∧ notBelowPreviousYear ⟨100, 100, 50, 50⟩ ∧
    ¬ notBelowPreviousYear ⟨100, 98, 50, 49⟩ := by
  simp only [sameProportion, notBelowPreviousYear]
  refine ⟨?_, ?_, ?_, by decide, by decide, by decide⟩ <;> intro s <;> omega

/-- LGS Art. 77 bis 17: the yearly transfer to the Fondo is "el equivalente al 11% de la suma" of
    federal and state resources, charged "con cargo a los recursos a que se refiere el artículo 77
    bis 12", that is, to the federal ones. -/
def isFundTransfer (federal state transfer : Nat) : Prop :=
  100 * transfer = 11 * (federal + state)

/-- **The 11% weighs more than 11% on federal resources.** It exceeds 11% of the federal resources
    exactly when the state contribution is positive. With 200 federal and 100 state the transfer is
    33, which is 16.5% of the federal resources. -/
theorem fund_transfer_exceeds_11_percent_of_federal :
    (∀ f s x : Nat, isFundTransfer f s x → (11 * f < 100 * x ↔ 0 < s)) ∧
    isFundTransfer 200 100 33 ∧ 1000 * 33 = 165 * 200 := by
  refine ⟨?_, by unfold isFundTransfer; decide, by decide⟩
  intro f s x h
  unfold isFundTransfer at h
  omega

/-! ## 4. Offset of unpaid contributions against federal shares -/

/-- State contribution due, amount paid, and federal shares (*participaciones*) that correspond to
    the state, in the same unit. -/
structure Account where
  due : Nat
  paid : Nat
  shares : Nat
  deriving Repr, DecidableEq

def Account.unpaid (a : Account) : Nat := a.due - a.paid

/-- Amount bounds of an offset: it covers "dichas obligaciones" (no more than the unpaid balance)
    and is charged to "las participaciones federales que les correspondan" (no more than those). -/
def offsetWithinBounds (a : Account) (x : Nat) : Prop := x ≤ a.unpaid ∧ x ≤ a.shares

def maxOffset (a : Account) : Nat := min a.unpaid a.shares

/--
**Amount of the offset.**
1. An amount is within bounds exactly when it does not exceed the lesser of the unpaid balance and
   the federal shares.
2. Zero is within bounds: the law says the Federation "podrá compensar", so it may also not do so.
3. The largest offset settles the debt exactly when the shares cover the unpaid balance.
4. A state that has paid in full can suffer no offset.
-/
theorem offset_bounds (a : Account) :
    (∀ x : Nat, offsetWithinBounds a x ↔ x ≤ maxOffset a) ∧
    offsetWithinBounds a 0 ∧
    (a.unpaid - maxOffset a = 0 ↔ a.unpaid ≤ a.shares) ∧
    (a.due ≤ a.paid → ∀ x : Nat, offsetWithinBounds a x → x = 0) := by
  unfold offsetWithinBounds maxOffset Account.unpaid
  refine ⟨?_, ?_, ?_, ?_⟩
  · intro x; omega
  · omega
  · omega
  · intro h x hx; omega

/-- **Boundary example.** 1000 due and 400 paid leave 600 unpaid. Shares of 599 leave 1 unpaid;
    shares of 600 settle the debt and are used up; shares of 601 settle it and leave 1. The cited
    paragraphs set no percentage ceiling, so in this model an offset can use up the amount entered as
    `shares`. Whether that amount includes the part that corresponds to municipalities is not
    examined. -/
theorem offset_boundary_example :
    let a (shares : Nat) : Account := ⟨1000, 400, shares⟩
    (a 599).unpaid = 600 ∧
    maxOffset (a 599) = 599 ∧ (a 599).unpaid - maxOffset (a 599) = 1 ∧
    maxOffset (a 600) = 600 ∧ (a 600).unpaid - maxOffset (a 600) = 0 ∧ 600 - maxOffset (a 600) = 0 ∧
    maxOffset (a 601) = 600 ∧ (a 601).unpaid - maxOffset (a 601) = 0 ∧ 601 - maxOffset (a 601) = 1 := by
  decide

/-- Facts on which the authorization of an offset depends. LCF Art. 9, last paragraph: offsets proceed
    between federal shares and "las obligaciones que tengan con la Federación, cuando exista acuerdo
    entre las partes interesadas o esta Ley así lo autorice", where "esta Ley" is the LCF. -/
structure OffsetFacts where
  /-- The contribution, owed to IMSS-BIENESTAR (a decentralized body), counts as a debt "con la
      Federación". The decree does not say so in those words. -/
  owedToFederation : Bool
  agreementBetweenParties : Bool
  authorizedByLcf : Bool
  /-- Ley Art. 68: "en concordancia con los términos pactados en los Convenios de Coordinación
      celebrados". It applies under both readings. -/
  consistentWithAgreements : Bool
  deriving Repr, DecidableEq

def lcfArt9Met (c : OffsetFacts) : Bool :=
  c.owedToFederation && (c.agreementBetweenParties || c.authorizedByLcf)

/-- LGS Art. 77 bis 13 fr. I and Ley Art. 68 allow the offset "en términos de lo establecido por el
    último párrafo del artículo 9o. de la Ley de Coordinación Fiscal". -/
inductive OffsetReading where
  | healthLawSuffices   -- the health laws authorize the offset by themselves
  | lcfConditionsApply  -- the reference brings in the conditions of LCF Art. 9
  deriving Repr, DecidableEq

def offsetAuthorized : OffsetReading → OffsetFacts → Bool
  | .healthLawSuffices, c => c.consistentWithAgreements
  | .lcfConditionsApply, c => c.consistentWithAgreements && lcfArt9Met c

/-- An offset of `x` on date `d`: financing rules in force, authorized, and within bounds. -/
def offsetAllowed (r : OffsetReading) (c : OffsetFacts) (d : CalendarDate) (a : Account)
    (x : Nat) : Prop :=
  inForce .financing d ∧ offsetAuthorized r c = true ∧ offsetWithinBounds a x

/--
**When the readings of the reference to the LCF matter.**
1. For an offset consistent with the agreements, they diverge exactly when a condition of LCF Art. 9
   fails: the debt is not one with the Federation, or there is neither agreement nor authorization in
   the LCF.
2. If the debt is one with the Federation and the parties agreed to the offset, both readings allow
   the same amounts.
3. Under either reading no offset is available under these rules before 2027-01-01.
4. LCF Art. 9 is live in the corpus and has three paragraphs, so its last paragraph is the third.
-/
theorem offset_readings_diverge_exactly_when_lcf_conditions_fail :
    (∀ c : OffsetFacts, c.consistentWithAgreements = true →
      (offsetAuthorized .healthLawSuffices c ≠ offsetAuthorized .lcfConditionsApply c ↔
        (c.owedToFederation = false ∨
          (c.agreementBetweenParties = false ∧ c.authorizedByLcf = false)))) ∧
    (∀ (c : OffsetFacts) (d : CalendarDate) (a : Account) (x : Nat),
      c.owedToFederation = true → c.agreementBetweenParties = true →
        (offsetAllowed .healthLawSuffices c d a x ↔ offsetAllowed .lcfConditionsApply c d a x)) ∧
    (∀ (r : OffsetReading) (c : OffsetFacts) (d : CalendarDate) (a : Account) (x : Nat),
      d.key < financingStart.key → ¬ offsetAllowed r c d a x) ∧
    (MxLaw.Gen.L_ley_de_coordinacion_fiscal.law.articles.find? (·.key == "9")).map
      (fun u => (u.repealed, u.parrafos)) = some (false, 3) := by
  refine ⟨?_, ?_, ?_, by decide +kernel⟩
  · intro ⟨o, p, q, k⟩
    cases o <;> cases p <;> cases q <;> cases k <;> decide
  · intro ⟨o, p, q, k⟩ d a x ho hp
    simp only at ho hp
    subst ho hp
    simp [offsetAllowed, offsetAuthorized, lcfArt9Met]
  · intro r c d a x hd ⟨hf, _⟩
    simp only [inForce, startOf] at hf
    omega

/-- State of the LGS before the decree (edition 2026-01-15): Arts. 77 bis 12 and 77 bis 13 are live
    and Arts. 77 bis 35 K to M, which create the Consejo General de Coordinación, do not exist. -/
theorem lgs_anchors_before_decree :
    MxLaw.Gen.L_lgs.law.edition = "2026-01-15" ∧
    (["77-bis-6", "77-bis-12", "77-bis-13"].all fun k =>
      MxLaw.Gen.L_lgs.law.articles.any fun u => u.key == k && !u.repealed) = true ∧
    (["77-bis-35-k", "77-bis-35-l", "77-bis-35-m"].all fun k =>
      !(MxLaw.Gen.L_lgs.law.articles.any (·.key == k))) = true := by
  decide +kernel

end MxLaw.ImssBienestar2026
