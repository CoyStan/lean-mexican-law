/-!
# MxLaw.Kernel.Defeasible: rules with exceptions and priorities

A small library with no statutory content. A question has one answer of type `C`, several rules
propose answers, and priorities decide between them. If they cannot decide, the result says so.

## Pieces
- `Authority` and `Authority.above`: a partial order of sources. Federal statutes and state codes are
  incomparable, because the Constitution separates them by competence (CPEUM Art. 124) and not by
  rank.
- `Rule F C`: conditions and exceptions are factual (`F`), the conclusion is normative (`C`). Facts
  come from outside, as a function `F → Bool`. No rule can add a fact.
- `beats`: *lex superior*, then *lex specialis*, then *lex posterior*. The last two apply only between
  sources of the same kind. *Lex specialis* has to be declared in the rule, and it is a reading of
  the texts. *Lex posterior* needs both dates.
- `resolve`: `decided c` if all the undefeated rules agree on `c`; `escalationNeeded` if they disagree
  or defeat each other in a circle; `noRule` if none applies.

## What the general theorems say
- `resolve_decided_iff`, `resolve_order_irrelevant`: the answer is unique and does not depend on the
  order in which the rules are listed.
- `superior_defeats`: a rule in conflict with an applicable superior one never supports the answer.
- `prevailing_rule_decides`: a rule that beats every applicable rival gives the answer.
- `undefeated_monotone`, `decided_monotone`: adding rules that defeat nothing relevant keeps the
  answer.
- `incomparable_conflict_escalates`: two applicable rules in conflict whose sources are incomparable
  always give `escalationNeeded`.

## Limits
- The rank of human-rights treaties is a modelling choice. `cpeum` is placed above
  `tratadoDerechosHumanos`, following the rule that an express constitutional restriction prevails
  (SCJN, contradicción de tesis 293/2011). In every other respect that decision treats both as one
  parameter of validity, which a strict order does not express.
- A specialis rule of lower rank never beats a superior one here.
- Conflict means a different answer to the same question. Rules that add up (cumulative duties) must
  be modelled as different questions.
-/

namespace MxLaw.Kernel.Defeasible

/-! ## 1. Sources and their partial order -/

inductive Authority where
  | cpeum
  | tratadoDerechosHumanos
  | leyFederal
  | codigoEstatal
  | reglamentoFederal
  | reglamentoEstatal
  deriving Repr, DecidableEq

/-- `a.above b`: `a` prevails over `b` by rank. -/
def Authority.above : Authority → Authority → Bool
  | .cpeum, .cpeum => false
  | .cpeum, _ => true
  | .tratadoDerechosHumanos, .cpeum | .tratadoDerechosHumanos, .tratadoDerechosHumanos => false
  | .tratadoDerechosHumanos, _ => true
  | .leyFederal, .reglamentoFederal => true
  | .codigoEstatal, .reglamentoEstatal => true
  | _, _ => false

def Authority.incomparable (a b : Authority) : Bool := a != b && !a.above b && !b.above a

/-- `above` is a strict partial order. -/
theorem above_strict_partial_order :
    (∀ a : Authority, a.above a = false) ∧
    (∀ a b : Authority, a.above b = true → b.above a = false) ∧
    (∀ a b c : Authority, a.above b = true → b.above c = true → a.above c = true) := by
  refine ⟨?_, ?_, ?_⟩
  · intro a; cases a <;> rfl
  · intro a b; cases a <;> cases b <;> decide
  · intro a b c; cases a <;> cases b <;> cases c <;> decide

/-- **The order is partial.** A federal statute and a state code are incomparable, and so are each of
    them and the regulations of the other level. The Constitution is above every other source. -/
theorem hierarchy_is_partial :
    Authority.incomparable .leyFederal .codigoEstatal = true ∧
    Authority.incomparable .leyFederal .reglamentoEstatal = true ∧
    Authority.incomparable .codigoEstatal .reglamentoFederal = true ∧
    Authority.incomparable .reglamentoFederal .reglamentoEstatal = true ∧
    (∀ a : Authority, a ≠ .cpeum → Authority.above .cpeum a = true) := by
  refine ⟨rfl, rfl, rfl, rfl, ?_⟩
  intro a; cases a <;> simp [Authority.above]

