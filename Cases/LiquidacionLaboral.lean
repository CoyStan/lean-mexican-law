import MxLaw.Basic
import MxLaw.Params
import MxLaw.Gen.L_reforma_laboral
import MxLaw.Gen.L_lisr

/-!
# Cases.LiquidacionLaboral

**QUARANTINED TOPICAL CASE STUDY (STRICTLY SEPARATE FROM `MxLaw/` AND `summary.json`).**

Exact integer-centavo (`Centavos := Nat`, `$0.01 MXN = 1`) formalization of Mexican severance,
finiquito, ISR withholding estimation, and labor prescription rules grounded in:

- **Ley Federal del Trabajo (`reforma-laboral`, edition `2026-05-14`):**
  Arts. `33, 48, 49, 50, 51, 52, 76, 80, 84, 87, 89, 90, 162, 485, 486, 516, 518, 521, 522`.
- **Ley del Impuesto sobre la Renta (`lisr`, edition `2026-11-13`):**
  Arts. `27` (fr. XI), `93` (frs. XI, XIII and XIV), `95`, `96`.
- **Official 2026 pinned external parameters** (recorded with exact URL, retrieval date, and
  SHA-256 in `reviews/liquidacion_laboral/sources_manifest.json`):
  - CONASAMI 2026 Salarios Minimos (`$315.04/day` General, `$440.87/day` ZLFN, eff. `2026-01-01`).
  - INEGI / DOF UMA 2026 (`$117.31/day`, DOF `2026-01-09`, eff. `2026-02-01`).
  - SAT / DOF Anexo 8 RMF 2026 monthly Art. 96 tariff (`11` brackets, DOF `2025-12-28`).

## Epistemic Boundary

This module verifies exact arithmetic and structural properties of the encoded LFT/LISR rules
against the pinned corpus and 2026 parameters. It does not constitute legal advice, a binding
tax determination, or an official statement of vigencia.

Zero `sorry`, zero `native_decide`, standard Lean axioms only (`propext`, `Classical.choice`,
`Quot.sound`).
-/

namespace Cases.LiquidacionLaboral

set_option maxRecDepth 100000

open MxLaw

/-- Exact monetary amount in centavos (`100 = $1.00 MXN`). -/
abbrev Centavos := Nat

/-- Basis points (`10000 = 100.00%`, `2500 = 25.00%`). -/
abbrev Bps := Nat

-- ===========================================================================
-- 1. PINNED 2026 OFFICIAL PARAMETERS (EXACT INTEGER CENTAVOS & BASIS POINTS)
-- ===========================================================================

/-- INEGI / DOF 2026 daily UMA (`$117.31 MXN`, DOF 2026-01-09, eff. 2026-02-01). -/
abbrev uma2026 : Centavos := MxLaw.Params.umaDaily2026

/-- CONASAMI 2026 daily General Minimum Wage (`$315.04 MXN`, eff. 2026-01-01). -/
abbrev smgGeneral2026 : Centavos := MxLaw.Params.smgGeneral2026

/-- CONASAMI 2026 daily Border Zone (ZLFN) Minimum Wage (`$440.87 MXN`, eff. 2026-01-01). -/
abbrev smgZlfn2026 : Centavos := MxLaw.Params.smgZlfn2026

/-- Geographic minimum wage zone under CONASAMI 2026 resolution. -/
inductive ZonaSalarial where
  | general
  | fronteraNorte
  deriving Repr, DecidableEq

/-- Applicable 2026 daily minimum wage by zone. -/
def smgZona : ZonaSalarial → Centavos
  | .general       => smgGeneral2026
  | .fronteraNorte => smgZlfn2026

/-- Separation mode governing statutory indemnity and prima de antiguedad eligibility. -/
inductive TipoSeparacion where
  | despidoInjustificado
  | renunciaVoluntaria
  | rescisionPatron
  deriving Repr, DecidableEq

/-- Exact half-up integer division in `Nat` (`0` if `den = 0`). -/
def divRound (num den : Nat) : Nat :=
  if den = 0 then 0 else (num + den / 2) / den

/-- Single bracket of the monthly Art. 96 LISR tariff (Anexo 8 RMF 2026, DOF 2025-12-28). -/
structure TramoArt96 where
  limiteInferior : Centavos
  limiteSuperior : Option Centavos
  cuotaFija      : Centavos
  tasaBps        : Bps
  deriving Repr, DecidableEq

/-- Exact 11-bracket monthly tariff applicable during 2026 (Art. 96 LISR, Anexo 8 RMF 2026,
    DOF 2025-12-28, codigo 5777219). All limits and fixed fees are in exact centavos; rates
    are in basis points (`10000 = 100.00%`). -/
def tarifaMensualArt96_2026 : List TramoArt96 :=
  [ { limiteInferior := 1,        limiteSuperior := some 84459,    cuotaFija := 0,        tasaBps := 192  }
  , { limiteInferior := 84460,    limiteSuperior := some 716851,   cuotaFija := 1622,     tasaBps := 640  }
  , { limiteInferior := 716852,   limiteSuperior := some 1259802,  cuotaFija := 42095,    tasaBps := 1088 }
  , { limiteInferior := 1259803,  limiteSuperior := some 1464464,  cuotaFija := 101168,   tasaBps := 1600 }
  , { limiteInferior := 1464465,  limiteSuperior := some 1753364,  cuotaFija := 133914,   tasaBps := 1792 }
  , { limiteInferior := 1753365,  limiteSuperior := some 3536283,  cuotaFija := 185684,   tasaBps := 2136 }
  , { limiteInferior := 3536284,  limiteSuperior := some 5573668,  cuotaFija := 566516,   tasaBps := 2352 }
  , { limiteInferior := 5573669,  limiteSuperior := some 10641050, cuotaFija := 1045709,  tasaBps := 3000 }
  , { limiteInferior := 10641051, limiteSuperior := some 14188066, cuotaFija := 2565923,  tasaBps := 3200 }
  , { limiteInferior := 14188067, limiteSuperior := some 42564199, cuotaFija := 3700969,  tasaBps := 3400 }
  , { limiteInferior := 42564200, limiteSuperior := none,          cuotaFija := 13348854, tasaBps := 3500 }
  ]

-- ===========================================================================
-- 2. CORPUS ANCHORING AGAINST PINNED MxLaw.Gen DECLARATIONS (LFT & LISR)
-- ===========================================================================

/-- True iff `law.articles` contains a non-repealed article with normalized key `k`. -/
def hasActiveArticle (l : Law) (k : String) : Bool :=
  l.articles.any (fun u => u.key == k && !u.repealed)

/-- All 19 active LFT articles modeled by this formal engine. -/
def lftKeyArticles : List String :=
  ["33", "48", "49", "50", "51", "52", "76", "80", "84", "87", "89", "90",
   "162", "485", "486", "516", "518", "521", "522"]

/-- All 4 active LISR articles modeled by this formal engine. -/
def lisrKeyArticles : List String :=
  ["27", "93", "95", "96"]

/-- Theorem 1: Directly kernel-verified corpus anchoring for enacted LFT (`reforma-laboral`,
    `2026-05-14`), LISR (`lisr`, `2026-11-13`), active presence and `Nodup` of all 23 cited
    articles, and pinned 2026 official monetary indices and Art. 96 tariff structure. -/
theorem corpus_lft_lisr_y_parametros_2026_verificados :
    MxLaw.Gen.L_reforma_laboral.law.id = "reforma-laboral" ∧
    MxLaw.Gen.L_reforma_laboral.law.edition = "2026-05-14" ∧
    MxLaw.Gen.L_reforma_laboral.law.articles.length = 1266 ∧
    MxLaw.Gen.L_reforma_laboral.law.transitorios.length = 13 ∧
    lftKeyArticles.all (hasActiveArticle MxLaw.Gen.L_reforma_laboral.law) = true ∧
    lftKeyArticles.Nodup ∧
    MxLaw.Gen.L_lisr.law.id = "lisr" ∧
    MxLaw.Gen.L_lisr.law.edition = "2026-11-13" ∧
    MxLaw.Gen.L_lisr.law.articles.length = 242 ∧
    MxLaw.Gen.L_lisr.law.transitorios.length = 2 ∧
    lisrKeyArticles.all (hasActiveArticle MxLaw.Gen.L_lisr.law) = true ∧
    lisrKeyArticles.Nodup ∧
    uma2026 = 11731 ∧
    smgGeneral2026 = 31504 ∧
    smgZlfn2026 = 44087 ∧
    tarifaMensualArt96_2026.length = 11 := by
  decide +kernel

-- ===========================================================================
-- 3. EXACT GREGORIAN CALENDAR & PRESCRIPTION MATH (LFT ARTS. 516, 518, 521, 522)
-- ===========================================================================

/-- Proleptic Gregorian calendar date (`year >= 1`, `1 <= month <= 12`, `1 <= day <= 31`). -/
structure Fecha where
  year  : Nat
  month : Nat
  day   : Nat
  deriving Repr, DecidableEq

/-- Gregorian leap year predicate. -/
def isLeapYear (y : Nat) : Bool :=
  (y % 4 == 0 && y % 100 != 0) || (y % 400 == 0)

/-- Number of calendar days in `(y, m)`. -/
def daysInMonth (y m : Nat) : Nat :=
  match m with
  | 1 | 3 | 5 | 7 | 8 | 10 | 12 => 31
  | 4 | 6 | 9 | 11 => 30
  | 2 => if isLeapYear y then 29 else 28
  | _ => 30

/-- Exact Gregorian day count from civil date using Howard Hinnant's integer algorithm
    (shifted to `Nat`, exact for all dates with `year >= 1`). -/
def toEpochDay (f : Fecha) : Nat :=
  let y := if f.month ≤ 2 then f.year - 1 else f.year
  let era := y / 400
  let yoe := y - era * 400
  let mAdj := if f.month > 2 then f.month - 3 else f.month + 9
  let doy := (153 * mAdj + 2) / 5 + f.day - 1
  let doe := yoe * 365 + yoe / 4 - yoe / 100 + doy
  era * 146097 + doe

/-- Calendar month addition with exact month-end clamping (`addMonthsClamped (2025-12-31) 2 = 2026-02-28`,
    `addMonthsClamped (2027-12-31) 2 = 2028-02-29`). Implements LFT Arts. 518 and 522
    (months regulated by their calendar length; term runs from the day following separation
    and closes on the corresponding calendar day `deltaMonths` later). -/
def addMonthsClamped (f : Fecha) (deltaMonths : Nat) : Fecha :=
  let totalMonths := f.year * 12 + (f.month - 1) + deltaMonths
  let targetYear := totalMonths / 12
  let targetMonth := totalMonths % 12 + 1
  let maxDay := daysInMonth targetYear targetMonth
  { year := targetYear, month := targetMonth, day := min f.day maxDay }

/-- LFT Art. 518 prescription deadline: 2 calendar months running from the day following separation
    (subject to suspension upon filing solicitud de conciliacion prejudicial per Art. 521 fr. III,
    and business-day extension if the final day is non-working per Art. 522). -/
def prescripcionArt518 (fechaSeparacion : Fecha) : Fecha :=
  addMonthsClamped fechaSeparacion 2

/-- LFT Art. 516 general prescription deadline: 1 year (12 calendar months) for accrued labor
    benefits (aguinaldo, vacaciones, prima vacacional, unpaid wages). -/
def prescripcionArt516 (fechaSeparacion : Fecha) : Fecha :=
  addMonthsClamped fechaSeparacion 12

/-- Exact calendar tenure decomposition computed from `fechaIngreso` and `fechaSeparacion`. -/
structure Antiguedad where
  aniosCompletos       : Nat
  mesesAdicionales     : Nat
  diasAdicionales      : Nat
  diasFraccionAnio     : Nat
  diasAnioCalendario   : Nat
  fraccionMayor6Meses  : Bool
  deriving Repr, DecidableEq

