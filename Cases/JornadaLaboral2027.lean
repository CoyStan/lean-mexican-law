import MxLaw.Basic
import MxLaw.Gen.L_cpeum
import MxLaw.Gen.L_reforma_laboral
import MxLaw.Gen.L_lss
import MxLaw.Gen.L_lisr

/-!
# Cases.JornadaLaboral2027

**QUARANTINED TOPICAL CASE STUDY (STRICTLY SEPARATE FROM `MxLaw/` AND `summary.json`).**

Exact integer-minute (`Minutos := Nat`, `60 = 1 hour`) formalization of the Mexican workweek
transition (`48 -> 46 -> 44 -> 42 -> 40` weekly ordinary hours, `2026` to `2030`) and overtime
rate/margin rules grounded in:

- **Constitucion Politica de los Estados Unidos Mexicanos (`cpeum`, edition `2026-10-07`):**
  Art. `123` Apartado A frs. `IV` and `XI` (reformed DOF `2026-03-03`, codigo `5781417`,
  Transitorios Segundo, Tercero y Cuarto).
- **Ley Federal del Trabajo (`reforma-laboral`, edition `2026-05-14`):**
  Arts. `58, 59, 60, 61, 63, 64, 66, 67, 68, 69, 71, 89, 132, 784, 994` (reformed DOF `2026-05-01`,
  codigo `5786537`, Transitorios Primero a Septimo).
- **Ley del Seguro Social (`lss`, edition `2026-01-15`):**
  Art. `27` fr. `IX` and final paragraph (SBC overtime exclusion within LFT margins).
- **Ley del Impuesto sobre la Renta (`lisr`, edition `2026-11-13`):**
  Art. `93` fr. `I` (overtime ISR exemption within LFT limits).

All primary source URLs, DOF codes, and SHA-256 digests are recorded in
`reviews/jornada_laboral_2027/sources_manifest.json`.

## Epistemic Boundary

This module verifies exact integer-minute arithmetic and structural consequences of the statutory
rules and explicitly separates settled statutory rules from open statutory readings (`Art68Threshold`,
`Art58Agreement`, `SbcIsrMargin`). Where two readings diverge, Lean proves the divergence rather
than hiding it. This is a formal normative reading tool, not legal advice or a compliance ruling.

Zero `sorry`, zero `native_decide`, standard Lean axioms only (`propext`, `Classical.choice`,
`Quot.sound`).
-/

namespace Cases.JornadaLaboral2027

set_option maxRecDepth 100000

open MxLaw

/-- Exact time duration in integer minutes (`60 = 1 hour`, `30 = 0.5 hour`, `15 = 0.25 hour`). -/
abbrev Minutos := Nat

-- ===========================================================================
-- 1. STATUTORY PARAMETERS (DOF 2026-03-03 & DOF 2026-05-01)
-- ===========================================================================

/-- Transition years covered by Transitorio Tercero (CPEUM) and Transitorios Segundo/Cuarto (LFT). -/
inductive AnioTransicion where
  | y2026
  | y2027
  | y2028
  | y2029
  | y2030
  deriving Repr, DecidableEq

/-- LFT Art. 60 shift classification. -/
inductive TipoJornada where
  | diurna
  | mixta
  | nocturna
  deriving Repr, DecidableEq

/-- Open reading 1 (`art68_threshold`): in a transition year (`2026..2029`), does LFT Art. 68 par. 2
    ("que supere lo establecido en el articulo 66") start the 200%-extra (triple) band after the
    Transitorio Cuarto weekly figure (`9/9/10/11 h`) or after the literal `12 h` of Art. 66? -/
inductive Art68Threshold where
  | cuartoTransitorio
  | art66Literal
  deriving Repr, DecidableEq

/-- Open reading 2 (`art58_distribution`): with a written agreement under LFT Art. 58 par. 2, may
    daily hours exceed the LFT Art. 61 daily duration without generating daily overtime so long as
    the weekly ordinary cap (Segundo) and the 12-hour daily ceiling (Art. 68 par. 3) are respected? -/
inductive Art58Agreement where
  | sinConvenio
  | repartoSemanal
  | topeDiarioEstricto
  deriving Repr, DecidableEq

/-- Open reading 3 (`sbc_margins` / `isr_margins`): which labor-law margin governs LSS Art. 27 fr. IX
    and LISR Art. 93 fr. I after DOF 2026-05-01? -/
inductive SbcIsrMargin where
  | textoVigente
  | art66Literal
  | legado1970_3x3
  deriving Repr, DecidableEq

/-- Weekly ordinary hours cap (Transitorio Tercero CPEUM & Transitorio Segundo LFT). -/
def jornadaOrdinariaSemanalHoras : AnioTransicion → Nat
  | .y2026 => 48
  | .y2027 => 46
  | .y2028 => 44
  | .y2029 => 42
  | .y2030 => 40

