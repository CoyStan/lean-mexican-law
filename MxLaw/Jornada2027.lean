/-
Copyright (c) 2026 mx-law-compiler contributors.
Formalization of Mexico's 2026–2030 workweek transition (Jornada 2027).

# Pinned Statutory Provenance

Cutoff date: `2026-12-08`.
Base repository commit (`radar-normativo-mx`): `a0ff5837f796c6f241fb40e164b31f0f5b206db9`.

Primary instruments formalized (located by offset in `audits/jornada_2027/evidence_table.csv`
and extracted to `params/labor/jornada_schedule.json` in `mx-law-compiler`):
1. **CPEUM art. 123 Apartado A frs. IV & XI reform**
   - Published: DOF `2026-03-03` (vespertina, código `5781417`), in force day of publication.
   - Pinned file: `sources/labor_jornada_2027/raw/dof_20260303_cpeum_123.html`
     (SHA-256 prefix `efcd8a15b6013d60…`).
   - Consolidated CPEUM: SCJN edition `2026-10-07`.
2. **LFT reform (arts. 58, 59, 61, 66, 67, 68, 69, 71, 132 XXXIV, 994 IV Bis;
   transitorios Primero, Segundo, Tercero, Cuarto, Quinto, Séptimo)**
   - Published: DOF `2026-05-01` (código `5786537`), in force `2026-05-01`.
   - Pinned file: `sources/labor_jornada_2027/raw/dof_20260501_lft_jornada.html`
     (SHA-256 prefix `74bc0f036e8c2d66…`).
   - Consolidated LFT: SCJN edition `2026-05-14`.
3. **LSS art. 27 fr. IX & last ¶** — Consolidated SCJN edition `2026-01-15`.
4. **LISR art. 93 fr. I** — Consolidated SCJN edition `2026-11-13`.
5. **STPS dispositions under LFT art. 132 XXXIV** — Not located in DOF daily indexes
   from `2026-05-01` to `2026-12-08` (`sources/labor_jornada_2027/dof_index_scan.json`);
   transitorio Quinto sets entry into force from `2027-01-01`.

# Legal Disclaimer

This module formalizes literal readings of the statutory texts and executable
parameterizations from `verifiers/labor_jornada_engine.py`. It does **not**
constitute legal advice, a compliance determination, or a statement of vigencia.
Where the statutory text leaves an ambiguity unresolved (`art58_distribution`,
`art68_threshold`, `sbc_margins`, `excess_over_art68_rate`, `hourly_divisor`),
every literal candidate reading is modeled explicitly as a branch.

# Units

All time durations are represented in half-hours (`HalfHours := Nat`, where
`2 = 1 hour`, `14 = 7 hours`, `15 = 7.5 hours`, `16 = 8 hours`, `18 = 9 hours`,
`24 = 12 hours`, `92 = 46 hours`, etc.) so arithmetic is exact over `Nat` with
zero rounding error. Wage multiples (overtime pay and SBC exclusions) are likewise
in `HalfHours`-of-hourly-wage `h` (`2 = 1 × h`, `40 = 20 × h`, `42 = 21 × h`).
-/

namespace MxLaw.Jornada2027

/-! ## 1. Statutory Parameters (`params/labor/jornada_schedule.json`) -/

/-- Time durations in exact half-hours (`1 hour = 2`, `7.5 hours = 15`, `8 hours = 16`). -/
abbrev HalfHours := Nat

/-- Transition calendar years governed by transitorios Segundo & Cuarto (DOF 2026-05-01). -/
inductive TransitionYear where
  | y2026
  | y2027
  | y2028
  | y2029
  | y2030
  deriving DecidableEq, Repr, Inhabited

/-- Ordinary weekly workweek cap under transitorio Segundo (DOF 2026-05-01, L13)
and CPEUM decree transitorio Tercero (DOF 2026-03-03, C05):
48 h (2026) → 46 h (2027) → 44 h (2028) → 42 h (2029) → 40 h (2030). -/
def segundoWeeklyOrdinary : TransitionYear → HalfHours
  | .y2026 => 96 -- 48 h
  | .y2027 => 92 -- 46 h
  | .y2028 => 88 -- 44 h
  | .y2029 => 84 -- 42 h
  | .y2030 => 80 -- 40 h

/-- Transitional weekly overtime cap under transitorio Cuarto (DOF 2026-05-01, L15):
9 h (2026) → 9 h (2027) → 10 h (2028) → 11 h (2029) → 12 h (2030). -/
def cuartoWeeklyOvertime : TransitionYear → HalfHours
  | .y2026 => 18 -- 9 h
  | .y2027 => 18 -- 9 h
  | .y2028 => 20 -- 10 h
  | .y2029 => 22 -- 11 h
  | .y2030 => 24 -- 12 h

/-- Constitutional weekly overtime ceiling under CPEUM art. 123-A XI ¶1 (DOF 2026-03-03, C02): 12 h. -/
def cpeumOvertimeCeiling : HalfHours := 24 -- 12 h

/-- Literal LFT art. 66 weekly overtime figure (DOF 2026-05-01, L04): 12 h. -/
def art66LiteralWeekly : HalfHours := 24 -- 12 h

/-- LFT art. 66 daily overtime cap (L04): 4 h per day. -/
def art66DailyCap : HalfHours := 8 -- 4 h

/-- LFT art. 66 maximum overtime days per week (L04): 4 days. -/
def art66MaxDays : Nat := 4

/-- LFT art. 68 ¶2 weekly triple-rate overtime band (L05): 4 h. -/
def art68WeeklyBand : HalfHours := 8 -- 4 h

/-- LFT art. 68 ¶3 total daily work ceiling (ordinary + overtime, L06): 12 h. -/
def art68DailyCeiling : HalfHours := 24 -- 12 h

/-- Shift classifications under LFT art. 60 (R01). -/
inductive ShiftKind where
  | diurna
  | nocturna
  | mixta
  deriving DecidableEq, Repr, Inhabited

/-- Daily ordinary duration by shift kind under LFT art. 61 (DOF 2026-05-01, L03):
8 h diurna, 7 h nocturna, 7.5 h mixta. -/
def art61DailyCap : ShiftKind → HalfHours
  | .diurna   => 16 -- 8 h
  | .nocturna => 14 -- 7 h
  | .mixta    => 15 -- 7.5 h

/-! ## 2. Statutory Interpretation Branches -/

