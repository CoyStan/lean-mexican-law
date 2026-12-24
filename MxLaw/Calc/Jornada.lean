import MxLaw.Calc.Core
import MxLaw.Kernel.DefeasibleMx
import MxLaw.Gen.L_cpeum
import MxLaw.Gen.L_reforma_laboral

/-!
# MxLaw.Calc.Jornada: `jornada_2027`

Ordinary and overtime hours of a week from 2026 to 2030, with the functions of `MxLaw.Jornada2027`
under every reading that the facts leave open. It does not choose a reading.

The week is given day by day (`daily_half_hours`) or as a total, which is then spread evenly over the
days worked. The spread changes the overtime of a day, so it is reported as an assumption.
-/

namespace MxLaw.Calc.Jornada

open Lean (Json)
open MxLaw.Jornada2027

/-- `total` half-hours over `days` days, with the remainder on the first ones. -/
def spread (total days : Nat) : List Nat :=
  List.replicate (total % days) (total / days + 1) ++
    List.replicate (days - total % days) (total / days)

def weekOf (kind : ShiftKind) (hours : List Nat) : WeekSchedule := ⟨hours.map fun h => ⟨kind, h⟩⟩

private theorem sumEffective_append (a b : List DayEntry) :
    sumEffectiveDays (a ++ b) = sumEffectiveDays a + sumEffectiveDays b := by
  induction a with
  | nil => simp [sumEffectiveDays]
  | cons d ds ih => simp [sumEffectiveDays, ih, Nat.add_assoc]

private theorem sumEffective_replicate (kind : ShiftKind) (n h : Nat) :
    sumEffectiveDays (List.replicate n ⟨kind, h⟩) = n * h := by
  induction n with
  | zero => simp [sumEffectiveDays]
  | succ n ih => simp [List.replicate_succ, sumEffectiveDays, ih, Nat.succ_mul, Nat.add_comm]

/-- Spreading a total over the days worked neither adds nor loses hours. -/
theorem spread_keeps_total (kind : ShiftKind) (total days : Nat) (hd : 0 < days) :
    totalEffective (weekOf kind (spread total days)) = total := by
  simp only [totalEffective, weekOf, spread, List.map_append, List.map_replicate,
    sumEffective_append, sumEffective_replicate]
  have hlt : total % days ≤ days := Nat.le_of_lt (Nat.mod_lt _ hd)
  have hdiv := Nat.div_add_mod total days
  rw [Nat.mul_add, Nat.mul_one, Nat.sub_mul]
  have hle : total % days * (total / days) ≤ days * (total / days) := Nat.mul_le_mul_right _ hlt
  show ((total % days * (total / days) + total % days +
    (days * (total / days) - total % days * (total / days)) : Nat) = total)
  omega

/-- **The bands add up to the week.** Ordinary, double, triple and excess hours of the output are all
    the hours worked, under every reading. -/
theorem bands_add_up (w : WeekSchedule) (y : TransitionYear) (r : Art58Reading)
    (t : Art68Threshold) :
    totalOrdinary w y r +
      (art66Hours w y r t + art68Hours w y r t + beyond68Hours w y r t) = totalEffective w := by
  rw [overtime_tier_partition, hours_conservation]

def years : List (String × TransitionYear) :=
  [("2026", .y2026), ("2027", .y2027), ("2028", .y2028), ("2029", .y2029), ("2030", .y2030)]

def yearOf : Nat → Option TransitionYear
  | 2026 => some .y2026 | 2027 => some .y2027 | 2028 => some .y2028
  | 2029 => some .y2029 | 2030 => some .y2030 | _ => none

def shifts : List (String × ShiftKind) :=
  [("diurna", .diurna), ("nocturna", .nocturna), ("mixta", .mixta)]

def art58Name : Art58Reading → String
  | .dailyCapBinds => "daily_cap_binds"
  | .agreementRedistributes => "agreement_redistributes"

def art68Name : Art68Threshold → String
  | .cuartoFigure => "transitorio_cuarto_figure"
  | .art66Literal => "art_66_twelve_hours"

