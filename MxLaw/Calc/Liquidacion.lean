import MxLaw.Calc.Core
import MxLaw.JurisprudenciaLaboral
import Cases.LiquidacionLaboral

/-!
# MxLaw.Calc.Liquidacion: `liquidacion_laboral`

Severance and final pay with the engine of `Cases.LiquidacionLaboral`, and back pay with the two
readings of LFT Art. 48 in `MxLaw.JurisprudenciaLaboral`.

`Cases/` is a quarantined track. This module reads its engine and no module of enacted law imports
this one, so the quarantine of `MxLaw.lean` stays as it was.

The amounts of UMA and minimum wage are pinned for separations from 2026-02-01 to 2027-01-31. Any
other date is rejected.
-/

namespace MxLaw.Calc.Liquidacion

open Lean (Json)
open Cases.LiquidacionLaboral

def separations : List (String × TipoSeparacion) :=
  [ ("despido_injustificado", .despidoInjustificado), ("renuncia_voluntaria", .renunciaVoluntaria)
  , ("rescision_imputable_al_patron", .rescisionPatron) ]

def zones : List (String × ZonaSalarial) :=
  [("general", .general), ("frontera_norte", .fronteraNorte)]

def fechaKey (f : Fecha) : Nat := 10000 * f.year + 100 * f.month + f.day

def validFecha (f : Fecha) : Bool :=
  decide (1 ≤ f.month ∧ f.month ≤ 12 ∧ 1 ≤ f.day ∧ f.day ≤ daysInMonth f.year f.month)

def parseFecha (s : String) : Option Fecha :=
  match s.splitOn "-" with
  | [y, m, d] =>
    if y.length == 4 && m.length == 2 && d.length == 2 &&
        [y, m, d].all (fun p => p.toList.all Char.isDigit) then
      match y.toNat?, m.toNat?, d.toNat? with
      | some y, some m, some d => if validFecha ⟨y, m, d⟩ then some ⟨y, m, d⟩ else none
      | _, _, _ => none
    else none
  | _ => none

def pad (width n : Nat) : String :=
  let s := toString n
  String.ofList (List.replicate (width - s.length) '0') ++ s

def fechaStr (f : Fecha) : String := s!"{pad 4 f.year}-{pad 2 f.month}-{pad 2 f.day}"

/-- Parameters in force on the day of separation, if they are pinned. -/
def paramsFor (separation : Fecha) : Option ParametrosLiquidacion :=
  let k := fechaKey separation
  if 20260201 ≤ k ∧ k ≤ 20261231 then some params2026
  else if 20270101 ≤ k ∧ k ≤ 20270131 then some paramsEnero2027
  else none

/-- **For 2026 the calculator is the audited engine.** The parameterized version with the values of 2026
    returns what `calcularLiquidacion` returns, for every input. -/
theorem params_2026_engine_is_audited_engine (e : EntradaLiquidacion) :
    calcularLiquidacionCon params2026 e = calcularLiquidacion e := rfl

/-- The totals of the output are the sums of its parts, with any parameters. -/
theorem totals_add_up (p : ParametrosLiquidacion) (e : EntradaLiquidacion) :
    let r := calcularLiquidacionCon p e
    r.totalBruto = r.finiquitoBruto + r.separacionBruto ∧
    r.finiquitoBruto =
      r.salariosPendientes + r.aguinaldoProporcional + r.vacacionesTotal + r.primaVacacional +
        r.fondoAhorro ∧
    r.separacionBruto =
      r.indemnizacion90Dias + r.indemnizacion20DiasMonto + r.primaAntiguedadMonto := by
  exact ⟨rfl, rfl, rfl⟩

/-- **Month ends lose no day.** From 2024-08-31 to 2026-03-01 there are one year, six months and one
    day, because the sixth month ends on 2026-02-28. The fraction exceeds six months and LISR Art. 93
    fr. XIII counts two years. One day earlier it counts one. -/
theorem month_end_fraction_over_six_months :
    let t := antiguedadCalendario ⟨2024, 8, 31⟩ ⟨2026, 3, 1⟩
    let before := antiguedadCalendario ⟨2024, 8, 31⟩ ⟨2026, 2, 28⟩
    (t.aniosCompletos, t.mesesAdicionales, t.diasAdicionales) = (1, 6, 1) ∧
    aniosServicioIsr t.aniosCompletos t.fraccionMayor6Meses = 2 ∧
    aniosServicioIsr before.aniosCompletos before.fraccionMayor6Meses = 1 := by
  decide