/-- Interpretation key `art58_distribution`:
With a written agreement under LFT art. 58 ¶2 (L01), may daily hours exceed the
LFT art. 61 daily duration without generating overtime, provided the weekly
ordinary cap is respected? -/
inductive Art58Reading where
  /-- LFT 61 fixes daily duration; hours above it are extraordinary (LFT 66). -/
  | dailyCapBinds
  /-- LFT 58 ¶2 lets the parties redistribute weekly hours; only the weekly cap
  and the LFT 68 ¶3 12-hour daily ceiling bind. -/
  | agreementRedistributes
  deriving DecidableEq, Repr, Inhabited

/-- Interpretation key `art68_threshold`:
In a transition year (`cuartoWeeklyOvertime y < 12 h`), does "lo establecido en el
artículo 66" in LFT art. 68 ¶2 refer to transitorio Cuarto's figure or art. 66's 12 h? -/
inductive Art68Threshold where
  /-- Double-rate band = Cuarto figure; triple-rate band = next 4 h. -/
  | cuartoFigure
  /-- Art. 66's 12 h governs the rate bands; Cuarto only caps mandatory volume. -/
  | art66Literal
  deriving DecidableEq, Repr, Inhabited

/-- Interpretation key `sbc_margins`:
Which "márgenes señalados en la Ley Federal del Trabajo" does LSS art. 27 IX (R06)
and LISR art. 93 I (R08/R09) refer to after `2026-05-01`? -/
inductive SbcMargins where
  /-- Current LFT 66 modulated by Cuarto: Cuarto weekly figure, ≤ 4 h/day, ≤ 4 days. -/
  | lftCurrent
  /-- LFT 66 literal text without Cuarto: 12 h/week, ≤ 4 h/day, ≤ 4 days. -/
  | art66Literal
  /-- Superseded 1970 LFT 66 (3 h/day, 3 times/week, 9 h/week); no IMSS instrument located. -/
  | legacy3x3
  deriving DecidableEq, Repr, Inhabited

/-- Interpretation key `excess_over_art68_rate`:
Rate applied to overtime exceeding the 4-hour art. 68 ¶2 band (which LFT 68 ¶3 forbids). -/
inductive Beyond68Rate where
  | triple
  | undetermined
  deriving DecidableEq, Repr, Inhabited

/-! ## 3. Schedule Representation and Daily/Weekly Evaluator -/

/-- Effective work for one day (shift kind plus effective duration in half-hours,
including non-leavable breaks per LFT art. 64). -/
structure DayEntry where
  kind : ShiftKind
  effective : HalfHours
  deriving DecidableEq, Repr, Inhabited

/-- A weekly schedule as an ordered list of worked days. -/
structure WeekSchedule where
  days : List DayEntry
  deriving DecidableEq, Repr, Inhabited

/-- A schedule satisfies the LFT art. 68 ¶3 daily ceiling if every day is at most 12 h. -/
def validDailyCeiling (w : WeekSchedule) : Prop :=
  ∀ d ∈ w.days, d.effective ≤ art68DailyCeiling

/-- Intermediate per-day record before allocating weekly excess from the end of the week. -/
structure DayPre where
  kind : ShiftKind
  effective : HalfHours
  dailyCap : HalfHours
  dailyExcess : HalfHours
  ordinary0 : HalfHours
  deriving DecidableEq, Repr, Inhabited

/-- Final per-day hour decomposition (no hour counted twice). -/
structure DayHours where
  kind : ShiftKind
  effective : HalfHours
  dailyCap : HalfHours
  dailyExcess : HalfHours
  weeklyExcess : HalfHours
  ordinary : HalfHours
  deriving DecidableEq, Repr, Inhabited

/-- Total overtime on a single day is daily excess plus weekly excess. -/
def DayHours.overtime (d : DayHours) : HalfHours :=
  d.dailyExcess + d.weeklyExcess

/-- Per-day overtime partitioned into LFT 66 (double), LFT 68 (triple), and beyond-68 bands. -/
structure TieredDay where
  day : DayHours
  art66 : HalfHours
  art68 : HalfHours
  beyond68 : HalfHours
  deriving DecidableEq, Repr, Inhabited

/-- Step 1 of `overtime_by_day`: compute daily excess and remaining ordinary hours per day. -/
def preDay (r : Art58Reading) (d : DayEntry) : DayPre :=
  let dailyCap := art61DailyCap d.kind
  let dailyExcess := match r with
    | .dailyCapBinds          => d.effective - dailyCap
    | .agreementRedistributes => 0
  { kind := d.kind
    effective := d.effective
    dailyCap := dailyCap
    dailyExcess := dailyExcess
    ordinary0 := d.effective - dailyExcess }

def sumPreOrdinary : List DayPre → HalfHours
  | [] => 0
  | d :: ds => d.ordinary0 + sumPreOrdinary ds

def sumPreDailyExcess : List DayPre → HalfHours
  | [] => 0
  | d :: ds => d.dailyExcess + sumPreDailyExcess ds

def sumEffectiveDays : List DayEntry → HalfHours
  | [] => 0
  | d :: ds => d.effective + sumEffectiveDays ds

def sumOrdinary : List DayHours → HalfHours
  | [] => 0
  | d :: ds => d.ordinary + sumOrdinary ds

def sumOvertime : List DayHours → HalfHours
  | [] => 0
  | d :: ds => d.overtime + sumOvertime ds

def sumArt66 : List TieredDay → HalfHours
  | [] => 0
  | d :: ds => d.art66 + sumArt66 ds

def sumArt68 : List TieredDay → HalfHours
  | [] => 0
  | d :: ds => d.art68 + sumArt68 ds

def sumBeyond68 : List TieredDay → HalfHours
  | [] => 0
  | d :: ds => d.beyond68 + sumBeyond68 ds

/-- Step 2 of `overtime_by_day`: attribute weekly surplus above `segundoWeeklyOrdinary y`
starting from the last worked day (2a./J. 76/2018 weekly computation).
Recursing on `ds` before processing `d` implements a right-to-left pass cleanly. -/
def allocateWeeklyExcessAux (surplus : HalfHours) : List DayPre → List DayHours × HalfHours
  | [] => ([], surplus)
  | d :: ds =>
    let (rest, rem) := allocateWeeklyExcessAux surplus ds
    let moved := min rem d.ordinary0
    let row : DayHours :=
      { kind := d.kind
        effective := d.effective
        dailyCap := d.dailyCap
        dailyExcess := d.dailyExcess
        weeklyExcess := moved
        ordinary := d.ordinary0 - moved }
    (row :: rest, rem - moved)

