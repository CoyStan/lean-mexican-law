import MxLaw.Basic
import MxLaw.Gen.L_reglamento_ley_seguro_agropecuario_vida_campesino
import MxLaw.Gen.L_ley_agraria
import MxLaw.Gen.L_reglamento_ley_fomento_agropecuario
import MxLaw.Gen.L_ley_de_desarrollo_rural_sustentable
import MxLaw.Gen.L_reglamento_ley_pesca
import MxLaw.Gen.L_ley_general_de_pesca_y_acuacultura_sustentables
import MxLaw.Gen.L_reglamento_ley_federal_archivos
import MxLaw.Gen.L_ley_general_de_archivos
import MxLaw.Gen.L_reglamento_ley_federal_cinematografia
import MxLaw.Gen.L_ley_federal_de_cine_y_el_audiovisual

/-!
# Federal Reglamentos: Orphaned Instruments and Overdue Secondary-Norm Mandates

Structural audit of all 161 federal Reglamentos in the pinned 824-law SCJN snapshot
(`base_commit = 46852ba75a7f9726650eefe7ed6dc04ad3d8cfa8`, snapshot date `2026-12-13`,
proleptic Gregorian ordinal `739963`). Exact source excerpts, effective triggers, and
continuation clauses are recorded verbatim in `reviews/reglamentos_brechas_audit.json`
and checked against this file by `tools/check_evidence_parity.py`.

Scope distinction:
- This module models the broader parent-abrogation catalog audit (15 orphaned federal
  Reglamentos, 1,304 articles) and 4 federal statutes whose transitory secondary-norm
  deadlines have elapsed with no matching Reglamento in the 824-law snapshot (3 express
  standalone Reglamento mandates + 1 broader regulatory-and-administrative-provisions
  mandate). It is distinct from the narrower citation-based 3-reglamento/21-article
  orphan metric in `site/site-data.json` (snapshot `0740098`, `2026-12-11`).
- Generated `MxLaw.Gen.L_*` modules compile structural metadata (`id`, `edition`,
  `articles.length`, references); the verbatim transitory quotes live in
  `reviews/reglamentos_brechas_audit.json`.
- Recording an express general continuation clause (`ultraactividad`) subject to
  compatibility is distinct from determining whether a particular Reglamento remains
  legally applicable in court.
- Catalog absence certifies absence from the 824-law SCJN snapshot and transitory
  deadline arithmetic; it is not legal advice or an assertion that no separate
  administrative instrument was published outside SCJN's catalog.
-/

namespace MxLaw.ReglamentosBrechas

/-- Snapshot date `2026-12-13` as a proleptic Gregorian ordinal (`0001-01-01 = 1`). -/
def snapshotDay : Nat := 739963

/-- Proleptic Gregorian weekday (`0 = Mon, 1 = Tue, ..., 4 = Fri, 5 = Sat, 6 = Sun`).
    Since `0001-01-01` is Monday (`ordinal = 1`), `(d - 1) % 7` gives the exact weekday. -/
def isWeekday (d : Nat) : Bool :=
  (d - 1) % 7 < 5

/-- Count of Monday-Friday weekdays strictly after `startDay` and up to `endDay`, computed
    in O(1) via `fullWeeks * 5 + remainderWeekdays`. This is a strict upper bound on elapsed
    business days (since federal holidays can only reduce the business-day count, never increase it). -/
def weekdaysBetween (startDay endDay : Nat) : Nat :=
  if endDay ≤ startDay then 0
  else
    let span := endDay - startDay
    let fullWeeks := span / 7
    let rem := span % 7
    let base := startDay + fullWeeks * 7
    let remCount := (List.range rem).foldl (fun acc i => if isWeekday (base + i + 1) then acc + 1 else acc) 0
    fullWeeks * 5 + remCount

/-- Typed trigger determining when a successor statute's abrogation takes effect. -/
inductive DisparadorAbrogacion where
  | fechaDeterminada (effectiveDay : Nat)
  | condicionalPleno
  deriving DecidableEq, Repr