/-! ## 2. Rules and priorities -/

structure Rule (F C : Type) where
  id : String
  authority : Authority
  /-- Date of publication, in any numbering that keeps the order. `none` if it is not on record. -/
  enacted : Option Nat := none
  /-- Facts that must hold. -/
  conditions : List F
  /-- Facts that take the case out of the rule. -/
  exceptions : List F := []
  /-- Ids of the rules to which this one is read as the special rule. -/
  specialTo : List String := []
  conclusion : C

variable {F C : Type} [DecidableEq C]

def Rule.applies (facts : F → Bool) (r : Rule F C) : Bool :=
  r.conditions.all facts && !r.exceptions.any facts

def conflict (r s : Rule F C) : Bool := decide (r.conclusion ≠ s.conclusion)

inductive Ground where
  | lexSuperior
  | lexSpecialis
  | lexPosterior
  deriving Repr, DecidableEq

def later : Option Nat → Option Nat → Bool
  | some m, some n => decide (n < m)
  | _, _ => false

/-- Why `r` prevails over `s`, if it does. -/
def priority (r s : Rule F C) : Option Ground :=
  if r.authority.above s.authority then some .lexSuperior
  else if r.authority = s.authority then
    let rs := r.specialTo.contains s.id
    let sr := s.specialTo.contains r.id
    if rs && !sr then some .lexSpecialis
    else if !rs && !sr && later r.enacted s.enacted then some .lexPosterior
    else none
  else none

def beats (r s : Rule F C) : Bool := (priority r s).isSome

omit [DecidableEq C] in
/-- **Priority never runs both ways.** -/
theorem beats_asymm (r s : Rule F C) (h : beats r s = true) : beats s r = false := by
  have hs := above_strict_partial_order.2.1 r.authority s.authority
  unfold beats priority at *
  by_cases h1 : r.authority.above s.authority = true
  · have h2 := hs h1
    have h3 : ¬ s.authority = r.authority := by
      intro he
      rw [he, above_strict_partial_order.1] at h1
      cases h1
    simp [h2, h3]
  · by_cases h2 : r.authority = s.authority
    · simp only [h2, above_strict_partial_order.1, Bool.false_eq_true, ↓reduceIte] at h ⊢
      cases ha : r.specialTo.contains s.id <;> cases hb : s.specialTo.contains r.id <;>
        simp_all
      cases hr : r.enacted <;> cases ht : s.enacted <;> simp_all [later]
      omega
    · simp [h1, h2] at h

/-! ## 3. Resolution -/

def defeated (facts : F → Bool) (rules : List (Rule F C)) (r : Rule F C) : Bool :=
  rules.any fun s => s.applies facts && conflict s r && beats s r

def undefeated (facts : F → Bool) (rules : List (Rule F C)) : List (Rule F C) :=
  rules.filter fun r => r.applies facts && !defeated facts rules r

inductive Resolution (C : Type) where
  | noRule
  | decided (c : C)
  /-- The rules that apply disagree and no priority settles it. The answer belongs to a person. -/
  | escalationNeeded
  deriving Repr, DecidableEq

def resolve (facts : F → Bool) (rules : List (Rule F C)) : Resolution C :=
  match undefeated facts rules with
  | [] => if rules.any (Rule.applies facts) then .escalationNeeded else .noRule
  | r :: rs =>
    if rs.all (fun s => decide (s.conclusion = r.conclusion)) then .decided r.conclusion
    else .escalationNeeded

