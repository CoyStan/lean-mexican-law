import Lean.Data.Json

/-!
# MxLaw.Calc.Core: input reading and report format of `mxlaw-calc`

Nothing here is a statutory rule. A calculator reads a JSON object with this module, calls the
functions of the proof modules, and returns a `Report`.

- Every problem of the input is reported, not only the first one, and then there is no result.
- A field that the calculator does not know is an error. It may be a fact that changes the answer.
- A value that was not given and got a default is listed in `defaulted_inputs`.
- Amounts are integers (centavos, half-hours, days). A number with decimals is rejected.
- Theorem names are written as checked names: the module does not compile if one does not exist.
-/

namespace MxLaw.Calc

open Lean (Json Name)

inductive IssueKind where
  /-- The value is malformed, impossible, or missing. -/
  | invalid
  /-- The value makes sense and the model does not cover it. -/
  | unsupported
  deriving DecidableEq, Repr

structure Issue where
  field : String
  kind : IssueKind
  reason : String

structure Warning where
  code : String
  message : String

structure Report where
  result : Json := .null
  inputsEcho : Json := .null
  defaulted : List String := []
  basis : Json := .null
  warnings : List Warning := []
  issues : List Issue := []
  theorems : List Name := []

def disclaimer : String :=
  "Output of a formal model over pinned texts. Not legal advice and not a statement of vigencia."

def Report.status (r : Report) : String :=
  if r.issues.isEmpty then "ok"
  else if r.issues.any (·.kind == .invalid) then "invalid_input"
  else "unsupported"

def strings (l : List String) : Json := .arr (l.map Json.str).toArray

/-- With any issue there is no result, no warning about it and no theorem behind it. -/
def Report.withoutResult (r : Report) : Report :=
  if r.issues.isEmpty then r else { r with result := .null, warnings := [], theorems := [] }

def Report.toJson (calculator : String) (r₀ : Report) : Json :=
  let r := r₀.withoutResult
  .mkObj
    [ ("schema_version", 1)
    , ("engine", "mxlaw-calc")
    , ("calculator", calculator)
    , ("status", r.status)
    , ("result", r.result)
    , ("inputs_echo", r.inputsEcho)
    , ("defaulted_inputs", strings r.defaulted)
    , ("edition_and_basis", r.basis)
    , ("interpretive_warnings", .arr (r.warnings.map fun w =>
        Json.mkObj [("code", w.code), ("message", w.message)]).toArray)
    , ("unsupported_inputs", .arr (r.issues.map fun i =>
        Json.mkObj [("field", i.field), ("reason", i.reason),
          ("kind", if i.kind == .invalid then "invalid" else "unsupported")]).toArray)
    , ("theorem_ids", strings (r.theorems.map toString))
    , ("disclaimer", disclaimer) ]

/-! ## Reading the input -/

structure Log where
  issues : List Issue := []
  defaulted : List String := []

/-- Reads fields of one JSON object. A failed read records an issue and goes on with a placeholder,
    which never reaches a result because of the issue. -/
abbrev Read := ReaderT Json (StateM Log)

def report (field : String) (kind : IssueKind) (reason : String) : Read PUnit :=
  modify fun l => { l with issues := l.issues ++ [⟨field, kind, reason⟩] }

def markDefault (field : String) : Read PUnit :=
  modify fun l => { l with defaulted := l.defaulted ++ [field] }

def given? (field : String) : Read (Option Json) := do
  return ((← read).getObjVal? field).toOption

def hasIssues : Read Bool := do return !(← get).issues.isEmpty

def onlyFields (known : List String) : Read PUnit := do
  match (← read) with
  | .obj kvs =>
    for (k, _) in kvs.toList do
      unless known.contains k do
        report k .unsupported s!"unknown field; known fields: {", ".intercalate known}"
  | _ => report "input" .invalid "the input must be a JSON object"

def natIn (field : String) (lo hi : Nat) (v : Json) : Read Nat := do
  match v.getNat? with
  | .ok n =>
    if lo ≤ n ∧ n ≤ hi then return n
    report field .unsupported s!"outside the supported range {lo} to {hi}"
    return lo
  | .error _ =>
    report field .invalid "must be a non-negative integer, without decimals or quotes"
    return lo

def reqNat (field : String) (lo hi : Nat) : Read Nat := do
  match ← given? field with
  | some v => natIn field lo hi v
  | none => report field .invalid "required"; return lo

def optNat? (field : String) (lo hi : Nat) : Read (Option Nat) := do
  match ← given? field with
  | some v => some <$> natIn field lo hi v
  | none => return none

def natOr (field : String) (lo hi default : Nat) : Read Nat := do
  match ← optNat? field lo hi with
  | some n => return n
  | none => markDefault field; return default

def boolOf (field : String) (v : Json) : Read Bool := do
  match v with
  | .bool b => return b
  | _ => report field .invalid "must be true or false"; return false

def reqBool (field : String) : Read Bool := do
  match ← given? field with
  | some v => boolOf field v
  | none => report field .invalid "required"; return false

def boolOr (field : String) (default : Bool) : Read Bool := do
  match ← given? field with
  | some v => boolOf field v
  | none => markDefault field; return default

def oneOf {α : Type} (field : String) (options : List (String × α)) (placeholder : α) (v : Json) :
    Read α := do
  match v.getStr?.toOption.bind fun s => options.lookup s with
  | some a => return a
  | none =>
    report field .invalid s!"must be one of: {", ".intercalate (options.map (·.1))}"
    return placeholder

def reqOneOf {α : Type} (field : String) (options : List (String × α)) (placeholder : α) :
    Read α := do
  match ← given? field with
  | some v => oneOf field options placeholder v
  | none =>
    report field .invalid s!"required; one of: {", ".intercalate (options.map (·.1))}"
    return placeholder

def oneOfOr {α : Type} (field : String) (options : List (String × α)) (default : α) : Read α := do
  match ← given? field with
  | some v => oneOf field options default v
  | none => markDefault field; return default

def nameOf {α : Type} [BEq α] (options : List (String × α)) (a : α) : Json :=
  match options.find? (·.2 == a) with
  | some (s, _) => s
  | none => .null

/-- Runs a calculator. `echo` is the input as it was received. -/
def runRead (input : Json) (body : Read Report) : Report :=
  let (r, log) := (body.run input).run {}
  { r with issues := log.issues, defaulted := log.defaulted,
           inputsEcho := if log.issues.isEmpty then r.inputsEcho else input }

end MxLaw.Calc
