/-!
# MxLaw.Kernel.Bitemporal: which text applied on a date, as known on another date

A small library with no statutory content. It answers questions with two dates:

- `effectiveOn`: the day whose law is asked for, for example the day of a conduct.
- `knownOn`: the day up to which gazettes, rulings and searches have been read.

The two differ whenever a decree has a *vacatio legis*, when a provision waits for implementing
rules, and when a court annuls a text with effects on the past.

## Contents
1. Staged commencement (`Commencement`, `TriggerRecord`, `Provision.phase`). A provision that waits
   for secondary rules is `awaitingTrigger` only if a search covering the date found no rules. With no
   evidence either way the answer is `undetermined`, and it is never `operative`.
2. Textual replay (`Act`, `applyAmendments`). Acts are applied to a list of clauses in the order of
   their effective date. An edit that does not fit the text (unknown clause, repeated identifier)
   gives `none`: no text is guessed.
3. Status of a unit (`UnitHistory.status`): prospective annulment, retrospective annulment, partial
   annulment, repeal and lack of evidence are different answers.

## What the general theorems say
- `no_hindsight`: an act that was not known yet does not change what was read on that day.
- `prospective_annulment_leaves_past`: such an annulment changes no date before it was known,
  whenever the question is asked.
- `retrospective_annulment_reaches_past`: the same past date has one text before the ruling is known
  and another one after it.
- `replay_independent_of_filing_order`: acts can be recorded in any order if no two of them share both
  dates.
- `operative_requires_evidence`: `operative` is backed by a recorded trigger or a fixed date.

## Limits
The module computes from the acts it is given. It does not know whether the list of acts is complete,
and it says nothing about *vigencia*. A judge may give a ruling effects that no date expresses.
-/

namespace MxLaw.Kernel.Bitemporal

/-- The two dates of a question. Days are `Nat` in any numbering that keeps their order: `yyyymmdd`
    keys or day ordinals. One history must use only one of them. -/
structure Query where
  effectiveOn : Nat
  knownOn : Nat
  deriving Repr, DecidableEq

/-! ## 1. Staged commencement -/

/-- What is recorded about the event that a provision waits for. -/
structure TriggerRecord where
  /-- Day on which the event took effect and day on which that was known. -/
  occurred : Option (Nat × Nat) := none
  /-- Last day covered by a search that did not find the event, and day of the search. -/
  absentThrough : Option (Nat × Nat) := none
  deriving Repr, DecidableEq

inductive TriggerReading where
  | met (day : Nat)
  | notMet
  | unknown
  deriving Repr, DecidableEq

def absenceReading (r : TriggerRecord) (q : Query) : TriggerReading :=
  match r.absentThrough with
  | some (through, known) =>
      if known ≤ q.knownOn ∧ q.effectiveOn ≤ through then .notMet else .unknown
  | none => .unknown

def TriggerRecord.read (r : TriggerRecord) (q : Query) : TriggerReading :=
  match r.occurred with
  | some (day, known) => if known ≤ q.knownOn then .met day else absenceReading r q
  | none => absenceReading r q

inductive Commencement where
  | fixed (start : Nat)
  /-- In force from `start`, operative when the trigger occurs and `graceDays` have run. With grace
      days, dates must be day ordinals. -/
  | onTrigger (start : Nat) (graceDays : Nat)
  deriving Repr, DecidableEq

structure Provision where
  publishedOn : Nat
  commencement : Commencement
  deriving Repr, DecidableEq

inductive Phase where
  | unpublished
  /-- Published, *vacatio legis* running. -/
  | notInForce
  /-- In force; a search covering the date found no trigger. -/
  | awaitingTrigger
  /-- In force; the trigger has occurred and an adaptation period is running. -/
  | grace
  | operative
  /-- In force; no evidence of the trigger or of its absence on that date. -/
  | undetermined
  deriving Repr, DecidableEq