/-- Weekly ordinary cap in exact integer minutes. -/
def jornadaOrdinariaSemanalMin (a : AnioTransicion) : Minutos :=
  jornadaOrdinariaSemanalHoras a * 60

/-- Weekly overtime hours under Transitorio Cuarto of DOF 2026-05-01. -/
def extraCuartoSemanalHoras : AnioTransicion → Nat
  | .y2026 => 9
  | .y2027 => 9
  | .y2028 => 10
  | .y2029 => 11
  | .y2030 => 12

/-- Weekly overtime cap under Transitorio Cuarto in exact integer minutes. -/
def extraCuartoSemanalMin (a : AnioTransicion) : Minutos :=
  extraCuartoSemanalHoras a * 60

/-- LFT Art. 61 daily shift duration in exact minutes (`diurna 8h`, `mixta 7.5h`, `nocturna 7h`). -/
def topeDiarioJornadaMin : TipoJornada → Minutos
  | .diurna   => 480
  | .mixta    => 450
  | .nocturna => 420

/-- LFT Art. 66 literal weekly cap (`12 h = 720 min`). -/
def art66LiteralSemanalMin : Minutos := 720

/-- LFT Art. 66 daily overtime cap (`4 h = 240 min`). -/
def art66DiarioMin : Minutos := 240

/-- LFT Art. 66 maximum overtime days per week (`4 days`). -/
def art66MaxDias : Nat := 4

/-- LFT Art. 68 par. 2 triple-rate weekly band (`4 h = 240 min`). -/
def art68BandaSemanalMin : Minutos := 240

/-- LFT Art. 68 par. 3 absolute daily ceiling, ordinary plus overtime (`12 h = 720 min`). -/
def art68TopeDiarioTotalMin : Minutos := 720

/-- LFT Art. 60 diurnal window: `06:00` (`360`) to `20:00` (`1200`), mixta nocturnal threshold `< 3.5 h` (`210`). -/
def art60InicioDiurnaMin : Minutos := 360
def art60FinDiurnaMin : Minutos := 1200
def art60UmbralNocturnaMin : Minutos := 210

-- ===========================================================================
-- 2. CORPUS ANCHORING AGAINST PINNED MxLaw.Gen DECLARATIONS
-- ===========================================================================

/-- True iff `law.articles` contains a non-repealed article with normalized key `k`. -/
def hasActiveArticle (l : Law) (k : String) : Bool :=
  l.articles.any (fun u => u.key == k && !u.repealed)

/-- Active CPEUM article anchored by this formalization. -/
def cpeumKeyArticles : List String := ["123"]

/-- All 15 active LFT articles anchored by this formalization. -/
def lftKeyArticles : List String :=
  ["58", "59", "60", "61", "63", "64", "66", "67", "68", "69", "71", "89", "132", "784", "994"]

/-- Active LSS article anchored by this formalization. -/
def lssKeyArticles : List String := ["27"]

/-- Active LISR article anchored by this formalization. -/
def lisrKeyArticles : List String := ["93"]

/-- Theorem 1: Kernel-verified corpus anchoring for CPEUM (`2026-10-07`), LFT (`2026-05-14`),
    LSS (`2026-01-15`), and LISR (`2026-11-13`), active presence and `Nodup` of all 18 cited
    articles, and exact DOF 2026-03-03 / 2026-05-01 schedule parameters. -/
theorem corpus_jornada_2027_verificado :
    MxLaw.Gen.L_cpeum.law.id = "cpeum" ∧
    MxLaw.Gen.L_cpeum.law.edition = "2026-10-07" ∧
    MxLaw.Gen.L_cpeum.law.articles.length = 136 ∧
    MxLaw.Gen.L_cpeum.law.transitorios.length = 19 ∧
    cpeumKeyArticles.all (hasActiveArticle MxLaw.Gen.L_cpeum.law) = true ∧
    cpeumKeyArticles.Nodup ∧
    MxLaw.Gen.L_reforma_laboral.law.id = "reforma-laboral" ∧
    MxLaw.Gen.L_reforma_laboral.law.edition = "2026-05-14" ∧
    MxLaw.Gen.L_reforma_laboral.law.articles.length = 1266 ∧
    MxLaw.Gen.L_reforma_laboral.law.transitorios.length = 13 ∧
    lftKeyArticles.all (hasActiveArticle MxLaw.Gen.L_reforma_laboral.law) = true ∧
    lftKeyArticles.Nodup ∧
    MxLaw.Gen.L_lss.law.id = "lss" ∧
    MxLaw.Gen.L_lss.law.edition = "2026-01-15" ∧
    MxLaw.Gen.L_lss.law.articles.length = 385 ∧
    MxLaw.Gen.L_lss.law.transitorios.length = 27 ∧
    lssKeyArticles.all (hasActiveArticle MxLaw.Gen.L_lss.law) = true ∧
    lssKeyArticles.Nodup ∧
    MxLaw.Gen.L_lisr.law.id = "lisr" ∧
    MxLaw.Gen.L_lisr.law.edition = "2026-11-13" ∧
    MxLaw.Gen.L_lisr.law.articles.length = 242 ∧
    MxLaw.Gen.L_lisr.law.transitorios.length = 2 ∧
    lisrKeyArticles.all (hasActiveArticle MxLaw.Gen.L_lisr.law) = true ∧
    lisrKeyArticles.Nodup ∧
    jornadaOrdinariaSemanalHoras .y2026 = 48 ∧
    jornadaOrdinariaSemanalHoras .y2027 = 46 ∧
    jornadaOrdinariaSemanalHoras .y2028 = 44 ∧
    jornadaOrdinariaSemanalHoras .y2029 = 42 ∧
    jornadaOrdinariaSemanalHoras .y2030 = 40 ∧
    extraCuartoSemanalHoras .y2026 = 9 ∧
    extraCuartoSemanalHoras .y2027 = 9 ∧
    extraCuartoSemanalHoras .y2028 = 10 ∧
    extraCuartoSemanalHoras .y2029 = 11 ∧
    extraCuartoSemanalHoras .y2030 = 12 := by
  decide +kernel

