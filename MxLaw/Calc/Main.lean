import MxLaw.Calc.Apologia
import MxLaw.Calc.Isr
import MxLaw.Calc.Jornada
import MxLaw.Calc.Liquidacion

/-!
# mxlaw-calc

Reads one JSON request and writes one JSON report.

    mxlaw-calc '{"calculator": "isr_payroll_2026", "input": {"gross_monthly_cents": 1149267}}'
    mxlaw-calc < request.json
    mxlaw-calc --list

Exit codes: 0 with a result, 2 for an invalid input, 3 for a valid input outside the model. The report
is written in the three cases. The request format is described in `docs/CALCULATOR_MCP.md`.
-/

namespace MxLaw.Calc

open Lean (Json)

def calculators : List (String × Read Report) :=
  [ ("isr_payroll_2026", Isr.run), ("jornada_2027", Jornada.run)
  , ("liquidacion_laboral", Liquidacion.run), ("apologia_33", Apologia.run) ]

def failure (input : Json) (field reason : String) : Json :=
  Report.toJson "" { inputsEcho := input, issues := [⟨field, .invalid, reason⟩] }

def answer (request : String) : Json :=
  match Json.parse request with
  | .error e => failure .null "request" s!"not valid JSON: {e}"
  | .ok req =>
    match req.getObjValAs? String "calculator", req.getObjVal? "input" with
    | .ok name, .ok input =>
      match calculators.lookup name with
      | some body => (runRead input body).toJson name
      | none => failure req "calculator"
          s!"must be one of: {", ".intercalate (calculators.map (·.1))}"
    | _, _ => failure req "request" "must be an object with calculator (string) and input (object)"

def exitCode (report : Json) : UInt32 :=
  match report.getObjValAs? String "status" with
  | .ok "ok" => 0
  | .ok "unsupported" => 3
  | _ => 2

end MxLaw.Calc

open MxLaw.Calc in
def main (args : List String) : IO UInt32 := do
  match args with
  | ["--list"] =>
    IO.println (strings (calculators.map (·.1))).compress
    return 0
  | [] | [_] =>
    let request ← match args with
      | [r] => pure r
      | _ => (← IO.getStdin).readToEnd
    let report := answer request
    IO.println report.compress
    return exitCode report
  | _ =>
    IO.eprintln "usage: mxlaw-calc [--list | REQUEST_JSON]   (without arguments, reads stdin)"
    return 2
