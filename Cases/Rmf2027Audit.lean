/-!
# RMF 2027, comparisons of the printed conditions

See reviews/cases/rmf_2027_audit.json. These are projections of the cited clauses.
An option is evaluated only for its stated population, assuming the other requirements.
A difference does not decide which instrument governs, whether a procedure is available,
or what a taxpayer owes. All deadlines here are nominal, before holiday adjustments.
-/
namespace Cases.Rmf2027Audit

/-- All relevant changes are at month boundaries. The last month includes its last day.
Month zero is January of year zero. -/
def jan (year : Nat) := 12 * year
def rmf (m : Nat) : Prop := jan 2027 ≤ m ∧ m < jan 2028
def lif (m : Nat) (isXIX : Bool := false) : Prop :=
  jan 2027 + (if isXIX then 6 else 0) ≤ m ∧ m < jan 2028
def reform (m : Nat) : Prop := jan 2027 ≤ m

/-- The continuing editions are an explicit assumption, not a forecast of later reforms.
May is the first full month after the April 9 CFF edition. We assume that edition
continues without superseding changes. LIF 25 XIX is outside this comparison. -/
def cffEdition (m : Nat) : Prop := jan 2026 + 4 ≤ m

structure Period where
  month : Nat
  inYear : rmf month

theorem coexistence (m : Nat) :
    (rmf m ∧ lif m ∧ reform m ∧ cffEdition m) ↔ jan 2027 ≤ m ∧ m ≤ jan 2027 + 11 := by
  simp [rmf, lif, reform, cffEdition, jan]
  <;> omega

/-- PM RESICO outside liquidation. Isolate the deduction term before tax, credits
and other common adjustments. Compare a quarter end after the first quarter. -/
def art211 (income prior quarter : Nat) : Int :=
  (income : Int) - (prior + quarter : Nat)
def rule36 (income quarter : Nat) : Int := (income : Int) - quarter

theorem rmf_3_13_36_deduction_gap (p : Period) (income prior quarter : Nat)
    (close : p.month ∈ [jan 2027 + 5, jan 2027 + 8, jan 2027 + 11])
    (positive : 0 < prior) :
    reform p.month ∧
    rule36 income quarter - art211 income prior quarter = (prior : Int) ∧
    art211 income prior quarter < rule36 income quarter := by
  have active : reform p.month := by
    simp [jan] at close
    unfold reform jan
    omega
  refine ⟨active, ?_⟩
  unfold rule36 art211
  omega

/-- Application month versus month the payment was due, not the accrual month.
The RMF window reads "seis meses anteriores" as the six preceding calendar months. -/
def rule37 (p : Period) (due count : Nat) : Prop :=
  due ≤ p.month ∧ (jan 2027 ≤ due ∨ p.month - due ≤ 6) ∧ 1 ≤ count ∧ count ≤ 12

def barred66a (p : Period) (due : Nat) (socialSecurity : Bool) : Prop :=
  socialSecurity = false ∧ ((jan 2027 ≤ due ∧ due < jan 2028) ∨
    (due < p.month ∧ p.month ≤ due + 6))

/-- PF with outstanding own ISR who files the missing returns and follows 171/CFF.
The bar is for ordinary authorization. No identity of procedures is assumed. -/
theorem rmf_3_13_37_collides_cff_66a_vi_a (p : Period) (due : Nat) (past : due ≤ p.month) :
    (∀ n, 1 ≤ n → n ≤ 12 → rule37 p due n) ↔ barred66a p due false := by
  have h := p.inYear
  unfold rmf at h
  unfold rule37 barred66a
  constructor
  · intro all
    have one := all 1 (by decide) (by decide)
    exact ⟨rfl, by omega⟩
  · intro bar n low high
    exact ⟨past, by omega, low, high⟩