/-- Decompose each day of `w` into ordinary hours, daily excess, and weekly excess. -/
def overtimeByDay (w : WeekSchedule) (y : TransitionYear) (r : Art58Reading) : List DayHours :=
  let pre := w.days.map (preDay r)
  let surplus := sumPreOrdinary pre - segundoWeeklyOrdinary y
  (allocateWeeklyExcessAux surplus pre).1

def totalEffective (w : WeekSchedule) : HalfHours :=
  sumEffectiveDays w.days

def totalOrdinary (w : WeekSchedule) (y : TransitionYear) (r : Art58Reading) : HalfHours :=
  sumOrdinary (overtimeByDay w y r)

def totalOvertime (w : WeekSchedule) (y : TransitionYear) (r : Art58Reading) : HalfHours :=
  sumOvertime (overtimeByDay w y r)

/-- Weekly double-rate ceiling under `Art68Threshold`. -/
def thresholdBand (y : TransitionYear) (t : Art68Threshold) : HalfHours :=
  match t with
  | .cuartoFigure => cuartoWeeklyOvertime y
  | .art66Literal => art66LiteralWeekly

/-- Assign overtime hours in day order to the art. 66 band, art. 68 band, and beyond-68 band. -/
def tierOvertimeAux (band66 used66 used68 : HalfHours) (daysWith66 : Nat) :
    List DayHours → List TieredDay
  | [] => []
  | r :: rs =>
    let rem0 := r.overtime
    if rem0 == 0 then
      { day := r, art66 := 0, art68 := 0, beyond68 := 0 } ::
        tierOvertimeAux band66 used66 used68 daysWith66 rs
    else
      let canTake66 := daysWith66 < art66MaxDays && used66 < band66
      let take66 :=
        if canTake66 then min rem0 (min art66DailyCap (band66 - used66))
        else 0
      let used66' := used66 + take66
      let daysWith66' := if take66 > 0 then daysWith66 + 1 else daysWith66
      let rem1 := rem0 - take66
      let take68 := min rem1 (art68WeeklyBand - used68)
      let used68' := used68 + take68
      let beyond := rem1 - take68
      { day := r, art66 := take66, art68 := take68, beyond68 := beyond } ::
        tierOvertimeAux band66 used66' used68' daysWith66' rs

def tierOvertime (rows : List DayHours) (y : TransitionYear) (t : Art68Threshold) : List TieredDay :=
  tierOvertimeAux (thresholdBand y t) 0 0 0 rows

def art66Hours (w : WeekSchedule) (y : TransitionYear) (r : Art58Reading)
    (t : Art68Threshold) : HalfHours :=
  sumArt66 (tierOvertime (overtimeByDay w y r) y t)

def art68Hours (w : WeekSchedule) (y : TransitionYear) (r : Art58Reading)
    (t : Art68Threshold) : HalfHours :=
  sumArt68 (tierOvertime (overtimeByDay w y r) y t)

def beyond68Hours (w : WeekSchedule) (y : TransitionYear) (r : Art58Reading)
    (t : Art68Threshold) : HalfHours :=
  sumBeyond68 (tierOvertime (overtimeByDay w y r) y t)

/-- Total overtime pay (in `HalfHours`-of-hourly-wage `h`) under triple-rate extension
for any hours beyond art. 68 (which equals the unique resolved pay whenever `beyond68 = 0`). -/
def overtimePay (w : WeekSchedule) (y : TransitionYear) (r : Art58Reading)
    (t : Art68Threshold) : HalfHours :=
  2 * art66Hours w y r t + 3 * art68Hours w y r t + 3 * beyond68Hours w y r t

/-- Option-valued overtime pay modeling `excess_over_art68_rate` (`triple` vs `undetermined`). -/
def overtimePayWithRate (w : WeekSchedule) (y : TransitionYear) (r : Art58Reading)
    (t : Art68Threshold) (br : Beyond68Rate) : Option HalfHours :=
  let a66 := art66Hours w y r t
  let a68 := art68Hours w y r t
  let bey := beyond68Hours w y r t
  match br with
  | .triple => some (2 * a66 + 3 * a68 + 3 * bey)
  | .undetermined => if bey == 0 then some (2 * a66 + 3 * a68) else none

/-! ## 4. IMSS SBC Exclusion and LISR Exemption Margins -/

/-- `(dailyCap, maxDays, weeklyCap)` for LSS art. 27 IX / LISR art. 93 I under each `SbcMargins`. -/
def sbcMarginParams (y : TransitionYear) (m : SbcMargins) : HalfHours × Nat × HalfHours :=
  match m with
  | .lftCurrent   => (art66DailyCap, art66MaxDays, cuartoWeeklyOvertime y)
  | .art66Literal => (art66DailyCap, art66MaxDays, art66LiteralWeekly)
  | .legacy3x3    => (6, 3, 18) -- 3 h/day, 3 days/week, 9 h/week

def withinMarginsAux (daily : HalfHours) (maxDays : Nat) (weekly : HalfHours)
    (inside : HalfHours) (countedDays : Nat) : List DayHours → HalfHours
  | [] => inside
  | r :: rs =>
    if r.overtime == 0 || countedDays >= maxDays then
      withinMarginsAux daily maxDays weekly inside countedDays rs
    else
      let take := min r.overtime (min daily (weekly - inside))
      let inside' := inside + take
      let countedDays' := if take > 0 then countedDays + 1 else countedDays
      withinMarginsAux daily maxDays weekly inside' countedDays' rs

def withinMargins (w : WeekSchedule) (y : TransitionYear) (r : Art58Reading)
    (m : SbcMargins) : HalfHours :=
  let (daily, maxDays, weekly) := sbcMarginParams y m
  withinMarginsAux daily maxDays weekly 0 0 (overtimeByDay w y r)

/-- Parametric SBC exclusion (LSS art. 27 IX) depending on `Art58Reading`, `Art68Threshold`,
and `SbcMargins`. -/
def sbcExcludedFull (w : WeekSchedule) (y : TransitionYear) (r : Art58Reading)
    (t : Art68Threshold) (m : SbcMargins) : HalfHours :=
  let inside := withinMargins w y r m
  let a66 := art66Hours w y r t
  2 * min inside a66 + 3 * (inside - a66)

/-- Default-branch SBC exclusion (under `dailyCapBinds` and `cuartoFigure`) used to
isolate the `sbc_margins` three-way split. -/
def sbcExcluded (w : WeekSchedule) (y : TransitionYear) (m : SbcMargins) : HalfHours :=
  sbcExcludedFull w y .dailyCapBinds .cuartoFigure m

