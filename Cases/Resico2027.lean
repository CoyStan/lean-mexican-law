import Cases.Nomina2027

/-! One calendar month of 2027 for an individual in RESICO (LISR, Título IV, Capítulo II, Sección IV):
the ordinary IVA of the LIVA against the option of LIF 2027, article 25, fraction XVIII.
See reviews/cases/resico_2027.json for the DOF texts, assumptions and exclusions.

The option taxes at 7% every consideration "gravada" and collected, allows no credit, and only
subtracts the IVA withheld in the month. No text gives a balance in favor for what is left over, so
that remainder is reported in `excess7` and never counted as a saving.

Money is in centavos and rates in basis points. The arithmetic language is that of Nomina2027. -/
namespace Cases.Resico2027
open Cases.Nomina2027 (Term Env value eval rounded)
open Cases.Nomina2027.Term

/-- LISR 113-E and 113-F, DOF 13 Nov 2026: five million pesos a year. -/
def cap : Nat := 500000000

/-- Inclusive upper bounds. The rate of the bracket applies to the whole income, not to the excess. -/
def table (a b c d : Nat) (income : Term) : Term :=
  branch income (num a) 100 <| branch income (num b) 110 <|
  branch income (num c) 150 <| branch income (num d) 200 250

/-- LISR 113-E, monthly table. -/
def monthlyRate := table 2500000 5000000 8333333 20833333
/-- RMF 2027, rule 3.13.35, optional quarterly table. -/
def quarterlyRate := table 7500000 15000000 24999999 62499999
/-- LISR 113-F, annual table. -/
def annualRate := table 30000000 60000000 100000000 250000000

/-- With the same income every month, how many months of the year are taxed in the regime.
LISR 113-E, third paragraph: it stops from the month after the cap is exceeded. -/
def monthsInRegime (income : Term) : Term :=
  (List.range 11).foldr (fun n rest => branch (income * num (n+1)) (num cap) rest (num (n+1))) 12

-- income: collected at 16%, without IVA. expenses: paid at 16% and creditable, without IVA.
-- pm: share collected from legal entities, in basis points. services: 1 when they withhold IVA
-- (services, commissions or leases, RLIVA 3 fr. I), 0 for sales of goods.
-- zero and exempt: collected at the 0% rate and exempt from IVA.
def inputs := ["income", "expenses", "pm", "services", "zero", "exempt"]
def rules : List (String × Term) :=
  let i := ref "income"
  let t := ref "total"
  [("taxed", i + ref "zero"),
   ("total", ref "taxed" + ref "exempt"),
   ("months", monthsInRegime t),
   -- LIVA 1o, 1o-A, 4o, 5o-D and 6o. RLIVA 3 fr. I: two thirds of the 16%.
   ("charged16", rounded (i * 16) 100),
   ("credit", rounded (ref "expenses" * 16) 100),
   ("fromPm", rounded (i * ref "pm") 10000),
   ("withheld", branch (ref "services") 0 0 (rounded (ref "fromPm" * 32) 300)),
   ("due16", ref "charged16" - (ref "credit" + ref "withheld")),
   ("favor16", (ref "credit" + ref "withheld") - ref "charged16"),
   -- LIF 2027, article 25, fraction XVIII.
   ("charged7", rounded (ref "taxed" * 7) 100),
   ("due7", ref "charged7" - ref "withheld"),
   ("excess7", ref "withheld" - ref "charged7"),
   ("save7", ref "due16" - (ref "due7" + ref "favor16")),
   ("save16", (ref "due7" + ref "favor16") - ref "due16"),
   ("save7Year", ref "save7" * ref "months"),
   ("save16Year", ref "save16" * ref "months"),
   -- Expenses at which both options cost the same. Dividing by 16% is multiplying by 25/4.
   ("breakEven", rounded ((ref "charged16" - (ref "withheld" + ref "due7")) * 25) 4),
   -- LISR 113-E and 113-J. Same amount under either IVA option (LIF 25 XVIII, ninth paragraph).
   ("rate", monthlyRate t),
   ("isr", rounded (t * ref "rate") 10000),
   ("isrWithheld", rounded (rounded (t * ref "pm") 10000 * 125) 10000),
   ("isrDue", ref "isr" - ref "isrWithheld"),
   ("isrFavor", ref "isrWithheld" - ref "isr"),
   ("quarterRate", quarterlyRate (t * 3)),
   ("quarterIsr", rounded (t * 3 * ref "quarterRate") 10000),
   ("isrYear", ref "isr" * ref "months")]