/-- Computes exact calendar years, remaining months and days, exact days elapsed since the last
    work anniversary, days worked in the separation calendar year (inclusive, capped at 365),
    and the LISR Art. 93 fr. XIII `> 6 months` flag. -/
def antiguedadCalendario (ingreso separacion : Fecha) : Antiguedad :=
  let epIng := toEpochDay ingreso
  let epSep := toEpochDay separacion
  if epSep < epIng then
    { aniosCompletos := 0, mesesAdicionales := 0, diasAdicionales := 0,
      diasFraccionAnio := 0, diasAnioCalendario := 0, fraccionMayor6Meses := false }
  else
    let (dRem, borrowMonth) :=
      if separacion.day ≥ ingreso.day then
        (separacion.day - ingreso.day, 0)
      else
        let prevMonth := if separacion.month > 1 then separacion.month - 1 else 12
        let prevYear := if separacion.month > 1 then separacion.year else separacion.year - 1
        -- The last completed month ends on the last day of a month shorter than `ingreso.day`.
        let prevDays := daysInMonth prevYear prevMonth
        (separacion.day + (prevDays - min ingreso.day prevDays), 1)
    let sepMonthsTotal := separacion.year * 12 + (separacion.month - 1) - borrowMonth
    let ingMonthsTotal := ingreso.year * 12 + (ingreso.month - 1)
    let diffMonths := sepMonthsTotal - ingMonthsTotal
    let anios := diffMonths / 12
    let meses := diffMonths % 12
    let annivYear := ingreso.year + anios
    let annivDay := min ingreso.day (daysInMonth annivYear ingreso.month)
    let lastAnniv : Fecha := { year := annivYear, month := ingreso.month, day := annivDay }
    let diasFraccion := epSep - toEpochDay lastAnniv
    let jan1 : Fecha := { year := separacion.year, month := 1, day := 1 }
    let epStartCal := max epIng (toEpochDay jan1)
    let diasCal := min 365 (epSep - epStartCal + 1)
    let gt6 := (meses > 6) || (meses == 6 && dRem > 0)
    { aniosCompletos := anios
    , mesesAdicionales := meses
    , diasAdicionales := dRem
    , diasFraccionAnio := diasFraccion
    , diasAnioCalendario := diasCal
    , fraccionMayor6Meses := gt6 }

-- ===========================================================================
-- 4. STATUTORY LFT FORMULAS (VACACIONES DIGNAS, SDI, INDEMNIZACIONES, PRIMA)
-- ===========================================================================

/-- LFT Art. 76 (Vacaciones Dignas): statutory paid vacation days for service year `anios`:
    `1 -> 12, 2 -> 14, 3 -> 16, 4 -> 18, 5 -> 20, 6..10 -> 22, 11..15 -> 24, 16..20 -> 26,
    21..25 -> 28, 26..30 -> 30, +2 every 5 years`. Year `0` maps to the first-year statutory
    floor of `12` days. -/
def vacacionesDignasDias (anios : Nat) : Nat :=
  if anios ≤ 1 then 12
  else if anios = 2 then 14
  else if anios = 3 then 16
  else if anios = 4 then 18
  else if anios = 5 then 20
  else 22 + 2 * ((anios - 6) / 5)

/-- LFT Arts. 84 and 89: exact integer Salario Diario Integrado (SDI) combining daily base wage,
    proportional aguinaldo (`diasAguinaldo / 365`), proportional prima vacacional
    (`diasVacacionesAnuales * primaVacacionalBps / 3650000`), and optional fixed daily perks. -/
def sdiIntegracion (salarioDiario : Centavos) (diasAguinaldo : Nat)
    (diasVacacionesAnuales : Nat) (primaVacacionalBps : Bps)
    (prestacionesDiariasFijas : Centavos) : Centavos :=
  let numerador :=
    salarioDiario * (3650000 + diasAguinaldo * 10000 + diasVacacionesAnuales * primaVacacionalBps)
  divRound numerador 3650000 + prestacionesDiariasFijas

/-- LFT Arts. 485 and 486: daily base wage for Prima de Antiguedad, floored at `1 * SMG` and
    strictly capped at `2 * SMG` of the applicable wage zone. -/
def salarioBasePrima (z : ZonaSalarial) (salarioDiario : Centavos) : Centavos :=
  min (max salarioDiario (smgZona z)) (2 * smgZona z)

/-- LFT Arts. 48 and 50 fr. III: 90 days of SDI on unjustified dismissal or employer-attributable
    rescission (Arts. 51/52); `0` on voluntary resignation. -/
def indemnizacionConstitucional (tipo : TipoSeparacion) (sdi : Centavos) : Centavos :=
  match tipo with
  | .renunciaVoluntaria   => 0
  | .despidoInjustificado => 90 * sdi
  | .rescisionPatron      => 90 * sdi

/-- LFT Art. 50 fr. II: 20 days of SDI per year of service (with proportional fraction), payable
    only when `tipo != .renunciaVoluntaria` AND `aplica20Dias = true` (refusal of reinstatement /
    Art. 49 / Art. 51-52 rescission). -/
def indemnizacion20Dias (tipo : TipoSeparacion) (aplica20Dias : Bool)
    (sdi : Centavos) (aniosCompletos diasFraccionAnio : Nat) : Centavos :=
  match tipo with
  | .renunciaVoluntaria => 0
  | .despidoInjustificado | .rescisionPatron =>
    if aplica20Dias then
      divRound (sdi * 20 * (aniosCompletos * 365 + diasFraccionAnio)) 365
    else 0

/-- LFT Arts. 162, 485, 486: 12 days per year of service (with proportional fraction) at
    `salarioBasePrima`. On voluntary resignation, payable ONLY when `aniosCompletos >= 15`
    (Art. 162 fr. III); always payable on dismissal or Art. 51/52 rescission. -/
def primaAntiguedad (z : ZonaSalarial) (tipo : TipoSeparacion)
    (salarioDiario : Centavos) (aniosCompletos diasFraccionAnio : Nat) : Centavos :=
  let base := salarioBasePrima z salarioDiario
  let diasEquiv := aniosCompletos * 365 + diasFraccionAnio
  match tipo with
  | .renunciaVoluntaria =>
    if aniosCompletos < 15 then 0
    else divRound (base * 12 * diasEquiv) 365
  | .despidoInjustificado | .rescisionPatron =>
    divRound (base * 12 * diasEquiv) 365

-- ===========================================================================
-- 5. STATUTORY LISR FORMULAS (ARTS. 93 FR. XIII & XIV, 95, 96)
-- ===========================================================================

/-- LISR Art. 93 fr. XIII: years of service for the `90 * UMA` separation exemption.
    Any fraction strictly greater than 6 months counts as a full additional year. -/
def aniosServicioIsr (aniosCompletos : Nat) (fraccionMayor6Meses : Bool) : Nat :=
  aniosCompletos + if fraccionMayor6Meses then 1 else 0

/-- LISR Art. 93 fr. XIII separation exemption ceiling (`90 * UMA * aniosServicioIsr`, capped at
    actual separation payment). -/
def exencionSeparacionIsr (montoSeparacion : Centavos) (aniosCompletos : Nat)
    (fraccionMayor6Meses : Bool) : Centavos :=
  min montoSeparacion (90 * uma2026 * aniosServicioIsr aniosCompletos fraccionMayor6Meses)

/-- LISR Art. 93 fr. XIV aguinaldo exemption ceiling (`30 * UMA`, capped at aguinaldo). -/
def exencionAguinaldoIsr (aguinaldo : Centavos) : Centavos :=
  min aguinaldo (30 * uma2026)

/-- LISR Art. 93 fr. XIV prima vacacional exemption ceiling (`15 * UMA`, capped at prima vacacional). -/
def exencionPrimaVacacionalIsr (primaVacacional : Centavos) : Centavos :=
  min primaVacacional (15 * uma2026)

/-- LISR Arts. 93 fr. XI and 27 fr. XI: accumulated savings fund balance returned at separation
    is 100% exempt when the plan meets social-welfare deductibility requirements (general, equal
    employer/worker match, employer contribution <= 13% of salary and <= 1.3 annual UMA). -/
def exencionFondoAhorroIsr (fondoAhorro : Centavos) (cumpleRequisitos : Bool) : Centavos :=
  if cumpleRequisitos then fondoAhorro else 0

/-- Evaluates the pinned 2026 monthly Art. 96 LISR tariff on a taxable monthly base in centavos. -/
def isrMensualArt96Aux (base : Centavos) : List TramoArt96 → Centavos
  | [] => 0
  | t :: ts =>
    match t.limiteSuperior with
    | none => t.cuotaFija + divRound ((base - t.limiteInferior) * t.tasaBps) 10000
    | some sup =>
      if base ≤ sup then
        t.cuotaFija + divRound ((base - t.limiteInferior) * t.tasaBps) 10000
      else
        isrMensualArt96Aux base ts

/-- Monthly ISR withholding per Art. 96 LISR / Anexo 8 RMF 2026 (`0` when `base = 0`). -/
def isrMensualArt96 (base : Centavos) : Centavos :=
  if base = 0 then 0 else isrMensualArt96Aux base tarifaMensualArt96_2026

/-- Art. 96 LISR. Withhold only the increment on this month's ordinary taxable income.
    Natural subtraction floors a possible one-cent decrease at a rounded bracket boundary. -/
def isrFiniquitoMarginal (sueldoYaCobradoMes baseFin : Centavos) : Centavos :=
  isrMensualArt96 (sueldoYaCobradoMes + baseFin) - isrMensualArt96 sueldoYaCobradoMes

theorem isr_marginal_sin_sueldo_previo (f : Centavos) :
    isrFiniquitoMarginal 0 f = isrMensualArt96 f := by
  simp [isrFiniquitoMarginal, isrMensualArt96]

/-- Effective withholding rate in basis points (`0..10000`) for Art. 95 / Art. 96 par. 6 LISR:
    `round(isrMensualArt96(usmo) * 10000 / usmo)`. -/
def tasaEfectivaArt95Bps (usmo : Centavos) : Bps :=
  if usmo = 0 then 0 else divRound (isrMensualArt96 usmo * 10000) usmo

/-- LISR Art. 96 par. 6 / Art. 95 separation ISR withholding:
    - If taxable separation base is `0`, returns `0`.
    - If taxable separation base `< usmo` (or `usmo = 0`), applies Art. 96 monthly tariff directly.
    - Otherwise applies the effective USMO rate (`tasaEfectivaArt95Bps usmo`) to the taxable base. -/
def isrSeparacionArt95 (baseGravableSeparacion usmo : Centavos) : Centavos :=
  if baseGravableSeparacion = 0 then 0
  else if baseGravableSeparacion < usmo || usmo = 0 then
    isrMensualArt96 baseGravableSeparacion
  else
    divRound (baseGravableSeparacion * tasaEfectivaArt95Bps usmo) 10000

-- ===========================================================================
-- 6. END-TO-END LIQUIDACION & FINIQUITO ENGINE
-- ===========================================================================

/-- Complete input specification for a Mexican severance / finiquito calculation. -/
structure EntradaLiquidacion where
  tipo                     : TipoSeparacion
  zona                     : ZonaSalarial
  salarioDiario            : Centavos
  fechaIngreso             : Fecha
  fechaSeparacion          : Fecha
  diasAguinaldo            : Nat := 15
  primaVacacionalBps       : Bps := 2500
  vacacionesPendientesDias : Nat := 0
  salariosPendientes       : Centavos := 0
  prestacionesDiariasFijas : Centavos := 0
  aplica20Dias             : Bool := false
  conciliacionPresentada   : Bool := false
  aguinaldoYaPagado        : Bool := false
  primaVacacionalYaPagada  : Bool := false
  fondoAhorro              : Centavos := 0
  fondoAhorroExento        : Bool := true
  sueldoYaCobradoMes       : Centavos := 0
  deriving Repr, DecidableEq