/-- Cross-references to 66-A VI a are scoped. A request on form 171 alone
does not establish either the unshifted-tax facts or a joint fine request. -/
def generalBars (p : Period) (due : Nat) (unshifted jointFine : Bool) :=
  (barred66a p due false ∧ unshifted = true) ∨
  (barred66a p due false ∧ jointFine = true)

theorem rmf_2_14_scoped_bars (p : Period) (due : Nat)
    (recent : barred66a p due false) :
    generalBars p due true false ∧ generalBars p due false true ∧
    ¬ generalBars p due false false := by simp [generalBars, recent]

/-- The month of a filing is one greater than the month of the activity.
January of the next year stays distinct from January of this year. -/
def ivaDeadlines := (List.range 12).map fun i => (jan 2027 + i + 1, 17)
def isrDeadlines := [jan 2027 + 3, jan 2027 + 6, jan 2027 + 9, jan 2028].map
  fun m => (m, 17)

/-- Full-year PF or non-liquidating PM electing both options, if combined.
Only the four quarterly ISR filings are matched, not actual portal functionality. -/
theorem rmf_3_13_38_vs_3_13_35_intervening_months :
    ((ivaDeadlines.filter fun d => !isrDeadlines.contains d).map
      fun d => d.1 - jan 2027) = [1, 2, 4, 5, 7, 8, 10, 11] ∧
    ivaDeadlines.filter (fun d => isrDeadlines.contains d) = isrDeadlines := by decide

/-- The special cancellation condition concerns global CFDIs for the general public.
Use only dates inside 2027, even though the printed outer limit is April 2028. -/
def globalWindow (issued cancelled : Nat) := issued ≤ cancelled ∧ cancelled < jan 2028 + 4
def sameMonth (issued cancelled : Nat) := cancelled = issued

theorem rmf_3_13_29_global_cfdi (issued cancelled : Period)
    (later : issued.month < cancelled.month) :
    globalWindow issued.month cancelled.month ∧ ¬ sameMonth issued.month cancelled.month := by
  have h := cancelled.inYear.2
  unfold globalWindow sameMonth
  omega

/-- Distinguish keeping accounts, a transaction record, supporting documents,
monthly upload and DIOT. No implication from a single entry to full books. -/
inductive Task where
  | books | entry | documents | upload | diot
  deriving DecidableEq

def lifRelief (individual : Bool) : List Task := if individual then [.books] else []
def rule39Tasks : List Task := [.entry, .documents]
def rule17Relief : List Task := [.upload, .diot]

theorem rmf_3_13_39_vs_lif_25_xviii_accounting :
    Task.books ∈ lifRelief true ∧ Task.books ∉ lifRelief false ∧
    Task.entry ∈ rule39Tasks ∧ Task.documents ∈ rule39Tasks ∧
    (rule39Tasks.filter fun t => (lifRelief true ++ rule17Relief).contains t) = [] := by
  decide

/-- LIF transitory XXI, third paragraph III. Only requests, never grants. -/
inductive Debt where
  | own | withheld | transferred | collected
  deriving DecidableEq

def rule929 (n : Nat) : List Debt :=
  if 1 ≤ n ∧ n ≤ 6 then [.own, .withheld, .transferred] else []
def excludedC : List Debt := [.withheld, .transferred, .collected]

theorem rmf_9_2_9_request_overlap (n : Nat) (lo : 1 ≤ n) (hi : n ≤ 6) :
    ((rule929 n).filter fun d => excludedC.contains d) = [.withheld, .transferred] ∧
    rule929 7 = [] := by
  simp [rule929, lo, hi, excludedC]
  <;> decide

/-- Same day next month, if it exists. Compare only when the FCF amount
and date of availability are the same in both readings. -/
theorem rmf_9_2_9_first_deadline (monthLength day : Nat)
    (length : 28 ≤ monthLength) (valid : day ≤ monthLength) :
    (monthLength - day) + day > 15 := by omega

/-- A member of a Título III entity, on the membership ground alone. -/
def memberBar (member related : Bool) := member || related
def exceptionI (member receivesSurplus documented : Bool) :=
  member && !receivesSurplus && documented

