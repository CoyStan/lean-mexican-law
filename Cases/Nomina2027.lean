import Cases.LiquidacionLaboral

/-! Ordinary 2027 salary, one employer and one full calendar month, with the Sundays
(LFT 71) and mandatory rest days (LFT 74 and 75) worked in it. See
reviews/cases/nomina_2027.json for sources, assumptions and exclusions.
The same small arithmetic language is evaluated here and lowered to WebAssembly.
Money is in centavos. Contributions are rounded per branch, half up. -/
namespace Cases.Nomina2027
open Cases.LiquidacionLaboral

inductive Term where
  | num (n : Nat)
  | ref (key : String)
  | add (a b : Term)
  | sub (a b : Term)
  | mul (a b : Term)
  | div (a : Term) (byN : Nat)
  | branch (a b yes no : Term)

open Term
instance : OfNat Term n := ⟨num n⟩
instance : Add Term := ⟨add⟩
instance : Sub Term := ⟨sub⟩
instance : Mul Term := ⟨mul⟩

abbrev Env := List (String × Nat)
def value (e : Env) (k : String) := (e.lookup k).getD 0

def eval (e : Env) : Term → Nat
  | .num n => n
  | .ref k => value e k
  | .add a b => eval e a + eval e b
  | .sub a b => eval e a - eval e b
  | .mul a b => eval e a * eval e b
  | .div a d => eval e a / d
  | .branch a b y n => if eval e a ≤ eval e b then eval e y else eval e n

def rounded (a : Term) (d : Nat) := div (a + num (d / 2)) d
def smaller (a b : Term) := branch a b a b

def limit : Nat := 1269939
def available (g q : Term) := branch g (num limit) q 0
def cap (base uma : Term) := smaller base (25 * uma)
def applied (tax amount : Term) := smaller tax amount

-- LSS 168 II a, reform of 16 Dec 2020, transitory II. Units of 0.001%.
-- Prioritize exact minimum SBC. Other bands use continuous upper bounds.
def cev (s sm u : Term) :=
  branch s sm 3150 <| branch (2*s) (3*u) 3807 <| branch s (2*u) 5276 <|
  branch (2*s) (5*u) 6157 <| branch s (3*u) 6745 <| branch (2*s) (7*u) 7164 <|
  branch s (4*u) 7479 8603

def tariff (income : Term) (extract : TramoArt96 → Nat)
    (table : List TramoArt96 := tarifaMensualArt96_2026) : Term :=
  table.foldr (fun t rest =>
    match t.limiteSuperior with
    | some hi => branch income (num hi) (num (extract t)) rest
    | none => num (extract t)) 0

def vacations : Term :=
  (List.range 60).foldr (fun n rest =>
    branch (ref "years") (num n) (num (vacacionesDignasDias (n+1))) rest)
    (num (vacacionesDignasDias 61))

-- A calendar month, a contractual monthly rate and an annualized monthly
-- equivalent are different quantities. Only the first two describe a pay period.
def equivalent (daily : Term) := rounded (daily * 365) 12
def monthlyUma (daily : Term) := rounded (daily * 304) 10
def same (a b : Term) := branch a b (branch b a 1 0) 0
def calendarDays : Term :=
  let m := ref "month"
  branch (same m 2) 0
    (branch (same m 4 + same m 6 + same m 9 + same m 11) 0 31 30) 28

-- LSS 106 and transitory XIX. Ten annual adjustments, in basis points.
def fixedBps : Nat := 1390 + 10 * 65
def employerExcessBps : Nat := 600 - 10 * 49
def workerExcessBps : Nat := 200 - 10 * 16

-- 0 fixed monthly salary, 1 daily minimum only, 2 annualized minimum illustration.
-- Only fixed pay uses "monthly". "sundays" and "restDays" count days worked in the month.
def priorInputs := ["monthly", "years", "border", "month", "umaDay", "risk", "stateRate", "payMode"]
def inputs := priorInputs ++ ["sundays", "restDays"]

def salaryRules : List (String × Term) :=
  let sm := ref "minimum"
  let fixed := fun (y n : Term) => branch (ref "payMode") 0 y n
  [("minimum", branch (ref "border") 0 (num smgGeneral2027) (num smgZlfn2027)),
   ("days", calendarDays),
   ("equivalent", equivalent sm),
   ("gross", fixed (ref "monthly") (branch (ref "payMode") 1 (sm * ref "days") (ref "equivalent"))),
   ("uma", branch (ref "month") 1 (num MxLaw.Params.umaDaily2026) (ref "umaDay")),
   ("umaM", monthlyUma (ref "uma")),
   ("vacation", vacations),
   ("daily", fixed (rounded (ref "gross") 30) sm),
   -- Compare the unrounded contractual daily rate. A one-cent increase
   -- in monthly pay can round back to the same daily amount.
   ("minimumDaily", fixed (same (ref "gross") (sm * 30)) 1)]