/-! ## 5. Hourly-Rate Divisor Candidates (Transitorio Séptimo) -/

/-- Exact rational ratio `num / den` with `0 < den`, compared by cross-multiplication. -/
structure Ratio where
  num : Nat
  den : Nat
  den_pos : 0 < den
  deriving DecidableEq, Repr

def Ratio.lt (a b : Ratio) : Prop := a.num * b.den < b.num * a.den
def Ratio.le (a b : Ratio) : Prop := a.num * b.den ≤ b.num * a.den
def Ratio.equiv (a b : Ratio) : Prop := a.num * b.den = b.num * a.den

instance (a b : Ratio) : Decidable (Ratio.lt a b) :=
  inferInstanceAs (Decidable (a.num * b.den < b.num * a.den))

instance (a b : Ratio) : Decidable (Ratio.le a b) :=
  inferInstanceAs (Decidable (a.num * b.den ≤ b.num * a.den))

instance (a b : Ratio) : Decidable (Ratio.equiv a b) :=
  inferInstanceAs (Decidable (a.num * b.den = b.num * a.den))

private theorem segundo_pos (y : TransitionYear) : 0 < segundoWeeklyOrdinary y := by
  cases y <;> decide

/-- Candidate 1 (`daily_over_8`): daily wage `W ÷ 8 h` (`= 2 / 16` in half-hours). -/
def hourlyRateDailyOver8 : Ratio :=
  { num := 2, den := 16, den_pos := by decide }

/-- Candidate 2 (`week_6_days_over_cap`): 6 worked days `6W ÷ cap` (`= 12 / segundoWeeklyOrdinary y`). -/
def hourlyRate6DaysOverCap (y : TransitionYear) : Ratio :=
  { num := 12, den := segundoWeeklyOrdinary y, den_pos := segundo_pos y }

/-- Candidate 3 (`week_7_days_over_cap`): 7 paid days `7W ÷ cap` (`= 14 / segundoWeeklyOrdinary y`). -/
def hourlyRate7DaysOverCap (y : TransitionYear) : Ratio :=
  { num := 14, den := segundoWeeklyOrdinary y, den_pos := segundo_pos y }

/-- Monthly-wage (`M / 30` per LFT art. 89 ¶3) equivalents of the three hourly candidates. -/
def monthlyRateDailyOver8 : Ratio :=
  { num := 2, den := 30 * 16, den_pos := by decide }

def monthlyRate6DaysOverCap (y : TransitionYear) : Ratio :=
  { num := 12, den := 30 * segundoWeeklyOrdinary y,
    den_pos := Nat.mul_pos (by decide) (segundo_pos y) }

def monthlyRate7DaysOverCap (y : TransitionYear) : Ratio :=
  { num := 14, den := 30 * segundoWeeklyOrdinary y,
    den_pos := Nat.mul_pos (by decide) (segundo_pos y) }

/-! ## 6. Electronic Time Record Timeline (LFT 132 XXXIV, 994 IV Bis, Quinto) -/

/-- Simple `YYYYMMDD` integer date for exact order comparisons (`20260501` = decree,
`20261208` = audit cutoff, `20270101` = transitorio Quinto). -/
abbrev DateInt := Nat

def decreeInForceDate : DateInt := 20260501
def cutoffDate : DateInt := 20261208
def quintoInForceDate : DateInt := 20270101

structure RegistroState where
  obligationInForce : Bool
  dispositionsInForce : Bool
  scopeDetermined : Bool
  penaltyApplicable : Option Bool
  fullProof : Option Bool
  deriving DecidableEq, Repr, Inhabited

def evalRegistro (asOf : DateInt) (rulesPublished : Bool)
    (employerInScope : Option Bool) (agreementOnRecord : Bool) : RegistroState :=
  let obInForce := asOf >= decreeInForceDate
  let dispInForce := rulesPublished && (asOf >= quintoInForceDate)
  let (scopeDet, pen) :=
    if !obInForce then (false, some false)
    else if !dispInForce then (false, none)
    else match employerInScope with
      | none => (true, none)
      | some inScope => (true, some inScope)
  let proof :=
    if !obInForce then some false
    else if agreementOnRecord then some true
    else none
  { obligationInForce := obInForce
    dispositionsInForce := dispInForce
    scopeDetermined := scopeDet
    penaltyApplicable := pen
    fullProof := proof }

/-! ## 7. Core Verified Theorems -/

/-- **Theorem 1 (`constitutional_compatibility`)**:
For every transition year `y` (2026–2030), LFT transitorio Cuarto's weekly
overtime figure (9/9/10/11/12 h) never exceeds CPEUM art. 123-A XI's 12 h ceiling. -/
theorem constitutional_compatibility :
    ∀ y : TransitionYear, cuartoWeeklyOvertime y ≤ cpeumOvertimeCeiling := by
  intro y
  cases y <;> decide

/-- **Theorem 2 (`ordinary_cap_strictly_decreasing`)**:
Across consecutive transition years 2026 → 2027 → 2028 → 2029 → 2030, transitorio
Segundo's ordinary weekly cap strictly decreases by exactly 2 hours (`4` half-hours) each year
(48 → 46 → 44 → 42 → 40 h). -/
theorem ordinary_cap_strictly_decreasing :
    segundoWeeklyOrdinary .y2027 + 4 = segundoWeeklyOrdinary .y2026 ∧
    segundoWeeklyOrdinary .y2028 + 4 = segundoWeeklyOrdinary .y2027 ∧
    segundoWeeklyOrdinary .y2029 + 4 = segundoWeeklyOrdinary .y2028 ∧
    segundoWeeklyOrdinary .y2030 + 4 = segundoWeeklyOrdinary .y2029 ∧
    segundoWeeklyOrdinary .y2027 < segundoWeeklyOrdinary .y2026 ∧
    segundoWeeklyOrdinary .y2028 < segundoWeeklyOrdinary .y2027 ∧
    segundoWeeklyOrdinary .y2029 < segundoWeeklyOrdinary .y2028 ∧
    segundoWeeklyOrdinary .y2030 < segundoWeeklyOrdinary .y2029 := by
  decide

private theorem preDay_conserves (r : Art58Reading) (d : DayEntry) :
    (preDay r d).ordinary0 + (preDay r d).dailyExcess = d.effective := by
  cases r
  · simp only [preDay]
    exact Nat.sub_add_cancel (Nat.sub_le d.effective (art61DailyCap d.kind))
  · simp only [preDay, Nat.sub_zero, Nat.add_zero]