theorem mem_undefeated (facts : F → Bool) (rules : List (Rule F C)) (r : Rule F C) :
    r ∈ undefeated facts rules ↔
      r ∈ rules ∧ r.applies facts = true ∧
        ∀ s ∈ rules, s.applies facts = true → conflict s r = true → beats s r = false := by
  simp only [undefeated, defeated, List.mem_filter, Bool.and_eq_true, Bool.not_eq_true',
    List.any_eq_false, not_and, Bool.not_eq_true]
  constructor
  · rintro ⟨h1, h2, h3⟩
    exact ⟨h1, h2, fun s hs ha hc => h3 s hs ⟨ha, hc⟩⟩
  · rintro ⟨h1, h2, h3⟩
    exact ⟨h1, h2, fun s hs hac => h3 s hs hac.1 hac.2⟩

/-- **What `decided` means.** Some undefeated rule supports the answer and no undefeated rule
    supports another one. -/
theorem resolve_decided_iff (facts : F → Bool) (rules : List (Rule F C)) (c : C) :
    resolve facts rules = .decided c ↔
      (∃ r, r ∈ undefeated facts rules) ∧ ∀ r ∈ undefeated facts rules, r.conclusion = c := by
  unfold resolve
  cases h : undefeated facts rules with
  | nil => simp only [List.not_mem_nil, exists_false, false_and, iff_false]; split <;> simp
  | cons r rs =>
    simp only [List.all_eq_true, decide_eq_true_eq]
    constructor
    · intro hd
      split at hd
      · rename_i hall
        simp only [Resolution.decided.injEq] at hd
        refine ⟨⟨r, List.mem_cons_self ..⟩, ?_⟩
        intro s hs
        rcases List.mem_cons.mp hs with rfl | hs
        · exact hd
        · exact (hall s hs).trans hd
      · cases hd
    · rintro ⟨_, hall⟩
      have hr := hall r (List.mem_cons_self ..)
      have hrs : ∀ s ∈ rs, s.conclusion = r.conclusion := fun s hs =>
        (hall s (List.mem_cons_of_mem _ hs)).trans hr.symm
      rw [ite_eq_left hrs, hr]

/-- `noRule` is only given when no rule applies. A circle of defeats is not hidden there. -/
theorem resolve_noRule_iff (facts : F → Bool) (rules : List (Rule F C)) :
    resolve facts rules = .noRule ↔ ∀ r ∈ rules, r.applies facts = false := by
  unfold resolve
  cases h : undefeated facts rules with
  | nil =>
    simp only [List.any_eq_true]
    split
    · rename_i hx
      obtain ⟨r, hr, ha⟩ := hx
      simp only [reduceCtorEq, false_iff]
      intro hall
      simp [hall r hr] at ha
    · rename_i hx
      simp only [true_iff]
      intro r hr
      cases ha : r.applies facts with
      | false => rfl
      | true => exact absurd ⟨r, hr, ha⟩ hx
  | cons r rs =>
    have hr := (mem_undefeated facts rules r).mp (h ▸ List.mem_cons_self ..)
    dsimp only
    constructor
    · intro hd; split at hd <;> cases hd
    · intro hall; simp [hall r hr.1] at hr

