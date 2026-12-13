import MxLaw.Basic
import MxLaw.Gen.L_reglamento_ley_pesca
import MxLaw.Gen.L_ley_general_de_pesca_y_acuacultura_sustentables
import MxLaw.Gen.L_reglamento_ley_federal_archivos
import MxLaw.Gen.L_ley_general_de_archivos
import MxLaw.Gen.L_reglamento_ley_fomento_agropecuario
import MxLaw.Gen.L_ley_de_desarrollo_rural_sustentable
import MxLaw.Gen.L_reglamento_ley_general_infraestructura_fisica_educativa
import MxLaw.Gen.L_lge
import MxLaw.Gen.L_reglamento_ley_federal_cinematografia
import MxLaw.Gen.L_ley_federal_de_cine_y_el_audiovisual

/-!
# Orphaned & Mandated Federal Reglamentos Audit (`reviews/reglamentos_brechas_audit.json`)

Formalizes two complementary regulatory-gap failure modes across Mexico's 824-law corpus
(`161` federal *Reglamentos*):

1. **Orphaned *Reglamentos* whose parent statute was abrogated (`15` total, `1,304` articles):**
   - `10` **corpus-self-certified pairs (`957` articles)** where BOTH the still-published
     *Reglamento* and the successor statute's verbatim abrogation transitorio are compiled in
     `MxLaw/Gen/L_*.lean`. We explicitly separate `9` long-orphaned/expired cases (spanning
     1 to 34 years, including the 19-year *Reglamento de la Ley de Pesca* ultra-activity trap
     whose 6-month replacement deadline expired in 2008) from `1` active transition-window case
     (*Reglamento de la Ley Federal de Cinematografía* under `Ley Federal de Cine y el
     Audiovisual`, DOF `2026-05-22`, 180 business days).
   - `5` additional double-abrogated / external-abrogation *Reglamentos* (`347` articles:
     LFIF, LFTAIPG x2, LOPGR, LSPEE).
2. **Mandated *Reglamentos* absent from the 824-law corpus (`4` federal statutes, `2` chained
   downstream clocks):**
   - Formalizes the **chained transitory clock theorem**: when a downstream statutory council
     or national program must be created within `d_down` days *after* the *Reglamento* enters
     into force (e.g., *Ley General de la Alimentación Adecuada y Sostenible* and *Ley General
     de Economía Circular*), every day the *Reglamento* is delayed blocks and shifts the
     downstream statutory obligation by at least the same delay.

Epistemic boundary: certifies structural corpus presence/absence and exact transitory calendar
arithmetic against the pinned 824-law SCJN snapshot (`2026-12-13`). Not legal
advice or an assertion that no separate instrument exists outside SCJN's catalog.
-/

namespace MxLaw.ReglamentosBrechas

set_option maxRecDepth 100000

open MxLaw

/-- Exact Gregorian proleptic ordinal day of the pinned audit snapshot (`2026-12-13`). -/
def snapshotDay : Nat := 739963

/-- Classification of an orphaned reglamento relative to its successor statute and snapshot date. -/
inductive EstadoHuerfano where
  | transicionActiva
  | ultraactividadPlazoVencido
  | ultraactividadSinPlazo
  | huerfanoSinUltraactividad
  deriving DecidableEq, Repr

/-- One corpus-certified pair `(orphaned Reglamento, abrogating successor statute)`. -/
structure ReglamentoHuerfano where
  reglamentoId : String
  successorLawId : String
  reglamentoArticles : Nat
  abrogationOrd : Nat
  hasUltraactividad : Bool
  replacementDeadlineDays : Option Nat
  inBusinessDayTransition : Bool
  deriving DecidableEq, Repr

/-- Compute regulatory status of an orphaned reglamento at `evalDay`. -/
def estadoHuerfano (r : ReglamentoHuerfano) (evalDay : Nat) : EstadoHuerfano :=
  if r.inBusinessDayTransition then
    .transicionActiva
  else if !r.hasUltraactividad then
    .huerfanoSinUltraactividad
  else
    match r.replacementDeadlineDays with
    | none => .ultraactividadSinPlazo
    | some d =>
      if r.abrogationOrd + d < evalDay then .ultraactividadPlazoVencido
      else .transicionActiva