/-- Typed continuation (`ultraactividad`) clause record. Distinguishes an express general
    continuation clause subject to compatibility from a finding of legal applicability. -/
inductive ClausulaContinuidad where
  | ninguna
  | expresaSujetaCompatibilidad (unitId : String)
  deriving DecidableEq, Repr

/-- Typed transitory period units matching the statutory text. -/
inductive UnidadPlazo where
  | diasNaturales (n : Nat)
  | diasSinCalificar (n : Nat)
  | diasHabiles (n : Nat)
  | mesesCalendario (n : Nat)
  | aniosCalendario (n : Nat)
  deriving DecidableEq, Repr

/-- Typed statutory triggering event for a downstream chained obligation. -/
inductive EventoDisparador where
  | entradaEnVigorReglamento
  | publicacionReglamento
  deriving DecidableEq, Repr

/-- Distinguishes express standalone Reglamento mandates from broader regulatory mandates. -/
inductive TipoMandato where
  | reglamentoExpreso
  | disposicionesReglamentariasAdministrativas
  deriving DecidableEq, Repr

/-- Classification of an orphaned Reglamento at an evaluation date `evalDay`. -/
inductive EstadoHuerfano where
  | abrogacionCondicional
  | transicionActiva
  | continuidadSinPlazo
  | continuidadMandatoVencido
  | sinContinuidadSinPlazo
  | sinContinuidadMandatoVencido
  deriving DecidableEq, Repr

/-- A Reglamento in the 824-law corpus whose successor statute's abrogation transitorio
    is also present in the 824-law corpus. -/
structure ReglamentoHuerfano where
  reglamentoId : String
  reglamentoArticles : Nat
  successorLawId : String
  successorPublishedDay : Nat
  abrogationTrigger : DisparadorAbrogacion
  continuation : ClausulaContinuidad
  replacementPeriod : Option UnidadPlazo
  /-- Exact deterministic calendar deadline ordinal when `replacementPeriod` is a
      calendar-day, month-anniversary, or year-anniversary clock from a deterministic
      trigger date; `none` for business-day clocks or conditional triggers. -/
  replacementDeadlineDay : Option Nat
  deriving DecidableEq, Repr

/-- Evaluate the structural state of an orphaned Reglamento at `evalDay`.
    For business-day replacement windows (`diasHabiles n`), `weekdaysBetween effDay evalDay < n`
    proves the window cannot have expired even with zero federal holidays subtracted. -/
def estadoHuerfano (r : ReglamentoHuerfano) (evalDay : Nat) : EstadoHuerfano :=
  match r.abrogationTrigger with
  | .condicionalPleno => .abrogacionCondicional
  | .fechaDeterminada effDay =>
    let hasCont := match r.continuation with | .ninguna => false | .expresaSujetaCompatibilidad _ => true
    match r.replacementPeriod, r.replacementDeadlineDay with
    | none, _ =>
      if hasCont then .continuidadSinPlazo else .sinContinuidadSinPlazo
    | some (.diasHabiles n), _ =>
      if weekdaysBetween effDay evalDay < n then .transicionActiva
      else if hasCont then .continuidadMandatoVencido else .sinContinuidadMandatoVencido
    | some _, some dl =>
      if evalDay ≤ dl then .transicionActiva
      else if hasCont then .continuidadMandatoVencido else .sinContinuidadMandatoVencido
    | some _, none =>
      if hasCont then .continuidadSinPlazo else .sinContinuidadSinPlazo

/-- A federal statute whose transitory deadline for secondary norms has elapsed
    while no matching Reglamento appears in the 824-law corpus. -/
structure MandatoSecundario where
  lawId : String
  mandateType : TipoMandato
  publishedDay : Nat
  effectiveDay : Nat
  period : UnidadPlazo
  /-- Exact nominal deadline ordinal (accounting for leap-year anniversary on `aniosCalendario`). -/
  nominalDeadlineDay : Nat
  downstreamTrigger : Option EventoDisparador
  downstreamDays : Option Nat
  deriving DecidableEq, Repr