-- LFT 71: at least 25% more for each Sunday. LFT 75: twice the daily wage for the service,
-- on top of the rest day already in the salary. LISR 93, I and XIV, read in UMA since the 2016
-- reform (Constitution 123 A VI, third transitory): one UMA for each Sunday, and half of the pay
-- for the rest day up to five UMA a week, or all of it for a minimum wage worker.
-- The holidays of LFT 74 fall in different weeks, so each one has a weekly cap of its own.
-- Overtime of the same week would share that cap and is not modeled.
def extraRules : List (String × Term) :=
  [("sundayPay", rounded (ref "sundays" * ref "daily" * 25) 100),
   ("sundayExempt", smaller (ref "sundayPay") (ref "sundays" * ref "uma")),
   ("sundayTaxed", ref "sundayPay" - ref "sundayExempt"),
   ("restPay", ref "restDays" * 2 * ref "daily"),
   ("restExempt", branch (ref "minimumDaily") 0
     (smaller (rounded (ref "restPay") 2) (ref "restDays" * 5 * ref "uma")) (ref "restPay")),
   ("restTaxed", ref "restPay" - ref "restExempt"),
   ("taxable", ref "gross" + ref "sundayTaxed" + ref "restTaxed"),
   ("total", ref "gross" + ref "sundayPay" + ref "restPay"),
   -- LISR 96 spares who earns only the minimum. Exempt extras do not end that; a taxed cent does.
   ("minimumOnly", branch (ref "sundayTaxed" + ref "restTaxed") 0 (ref "minimumDaily") 0)]

-- The base for contributions stays on the fixed salary. LSS 30, II and III average the variable
-- pay of the two earlier months, which these inputs do not know.
def resultRules (taxable total : Term) : List (String × Term) :=
  let g := taxable
  let u := ref "uma"
  let d := ref "days"
  let s := ref "sbc"
  let b := ref "base"
  let rate := fun (n : Term) => rounded (b * n) 100000
  let excess := fun (n : Term) => rounded (ref "excess" * n) 100000
  [("integrated", rounded (ref "daily" * (3800000 + ref "vacation" * 2500)) 3650000),
   ("sbc", cap (ref "integrated") u),
   ("base", s * d),
   ("excess", (s - 3*u) * d),
   ("lower", tariff g TramoArt96.limiteInferior),
   ("fee", tariff g TramoArt96.cuotaFija),
   ("marginal", tariff g TramoArt96.tasaBps),
   ("tariffTax", ref "fee" + rounded ((g - ref "lower") * ref "marginal") 10000),
   ("tax", branch (ref "minimumOnly") 0 (ref "tariffTax") 0),
   ("subRate", branch (ref "month") 1 1782 1713),
   ("quota", rounded (ref "umaM" * ref "subRate") 10000),
   ("available", available g (ref "quota")),
   ("credit", applied (ref "tax") (ref "available")),
   ("isr", ref "tax" - ref "credit"),
   ("wExcess", excess (num (10 * workerExcessBps))), ("wCash", rate 250), ("wMedical", rate 375),
   ("wLife", rate 625), ("wCev", rate 1125),
   ("worker", ref "wExcess" + ref "wCash" + ref "wMedical" + ref "wLife" + ref "wCev"),
   ("absorbed", branch (ref "minimumDaily") 0 0 (ref "worker")),
   ("imss", ref "worker" - ref "absorbed"),
   ("net", total - ref "isr" - ref "imss"),
   ("fixed", rounded (u * d * num fixedBps) 10000),
   ("pExcess", excess (num (10 * employerExcessBps))), ("pCash", rate 700), ("pMedical", rate 1050),
   ("pLife", rate 1750), ("daycare", rate 1000),
   ("occupational", rounded (b * ref "risk") 10000000),
   ("retirement", rate 2000),
   ("cevRate", cev s (ref "minimum") u),
   ("pCev", rate (ref "cevRate")),
   ("employer", ref "fixed" + ref "pExcess" + ref "pCash" + ref "pMedical" +
      ref "pLife" + ref "daycare" + ref "occupational" + ref "retirement" +
      ref "pCev" + ref "absorbed"),
   ("housing", rate 5000),
   ("state", rounded (total * ref "stateRate") 10000),
   ("cost", total + ref "employer" + ref "housing" + ref "state")]

def rules : List (String × Term) :=
  salaryRules ++ extraRules ++ resultRules (ref "taxable") (ref "total")

def run (rs : List (String × Term)) (e : Env) : Env :=
  rs.foldl (fun e p => (p.1, eval e p.2) :: e) e

def payroll (args : List Nat) : Env := run rules (inputs.zip args)

-- The model before Sundays and rest days, kept to state that nothing changes without them.
def priorRules : List (String × Term) :=
  salaryRules ++ [("minimumOnly", ref "minimumDaily")] ++ resultRules (ref "gross") (ref "gross")
def priorPayroll (args : List Nat) : Env := run priorRules (priorInputs.zip args)

theorem sbc_limit (b u : Nat) : eval [] (cap (num b) (num u)) ≤ 25*u := by
  simp [cap, smaller, eval]
  by_cases h : b ≤ 25*u <;> simp [h]

theorem credit_bounded (tax q : Nat) :
    eval [] (applied (num tax) (num q)) ≤ tax := by
  simp [applied, smaller, eval]
  by_cases h : tax ≤ q <;> simp [h] <;> omega