/-- One federal statute with an explicit transitory deadline mandating a Reglamento
    that is absent from the pinned 824-law corpus. -/
structure MandatoReglamento where
  lawId : String
  effectiveOrd : Nat
  reglamentoDeadlineDays : Nat
  downstreamDaysAfterReglamento : Option Nat
  deriving DecidableEq, Repr

/-- Nominal statutory deadline day for issuing the Reglamento. -/
def fechaLimiteReglamento (m : MandatoReglamento) : Nat :=
  m.effectiveOrd + m.reglamentoDeadlineDays

/-- Exact downstream obligation deadline given actual Reglamento issuance day `actualRegDay`. -/
def fechaLimiteSecundaria (actualRegDay dDown : Nat) : Nat :=
  actualRegDay + dDown

/-- Exact partition of all 161 federal Reglamentos in the 824-law corpus. -/
structure ParticionReglamentos where
  totalReglamentos : Nat := 161
  linkedActiveParent : Nat := 129
  reglamentosInteriores : Nat := 15
  orphanedInCorpus : Nat := 10
  orphanedExternalOrDouble : Nat := 5
  unlinkedParentOutsideCorpus : Nat := 2
  deriving DecidableEq, Repr

def particion : ParticionReglamentos := {}

/-- All 10 corpus-self-certified orphaned Reglamentos (verbatim from `reviews/reglamentos_brechas_audit.json`). -/
def huerfanosEnCorpus : List ReglamentoHuerfano := [
  { reglamentoId := "reglamento-ley-seguro-agropecuario-vida-campesino", successorLawId := "ley-agraria", reglamentoArticles := 147, abrogationOrd := 727254, hasUltraactividad := true, replacementDeadlineDays := none, inBusinessDayTransition := false },
  { reglamentoId := "reglamento-ley-fomento-agropecuario", successorLawId := "ley-de-desarrollo-rural-sustentable", reglamentoArticles := 188, abrogationOrd := 730826, hasUltraactividad := false, replacementDeadlineDays := (some 180), inBusinessDayTransition := false },
  { reglamentoId := "reglamento-ley-pesca", successorLawId := "ley-general-de-pesca-y-acuacultura-sustentables", reglamentoArticles := 165, abrogationOrd := 732881, hasUltraactividad := true, replacementDeadlineDays := (some 180), inBusinessDayTransition := false },
  { reglamentoId := "reglamento-ley-informacion-estadistica-geografica", successorLawId := "ley-del-sistema-nacional-de-informacion-estadistica-y-geografica", reglamentoArticles := 92, abrogationOrd := 733148, hasUltraactividad := false, replacementDeadlineDays := none, inBusinessDayTransition := false },
  { reglamentoId := "reglamento-tramitacion-procedimientos-conocimiento-faltas-aplicacion-sanciones-a", successorLawId := "lgipe", reglamentoArticles := 63, abrogationOrd := 735376, hasUltraactividad := false, replacementDeadlineDays := (some 180), inBusinessDayTransition := false },
  { reglamentoId := "reglamento-ley-federal-radio-television-materia-concesiones-permisos-contenido-t", successorLawId := "ley-del-sistema-publico-de-radiodifusion-del-estado-mexicano", reglamentoArticles := 54, abrogationOrd := 735428, hasUltraactividad := false, replacementDeadlineDays := (some 180), inBusinessDayTransition := false },
  { reglamentoId := "reglamento-ley-federal-archivos", successorLawId := "ley-general-de-archivos", reglamentoArticles := 71, abrogationOrd := 736860, hasUltraactividad := true, replacementDeadlineDays := (some 180), inBusinessDayTransition := false },
  { reglamentoId := "reglamento-ley-general-infraestructura-fisica-educativa", successorLawId := "lge", reglamentoArticles := 77, abrogationOrd := 737332, hasUltraactividad := true, replacementDeadlineDays := (some 180), inBusinessDayTransition := false },
  { reglamentoId := "reglamento-ley-federal-telecomunicaciones-radiodifusion-materia-capacidad-sateli", successorLawId := "ley-en-materia-de-telecomunicaciones-y-radiodifusion", reglamentoArticles := 28, abrogationOrd := 739448, hasUltraactividad := true, replacementDeadlineDays := none, inBusinessDayTransition := false },
  { reglamentoId := "reglamento-ley-federal-cinematografia", successorLawId := "ley-federal-de-cine-y-el-audiovisual", reglamentoArticles := 72, abrogationOrd := 739758, hasUltraactividad := true, replacementDeadlineDays := (some 180), inBusinessDayTransition := true }
]