/-- Complete auditable output breakdown in exact integer centavos. -/
structure ResultadoLiquidacion where
  antiguedad                : Antiguedad
  diasVacacionesAnioCurso   : Nat
  sdi                       : Centavos
  salarioBasePrimaDiario    : Centavos
  topePrimaAplicado         : Bool
  aguinaldoProporcional     : Centavos
  vacacionesPendientes      : Centavos
  vacacionesProporcionales  : Centavos
  vacacionesTotal           : Centavos
  primaVacacional           : Centavos
  salariosPendientes        : Centavos
  fondoAhorro               : Centavos
  finiquitoBruto            : Centavos
  indemnizacion90Dias       : Centavos
  indemnizacion20DiasMonto  : Centavos
  primaAntiguedadMonto      : Centavos
  separacionBruto           : Centavos
  totalBruto                : Centavos
  exencionAguinaldo         : Centavos
  exencionPrimaVacacional   : Centavos
  exencionFondoAhorro       : Centavos
  fondoAhorroGravado        : Centavos
  baseGravableFiniquito     : Centavos
  aniosServicioIsrAplicados : Nat
  exencionSeparacion        : Centavos
  baseGravableSeparacion    : Centavos
  usmo                      : Centavos
  isrUsmo                   : Centavos
  tasaEfectivaBps           : Bps
  isrFiniquito              : Centavos
  isrSeparacion             : Centavos
  isrTotal                  : Centavos
  netoEstimado              : Centavos
  limitePrescripcionArt518  : Fecha
  limitePrescripcionArt516  : Fecha
  deriving Repr, DecidableEq

/-- Deterministic, float-free statutory severance, finiquito, ISR, and prescription engine. -/
def calcularLiquidacion (e : EntradaLiquidacion) : ResultadoLiquidacion :=
  let ant := antiguedadCalendario e.fechaIngreso e.fechaSeparacion
  let diasVacCurso := vacacionesDignasDias (ant.aniosCompletos + 1)
  let sdi := sdiIntegracion e.salarioDiario e.diasAguinaldo diasVacCurso
    e.primaVacacionalBps e.prestacionesDiariasFijas
  let basePrima := salarioBasePrima e.zona e.salarioDiario
  let topeAplicado := e.salarioDiario > 2 * smgZona e.zona
  let agProp :=
    if e.aguinaldoYaPagado then 0
    else divRound (e.salarioDiario * e.diasAguinaldo * ant.diasAnioCalendario) 365
  let vacPend := e.salarioDiario * e.vacacionesPendientesDias
  let vacProp := divRound (e.salarioDiario * diasVacCurso * ant.diasFraccionAnio) 365
  let vacTotal := vacPend + vacProp
  let primaVac :=
    if e.primaVacacionalYaPagada then 0
    else divRound (vacTotal * e.primaVacacionalBps) 10000
  let fondo := e.fondoAhorro
  let finBruto := e.salariosPendientes + agProp + vacTotal + primaVac + fondo
  let ind90 := indemnizacionConstitucional e.tipo sdi
  let ind20 := indemnizacion20Dias e.tipo e.aplica20Dias sdi ant.aniosCompletos ant.diasFraccionAnio
  let pAnt := primaAntiguedad e.zona e.tipo e.salarioDiario ant.aniosCompletos ant.diasFraccionAnio
  let sepBruto := ind90 + ind20 + pAnt
  let totBruto := finBruto + sepBruto
  let exAg := exencionAguinaldoIsr agProp
  let exPv := exencionPrimaVacacionalIsr primaVac
  let exFondo := exencionFondoAhorroIsr fondo e.fondoAhorroExento
  let fondoGrav := fondo - exFondo
  let baseFin := e.salariosPendientes + vacTotal + (agProp - exAg) + (primaVac - exPv) + fondoGrav
  let aniosIsr := aniosServicioIsr ant.aniosCompletos ant.fraccionMayor6Meses
  let exSep := exencionSeparacionIsr sepBruto ant.aniosCompletos ant.fraccionMayor6Meses
  let baseSep := sepBruto - exSep
  let usmo := e.salarioDiario * 30
  let isrU := isrMensualArt96 usmo
  let tasaBps := tasaEfectivaArt95Bps usmo
  let isrFin := isrFiniquitoMarginal e.sueldoYaCobradoMes baseFin
  let isrSep := isrSeparacionArt95 baseSep usmo
  let isrTot := isrFin + isrSep
  let neto := totBruto - isrTot
  { antiguedad := ant
  , diasVacacionesAnioCurso := diasVacCurso
  , sdi := sdi
  , salarioBasePrimaDiario := basePrima
  , topePrimaAplicado := topeAplicado
  , aguinaldoProporcional := agProp
  , vacacionesPendientes := vacPend
  , vacacionesProporcionales := vacProp
  , vacacionesTotal := vacTotal
  , primaVacacional := primaVac
  , salariosPendientes := e.salariosPendientes
  , fondoAhorro := fondo
  , finiquitoBruto := finBruto
  , indemnizacion90Dias := ind90
  , indemnizacion20DiasMonto := ind20
  , primaAntiguedadMonto := pAnt
  , separacionBruto := sepBruto
  , totalBruto := totBruto
  , exencionAguinaldo := exAg
  , exencionPrimaVacacional := exPv
  , exencionFondoAhorro := exFondo
  , fondoAhorroGravado := fondoGrav
  , baseGravableFiniquito := baseFin
  , aniosServicioIsrAplicados := aniosIsr
  , exencionSeparacion := exSep
  , baseGravableSeparacion := baseSep
  , usmo := usmo
  , isrUsmo := isrU
  , tasaEfectivaBps := tasaBps
  , isrFiniquito := isrFin
  , isrSeparacion := isrSep
  , isrTotal := isrTot
  , netoEstimado := neto
  , limitePrescripcionArt518 := prescripcionArt518 e.fechaSeparacion
  , limitePrescripcionArt516 := prescripcionArt516 e.fechaSeparacion }

-- ===========================================================================
-- 7. UNIVERSAL KERNEL-CHECKED THEOREMS
-- ===========================================================================

private theorem vac_ge_12 (n : Nat) : 12 ≤ vacacionesDignasDias n := by
  unfold vacacionesDignasDias
  split <;> try omega
  split <;> try omega
  split <;> try omega
  split <;> try omega
  split <;> omega

private theorem vac_succ (n : Nat) : vacacionesDignasDias n ≤ vacacionesDignasDias (n + 1) := by
  unfold vacacionesDignasDias
  match n with
  | 0 | 1 | 2 | 3 | 4 | 5 => decide
  | k + 6 =>
    simp only [show ¬ (k + 6 ≤ 1) by omega, show ¬ (k + 6 = 2) by omega,
      show ¬ (k + 6 = 3) by omega, show ¬ (k + 6 = 4) by omega, show ¬ (k + 6 = 5) by omega,
      show ¬ (k + 6 + 1 ≤ 1) by omega, show ¬ (k + 6 + 1 = 2) by omega,
      show ¬ (k + 6 + 1 = 3) by omega, show ¬ (k + 6 + 1 = 4) by omega,
      show ¬ (k + 6 + 1 = 5) by omega, ↓reduceIte]
    omega

/-- Theorem 2: LFT Art. 76 (Vacaciones Dignas) is monotonically non-decreasing in service years
    and never falls below the statutory floor of `12` days. -/
theorem vacaciones_dignas_monotona (a b : Nat) (h : a ≤ b) :
    vacacionesDignasDias a ≤ vacacionesDignasDias b ∧ 12 ≤ vacacionesDignasDias a := by
  refine ⟨?_, vac_ge_12 a⟩
  induction h with
  | refl => exact Nat.le_refl _
  | step _ ih => exact Nat.le_trans ih (vac_succ _)

/-- Theorem 3: Under LFT Arts. 485 and 486, the daily base wage for Prima de Antiguedad never
    exceeds `2 * smgZona z` and is always at least `smgZona z`, for any wage `w` and zone `z`. -/
theorem prima_antiguedad_topada_dos_smg (z : ZonaSalarial) (w : Centavos) :
    salarioBasePrima z w ≤ 2 * smgZona z ∧ smgZona z ≤ salarioBasePrima z w := by
  unfold salarioBasePrima
  constructor
  · exact Nat.min_le_right _ _
  · exact Nat.le_min.mpr ⟨Nat.le_max_right _ _, by cases z <;> decide⟩

/-- Theorem 4: Voluntary resignation with fewer than 15 completed years yields `$0.00`
    constitutional indemnity, `$0.00` 20-day indemnity, and `$0.00` prima de antiguedad
    (LFT Arts. 48, 50, 162 fr. III). -/
theorem renuncia_menor_15_sin_prima_ni_indemnizacion
    (z : ZonaSalarial) (w sdi : Centavos) (aplica20 : Bool) (anios frac : Nat)
    (hlt : anios < 15) :
    indemnizacionConstitucional .renunciaVoluntaria sdi = 0 ∧
    indemnizacion20Dias .renunciaVoluntaria aplica20 sdi anios frac = 0 ∧
    primaAntiguedad z .renunciaVoluntaria w anios frac = 0 := by
  refine ⟨rfl, rfl, ?_⟩
  simp [primaAntiguedad, hlt]

/-- Theorem 5: Voluntary resignation with at least 15 completed years unlocks strictly positive
    prima de antiguedad (at least `180 * smgZona z` centavos) while constitutional indemnity
    remains `$0.00` (LFT Art. 162 fr. III). -/
theorem renuncia_15_anios_con_prima
    (z : ZonaSalarial) (w sdi : Centavos) (anios frac : Nat)
    (hge : 15 ≤ anios) :
    indemnizacionConstitucional .renunciaVoluntaria sdi = 0 ∧
    180 * smgZona z ≤ primaAntiguedad z .renunciaVoluntaria w anios frac ∧
    0 < primaAntiguedad z .renunciaVoluntaria w anios frac := by
  have hnotlt : ¬ (anios < 15) := by omega
  have hbase : smgZona z ≤ salarioBasePrima z w := (prima_antiguedad_topada_dos_smg z w).2
  have hsmgPos : 0 < smgZona z := by cases z <;> decide
  have h180 : 180 * smgZona z * 365 ≤ salarioBasePrima z w * 12 * (anios * 365 + frac) := by
    have h1 : 180 * smgZona z * 365 = smgZona z * 12 * (15 * 365) := by
      cases z <;> decide
    have h2 : smgZona z * 12 ≤ salarioBasePrima z w * 12 := Nat.mul_le_mul_right 12 hbase
    have h3 : 15 * 365 ≤ anios * 365 + frac := by omega
    rw [h1]
    exact Nat.mul_le_mul h2 h3
  have hdiv : 180 * smgZona z ≤ divRound (salarioBasePrima z w * 12 * (anios * 365 + frac)) 365 := by
    unfold divRound
    have h365 : (365 : Nat) ≠ 0 := by decide
    simp only [h365, ↓reduceIte]
    exact (Nat.le_div_iff_mul_le (by decide)).mpr (Nat.le_trans h180 (Nat.le_add_right _ _))
  refine ⟨rfl, ?_, ?_⟩
  · simpa [primaAntiguedad, hnotlt] using hdiv
  · have hpos180 : 0 < 180 * smgZona z := by cases z <;> decide
    have hge180 : 180 * smgZona z ≤ primaAntiguedad z .renunciaVoluntaria w anios frac := by
      simpa [primaAntiguedad, hnotlt] using hdiv
    exact Nat.lt_of_lt_of_le hpos180 hge180

/-- Theorem 6: Under LISR Art. 93 fr. XIII, a tenure fraction strictly greater than 6 months
    increments the `90 * UMA` annual exemption multiplier by exactly `1` (`+$10,557.90 MXN` in
    2026) whenever the separation payment reaches the incremented ceiling. -/