theorem cutoff (q : Nat) :
    eval [] (available 1269939 (num q)) = q ∧ eval [] (available 1269940 (num q)) = 0 := by
  simp [available, limit, eval]

theorem january_quota : eval [] (rounded (356622 * 1782) 10000) = 63550 := by decide

theorem cev_bands :
    [100,150,200,250,300,350,400,401].map (fun n => eval [] (cev (num n) 100 100)) =
      [3150,3807,5276,6157,6745,7164,7479,8603] := by decide

theorem monthly_equivalents :
    eval [] (equivalent (num smgGeneral2027)) = 1058865 ∧
    eval [] (equivalent (num smgZlfn2027)) = 1408018 ∧
    eval [] (monthlyUma (num MxLaw.Params.umaDaily2026)) = 356622 := by decide

theorem adjusted_rates :
    fixedBps = 2040 ∧ employerExcessBps = 110 ∧ workerExcessBps = 40 := by decide

theorem calendar_2027 :
    (List.range 12).map (fun i => eval [("month",i+1)] calendarDays) =
      [31,28,31,30,31,30,31,31,30,31,30,31] := by decide

def january (g : Nat) := payroll [g,0,0,1,0,54355,0,0]
def minimumCase (z m mode : Nat) := payroll [0,0,z,m,12200,54355,0,mode]

set_option maxRecDepth 8192 in
set_option maxHeartbeats 5000000 in
theorem minimum_calendar_pay :
    value (minimumCase 0 1 1) "net" = 1079172 ∧
    value (minimumCase 1 1 1) "net" = 1435021 ∧
    value (minimumCase 0 2 1) "net" = 974736 ∧
    value (minimumCase 1 2 1) "net" = 1296148 ∧
    value (minimumCase 0 2 1) "subRate" = 1713 ∧
    value (minimumCase 0 2 1) "absorbed" = value (minimumCase 0 2 1) "worker" := by
  decide +kernel

set_option maxRecDepth 8192 in
set_option maxHeartbeats 5000000 in
theorem minimum_basis_matters :
    value (minimumCase 0 1 2) "net" = 1058865 ∧
    value (minimumCase 1 1 2) "net" = 1408018 ∧
    value (minimumCase 0 1 2) "daily" = 34812 ∧
    value (january 1058865) "daily" = 35296 ∧
    value (january 1058865) "minimumDaily" = 0 ∧
    value (january 1044360) "minimumDaily" = 1 ∧
    value (january 1044361) "minimumDaily" = 0 := by
  decide +kernel

set_option maxRecDepth 8192 in
set_option maxHeartbeats 3000000 in
theorem january_net_drop :
    value (january 1269939) "net" = value (january 1269940) "net" + 63549 ∧
    value (january 1269939) "credit" = 63550 ∧ value (january 1269940) "credit" = 0 := by
  decide +kernel

-- Local witnesses only. No global monotonicity assumption about a rounded tariff.
set_option maxRecDepth 8192 in
set_option maxHeartbeats 3000000 in
theorem january_recovery_pair :
    value (january 1348403) "net" < value (january 1269939) "net" ∧
    value (january 1269939) "net" ≤ value (january 1348404) "net" := by
  decide +kernel

-- Anexo 8 RMF 2026, B.II to B.IV, for reference only. Cents and basis points.
def table7 : List TramoArt96 :=
  [⟨1, some 19446, 0, 192⟩,
   ⟨19447, some 165067, 371, 640⟩,
   ⟨165068, some 290087, 9695, 1088⟩,
   ⟨290088, some 337211, 23296, 1600⟩,
   ⟨337212, some 403732, 30835, 1792⟩,
   ⟨403733, some 814275, 42756, 2136⟩,
   ⟨814276, some 1283408, 130445, 2352⟩,
   ⟨1283409, some 2450245, 240786, 3000⟩,
   ⟨2450246, some 3266991, 590835, 3200⟩,
   ⟨3266992, some 9800966, 852194, 3400⟩,
   ⟨9800967, none, 3073749, 3500⟩]

def table10 : List TramoArt96 :=
  [⟨1, some 27780, 0, 192⟩,
   ⟨27781, some 235810, 530, 640⟩,
   ⟨235811, some 414410, 13850, 1088⟩,
   ⟨414411, some 481730, 33280, 1600⟩,
   ⟨481731, some 576760, 44050, 1792⟩,
   ⟨576761, some 1163250, 61080, 2136⟩,
   ⟨1163251, some 1833440, 186350, 2352⟩,
   ⟨1833441, some 3500350, 343980, 3000⟩,
   ⟨3500351, some 4667130, 844050, 3200⟩,
   ⟨4667131, some 14001380, 1217420, 3400⟩,
   ⟨14001381, none, 4391070, 3500⟩]

def table15 : List TramoArt96 :=
  [⟨1, some 41670, 0, 192⟩,
   ⟨41671, some 353715, 795, 640⟩,
   ⟨353716, some 621615, 20775, 1088⟩,
   ⟨621616, some 722595, 49920, 1600⟩,
   ⟨722596, some 865140, 66075, 1792⟩,
   ⟨865141, some 1744875, 91620, 2136⟩,
   ⟨1744876, some 2750160, 279525, 2352⟩,
   ⟨2750161, some 5250525, 515970, 3000⟩,
   ⟨5250526, some 7000695, 1266075, 3200⟩,
   ⟨7000696, some 21002070, 1826130, 3400⟩,
   ⟨21002071, none, 6586605, 3500⟩]