-- ===========================================================================
-- 3. LFT ART. 60 SHIFT CLASSIFICATION (EXACT INTEGER MINUTES)
-- ===========================================================================

/-- Half-open clock segment `[inicioMin, finMin)` in minutes from midnight (`0..1440`).
    When `finMin < inicioMin`, the segment crosses midnight (`[inicioMin, 1440) ∪ [0, finMin)`). -/
structure SegmentoHorario where
  inicioMin : Minutos
  finMin    : Minutos
  deriving Repr, DecidableEq

/-- Overlap length in minutes between `[a, b)` and the diurnal window `[360, 1200)`. -/
def solapeDiurnoIntervalo (a b : Minutos) : Minutos :=
  let lo := max a art60InicioDiurnaMin
  let hi := min b art60FinDiurnaMin
  if lo < hi then hi - lo else 0

/-- Returns `(diurnalMin, nocturnalMin)` for one clock segment. -/
def desgloseSegmento (s : SegmentoHorario) : Minutos × Minutos :=
  if s.inicioMin < s.finMin then
    let total := s.finMin - s.inicioMin
    let diur := solapeDiurnoIntervalo s.inicioMin s.finMin
    (diur, total - diur)
  else if s.finMin < s.inicioMin then
    let total := (1440 - s.inicioMin) + s.finMin
    let diur := solapeDiurnoIntervalo s.inicioMin 1440 + solapeDiurnoIntervalo 0 s.finMin
    (diur, total - diur)
  else
    (0, 0)

/-- Classification outcome for a single worked day under LFT Art. 60. -/
structure ClasificacionArt60 where
  tipo        : TipoJornada
  diurnaMin   : Minutos
  nocturnaMin : Minutos
  totalMin    : Minutos
  deriving Repr, DecidableEq

/-- Exact LFT Art. 60 classifier over a list of effective working segments. -/
def clasificarJornadaArt60 (segs : List SegmentoHorario) : ClasificacionArt60 :=
  let (diur, noct) :=
    segs.foldl
      (fun acc s =>
        let (d, n) := desgloseSegmento s
        (acc.1 + d, acc.2 + n))
      (0, 0)
  let tipo :=
    if noct = 0 then TipoJornada.diurna
    else if diur = 0 then TipoJornada.nocturna
    else if noct < art60UmbralNocturnaMin then TipoJornada.mixta
    else TipoJornada.nocturna
  { tipo := tipo, diurnaMin := diur, nocturnaMin := noct, totalMin := diur + noct }

-- ===========================================================================
-- 4. MULTI-READING WEEKLY OVERTIME, PAY, SBC & ISR EVALUATOR
-- ===========================================================================

/-- One worked day given by its shift kind (Art. 60) and effective worked minutes (including
    non-leavable breaks per LFT Art. 64). -/
structure DiaLaborado where
  tipo        : TipoJornada
  efectivoMin : Minutos
  deriving Repr, DecidableEq

/-- Per-day overtime decomposition after daily excess (Art. 61) and weekly excess (Segundo). -/
structure DiaDesglose where
  tipo            : TipoJornada
  efectivoMin     : Minutos
  topeDiarioMin   : Minutos
  ordinarioMin    : Minutos
  excesoDiarioMin : Minutos
  excesoSemanalMin : Minutos
  extraTotalMin   : Minutos
  deriving Repr, DecidableEq

/-- Complete statutory reading configuration. -/
structure LecturaNormativa where
  umbralArt68 : Art68Threshold
  convenio58  : Art58Agreement
  margenSbc   : SbcIsrMargin
  margenIsr   : SbcIsrMargin
  deriving Repr, DecidableEq