private theorem preMap_conserves (r : Art58Reading) (ds : List DayEntry) :
    sumPreOrdinary (ds.map (preDay r)) + sumPreDailyExcess (ds.map (preDay r)) =
      sumEffectiveDays ds := by
  induction ds with
  | nil => rfl
  | cons d ds ih =>
    simp only [List.map_cons, sumPreOrdinary, sumPreDailyExcess, sumEffectiveDays]
    rw [Nat.add_add_add_comm, preDay_conserves r d, ih]

private theorem allocateWeeklyExcessAux_conserves (surplus : HalfHours) (ds : List DayPre) :
    sumOrdinary (allocateWeeklyExcessAux surplus ds).1 +
      sumOvertime (allocateWeeklyExcessAux surplus ds).1 =
      sumPreOrdinary ds + sumPreDailyExcess ds := by
  induction ds with
  | nil =>
    simp only [allocateWeeklyExcessAux, sumOrdinary, sumOvertime, sumPreOrdinary, sumPreDailyExcess]
  | cons d ds ih =>
    simp only [allocateWeeklyExcessAux, sumOrdinary, sumOvertime, sumPreOrdinary, sumPreDailyExcess,
      DayHours.overtime]
    have hmin : min (allocateWeeklyExcessAux surplus ds).2 d.ordinary0 ≤ d.ordinary0 :=
      Nat.min_le_right _ _
    have hjoin : ∀ (ord m tailOrd de tailOt tailPreOrd tailPreDe : Nat),
        m ≤ ord → tailOrd + tailOt = tailPreOrd + tailPreDe →
        ((ord - m) + tailOrd) + ((de + m) + tailOt) = (ord + tailPreOrd) + (de + tailPreDe) := by
      intro ord m tailOrd de tailOt tailPreOrd tailPreDe hm heq
      omega
    exact hjoin d.ordinary0 (min (allocateWeeklyExcessAux surplus ds).2 d.ordinary0)
      (sumOrdinary (allocateWeeklyExcessAux surplus ds).1) d.dailyExcess
      (sumOvertime (allocateWeeklyExcessAux surplus ds).1)
      (sumPreOrdinary ds) (sumPreDailyExcess ds) hmin ih

/-- **Theorem 3 (`hours_conservation`)**:
For EVERY schedule `w : WeekSchedule`, year `y`, and `Art58Reading` `r`,
`totalOrdinary w y r + totalOvertime w y r = totalEffective w`.
No effective hour is created, lost, or double-counted between ordinary and overtime. -/
theorem hours_conservation (w : WeekSchedule) (y : TransitionYear) (r : Art58Reading) :
    totalOrdinary w y r + totalOvertime w y r = totalEffective w := by
  simp only [totalOrdinary, totalOvertime, totalEffective, overtimeByDay]
  rw [allocateWeeklyExcessAux_conserves, preMap_conserves]

private theorem allocateWeeklyExcessAux_ordinary (surplus : HalfHours) (ds : List DayPre) :
    sumOrdinary (allocateWeeklyExcessAux surplus ds).1 +
      (surplus - (allocateWeeklyExcessAux surplus ds).2) = sumPreOrdinary ds ∧
    (allocateWeeklyExcessAux surplus ds).2 ≤ surplus := by
  induction ds with
  | nil =>
    simp only [allocateWeeklyExcessAux, sumOrdinary, sumPreOrdinary, Nat.sub_self, Nat.add_zero]
    exact ⟨trivial, Nat.le_refl _⟩
  | cons d ds ih =>
    rcases ih with ⟨ih_eq, ih_le⟩
    simp only [allocateWeeklyExcessAux, sumOrdinary, sumPreOrdinary]
    have h1 : min (allocateWeeklyExcessAux surplus ds).2 d.ordinary0 ≤
        (allocateWeeklyExcessAux surplus ds).2 := Nat.min_le_left _ _
    have h2 : min (allocateWeeklyExcessAux surplus ds).2 d.ordinary0 ≤ d.ordinary0 :=
      Nat.min_le_right _ _
    constructor
    · have hjoin : ∀ (ord m tailOrd surp rem tailPre : Nat),
          m ≤ rem → m ≤ ord → rem ≤ surp →
          tailOrd + (surp - rem) = tailPre →
          ((ord - m) + tailOrd) + (surp - (rem - m)) = ord + tailPre := by
        intro ord m tailOrd surp rem tailPre hm1 hm2 hle heq
        omega
      exact hjoin d.ordinary0 (min (allocateWeeklyExcessAux surplus ds).2 d.ordinary0)
        (sumOrdinary (allocateWeeklyExcessAux surplus ds).1) surplus
        (allocateWeeklyExcessAux surplus ds).2 (sumPreOrdinary ds) h1 h2 ih_le ih_eq
    · exact Nat.le_trans (Nat.sub_le _ _) ih_le

/-- Supplementary structural theorem: under every `Art58Reading` and `TransitionYear`,
`totalOrdinary w y r ≤ segundoWeeklyOrdinary y`. -/
private theorem allocateWeeklyExcessAux_rem_zero_or_ordinary_zero
    (surplus : HalfHours) (ds : List DayPre) :
    (allocateWeeklyExcessAux surplus ds).2 = 0 ∨
      sumOrdinary (allocateWeeklyExcessAux surplus ds).1 = 0 := by
  induction ds with
  | nil =>
    dsimp [allocateWeeklyExcessAux, sumOrdinary]
    right; rfl
  | cons d ds ih =>
    simp only [allocateWeeklyExcessAux, sumOrdinary]
    rcases ih with hrem | hord
    · left
      rw [hrem, Nat.min_eq_left (Nat.zero_le _), Nat.sub_zero]
    · by_cases hle : (allocateWeeklyExcessAux surplus ds).2 ≤ d.ordinary0
      · left
        rw [Nat.min_eq_left hle, Nat.sub_self]
      · right
        have hgt : d.ordinary0 ≤ (allocateWeeklyExcessAux surplus ds).2 :=
          Nat.le_of_lt (Nat.lt_of_not_le hle)
        rw [Nat.min_eq_right hgt, Nat.sub_self, hord]