def reqFecha (field : String) : Read Fecha := do
  match ← given? field with
  | some v =>
    match v.getStr?.toOption.bind parseFecha with
    | some f => return f
    | none => report field .invalid "must be an existing date written as YYYY-MM-DD"
  | none => report field .invalid "required"
  return ⟨2026, 2, 1⟩

/-- Wages from the dismissal to the payment (LFT Art. 48), under both readings of the 2% interest. -/
def backPay (monthly months : Nat) : Json :=
  let simple : Nat := MxLaw.JurisprudenciaLaboral.backPayScjnSimple monthly months
  let compound : Nat := MxLaw.JurisprudenciaLaboral.backPayLiteralCompound monthly months
  .mkObj
    [ ("months", months), ("monthly_salary_cents", monthly)
    , ("scjn_simple_interest_cents", simple)
    , ("literal_compound_interest_cents", compound)
    , ("readings_diverge", decide (simple ≠ compound)) ]

def basis (p : ParametrosLiquidacion) (january2027 : Bool) : Json := .mkObj
  [ ("law_editions", .mkObj
      [ ("reforma-laboral", MxLaw.Gen.L_reforma_laboral.law.edition)
      , ("lisr", MxLaw.Gen.L_lisr.law.edition) ])
  , ("articles", strings
      [ "LFT Arts. 48, 50, 52, 76, 80, 84, 87, 89, 162, 485, 486, 516 and 518"
      , "LISR Arts. 93 frs. XIII and XIV, 95 and 96" ])
  , ("instruments", strings
      [ if january2027 then "CONASAMI minimum wages in force from 2027-01-01"
        else "CONASAMI minimum wages in force from 2026-01-01"
      , "INEGI UMA 2026 (DOF 2026-01-09)", "RMF 2026 Anexo 8 (DOF 2025-12-28)" ])
  , ("parameters", .mkObj
      [ ("uma_daily_cents", (p.umaDaily : Nat)), ("smg_general_daily_cents", (p.smgGeneral : Nat))
      , ("smg_zlfn_daily_cents", (p.smgZlfn : Nat)) ])
  , ("period", if january2027 then "2027-01-01 to 2027-01-31" else "2026-02-01 to 2026-12-31") ]

def resultJson (r : ResultadoLiquidacion) (tenure15 : Bool) : Json := .mkObj
  [ ("tenure", .mkObj
      [ ("complete_years", r.antiguedad.aniosCompletos)
      , ("extra_months", r.antiguedad.mesesAdicionales)
      , ("extra_days", r.antiguedad.diasAdicionales)
      , ("days_since_anniversary", r.antiguedad.diasFraccionAnio)
      , ("days_in_calendar_year", r.antiguedad.diasAnioCalendario) ])
  , ("sdi_cents", (r.sdi : Nat))
  , ("indemnizacion_90_dias_cents", (r.indemnizacion90Dias : Nat))
  , ("indemnizacion_20_dias_por_anio_cents", (r.indemnizacion20DiasMonto : Nat))
  , ("prima_antiguedad", .mkObj
      [ ("amount_cents", (r.primaAntiguedadMonto : Nat))
      , ("daily_base_cents", (r.salarioBasePrimaDiario : Nat))
      , ("capped_at_two_minimum_wages", r.topePrimaAplicado)
      , ("fifteen_complete_years", tenure15) ])
  , ("aguinaldo_proporcional_cents", (r.aguinaldoProporcional : Nat))
  , ("vacaciones", .mkObj
      [ ("days_for_current_year", r.diasVacacionesAnioCurso)
      , ("pending_cents", (r.vacacionesPendientes : Nat))
      , ("proportional_cents", (r.vacacionesProporcionales : Nat))
      , ("total_cents", (r.vacacionesTotal : Nat)) ])
  , ("prima_vacacional_cents", (r.primaVacacional : Nat))
  , ("salarios_pendientes_cents", (r.salariosPendientes : Nat))
  , ("finiquito_gross_cents", (r.finiquitoBruto : Nat))
  , ("separation_gross_cents", (r.separacionBruto : Nat))
  , ("total_gross_cents", (r.totalBruto : Nat))
  , ("isr", .mkObj
      [ ("separation_exempt_cents", (r.exencionSeparacion : Nat))
      , ("on_finiquito_cents", (r.isrFiniquito : Nat))
      , ("on_separation_cents", (r.isrSeparacion : Nat))
      , ("total_cents", (r.isrTotal : Nat)) ])
  , ("total_net_estimate_cents", (r.netoEstimado : Nat))
  , ("art_518_two_month_limit", fechaStr r.limitePrescripcionArt518)
  , ("art_516_one_year_limit", fechaStr r.limitePrescripcionArt516) ]