def Provision.phase (p : Provision) (r : TriggerRecord) (q : Query) : Phase :=
  if q.knownOn < p.publishedOn then .unpublished
  else match p.commencement with
  | .fixed start => if q.effectiveOn < start then .notInForce else .operative
  | .onTrigger start graceDays =>
      if q.effectiveOn < start then .notInForce
      else match r.read q with
        | .met day =>
            if q.effectiveOn < day then .awaitingTrigger
            else if q.effectiveOn < day + graceDays then .grace
            else .operative
        | .notMet => .awaitingTrigger
        | .unknown => .undetermined

/-- **`operative` is never a default.** A provision that waits for a trigger is operative only if the
    trigger is recorded, was known on the day of the question, and its grace period has run. -/
theorem operative_requires_evidence (pub start grace : Nat) (r : TriggerRecord) (q : Query)
    (h : Provision.phase ⟨pub, .onTrigger start grace⟩ r q = .operative) :
    ∃ day known, r.occurred = some (day, known) ∧ known ≤ q.knownOn ∧
      start ≤ q.effectiveOn ∧ day + grace ≤ q.effectiveOn := by
  unfold Provision.phase at h
  split at h
  · cases h
  · simp only at h
    split at h
    · cases h
    · rename_i _ hstart
      cases hr : r.read q with
      | notMet => simp [hr] at h
      | unknown => simp [hr] at h
      | met day =>
        simp only [hr] at h
        split at h
        · cases h
        · split at h
          · cases h
          · rename_i hgrace
            unfold TriggerRecord.read at hr
            cases ho : r.occurred with
            | none =>
              simp only [ho, absenceReading] at hr
              split at hr <;> try split at hr
              all_goals cases hr
            | some pair =>
              obtain ⟨d, k⟩ := pair
              simp only [ho] at hr
              split at hr
              · rename_i hk
                cases hr
                exact ⟨_, k, rfl, hk, by omega, by omega⟩
              · unfold absenceReading at hr
                split at hr <;> try split at hr
                all_goals cases hr

/-- **No evidence is not evidence of absence.** Once the provision is in force and nothing is known
    about the trigger, the answer is `undetermined`: neither operative nor waiting. -/
theorem missing_evidence_is_undetermined (pub start grace : Nat) (r : TriggerRecord) (q : Query)
    (hpub : pub ≤ q.knownOn) (hstart : start ≤ q.effectiveOn) (hr : r.read q = .unknown) :
    Provision.phase ⟨pub, .onTrigger start grace⟩ r q = .undetermined := by
  have h1 : ¬ q.knownOn < pub := by omega
  have h2 : ¬ q.effectiveOn < start := by omega
  simp [Provision.phase, h1, h2, hr]

/-- **A search only speaks for the days it covered.** After the last day of the search, and while no
    trigger is known, the reading is `unknown`. -/
theorem search_expires (r : TriggerRecord) (q : Query) (through known : Nat)
    (ho : r.occurred = none) (ha : r.absentThrough = some (through, known)) :
    (r.read q = .notMet ↔ known ≤ q.knownOn ∧ q.effectiveOn ≤ through) ∧
    (through < q.effectiveOn → r.read q = .unknown) := by
  simp only [TriggerRecord.read, ho, absenceReading, ha]
  constructor
  · split <;> simp_all
  · intro h
    have : ¬ (known ≤ q.knownOn ∧ q.effectiveOn ≤ through) := by omega
    simp [this]

/-! ## 2. Dated textual replay -/

structure Clause where
  id : String
  text : String
  deriving Repr, DecidableEq

inductive Edit where
  | replace (id text : String)
  | strike (id : String)
  | insertAfter (id : String) (new : Clause)
  /-- Whole unit: repeal by the legislature or annulment by the court, according to the act. -/
  | endUnit
  deriving Repr, DecidableEq