theorem ordinary_capped_by_segundo (w : WeekSchedule) (y : TransitionYear) (r : Art58Reading) :
    totalOrdinary w y r ≤ segundoWeeklyOrdinary y := by
  simp only [totalOrdinary, overtimeByDay]
  have h1 := (allocateWeeklyExcessAux_ordinary
    (sumPreOrdinary (w.days.map (preDay r)) - segundoWeeklyOrdinary y)
    (w.days.map (preDay r))).1
  have h2 := allocateWeeklyExcessAux_rem_zero_or_ordinary_zero
    (sumPreOrdinary (w.days.map (preDay r)) - segundoWeeklyOrdinary y)
    (w.days.map (preDay r))
  rcases h2 with hrem | hord
  · rw [hrem, Nat.sub_zero] at h1
    by_cases hcap : segundoWeeklyOrdinary y ≤ sumPreOrdinary (w.days.map (preDay r))
    · have hle : ∀ (ord pre cap : Nat), cap ≤ pre → ord + (pre - cap) = pre → ord ≤ cap := by
        intro ord pre cap hc heq; omega
      exact hle _ _ _ hcap h1
    · have hlt : sumPreOrdinary (w.days.map (preDay r)) ≤ segundoWeeklyOrdinary y :=
        Nat.le_of_lt (Nat.lt_of_not_le hcap)
      have hle : ∀ (ord pre cap : Nat), pre ≤ cap → ord + (pre - cap) = pre → ord ≤ cap := by
        intro ord pre cap hc heq; omega
      exact hle _ _ _ hlt h1
  · rw [hord]
    exact Nat.zero_le _

private theorem tierOvertimeAux_conserves (band66 used66 used68 : HalfHours) (daysWith66 : Nat)
    (rs : List DayHours) :
    sumArt66 (tierOvertimeAux band66 used66 used68 daysWith66 rs) +
      sumArt68 (tierOvertimeAux band66 used66 used68 daysWith66 rs) +
      sumBeyond68 (tierOvertimeAux band66 used66 used68 daysWith66 rs) =
      sumOvertime rs := by
  induction rs generalizing used66 used68 daysWith66 with
  | nil =>
    simp only [tierOvertimeAux, sumArt66, sumArt68, sumBeyond68, sumOvertime]
  | cons r rs ih =>
    simp only [tierOvertimeAux]
    split
    · next hzero =>
      simp only [sumArt66, sumArt68, sumBeyond68, sumOvertime]
      have hrem : r.overtime = 0 := by simp at hzero; exact hzero
      rw [hrem, Nat.zero_add, Nat.zero_add, Nat.zero_add, ih, Nat.zero_add]
    · next _ =>
      simp only [sumArt66, sumArt68, sumBeyond68, sumOvertime]
      have h66_le :
          (if (daysWith66 < art66MaxDays && used66 < band66) = true then
            min r.overtime (min art66DailyCap (band66 - used66)) else 0) ≤ r.overtime := by
        split
        · exact Nat.min_le_left _ _
        · exact Nat.zero_le _
      have h68_le :
          min (r.overtime - if (daysWith66 < art66MaxDays && used66 < band66) = true then
            min r.overtime (min art66DailyCap (band66 - used66)) else 0) (art68WeeklyBand - used68) ≤
          r.overtime - if (daysWith66 < art66MaxDays && used66 < band66) = true then
            min r.overtime (min art66DailyCap (band66 - used66)) else 0 :=
        Nat.min_le_left _ _
      have htail := ih
        (used66 + if (daysWith66 < art66MaxDays && used66 < band66) = true then
          min r.overtime (min art66DailyCap (band66 - used66)) else 0)
        (used68 + min (r.overtime - if (daysWith66 < art66MaxDays && used66 < band66) = true then
          min r.overtime (min art66DailyCap (band66 - used66)) else 0) (art68WeeklyBand - used68))
        (if (if (daysWith66 < art66MaxDays && used66 < band66) = true then
          min r.overtime (min art66DailyCap (band66 - used66)) else 0) > 0 then
          daysWith66 + 1 else daysWith66)
      have hjoin : ∀ (t66 a66 t68 a68 b68 rem tail : Nat),
          t66 ≤ rem → t68 ≤ rem - t66 → a66 + a68 + b68 = tail →
          (t66 + a66) + (t68 + a68) + ((rem - t66 - t68) + b68) = rem + tail := by
        intro t66 a66 t68 a68 b68 rem tail h1 h2 ht
        omega
      exact hjoin _ _ _ _ _ _ _ h66_le h68_le htail

/-- **Theorem 4 (`overtime_tier_partition`)**:
For EVERY schedule `w`, year `y`, `Art58Reading` `r`, and `Art68Threshold` `t`,
`art66Hours + art68Hours + beyond68Hours = totalOvertime`. -/
theorem overtime_tier_partition (w : WeekSchedule) (y : TransitionYear)
    (r : Art58Reading) (t : Art68Threshold) :
    art66Hours w y r t + art68Hours w y r t + beyond68Hours w y r t = totalOvertime w y r := by
  unfold art66Hours art68Hours beyond68Hours totalOvertime tierOvertime
  exact tierOvertimeAux_conserves (thresholdBand y t) 0 0 0 (overtimeByDay w y r)

/-- Exact tier-by-tier convergence in 2030: `tierOvertime` outputs are identical
under `.cuartoFigure` and `.art66Literal` for every schedule and art. 58 reading. -/
theorem tierOvertime_convergence_2030 (w : WeekSchedule) (r : Art58Reading) :
    tierOvertime (overtimeByDay w .y2030 r) .y2030 .cuartoFigure =
    tierOvertime (overtimeByDay w .y2030 r) .y2030 .art66Literal := by
  unfold tierOvertime thresholdBand cuartoWeeklyOvertime art66LiteralWeekly
  rfl

/-- **Theorem 5 (`transition_convergence_2030`)**:
For EVERY schedule `w` and `Art58Reading` `r`, in year `2030` (when Cuarto reaches 12 h
and coincides with LFT art. 66), the `art68_threshold` ambiguity provably vanishes. -/
theorem transition_convergence_2030 (w : WeekSchedule) (r : Art58Reading) :
    overtimePay w .y2030 r .cuartoFigure = overtimePay w .y2030 r .art66Literal := by
  unfold overtimePay art66Hours art68Hours beyond68Hours
  rw [tierOvertime_convergence_2030 w r]