theorem isr_exencion_fraccion_mayor_seis_meses (anios : Nat) (monto : Centavos) :
    aniosServicioIsr anios true = aniosServicioIsr anios false + 1 ∧
    90 * uma2026 * aniosServicioIsr anios true =
      90 * uma2026 * aniosServicioIsr anios false + 1055790 ∧
    (90 * uma2026 * (anios + 1) ≤ monto →
      exencionSeparacionIsr monto anios true =
        exencionSeparacionIsr monto anios false + 1055790) := by
  refine ⟨?_, ?_, ?_⟩
  · simp [aniosServicioIsr]
  · simp [aniosServicioIsr, uma2026, MxLaw.Params.umaDaily2026, Nat.mul_add]
  · intro hm
    unfold exencionSeparacionIsr aniosServicioIsr uma2026 MxLaw.Params.umaDaily2026 at *
    simp only [↓reduceIte, Bool.false_eq_true, Nat.add_zero]
    have h1 : 90 * 11731 * (anios + 1) = 90 * 11731 * anios + 1055790 := by
      rw [Nat.mul_add]
    have h2 : 90 * 11731 * anios ≤ monto := by
      exact Nat.le_trans (by rw [h1]; exact Nat.le_add_right _ _) hm
    rw [Nat.min_eq_right hm, Nat.min_eq_right h2, h1]

private theorem isrMensualArt96_le_base (base : Nat) :
    isrMensualArt96 base ≤ base := by
  unfold isrMensualArt96
  by_cases h0 : base = 0
  · simp [h0]
  · simp only [h0, ↓reduceIte, tarifaMensualArt96_2026, isrMensualArt96Aux, divRound]
    have h10k : ((10000 : Nat) = 0) = False := by decide
    simp only [h10k, ↓reduceIte]
    change (if base ≤ 84459 then 0 + ((base - 1) * 192 + 5000) / 10000
      else if base ≤ 716851 then 1622 + ((base - 84460) * 640 + 5000) / 10000
      else if base ≤ 1259802 then 42095 + ((base - 716852) * 1088 + 5000) / 10000
      else if base ≤ 1464464 then 101168 + ((base - 1259803) * 1600 + 5000) / 10000
      else if base ≤ 1753364 then 133914 + ((base - 1464465) * 1792 + 5000) / 10000
      else if base ≤ 3536283 then 185684 + ((base - 1753365) * 2136 + 5000) / 10000
      else if base ≤ 5573668 then 566516 + ((base - 3536284) * 2352 + 5000) / 10000
      else if base ≤ 10641050 then 1045709 + ((base - 5573669) * 3000 + 5000) / 10000
      else if base ≤ 14188066 then 2565923 + ((base - 10641051) * 3200 + 5000) / 10000
      else if base ≤ 42564199 then 3700969 + ((base - 14188067) * 3400 + 5000) / 10000
      else 13348854 + ((base - 42564200) * 3500 + 5000) / 10000) ≤ base
    split; · omega
    split; · omega
    split; · omega
    split; · omega
    split; · omega
    split; · omega
    split; · omega
    split; · omega
    split; · omega
    split; · omega
    omega

-- Check adjacent brackets at their common boundary. Within a bracket the rate
-- is at most 100%, so one more centavo adds at most one centavo of tax.
private def pasosValidos : List TramoArt96 → Bool
  | [] => true
  | t :: ts => decide (t.tasaBps ≤ 10000) &&
    match t.limiteSuperior with
    | none => true
    | some sup => decide (isrMensualArt96Aux (sup + 1) ts ≤ isrMensualArt96Aux sup [t] + 1) &&
        pasosValidos ts

private theorem paso_tramo (n lo tasa cuota : Nat) (h : tasa ≤ 10000) :
    cuota + divRound ((n + 1 - lo) * tasa) 10000 ≤
      cuota + divRound ((n - lo) * tasa) 10000 + 1 := by
  have hm := Nat.mul_le_mul_right tasa (show n + 1 - lo ≤ n - lo + 1 by omega)
  rw [Nat.succ_mul] at hm
  simp only [divRound, show (10000 : Nat) ≠ 0 by decide, ↓reduceIte, Nat.reduceDiv]
  omega

private theorem paso_tarifa (n : Nat) (ts : List TramoArt96) (h : pasosValidos ts = true) :
    isrMensualArt96Aux (n + 1) ts ≤ isrMensualArt96Aux n ts + 1 := by
  induction ts with
  | nil => simp [isrMensualArt96Aux]
  | cons t ts ih =>
    simp only [pasosValidos, Bool.and_eq_true, decide_eq_true_eq] at h
    have paso := paso_tramo n t.limiteInferior t.tasaBps t.cuotaFija h.1
    cases hs : t.limiteSuperior with
    | none => simpa only [isrMensualArt96Aux, hs] using paso
    | some sup =>
      simp only [hs, Bool.and_eq_true, decide_eq_true_eq] at h
      by_cases hlt : n < sup
      · simpa only [isrMensualArt96Aux, hs, show n + 1 ≤ sup from hlt, Nat.le_of_lt hlt, ↓reduceIte] using paso
      by_cases he : n = sup
      · subst n
        simpa [isrMensualArt96Aux, hs, show ¬ sup + 1 ≤ sup from Nat.not_succ_le_self sup] using h.2.1
      have hgt : ¬ n ≤ sup := by omega
      simpa only [isrMensualArt96Aux, hs, hgt, show ¬ n + 1 ≤ sup from hlt, ↓reduceIte] using ih h.2.2

private theorem isr_paso (n : Nat) :
    isrMensualArt96 (n + 1) ≤ isrMensualArt96 n + 1 := by
  by_cases hn : n = 0
  · subst n
    decide
  simpa only [isrMensualArt96, Nat.succ_ne_zero, hn, ↓reduceIte] using
    paso_tarifa n tarifaMensualArt96_2026 (by decide)

theorem isr_marginal_acotado (previo f : Centavos) :
    0 ≤ isrFiniquitoMarginal previo f ∧ isrFiniquitoMarginal previo f ≤ f := by
  refine ⟨Nat.zero_le _, Nat.sub_le_iff_le_add.mpr ?_⟩
  induction f with
  | zero => simp
  | succ f ih =>
    rw [Nat.add_succ, Nat.succ_add]
    exact Nat.le_trans (isr_paso _) (Nat.succ_le_succ ih)

private theorem isrSeparacionArt95_le_base (base usmo : Centavos) :
    isrSeparacionArt95 base usmo ≤ base := by
  unfold isrSeparacionArt95
  by_cases hb0 : base = 0
  · simp [hb0]
  · simp only [hb0, ↓reduceIte]
    by_cases hlt : (base < usmo || usmo = 0) = true
    · simp only [hlt, ↓reduceIte]
      exact isrMensualArt96_le_base base
    · simp only [hlt, Bool.false_eq_true, ↓reduceIte]
      have husmoNe0 : usmo ≠ 0 := by
        intro hz
        apply hlt
        simp [hz]
      have husmoPos : 0 < usmo := Nat.pos_of_ne_zero husmoNe0
      have htasaLe : tasaEfectivaArt95Bps usmo ≤ 10000 := by
        unfold tasaEfectivaArt95Bps divRound
        simp only [husmoNe0, ↓reduceIte]
        have hle := isrMensualArt96_le_base usmo
        have hmul : isrMensualArt96 usmo * 10000 ≤ usmo * 10000 :=
          Nat.mul_le_mul_right 10000 hle
        have hhalf : usmo / 2 < usmo := Nat.div_lt_self husmoPos (by decide)
        have hdivLt : (isrMensualArt96 usmo * 10000 + usmo / 2) / usmo < 10001 := by
          apply Nat.div_lt_of_lt_mul
          have h1 : usmo * 10000 + usmo / 2 < usmo * 10001 := by
            rw [Nat.mul_succ]
            exact Nat.add_lt_add_left hhalf (usmo * 10000)
          exact Nat.lt_of_le_of_lt (Nat.add_le_add_right hmul (usmo / 2)) h1
        exact Nat.le_of_lt_succ hdivLt
      unfold divRound
      have h10k : (10000 : Nat) ≠ 0 := by decide
      simp only [h10k, ↓reduceIte]
      have hmul2 : base * tasaEfectivaArt95Bps usmo ≤ base * 10000 :=
        Nat.mul_le_mul_left base htasaLe
      have hdiv2 : (base * tasaEfectivaArt95Bps usmo + 10000 / 2) / 10000 < base + 1 := by
        apply Nat.div_lt_of_lt_mul
        have h3 : 10000 * (base + 1) = base * 10000 + 10000 := by
          rw [Nat.mul_comm, Nat.succ_mul]
        rw [h3]
        exact Nat.lt_of_le_of_lt (Nat.add_le_add_right hmul2 (10000 / 2)) (by omega)
      exact Nat.le_of_lt_succ hdiv2

private theorem fin_base_le_bruto (s a ea v p ep f ef : Nat) :
    s + v + (a - ea) + (p - ep) + (f - ef) ≤ s + a + v + p + f := by
  omega

/-- Theorem 7: For every valid input, estimated net payout after ISR never exceeds gross payout,
    and computed ISR withholding never exceeds total gross payout (`isrTotal <= totalBruto` and
    `netoEstimado + isrTotal = totalBruto`). -/
theorem neto_no_supera_bruto (e : EntradaLiquidacion) :
    (calcularLiquidacion e).netoEstimado ≤ (calcularLiquidacion e).totalBruto ∧
    (calcularLiquidacion e).isrTotal ≤ (calcularLiquidacion e).totalBruto ∧
    (calcularLiquidacion e).netoEstimado + (calcularLiquidacion e).isrTotal =
      (calcularLiquidacion e).totalBruto := by
  have hisrFin : (calcularLiquidacion e).isrFiniquito ≤ (calcularLiquidacion e).finiquitoBruto :=
    Nat.le_trans (isr_marginal_acotado _ _).2 (fin_base_le_bruto _ _ _ _ _ _ _ _)
  have hisrSep : (calcularLiquidacion e).isrSeparacion ≤ (calcularLiquidacion e).separacionBruto :=
    Nat.le_trans (isrSeparacionArt95_le_base _ _) (Nat.sub_le _ _)
  have hisrTot : (calcularLiquidacion e).isrTotal ≤ (calcularLiquidacion e).totalBruto :=
    Nat.add_le_add hisrFin hisrSep
  exact ⟨Nat.sub_le _ _, hisrTot, Nat.sub_add_cancel hisrTot⟩

/-- Theorem 8: LFT Arts. 518 and 522 calendar month-addition with month-end clamping across
    non-leap February (`2025-12-31 -> 2026-02-28`), leap February (`2027-12-31 -> 2028-02-29`),
    31-day preservation (`2026-01-31 -> 2026-03-31`), and Art. 516 1-year leap clamping
    (`2024-02-29 -> 2025-02-28`). -/
theorem prescripcion_art518_cierre_fin_de_mes :
    prescripcionArt518 ⟨2025, 12, 31⟩ = ⟨2026, 2, 28⟩ ∧
    prescripcionArt518 ⟨2027, 12, 31⟩ = ⟨2028, 2, 29⟩ ∧
    prescripcionArt518 ⟨2026, 1, 31⟩ = ⟨2026, 3, 31⟩ ∧
    prescripcionArt518 ⟨2026, 4, 15⟩ = ⟨2026, 6, 15⟩ ∧
    prescripcionArt516 ⟨2024, 2, 29⟩ = ⟨2025, 2, 28⟩ := by
  decide

-- ===========================================================================
-- 8. THREE CONCRETE WORKED WORKER CASES (PROVED CENTAVO-FOR-CENTAVO IN LEAN)
-- ===========================================================================