inductive ActKind where
  | legislative
  | prospectiveAnnulment
  | retrospectiveAnnulment
  deriving Repr, DecidableEq

structure Act where
  source : String
  kind : ActKind
  effectiveOn : Nat
  knownOn : Nat
  edits : List Edit
  deriving Repr, DecidableEq

/-- The label of an annulment has to agree with its dates. -/
def Act.wellFormed (a : Act) : Bool :=
  match a.kind with
  | .legislative => true
  | .prospectiveAnnulment => decide (a.knownOn ≤ a.effectiveOn)
  | .retrospectiveAnnulment => decide (a.effectiveOn < a.knownOn)

/-- A clause together with the act that wrote its present words. -/
structure TrackedClause where
  id : String
  text : String
  writtenBy : String
  deriving Repr, DecidableEq

structure Removal where
  id : String
  source : String
  kind : ActKind
  deriving Repr, DecidableEq

structure TextState where
  clauses : List TrackedClause
  removed : List Removal := []
  ended : Option (String × ActKind) := none
  deriving Repr, DecidableEq

def TextState.has (s : TextState) (id : String) : Bool := s.clauses.any (·.id == id)

/-- One edit, or `none` if it does not fit the text it is applied to. -/
def applyEdit (a : Act) (s : TextState) (e : Edit) : Option TextState :=
  if s.ended.isSome then none
  else match e with
  | .replace id text =>
      if s.has id then
        some { s with clauses := s.clauses.map fun c =>
          if c.id == id then { c with text := text, writtenBy := a.source } else c }
      else none
  | .strike id =>
      if s.has id then
        some { s with
          clauses := s.clauses.filter (fun c => !(c.id == id))
          removed := s.removed ++ [⟨id, a.source, a.kind⟩] }
      else none
  | .insertAfter id new =>
      if s.has id && !s.has new.id then
        some { s with clauses := s.clauses.flatMap fun c =>
          if c.id == id then [c, ⟨new.id, new.text, a.source⟩] else [c] }
      else none
  | .endUnit => some { s with ended := some (a.source, a.kind) }

def applyAct (s : TextState) (a : Act) : Option TextState := a.edits.foldlM (applyEdit a) s

/-- Effective date first; between acts with the same effective date, the one known first. -/
def Act.before (a b : Act) : Bool :=
  decide (a.effectiveOn < b.effectiveOn) ||
    (a.effectiveOn == b.effectiveOn && decide (a.knownOn ≤ b.knownOn))

def insertAct (a : Act) : List Act → List Act
  | [] => [a]
  | b :: bs => if a.before b then a :: b :: bs else b :: insertAct a bs

def sortActs : List Act → List Act
  | [] => []
  | a :: as => insertAct a (sortActs as)

def Act.applies (q : Query) (a : Act) : Bool :=
  decide (a.effectiveOn ≤ q.effectiveOn) && decide (a.knownOn ≤ q.knownOn)

/-- Acts that count for a question, in the order in which they are applied. -/
def actsFor (acts : List Act) (q : Query) : List Act := sortActs (acts.filter (Act.applies q))

def baseState (source : String) (base : List Clause) : TextState :=
  { clauses := base.map fun c => ⟨c.id, c.text, source⟩ }

/-- Text of the unit for a question, or `none` if some act does not fit the text. -/
def applyAmendments (source : String) (base : List Clause) (acts : List Act) (q : Query) :
    Option TextState :=
  (actsFor acts q).foldlM applyAct (baseState source base)

/-- Pieces of text in order. Joining them gives the running text. -/
def TextState.pieces (s : TextState) : List String := s.clauses.map (·.text)

def TextState.render (s : TextState) : String := String.join s.pieces

/-- Act responsible for the present state of a clause: who wrote it, or who removed it. -/
def TextState.responsible (s : TextState) (id : String) : Option String :=
  match s.clauses.find? (·.id == id) with
  | some c => some c.writtenBy
  | none => (s.removed.find? (·.id == id)).map (·.source)

