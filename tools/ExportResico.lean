import Cases.Resico2027
import Lean.Data.Json
open Cases.Resico2027 Lean

-- Same postfix notation as tools/ExportNomina.lean: total Nat subtraction and a four-argument <= selector.
def tokens : Cases.Nomina2027.Term → List String
  | .num n => [toString n]
  | .ref k => [k]
  | .add a b => tokens a ++ tokens b ++ ["+"]
  | .sub a b => tokens a ++ tokens b ++ ["-"]
  | .mul a b => tokens a ++ tokens b ++ ["*"]
  | .div a d => tokens a ++ [toString d, "/"]
  | .branch a b y n => tokens a ++ tokens b ++ tokens y ++ tokens n ++ ["?"]

/-- Every bracket edge and its neighbours, the edges of the yearly cap, and the worked cases. -/
def examples : List (List Nat) := Id.run do
  let mut rows := [[4000000,600000,0,1,0,0], [12000000,5400000,0,1,0,0], [18000000,13500000,0,0,0,0],
    [4000000,600000,10000,1,0,0], [4000000,1600000,10000,1,0,0], [8000000,4500000,0,1,0,0],
    [6000000,4500000,0,0,12000000,0], [0,0,0,0,0,0], [0,100000,0,0,5000000,0], [0,0,10000,1,0,3000000]]
  for i in [1,2500000,2500001,5000000,5000001,8333333,8333334,20833333,20833334,41666666,41666667,
            45454545,45454546,50000001,250000001,500000000] do
    for expenses in [0, 9*i/16, 9*i/16+1, i, 2*i] do
      for (pm, services) in [(0,0), (10000,0), (10000,1), (6562,1), (6563,1), (3333,1)] do
        rows := [i,expenses,pm,services,0,0] :: rows
  for i in [1234567,7654321,33333333] do
    for (atZero, exempt) in [(0,1), (999999,0), (12345678,7654321)] do
      for (pm, services) in [(0,1), (4999,1), (10000,0)] do
        rows := [i,i/3,pm,services,atZero,exempt] :: rows
  return rows

def main : IO Unit := do
  let results := examples.map fun args => (args, ((resico args).take rules.length).reverse.map Prod.snd)
  IO.println <| Json.compress <| Json.mkObj [
    ("inputs", toJson inputs), ("rules", toJson (rules.map fun p => (p.1, tokens p.2))),
    ("limit", toJson cap), ("cases", toJson results)]