def readingJson (w : WeekSchedule) (y : TransitionYear) (r : Art58Reading) (t : Art68Threshold) :
    Json :=
  let overtime : Nat := totalOvertime w y r
  .mkObj
    [ ("art_58_reading", art58Name r)
    , ("art_68_reading", art68Name t)
    , ("ordinary_half_hours", (totalOrdinary w y r : Nat))
    , ("overtime_half_hours", overtime)
    , ("double_half_hours", (art66Hours w y r t : Nat))
    , ("triple_half_hours", (art68Hours w y r t : Nat))
    , ("beyond_art_68_half_hours", (beyond68Hours w y r t : Nat))
    , ("overtime_pay_in_half_hour_wages",
        match overtimePayWithRate w y r t .undetermined with
        | some p => ((p : Nat) : Json)
        | none => .null)
    , ("over_transition_figure", decide (cuartoWeeklyOvertime y < overtime))
    , ("over_constitutional_limit", decide (cpeumOvertimeCeiling < overtime)) ]

def resolutionJson : MxLaw.Kernel.Defeasible.Resolution Nat → Json
  | .noRule => "no_rule"
  | .decided _ => "decided"
  | .escalationNeeded => "escalation_needed"

def basis (y : TransitionYear) : Json := .mkObj
  [ ("law_editions", .mkObj
      [ ("cpeum", MxLaw.Gen.L_cpeum.law.edition)
      , ("reforma-laboral", MxLaw.Gen.L_reforma_laboral.law.edition) ])
  , ("articles", strings
      [ "CPEUM Art. 123-A frs. IV and XI", "LFT Arts. 58, 61, 66, 67 and 68"
      , "LFT transitorios Segundo and Cuarto (DOF 2026-05-01)" ])
  , ("instruments", strings ["DOF 2026-03-03 (5781417)", "DOF 2026-05-01 (5786537)"])
  , ("parameters", .mkObj
      [ ("ordinary_weekly_half_hours", (segundoWeeklyOrdinary y : Nat))
      , ("transition_overtime_half_hours", (cuartoWeeklyOvertime y : Nat))
      , ("constitutional_overtime_half_hours", (cpeumOvertimeCeiling : Nat)) ]) ]

/-- Hours per day, from one of the two ways of giving the week. -/
def readWeek : Read (List Nat × Bool) := do
  let daily ← given? "daily_half_hours"
  let total ← given? "weekly_half_hours"
  match daily, total with
  | some d, none =>
    if (← given? "days_worked").isSome then
      report "days_worked" .invalid "do not give it together with daily_half_hours"
    match d.getArr? with
    | .ok arr =>
      if arr.size == 0 then report "daily_half_hours" .invalid "at least one day is required"
      if 6 < arr.size then
        report "daily_half_hours" .unsupported "work on the seventh day has its own rules (LFT Arts. 69 to 75), which are not in the model"
      let hours ← arr.toList.mapM (natIn "daily_half_hours" 0 48)
      return (hours, false)
    | .error _ =>
      report "daily_half_hours" .invalid "must be a list of half-hours, one number per day"
      return ([], false)
  | none, some v =>
    let total ← natIn "weekly_half_hours" 0 336 v
    let days ← natOr "days_worked" 1 7 6
    if days == 7 then
      report "days_worked" .unsupported "work on the seventh day has its own rules (LFT Arts. 69 to 75), which are not in the model"
    if 48 * days < total then
      report "weekly_half_hours" .invalid "more hours than the days worked have"
    return (spread total days, true)
  | some _, some _ =>
    report "weekly_half_hours" .invalid "give either weekly_half_hours or daily_half_hours"
    return ([], false)
  | none, none =>
    report "weekly_half_hours" .invalid "required, unless daily_half_hours is given"
    return ([], false)