private theorem actsFor_skip (before after : List Act) (a : Act) (q : Query)
    (h : a.applies q = false) : actsFor (before ++ a :: after) q = actsFor (before ++ after) q := by
  simp [actsFor, List.filter_append, h]

/-- **No hindsight.** An act known only after the day of the question changes nothing in the answer,
    wherever it is in the list and even if its effects go back in time. -/
theorem no_hindsight (source : String) (base : List Clause) (before after : List Act) (a : Act)
    (q : Query) (h : q.knownOn < a.knownOn) :
    applyAmendments source base (before ++ a :: after) q =
      applyAmendments source base (before ++ after) q := by
  have : a.applies q = false := by
    simp only [Act.applies, Bool.and_eq_false_iff, decide_eq_false_iff_not]
    right; omega
  simp only [applyAmendments, actsFor_skip _ _ _ _ this]

/-- **An act does not reach dates before its effects begin**, however late the question is asked. -/
theorem not_effective_yet (source : String) (base : List Clause) (before after : List Act) (a : Act)
    (q : Query) (h : q.effectiveOn < a.effectiveOn) :
    applyAmendments source base (before ++ a :: after) q =
      applyAmendments source base (before ++ after) q := by
  have : a.applies q = false := by
    simp only [Act.applies, Bool.and_eq_false_iff, decide_eq_false_iff_not]
    left; omega
  simp only [applyAmendments, actsFor_skip _ _ _ _ this]

/-- **A prospective annulment leaves the past alone.** For every date before the ruling was known the
    text is the one without the ruling, whenever the question is asked. -/
theorem prospective_annulment_leaves_past (source : String) (base : List Clause)
    (before after : List Act) (a : Act) (q : Query) (hk : a.kind = .prospectiveAnnulment)
    (hw : a.wellFormed = true) (h : q.effectiveOn < a.knownOn) :
    applyAmendments source base (before ++ a :: after) q =
      applyAmendments source base (before ++ after) q := by
  have hle : a.knownOn ≤ a.effectiveOn := by simpa [Act.wellFormed, hk] using hw
  exact not_effective_yet source base before after a q (by omega)

private theorem mem_insertAct (a x : Act) : ∀ l : List Act, x ∈ insertAct a l ↔ x = a ∨ x ∈ l
  | [] => by simp [insertAct]
  | b :: bs => by
    unfold insertAct
    split
    · simp
    · simp only [List.mem_cons, mem_insertAct a x bs]
      constructor
      · rintro (h | h | h)
        · exact .inr (.inl h)
        · exact .inl h
        · exact .inr (.inr h)
      · rintro (h | h | h)
        · exact .inr (.inl h)
        · exact .inl h
        · exact .inr (.inr h)

private theorem mem_sortActs (x : Act) : ∀ l : List Act, x ∈ sortActs l ↔ x ∈ l
  | [] => by simp [sortActs]
  | a :: as => by simp [sortActs, mem_insertAct, mem_sortActs x as]

/-- **A retrospective annulment gives one past date two texts.** For a date between the start of its
    effects and the ruling, the ruling is ignored by whoever asks before knowing it, and it is one of
    the acts applied for whoever asks later. -/
theorem retrospective_annulment_reaches_past (source : String) (base : List Clause)
    (before after : List Act) (a : Act) (d : Nat) (hk : a.kind = .retrospectiveAnnulment)
    (hw : a.wellFormed = true) (hd : a.effectiveOn ≤ d) :
    a.effectiveOn < a.knownOn ∧
    (∀ k, k < a.knownOn →
      applyAmendments source base (before ++ a :: after) ⟨d, k⟩ =
        applyAmendments source base (before ++ after) ⟨d, k⟩) ∧
    (∀ k, a.knownOn ≤ k → a ∈ actsFor (before ++ a :: after) ⟨d, k⟩) := by
  refine ⟨by simpa [Act.wellFormed, hk] using hw, ?_, ?_⟩
  · intro k h
    exact no_hindsight source base before after a ⟨d, k⟩ h
  · intro k h
    simp [actsFor, mem_sortActs, Act.applies, hd, h]