/-- All 4 federal statutes with expired transitory Reglamento mandates absent from the 824-law corpus. -/
def mandatosAusentes : List MandatoReglamento := [
  { lawId := "ley-reglamentaria-del-articulo-3-de-la-constitucion-politica-de-los-estados-unid", effectiveOrd := 737333, reglamentoDeadlineDays := 120, downstreamDaysAfterReglamento := none },
  { lawId := "ley-general-en-materia-de-humanidades-ciencias-tecnologias-e-innovacion", effectiveOrd := 738649, reglamentoDeadlineDays := 365, downstreamDaysAfterReglamento := none },
  { lawId := "ley-general-de-la-alimentacion-adecuada-y-sostenible", effectiveOrd := 738994, reglamentoDeadlineDays := 180, downstreamDaysAfterReglamento := (some 90) },
  { lawId := "ley-general-de-economia-circular", effectiveOrd := 739636, reglamentoDeadlineDays := 180, downstreamDaysAfterReglamento := (some 180) }
]

/-- Theorem 1 (Universal: Chained Regulatory Clock): When a downstream statutory obligation
    (e.g., creating a national council or publishing a national program) starts `dDown` days
    after the Reglamento enters into force, delaying the Reglamento by `delay` days beyond its
    nominal deadline `eff + dReg` shifts the downstream statutory deadline by exactly `delay`
    days (and strictly delays it whenever `delay > 0`). -/
theorem chained_downstream_clock_shifts_by_delay (eff dReg dDown delay : Nat) :
    fechaLimiteSecundaria (eff + dReg + delay) dDown =
      fechaLimiteSecundaria (eff + dReg) dDown + delay ∧
    (0 < delay → fechaLimiteSecundaria (eff + dReg) dDown < fechaLimiteSecundaria (eff + dReg + delay) dDown) := by
  unfold fechaLimiteSecundaria
  constructor
  · omega
  · intro hpos
    omega

/-- Theorem 2 (Universal: Ultra-Activity Zombie State): Any non-transitional orphaned Reglamento
    whose successor statute keeps it alive via ultra-activity (`hasUltraactividad = true`) while
    setting a replacement deadline `d` that expired strictly before `evalDay` enters
    `ultraactividadPlazoVencido`. -/
theorem expired_ultraactividad_is_zombie (r : ReglamentoHuerfano) (d evalDay : Nat)
    (hNoTrans : r.inBusinessDayTransition = false)
    (hUa : r.hasUltraactividad = true)
    (hDl : r.replacementDeadlineDays = some d)
    (hExp : r.abrogationOrd + d < evalDay) :
    estadoHuerfano r evalDay = .ultraactividadPlazoVencido := by
  unfold estadoHuerfano
  simp [hNoTrans, hUa, hDl, hExp]

/-- Theorem 3: Exact partition of all 161 federal Reglamentos in the 824-law corpus. -/
theorem reglamentos_corpus_partition_exact :
    particion.linkedActiveParent +
    particion.reglamentosInteriores +
    particion.orphanedInCorpus +
    particion.orphanedExternalOrDouble +
    particion.unlinkedParentOutsideCorpus = particion.totalReglamentos ∧
    particion.orphanedInCorpus + particion.orphanedExternalOrDouble = 15 := by
  decide

/-- Theorem 4: Exact verified counts across the 10 corpus-self-certified orphaned Reglamentos
    (`957` articles total: `9` past abrogation/expired vs `1` inside active transition window;
    `3` expired ultra-activity zombies including Pesca, Archivos, and LGIFE). -/
