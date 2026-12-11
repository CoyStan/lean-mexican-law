import MxLaw.ImssNomina2026
import MxLaw.ParchesVerificados

/-!
Deterministic Lean 4 exporter for `reviews/track1_reform_curves.json`.
Evaluates every curve point directly using the verified Lean 4 payroll definitions in
`MxLaw.ImssNomina2026` and `MxLaw.ParchesVerificados` (all amounts in centavos, 30-day month).

Run:
  lake build MxLaw.ParchesVerificados
  lake env lean --run tools/export_reform_curves.lean > reviews/track1_reform_curves.json
-/

open MxLaw.ImssNomina2026
open MxLaw.ParchesVerificados

def rangeStep (start stop step : Nat) : List Nat :=
  let count := if stop >= start then (stop - start) / step + 1 else 0
  (List.range count).map (fun i => start + i * step)

def insertSortedUnique (x : Nat) : List Nat → List Nat
  | [] => [x]
  | y :: ys =>
    if x < y then x :: y :: ys
    else if x == y then y :: ys
    else y :: insertSortedUnique x ys

def sortUnique (xs : List Nat) : List Nat :=
  xs.foldl (fun acc x => insertSortedUnique x acc) []

def generalGrid : List Nat :=
  let base := rangeStep 947500 1480000 2500
  let specials := [945120, 945121, 950000, 987737, 1145120, 1149266, 1149267, 1295000, 1449266]
  sortUnique (specials ++ base)

def zlfnGrid : List Nat :=
  let base := rangeStep 1325000 2150000 2500
  let specials := [1322610, 1322611, 1502962, 2122610]
  sortUnique (specials ++ base)

def jsonNatList (xs : List Nat) : String :=
  "[" ++ String.intercalate ", " (xs.map toString) ++ "]"

def jsonCurve (id leanName : String) (grid : List Nat) (fn : Nat → Nat) : String :=
  let vals := grid.map fn
  "        {\"id\": \"" ++ id ++ "\", \"lean\": \"" ++ leanName ++ "\", \"net\": " ++ jsonNatList vals ++ "}"

def main : IO Unit := do
  let gGrid := generalGrid
  let zGrid := zlfnGrid
  let gCurves := [
    jsonCurve "current_law" "MxLaw.ImssNomina2026.realNetPayWithArt96Shield" gGrid realNetPayWithArt96Shield,
    jsonCurve "partial_no_art96_fix" "MxLaw.ParchesVerificados.realNetPayPartialTwoCliffPatch" gGrid realNetPayPartialTwoCliffPatch,
    jsonCurve "smooth3_w2000_w3000" "MxLaw.ParchesVerificados.realNetPayThreeCliffPatch" gGrid realNetPayThreeCliffPatch,
    jsonCurve "rev_neutral_symmetric_taper" "MxLaw.ParchesVerificados.realNetPayRevNeutralSymmetricTaper" gGrid realNetPayRevNeutralSymmetricTaper
  ]
  let zCurves := [
    jsonCurve "current_law" "MxLaw.ImssNomina2026.realNetPayWithArt96ShieldZlfn" zGrid realNetPayWithArt96ShieldZlfn,
    jsonCurve "partial_no_art96_fix" "MxLaw.ParchesVerificados.realNetPayPartialTwoCliffPatchZlfn" zGrid realNetPayPartialTwoCliffPatchZlfn,
    jsonCurve "zlfn_ramp_8k" "MxLaw.ParchesVerificados.realNetPayZlfnPatch" zGrid realNetPayZlfnPatch
  ]
  let out := String.intercalate "\n" [
    "{",
    "  \"schema_version\": 1,",
    "  \"base_commit\": \"46852ba75a7f9726650eefe7ed6dc04ad3d8cfa8\",",
    "  \"unit\": \"centavos\",",
    "  \"month_days\": 30,",
    "  \"zones\": {",
    "    \"general\": {",
    "      \"gross\": " ++ jsonNatList gGrid ++ ",",
    "      \"curves\": [",
    String.intercalate ",\n" gCurves,
    "      ]",
    "    },",
    "    \"zlfn\": {",
    "      \"gross\": " ++ jsonNatList zGrid ++ ",",
    "      \"curves\": [",
    String.intercalate ",\n" zCurves,
    "      ]",
    "    }",
    "  }",
    "}"
  ]
  IO.println out