/-- In 2030, `overtimePayWithRate` also converges across `art68_threshold` for both
`Beyond68Rate` readings, and `sbcExcludedFull` converges across `lftCurrent` vs `art66Literal`. -/
theorem transition_convergence_2030_full (w : WeekSchedule) (r : Art58Reading)
    (br : Beyond68Rate) (t : Art68Threshold) :
    overtimePayWithRate w .y2030 r .cuartoFigure br =
      overtimePayWithRate w .y2030 r .art66Literal br ∧
    sbcExcludedFull w .y2030 r t .lftCurrent =
      sbcExcludedFull w .y2030 r t .art66Literal := by
  constructor
  · unfold overtimePayWithRate art66Hours art68Hours beyond68Hours
    rw [tierOvertime_convergence_2030 w r]
  · unfold sbcExcludedFull withinMargins sbcMarginParams cuartoWeeklyOvertime art66LiteralWeekly
    rfl

/-! ### Constructive Witnesses for Statutory Ambiguities -/

/-- Realistic 2027 6-day diurnal schedule: 11, 11, 10, 10, 7, 7 h (total 56 h = 46 h ordinary + 10 h overtime).
Respects the 12 h daily ceiling, ≤ 4 h/day overtime, and ≤ 4 overtime days. -/
def witness2027Overtime10h : WeekSchedule :=
  { days :=
      [ { kind := .diurna, effective := 22 } -- 11 h (8 ord + 3 OT)
      , { kind := .diurna, effective := 22 } -- 11 h (8 ord + 3 OT)
      , { kind := .diurna, effective := 20 } -- 10 h (8 ord + 2 OT)
      , { kind := .diurna, effective := 20 } -- 10 h (8 ord + 2 OT)
      , { kind := .diurna, effective := 14 } --  7 h (7 ord + 0 OT)
      , { kind := .diurna, effective := 14 } --  7 h (7 ord + 0 OT)
      ] }

/-- Realistic 2028 6-day diurnal schedule: 11, 11, 11, 11, 6, 6 h (44 h ordinary + 12 h overtime). -/
def witness2028Overtime12h : WeekSchedule :=
  { days :=
      [ { kind := .diurna, effective := 22 }
      , { kind := .diurna, effective := 22 }
      , { kind := .diurna, effective := 22 }
      , { kind := .diurna, effective := 22 }
      , { kind := .diurna, effective := 12 }
      , { kind := .diurna, effective := 12 }
      ] }

/-- Realistic 2029 6-day diurnal schedule: 11, 11, 11, 11, 5, 5 h (42 h ordinary + 12 h overtime). -/
def witness2029Overtime12h : WeekSchedule :=
  { days :=
      [ { kind := .diurna, effective := 22 }
      , { kind := .diurna, effective := 22 }
      , { kind := .diurna, effective := 22 }
      , { kind := .diurna, effective := 22 }
      , { kind := .diurna, effective := 10 }
      , { kind := .diurna, effective := 10 }
      ] }

private theorem witness2027_valid : validDailyCeiling witness2027Overtime10h := by
  intro d hd
  simp only [witness2027Overtime10h, List.mem_cons, List.not_mem_nil, or_false] at hd
  rcases hd with rfl | rfl | rfl | rfl | rfl | rfl <;> decide

private theorem witness2028_valid : validDailyCeiling witness2028Overtime12h := by
  intro d hd
  simp only [witness2028Overtime12h, List.mem_cons, List.not_mem_nil, or_false] at hd
  rcases hd with rfl | rfl | rfl | rfl | rfl | rfl <;> decide

private theorem witness2029_valid : validDailyCeiling witness2029Overtime12h := by
  intro d hd
  simp only [witness2029Overtime12h, List.mem_cons, List.not_mem_nil, or_false] at hd
  rcases hd with rfl | rfl | rfl | rfl | rfl | rfl <;> decide

/-- **Theorem 6a (`art68_threshold_ambiguity_2027`)**:
In 2027, on a compliant 46 h ordinary + 10 h overtime schedule, the two literal readings
of LFT art. 68 ¶2 diverge by exactly `+1 × h` (`42` vs `40` half-hours-of-wage, i.e.,
`21 × h` under `cuartoFigure` vs `20 × h` under `art66Literal`). -/
theorem art68_threshold_ambiguity_2027 :
    ∃ w : WeekSchedule, validDailyCeiling w ∧
      overtimePay w .y2027 .dailyCapBinds .cuartoFigure ≠
        overtimePay w .y2027 .dailyCapBinds .art66Literal ∧
      overtimePay w .y2027 .dailyCapBinds .cuartoFigure =
        overtimePay w .y2027 .dailyCapBinds .art66Literal + 2 := by
  refine ⟨witness2027Overtime10h, witness2027_valid, ?_, ?_⟩ <;> decide

/-- **Theorem 6b (`art68_threshold_ambiguity_2028`)**:
In 2028 (Cuarto = 10 h vs art. 66 = 12 h), the two readings diverge by `+2 × h` (`52` vs `48`). -/
theorem art68_threshold_ambiguity_2028 :
    ∃ w : WeekSchedule, validDailyCeiling w ∧
      overtimePay w .y2028 .dailyCapBinds .cuartoFigure ≠
        overtimePay w .y2028 .dailyCapBinds .art66Literal ∧
      overtimePay w .y2028 .dailyCapBinds .cuartoFigure =
        overtimePay w .y2028 .dailyCapBinds .art66Literal + 4 := by
  refine ⟨witness2028Overtime12h, witness2028_valid, ?_, ?_⟩ <;> decide

/-- **Theorem 6c (`art68_threshold_ambiguity_2029`)**:
In 2029 (Cuarto = 11 h vs art. 66 = 12 h), the two readings diverge by `+1 × h` (`50` vs `48`). -/
theorem art68_threshold_ambiguity_2029 :
    ∃ w : WeekSchedule, validDailyCeiling w ∧
      overtimePay w .y2029 .dailyCapBinds .cuartoFigure ≠
        overtimePay w .y2029 .dailyCapBinds .art66Literal ∧
      overtimePay w .y2029 .dailyCapBinds .cuartoFigure =
        overtimePay w .y2029 .dailyCapBinds .art66Literal + 2 := by
  refine ⟨witness2029Overtime12h, witness2029_valid, ?_, ?_⟩ <;> decide

/-- Compressed 2027 5-day diurnal schedule totaling 46 h: four 10 h days + one 6 h day. -/
def witnessCompressed46h : WeekSchedule :=
  { days :=
      [ { kind := .diurna, effective := 20 } -- 10 h
      , { kind := .diurna, effective := 20 } -- 10 h
      , { kind := .diurna, effective := 20 } -- 10 h
      , { kind := .diurna, effective := 20 } -- 10 h
      , { kind := .diurna, effective := 12 } --  6 h
      ] }