theorem rmf_3_13_9_membership (surplus filed : Bool) :
    (memberBar true false && exceptionI true surplus filed) = true ↔
      surplus = false ∧ filed = true := by cases surplus <;> cases filed <;> decide

/-- Monthly final payments. Project the waiver on each income component,
leaving unrelated annual filing duties outside its scope. -/
inductive Income where
  | resico | other
  deriving DecidableEq

def annualScope (xs : List Income) := xs.filter fun x => x != .resico

theorem rmf_3_13_7_annual_scope (xs : List Income) :
    Income.resico ∉ annualScope xs ∧ (Income.other ∈ annualScope xs ↔ Income.other ∈ xs) := by
  simp [annualScope]

/-- LIF 25 XV covers non-therapeutic other nicotine products throughout 2027.
Transitory XXVIII separately allows six months of movement of pre-July stock. -/
def codeStart := jan 2027 + 6
def oldStock (made sold : Nat) :=
  made < codeStart ∧ codeStart ≤ sold ∧ sold < codeStart + 6

theorem transitory_28_nicotine (made sold : Period) (second : codeStart ≤ sold.month) :
    (lif made.month ∧ oldStock made.month sold.month) ↔ made.month < jan 2027 + 6 := by
  have a := made.inYear
  have b := sold.inYear
  unfold rmf jan at a b
  unfold codeStart jan at second
  simp [lif, oldStock, codeStart, jan]
  <;> omega

/-- Both RESICO and the separate individual facility waive upload and DIOT.
For a continuing non-RESICO individual in the specified sections the limit is inclusive. -/
def uploadRelief (resico : Bool) (priorPesos : Nat) : List Task :=
  if resico || decide (priorPesos ≤ 4000000) then rule17Relief else []

theorem rmf_2_8_1_17_reporting (income : Nat) :
    (Task.diot ∈ uploadRelief false income ↔ income ≤ 4000000) ∧
    Task.upload ∈ uploadRelief true income ∧ Task.books ∉ uploadRelief true income := by
  simp [uploadRelief, rule17Relief]
  <;> split <;> simp_all

/-- Nominal two-month deadline following an RFC notice, compared with the
first month after the end of 2027. No assertion about renewal of the RMF. -/
theorem transitory_18_credentials (notice : Period) :
    (notice.month + 2 < jan 2028 ↔ notice.month < jan 2027 + 10) ∧
    notice.month < jan 2028 := by
  have h := notice.inYear.2
  unfold jan at *
  omega

/-- Platform depositing in a foreign account. The same withholding can coexist
with two different documentation states. -/
structure Deposit where
  vat : Nat
  foreignAccount : Bool
  accountDeclared : Bool
  countryDeclared : Bool

def retainedIXc (d : Deposit) := if d.foreignAccount then d.vat else 0
def statement (d : Deposit) := d.accountDeclared && d.countryDeclared

theorem rmf_12_2_10_foreign_deposit (vat : Nat) (h : 0 < vat) :
    let a : Deposit := ⟨vat, true, true, false⟩
    let b := {a with countryDeclared := true}
    retainedIXc a = retainedIXc b ∧ 0 < retainedIXc a ∧
    statement a = false ∧ statement b = true := by exact ⟨rfl, h, rfl, rfl⟩

def payrollDays (n : Nat) :=
  if n = 0 then 0 else if n ≤ 50 then 3 else if n ≤ 100 then 5 else if n ≤ 300 then 7
  else if n ≤ 500 then 9 else 11

/-- Elapsed business days after payment. The deemed issue date remains payment day. -/
theorem rmf_2_7_5_1_payroll (staff : Nat) (positive : 0 < staff) :
    (∀ delta : Nat, 1 ≤ delta → delta ≤ 3 → delta ≤ payrollDays staff ∧ delta ≠ 0) ∧
    (payrollDays staff = 11 ↔ 500 < staff) := by
  unfold payrollDays
  constructor
  · intro delta lo hi
    repeat' first | split | omega
  · repeat' first | split | omega