/-- Step 1: Daily excess under Art. 61 (unless `repartoSemanal` applies). -/
def calcularExcesoDiario (conv : Art58Agreement) (d : DiaLaborado) : DiaDesglose :=
  let tope := topeDiarioJornadaMin d.tipo
  let excDiario :=
    match conv with
    | .repartoSemanal => 0
    | .sinConvenio | .topeDiarioEstricto =>
      if tope < d.efectivoMin then d.efectivoMin - tope else 0
  let ord := d.efectivoMin - excDiario
  { tipo := d.tipo
  , efectivoMin := d.efectivoMin
  , topeDiarioMin := tope
  , ordinarioMin := ord
  , excesoDiarioMin := excDiario
  , excesoSemanalMin := 0
  , extraTotalMin := excDiario }

/-- Step 2: Attribute weekly ordinary surplus above Segundo's cap to the last worked days
    (no hour counted twice; M01 / 2a./J. 76/2018). -/
def asignarExcesoSemanalRev (surplus : Minutos) : List DiaDesglose → List DiaDesglose
  | [] => []
  | r :: rs =>
    let moved := min surplus r.ordinarioMin
    let r' :=
      { r with
        ordinarioMin := r.ordinarioMin - moved
        excesoSemanalMin := moved
        extraTotalMin := r.excesoDiarioMin + moved }
    r' :: asignarExcesoSemanalRev (surplus - moved) rs

/-- Computes per-day ordinary vs. overtime minutes for a worked week. -/
def descomponerSemana (anio : AnioTransicion) (conv : Art58Agreement)
    (dias : List DiaLaborado) : List DiaDesglose :=
  let base := dias.map (calcularExcesoDiario conv)
  let totalOrd := base.foldl (fun acc r => acc + r.ordinarioMin) 0
  let capSemanal := jornadaOrdinariaSemanalMin anio
  let surplus := if capSemanal < totalOrd then totalOrd - capSemanal else 0
  (asignarExcesoSemanalRev surplus base.reverse).reverse

/-- Per-day band assignment (Art. 66 double, Art. 68 triple, beyond Art. 68). -/
structure DiaBanda where
  dia           : DiaDesglose
  art66Min      : Minutos
  art68Min      : Minutos
  masAlla68Min  : Minutos
  deriving Repr, DecidableEq

/-- Step 3: Fill Art. 66 double band (`<= 4h/day`, `<= 4 days`, `<= band66`), then Art. 68
    triple band (`<= 4h/week`), then beyond Art. 68. -/
def asignarBandasAux (band66 : Minutos) (used66 used68 : Minutos) (diasCon66 : Nat) :
    List DiaDesglose → List DiaBanda
  | [] => []
  | r :: rs =>
    if r.extraTotalMin = 0 then
      { dia := r, art66Min := 0, art68Min := 0, masAlla68Min := 0 } ::
        asignarBandasAux band66 used66 used68 diasCon66 rs
    else
      let take66 :=
        if diasCon66 < art66MaxDias && used66 < band66 then
          min r.extraTotalMin (min art66DiarioMin (band66 - used66))
        else 0
      let used66' := used66 + take66
      let diasCon66' := if take66 > 0 then diasCon66 + 1 else diasCon66
      let rem1 := r.extraTotalMin - take66
      let take68 := min rem1 (art68BandaSemanalMin - used68)
      let used68' := used68 + take68
      let rem2 := rem1 - take68
      { dia := r, art66Min := take66, art68Min := take68, masAlla68Min := rem2 } ::
        asignarBandasAux band66 used66' used68' diasCon66' rs

/-- Hours inside the LSS Art. 27 IX / LISR Art. 93 I labor margin under a chosen reading. -/
def dentroDeMargenAux (dailyCap weeklyCap : Minutos) (maxDias : Nat)
    (inside : Minutos) (countedDays : Nat) : List DiaDesglose → Minutos
  | [] => inside
  | r :: rs =>
    if r.extraTotalMin = 0 || countedDays ≥ maxDias then
      dentroDeMargenAux dailyCap weeklyCap maxDias inside countedDays rs
    else
      let take := min r.extraTotalMin (min dailyCap (weeklyCap - inside))
      if take > 0 then
        dentroDeMargenAux dailyCap weeklyCap maxDias (inside + take) (countedDays + 1) rs
      else
        dentroDeMargenAux dailyCap weeklyCap maxDias inside countedDays rs

def dentroDeMargen (anio : AnioTransicion) (m : SbcIsrMargin) (dias : List DiaDesglose) : Minutos :=
  match m with
  | .textoVigente  => dentroDeMargenAux art66DiarioMin (extraCuartoSemanalMin anio) art66MaxDias 0 0 dias
  | .art66Literal  => dentroDeMargenAux art66DiarioMin art66LiteralSemanalMin art66MaxDias 0 0 dias
  | .legado1970_3x3 => dentroDeMargenAux 180 540 3 0 0 dias

/-- Complete auditable weekly result in exact integer minutes (hours * 60).
    Pay is expressed in equivalent ordinary-rate minutes (`2 * art66 + 3 * art68 + 3 * beyond`). -/