private theorem insertAct_perm (a : Act) : ∀ l : List Act, (insertAct a l).Perm (a :: l)
  | [] => .refl _
  | b :: bs => by
    unfold insertAct
    split
    · exact .refl _
    · exact ((insertAct_perm a bs).cons b).trans (.swap a b bs)

private theorem sortActs_perm : ∀ l : List Act, (sortActs l).Perm l
  | [] => .refl _
  | a :: as => (insertAct_perm a (sortActs as)).trans ((sortActs_perm as).cons a)

private theorem before_total (a b : Act) (h : a.before b = false) : b.before a = true := by
  simp only [Act.before, Bool.or_eq_false_iff, Bool.and_eq_false_iff, decide_eq_false_iff_not,
    beq_eq_false_iff_ne, Bool.or_eq_true, decide_eq_true_eq, Bool.and_eq_true, beq_iff_eq] at *
  omega

private theorem before_trans (a b c : Act) (h1 : a.before b = true) (h2 : b.before c = true) :
    a.before c = true := by
  simp only [Act.before, Bool.or_eq_true, decide_eq_true_eq, Bool.and_eq_true, beq_iff_eq] at *
  omega

private theorem insertAct_sorted (a : Act) : ∀ l : List Act,
    l.Pairwise (fun x y => x.before y = true) →
      (insertAct a l).Pairwise (fun x y => x.before y = true)
  | [], _ => by simp [insertAct]
  | b :: bs, h => by
    obtain ⟨hb, hbs⟩ := List.pairwise_cons.mp h
    unfold insertAct
    split
    · rename_i hab
      refine List.pairwise_cons.mpr ⟨?_, h⟩
      intro x hx
      rcases List.mem_cons.mp hx with rfl | hx
      · exact hab
      · exact before_trans a b x hab (hb x hx)
    · rename_i hab
      refine List.pairwise_cons.mpr ⟨?_, insertAct_sorted a bs hbs⟩
      intro x hx
      rcases (mem_insertAct a x bs).mp hx with rfl | hx
      · exact before_total x b (by simpa using hab)
      · exact hb x hx

private theorem sortActs_sorted : ∀ l : List Act,
    (sortActs l).Pairwise (fun x y => x.before y = true)
  | [] => .nil
  | a :: as => insertAct_sorted a _ (sortActs_sorted as)

/-- **The order in which acts were filed does not matter**, provided that two different acts never
    share both dates. When they do, the text can depend on an order that the dates do not give, and
    the hypothesis has to be decided by a person. -/
