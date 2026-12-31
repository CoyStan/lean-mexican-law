import Cases.Nomina2027
import Lean.Data.Json
open Cases.Nomina2027 Lean

-- Postfix, with total Nat subtraction and a four-argument <= selector.
def tokens : Cases.Nomina2027.Term → List String
  | .num n => [toString n]
  | .ref k => [k]
  | .add a b => tokens a ++ tokens b ++ ["+"]
  | .sub a b => tokens a ++ tokens b ++ ["-"]
  | .mul a b => tokens a ++ tokens b ++ ["*"]
  | .div a d => tokens a ++ [toString d, "/"]
  | .branch a b y n => tokens a ++ tokens b ++ tokens y ++ tokens n ++ ["?"]

-- Sundays and rest days worked: each alone, both, and the most the page admits.
def extraDays : List (List Nat) := [[1,0],[5,0],[0,1],[0,2],[2,1],[5,2]]

def examples : List (List Nat) := Id.run do
  let mut rows := []
  for b in [0,1] do
    for y in [0,4,5,10,60] do
      for g in [1044360,1044361,1058864,1058865,1058866,1259802,1259803,1269938,1269939,1269940,1388730,1388731,1408017,1408018,1408019,
                1464464,1464465,1753364,1753365,3536283,3536284,5573668,5573669,
                8384876,10641050,10641051,14188066,14188067,42564199,42564200,100000000] do
        if b == 0 || g >= 1388730 then
          rows := [g,y,b,1,0,54355,0,0,0,0] :: rows
  for m in [2,4,12] do
    for g in [1044360,1269939,1269940,1900000,9900000] do
      rows := [g,2,0,m,12200,1500000,300,0,0,0] :: rows
  for m in List.range 12 do
    for b in [0,1] do
      for mode in [1,2] do
        rows := [0,0,b,m+1,12200,54355,0,mode,0,0] :: rows
  for x in extraDays do
    -- 1228950 and 1228980 stay within and pass the subsidy limit with one rest day.
    -- 1407720 and 1407750 pay four UMA a day and one cent more.
    for g in [1044360,1200000,1228950,1228980,1407720,1407750,3000000,100000000] do
      rows := ([g,0,0,1,0,54355,0,0] ++ x) :: rows
    for g in [1388730,1408018,3000000] do
      rows := ([g,3,1,1,0,54355,0,0] ++ x) :: rows
    for b in [0,1] do
      for mode in [1,2] do
        rows := ([0,0,b,1,0,54355,0,mode] ++ x) :: rows
    for g in [1044360,1250000,3000000] do
      rows := ([g,2,0,5,12200,1500000,300,0] ++ x) :: rows
    -- A UMA low enough to tax the premium of a minimum wage worker.
    rows := ([1044360,0,0,5,8000,54355,0,0] ++ x) :: rows
  return rows

-- Capture entire payment sequences, including the state passed to the next date.
def sequences : List ((List Nat) × List (List Nat × List Nat)) := Id.run do
  let mut rows := []
  for (month, sundays, restDays) in [(1,0,0),(2,0,0),(4,0,0),(1,0,1),(1,2,1)] do
    for salary in [1044360,1044361,1050000,1088519,1269938,1269939,1269940,1500000,
                   1800000,2400000,3000000,4000000,6200000,9000000,13000000,20000000,50000000,100000000] do
      let e := payroll [salary,0,0,month,12200,54355,0,0,sundays,restDays]
      for span in [7,10,15] do
        for weekday in (if span == 7 && restDays == 0 then [1,5] else [5]) do
          -- January begins Friday, February Monday, April Thursday.
          let start := if month == 1 then 5 else if month == 2 then 1 else 4
          let first := (weekday + 7 - start) % 7 + 1
          let count := if span == 7 then (value e "days" - first) / 7 + 1 else 30 / span
          let mut prev : Env := []
          let mut ledger := []
          for i in List.range count do
            -- The month closes with the last payment, which settles its Sundays and rest days.
            let settled := fun k => if i + 1 == count then value e k - value e "gross" else 0
            let args := [salary, value e "minimumOnly", value e "imss", value e "umaM",
                         value e "subRate", span, count, i+1, value prev "accGross",
                         value prev "accQuota", value prev "accCredit", value prev "accIsr",
                         settled "total", settled "taxable"]
            prev := periodPay args
            ledger := (args, (prev.take periodRules.length).reverse.map Prod.snd) :: ledger
          rows := ([salary,month,span,weekday,sundays,restDays], ledger.reverse) :: rows
  return rows

def main : IO Unit := do
  let results := examples.map fun args =>
    (args, ((payroll args).take rules.length).reverse.map Prod.snd)
  IO.println <| Json.compress <| Json.mkObj [
    ("inputs", toJson inputs), ("rules", toJson (rules.map fun p => (p.1, tokens p.2))),
    ("periods", Json.mkObj [("inputs", toJson periodInputs),
      ("rules", toJson (periodRules.map fun p => (p.1, tokens p.2))), ("cases", toJson sequences)]),
    ("limit", toJson limit), ("cases", toJson results)]