/-- Downstream deadline as a function of the actual triggering-event day `triggerDay`
    (entry into force for Alimentación; publication for Economía Circular). -/
def downstreamDeadlineFrom (triggerDay downstreamDays : Nat) : Nat :=
  triggerDay + downstreamDays

/-- Exact partition of all 161 federal Reglamentos in the 824-law corpus.
    `unresolvedParentLink` (2 records) reflects mechanical foreign-key resolution,
    not parent absence: `monumentos` has its parent statute in the corpus under a
    spelling variation. -/
structure ParticionReglamentosCorpus where
  totalReglamentos : Nat := 161
  linkedToParentId : Nat := 129
  reglamentosInteriores : Nat := 15
  orphanedAbrogationInCorpus : Nat := 10
  orphanedExternalOrDoubleAbrogation : Nat := 5
  unresolvedParentLink : Nat := 2
  corpusCertifiedOrphanArticles : Nat := 957
  externalOrDoubleOrphanArticles : Nat := 347
  deriving DecidableEq, Repr

def particion2026 : ParticionReglamentosCorpus := {}

/-- The 10 corpus-certified orphaned federal Reglamentos (`957` articles total), matching
    `reviews/reglamentos_brechas_audit.json` verbatim. -/
def huerfanosCertificados : List ReglamentoHuerfano := [
  -- 1. Ley Agraria: pub 1992-02-26 (727254), eff next day 1992-02-27 (727255), cont. trans. segundo
  { reglamentoId := "reglamento-ley-seguro-agropecuario-vida-campesino", reglamentoArticles := 147,
    successorLawId := "ley-agraria", successorPublishedDay := 727254,
    abrogationTrigger := .fechaDeterminada 727255,
    continuation := .expresaSujetaCompatibilidad "transitory:segundo",
    replacementPeriod := none, replacementDeadlineDay := none },
  -- 2. Desarrollo Rural: pub 2001-12-07 (730826), eff 2001-12-08 (730827), no cont., 6 months -> 2002-06-08 (731009)
  { reglamentoId := "reglamento-ley-fomento-agropecuario", reglamentoArticles := 188,
    successorLawId := "ley-de-desarrollo-rural-sustentable", successorPublishedDay := 730826,
    abrogationTrigger := .fechaDeterminada 730827,
    continuation := .ninguna,
    replacementPeriod := some (.mesesCalendario 6), replacementDeadlineDay := some 731009 },
  -- 3. Pesca: pub 2007-07-24 (732881), eff +90d 2007-10-22 (732971), cont. trans. sexto, 6 months -> 2008-04-22 (733154)
  { reglamentoId := "reglamento-ley-pesca", reglamentoArticles := 165,
    successorLawId := "ley-general-de-pesca-y-acuacultura-sustentables", successorPublishedDay := 732881,
    abrogationTrigger := .fechaDeterminada 732971,
    continuation := .expresaSujetaCompatibilidad "transitory:sexto",
    replacementPeriod := some (.mesesCalendario 6), replacementDeadlineDay := some 733154 },
  -- 4. Estadística: pub 2008-04-16 (733148), eff +90 natural days 2008-07-15 (733238), no cont., no deadline
  { reglamentoId := "reglamento-ley-informacion-estadistica-geografica", reglamentoArticles := 92,
    successorLawId := "ley-del-sistema-nacional-de-informacion-estadistica-y-geografica", successorPublishedDay := 733148,
    abrogationTrigger := .fechaDeterminada 733238,
    continuation := .ninguna,
    replacementPeriod := none, replacementDeadlineDay := none },
  -- 5. LGIPE: pub 2014-05-23 (735376), eff next day 2014-05-24 (735377), cont. trans. sexto, 180d -> 2014-11-20 (735557)
  { reglamentoId := "reglamento-tramitacion-procedimientos-conocimiento-faltas-aplicacion-sanciones-a", reglamentoArticles := 63,
    successorLawId := "lgipe", successorPublishedDay := 735376,
    abrogationTrigger := .fechaDeterminada 735377,
    continuation := .expresaSujetaCompatibilidad "transitory:sexto",
    replacementPeriod := some (.diasSinCalificar 180), replacementDeadlineDay := some 735557 },
  -- 6. Radiodifusión decree: pub 2014-07-14 (735428), eff +30d 2014-08-13 (735458), cont. trans. tercero, 180d from decree -> 2015-01-10 (735608)
  { reglamentoId := "reglamento-ley-federal-radio-television-materia-concesiones-permisos-contenido-t", reglamentoArticles := 54,
    successorLawId := "ley-del-sistema-publico-de-radiodifusion-del-estado-mexicano", successorPublishedDay := 735428,
    abrogationTrigger := .fechaDeterminada 735458,
    continuation := .expresaSujetaCompatibilidad "transitory:tercero",
    replacementPeriod := some (.diasNaturales 180), replacementDeadlineDay := some 735608 },
  -- 7. Archivos: pub 2018-06-15 (736860), eff +365d 2019-06-15 (737225), cont. trans. tercero, 180 natural days -> 2019-12-12 (737405)
  { reglamentoId := "reglamento-ley-federal-archivos", reglamentoArticles := 71,
    successorLawId := "ley-general-de-archivos", successorPublishedDay := 736860,
    abrogationTrigger := .fechaDeterminada 737225,
    continuation := .expresaSujetaCompatibilidad "transitory:tercero",
    replacementPeriod := some (.diasNaturales 180), replacementDeadlineDay := some 737405 },
  -- 8. LGE: pub 2019-09-30 (737332), eff next day 2019-10-01 (737333), cont. trans. quinto, 180 business days (1878 weekdays elapsed >> 180)
  { reglamentoId := "reglamento-ley-general-infraestructura-fisica-educativa", reglamentoArticles := 77,
    successorLawId := "lge", successorPublishedDay := 737332,
    abrogationTrigger := .fechaDeterminada 737333,
    continuation := .expresaSujetaCompatibilidad "transitory:quinto",
    replacementPeriod := some (.diasHabiles 180), replacementDeadlineDay := none },
  -- 9. Telecomunicaciones: pub 2025-07-16 (739448), conditional trigger (Pleno integration, trans. sexto), cont. Vigésimo Octavo
  { reglamentoId := "reglamento-ley-federal-telecomunicaciones-radiodifusion-materia-capacidad-sateli", reglamentoArticles := 28,
    successorLawId := "ley-en-materia-de-telecomunicaciones-y-radiodifusion", successorPublishedDay := 739448,
    abrogationTrigger := .condicionalPleno,
    continuation := .expresaSujetaCompatibilidad "transitory:vigesimo#9",
    replacementPeriod := none, replacementDeadlineDay := none },
  -- 10. Cine: pub 2026-05-22 (739758), eff next day 2026-05-23 (739759), cont. trans. quinto, 180 business days (145 weekdays elapsed < 180)
  { reglamentoId := "reglamento-ley-federal-cinematografia", reglamentoArticles := 72,
    successorLawId := "ley-federal-de-cine-y-el-audiovisual", successorPublishedDay := 739758,
    abrogationTrigger := .fechaDeterminada 739759,
    continuation := .expresaSujetaCompatibilidad "transitory:quinto",
    replacementPeriod := some (.diasHabiles 180), replacementDeadlineDay := none }
]