-- One transition per pay date. State is reset at the start of the calendar month.
-- Round cumulative shares of the fixed salary so the last payment retains every cent.
-- "extraPay" and "extraTaxed" are the Sundays and rest days settled in this payment. The caller
-- chooses which one. "accGross" and "prevGross" accumulate the taxable income.
def priorPeriodInputs := ["contract", "minimumOnly", "monthlyImss", "umaM", "subRate",
  "span", "count", "idx", "prevGross", "prevQuota", "prevCredit", "prevIsr"]
def periodInputs := priorPeriodInputs ++ ["extraPay", "extraTaxed"]

def share (amount : Term) (n : Nat) :=
  rounded (amount * ref "idx") n - rounded (amount * (ref "idx" - 1)) n

def periodSalary : List (String × Term) :=
  let salary := ref "contract"
  [("gross", branch (ref "span") 7 (rounded (salary * 7) 30)
    (branch (ref "span") 10 (share salary 3) (share salary 2)))]

def periodExtras : List (String × Term) :=
  [("taxable", ref "gross" + ref "extraTaxed"), ("total", ref "gross" + ref "extraPay")]

def periodResults (taxable total : Term) : List (String × Term) :=
  let span := ref "span"
  let pick := fun (a b c : Term) => branch span 7 a (branch span 10 b c)
  let column := fun (f : TramoArt96 → Nat) => pick (tariff taxable f table7) (tariff taxable f table10)
    (tariff taxable f table15)
  let imss := ref "monthlyImss"
  let raw := ref "umaM" * ref "subRate"
  let cumulative := ref "accGross"
  [("accGross", ref "prevGross" + taxable),
   ("lower", column TramoArt96.limiteInferior),
   ("fee", column TramoArt96.cuotaFija),
   ("marginal", column TramoArt96.tasaBps),
   ("tax", branch (ref "minimumOnly") 0
     (ref "fee" + rounded ((taxable - ref "lower") * ref "marginal") 10000) 0),
   ("prorated", rounded (raw * span * 10) 3040000),
   ("quota", available cumulative (smaller (ref "prorated") (rounded raw 10000 - ref "prevQuota"))),
   ("accQuota", available cumulative (ref "prevQuota" + ref "quota")),
   ("credit", applied (ref "tax") (ref "quota")),
   ("reversal", branch cumulative (num limit) 0 (ref "prevCredit")),
   ("accCredit", ref "prevCredit" + ref "credit" - ref "reversal"),
   ("isr", ref "tax" - ref "credit" + ref "reversal"),
   ("accIsr", ref "prevIsr" + ref "isr"),
   ("imss", pick (branch (ref "count") 4 (share imss 4) (share imss 5)) (share imss 3) (share imss 2)),
   ("net", total - ref "isr" - ref "imss")]

def periodRules : List (String × Term) :=
  periodSalary ++ periodExtras ++ periodResults (ref "taxable") (ref "total")

def periodPay (args : List Nat) : Env := run periodRules (periodInputs.zip args)

def priorPeriodRules : List (String × Term) :=
  periodSalary ++ periodResults (ref "gross") (ref "gross")
def priorPeriodPay (args : List Nat) : Env := run priorPeriodRules (priorPeriodInputs.zip args)

def secondHalf (salary : Nat) := periodPay [salary,0,33847,356622,1782,15,2,2,634970,31357,31357,20700]

set_option maxRecDepth 8192 in
set_option maxHeartbeats 3000000 in
theorem fortnight_cutoff :
    value (secondHalf 1269939) "accGross" = limit ∧
    value (secondHalf 1269939) "accCredit" = 62714 ∧
    value (secondHalf 1269940) "reversal" = 31357 ∧
    value (secondHalf 1269940) "accCredit" = 0 := by decide +kernel

set_option maxRecDepth 8192 in
set_option maxHeartbeats 3000000 in
theorem fifth_week_cap :
    let e := periodPay [1050000,0,27229,356622,1782,7,5,5,980000,58532,58532,15036]
    value e "quota" = 5018 ∧ value e "accCredit" = 63550 := by decide +kernel

set_option maxRecDepth 8192 in
set_option maxHeartbeats 3000000 in
theorem tenth_day_adjustment :
    let e := periodPay [1269940,0,33847,356622,1782,10,3,3,846627,41810,41810,27598]
    value e "accGross" = 1269940 ∧ value e "reversal" = 41810 ∧
    value e "accCredit" = 0 := by decide +kernel

/-! ### Sundays and mandatory rest days

The theorems below hold for every list of inputs, not for examples. A name is written once and only
read afterwards, so each result of a run satisfies its own rule. -/

def refs : Term → List String
  | .num _ => []
  | .ref k => [k]
  | .add a b | .sub a b | .mul a b => refs a ++ refs b
  | .div a _ => refs a
  | .branch a b y n => refs a ++ refs b ++ refs y ++ refs n