def run : Read Report := do
  onlyFields
    ["year", "weekly_half_hours", "days_worked", "daily_half_hours", "shift", "art_58_agreement"]
  let yearNum ← match ← given? "year" with
    | some v => natIn "year" 2026 2030 v
    | none => do report "year" .invalid "required"; pure 2026
  let y := (yearOf yearNum).getD .y2026
  let kind ← oneOfOr "shift" shifts .diurna
  let agreement ← boolOr "art_58_agreement" false
  let (hours, evenly) ← readWeek
  let w := weekOf kind hours
  let art58 : List Art58Reading :=
    if agreement then [.dailyCapBinds, .agreementRedistributes] else [.dailyCapBinds]
  let art68 : List Art68Threshold := [.cuartoFigure, .art66Literal]
  let pays := art58.flatMap fun r => art68.map fun t =>
    (art66Hours w y r t, art68Hours w y r t, beyond68Hours w y r t)
  let diverge68 := art58.any fun r =>
    tierOvertime (overtimeByDay w y r) y .cuartoFigure !=
      tierOvertime (overtimeByDay w y r) y .art66Literal
  let diverge58 := agreement &&
    totalOvertime w y .dailyCapBinds != totalOvertime w y .agreementRedistributes
  let long := (hours.filter (fun h => decide (art68DailyCeiling < h))).length
  let overLimit := art58.any fun r => decide (cpeumOvertimeCeiling < totalOvertime w y r)
  let overFigure := art58.any fun r => decide (cuartoWeeklyOvertime y < totalOvertime w y r)
  let excess := pays.any fun p => p.2.2 != 0
  let warnings : List Warning :=
    (if diverge68 then [⟨"art_68_readings_diverge", "The two readings of the overtime threshold in LFT Art. 68 give different double and triple hours for this week. No reading is chosen."⟩] else []) ++
    (if diverge58 then [⟨"art_58_readings_diverge", "With a written agreement under LFT Art. 58, the readings differ on whether hours above the daily length of Art. 61 are overtime."⟩] else []) ++
    (if overLimit then [⟨"over_constitutional_limit", "Overtime exceeds the 12 weekly hours of CPEUM Art. 123-A fr. XI under some reading."⟩] else []) ++
    (if overFigure then [⟨"over_transition_figure", "Overtime exceeds the weekly figure of transitorio Cuarto for the year under some reading."⟩] else []) ++
    (if 0 < long then [⟨"over_daily_ceiling", "Some day exceeds the 12 hours of ordinary and overtime work of LFT Art. 68."⟩] else []) ++
    (if excess then [⟨"pay_undetermined_beyond_art_68", "Some hours fall beyond the bands of LFT Art. 68. Their rate is left undetermined and the pay is null."⟩] else []) ++
    (if evenly then [⟨"even_spread_assumed", "The weekly total was spread evenly over the days worked. Another distribution can change the overtime."⟩] else []) ++
    [⟨"scope", "Adult worker, one employer, full week. Excludes the seventh day, mandatory rest days, breaks and the wage divisor of transitorio Séptimo."⟩]
  return {
    result := .mkObj
      [ ("readings", .arr (art58.flatMap fun r => art68.map (readingJson w y r)).toArray)
      , ("art_68_readings_diverge", diverge68)
      , ("art_58_readings_diverge", diverge58)
      , ("pay_resolution", resolutionJson
          (MxLaw.Kernel.Defeasible.resolve (fun _ => true)
            (MxLaw.Kernel.DefeasibleMx.payRules false w y .dailyCapBinds)))
      , ("days_over_twelve_hours", long) ]
    inputsEcho := .mkObj
      [ ("year", yearNum)
      , ("daily_half_hours", .arr (hours.map fun (h : Nat) => (h : Json)).toArray)
      , ("weekly_half_hours", (totalEffective w : Nat))
      , ("shift", nameOf shifts kind)
      , ("art_58_agreement", agreement) ]
    basis := basis y
    warnings := warnings
    theorems :=
      [ ``MxLaw.Calc.Jornada.bands_add_up
      , ``MxLaw.Calc.Jornada.spread_keeps_total
      , ``MxLaw.Jornada2027.constitutional_compatibility
      , ``MxLaw.Jornada2027.ordinary_cap_strictly_decreasing
      , ``MxLaw.Jornada2027.ordinary_capped_by_segundo
      , ``MxLaw.Jornada2027.transition_convergence_2030
      , ``MxLaw.Jornada2027.art68_threshold_ambiguity_2027
      , ``MxLaw.Jornada2027.art58_distribution_ambiguity_2027
      , ``MxLaw.Kernel.DefeasibleMx.pay_decided_iff_readings_agree
      , ``MxLaw.Kernel.DefeasibleMx.overtime_limit_agrees_with_transition ] }

end MxLaw.Calc.Jornada