def resico (args : List Nat) : Env :=
  rules.foldl (fun e p => (p.1, eval e p.2) :: e) (inputs.zip args)

/-! ### The option as the text states it, before rounding (hundredths of a centavo) -/

/-- Without withholding or 0% sales, only the expense ratio matters, and it turns at 9/16 = 56.25%. -/
theorem break_even_exact (i g : Nat) :
    (7*i + 16*g < 16*i ↔ 16*g < 9*i) ∧
    (7*i + 16*g = 16*i ↔ 16*g = 9*i) ∧
    (16*i < 7*i + 16*g ↔ 9*i < 16*g) := by omega

/-- With withheld IVA `w` and taxed collections `b`, the option costs the larger of `7b` and `w`. -/
theorem break_even_withheld (i g b w : Nat) :
    (((7*b - w : Nat) : Int) < 16*i - 16*g - w ↔ (16*g + max (7*b) w : Int) < 16*i) := by omega

/-- Services billed only to legal entities: `w` is 32/3 of `i`, so the turn drops to one third. -/
theorem break_even_all_withheld (i g w : Nat) (h : 3*w = 32*i) :
    16*g + max (7*i) w < 16*i ↔ 3*g < i := by omega

/-! ### The program, for every input -/

theorem eval_ops (e : Env) (a b : Term) :
    eval e (a + b) = eval e a + eval e b ∧ eval e (a - b) = eval e a - eval e b ∧
    eval e (a * b) = eval e a * eval e b := ⟨rfl, rfl, rfl⟩

/-- The IVA fields in closed form, with the half-up rounding of each amount. -/
theorem iva_fields (i g pm s z x : Nat) :
    let e := resico [i,g,pm,s,z,x]
    value e "charged16" = (i*16+50)/100 ∧ value e "credit" = (g*16+50)/100 ∧
    value e "charged7" = ((i+z)*7+50)/100 ∧
    value e "withheld" = (if s = 0 then 0 else ((i*pm+5000)/10000*32+150)/300) ∧
    value e "due16" = value e "charged16" - (value e "credit" + value e "withheld") ∧
    value e "favor16" = value e "credit" + value e "withheld" - value e "charged16" ∧
    value e "due7" = value e "charged7" - value e "withheld" ∧
    value e "excess7" = value e "withheld" - value e "charged7" ∧
    value e "save7" = value e "due16" - (value e "due7" + value e "favor16") ∧
    value e "save16" = value e "due7" + value e "favor16" - value e "due16" := by
  simp [resico, rules, inputs, eval, eval_ops, value, rounded, List.lookup]

/-- Without withholding or 0% sales, each option wins on its side of 56.25%. The margin of 150
hundredths of a centavo covers the three roundings. -/
theorem program_break_even (i g pm x : Nat) :
    let e := resico [i,g,pm,0,0,x]
    (16*g + 150 < 9*i → 0 < value e "save7") ∧ (9*i + 150 < 16*g → 0 < value e "save16") := by
  have h := iva_fields i g pm 0 0 x
  simp only at h ⊢
  simp only [ite_true] at h
  omega

/-- Expenses of exactly 9/16 of the income: neither option saves a centavo. -/
theorem equality_at_nine_sixteenths (k pm x : Nat) :
    let e := resico [1600*k,900*k,pm,0,0,x]
    value e "save7" = 0 ∧ value e "save16" = 0 := by
  have h := iva_fields (1600*k) (900*k) pm 0 0 x
  simp only at h ⊢
  simp only [ite_true] at h
  omega