structure ResultadoSemana where
  ordinarioMin             : Minutos
  extraTotalMin            : Minutos
  art66Min                 : Minutos
  art68Min                 : Minutos
  masAlla68Min             : Minutos
  pagoExtraMin             : Minutos
  sbcExcluidoMin           : Minutos
  sbcIntegradoMin          : Minutos
  isrSmgExentoMin          : Minutos
  isrOtrosExentoAntesTope  : Minutos
  diasConExtra             : Nat
  violaTopeDiario12h       : Bool
  violaLimiteDiario4h      : Bool
  violaLimite4Dias         : Bool
  violaBandaArt68          : Bool
  deriving Repr, DecidableEq

/-- Evaluates one worked week under an explicit statutory reading (`LecturaNormativa`). -/
def evaluarSemana (anio : AnioTransicion) (lectura : LecturaNormativa)
    (dias : List DiaLaborado) : ResultadoSemana :=
  let desglose := descomponerSemana anio lectura.convenio58 dias
  let band66 :=
    match lectura.umbralArt68 with
    | .cuartoTransitorio => extraCuartoSemanalMin anio
    | .art66Literal      => art66LiteralSemanalMin
  let bandas := asignarBandasAux band66 0 0 0 desglose
  let ordMin := desglose.foldl (fun acc r => acc + r.ordinarioMin) 0
  let art66 := bandas.foldl (fun acc b => acc + b.art66Min) 0
  let art68 := bandas.foldl (fun acc b => acc + b.art68Min) 0
  let beyond := bandas.foldl (fun acc b => acc + b.masAlla68Min) 0
  let extraTot := art66 + art68 + beyond
  let pagoExtra := 2 * art66 + 3 * art68 + 3 * beyond
  let insideSbc := dentroDeMargen anio lectura.margenSbc desglose
  let sbcExcl := 2 * min insideSbc art66 + 3 * (insideSbc - min insideSbc art66)
  let sbcInteg := pagoExtra - sbcExcl
  let insideIsr := dentroDeMargen anio lectura.margenIsr desglose
  let isrExcl := 2 * min insideIsr art66 + 3 * (insideIsr - min insideIsr art66)
  let isrOtros := isrExcl / 2
  let diasExtra := desglose.foldl (fun acc r => if r.extraTotalMin > 0 then acc + 1 else acc) 0
  let viola12h := desglose.any (fun r => r.efectivoMin > art68TopeDiarioTotalMin)
  let viola4h := bandas.any (fun b => b.dia.extraTotalMin > art66DiarioMin && b.art66Min > 0)
  let viola4d := diasExtra > art66MaxDias
  let violaBanda := beyond > 0
  { ordinarioMin := ordMin
  , extraTotalMin := extraTot
  , art66Min := art66
  , art68Min := art68
  , masAlla68Min := beyond
  , pagoExtraMin := pagoExtra
  , sbcExcluidoMin := sbcExcl
  , sbcIntegradoMin := sbcInteg
  , isrSmgExentoMin := isrExcl
  , isrOtrosExentoAntesTope := isrOtros
  , diasConExtra := diasExtra
  , violaTopeDiario12h := viola12h
  , violaLimiteDiario4h := viola4h
  , violaLimite4Dias := viola4d
  , violaBandaArt68 := violaBanda }

/-- Default statutory reading (Transitorio Cuarto threshold, no Art. 58 agreement, current text). -/
def lecturaBaseCuarto : LecturaNormativa :=
  { umbralArt68 := .cuartoTransitorio
  , convenio58  := .sinConvenio
  , margenSbc   := .textoVigente
  , margenIsr   := .textoVigente }

/-- Alternative reading with literal 12 h Art. 66 threshold for Art. 68 rate banding. -/
def lecturaArt66Literal : LecturaNormativa :=
  { umbralArt68 := .art66Literal
  , convenio58  := .sinConvenio
  , margenSbc   := .art66Literal
  , margenIsr   := .art66Literal }

-- ===========================================================================
-- 5. KERNEL-CHECKED THEOREMS (SCHEDULE, ART. 60, AND WORKED AUDIT CASES)
-- ===========================================================================

/-- Theorem 2: The statutory ordinary workweek decreases monotonically by 2 hours per year from
    48 h (2026) to 40 h (2030), while Transitorio Cuarto's weekly overtime figure rises
    monotonically from 9 h to 12 h (CPEUM Transitorio Tercero; LFT Transitorios Segundo y Cuarto). -/