/-- Worked Case 1: Unjustified dismissal, `$24,000.00/mo` (`$800.00/day`), General zone,
    `2022-09-15` to `2026-04-15` (3 years, 7 months).
    Exercises BOTH the `2 * SMG General` cap (`$630.08/day`) on prima de antiguedad AND the
    LISR Art. 93 fr. XIII `> 6 months` exemption rule (`4` ISR years = `$42,231.60` exempt). -/
def entradaCaso1 : EntradaLiquidacion :=
  { tipo := .despidoInjustificado
  , zona := .general
  , salarioDiario := 80000
  , fechaIngreso := ⟨2022, 9, 15⟩
  , fechaSeparacion := ⟨2026, 4, 15⟩
  , diasAguinaldo := 15
  , primaVacacionalBps := 2500
  , vacacionesPendientesDias := 0
  , salariosPendientes := 0
  , prestacionesDiariasFijas := 0
  , aplica20Dias := false
  , conciliacionPresentada := false }

/-- Theorem 9: Exact centavo verification of Worked Case 1 (`casoDespidoInjustificado3Anios`). -/
theorem casoDespidoInjustificado3Anios :
    let r := calcularLiquidacion entradaCaso1
    r.antiguedad.aniosCompletos = 3 ∧
    r.antiguedad.mesesAdicionales = 7 ∧
    r.antiguedad.diasAdicionales = 0 ∧
    r.antiguedad.diasFraccionAnio = 212 ∧
    r.antiguedad.diasAnioCalendario = 105 ∧
    r.antiguedad.fraccionMayor6Meses = true ∧
    r.diasVacacionesAnioCurso = 18 ∧
    r.sdi = 84274 ∧
    r.salarioBasePrimaDiario = 63008 ∧
    r.topePrimaAplicado = true ∧
    r.aguinaldoProporcional = 345205 ∧
    r.vacacionesTotal = 836384 ∧
    r.primaVacacional = 209096 ∧
    r.finiquitoBruto = 1390685 ∧
    r.indemnizacion90Dias = 7584660 ∧
    r.indemnizacion20DiasMonto = 0 ∧
    r.primaAntiguedadMonto = 2707445 ∧
    r.separacionBruto = 10292105 ∧
    r.totalBruto = 11682790 ∧
    r.aniosServicioIsrAplicados = 4 ∧
    r.exencionSeparacion = 4223160 ∧
    r.baseGravableSeparacion = 6068945 ∧
    r.usmo = 2400000 ∧
    r.isrUsmo = 323805 ∧
    r.tasaEfectivaBps = 1349 ∧
    r.isrFiniquito = 58705 ∧
    r.isrSeparacion = 818701 ∧
    r.isrTotal = 877406 ∧
    r.netoEstimado = 10805384 ∧
    r.limitePrescripcionArt518 = ⟨2026, 6, 15⟩ ∧
    r.limitePrescripcionArt516 = ⟨2027, 4, 15⟩ := by
  decide

/-- Worked Case 2: Voluntary resignation with `< 15` years, `$15,000.00/mo` (`$500.00/day`),
    General zone, `2024-03-01` to `2026-05-01` (2 years, 2 months), 4 unused vacation days.
    Pure finiquito: `$0.00` indemnity and `$0.00` prima de antiguedad. -/
def entradaCaso2 : EntradaLiquidacion :=
  { tipo := .renunciaVoluntaria
  , zona := .general
  , salarioDiario := 50000
  , fechaIngreso := ⟨2024, 3, 1⟩
  , fechaSeparacion := ⟨2026, 5, 1⟩
  , diasAguinaldo := 15
  , primaVacacionalBps := 2500
  , vacacionesPendientesDias := 4
  , salariosPendientes := 0
  , prestacionesDiariasFijas := 0
  , aplica20Dias := false
  , conciliacionPresentada := false }

/-- Theorem 10: Exact centavo verification of Worked Case 2 (`casoRenunciaVoluntaria2Anios`). -/
theorem casoRenunciaVoluntaria2Anios :
    let r := calcularLiquidacion entradaCaso2
    r.antiguedad.aniosCompletos = 2 ∧
    r.antiguedad.mesesAdicionales = 2 ∧
    r.antiguedad.diasAdicionales = 0 ∧
    r.antiguedad.diasFraccionAnio = 61 ∧
    r.antiguedad.diasAnioCalendario = 121 ∧
    r.antiguedad.fraccionMayor6Meses = false ∧
    r.diasVacacionesAnioCurso = 16 ∧
    r.sdi = 52603 ∧
    r.aguinaldoProporcional = 248630 ∧
    r.vacacionesPendientes = 200000 ∧
    r.vacacionesProporcionales = 133699 ∧
    r.vacacionesTotal = 333699 ∧
    r.primaVacacional = 83425 ∧
    r.finiquitoBruto = 665754 ∧
    r.indemnizacion90Dias = 0 ∧
    r.indemnizacion20DiasMonto = 0 ∧
    r.primaAntiguedadMonto = 0 ∧
    r.separacionBruto = 0 ∧
    r.totalBruto = 665754 ∧
    r.isrFiniquito = 17573 ∧
    r.isrSeparacion = 0 ∧
    r.isrTotal = 17573 ∧
    r.netoEstimado = 648181 ∧
    r.limitePrescripcionArt518 = ⟨2026, 7, 1⟩ ∧
    r.limitePrescripcionArt516 = ⟨2027, 5, 1⟩ := by
  decide

/-- Worked Case 3: Voluntary resignation at `>= 15` years in Zona Libre de la Frontera Norte
    (ZLFN), `$30,000.00/mo` (`$1,000.00/day`), `2010-03-10` to `2026-06-10` (16 years, 3 months).
    Unlocks prima de antiguedad (Art. 162 fr. III) capped at `2 * SMZLFN` (`$881.74/day`) and
    demonstrates the ZLFN vs. 90-UMA tax crossover (`$171,961.04` prima vs. `$168,926.40` exempt). -/
def entradaCaso3 : EntradaLiquidacion :=
  { tipo := .renunciaVoluntaria
  , zona := .fronteraNorte
  , salarioDiario := 100000
  , fechaIngreso := ⟨2010, 3, 10⟩
  , fechaSeparacion := ⟨2026, 6, 10⟩
  , diasAguinaldo := 15
  , primaVacacionalBps := 2500
  , vacacionesPendientesDias := 0
  , salariosPendientes := 0
  , prestacionesDiariasFijas := 0
  , aplica20Dias := false
  , conciliacionPresentada := false }

/-- Theorem 11: Exact centavo verification of Worked Case 3 (`casoRenuncia16AniosFrontera`). -/
theorem casoRenuncia16AniosFrontera :
    let r := calcularLiquidacion entradaCaso3
    r.antiguedad.aniosCompletos = 16 ∧
    r.antiguedad.mesesAdicionales = 3 ∧
    r.antiguedad.diasAdicionales = 0 ∧
    r.antiguedad.diasFraccionAnio = 92 ∧
    r.antiguedad.diasAnioCalendario = 161 ∧
    r.antiguedad.fraccionMayor6Meses = false ∧
    r.diasVacacionesAnioCurso = 26 ∧
    r.sdi = 105890 ∧
    r.salarioBasePrimaDiario = 88174 ∧
    r.topePrimaAplicado = true ∧
    r.aguinaldoProporcional = 661644 ∧
    r.vacacionesTotal = 655342 ∧
    r.primaVacacional = 163836 ∧
    r.finiquitoBruto = 1480822 ∧
    r.indemnizacion90Dias = 0 ∧
    r.indemnizacion20DiasMonto = 0 ∧
    r.primaAntiguedadMonto = 17196104 ∧
    r.separacionBruto = 17196104 ∧
    r.totalBruto = 18676926 ∧
    r.aniosServicioIsrAplicados = 16 ∧
    r.exencionSeparacion = 16892640 ∧
    r.baseGravableSeparacion = 303464 ∧
    r.usmo = 3000000 ∧
    r.isrUsmo = 451965 ∧
    r.tasaEfectivaBps = 1507 ∧
    r.isrFiniquito = 69100 ∧
    r.isrSeparacion = 15638 ∧
    r.isrTotal = 84738 ∧
    r.netoEstimado = 18592188 ∧
    r.limitePrescripcionArt518 = ⟨2026, 8, 10⟩ ∧
    r.limitePrescripcionArt516 = ⟨2027, 6, 10⟩ := by
  decide

-- ===========================================================================
-- 9. JANUARY 2027 PARAMETERS & 2026 VS. ENERO 2027 COMPARISON THEOREMS
-- ===========================================================================

/-- Parameter bundle for statutory monetary indices and monthly Art. 96 LISR tariff. -/
structure ParametrosLiquidacion where
  umaDaily           : Centavos
  smgGeneral         : Centavos
  smgZlfn            : Centavos
  tarifaMensualArt96 : List TramoArt96
  deriving Repr, DecidableEq

/-- CONASAMI 2027 daily General Minimum Wage (`$348.12 MXN`, eff. 2027-01-01,
    `Tabla_de_Salarios_Mi_nimos_2027.pdf`, SHA-256 pinned in `sources_manifest.json`). -/
abbrev smgGeneral2027 : Centavos := 34812

/-- CONASAMI 2027 daily Border Zone (ZLFN) Minimum Wage (`$462.91 MXN`, eff. 2027-01-01,
    `Tabla_de_Salarios_Mi_nimos_2027.pdf`, SHA-256 pinned in `sources_manifest.json`). -/
abbrev smgZlfn2027 : Centavos := 46291

/-- Pinned 2026 statutory parameter bundle. -/
def params2026 : ParametrosLiquidacion :=
  { umaDaily := uma2026
  , smgGeneral := smgGeneral2026
  , smgZlfn := smgZlfn2026
  , tarifaMensualArt96 := tarifaMensualArt96_2026 }

/-- Pinned January 2027 statutory parameter bundle (`2027-01-01` to `2027-01-31`).
    - SMG General `$348.12`, SMZLFN `$462.91` (CONASAMI 2027 PDF, eff. `2027-01-01`).
    - UMA `$117.31` stays in force throughout January 2027 until `2027-02-01`.
    - Art. 96 LISR tariff stays identical under LISR Art. 152 (10% cumulative inflation rule). -/
def paramsEnero2027 : ParametrosLiquidacion :=
  { umaDaily := uma2026
  , smgGeneral := smgGeneral2027
  , smgZlfn := smgZlfn2027
  , tarifaMensualArt96 := tarifaMensualArt96_2026 }

/-- Applicable daily minimum wage for zone `z` under parameter bundle `p`. -/
def smgZonaCon (p : ParametrosLiquidacion) : ZonaSalarial → Centavos
  | .general       => p.smgGeneral
  | .fronteraNorte => p.smgZlfn

/-- LFT Arts. 485 and 486 daily base wage for Prima de Antiguedad under parameter bundle `p`. -/
def salarioBasePrimaCon (p : ParametrosLiquidacion) (z : ZonaSalarial) (salarioDiario : Centavos) :
    Centavos :=
  min (max salarioDiario (smgZonaCon p z)) (2 * smgZonaCon p z)

/-- LFT Arts. 162, 485, and 486 Prima de Antiguedad under parameter bundle `p`. -/
def primaAntiguedadCon (p : ParametrosLiquidacion) (z : ZonaSalarial) (tipo : TipoSeparacion)
    (salarioDiario : Centavos) (aniosCompletos diasFraccionAnio : Nat) : Centavos :=
  let base := salarioBasePrimaCon p z salarioDiario
  let diasEquiv := aniosCompletos * 365 + diasFraccionAnio
  match tipo with
  | .renunciaVoluntaria =>
    if aniosCompletos < 15 then 0
    else divRound (base * 12 * diasEquiv) 365
  | .despidoInjustificado | .rescisionPatron =>
    divRound (base * 12 * diasEquiv) 365