def run : Read Report := do
  onlyFields
    [ "separation", "zone", "daily_salary_cents", "hire_date", "separation_date"
    , "aguinaldo_days", "prima_vacacional_bps", "pending_vacation_days", "pending_wages_cents"
    , "fixed_daily_benefits_cents", "twenty_days_per_year", "back_pay_months"
    , "back_pay_monthly_salary_cents" ]
  let tipo ← reqOneOf "separation" separations .renunciaVoluntaria
  let zona ← reqOneOf "zone" zones .general
  let salary ← reqNat "daily_salary_cents" 1 10000000000
  let hire ← reqFecha "hire_date"
  let sep ← reqFecha "separation_date"
  let aguinaldo ← natOr "aguinaldo_days" 0 365 15
  if aguinaldo < 15 then report "aguinaldo_days" .invalid "LFT Art. 87 sets a minimum of 15 days"
  let pvBps ← natOr "prima_vacacional_bps" 0 100000 2500
  if pvBps < 2500 then
    report "prima_vacacional_bps" .invalid "LFT Art. 80 sets a minimum of 25% (2500)"
  let pending ← natOr "pending_vacation_days" 0 365 0
  let wages ← natOr "pending_wages_cents" 0 1000000000000 0
  let benefits ← natOr "fixed_daily_benefits_cents" 0 10000000000 0
  let twenty ← boolOr "twenty_days_per_year" false
  let months ← optNat? "back_pay_months" 0 240
  let monthly ← optNat? "back_pay_monthly_salary_cents" 1 1000000000000
  if months.isSome != monthly.isSome then
    report "back_pay_months" .invalid
      "back_pay_months and back_pay_monthly_salary_cents go together"
  if tipo == .renunciaVoluntaria && months.isSome then
    report "back_pay_months" .invalid "LFT Art. 48 does not give back pay on resignation"
  if tipo == .renunciaVoluntaria && twenty then
    report "twenty_days_per_year" .invalid "LFT Art. 50 does not apply to resignation"
  if fechaKey sep < fechaKey hire then
    report "separation_date" .invalid "earlier than hire_date"
  if fechaKey hire < 19700501 then
    report "hire_date" .unsupported "service before the LFT of 1970-05-01 has transitional rules that are not in the model"
  let params ← match paramsFor sep with
    | some p => pure p
    | none => do
      report "separation_date" .unsupported "UMA and minimum wage are pinned only for 2026-02-01 to 2027-01-31"
      pure params2026
  let january2027 := decide (20270101 ≤ fechaKey sep)
  let entrada : EntradaLiquidacion :=
    { tipo := tipo, zona := zona, salarioDiario := salary, fechaIngreso := hire
      fechaSeparacion := sep, diasAguinaldo := aguinaldo, primaVacacionalBps := pvBps
      vacacionesPendientesDias := pending, salariosPendientes := wages
      prestacionesDiariasFijas := benefits, aplica20Dias := twenty }
  -- With issues the input may be out of the range of the engine, and there is no result anyway.
  if ← hasIssues then return {}
  let r := calcularLiquidacionCon params entrada
  let years := r.antiguedad.aniosCompletos
  let warnings : List Warning :=
    (if tipo == .renunciaVoluntaria && years < 15 then [⟨"resignation_under_15_years", "On resignation the prima de antiguedad needs 15 complete years of service (LFT Art. 162 fr. III). It is zero here."⟩] else []) ++
    (if r.topePrimaAplicado then [⟨"prima_antiguedad_capped", "The daily base of the prima de antiguedad is capped at two minimum wages (LFT Arts. 485 and 486)."⟩] else []) ++
    (if decide (salary < smgZonaCon params zona) then [⟨"salary_below_minimum_wage", "The daily salary is below the minimum wage of the zone. Only the prima de antiguedad was raised to it."⟩] else []) ++
    (if tipo == .rescisionPatron && !twenty then [⟨"twenty_days_not_included", "LFT Art. 52 refers to Art. 50, which adds 20 days per year for indefinite contracts. They are not included because twenty_days_per_year is false."⟩] else []) ++
    (if tipo == .despidoInjustificado then [⟨"reinstatement_alternative", "Three months of salary are the alternative to reinstatement (LFT Art. 48). The 20 days per year depend on the case (LFT Arts. 49 and 50)."⟩] else []) ++
    (match months with
      | some _ => [⟨"back_pay_not_in_total", "Back pay is reported apart and is not added to the total. The interest of LFT Art. 48 is simple under SCJN 2a./J. 165/2016. The compound reading is shown for comparison."⟩]
      | none => []) ++
    [ ⟨"scope", "Indefinite contract of a permanent worker (LFT Arts. 50 fr. II and 162). Excludes fixed-term contracts, digital platforms, collective agreements and social security."⟩
    , ⟨"isr_is_an_estimate", "Withholding follows LISR Arts. 95 and 96 with amounts rounded half up. The annual return can change it."⟩
    , ⟨"time_limits", "Limits are counted by calendar months. Conciliation suspends them (LFT Art. 521) and non-working days can extend them (LFT Art. 522)."⟩ ]
  return {
    result := (resultJson r (decide (15 ≤ years))).setObjVal! "back_pay"
      (match months, monthly with
        | some m, some s => backPay s m
        | _, _ => .null)
    inputsEcho := .mkObj
      [ ("separation", nameOf separations tipo), ("zone", nameOf zones zona)
      , ("daily_salary_cents", salary), ("hire_date", fechaStr hire)
      , ("separation_date", fechaStr sep), ("aguinaldo_days", aguinaldo)
      , ("prima_vacacional_bps", pvBps), ("pending_vacation_days", pending)
      , ("pending_wages_cents", wages), ("fixed_daily_benefits_cents", benefits)
      , ("twenty_days_per_year", twenty)
      , ("back_pay_months", match months with | some m => (m : Json) | none => .null)
      , ("back_pay_monthly_salary_cents",
          match monthly with | some m => (m : Json) | none => .null) ]
    basis := basis params january2027
    warnings := warnings
    theorems :=
      [ ``MxLaw.Calc.Liquidacion.totals_add_up
      , ``MxLaw.Calc.Liquidacion.month_end_fraction_over_six_months
      , ``Cases.LiquidacionLaboral.corpus_lft_lisr_y_parametros_2026_verificados
      , ``Cases.LiquidacionLaboral.vacaciones_dignas_monotona
      , ``Cases.LiquidacionLaboral.renuncia_menor_15_sin_prima_ni_indemnizacion
      , ``Cases.LiquidacionLaboral.isr_exencion_fraccion_mayor_seis_meses
      , ``Cases.LiquidacionLaboral.prescripcion_art518_cierre_fin_de_mes ] ++
      (if january2027 then
        [ ``Cases.LiquidacionLaboral.parametros_enero_2027_verificados
        , ``Cases.LiquidacionLaboral.prima_antiguedad_enero_2027_no_menor_2026 ]
      else
        [ ``MxLaw.Calc.Liquidacion.params_2026_engine_is_audited_engine
        , ``Cases.LiquidacionLaboral.neto_no_supera_bruto
        , ``Cases.LiquidacionLaboral.prima_antiguedad_topada_dos_smg
        , ``Cases.LiquidacionLaboral.renuncia_15_anios_con_prima ]) ++
      (match months with
        | some _ =>
          [ ``MxLaw.JurisprudenciaLaboral.art48_readings_agree_up_to_13_months
          , ``MxLaw.JurisprudenciaLaboral.art48_compound_ge_simple ]
        | none => []) }

end MxLaw.Calc.Liquidacion
