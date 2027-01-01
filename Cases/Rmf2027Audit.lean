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

/-- Quarterly observations with the art. 211 credit for all earlier payments.
No other adjustments. Art. 212 I annual credit is outside this cash-flow example. -/
def provisional (base : Nat → Int) :=
  ([1, 2, 3, 4].foldl (fun (paid, amounts) q =>
    let payment := (base q).toNat * 30 / 100 - paid
    (paid + payment, amounts ++ [payment])) (0, ([] : List Nat)))

theorem rmf_3_13_36_provisional_overpayment :
    let literal := provisional fun q => rule36 (100 * q) 60
    let cumulative := provisional fun q => art211 (100 * q) (60 * (q - 1)) 60
    literal = (102, [12, 30, 30, 30]) ∧ cumulative = (48, [12, 12, 12, 12]) ∧
    literal.1 - cumulative.1 = 54 := by decide

/-- Six preceding calendar months measured from application to due month. -/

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

/-- Monthly filer, after the 17th. A missed 113-G VI due date suffices for
the 113-E third paragraph breach branch, before the separate 113-I count. -/
def breach113G (activity cutoff : Nat) (filed : List Nat) :=
  activity + 1 ≤ cutoff ∧ activity + 1 ∉ filed

def exit113E (activities : List Nat) (cutoff : Nat) (filed : List Nat) :=
  ∃ m ∈ activities, breach113G m cutoff filed

theorem one_missed_payment_113e_g (p : Period) (m : Nat) (start : jan 2027 ≤ m)
    (due : m + 1 ≤ p.month) (filed : List Nat) (miss : m + 1 ∉ filed) :
    exit113E [m] p.month filed ∧ rule37 p (m + 1) 12 ∧
    ¬ exit113E [m] p.month ((m + 1) :: filed) := by
  refine ⟨⟨m, by simp, due, miss⟩, ⟨due, Or.inl (by omega), by decide, by decide⟩, ?_⟩
  simp [exit113E, breach113G]

/-- The month of a filing is one greater than the month of the activity.
January of the next year stays distinct from January of this year. -/
def ivaDeadlines := (List.range 12).map fun i => (jan 2027 + i + 1, 17)
def isrDeadlines := [jan 2027 + 3, jan 2027 + 6, jan 2027 + 9, jan 2028].map
  fun m => (m, 17)

/-- Full-year PF or non-liquidating PM electing both options, if combined.
d.1 - jan 2027 gives [1, 2, 4, 5, 7, 8, 10, 11], zero-based filing months
Feb through Dec and one-based activity months Jan, Feb, Apr, May, Jul, Aug, Oct, Nov.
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

def rule17Relief : List Task := [.upload, .diot]

inductive PersonKind where | pf | pm
inductive ActKind where | taxed7 | exempt | nonObject

def relieved (person : PersonKind) (act : ActKind) : List Task :=
  match person, act with
  | .pf, .taxed7 => [.books]
  | _, _ => []

/-- Rule 39 requires a record and supporting documents in every case.
CFF 28 I A includes accounting records. Test that classification independently. -/
def accountingCollision (person : PersonKind) (act : ActKind)
    (entryIncludedInAccounting : Bool) :=
  let tasks := [Task.entry, Task.documents]
  ∃ t ∈ tasks, (if t = .entry ∧ entryIncludedInAccounting then Task.books else t)
    ∈ relieved person act

theorem rmf_3_13_39_vs_lif_25_xviii_accounting (person : PersonKind) (act : ActKind) :
    (accountingCollision person act true ↔ person = .pf ∧ act = .taxed7) ∧
    ¬ accountingCollision person act false := by
  cases person <;> cases act <;> simp [accountingCollision, relieved]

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

/-- One-based 2027 months. December rolls to January 2028. -/
def monthLen (m : Nat) :=
  [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m - 1]?.getD 0

def nextLen (m : Nat) := if m = 12 then 31 else monthLen (m + 1)
def firstDelay (m day : Nat) : Option Nat :=
  if day ≤ nextLen m then some (monthLen m - day + day) else none

/-- Compare identical FCF availability and amount. No end-of-month fallback. -/
theorem rmf_9_2_9_first_deadline (m day : Nat) (lo : 1 ≤ m) (hi : m ≤ 12)
    (positive : 1 ≤ day) (valid : day ≤ monthLen m) :
    1 ≤ day ∧ (firstDelay m day = none ↔ nextLen m < day) ∧
    (day ≤ nextLen m → firstDelay m day = some (monthLen m) ∧ 15 < monthLen m) := by
  have lengths : ∀ i : Fin 12, 28 ≤ monthLen (i.val + 1) := by decide
  have h := lengths ⟨m - 1, by omega⟩
  simp only [Nat.sub_add_cancel lo] at h
  simp [firstDelay, Nat.sub_add_cancel valid]
  <;> omega