/-- LISR Art. 93 fr. XIII separation exemption ceiling under parameter bundle `p`. -/
def exencionSeparacionIsrCon (p : ParametrosLiquidacion) (montoSeparacion : Centavos)
    (aniosCompletos : Nat) (fraccionMayor6Meses : Bool) : Centavos :=
  min montoSeparacion (90 * p.umaDaily * aniosServicioIsr aniosCompletos fraccionMayor6Meses)

/-- LISR Art. 93 fr. XIV aguinaldo exemption ceiling under parameter bundle `p`. -/
def exencionAguinaldoIsrCon (p : ParametrosLiquidacion) (aguinaldo : Centavos) : Centavos :=
  min aguinaldo (30 * p.umaDaily)

/-- LISR Art. 93 fr. XIV prima vacacional exemption ceiling under parameter bundle `p`. -/
def exencionPrimaVacacionalIsrCon (p : ParametrosLiquidacion) (primaVacacional : Centavos) :
    Centavos :=
  min primaVacacional (15 * p.umaDaily)

/-- Monthly ISR withholding per Art. 96 LISR under parameter bundle `p`. -/
def isrMensualArt96Con (p : ParametrosLiquidacion) (base : Centavos) : Centavos :=
  if base = 0 then 0 else isrMensualArt96Aux base p.tarifaMensualArt96

/-- Increment in monthly withholding under the selected tariff. -/
def isrFiniquitoMarginalCon (p : ParametrosLiquidacion) (previo baseFin : Centavos) : Centavos :=
  isrMensualArt96Con p (previo + baseFin) - isrMensualArt96Con p previo

/-- Effective withholding rate in basis points for Art. 95 / Art. 96 par. 6 LISR under `p`. -/
def tasaEfectivaArt95BpsCon (p : ParametrosLiquidacion) (usmo : Centavos) : Bps :=
  if usmo = 0 then 0 else divRound (isrMensualArt96Con p usmo * 10000) usmo

/-- Separation ISR withholding under parameter bundle `p`. -/
def isrSeparacionArt95Con (p : ParametrosLiquidacion) (baseGravableSeparacion usmo : Centavos) :
    Centavos :=
  if baseGravableSeparacion = 0 then 0
  else if baseGravableSeparacion < usmo || usmo = 0 then
    isrMensualArt96Con p baseGravableSeparacion
  else
    divRound (baseGravableSeparacion * tasaEfectivaArt95BpsCon p usmo) 10000

/-- Parameterized deterministic severance, finiquito, ISR, and prescription engine. -/
def calcularLiquidacionCon (p : ParametrosLiquidacion) (e : EntradaLiquidacion) :
    ResultadoLiquidacion :=
  let ant := antiguedadCalendario e.fechaIngreso e.fechaSeparacion
  let diasVacCurso := vacacionesDignasDias (ant.aniosCompletos + 1)
  let sdi := sdiIntegracion e.salarioDiario e.diasAguinaldo diasVacCurso
    e.primaVacacionalBps e.prestacionesDiariasFijas
  let basePrima := salarioBasePrimaCon p e.zona e.salarioDiario
  let topeAplicado := e.salarioDiario > 2 * smgZonaCon p e.zona
  let agProp :=
    if e.aguinaldoYaPagado then 0
    else divRound (e.salarioDiario * e.diasAguinaldo * ant.diasAnioCalendario) 365
  let vacPend := e.salarioDiario * e.vacacionesPendientesDias
  let vacProp := divRound (e.salarioDiario * diasVacCurso * ant.diasFraccionAnio) 365
  let vacTotal := vacPend + vacProp
  let primaVac :=
    if e.primaVacacionalYaPagada then 0
    else divRound (vacTotal * e.primaVacacionalBps) 10000
  let fondo := e.fondoAhorro
  let finBruto := e.salariosPendientes + agProp + vacTotal + primaVac + fondo
  let ind90 := indemnizacionConstitucional e.tipo sdi
  let ind20 := indemnizacion20Dias e.tipo e.aplica20Dias sdi ant.aniosCompletos ant.diasFraccionAnio
  let pAnt := primaAntiguedadCon p e.zona e.tipo e.salarioDiario ant.aniosCompletos ant.diasFraccionAnio
  let sepBruto := ind90 + ind20 + pAnt
  let totBruto := finBruto + sepBruto
  let exAg := exencionAguinaldoIsrCon p agProp
  let exPv := exencionPrimaVacacionalIsrCon p primaVac
  let exFondo := exencionFondoAhorroIsr fondo e.fondoAhorroExento
  let fondoGrav := fondo - exFondo
  let baseFin := e.salariosPendientes + vacTotal + (agProp - exAg) + (primaVac - exPv) + fondoGrav
  let aniosIsr := aniosServicioIsr ant.aniosCompletos ant.fraccionMayor6Meses
  let exSep := exencionSeparacionIsrCon p sepBruto ant.aniosCompletos ant.fraccionMayor6Meses
  let baseSep := sepBruto - exSep
  let usmo := e.salarioDiario * 30
  let isrU := isrMensualArt96Con p usmo
  let tasaBps := tasaEfectivaArt95BpsCon p usmo
  let isrFin := isrFiniquitoMarginalCon p e.sueldoYaCobradoMes baseFin
  let isrSep := isrSeparacionArt95Con p baseSep usmo
  let isrTot := isrFin + isrSep
  let neto := totBruto - isrTot
  { antiguedad := ant
  , diasVacacionesAnioCurso := diasVacCurso
  , sdi := sdi
  , salarioBasePrimaDiario := basePrima
  , topePrimaAplicado := topeAplicado
  , aguinaldoProporcional := agProp
  , vacacionesPendientes := vacPend
  , vacacionesProporcionales := vacProp
  , vacacionesTotal := vacTotal
  , primaVacacional := primaVac
  , salariosPendientes := e.salariosPendientes
  , fondoAhorro := fondo
  , finiquitoBruto := finBruto
  , indemnizacion90Dias := ind90
  , indemnizacion20DiasMonto := ind20
  , primaAntiguedadMonto := pAnt
  , separacionBruto := sepBruto
  , totalBruto := totBruto
  , exencionAguinaldo := exAg
  , exencionPrimaVacacional := exPv
  , exencionFondoAhorro := exFondo
  , fondoAhorroGravado := fondoGrav
  , baseGravableFiniquito := baseFin
  , aniosServicioIsrAplicados := aniosIsr
  , exencionSeparacion := exSep
  , baseGravableSeparacion := baseSep
  , usmo := usmo
  , isrUsmo := isrU
  , tasaEfectivaBps := tasaBps
  , isrFiniquito := isrFin
  , isrSeparacion := isrSep
  , isrTotal := isrTot
  , netoEstimado := neto
  , limitePrescripcionArt518 := prescripcionArt518 e.fechaSeparacion
  , limitePrescripcionArt516 := prescripcionArt516 e.fechaSeparacion }

/-- Theorem 12: Kernel-verified January 2027 parameters (CONASAMI 2027 SMG/SMZLFN,
    `2 × SMG` prima de antiguedad caps, UMA valid Jan 1-31 2027, and Art. 96 tariff length). -/
theorem parametros_enero_2027_verificados :
    paramsEnero2027.smgGeneral = 34812 ∧
    paramsEnero2027.smgZlfn = 46291 ∧
    2 * paramsEnero2027.smgGeneral = 69624 ∧
    2 * paramsEnero2027.smgZlfn = 92582 ∧
    params2026.smgGeneral < paramsEnero2027.smgGeneral ∧
    params2026.smgZlfn < paramsEnero2027.smgZlfn ∧
    paramsEnero2027.smgGeneral - params2026.smgGeneral = 3308 ∧
    paramsEnero2027.smgZlfn - params2026.smgZlfn = 2204 ∧
    paramsEnero2027.umaDaily = 11731 ∧
    paramsEnero2027.umaDaily = params2026.umaDaily ∧
    paramsEnero2027.tarifaMensualArt96 = params2026.tarifaMensualArt96 ∧
    paramsEnero2027.tarifaMensualArt96.length = 11 := by
  decide

private theorem divRound_mono_num (a b d : Nat) (h : a ≤ b) :
    divRound a d ≤ divRound b d := by
  unfold divRound
  split
  · exact Nat.le_refl 0
  · exact Nat.div_le_div_right (Nat.add_le_add_right h (d / 2))

private theorem salarioBasePrimaCon_mono_smg
    (z : ZonaSalarial) (w : Centavos) (p1 p2 : ParametrosLiquidacion)
    (hsmg : smgZonaCon p1 z ≤ smgZonaCon p2 z) :
    salarioBasePrimaCon p1 z w ≤ salarioBasePrimaCon p2 z w := by
  unfold salarioBasePrimaCon
  exact Nat.le_min.mpr
    ⟨Nat.le_trans (Nat.min_le_left _ _)
      (Nat.max_le.mpr ⟨Nat.le_max_left _ _, Nat.le_trans hsmg (Nat.le_max_right _ _)⟩),
     Nat.le_trans (Nat.min_le_right _ _) (Nat.mul_le_mul_left 2 hsmg)⟩

/-- Theorem 13: Universal monotonicity across 2026 -> January 2027. For EVERY worker, wage zone,
    separation mode, daily salary, and tenure, the January 2027 prima de antiguedad is never
    lower than the 2026 amount. -/
theorem prima_antiguedad_enero_2027_no_menor_2026
    (z : ZonaSalarial) (tipo : TipoSeparacion) (w : Centavos) (anios frac : Nat) :
    primaAntiguedadCon params2026 z tipo w anios frac ≤
      primaAntiguedadCon paramsEnero2027 z tipo w anios frac := by
  have hsmg : smgZonaCon params2026 z ≤ smgZonaCon paramsEnero2027 z := by
    cases z <;> decide
  have hbase : salarioBasePrimaCon params2026 z w ≤ salarioBasePrimaCon paramsEnero2027 z w :=
    salarioBasePrimaCon_mono_smg z w params2026 paramsEnero2027 hsmg
  have hmul :
      salarioBasePrimaCon params2026 z w * 12 * (anios * 365 + frac) ≤
        salarioBasePrimaCon paramsEnero2027 z w * 12 * (anios * 365 + frac) :=
    Nat.mul_le_mul_right _ (Nat.mul_le_mul_right 12 hbase)
  unfold primaAntiguedadCon
  cases tipo with
  | renunciaVoluntaria =>
    by_cases hlt : anios < 15
    · simp [hlt]
    · simp only [hlt, ↓reduceIte]
      exact divRound_mono_num _ _ 365 hmul
  | despidoInjustificado | rescisionPatron =>
    exact divRound_mono_num _ _ 365 hmul

/-- Comparison case (General zone): unjustified dismissal, 10 exact years (`2017-01-01` to
    `2027-01-01`), `$800.00/day` (`> 2 × $348.12 = $696.24`), exercising the full 2026 -> 2027
    prima de antiguedad cap shift. -/
def entradaDespido10AniosGeneral : EntradaLiquidacion :=
  { tipo := .despidoInjustificado
  , zona := .general
  , salarioDiario := 80000
  , fechaIngreso := ⟨2017, 1, 1⟩
  , fechaSeparacion := ⟨2027, 1, 1⟩
  , diasAguinaldo := 15
  , primaVacacionalBps := 2500
  , vacacionesPendientesDias := 0
  , salariosPendientes := 0
  , prestacionesDiariasFijas := 0
  , aplica20Dias := false
  , conciliacionPresentada := false }

/-- Theorem 14: Exact centavo comparison (2026 vs. January 2027) for 10 years in General zone
    above the `2 × SMG` cap: prima de antiguedad rises from `$75,609.60` to `$83,548.80`
    (`+$7,939.20` = `793920` centavos). -/