/-- The 4 federal statutes with overdue secondary-norm mandates and no matching Reglamento
    in the 824-law corpus: 3 express standalone Reglamento mandates + 1 broader
    regulatory-and-administrative-provisions mandate (Humanidades). -/
def mandatosAusentes : List MandatoSecundario := [
  -- 1. Mejora Continua Educación: pub 2019-09-30 (737332), eff 2019-10-01 (737333), +120d -> 2020-01-29 (737453)
  { lawId := "ley-reglamentaria-del-articulo-3-de-la-constitucion-politica-de-los-estados-unid",
    mandateType := .reglamentoExpreso,
    publishedDay := 737332, effectiveDay := 737333,
    period := .diasSinCalificar 120, nominalDeadlineDay := 737453,
    downstreamTrigger := none, downstreamDays := none },
  -- 2. Humanidades (trans. sexto: regulatory & administrative provisions): pub 2023-05-08 (738648),
  --    eff 2023-05-09 (738649), +1 calendar year across leap day 2024-02-29 -> 2024-05-09 (739015)
  { lawId := "ley-general-en-materia-de-humanidades-ciencias-tecnologias-e-innovacion",
    mandateType := .disposicionesReglamentariasAdministrativas,
    publishedDay := 738648, effectiveDay := 738649,
    period := .aniosCalendario 1, nominalDeadlineDay := 739015,
    downstreamTrigger := none, downstreamDays := none },
  -- 3. Alimentación: pub 2024-04-17 (738993), eff 2024-04-18 (738994), +180 natural days -> 2024-10-15 (739174),
  --    downstream: +90 natural days from Reglamento entry into force
  { lawId := "ley-general-de-la-alimentacion-adecuada-y-sostenible",
    mandateType := .reglamentoExpreso,
    publishedDay := 738993, effectiveDay := 738994,
    period := .diasNaturales 180, nominalDeadlineDay := 739174,
    downstreamTrigger := some .entradaEnVigorReglamento, downstreamDays := some 90 },
  -- 4. Economía Circular: pub 2026-01-19 (739635), eff 2026-01-20 (739636), +180 natural days -> 2026-07-19 (739816),
  --    downstream: +180 natural days from Reglamento publication
  { lawId := "ley-general-de-economia-circular",
    mandateType := .reglamentoExpreso,
    publishedDay := 739635, effectiveDay := 739636,
    period := .diasNaturales 180, nominalDeadlineDay := 739816,
    downstreamTrigger := some .publicacionReglamento, downstreamDays := some 180 }
]