theorem jornada_ordinaria_decreciente_2026_2030 :
    jornadaOrdinariaSemanalHoras .y2026 ≥ jornadaOrdinariaSemanalHoras .y2027 ∧
    jornadaOrdinariaSemanalHoras .y2027 ≥ jornadaOrdinariaSemanalHoras .y2028 ∧
    jornadaOrdinariaSemanalHoras .y2028 ≥ jornadaOrdinariaSemanalHoras .y2029 ∧
    jornadaOrdinariaSemanalHoras .y2029 ≥ jornadaOrdinariaSemanalHoras .y2030 ∧
    jornadaOrdinariaSemanalHoras .y2026 = 48 ∧
    jornadaOrdinariaSemanalHoras .y2030 = 40 ∧
    extraCuartoSemanalHoras .y2026 ≤ extraCuartoSemanalHoras .y2027 ∧
    extraCuartoSemanalHoras .y2027 ≤ extraCuartoSemanalHoras .y2028 ∧
    extraCuartoSemanalHoras .y2028 ≤ extraCuartoSemanalHoras .y2029 ∧
    extraCuartoSemanalHoras .y2029 ≤ extraCuartoSemanalHoras .y2030 ∧
    ∀ a : AnioTransicion, 40 ≤ jornadaOrdinariaSemanalHoras a ∧ jornadaOrdinariaSemanalHoras a ≤ 48 := by
  refine ⟨by decide, by decide, by decide, by decide, rfl, rfl,
    by decide, by decide, by decide, by decide, ?_⟩
  intro a
  cases a <;> decide

/-- Theorem 3: Exact LFT Art. 60 shift classification boundary checks (`14:00-22:00` mixta 2 h,
    `15:45-23:15` mixta 3.25 h, `15:30-23:30` nocturna 3.5 h threshold, `06:00-14:00` diurna 0 h,
    `05:30-13:30` mixta 0.5 h, and `22:00-06:00` overnight nocturna 8 h). -/
theorem clasificacion_jornada_art60_casos :
    clasificarJornadaArt60 [⟨840, 1320⟩] = ⟨.mixta, 360, 120, 480⟩ ∧
    clasificarJornadaArt60 [⟨945, 1395⟩] = ⟨.mixta, 255, 195, 450⟩ ∧
    clasificarJornadaArt60 [⟨930, 1410⟩] = ⟨.nocturna, 270, 210, 480⟩ ∧
    clasificarJornadaArt60 [⟨360, 840⟩]  = ⟨.diurna, 480, 0, 480⟩ ∧
    clasificarJornadaArt60 [⟨330, 810⟩]  = ⟨.mixta, 450, 30, 480⟩ ∧
    clasificarJornadaArt60 [⟨1320, 360⟩] = ⟨.nocturna, 0, 480, 480⟩ := by
  decide

/-- Classic 6x8 diurnal week (`48 h`). -/
def semana6x8Diurna : List DiaLaborado :=
  List.replicate 6 ⟨.diurna, 480⟩

/-- Theorem 4 (`f2_6x8_diurna_2026`): A 6x8 diurnal week (48 h) generates 0 overtime and 0
    violations in 2026 under the 48-hour cap. -/
theorem caso_6x8_diurna_2026_cero_extra :
    let r := evaluarSemana .y2026 lecturaBaseCuarto semana6x8Diurna
    r.ordinarioMin = 2880 ∧
    r.extraTotalMin = 0 ∧
    r.art66Min = 0 ∧
    r.art68Min = 0 ∧
    r.pagoExtraMin = 0 ∧
    r.violaTopeDiario12h = false ∧
    r.violaLimiteDiario4h = false ∧
    r.violaLimite4Dias = false ∧
    r.violaBandaArt68 = false := by
  decide

/-- Theorem 5 (`f2_6x8_diurna_2027`): The exact same 6x8 diurnal week generates 2 hours (`120 min`)
    of double overtime (`+4 h = 240 min` pay) in 2027 under the 46-hour cap, with zero violations. -/
theorem caso_6x8_diurna_2027_dos_horas_dobles :
    let r := evaluarSemana .y2027 lecturaBaseCuarto semana6x8Diurna
    r.ordinarioMin = 2760 ∧
    r.extraTotalMin = 120 ∧
    r.art66Min = 120 ∧
    r.art68Min = 0 ∧
    r.masAlla68Min = 0 ∧
    r.pagoExtraMin = 240 ∧
    r.sbcExcluidoMin = 240 ∧
    r.isrSmgExentoMin = 240 ∧
    r.violaTopeDiario12h = false ∧
    r.violaLimiteDiario4h = false ∧
    r.violaLimite4Dias = false := by
  decide

/-- Theorem 6 (`6x8` in 2030 under M01 weekly accrual): In 2030 (40-hour ordinary cap), the same
    6x8 diurnal week produces 8 hours (`480 min`) of weekly overtime accruing on day 6; because
    8 hours on a single day exceeds LFT Art. 66's 4-hour daily limit, day 6 splits into 4 h double
    (`240 min`) and 4 h triple (`240 min`) for `20 h` (`1200 min`) of overtime pay, and flags
    `violaLimiteDiario4h = true`. -/
theorem caso_6x8_diurna_2030_exceso_semanal :
    let r := evaluarSemana .y2030 lecturaBaseCuarto semana6x8Diurna
    r.ordinarioMin = 2400 ∧
    r.extraTotalMin = 480 ∧
    r.art66Min = 240 ∧
    r.art68Min = 240 ∧
    r.masAlla68Min = 0 ∧
    r.pagoExtraMin = 1200 ∧
    r.violaTopeDiario12h = false ∧
    r.violaLimiteDiario4h = true ∧
    r.violaLimite4Dias = false ∧
    r.violaBandaArt68 = false := by
  decide