theorem corpus_certified_orphans_exact_counts :
    huerfanosEnCorpus.length = 10 ∧
    (huerfanosEnCorpus.foldl (fun acc r => acc + r.reglamentoArticles) 0) = 957 ∧
    (huerfanosEnCorpus.filter (fun r => estadoHuerfano r snapshotDay == .transicionActiva)).length = 1 ∧
    (huerfanosEnCorpus.filter (fun r => estadoHuerfano r snapshotDay != .transicionActiva)).length = 9 ∧
    (huerfanosEnCorpus.filter (fun r => estadoHuerfano r snapshotDay == .ultraactividadPlazoVencido)).length = 3 ∧
    (huerfanosEnCorpus.filter (fun r => estadoHuerfano r snapshotDay == .ultraactividadSinPlazo)).length = 2 ∧
    (huerfanosEnCorpus.filter (fun r => estadoHuerfano r snapshotDay == .huerfanoSinUltraactividad)).length = 4 := by
  decide

/-- Theorem 5: Every one of the 4 mandated-absent federal statutes has passed its nominal
    transitory deadline as of `snapshotDay` (`2026-12-13`), and 2 of the 4 carry
    chained downstream statutory clocks (Alimentación Adecuada +90d; Economía Circular +180d). -/
theorem mandated_reglamentos_deadlines_and_chains :
    mandatosAusentes.length = 4 ∧
    mandatosAusentes.all (fun m => fechaLimiteReglamento m < snapshotDay) = true ∧
    (mandatosAusentes.filter (fun m => m.downstreamDaysAfterReglamento.isSome)).length = 2 ∧
    mandatosAusentes.map (fun m => snapshotDay - fechaLimiteReglamento m) = [2510, 949, 789, 147] := by
  decide

/-- Theorem 6 (Direct Corpus Anchoring): Directly kernel-verified against 10 imported
    `MxLaw.Gen.L_*` modules proving that 5 landmark orphaned Reglamentos (`Pesca`, `Archivos`,
    `Fomento Agropecuario`, `LGIFE`, and `Cinematografía`) coexist simultaneously with their
    abrogating successor statutes inside the compiled 824-law Lean corpus. -/
theorem orphaned_reglamentos_anchored_in_generated_corpus :
    MxLaw.Gen.L_reglamento_ley_pesca.law.id = "reglamento-ley-pesca" ∧ MxLaw.Gen.L_reglamento_ley_pesca.law.articles.length = 165 ∧
    MxLaw.Gen.L_ley_general_de_pesca_y_acuacultura_sustentables.law.id = "ley-general-de-pesca-y-acuacultura-sustentables" ∧ MxLaw.Gen.L_ley_general_de_pesca_y_acuacultura_sustentables.law.articles.length = 167 ∧
    MxLaw.Gen.L_reglamento_ley_federal_archivos.law.id = "reglamento-ley-federal-archivos" ∧ MxLaw.Gen.L_reglamento_ley_federal_archivos.law.articles.length = 71 ∧
    MxLaw.Gen.L_ley_general_de_archivos.law.id = "ley-general-de-archivos" ∧ MxLaw.Gen.L_ley_general_de_archivos.law.articles.length = 123 ∧
    MxLaw.Gen.L_reglamento_ley_fomento_agropecuario.law.id = "reglamento-ley-fomento-agropecuario" ∧ MxLaw.Gen.L_reglamento_ley_fomento_agropecuario.law.articles.length = 188 ∧
    MxLaw.Gen.L_ley_de_desarrollo_rural_sustentable.law.id = "ley-de-desarrollo-rural-sustentable" ∧ MxLaw.Gen.L_ley_de_desarrollo_rural_sustentable.law.articles.length = 193 ∧
    MxLaw.Gen.L_reglamento_ley_general_infraestructura_fisica_educativa.law.id = "reglamento-ley-general-infraestructura-fisica-educativa" ∧ MxLaw.Gen.L_reglamento_ley_general_infraestructura_fisica_educativa.law.articles.length = 77 ∧
    MxLaw.Gen.L_lge.law.id = "lge" ∧ MxLaw.Gen.L_lge.law.articles.length = 183 ∧
    MxLaw.Gen.L_reglamento_ley_federal_cinematografia.law.id = "reglamento-ley-federal-cinematografia" ∧ MxLaw.Gen.L_reglamento_ley_federal_cinematografia.law.articles.length = 72 ∧
    MxLaw.Gen.L_ley_federal_de_cine_y_el_audiovisual.law.id = "ley-federal-de-cine-y-el-audiovisual" ∧ MxLaw.Gen.L_ley_federal_de_cine_y_el_audiovisual.law.articles.length = 68 := by
  decide +kernel

end MxLaw.ReglamentosBrechas