/-- Withholding rate in basis points for a PM paying a qualifying primary producer.
The CFDI legend and exemption are separate conditions. -/
def agroRate (exempt legend : Bool) := if exempt && legend then 0 else 125

theorem rmf_3_13_26_withholding (exempt legend : Bool) :
    (agroRate exempt legend < 125 ↔ exempt = true ∧ legend = true) ∧
    agroRate exempt false = 125 := by cases exempt <;> cases legend <;> decide

/-- Only the four LISR targets named by Annex 5 in CFF 84 IV c. -/
def donorRefs := [79, 82, 83, 84]
def repealedDonorRefs := [84]

theorem annex_5_donations :
    donorRefs.filter (fun n => repealedDonorRefs.contains n) = [84] ∧
    donorRefs.filter (fun n => !repealedDonorRefs.contains n) = [79, 82, 83] := by decide

inductive Code where
  | cff | lisr
  deriving DecidableEq

/-- Project on the three disputed numbers. The single printed label scopes
over the comma-separated footer until the next instrument. -/
def disputed := ["49-bis", "69-b", "69-b-bis"]
def indexed : List (Code × String) :=
  [(.cff, "49-bis"), (.cff, "69-b"), (.cff, "69-b-bis"), (.lisr, "27")]
def resolves (c : Code) (key : String) := indexed.contains (c, key)
def missing (label : Code) := disputed.filter fun k => !resolves label k

theorem rmf_3_3_1_21_footer :
    (missing .lisr).length = 3 ∧ missing .cff = [] := by decide

/-- The exception in LIF transitory I names XIX. Applying its date to XV
would remove precisely the first six production months from the comparison. -/
theorem lif_25_xv_not_xix (p : Period) :
    lif p.month ∧ (¬ lif p.month true ↔ p.month < codeStart) := by
  have h := p.inYear
  unfold rmf at h
  simp [lif, codeStart]
  <;> omega

/-- The set difference alone does not force a contradiction. A bridge from a
required entry to the duty to keep books would change the result. -/
theorem entry_bridge (required : Task → Prop)
    (exempt : ¬ required .books) (record : required .entry) :
    ¬ (∀ t, t ∈ rule39Tasks → required t → required .books) := by
  intro bridge
  exact exempt (bridge .entry (by decide) record)

/-- Three distinct missed monthly due dates in the current calendar year.
This is the count before regularization. It does not decide the effect of cure
on exit (113-I) or CSD restriction upon detection (17-H Bis I). -/
def monthlyTrigger (missed : List Nat) (p : Period) :=
  missed.Nodup ∧ 3 ≤ (missed.filter fun d => decide (jan 2027 ≤ d ∧ d ≤ p.month)).length

theorem three_months_before_cure (p : Period) (a b c : Nat)
    (start : jan 2027 ≤ a) (ab : a < b) (bc : b < c) (past : c ≤ p.month) :
    monthlyTrigger [a, b, c] p ∧
    ∀ d ∈ [a, b, c], rule37 p d 12 ∧ barred66a p d false := by
  constructor
  · have ha : a ≤ p.month := by omega
    have hb : b ≤ p.month := by omega
    have sb : jan 2027 ≤ b := by omega
    have sc : jan 2027 ≤ c := by omega
    simp [monthlyTrigger, start, ha, sb, hb, sc, past,
      Nat.ne_of_lt ab, Nat.ne_of_lt bc, Nat.ne_of_lt (Nat.lt_trans ab bc)]
  · intro d hd
    simp at hd
    have h := p.inYear.2
    exact ⟨⟨by omega, Or.inl (by omega), by decide, by decide⟩,
      rfl, Or.inl ⟨by omega, by omega⟩⟩

end Cases.Rmf2027Audit