/-- 48-hour week distributed over 5 diurnal days (`4x10 h + 1x8 h`): 2 h overtime on 4 days. -/
def semana48hRepartida : List DiaLaborado :=
  [ ⟨.diurna, 600⟩, ⟨.diurna, 600⟩, ⟨.diurna, 600⟩, ⟨.diurna, 600⟩, ⟨.diurna, 480⟩ ]

/-- Theorem 7 (`48h` distributed in 2030): Under the 40-hour cap of 2030, 48 hours distributed as
    `4x10 h + 1x8 h` stays inside both the 4 h/day and 4 days/week limits of LFT Art. 66, yielding
    exactly `8 h` (`480 min`) of double overtime (`+16 h = 960 min` pay) and zero violations. -/
theorem caso_48h_repartido_2030_ocho_horas_dobles :
    let r := evaluarSemana .y2030 lecturaBaseCuarto semana48hRepartida
    r.ordinarioMin = 2400 ∧
    r.extraTotalMin = 480 ∧
    r.art66Min = 480 ∧
    r.art68Min = 0 ∧
    r.masAlla68Min = 0 ∧
    r.pagoExtraMin = 960 ∧
    r.sbcExcluidoMin = 960 ∧
    r.violaTopeDiario12h = false ∧
    r.violaLimiteDiario4h = false ∧
    r.violaLimite4Dias = false := by
  decide

/-- Worked case `f1_tenth_hour`: five 8-h diurnal days with 3 h overtime on days 1-3 and 1 h on
    day 4 (`10 h = 600 min` weekly overtime in 2027). -/
def semanaDecimaHora : List DiaLaborado :=
  [ ⟨.diurna, 660⟩, ⟨.diurna, 660⟩, ⟨.diurna, 660⟩, ⟨.diurna, 540⟩, ⟨.diurna, 480⟩ ]

/-- Theorem 8 (`f1_tenth_hour`): Proves mathematically that in 2027 the two statutory readings of
    LFT Art. 68 par. 2 diverge on the 10th weekly overtime hour:
    - `cuartoTransitorio` (`9 h` double + `1 h` triple) pays `21 h` (`1260 min`);
    - `art66Literal` (`10 h` double + `0 h` triple) pays `20 h` (`1200 min`);
    - and `1200 ≠ 1260`. -/
theorem caso_decima_hora_2027_divergencia_lecturas :
    let rCuarto := evaluarSemana .y2027 lecturaBaseCuarto semanaDecimaHora
    let rLiteral := evaluarSemana .y2027 lecturaArt66Literal semanaDecimaHora
    rCuarto.extraTotalMin = 600 ∧
    rCuarto.art66Min = 540 ∧
    rCuarto.art68Min = 60 ∧
    rCuarto.pagoExtraMin = 1260 ∧
    rLiteral.extraTotalMin = 600 ∧
    rLiteral.art66Min = 600 ∧
    rLiteral.art68Min = 0 ∧
    rLiteral.pagoExtraMin = 1200 ∧
    rCuarto.pagoExtraMin ≠ rLiteral.pagoExtraMin ∧
    rCuarto.violaTopeDiario12h = false ∧
    rLiteral.violaTopeDiario12h = false := by
  decide

/-- Worked case `f1_fifth_hour_same_day`: day 1 has 13 h effective diurnal work (8 h + 5 h extra). -/
def semanaQuintaHoraDiaria : List DiaLaborado :=
  [ ⟨.diurna, 780⟩, ⟨.diurna, 480⟩, ⟨.diurna, 480⟩, ⟨.diurna, 480⟩, ⟨.diurna, 480⟩ ]

/-- Theorem 9 (`f1_fifth_hour_same_day`): A 5th overtime hour on a diurnal day (13 h total) splits
    into `4 h` double (`240 min`) and `1 h` triple (`60 min`) for `11 h` (`660 min`) pay, and
    simultaneously breaches both LFT Art. 66 (4 h/day) and LFT Art. 68 par. 3 (12 h daily ceiling). -/
theorem caso_quinta_hora_diaria_viola_tope_12h :
    let r := evaluarSemana .y2027 lecturaBaseCuarto semanaQuintaHoraDiaria
    r.extraTotalMin = 300 ∧
    r.art66Min = 240 ∧
    r.art68Min = 60 ∧
    r.masAlla68Min = 0 ∧
    r.pagoExtraMin = 660 ∧
    r.violaTopeDiario12h = true ∧
    r.violaLimiteDiario4h = true ∧
    r.violaLimite4Dias = false := by
  decide

/-- Worked case `f1_fifth_day`: five diurnal days of 10 h each (2 h overtime on all 5 days). -/
def semanaQuintoDiaExtra : List DiaLaborado :=
  List.replicate 5 ⟨.diurna, 600⟩

