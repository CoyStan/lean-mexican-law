import Cases.LiquidacionLaboral

/-! Ordinary 2027 salary, one employer and one full calendar month. See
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

def tariff (extract : TramoArt96 → Nat) (table : List TramoArt96 := tarifaMensualArt96_2026) : Term :=
  table.foldr (fun t rest =>
    match t.limiteSuperior with
    | some hi => branch (ref "gross") (num hi) (num (extract t)) rest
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
-- Only fixed pay uses "monthly". No variable pay or other compensation.
def inputs := ["monthly", "years", "border", "month", "umaDay", "risk", "stateRate", "payMode"]
def rules : List (String × Term) :=
  let g := ref "gross"
  let u := ref "uma"
  let d := ref "days"
  let s := ref "sbc"
  let b := ref "base"
  let rate := fun (n : Term) => rounded (b * n) 100000
  let excess := fun (n : Term) => rounded (ref "excess" * n) 100000
  let sm := ref "minimum"
  let fixed := fun (y n : Term) => branch (ref "payMode") 0 y n
  [("minimum", branch (ref "border") 0 (num smgGeneral2027) (num smgZlfn2027)),
   ("days", calendarDays),
   ("equivalent", equivalent sm),
   ("gross", fixed (ref "monthly") (branch (ref "payMode") 1 (sm * d) (ref "equivalent"))),
   ("uma", branch (ref "month") 1 (num MxLaw.Params.umaDaily2026) (ref "umaDay")),
   ("umaM", monthlyUma u),
   ("vacation", vacations),
   ("daily", fixed (rounded g 30) sm),
   -- Compare the unrounded contractual daily rate. A one-cent increase
   -- in monthly pay can round back to the same daily amount.
   ("minimumDaily", fixed (same g (sm * 30)) 1),
   ("minimumOnly", ref "minimumDaily"),
   ("integrated", rounded (ref "daily" * (3800000 + ref "vacation" * 2500)) 3650000),
   ("sbc", cap (ref "integrated") u),
   ("base", s * d),
   ("excess", (s - 3*u) * d),
   ("lower", tariff TramoArt96.limiteInferior),
   ("fee", tariff TramoArt96.cuotaFija),
   ("marginal", tariff TramoArt96.tasaBps),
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
   ("net", g - ref "isr" - ref "imss"),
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
   ("state", rounded (g * ref "stateRate") 10000),
   ("cost", g + ref "employer" + ref "housing" + ref "state")]

def payroll (args : List Nat) : Env :=
  rules.foldl (fun e p => (p.1, eval e p.2) :: e) (inputs.zip args)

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
-- Fixed salary only. Round cumulative shares so the last payment retains every cent.
def periodInputs := ["contract", "minimumOnly", "monthlyImss", "umaM", "subRate",
  "span", "count", "idx", "prevGross", "prevQuota", "prevCredit", "prevIsr"]

def share (amount : Term) (n : Nat) :=
  rounded (amount * ref "idx") n - rounded (amount * (ref "idx" - 1)) n

def periodRules : List (String × Term) :=
  let span := ref "span"
  let pick := fun (a b c : Term) => branch span 7 a (branch span 10 b c)
  let column := fun (f : TramoArt96 → Nat) => pick (tariff f table7) (tariff f table10) (tariff f table15)
  let salary := ref "contract"
  let imss := ref "monthlyImss"
  let raw := ref "umaM" * ref "subRate"
  let cumulative := ref "accGross"
  [("gross", pick (rounded (salary * 7) 30) (share salary 3) (share salary 2)),
   ("accGross", ref "prevGross" + ref "gross"),
   ("lower", column TramoArt96.limiteInferior),
   ("fee", column TramoArt96.cuotaFija),
   ("marginal", column TramoArt96.tasaBps),
   ("tax", branch (ref "minimumOnly") 0
     (ref "fee" + rounded ((ref "gross" - ref "lower") * ref "marginal") 10000) 0),
   ("prorated", rounded (raw * span * 10) 3040000),
   ("quota", available cumulative (smaller (ref "prorated") (rounded raw 10000 - ref "prevQuota"))),
   ("accQuota", available cumulative (ref "prevQuota" + ref "quota")),
   ("credit", applied (ref "tax") (ref "quota")),
   ("reversal", branch cumulative (num limit) 0 (ref "prevCredit")),
   ("accCredit", ref "prevCredit" + ref "credit" - ref "reversal"),
   ("isr", ref "tax" - ref "credit" + ref "reversal"),
   ("accIsr", ref "prevIsr" + ref "isr"),
   ("imss", pick (branch (ref "count") 4 (share imss 4) (share imss 5)) (share imss 3) (share imss 2)),
   ("net", ref "gross" - ref "isr" - ref "imss")]

def periodPay (args : List Nat) : Env :=
  periodRules.foldl (fun e p => (p.1, eval e p.2) :: e) (periodInputs.zip args)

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

end Cases.Nomina2027