def ordered : List (String × Term) → Bool
  | [] => true
  | (k, t) :: rs =>
    let later := k :: rs.map Prod.fst
    !(rs.map Prod.fst).contains k && (refs t).all (fun x => !later.contains x) && ordered rs

private theorem value_cons (e : Env) (k x : String) (v : Nat) :
    value ((k, v) :: e) x = if x = k then v else value e x := by
  by_cases h : x = k
  · simp [value, h]
  · have h' : (x == k) = false := by simp [h]
    simp [value, List.lookup_cons, h, h']

private theorem eval_congr (t : Term) (e f : Env) (h : ∀ k ∈ refs t, value e k = value f k) :
    eval e t = eval f t := by
  induction t <;> simp_all [eval, refs]

private theorem run_keeps (rs : List (String × Term)) (e : Env) (k : String)
    (h : k ∉ rs.map Prod.fst) : value (run rs e) k = value e k := by
  induction rs generalizing e with
  | nil => rfl
  | cons p rs ih =>
    simp only [List.map_cons, List.mem_cons, not_or] at h
    show value (run rs ((p.1, eval e p.2) :: e)) k = _
    rw [ih _ h.2, value_cons, ite_eq_right h.1]

private theorem run_holds (rs : List (String × Term)) (e : Env) (k : String) (t : Term)
    (ho : ordered rs = true) (hm : (k, t) ∈ rs) :
    value (run rs e) k = eval (run rs e) t := by
  induction rs generalizing e with
  | nil => simp at hm
  | cons p rs ih =>
    obtain ⟨k', t'⟩ := p
    simp only [ordered, Bool.and_eq_true, Bool.not_eq_true', List.contains_eq_mem,
      decide_eq_false_iff_not, List.all_eq_true] at ho
    obtain ⟨⟨hk, hr⟩, ho⟩ := ho
    show value (run rs ((k', eval e t') :: e)) k = eval (run rs ((k', eval e t') :: e)) t
    rcases List.mem_cons.mp hm with heq | hm
    · cases heq
      rw [run_keeps _ _ _ hk, value_cons, ite_eq_left rfl]
      apply eval_congr
      intro x hx
      have hx := hr x hx
      simp only [List.mem_cons, not_or] at hx
      rw [run_keeps _ _ _ hx.2, value_cons, ite_eq_right hx.1]
    · exact ih _ ho hm

set_option maxRecDepth 8192 in
private theorem rules_ordered : ordered rules = true ∧ ordered periodRules = true := by decide +kernel

private theorem rule (args : List Nat) (i : Nat) (k : String) (t : Term) (h : rules[i]? = some (k, t)) :
    value (payroll args) k = eval (payroll args) t :=
  run_holds _ _ _ _ rules_ordered.1 (List.mem_of_getElem? h)

/-- Without Sundays or rest days a new name repeats an earlier one or is absent, which reads as 0. -/
def earlier (k : String) : String :=
  if k ∈ ["taxable", "total"] then "gross"
  else if k ∈ ["sundays", "restDays", "sundayPay", "sundayExempt", "sundayTaxed", "restPay",
    "restExempt", "restTaxed", "extraPay", "extraTaxed"] then ""
  else k

def rename : Term → Term
  | .num n => .num n
  | .ref k => .ref (earlier k)
  | .add a b => .add (rename a) (rename b)
  | .sub a b => .sub (rename a) (rename b)
  | .mul a b => .mul (rename a) (rename b)
  | .div a d => .div (rename a) d
  | .branch a b y n => .branch (rename a) (rename b) (rename y) (rename n)

def Matches (e f : Env) := ∀ k, value e k = value f (earlier k)

private theorem eval_rename (t : Term) (e f : Env) (h : Matches e f) :
    eval e t = eval f (rename t) := by
  induction t <;> simp_all [eval, rename, Matches]

private theorem earlier_eq (k x : String) (hk : earlier k = k ∧ k ≠ "gross" ∧ k ≠ "") :
    earlier x = k ↔ x = k := by
  constructor
  · intro h
    unfold earlier at h
    split at h
    · exact absurd h.symm hk.2.1
    · split at h
      · exact absurd h.symm hk.2.2
      · exact h
  · rintro rfl
    exact hk.1

private theorem run_rename (rs : List (String × Term)) (e f : Env) (h : Matches e f)
    (hk : ∀ k ∈ rs.map Prod.fst, earlier k = k ∧ k ≠ "gross" ∧ k ≠ "") :
    Matches (run rs e) (run (rs.map fun p => (p.1, rename p.2)) f) := by
  induction rs generalizing e f with
  | nil => exact h
  | cons p rs ih =>
    refine ih _ _ ?_ (fun k hm => hk k (List.mem_cons_of_mem _ hm))
    intro x
    have he := earlier_eq p.1 x (hk p.1 (by simp))
    simp only [value_cons, he, eval_rename p.2 e f h, h x]

private theorem run_same (rs : List (String × Term)) (e f : Env) (h : ∀ k, value e k = value f k) :
    ∀ k, value (run rs e) k = value (run rs f) k := by
  induction rs generalizing e f with
  | nil => exact h
  | cons p rs ih =>
    refine ih _ _ ?_
    intro x
    simp only [value_cons, h x, eval_congr p.2 e f (fun k _ => h k)]

private theorem run_append (a b : List (String × Term)) (e : Env) : run (a ++ b) e = run b (run a e) := by
  simp [run]

private theorem value_zeros (e : Env) (a b k : String) :
    value (e ++ [(a, 0), (b, 0)]) k = value e k := by
  induction e with
  | nil => simp only [List.nil_append, value_cons]; split <;> (try split) <;> simp_all [value]
  | cons p e ih =>
    obtain ⟨x, v⟩ := p
    simp only [List.cons_append, value_cons, ih]

private theorem value_absent (names : List String) (args : List Nat) (k : String) (h : k ∉ names) :
    value (names.zip args) k = 0 := by
  induction names generalizing args with
  | nil => simp [value]
  | cons n names ih =>
    simp only [List.mem_cons, not_or] at h
    cases args with
    | nil => simp [value]
    | cons a args => rw [List.zip_cons_cons, value_cons, ite_eq_right h.1, ih args h.2]

private theorem prior_results :
    (resultRules (ref "taxable") (ref "total")).map (fun p => (p.1, rename p.2)) =
      resultRules (ref "gross") (ref "gross") ∧
    (periodResults (ref "taxable") (ref "total")).map (fun p => (p.1, rename p.2)) =
      periodResults (ref "gross") (ref "gross") := by
  constructor <;> rfl

private theorem eval_add (e : Env) (a b : Term) : eval e (a + b) = eval e a + eval e b := rfl
private theorem eval_sub (e : Env) (a b : Term) : eval e (a - b) = eval e a - eval e b := rfl
private theorem eval_mul (e : Env) (a b : Term) : eval e (a * b) = eval e a * eval e b := rfl
private theorem eval_lit (e : Env) (n : Nat) : eval e (OfNat.ofNat n) = n := rfl
private theorem eval_rounded (e : Env) (a : Term) (d : Nat) :
    eval e (rounded a d) = (eval e a + d / 2) / d := rfl
private theorem eval_smaller (e : Env) (a b : Term) :
    eval e (smaller a b) = min (eval e a) (eval e b) := by
  simp only [smaller, eval, Nat.min_def]

-- One list of readings for every rule below. Not each rule uses all of them.
set_option linter.unusedSimpArgs false

private theorem extras_at_zero (e f : Env) (h : ∀ k, value e k = value f k)
    (hz : ∀ k ∈ ["sundays", "restDays", "sundayPay", "sundayExempt", "sundayTaxed", "restPay",
      "restExempt", "restTaxed", "extraPay", "extraTaxed", ""], value f k = 0) :
    Matches (run extraRules e) (run [("minimumOnly", ref "minimumDaily")] f) := by
  have keep := fun k hk => (run_keeps extraRules e k hk).trans (h k)
  have holds := fun i k t (hi : extraRules[i]? = some (k, t)) =>
    run_holds extraRules e k t (by decide) (List.mem_of_getElem? hi)
  have sundays := (keep "sundays" (by decide)).trans (hz _ (by decide))
  have restDays := (keep "restDays" (by decide)).trans (hz _ (by decide))
  have gross := keep "gross" (by decide)
  have minimumDaily := keep "minimumDaily" (by decide)
  have h0 := holds 0 _ _ rfl
  have h1 := holds 1 _ _ rfl
  have h2 := holds 2 _ _ rfl
  have h3 := holds 3 _ _ rfl
  have h4 := holds 4 _ _ rfl
  have h5 := holds 5 _ _ rfl
  have h6 := holds 6 _ _ rfl
  have h7 := holds 7 _ _ rfl
  have h8 := holds 8 _ _ rfl
  simp only [eval_add, eval_sub, eval_mul, eval_lit, eval_smaller, eval_rounded, eval,
    sundays, restDays, gross, minimumDaily, Nat.zero_mul]
    at h0 h1 h2 h3 h4 h5 h6 h7 h8
  simp [h0, h3] at h1 h4
  simp [h0, h1, h3, h4] at h2 h5
  simp [h0, h2, h3, h5] at h6 h7 h8
  intro k
  rw [show run [("minimumOnly", ref "minimumDaily")] f =
    ("minimumOnly", value f "minimumDaily") :: f from rfl]
  by_cases hk : k ∈ extraRules.map Prod.fst
  · simp only [extraRules, List.map_cons, List.map_nil, List.mem_cons, List.not_mem_nil,
      or_false] at hk
    rcases hk with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
      simp [h0, h1, h2, h3, h4, h5, h6, h7, h8, earlier, value_cons, hz]
  · rw [keep k hk]
    simp only [extraRules, List.map_cons, List.map_nil, List.mem_cons, List.not_mem_nil,
      or_false, not_or] at hk
    by_cases hn : k = "sundays" ∨ k = "restDays" ∨ k = "extraPay" ∨ k = "extraTaxed"
    · rcases hn with rfl | rfl | rfl | rfl <;> simp [earlier, value_cons, hz]
    · simp_all [earlier, value_cons]

private theorem period_extras_at_zero (e f : Env) (h : ∀ k, value e k = value f k)
    (hz : ∀ k ∈ ["sundays", "restDays", "sundayPay", "sundayExempt", "sundayTaxed", "restPay",
      "restExempt", "restTaxed", "extraPay", "extraTaxed", ""], value f k = 0) :
    Matches (run periodExtras e) f := by
  intro k
  by_cases hk : k ∈ ["sundays", "restDays", "sundayPay", "sundayExempt", "sundayTaxed", "restPay",
      "restExempt", "restTaxed", "extraPay", "extraTaxed", ""]
  · rw [run_keeps _ _ _ (by revert k; decide), h, hz k hk]
    simp only [List.mem_cons, List.not_mem_nil, or_false] at hk
    rcases hk with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
      simp [earlier, hz]
  · simp only [List.mem_cons, List.not_mem_nil, or_false, not_or] at hk
    simp only [run, periodExtras, List.foldl_cons, List.foldl_nil, value_cons,
      eval_add, eval_sub, eval_mul, eval_lit, eval_smaller, eval_rounded, eval]
    by_cases h1 : k = "total"
    · simp [h1, h, hz, earlier]
    · by_cases h2 : k = "taxable" <;> simp [h1, h2, h, hz, earlier, hk]

/-- With no Sundays and no rest days, every output is the one of the earlier model. -/
theorem no_extras_no_change (args : List Nat) (hl : args.length = 8) (k : String) :
    value (payroll (args ++ [0, 0])) k = value (priorPayroll args) (earlier k) := by
  have hin : inputs.zip (args ++ [0, 0]) =
      priorInputs.zip args ++ [("sundays", 0), ("restDays", 0)] := by
    rw [inputs, List.zip_append (by simp [priorInputs, hl])]; rfl
  unfold payroll priorPayroll rules priorRules
  rw [run_append, run_append, run_append, run_append, ← prior_results.1, hin]
  refine run_rename _ _ _ (extras_at_zero _ _ ?_ ?_) (by decide) k
  · exact run_same _ _ _ (fun k => value_zeros _ _ _ k)
  · intro z hz
    rw [run_keeps _ _ _ ?_, value_absent _ _ _ ?_] <;> revert z <;> decide

/-- A payment without extras is the payment of the earlier model, whatever came before it. -/
theorem no_extras_same_payment (args : List Nat) (hl : args.length = 12) (k : String) :
    value (periodPay (args ++ [0, 0])) k = value (priorPeriodPay args) (earlier k) := by
  have hin : periodInputs.zip (args ++ [0, 0]) =
      priorPeriodInputs.zip args ++ [("extraPay", 0), ("extraTaxed", 0)] := by
    rw [periodInputs, List.zip_append (by simp [priorPeriodInputs, hl])]; rfl
  unfold periodPay priorPeriodPay periodRules priorPeriodRules
  rw [run_append, run_append, run_append, ← prior_results.2, hin]
  refine run_rename _ _ _ (period_extras_at_zero _ _ ?_ ?_) (by decide) k
  · exact run_same _ _ _ (fun k => value_zeros _ _ _ k)
  · intro z hz
    rw [run_keeps _ _ _ ?_, value_absent _ _ _ ?_] <;> revert z <;> decide

/-! What each result satisfies, for all inputs. -/

theorem sunday_parts (args : List Nat) :
    value (payroll args) "sundayExempt" + value (payroll args) "sundayTaxed" =
      value (payroll args) "sundayPay" := by
  have h1 := rule args 10 _ _ rfl
  have h2 := rule args 11 _ _ rfl
  simp only [eval_add, eval_sub, eval_mul, eval_lit, eval_smaller, eval_rounded, eval] at h1 h2
  omega

theorem rest_parts (args : List Nat) :
    value (payroll args) "restExempt" + value (payroll args) "restTaxed" =
      value (payroll args) "restPay" := by
  have h1 := rule args 13 _ _ rfl
  have h2 := rule args 14 _ _ rfl
  simp only [eval_add, eval_sub, eval_mul, eval_lit, eval_smaller, eval_rounded, eval] at h1 h2
  by_cases h : value (payroll args) "minimumDaily" ≤ 0 <;>
    simp only [h, ite_true, ite_false] at h1 <;> omega

/-- LISR 93, XIV: up to four UMA of daily pay, the whole Sunday premium is exempt. -/
theorem sunday_premium_exempt (args : List Nat)
    (h : value (payroll args) "daily" ≤ 4 * value (payroll args) "uma") :
    value (payroll args) "sundayTaxed" = 0 := by
  have h0 := rule args 9 _ _ rfl
  have h1 := rule args 10 _ _ rfl
  have h2 := rule args 11 _ _ rfl
  simp only [eval_add, eval_sub, eval_mul, eval_lit, eval_smaller, eval_rounded, eval] at h0 h1 h2
  have hm := Nat.mul_le_mul_left (value (payroll args) "sundays") h
  rw [Nat.mul_left_comm] at hm
  omega

/-- LISR 93, I, first sentence: all of it is exempt for a minimum wage worker. -/
theorem minimum_rest_exempt (args : List Nat)
    (h : value (payroll args) "minimumDaily" = 1) :
    value (payroll args) "restTaxed" = 0 := by
  have h1 := rule args 13 _ _ rfl
  have h2 := rule args 14 _ _ rfl
  simp only [eval_add, eval_sub, eval_mul, eval_lit, eval_smaller, eval_rounded, eval, h] at h1 h2
  simp at h1
  omega

/-- LISR 93, I, second sentence: half of it, up to five UMA for each rest day. -/
theorem rest_exempt_cap (args : List Nat)
    (h : value (payroll args) "minimumDaily" = 0) :
    value (payroll args) "restExempt" ≤
      value (payroll args) "restDays" * 5 * value (payroll args) "uma" ∧
    2 * value (payroll args) "restExempt" ≤ value (payroll args) "restPay" := by
  have h0 := rule args 12 _ _ rfl
  have h1 := rule args 13 _ _ rfl
  simp only [eval_add, eval_sub, eval_mul, eval_lit, eval_smaller, eval_rounded, eval, h] at h0 h1
  simp only [Nat.le_refl, ite_true] at h1
  have he : value (payroll args) "restPay" =
      2 * (value (payroll args) "restDays" * value (payroll args) "daily") := by
    rw [h0, Nat.mul_right_comm, Nat.mul_comm]
  omega

/-- A minimum wage worker within the first exemption bears no withholding and no IMSS. -/
theorem minimum_keeps_everything (args : List Nat)
    (h : value (payroll args) "minimumDaily" = 1)
    (hd : value (payroll args) "daily" ≤ 4 * value (payroll args) "uma") :
    value (payroll args) "isr" = 0 ∧ value (payroll args) "imss" = 0 ∧
    value (payroll args) "net" = value (payroll args) "total" := by
  have hs := sunday_premium_exempt args hd
  have hr := minimum_rest_exempt args h
  have h0 := rule args 17 _ _ rfl
  have h1 := rule args 26 _ _ rfl
  have h2 := rule args 31 _ _ rfl
  have h3 := rule args 38 _ _ rfl
  have h4 := rule args 39 _ _ rfl
  have h5 := rule args 40 _ _ rfl
  simp only [eval_add, eval_sub, eval_mul, eval_lit, eval_smaller, eval_rounded, eval,
    hs, hr, h] at h0 h1 h2 h3 h4 h5
  simp_all

/-- The receipt closes: net, withholding and worker IMSS are the whole pay. -/
theorem net_adds_up (args : List Nat)
    (h : value (payroll args) "isr" + value (payroll args) "imss" ≤ value (payroll args) "total") :
    value (payroll args) "net" + value (payroll args) "isr" + value (payroll args) "imss" =
      value (payroll args) "total" ∧
    value (payroll args) "total" = value (payroll args) "gross" +
      value (payroll args) "sundayPay" + value (payroll args) "restPay" := by
  have h0 := rule args 16 _ _ rfl
  have h1 := rule args 40 _ _ rfl
  simp only [eval_add, eval_sub, eval_mul, eval_lit, eval_smaller, eval_rounded, eval] at h0 h1
  omega

-- January 1, 2027 worked, in centavos.
def januaryExtras (g border mode sundays restDays : Nat) :=
  payroll [g,0,border,1,0,54355,0,mode,sundays,restDays]

/-- $12,000 a month: $800 more, half of it exempt, and the subsidy is kept. -/
theorem january_first_worked :
    let e := januaryExtras 1200000 0 0 0 1
    value e "restPay" = 80000 ∧ value e "restExempt" = 40000 ∧ value e "restTaxed" = 40000 ∧
    value e "taxable" = 1240000 ∧ value e "credit" = 63550 ∧ value e "isr" = 35464 ∧
    value e "imss" = 31743 ∧ value e "net" = 1212793 := by decide +kernel

/-- The daily minimum, in both zones: the whole double pay is exempt and reaches the worker. -/
theorem minimum_january_first :
    value (januaryExtras 0 0 1 0 1) "restPay" = 69624 ∧
    value (januaryExtras 0 0 1 0 1) "net" = 1079172 + 69624 ∧
    value (januaryExtras 0 1 1 0 1) "net" = 1435021 + 92582 ∧
    value (januaryExtras 0 1 1 0 1) "isr" = 0 := by decide +kernel

/-- $30,000 a month with two Sundays: both caps bind, two UMA and five UMA. -/
theorem both_caps_bind :
    let e := januaryExtras 3000000 0 0 2 1
    value e "sundayPay" = 50000 ∧ value e "sundayExempt" = 2 * 11731 ∧
    value e "restPay" = 200000 ∧ value e "restExempt" = 5 * 11731 ∧
    value e "taxable" = 3167883 ∧ value e "isr" = 487825 ∧ value e "net" = 2676271 := by
  decide +kernel

/-- The taxed half counts for the subsidy limit: 30 cents more of salary pass it. -/
theorem rest_day_passes_the_limit :
    value (januaryExtras 1228950 0 0 0 1) "taxable" ≤ limit ∧
    value (januaryExtras 1228950 0 0 0 1) "credit" = 63550 ∧
    limit < value (januaryExtras 1228980 0 0 0 1) "taxable" ∧
    value (januaryExtras 1228980 0 0 0 1) "credit" = 0 := by decide +kernel

end Cases.Nomina2027