/-- Theorem 10 (`f1_fifth_day`): Overtime on a 5th day sends day 5's 2 hours directly into the
    Art. 68 triple band (`8 h` double + `2 h` triple = `22 h = 1320 min` pay) and flags the
    4-day statutory limit violation (`diasConExtra = 5`, `violaLimite4Dias = true`). -/
theorem caso_quinto_dia_extra_banda_art68 :
    let r := evaluarSemana .y2027 lecturaBaseCuarto semanaQuintoDiaExtra
    r.extraTotalMin = 600 ∧
    r.art66Min = 480 ∧
    r.art68Min = 120 ∧
    r.masAlla68Min = 0 ∧
    r.pagoExtraMin = 1320 ∧
    r.sbcExcluidoMin = 960 ∧
    r.diasConExtra = 5 ∧
    r.violaLimite4Dias = true ∧
    r.violaTopeDiario12h = false ∧
    r.violaLimiteDiario4h = false := by
  decide

/-- Worked case `f2_5x_46h_agreement_2027`: five diurnal days of 9 h 12 min (`552 min`, total `46 h`)
    with a written LFT Art. 58 par. 2 agreement. -/
def semana5x46h : List DiaLaborado :=
  List.replicate 5 ⟨.diurna, 552⟩

/-- Theorem 11 (`f2_5x_46h_agreement_2027`): Proves the statutory divergence under LFT Art. 58
    par. 2 for a compressed 5-day 46-hour week in 2027:
    - `repartoSemanal` yields `0` overtime minutes (`0` pay, no violations);
    - `topeDiarioEstricto` yields `6 h` (`360 min`) overtime (`24/5 h = 288 min` double +
      `6/5 h = 72 min` triple = `66/5 h = 792 min` pay) and flags `violaLimite4Dias = true`;
    - and `0 ≠ 792`. -/
theorem caso_semana_5dias_46h_convenio_divergencia :
    let lReparto : LecturaNormativa :=
      { lecturaBaseCuarto with convenio58 := .repartoSemanal }
    let lEstricto : LecturaNormativa :=
      { lecturaBaseCuarto with convenio58 := .topeDiarioEstricto }
    let rRep := evaluarSemana .y2027 lReparto semana5x46h
    let rEst := evaluarSemana .y2027 lEstricto semana5x46h
    rRep.ordinarioMin = 2760 ∧
    rRep.extraTotalMin = 0 ∧
    rRep.pagoExtraMin = 0 ∧
    rRep.violaLimite4Dias = false ∧
    rEst.ordinarioMin = 2400 ∧
    rEst.extraTotalMin = 360 ∧
    rEst.art66Min = 288 ∧
    rEst.art68Min = 72 ∧
    rEst.pagoExtraMin = 792 ∧
    rEst.violaLimite4Dias = true ∧
    rRep.pagoExtraMin ≠ rEst.pagoExtraMin := by
  decide

/-- Worked case `f1_fourth_hour`: day 1 has 12 h diurnal (4 h overtime), days 2-5 have 8 h. -/
def semanaCuartaHora : List DiaLaborado :=
  [ ⟨.diurna, 720⟩, ⟨.diurna, 480⟩, ⟨.diurna, 480⟩, ⟨.diurna, 480⟩, ⟨.diurna, 480⟩ ]

/-- Theorem 12 (`f1_fourth_hour`): Proves that admitting the superseded 1970 `3 h x 3 days` margin
    (`legado1970_3x3`) creates a divergence in SBC exclusion (LSS Art. 27 IX) and ISR exemption
    (LISR Art. 93 I) on a compliant 4th daily overtime hour: `8 h` (`480 min`) under current text
    vs. `6 h` (`360 min`) under legacy 3x3 (`480 ≠ 360`), while total pay remains `8 h` (`480 min`). -/
theorem caso_cuarta_hora_margen_sbc_isr_divergencia :
    let lLegado : LecturaNormativa :=
      { lecturaBaseCuarto with margenSbc := .legado1970_3x3, margenIsr := .legado1970_3x3 }
    let rVig := evaluarSemana .y2027 lecturaBaseCuarto semanaCuartaHora
    let rLeg := evaluarSemana .y2027 lLegado semanaCuartaHora
    rVig.pagoExtraMin = 480 ∧
    rLeg.pagoExtraMin = 480 ∧
    rVig.sbcExcluidoMin = 480 ∧
    rVig.isrSmgExentoMin = 480 ∧
    rVig.isrOtrosExentoAntesTope = 240 ∧
    rLeg.sbcExcluidoMin = 360 ∧
    rLeg.isrSmgExentoMin = 360 ∧
    rLeg.isrOtrosExentoAntesTope = 180 ∧
    rVig.sbcExcluidoMin ≠ rLeg.sbcExcluidoMin := by
  decide

end Cases.JornadaLaboral2027