/-- Theorem 1 (Universal arithmetic law for chained clocks): When a downstream obligation
    starts on a triggering event (`entradaEnVigorReglamento` or `publicacionReglamento`)
    that occurs `delay` days after its nominal date `nominalTriggerDay`, the downstream
    statutory deadline shifts by at least `delay` days. -/
theorem chained_downstream_clock_shifts_by_delay
    (nominalTriggerDay downstreamDays delay : Nat) :
    downstreamDeadlineFrom (nominalTriggerDay + delay) downstreamDays =
      downstreamDeadlineFrom nominalTriggerDay downstreamDays + delay := by
  simp only [downstreamDeadlineFrom]
  omega

/-- Theorem 2 (Universal classification rule for deterministic expired mandates):
    For any orphaned Reglamento with a deterministic effective abrogation date, an express
    continuation clause, and a deterministic calendar replacement deadline `dl`, once
    `evalDay > dl` its model state is `.continuidadMandatoVencido` (never `.transicionActiva`). -/
theorem expired_continuation_calendar_mandate_leaves_transition
    (r : ReglamentoHuerfano) (effDay dl evalDay : Nat) (unitId : String) (p : UnidadPlazo)
    (hTrig : r.abrogationTrigger = .fechaDeterminada effDay)
    (hCont : r.continuation = .expresaSujetaCompatibilidad unitId)
    (hPer : r.replacementPeriod = some p)
    (hNotBus : ∀ n, p ≠ .diasHabiles n)
    (hDl : r.replacementDeadlineDay = some dl)
    (hPast : dl < evalDay) :
    estadoHuerfano r evalDay = .continuidadMandatoVencido := by
  unfold estadoHuerfano
  rw [hTrig, hCont, hPer, hDl]
  cases p with
  | diasHabiles n => exact absurd rfl (hNotBus n)
  | diasNaturales _ | diasSinCalificar _ | mesesCalendario _ | aniosCalendario _ =>
    have hNotLe : ¬ (evalDay ≤ dl) := Nat.not_le_of_gt hPast
    simp [hNotLe]