private theorem witnessCompressed46h_valid : validDailyCeiling witnessCompressed46h := by
  intro d hd
  simp only [witnessCompressed46h, List.mem_cons, List.not_mem_nil, or_false] at hd
  rcases hd with rfl | rfl | rfl | rfl | rfl <;> decide

/-- **Theorem 7 (`art58_distribution_ambiguity_2027`)**:
A compressed 46 h week (four 10 h days + one 6 h day) respects the 12 h daily ceiling
and generates `8 h` (`16` half-hours) overtime under `dailyCapBinds` versus `0 h`
overtime under `agreementRedistributes`. -/
theorem art58_distribution_ambiguity_2027 :
    ∃ w : WeekSchedule, validDailyCeiling w ∧
      totalOvertime w .y2027 .dailyCapBinds ≠
        totalOvertime w .y2027 .agreementRedistributes ∧
      totalOvertime w .y2027 .dailyCapBinds = 16 ∧
      totalOvertime w .y2027 .agreementRedistributes = 0 := by
  refine ⟨witnessCompressed46h, witnessCompressed46h_valid, ?_, ?_, ?_⟩ <;> decide

/-- **Theorem 8 (`sbc_margins_three_way_divergence_2027`)**:
On the realistic 2027 10 h-overtime schedule, the three candidate readings of LSS art. 27 IX
produce three pairwise-distinct IMSS SBC exclusions:
- `legacy3x3` → `16 × h` (`32`),
- `lftCurrent` → `18 × h` (`36`),
- `art66Literal` → `21 × h` (`42`). -/
theorem sbc_margins_three_way_divergence_2027 :
    ∃ w : WeekSchedule, validDailyCeiling w ∧
      sbcExcluded w .y2027 .lftCurrent ≠ sbcExcluded w .y2027 .art66Literal ∧
      sbcExcluded w .y2027 .lftCurrent ≠ sbcExcluded w .y2027 .legacy3x3 ∧
      sbcExcluded w .y2027 .art66Literal ≠ sbcExcluded w .y2027 .legacy3x3 := by
  refine ⟨witness2027Overtime10h, witness2027_valid, ?_, ?_, ?_⟩ <;> decide

/-- **Theorem 9a (`hourly_divisor_spread_2027`)**:
Under exact cross-multiplied integer ratios in 2027 (weekly cap 46 h), the three
candidate hourly-rate divisors left open by transitorio Séptimo are strictly ordered:
`1/8 < 6/46 < 7/46` (equivalently `2/16 < 12/92 < 14/92`). -/
theorem hourly_divisor_spread_2027 :
    Ratio.lt hourlyRateDailyOver8 (hourlyRate6DaysOverCap .y2027) ∧
    Ratio.lt (hourlyRate6DaysOverCap .y2027) (hourlyRate7DaysOverCap .y2027) := by
  decide

/-- **Theorem 9b (`hourly_divisor_spread_all_years`)**:
Exact ordering across all transition years 2026–2030:
- In 2026 (48 h): `daily ÷ 8 = 6 days ÷ 48 < 7 days ÷ 48` (`1/8 = 6/48 < 7/48`).
- In 2027–2030 (46, 44, 42, 40 h): `daily ÷ 8 < 6 days ÷ cap < 7 days ÷ cap`
  (`1/8 < 6/C < 7/C`), and the same holds for monthly wages (`÷ 30`). -/
theorem hourly_divisor_spread_all_years :
    (Ratio.equiv hourlyRateDailyOver8 (hourlyRate6DaysOverCap .y2026) ∧
     Ratio.lt (hourlyRate6DaysOverCap .y2026) (hourlyRate7DaysOverCap .y2026)) ∧
    (∀ y : TransitionYear, y ≠ .y2026 →
      Ratio.lt hourlyRateDailyOver8 (hourlyRate6DaysOverCap y) ∧
      Ratio.lt (hourlyRate6DaysOverCap y) (hourlyRate7DaysOverCap y) ∧
      Ratio.lt monthlyRateDailyOver8 (monthlyRate6DaysOverCap y) ∧
      Ratio.lt (monthlyRate6DaysOverCap y) (monthlyRate7DaysOverCap y)) := by
  constructor
  · decide
  · intro y hy
    cases y
    · exact absurd rfl hy
    · decide
    · decide
    · decide
    · decide

/-! ## 8. Supplementary Verified Audits (Families 2 & 4) -/

/-- A standard 6 × 8 diurnal week (48 h) has 0 overtime in 2026 and 2 h (`4` half-hours)
of weekly excess in 2027, paid double (`8` half-hours-of-wage = `4 × h`). -/
def week6x8Diurna : WeekSchedule :=
  { days := List.replicate 6 { kind := .diurna, effective := 16 } }

theorem f2_6x8_diurna_2026_vs_2027 :
    totalOvertime week6x8Diurna .y2026 .dailyCapBinds = 0 ∧
    totalOvertime week6x8Diurna .y2027 .dailyCapBinds = 4 ∧
    overtimePay week6x8Diurna .y2027 .dailyCapBinds .cuartoFigure = 8 := by
  decide

/-- Electronic time record (LFT 132 XXXIV, 994 IV Bis, transitorio Quinto):
at the `2026-12-08` cutoff without published STPS dispositions, the obligation text is in
force (`2026-05-01`) but scope and penalty remain undetermined; from `2027-01-01`
onward, scope is determined iff the STPS dispositions are published. -/
theorem registro_quinto_boundary :
    (∀ emp agr,
      (evalRegistro cutoffDate false emp agr).obligationInForce = true ∧
      (evalRegistro cutoffDate false emp agr).dispositionsInForce = false ∧
      (evalRegistro cutoffDate false emp agr).scopeDetermined = false ∧
      (evalRegistro cutoffDate false emp agr).penaltyApplicable = none) ∧
    (∀ (d : DateInt) (rules : Bool) (emp : Option Bool) (agr : Bool),
      d ≥ quintoInForceDate →
      (evalRegistro d rules emp agr).scopeDetermined = rules) := by
  constructor
  · intro emp agr
    cases emp with
    | none => cases agr <;> decide
    | some b => cases b <;> cases agr <;> decide
  · intro d rules emp agr hd
    have h1 : d ≥ decreeInForceDate := Nat.le_trans (by decide : decreeInForceDate ≤ quintoInForceDate) hd
    cases rules <;> cases emp <;> simp [evalRegistro, h1, hd]

end MxLaw.Jornada2027