theorem replay_independent_of_filing_order (source : String) (base : List Clause)
    (acts acts' : List Act) (q : Query) (hp : acts.Perm acts')
    (hd : ∀ a ∈ acts, ∀ b ∈ acts, a.effectiveOn = b.effectiveOn → a.knownOn = b.knownOn → a = b) :
    applyAmendments source base acts q = applyAmendments source base acts' q := by
  have hperm : (actsFor acts q).Perm (actsFor acts' q) :=
    (sortActs_perm _).trans ((hp.filter _).trans (sortActs_perm _).symm)
  have heq : actsFor acts q = actsFor acts' q := by
    refine List.Perm.eq_of_pairwise ?_ (sortActs_sorted _) (sortActs_sorted _) hperm
    intro a b ha hb hab hba
    have ha' : a ∈ acts := (List.mem_filter.mp ((mem_sortActs a _).mp ha)).1
    have hb' : b ∈ acts := hp.mem_iff.mpr (List.mem_filter.mp ((mem_sortActs b _).mp hb)).1
    simp only [Act.before, Bool.or_eq_true, decide_eq_true_eq, Bool.and_eq_true, beq_iff_eq]
      at hab hba
    exact hd a ha' b hb' (by omega) (by omega)
  simp only [applyAmendments, heq]

/-! ## 3. Status of a unit -/

structure UnitHistory where
  /-- Act that gave the oldest text on record. -/
  baseSource : String
  baseKnownOn : Nat
  /-- First day on which that text applied. Nothing is recorded about earlier days. -/
  baseEffectiveOn : Nat
  base : List Clause
  acts : List Act
  deriving Repr, DecidableEq

inductive Gap where
  | notPublishedYet
  | noEarlierText
  /-- Some act does not fit the text it amends. -/
  | conflictingRecord
  deriving Repr, DecidableEq

inductive Status where
  | inForce
  /-- Clauses struck by the court. The rest of the unit is in force. -/
  | partiallyAnnulled (clauses : List Removal)
  | annulledProspectively (source : String)
  | annulledRetrospectively (source : String)
  | repealed (source : String)
  | undetermined (why : Gap)
  deriving Repr, DecidableEq

def UnitHistory.gap (h : UnitHistory) (q : Query) : Option Gap :=
  if q.knownOn < h.baseKnownOn then some .notPublishedYet
  else if q.effectiveOn < h.baseEffectiveOn then some .noEarlierText
  else none

/-- Text for a question, or the reason why there is none. -/
def UnitHistory.textAt (h : UnitHistory) (q : Query) : Except Gap TextState :=
  match h.gap q with
  | some g => .error g
  | none =>
    match applyAmendments h.baseSource h.base h.acts q with
    | some s => .ok s
    | none => .error .conflictingRecord

def TextState.status (s : TextState) : Status :=
  match s.ended with
  | some (src, .legislative) => .repealed src
  | some (src, .prospectiveAnnulment) => .annulledProspectively src
  | some (src, .retrospectiveAnnulment) => .annulledRetrospectively src
  | none =>
    match s.removed.filter (fun r => r.kind != .legislative) with
    | [] => .inForce
    | rs => .partiallyAnnulled rs

def UnitHistory.status (h : UnitHistory) (q : Query) : Status :=
  match h.textAt q with
  | .ok s => s.status
  | .error g => .undetermined g

/-- **No text, no status.** Before the oldest text on record, or before it was published, the kernel
    answers `undetermined`, whatever acts are listed. -/
theorem undetermined_without_text (h : UnitHistory) (q : Query)
    (hq : q.knownOn < h.baseKnownOn ∨ q.effectiveOn < h.baseEffectiveOn) :
    h.status q = .undetermined .notPublishedYet ∨ h.status q = .undetermined .noEarlierText := by
  unfold UnitHistory.status UnitHistory.textAt UnitHistory.gap
  by_cases h1 : q.knownOn < h.baseKnownOn
  · simp [h1]
  · have h2 : q.effectiveOn < h.baseEffectiveOn := by omega
    simp [h1, h2]

/-- **The five endings are told apart.** A unit struck as a whole by the legislature, by a prospective
    ruling or by a retrospective one gets three different answers, and none of them is the answer to
    a partial annulment or to a gap. -/
theorem whole_unit_endings_are_distinct (s : TextState) (src : String) :
    ({ s with ended := some (src, .legislative) }).status = .repealed src ∧
    ({ s with ended := some (src, .prospectiveAnnulment) }).status = .annulledProspectively src ∧
    ({ s with ended := some (src, .retrospectiveAnnulment) }).status =
      .annulledRetrospectively src ∧
    (∀ r : List Removal, ({ s with ended := some (src, .legislative) }).status ≠
      .partiallyAnnulled r) := by
  refine ⟨rfl, rfl, rfl, ?_⟩
  intro r h
  cases h

end MxLaw.Kernel.Bitemporal