/-- More creditable expenses never help the 7% and never hurt the 16%, whatever the other entries. -/
theorem expenses_favor_ordinary (i g g' pm s z x : Nat) (h : g ≤ g') :
    value (resico [i,g',pm,s,z,x]) "save7" ≤ value (resico [i,g,pm,s,z,x]) "save7" ∧
    value (resico [i,g,pm,s,z,x]) "save16" ≤ value (resico [i,g',pm,s,z,x]) "save16" := by
  have a := iva_fields i g pm s z x
  have b := iva_fields i g' pm s z x
  simp only at a b
  generalize (if s = 0 then 0 else ((i*pm+5000)/10000*32+150)/300) = w at a b
  omega

/-- Every centavo is accounted for in both regimes, and only one option can win. -/
theorem conservation (i g pm s z x : Nat) :
    let e := resico [i,g,pm,s,z,x]
    value e "charged16" + value e "favor16" = value e "credit" + value e "withheld" + value e "due16" ∧
    value e "charged7" + value e "excess7" = value e "withheld" + value e "due7" ∧
    value e "due16" + value e "save16" = value e "due7" + value e "favor16" + value e "save7" ∧
    (value e "save7" = 0 ∨ value e "save16" = 0) := by
  have h := iva_fields i g pm s z x
  simp only at h ⊢
  omega

/-- Sales at 0% pay under the option and nothing under the LIVA, so with those alone it never wins. -/
theorem zero_rate_never_wins (g pm s z x : Nat) :
    value (resico [0,g,pm,s,z,x]) "save7" = 0 := by
  have h := iva_fields 0 g pm s z x
  simp only at h
  omega

/-- More 0% sales never improve the option. -/
theorem zero_sales_hurt_option (i g pm s z z' x : Nat) (h : z ≤ z') :
    value (resico [i,g,pm,s,z',x]) "save7" ≤ value (resico [i,g,pm,s,z,x]) "save7" := by
  have a := iva_fields i g pm s z x
  have b := iva_fields i g pm s z' x
  simp only at a b
  generalize (if s = 0 then 0 else ((i*pm+5000)/10000*32+150)/300) = w at a b
  omega

/-- ISR has no deductions: neither the expenses nor the IVA withholding change it. -/
theorem isr_ignores_expenses (i g g' pm s s' z x : Nat) :
    value (resico [i,g,pm,s,z,x]) "isr" = value (resico [i,g',pm,s',z,x]) "isr" := by
  simp [resico, rules, inputs, eval, eval_ops, value, rounded, List.lookup, monthlyRate, table]

/-! ### ISR tables and the five-million cap -/

theorem monthly_brackets :
    [1,2500000,2500001,5000000,5000001,8333333,8333334,20833333,20833334,cap].map
      (fun i => eval [] (monthlyRate (num i))) = [100,100,110,110,150,150,200,200,250,250] := by decide

theorem quarterly_brackets :
    [7500000,7500001,15000000,15000001,24999999,25000000,62499999,62500000].map
      (fun i => eval [] (quarterlyRate (num i))) = [100,110,110,150,150,200,200,250] := by decide

/-- With the same income every month, the three published tables give the same rate. -/
theorem steady_income_same_rate (i : Nat) :
    eval [] (quarterlyRate (num (3*i))) = eval [] (monthlyRate (num i)) ∧
    eval [] (annualRate (num (12*i))) = eval [] (monthlyRate (num i)) := by
  simp only [quarterlyRate, monthlyRate, annualRate, table, eval]
  constructor
  · simp only [show 3*i ≤ 7500000 ↔ i ≤ 2500000 by omega, show 3*i ≤ 15000000 ↔ i ≤ 5000000 by omega,
      show 3*i ≤ 24999999 ↔ i ≤ 8333333 by omega, show 3*i ≤ 62499999 ↔ i ≤ 20833333 by omega]
    congr
  · simp only [show 12*i ≤ 30000000 ↔ i ≤ 2500000 by omega, show 12*i ≤ 60000000 ↔ i ≤ 5000000 by omega,
      show 12*i ≤ 100000000 ↔ i ≤ 8333333 by omega, show 12*i ≤ 250000000 ↔ i ≤ 20833333 by omega]
    congr

/-- With uneven income they do not. $10,000, $10,000 and $60,000: $1,100 by month, $880 by quarter. -/
theorem uneven_quarter :
    let isr := fun (r : Term → Term) (i : Nat) => eval [] (rounded (num i * r (num i)) 10000)
    isr monthlyRate 1000000 + isr monthlyRate 1000000 + isr monthlyRate 6000000 = 110000 ∧
    isr quarterlyRate 8000000 = 88000 := by decide

/-- The rate applies to all the income: one centavo over $25,000 adds $25.00 of ISR. -/
theorem first_step :
    value (resico [2500000,0,0,0,0,0]) "isr" = 25000 ∧
    value (resico [2500001,0,0,0,0,0]) "isr" = 27500 := by decide +kernel

/-- $416,666.66 a month stays within the cap all year. One centavo more passes it in December. -/
theorem annual_cap (i : Nat) : 12*i ≤ cap ↔ i ≤ 41666666 := by simp only [cap]; omega

/-- The regime ends the month after the cap is exceeded, never in that month. -/
theorem months_until_cap :
    [41666666,45454545,45454546,50000000,50000001,250000000,250000001,cap].map
      (fun i => eval [] (monthsInRegime (num i))) = [12,12,11,11,10,3,2,2] := by decide

/-! ### Worked cases, in the order (income, expenses, share from legal entities, services, 0%, exempt) -/

def outcome (args : List Nat) :=
  ["due16", "favor16", "due7", "excess7", "save7", "save16", "isr"].map (value (resico args))

/-- $40,000 a month with 15% of expenses: the option saves $2,640 a month and $31,680 a year. -/
theorem case_freelance :
    outcome [4000000,600000,0,1,0,0] = [544000,0,280000,0,264000,0,44000] ∧
    value (resico [4000000,600000,0,1,0,0]) "save7Year" = 3168000 := by decide +kernel

/-- $120,000 with 45% of expenses: $2,160 a month for the option. -/
theorem case_agency :
    outcome [12000000,5400000,0,1,0,0] = [1056000,0,840000,0,216000,0,240000] := by decide +kernel

/-- $180,000 with 75% of expenses: the option costs $5,400 more a month, $64,800 a year. -/
theorem case_shop :
    outcome [18000000,13500000,0,0,0,0] = [720000,0,1260000,0,0,540000,360000] ∧
    value (resico [18000000,13500000,0,0,0,0]) "save16Year" = 6480000 := by decide +kernel

/-- The freelancer who bills only legal entities: the withholding already exceeds the 7%. The saving
falls to $1,173.33 and $1,466.67 are left withheld without a rule that returns them. -/
theorem case_withheld :
    outcome [4000000,600000,10000,1,0,0] = [117333,0,0,146667,117333,0,44000] ∧
    value (resico [4000000,600000,10000,1,0,0]) "isrFavor" = 6000 := by decide +kernel

/-- Expenses of 40%, under 56.25%, and the ordinary regime wins because the IVA was withheld. -/
theorem case_withheld_reverses :
    outcome [4000000,1600000,10000,1,0,0] = [0,42667,0,146667,0,42667,44000] := by decide +kernel

/-- $80,000 with $45,000 of expenses, exactly 56.25%. -/
theorem case_break_even :
    outcome [8000000,4500000,0,1,0,0] = [560000,0,560000,0,0,0,120000] ∧
    value (resico [8000000,4500000,0,1,0,0]) "breakEven" = 4500000 := by decide +kernel

/-- A grocer with $60,000 at 16% and $120,000 of food at 0%: the option costs $10,200 more a month. -/
theorem case_grocer :
    outcome [6000000,4500000,0,0,12000000,0] = [240000,0,1260000,0,0,1020000,360000] := by
  decide +kernel

end Cases.Resico2027