/-- **One answer, whatever the order of the list.** -/
theorem resolve_order_irrelevant (facts : F → Bool) (rules rules' : List (Rule F C))
    (hp : rules.Perm rules') : resolve facts rules = resolve facts rules' := by
  have hu : ∀ r, r ∈ undefeated facts rules ↔ r ∈ undefeated facts rules' := by
    intro r
    simp only [mem_undefeated, hp.mem_iff]
  cases h : resolve facts rules with
  | decided c =>
    refine ((resolve_decided_iff facts rules' c).mpr ?_).symm
    obtain ⟨⟨r, hr⟩, hall⟩ := (resolve_decided_iff facts rules c).mp h
    exact ⟨⟨r, (hu r).mp hr⟩, fun s hs => hall s ((hu s).mpr hs)⟩
  | noRule =>
    refine ((resolve_noRule_iff facts rules').mpr ?_).symm
    exact fun r hr => (resolve_noRule_iff facts rules).mp h r (hp.mem_iff.mpr hr)
  | escalationNeeded =>
    cases h' : resolve facts rules' with
    | escalationNeeded => rfl
    | decided c =>
      obtain ⟨⟨r, hr⟩, hall⟩ := (resolve_decided_iff facts rules' c).mp h'
      have := (resolve_decided_iff facts rules c).mpr
        ⟨⟨r, (hu r).mpr hr⟩, fun s hs => hall s ((hu s).mp hs)⟩
      rw [h] at this; cases this
    | noRule =>
      have := (resolve_noRule_iff facts rules).mpr
        fun r hr => (resolve_noRule_iff facts rules').mp h' r (hp.mem_iff.mp hr)
      rw [h] at this; cases this

/-- **Soundness of priority.** If an applicable rule beats another one in conflict with it, the second
    is not among the rules that support the answer. In particular for a source of higher rank. -/
theorem defeated_never_supports (facts : F → Bool) (rules : List (Rule F C)) (r s : Rule F C)
    (hs : s ∈ rules) (ha : s.applies facts = true) (hc : conflict s r = true)
    (hb : beats s r = true) : r ∉ undefeated facts rules := by
  intro hr
  have := ((mem_undefeated facts rules r).mp hr).2.2 s hs ha hc
  rw [hb] at this; cases this

theorem superior_defeats (facts : F → Bool) (rules : List (Rule F C)) (r s : Rule F C)
    (hs : s ∈ rules) (ha : s.applies facts = true) (hc : conflict s r = true)
    (hsup : s.authority.above r.authority = true) : r ∉ undefeated facts rules :=
  defeated_never_supports facts rules r s hs ha hc (by simp [beats, priority, hsup])

/-- **A rule that beats all its rivals decides.** It is enough that an applicable rule beats every
    applicable rule with another conclusion. This is the usual way to use the kernel. -/
theorem prevailing_rule_decides (facts : F → Bool) (rules : List (Rule F C)) (t : Rule F C)
    (ht : t ∈ rules) (ha : t.applies facts = true)
    (hb : ∀ s ∈ rules, s.applies facts = true → t.conclusion ≠ s.conclusion → beats t s = true) :
    resolve facts rules = .decided t.conclusion := by
  refine (resolve_decided_iff facts rules _).mpr ⟨⟨t, ?_⟩, ?_⟩
  · refine (mem_undefeated facts rules t).mpr ⟨ht, ha, ?_⟩
    intro s hs hsa hc
    exact beats_asymm t s (hb s hs hsa fun he => by simp [conflict, he] at hc)
  · intro s hs
    obtain ⟨h1, h2, h3⟩ := (mem_undefeated facts rules s).mp hs
    by_cases he : t.conclusion = s.conclusion
    · exact he.symm
    · have := h3 t ht ha (by simpa [conflict] using he)
      rw [hb s h1 h2 he] at this; cases this

/-- **An undefeated rule stays undefeated** when a rule that does not apply to the facts, does not
    conflict with it or does not beat it is added. -/
theorem undefeated_monotone (facts : F → Bool) (rules : List (Rule F C)) (r new : Rule F C)
    (hr : r ∈ undefeated facts rules)
    (hnew : new.applies facts = false ∨ conflict new r = false ∨ beats new r = false) :
    r ∈ undefeated facts (new :: rules) := by
  obtain ⟨h1, h2, h3⟩ := (mem_undefeated facts rules r).mp hr
  refine (mem_undefeated facts _ r).mpr ⟨List.mem_cons_of_mem _ h1, h2, ?_⟩
  intro s hs ha hc
  rcases List.mem_cons.mp hs with rfl | hs
  · rcases hnew with h | h | h
    · rw [h] at ha; cases ha
    · rw [h] at hc; cases hc
    · exact h
  · exact h3 s hs ha hc

/-- **A decided answer survives** the addition of a rule that does not apply, or that reaches the same
    conclusion. -/
theorem decided_monotone (facts : F → Bool) (rules : List (Rule F C)) (new : Rule F C) (c : C)
    (h : resolve facts rules = .decided c)
    (hnew : new.applies facts = false ∨ new.conclusion = c) :
    resolve facts (new :: rules) = .decided c := by
  obtain ⟨⟨r, hr⟩, hall⟩ := (resolve_decided_iff facts rules c).mp h
  refine (resolve_decided_iff facts _ c).mpr ⟨⟨r, undefeated_monotone facts rules r new hr ?_⟩, ?_⟩
  · rcases hnew with h | h
    · exact .inl h
    · exact .inr (.inl (by simp [conflict, h, hall r hr]))
  · intro s hs
    obtain ⟨h1, h2, h3⟩ := (mem_undefeated facts _ s).mp hs
    rcases List.mem_cons.mp h1 with rfl | h1
    · rcases hnew with h | h
      · rw [h] at h2; cases h2
      · exact h
    · exact hall s ((mem_undefeated facts rules s).mpr
        ⟨h1, h2, fun t ht => h3 t (List.mem_cons_of_mem _ ht)⟩)

/-- A rule that does not apply can be removed from the list. -/
theorem inapplicable_rule_irrelevant (facts : F → Bool) (rules : List (Rule F C)) (new : Rule F C)
    (h : new.applies facts = false) : resolve facts (new :: rules) = resolve facts rules := by
  have hu : undefeated facts (new :: rules) = undefeated facts rules := by
    simp [undefeated, defeated, h]
  simp [resolve, hu, h]

/-- **Ambiguity is kept.** Two undefeated rules with different answers give `escalationNeeded`. -/
theorem ambiguity_preserved (facts : F → Bool) (rules : List (Rule F C)) (r s : Rule F C)
    (hr : r ∈ undefeated facts rules) (hs : s ∈ undefeated facts rules)
    (hc : r.conclusion ≠ s.conclusion) : resolve facts rules = .escalationNeeded := by
  cases h : resolve facts rules with
  | escalationNeeded => rfl
  | decided c =>
    have := ((resolve_decided_iff facts rules c).mp h).2
    exact absurd ((this r hr).trans (this s hs).symm) hc
  | noRule =>
    have := (resolve_noRule_iff facts rules).mp h r ((mem_undefeated facts rules r).mp hr).1
    rw [((mem_undefeated facts rules r).mp hr).2.1] at this; cases this

/-- **Incomparable sources never produce a silent winner.** Two applicable rules in conflict, one of
    each source, give `escalationNeeded`, whatever their dates and declarations of speciality. -/
theorem incomparable_conflict_escalates (facts : F → Bool) (r s : Rule F C)
    (hr : r.applies facts = true) (hs : s.applies facts = true)
    (hc : r.conclusion ≠ s.conclusion)
    (hi : r.authority.incomparable s.authority = true) :
    resolve facts [r, s] = .escalationNeeded := by
  simp only [Authority.incomparable, Bool.and_eq_true, bne_iff_ne, ne_eq, Bool.not_eq_true'] at hi
  obtain ⟨⟨hne, h1⟩, h2⟩ := hi
  have hself : ∀ t : Rule F C, conflict t t = false := fun t => by simp [conflict]
  have b1 : beats r s = false := by simp [beats, priority, h1, hne]
  have b2 : beats s r = false := by simp [beats, priority, h2, Ne.symm hne]
  refine ambiguity_preserved facts [r, s] r s ?_ ?_ hc
  · refine (mem_undefeated facts _ r).mpr ⟨by simp, hr, ?_⟩
    intro t ht _ hct
    simp only [List.mem_cons, List.not_mem_nil, or_false] at ht
    rcases ht with rfl | rfl
    · rw [hself] at hct; cases hct
    · exact b2
  · refine (mem_undefeated facts _ s).mpr ⟨by simp, hs, ?_⟩
    intro t ht _ hct
    simp only [List.mem_cons, List.not_mem_nil, or_false] at ht
    rcases ht with rfl | rfl
    · exact b1
    · rw [hself] at hct; cases hct

end MxLaw.Kernel.Defeasible