/-- Latest nominal installment month, with November 30 inclusive. Missing
calendar days can only reduce the number of available monthly slots. -/
def byNovember (m n day : Nat) :=
  m + n < 11 ∨ (m + n = 11 ∧ day ≤ 30)

theorem rmf_9_2_9_november_cap (m n day : Nat) (late : 7 ≤ m) (oct : m ≤ 10)
    (positive : 1 ≤ n) (cap : byNovember m n day) :
    1 ≤ n ∧ n ≤ 11 - m ∧ n < 6 ∧ (day > 30 → n < 11 - m) := by
  unfold byNovember at cap
  omega

/-- Production can precede 2027. The code date and stock movement are distinct. -/
def codeStart := jan 2027 + 6
def oldStock (made sold : Nat) :=
  made < codeStart ∧ codeStart ≤ sold ∧ sold < codeStart + 6

theorem transitory_28_nicotine (made : Nat) (sold : Period) :
    ((lif sold.month ∧ ¬ (codeStart ≤ sold.month)) ↔
      jan 2027 ≤ sold.month ∧ sold.month < jan 2027 + 6) ∧
    (oldStock made sold.month ↔ made < jan 2027 + 6 ∧ jan 2027 + 6 ≤ sold.month) := by
  have h := sold.inYear
  unfold rmf jan at h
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

/-- Staff count determines the business-day allowance. -/

def payrollDays (n : Nat) :=
  if n = 0 then 0 else if n ≤ 50 then 3 else if n ≤ 100 then 5 else if n ≤ 300 then 7
  else if n ≤ 500 then 9 else 11

/-- Elapsed business days after payment. The deemed issue date remains payment day. -/
theorem rmf_2_7_5_1_payroll (staff : Nat) (positive : 0 < staff) :
    (payrollDays staff = 3 ↔ 1 ≤ staff ∧ staff ≤ 50) ∧
    (payrollDays staff = 5 ↔ 51 ≤ staff ∧ staff ≤ 100) ∧
    (payrollDays staff = 7 ↔ 101 ≤ staff ∧ staff ≤ 300) ∧
    (payrollDays staff = 9 ↔ 301 ≤ staff ∧ staff ≤ 500) ∧
    (payrollDays staff = 11 ↔ 500 < staff) := by
  unfold payrollDays
  repeat' first | split | omega

/-- Exact (numerator, denominator) in pesos, before rounding. Assume
the legend covers only the exempt portion. Exclude VAT from payments. -/
def agroCap := 1_000_000
def withholding (prior payment : Nat) (legend : Bool) :=
  ((if legend then payment - (agroCap - prior) else payment) * 125, 10_000)

theorem rmf_3_13_26_withholding (prior payment : Nat) :
    (prior + payment ≤ agroCap → withholding prior payment true = (0, 10_000)) ∧
    (agroCap < prior + payment → withholding prior payment true =
      (((prior + payment - agroCap) - (prior - agroCap)) * 125, 10_000)) ∧
    withholding prior payment false = (payment * 125, 10_000) := by
  simp [withholding]
  <;> omega

/- Structural citation checks only. Parity reconstructs the lists from the sources. -/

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

/-- Before cure, count both due-year and activity-year omissions. -/

def monthlyTrigger (missed : List Nat) (p : Period) :=
  missed.Nodup ∧ 3 ≤ (missed.filter fun d => decide (jan 2027 ≤ d ∧ d ≤ p.month)).length

theorem three_months_before_cure (p : Period) (a b c : Nat)
    (start : jan 2027 + 1 ≤ a) (ab : a < b) (bc : b < c) (past : c ≤ p.month) :
    monthlyTrigger [a, b, c] p ∧
    ∀ d ∈ [a, b, c], (jan 2027 ≤ d - 1 ∧ d - 1 < jan 2028) ∧ rule37 p d 12 ∧ barred66a p d false := by
  constructor
  · have ha : a ≤ p.month := by omega
    have hb : b ≤ p.month := by omega
    have sb : jan 2027 ≤ b := by omega
    have sc : jan 2027 ≤ c := by omega
    have sa : jan 2027 ≤ a := by omega
    simp [monthlyTrigger, sa, ha, sb, hb, sc, past,
      Nat.ne_of_lt ab, Nat.ne_of_lt bc, Nat.ne_of_lt (Nat.lt_trans ab bc)]
  · intro d hd
    simp at hd
    have h := p.inYear.2
    exact ⟨⟨by omega, by omega⟩, ⟨by omega, Or.inl (by omega), by decide, by decide⟩,
      rfl, Or.inl ⟨by omega, by omega⟩⟩

end Cases.Rmf2027Audit