/-- Theorem 3 (Corpus Partition Arithmetic): The recorded counts for the 161 federal
    Reglamentos in the 824-law snapshot sum exactly to 161, and the 15 orphaned Reglamentos
    cover exactly 1,304 articles (`957` corpus-certified + `347` external/double-abrogated). -/
theorem reglamentos_corpus_partition_exact :
    particion2026.linkedToParentId +
      particion2026.reglamentosInteriores +
      particion2026.orphanedAbrogationInCorpus +
      particion2026.orphanedExternalOrDoubleAbrogation +
      particion2026.unresolvedParentLink = particion2026.totalReglamentos ∧
    particion2026.orphanedAbrogationInCorpus +
      particion2026.orphanedExternalOrDoubleAbrogation = 15 ∧
    particion2026.corpusCertifiedOrphanArticles +
      particion2026.externalOrDoubleOrphanArticles = 1304 := by
  decide

/-- Theorem 4 (Corpus-Certified Orphan Counts & Business-Day Bound): Among the 10
    corpus-certified orphaned Reglamentos (`957` articles), 8 carry an express continuation
    clause subject to compatibility and 2 do not; at `snapshotDay = 739963` (`2026-12-13`),
    exactly 1 has a conditional Pleno abrogation trigger, 1 (`Cine`, 145 weekdays elapsed
    since `2026-05-23` < 180 business days) is provably inside its active transition window,
    and 8 are past deterministic abrogation/mandate dates. Furthermore, `Cine` leaves
    `.transicionActiva` once 180 weekdays have elapsed (e.g., at `snapshotDay + 60`). -/
theorem corpus_certified_orphans_exact_counts :
    huerfanosCertificados.length = 10 ∧
    (huerfanosCertificados.map (·.reglamentoArticles)).sum = 957 ∧
    (huerfanosCertificados.filter (fun r => match r.continuation with
      | .ninguna => false | .expresaSujetaCompatibilidad _ => true)).length = 8 ∧
    (huerfanosCertificados.filter (fun r => match r.continuation with
      | .ninguna => true | .expresaSujetaCompatibilidad _ => false)).length = 2 ∧
    weekdaysBetween 739759 snapshotDay = 145 ∧
    weekdaysBetween 739759 snapshotDay < 180 ∧
    (huerfanosCertificados.filter (fun r => estadoHuerfano r snapshotDay == .abrogacionCondicional)).length = 1 ∧
    (huerfanosCertificados.filter (fun r => estadoHuerfano r snapshotDay == .transicionActiva)).length = 1 ∧
    (huerfanosCertificados.filter (fun r =>
      estadoHuerfano r snapshotDay != .abrogacionCondicional &&
      estadoHuerfano r snapshotDay != .transicionActiva)).length = 8 ∧
    (huerfanosCertificados.filter (fun r =>
      r.reglamentoId == "reglamento-ley-federal-cinematografia" &&
      estadoHuerfano r (snapshotDay + 60) == .continuidadMandatoVencido)).length = 1 := by
  decide +kernel

/-- Theorem 5 (Overdue Mandates & Leap-Year Anniversary Arithmetic): The 4 federal statutes
    with overdue secondary-norm mandates absent from the 824-law corpus partition into
    3 express standalone Reglamento mandates and 1 broader regulatory-and-administrative
    mandate (`Humanidades`, exact leap-year anniversary `2024-05-09` = 948 overdue days).
    All 4 nominal deadlines strictly precede `snapshotDay = 739963`, with exact elapsed
    calendar-day offsets `[2510, 948, 789, 147]`, and 2 carry distinct downstream clocks
    (entry into force +90d for Alimentación; publication +180d for Economía Circular). -/