theorem casoDespido10Anios_comparacion_2026_vs_enero_2027 :
    let r26 := calcularLiquidacionCon params2026 entradaDespido10AniosGeneral
    let r27 := calcularLiquidacionCon paramsEnero2027 entradaDespido10AniosGeneral
    r26.antiguedad.aniosCompletos = 10 ∧
    r26.antiguedad.diasFraccionAnio = 0 ∧
    r26.salarioBasePrimaDiario = 63008 ∧
    r27.salarioBasePrimaDiario = 69624 ∧
    r26.topePrimaAplicado = true ∧
    r27.topePrimaAplicado = true ∧
    r26.primaAntiguedadMonto = 7560960 ∧
    r27.primaAntiguedadMonto = 8354880 ∧
    r27.primaAntiguedadMonto - r26.primaAntiguedadMonto = 793920 ∧
    r26.totalBruto = 15178518 ∧
    r27.totalBruto = 15972438 ∧
    r27.totalBruto - r26.totalBruto = 793920 ∧
    r26.isrTotal = 622878 ∧
    r27.isrTotal = 729978 ∧
    r27.isrTotal - r26.isrTotal = 107100 ∧
    r26.netoEstimado = 14555640 ∧
    r27.netoEstimado = 15242460 ∧
    r27.netoEstimado - r26.netoEstimado = 686820 := by
  decide

/-- Comparison case (ZLFN): unjustified dismissal, 10 exact years (`2017-01-01` to `2027-01-01`),
    `$1,000.00/day` (`> 2 × $462.91 = $925.82`), exercising the full ZLFN cap shift. -/
def entradaDespido10AniosZlfn : EntradaLiquidacion :=
  { tipo := .despidoInjustificado
  , zona := .fronteraNorte
  , salarioDiario := 100000
  , fechaIngreso := ⟨2017, 1, 1⟩
  , fechaSeparacion := ⟨2027, 1, 1⟩
  , diasAguinaldo := 15
  , primaVacacionalBps := 2500
  , vacacionesPendientesDias := 0
  , salariosPendientes := 0
  , prestacionesDiariasFijas := 0
  , aplica20Dias := false
  , conciliacionPresentada := false }

/-- Theorem 15: Exact centavo comparison (2026 vs. January 2027) for 10 years in ZLFN above the
    `2 × SMZLFN` cap: daily cap rises from `$881.74` to `$925.82`, prima de antiguedad rises from
    `$105,808.80` to `$111,098.40` (`+$5,289.60` = `528960` centavos). -/
theorem casoZlfn10Anios_comparacion_2026_vs_enero_2027 :
    let r26 := calcularLiquidacionCon params2026 entradaDespido10AniosZlfn
    let r27 := calcularLiquidacionCon paramsEnero2027 entradaDespido10AniosZlfn
    r26.antiguedad.aniosCompletos = 10 ∧
    r26.antiguedad.diasFraccionAnio = 0 ∧
    r26.salarioBasePrimaDiario = 88174 ∧
    r27.salarioBasePrimaDiario = 92582 ∧
    r26.topePrimaAplicado = true ∧
    r27.topePrimaAplicado = true ∧
    r26.primaAntiguedadMonto = 10580880 ∧
    r27.primaAntiguedadMonto = 11109840 ∧
    r27.primaAntiguedadMonto - r26.primaAntiguedadMonto = 528960 ∧
    r26.totalBruto = 20102760 ∧
    r27.totalBruto = 20631720 ∧
    r27.totalBruto - r26.totalBruto = 528960 ∧
    r26.isrTotal = 1437791 ∧
    r27.isrTotal = 1517505 ∧
    r27.isrTotal - r26.isrTotal = 79714 ∧
    r26.netoEstimado = 18664969 ∧
    r27.netoEstimado = 19114215 ∧
    r27.netoEstimado - r26.netoEstimado = 449246 := by
  decide

-- ===========================================================================
-- 10. V2 COMMUNITY CASES: RESCISION PATRON, ALREADY-PAID BENEFITS & FONDO DE AHORRO
-- ===========================================================================

/-- Theorem 16: Employer-attributable rescission (LFT Arts. 51, 52, 50 frs. II & III, and 162 fr. III)
    for an indefinite-term contract yields at least `90` days SDI + `20` days/year SDI +
    prima de antiguedad (without the 15-year voluntary-resignation minimum), strictly exceeding
    voluntary resignation under 15 years (`$0.00`) for every positive integrated daily salary. -/
theorem rescision_imputable_patron_supera_renuncia_menor_15
    (z : ZonaSalarial) (w sdi : Centavos) (anios frac : Nat)
    (hsdi : 0 < sdi) (hlt : anios < 15) :
    indemnizacionConstitucional .rescisionPatron sdi = 90 * sdi ∧
    20 * anios * sdi ≤ indemnizacion20Dias .rescisionPatron true sdi anios frac ∧
    12 * anios * smgZona z ≤ primaAntiguedad z .rescisionPatron w anios frac ∧
    indemnizacionConstitucional .renunciaVoluntaria sdi +
      indemnizacion20Dias .renunciaVoluntaria true sdi anios frac +
      primaAntiguedad z .renunciaVoluntaria w anios frac <
    indemnizacionConstitucional .rescisionPatron sdi +
      indemnizacion20Dias .rescisionPatron true sdi anios frac +
      primaAntiguedad z .rescisionPatron w anios frac := by
  have hren := renuncia_menor_15_sin_prima_ni_indemnizacion z w sdi true anios frac hlt
  have h20 : 20 * anios * sdi ≤ indemnizacion20Dias .rescisionPatron true sdi anios frac := by
    unfold indemnizacion20Dias divRound
    have h365 : (365 : Nat) ≠ 0 := by decide
    simp only [h365, ↓reduceIte]
    have hmul : 20 * anios * sdi * 365 ≤ sdi * 20 * (anios * 365 + frac) := by
      have h1 : 20 * anios * sdi * 365 = sdi * 20 * (anios * 365) := by
        rw [Nat.mul_right_comm 20 anios sdi, Nat.mul_comm 20 sdi, Nat.mul_assoc (sdi * 20) anios 365]
      rw [h1]
      exact Nat.mul_le_mul_left (sdi * 20) (Nat.le_add_right _ _)
    exact (Nat.le_div_iff_mul_le (by decide)).mpr (Nat.le_trans hmul (Nat.le_add_right _ _))
  have hpa : 12 * anios * smgZona z ≤ primaAntiguedad z .rescisionPatron w anios frac := by
    unfold primaAntiguedad divRound
    have h365 : (365 : Nat) ≠ 0 := by decide
    simp only [h365, ↓reduceIte]
    have hbase : smgZona z ≤ salarioBasePrima z w := (prima_antiguedad_topada_dos_smg z w).2
    have hmul : 12 * anios * smgZona z * 365 ≤ salarioBasePrima z w * 12 * (anios * 365 + frac) := by
      have h1 : 12 * anios * smgZona z * 365 = smgZona z * 12 * (anios * 365) := by
        rw [Nat.mul_right_comm 12 anios (smgZona z), Nat.mul_comm 12 (smgZona z),
          Nat.mul_assoc (smgZona z * 12) anios 365]
      rw [h1]
      exact Nat.mul_le_mul (Nat.mul_le_mul_right 12 hbase) (Nat.le_add_right _ _)
    exact (Nat.le_div_iff_mul_le (by decide)).mpr (Nat.le_trans hmul (Nat.le_add_right _ _))
  refine ⟨rfl, h20, hpa, ?_⟩
  rw [hren.1, hren.2.1, hren.2.2]
  change 0 + 0 + 0 < 90 * sdi + _ + _
  have h90 : 0 < 90 * sdi := Nat.mul_pos (by decide) hsdi
  exact Nat.lt_of_lt_of_le h90 (Nat.le_trans (Nat.le_add_right _ _) (Nat.le_add_right _ _))

/-- Theorem 17: Marking aguinaldo (LFT Art. 87) or prima vacacional (LFT Art. 80) as already paid
    zeros the corresponding payout and ISR exemption lines while preserving accrued vacations and
    contractual SDI (LFT Arts. 84 and 89). -/
theorem prestaciones_ya_pagadas_anulan_renglones (e : EntradaLiquidacion) :
    (calcularLiquidacion { e with aguinaldoYaPagado := true }).aguinaldoProporcional = 0 ∧
    (calcularLiquidacion { e with aguinaldoYaPagado := true }).exencionAguinaldo = 0 ∧
    (calcularLiquidacion { e with primaVacacionalYaPagada := true }).primaVacacional = 0 ∧
    (calcularLiquidacion { e with primaVacacionalYaPagada := true }).exencionPrimaVacacional = 0 ∧
    (calcularLiquidacion { e with primaVacacionalYaPagada := true }).vacacionesTotal =
      (calcularLiquidacion e).vacacionesTotal ∧
    (calcularLiquidacion { e with aguinaldoYaPagado := true, primaVacacionalYaPagada := true }).sdi =
      (calcularLiquidacion e).sdi := by
  refine ⟨?_, ?_, ?_, ?_, rfl, rfl⟩ <;>
    simp [calcularLiquidacion, exencionAguinaldoIsr, exencionPrimaVacacionalIsr]

/-- Theorem 18: Under LISR Arts. 93 fr. XI and 27 fr. XI, an accumulated savings fund
    (`fondoAhorro`) meeting social-welfare requirements (`fondoAhorroExento = true`) adds `$0.00`
    additional ISR and passes 1:1 to `totalBruto` and `netoEstimado`. -/
theorem fondo_ahorro_exento_pasa_uno_a_uno_al_neto (e : EntradaLiquidacion) (f : Centavos) :
    let e0 := { e with fondoAhorro := 0, fondoAhorroExento := true }
    let ef := { e with fondoAhorro := f, fondoAhorroExento := true }
    (calcularLiquidacion ef).exencionFondoAhorro = f ∧
    (calcularLiquidacion ef).fondoAhorroGravado = 0 ∧
    (calcularLiquidacion ef).isrTotal = (calcularLiquidacion e0).isrTotal ∧
    (calcularLiquidacion ef).totalBruto = (calcularLiquidacion e0).totalBruto + f ∧
    (calcularLiquidacion ef).netoEstimado = (calcularLiquidacion e0).netoEstimado + f := by
  intro e0 ef
  have hle0 : (calcularLiquidacion e0).isrTotal ≤ (calcularLiquidacion e0).totalBruto :=
    (neto_no_supera_bruto e0).2.1
  have hisr : (calcularLiquidacion ef).isrTotal = (calcularLiquidacion e0).isrTotal := by
    simp [ef, e0, calcularLiquidacion, exencionFondoAhorroIsr]
  have hbruto : (calcularLiquidacion ef).totalBruto = (calcularLiquidacion e0).totalBruto + f := by
    dsimp only [ef, e0, calcularLiquidacion]
    simp only [Nat.add_zero]
    exact Nat.add_right_comm _ f _
  refine ⟨?_, ?_, hisr, hbruto, ?_⟩
  · simp [ef, calcularLiquidacion, exencionFondoAhorroIsr]
  · simp [ef, calcularLiquidacion, exencionFondoAhorroIsr]
  · have hnetEf : (calcularLiquidacion ef).netoEstimado =
        (calcularLiquidacion ef).totalBruto - (calcularLiquidacion ef).isrTotal := rfl
    have hnetE0 : (calcularLiquidacion e0).netoEstimado =
        (calcularLiquidacion e0).totalBruto - (calcularLiquidacion e0).isrTotal := rfl
    rw [hnetEf, hnetE0, hbruto, hisr]
    exact Nat.sub_add_comm hle0

/-- Worked Case 4 (v2): Employer-attributable rescission (LFT Arts. 51, 52, 50 frs. II & III,
    162 fr. III), `$24,000.00/mo` (`$800.00/day`), General zone, `2022-01-15` to `2026-04-15`
    (4 years, 3 months). Pays 90 days SDI + 20 days/yr SDI + prima de antiguedad (no 15-year
    minimum, capped at `2 * SMG General`), with 4 years of 90-UMA separation exemption. -/
def entradaCaso4 : EntradaLiquidacion :=
  { tipo := .rescisionPatron
  , zona := .general
  , salarioDiario := 80000
  , fechaIngreso := ⟨2022, 1, 15⟩
  , fechaSeparacion := ⟨2026, 4, 15⟩
  , diasAguinaldo := 15
  , primaVacacionalBps := 2500
  , vacacionesPendientesDias := 0
  , salariosPendientes := 0
  , prestacionesDiariasFijas := 0
  , aplica20Dias := true
  , conciliacionPresentada := false }

/-- Theorem 19: Exact centavo verification of Worked Case 4 (`casoRescisionImputablePatron4Anios`). -/
theorem casoRescisionImputablePatron4Anios :
    let r := calcularLiquidacion entradaCaso4
    r.antiguedad.aniosCompletos = 4 ∧
    r.antiguedad.mesesAdicionales = 3 ∧
    r.antiguedad.diasAdicionales = 0 ∧
    r.antiguedad.diasFraccionAnio = 90 ∧
    r.antiguedad.diasAnioCalendario = 105 ∧
    r.antiguedad.fraccionMayor6Meses = false ∧
    r.diasVacacionesAnioCurso = 20 ∧
    r.sdi = 84384 ∧
    r.salarioBasePrimaDiario = 63008 ∧
    r.topePrimaAplicado = true ∧
    r.aguinaldoProporcional = 345205 ∧
    r.vacacionesTotal = 394521 ∧
    r.primaVacacional = 98630 ∧
    r.fondoAhorro = 0 ∧
    r.finiquitoBruto = 838356 ∧
    r.indemnizacion90Dias = 7594560 ∧
    r.indemnizacion20DiasMonto = 7166860 ∧
    r.primaAntiguedadMonto = 3210819 ∧
    r.separacionBruto = 17972239 ∧
    r.totalBruto = 18810595 ∧
    r.aniosServicioIsrAplicados = 4 ∧
    r.exencionSeparacion = 4223160 ∧
    r.baseGravableSeparacion = 13749079 ∧
    r.usmo = 2400000 ∧
    r.isrUsmo = 323805 ∧
    r.tasaEfectivaBps = 1349 ∧
    r.isrFiniquito = 21466 ∧
    r.isrSeparacion = 1854751 ∧
    r.isrTotal = 1876217 ∧
    r.netoEstimado = 16934378 ∧
    r.limitePrescripcionArt518 = ⟨2026, 6, 15⟩ ∧
    r.limitePrescripcionArt516 = ⟨2027, 4, 15⟩ := by
  decide

/-- Worked Case 5 (v2): December unjustified dismissal where aguinaldo (LFT Art. 87) and prima
    vacacional (LFT Art. 80) were already paid, `$18,000.00/mo` (`$600.00/day`, below 2x SMG),
    General zone, `2023-03-01` to `2026-12-22` (3 years, 9 months, 21 days). Aguinaldo and
    prima vacacional zero out while unused/proportional vacations and contractual SDI stay intact. -/
def entradaCaso5 : EntradaLiquidacion :=
  { tipo := .despidoInjustificado
  , zona := .general
  , salarioDiario := 60000
  , fechaIngreso := ⟨2023, 3, 1⟩
  , fechaSeparacion := ⟨2026, 12, 22⟩
  , diasAguinaldo := 15
  , primaVacacionalBps := 2500
  , vacacionesPendientesDias := 0
  , salariosPendientes := 0
  , prestacionesDiariasFijas := 0
  , aplica20Dias := false
  , conciliacionPresentada := false
  , aguinaldoYaPagado := true
  , primaVacacionalYaPagada := true }

/-- Theorem 20: Exact centavo verification of Worked Case 5 (`casoDespidoDiciembrePrestacionesPagadas`). -/
theorem casoDespidoDiciembrePrestacionesPagadas :
    let r := calcularLiquidacion entradaCaso5
    r.antiguedad.aniosCompletos = 3 ∧
    r.antiguedad.mesesAdicionales = 9 ∧
    r.antiguedad.diasAdicionales = 21 ∧
    r.antiguedad.diasFraccionAnio = 296 ∧
    r.antiguedad.diasAnioCalendario = 356 ∧
    r.antiguedad.fraccionMayor6Meses = true ∧
    r.diasVacacionesAnioCurso = 18 ∧
    r.sdi = 63205 ∧
    r.salarioBasePrimaDiario = 60000 ∧
    r.topePrimaAplicado = false ∧
    r.aguinaldoProporcional = 0 ∧
    r.vacacionesTotal = 875836 ∧
    r.primaVacacional = 0 ∧
    r.fondoAhorro = 0 ∧
    r.finiquitoBruto = 875836 ∧
    r.indemnizacion90Dias = 5688450 ∧
    r.indemnizacion20DiasMonto = 0 ∧
    r.primaAntiguedadMonto = 2743890 ∧
    r.separacionBruto = 8432340 ∧
    r.totalBruto = 9308176 ∧
    r.exencionAguinaldo = 0 ∧
    r.exencionPrimaVacacional = 0 ∧
    r.baseGravableFiniquito = 875836 ∧
    r.aniosServicioIsrAplicados = 4 ∧
    r.exencionSeparacion = 4223160 ∧
    r.baseGravableSeparacion = 4209180 ∧
    r.isrFiniquito = 59392 ∧
    r.isrSeparacion = 457538 ∧
    r.isrTotal = 516930 ∧
    r.netoEstimado = 8791246 ∧
    r.limitePrescripcionArt518 = ⟨2027, 2, 22⟩ ∧
    r.limitePrescripcionArt516 = ⟨2027, 12, 22⟩ := by
  decide

/-- Worked Case 6 (v2): Voluntary resignation with `$36,000.00 MXN` exempt accumulated savings fund
    (LISR Arts. 93 fr. XI and 27 fr. XI), `$21,000.00/mo` (`$700.00/day`), General zone,
    `2023-06-01` to `2026-08-15` (3 years, 2 months, 14 days). The full savings fund passes 1:1
    to gross and net with `$0.00` additional ISR. -/
def entradaCaso6 : EntradaLiquidacion :=
  { tipo := .renunciaVoluntaria
  , zona := .general
  , salarioDiario := 70000
  , fechaIngreso := ⟨2023, 6, 1⟩
  , fechaSeparacion := ⟨2026, 8, 15⟩
  , diasAguinaldo := 15
  , primaVacacionalBps := 2500
  , vacacionesPendientesDias := 0
  , salariosPendientes := 0
  , prestacionesDiariasFijas := 0
  , aplica20Dias := false
  , conciliacionPresentada := false
  , fondoAhorro := 3600000
  , fondoAhorroExento := true }

/-- Theorem 21: Exact centavo verification of Worked Case 6 (`casoRenunciaConFondoAhorroExento`). -/
theorem casoRenunciaConFondoAhorroExento :
    let r := calcularLiquidacion entradaCaso6
    r.antiguedad.aniosCompletos = 3 ∧
    r.antiguedad.mesesAdicionales = 2 ∧
    r.antiguedad.diasAdicionales = 14 ∧
    r.antiguedad.diasFraccionAnio = 75 ∧
    r.antiguedad.diasAnioCalendario = 227 ∧
    r.antiguedad.fraccionMayor6Meses = false ∧
    r.diasVacacionesAnioCurso = 18 ∧
    r.sdi = 73740 ∧
    r.aguinaldoProporcional = 653014 ∧
    r.vacacionesTotal = 258904 ∧
    r.primaVacacional = 64726 ∧
    r.fondoAhorro = 3600000 ∧
    r.finiquitoBruto = 4576644 ∧
    r.separacionBruto = 0 ∧
    r.totalBruto = 4576644 ∧
    r.exencionAguinaldo = 351930 ∧
    r.exencionPrimaVacacional = 64726 ∧
    r.exencionFondoAhorro = 3600000 ∧
    r.fondoAhorroGravado = 0 ∧
    r.baseGravableFiniquito = 559988 ∧
    r.isrFiniquito = 32056 ∧
    r.isrSeparacion = 0 ∧
    r.isrTotal = 32056 ∧
    r.netoEstimado = 4544588 ∧
    r.limitePrescripcionArt518 = ⟨2026, 10, 15⟩ ∧
    r.limitePrescripcionArt516 = ⟨2027, 8, 15⟩ := by
  decide

-- Illustrative comparisons only. Art. 33 LFT also protects indemnities. These
-- fractions are not statutory rates or a determination that a waiver is valid.
inductive Escenario where
  | completo | tresCuartos | mitad
  deriving Repr, DecidableEq

def separacionEscenario (monto : Centavos) : Escenario → Centavos
  | .completo => monto
  | .tresCuartos => divRound (monto * 75) 100
  | .mitad => divRound (monto * 50) 100

structure Convenio where
  finiquito : Centavos
  separacion : Centavos
  bruto : Centavos
  isr : Centavos
  neto : Centavos
  deriving Repr, DecidableEq

/-- Round once on indemnities plus seniority premium. Reapply the exemption
    and the separation tariff, keeping the final pay and its ISR intact. -/
def escenarioConciliacion (p : ParametrosLiquidacion) (r : ResultadoLiquidacion)
    (escenario : Escenario) : Convenio :=
  let sep := separacionEscenario r.separacionBruto escenario
  let exento := exencionSeparacionIsrCon p sep r.antiguedad.aniosCompletos
    r.antiguedad.fraccionMayor6Meses
  let bruto := r.finiquitoBruto + sep
  let isr := r.isrFiniquito + isrSeparacionArt95Con p (sep - exento) r.usmo
  ⟨r.finiquitoBruto, sep, bruto, isr, bruto - isr⟩

theorem convenio_conserva_finiquito (p : ParametrosLiquidacion) (r : ResultadoLiquidacion)
    (e : Escenario) : (escenarioConciliacion p r e).finiquito = r.finiquitoBruto := rfl

theorem convenio_bruto_monotono (p : ParametrosLiquidacion) (r : ResultadoLiquidacion) :
    (escenarioConciliacion p r .mitad).bruto ≤ (escenarioConciliacion p r .tresCuartos).bruto ∧
    (escenarioConciliacion p r .tresCuartos).bruto ≤ (escenarioConciliacion p r .completo).bruto := by
  simp only [escenarioConciliacion, separacionEscenario, divRound, show (100 : Nat) ≠ 0 by decide,
    ↓reduceIte, Nat.reduceDiv, Nat.add_le_add_iff_left]
  constructor <;> omega

theorem convenio_completo_coincide (p : ParametrosLiquidacion) (e : EntradaLiquidacion) :
    let r := calcularLiquidacionCon p e
    escenarioConciliacion p r .completo =
      ⟨r.finiquitoBruto, r.separacionBruto, r.totalBruto, r.isrTotal, r.netoEstimado⟩ := rfl

/-- Case 1 with a taxable fortnight already paid. The half scenario falls
    below the last ordinary monthly salary and switches withholding branches. -/
def entradaCaso7 : EntradaLiquidacion := { entradaCaso1 with sueldoYaCobradoMes := 1200000 }

theorem casoConciliacionConSueldoPrevio :
    let r := calcularLiquidacion entradaCaso7
    let escenario := escenarioConciliacion params2026 r
    r.baseGravableFiniquito = 869515 ∧ r.isrFiniquito = 158552 ∧
    r.isrFiniquito - isrMensualArt96 r.baseGravableFiniquito = 99847 ∧
    escenario .completo = ⟨1390685, 10292105, 11682790, 977253, 10705537⟩ ∧
    escenario .tresCuartos = ⟨1390685, 7719079, 9109764, 630151, 8479613⟩ ∧
    escenario .mitad = ⟨1390685, 5146053, 6536738, 223064, 6313674⟩ := by
  decide

end Cases.LiquidacionLaboral