theorem mandated_reglamentos_deadlines_and_chains :
    mandatosAusentes.length = 4 ∧
    (mandatosAusentes.filter (fun m => m.mandateType == .reglamentoExpreso)).length = 3 ∧
    (mandatosAusentes.filter (fun m => m.mandateType == .disposicionesReglamentariasAdministrativas)).length = 1 ∧
    mandatosAusentes.all (fun m => m.nominalDeadlineDay < snapshotDay) = true ∧
    mandatosAusentes.map (fun m => snapshotDay - m.nominalDeadlineDay) = [2510, 948, 789, 147] ∧
    (mandatosAusentes.filter (fun m => m.downstreamTrigger == some .entradaEnVigorReglamento)).length = 1 ∧
    (mandatosAusentes.filter (fun m => m.downstreamTrigger == some .publicacionReglamento)).length = 1 := by
  decide

/-- Theorem 6 (Generated-Corpus Structural Anchoring): Five landmark `(orphaned Reglamento,
    abrogating successor)` pairs compile into `MxLaw.Gen` with exact matching `id` and
    `articles.length` metadata. (Verbatim abrogation and continuation transitorios are
    verified separately against `reviews/reglamentos_brechas_audit.json` by
    `tools/check_evidence_parity.py`.) -/
theorem orphaned_reglamentos_anchored_in_generated_corpus :
    -- Pair 1: Seguro Agropecuario (1982, 147 arts.) <-> Ley Agraria (2025-11-14)
    MxLaw.Gen.L_reglamento_ley_seguro_agropecuario_vida_campesino.law.id = "reglamento-ley-seguro-agropecuario-vida-campesino" ∧
    MxLaw.Gen.L_reglamento_ley_seguro_agropecuario_vida_campesino.law.articles.length = 147 ∧
    MxLaw.Gen.L_ley_agraria.law.id = "ley-agraria" ∧
    -- Pair 2: Fomento Agropecuario (1981, 188 arts.) <-> Ley de Desarrollo Rural Sustentable (2024-06-07)
    MxLaw.Gen.L_reglamento_ley_fomento_agropecuario.law.id = "reglamento-ley-fomento-agropecuario" ∧
    MxLaw.Gen.L_reglamento_ley_fomento_agropecuario.law.articles.length = 188 ∧
    MxLaw.Gen.L_ley_de_desarrollo_rural_sustentable.law.id = "ley-de-desarrollo-rural-sustentable" ∧
    -- Pair 3: Reglamento de la Ley de Pesca (2004, 165 arts.) <-> LGPAS (2024-04-01)
    MxLaw.Gen.L_reglamento_ley_pesca.law.id = "reglamento-ley-pesca" ∧
    MxLaw.Gen.L_reglamento_ley_pesca.law.articles.length = 165 ∧
    MxLaw.Gen.L_ley_general_de_pesca_y_acuacultura_sustentables.law.id = "ley-general-de-pesca-y-acuacultura-sustentables" ∧
    -- Pair 4: Reglamento Ley Federal de Archivos (2014, 71 arts.) <-> Ley General de Archivos (2025-11-14)
    MxLaw.Gen.L_reglamento_ley_federal_archivos.law.id = "reglamento-ley-federal-archivos" ∧
    MxLaw.Gen.L_reglamento_ley_federal_archivos.law.articles.length = 71 ∧
    MxLaw.Gen.L_ley_general_de_archivos.law.id = "ley-general-de-archivos" ∧
    -- Pair 5: Reglamento Ley Federal de Cinematografía (2001, 72 arts.) <-> Ley Federal de Cine (2026-05-22)
    MxLaw.Gen.L_reglamento_ley_federal_cinematografia.law.id = "reglamento-ley-federal-cinematografia" ∧
    MxLaw.Gen.L_reglamento_ley_federal_cinematografia.law.articles.length = 72 ∧
    MxLaw.Gen.L_ley_federal_de_cine_y_el_audiovisual.law.id = "ley-federal-de-cine-y-el-audiovisual" := by
  decide +kernel

end MxLaw.ReglamentosBrechas
