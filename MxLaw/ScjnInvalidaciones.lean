import MxLaw.Basic
import MxLaw.Gen.L_cnpp
import MxLaw.Gen.L_ley_de_la_fiscalia_general_de_la_republica

/-!
# SCJN Constitutional Invalidations Layer (`reviews/scjn_invalidations_audit.json`)

Formalizes the constitutional-review overlay (CPEUM Art. 105 & Art. 107) on top of the
824-law Mexican statutory corpus:

- **Mechanical candidate scan (`824` laws):** `868` mechanically detected articles carrying
  candidate SCJN invalidation notes across `143` laws (`28` federal + `115` estatal), of which
  `851` remain unrepealed in printed text (`17` were later repealed legislatively) and `163`
  have `284` incoming active citations.
- **Reviewed audit (`496` candidate articles across `153` distinct SCJN rulings: `121` AI, `27` CC, `5` DGI):**
  - `163` actively cited candidate articles audited: `158` confirmed invalidated and still
    unrepealed in text, `4` non-invalidations, and `1` already-repealed fraction. By citation
    impact: `60` direct active citations hitting invalidated text (`59` high severity + `1`
    already-repealed fraction), `60` partial/ambiguous, `43` hitting a still-live portion.
  - `333` additional federal candidate articles audited: `325` confirmed invalidated and still
    unrepealed in text, `8` non-invalidations (`483` confirmed unrepealed total, `12`
    non-invalidations across both reviewed sets).
- **Embedded records vs. direct corpus anchoring:** Embeds all `59` high-severity actively
  cited records (parity-checked against `reviews/scjn_invalidations_audit.json` by
  `tools/check_evidence_parity.py`) and directly checks `5` article `repealed = false` flags
  in compiled `MxLaw.Gen.L_cnpp` (`Art. 167`, `AI 130/2019`) and
  `MxLaw.Gen.L_ley_de_la_fiscalia_general_de_la_republica` (`Arts. 72, 73, 74, 77`, `AI 98/2021`).

Epistemic boundary: models the structural clash between printed statutory text and verified
SCJN invalidation rulings recorded in `reviews/scjn_invalidations_audit.json`. Not legal advice
or a determination of current *vigencia*.
-/

namespace MxLaw.ScjnInvalidaciones

set_option maxRecDepth 100000

open MxLaw

/-- Constitutional review mechanism under CPEUM Arts. 105 and 107. -/
inductive InstrumentoScjn where
  | accionInconstitucionalidad
  | controversiaConstitucional
  | declaratoriaGeneral
  deriving DecidableEq, Repr

/-- Federal vs. state statutory level. -/
inductive NivelNormativo where
  | federal
  | estatal
  deriving DecidableEq, Repr

/-- Scope of the SCJN invalidation holding on the affected article. -/
inductive AlcanceInvalidez where
  | articuloCompleto
  | fraccionOParrafo
  | porcionParcial
  | sinInvalidez
  deriving DecidableEq, Repr

/-- Whether an incoming active statutory citation hits invalidated or live text. -/
inductive ImpactoCita where
  | directaSobreTextoInvalidado
  | parcialOAmbigua
  | porcionVigente
  deriving DecidableEq, Repr

/-- Effective constitutional validity after overlaying an SCJN ruling onto printed text. -/
inductive EstatusEfectivo where
  | invalidoTotalmente
  | parcialmenteInvalido
  | vigenteEnTexto
  | derogadoLegislativamente
  deriving DecidableEq, Repr

/-- One verified SCJN invalidation record on a statutory article. -/
structure RegistroInvalidez where
  lawId : String
  unitId : String
  level : NivelNormativo
  primaryCase : String
  instrument : InstrumentoScjn
  rulingDate : String
  scope : AlcanceInvalidez
  stillUnrepealedInText : Bool
  citationHit : ImpactoCita
  deriving DecidableEq, Repr

/-- Effective constitutional status computed by overlaying the SCJN holding onto printed text. -/
def estatusEfectivo (r : RegistroInvalidez) : EstatusEfectivo :=
  if !r.stillUnrepealedInText then
    .derogadoLegislativamente
  else
    match r.scope with
    | .articuloCompleto => .invalidoTotalmente
    | .fraccionOParrafo => .parcialmenteInvalido
    | .porcionParcial => .parcialmenteInvalido
    | .sinInvalidez => .vigenteEnTexto

/-- True when printed statutory text reports the article as active (`stillUnrepealedInText`),
    yet the SCJN holding removes all or part of its legal effect. -/
def textoDivergeDeScjn (r : RegistroInvalidez) : Bool :=
  r.stillUnrepealedInText && (r.scope != .sinInvalidez)

/-- True when an incoming citation necessarily hits invalidated text regardless of sub-article path. -/
def todaCitaEntranteAfectada (r : RegistroInvalidez) : Bool :=
  r.stillUnrepealedInText && (r.scope == .articuloCompleto)

/-- Corpus-wide mechanical-candidate and reviewed-audit totals from
    `reviews/scjn_invalidations_audit.json` (824 laws scanned; parity-checked by
    `tools/check_evidence_parity.py`). -/
structure TotalesAuditoriaScjn where
  lawsScanned : Nat := 824
  mechanicalCandidateArticles : Nat := 868
  liveStillUnrepealedArticles : Nat := 851
  laterRepealedArticles : Nat := 17
  lawsAffectedTotal : Nat := 143
  lawsAffectedFederal : Nat := 28
  lawsAffectedEstatal : Nat := 115
  activelyCitedAudited : Nat := 163
  activelyCitedConfirmedUnrepealed : Nat := 158
  activelyCitedNotInvalidation : Nat := 4
  activelyCitedAlreadyRepealedFraction : Nat := 1
  citedScopeFracOrPara : Nat := 110
  citedScopeFullArticle : Nat := 27
  citedScopePartialPortion : Nat := 22
  citedScopeNotInvalidation : Nat := 4
  citedHitDirect : Nat := 60
  citedHitPartial : Nat := 60
  citedHitStillLive : Nat := 43
  citedSevHigh : Nat := 59
  citedSevMedium : Nat := 61
  citedSevLow : Nat := 34
  citedSevFalsePositive : Nat := 9
  otherFederalAudited : Nat := 333
  otherFederalConfirmedUnrepealed : Nat := 325
  otherFederalNotInvalidation : Nat := 8
  distinctRulingsAudited : Nat := 153
  distinctAI : Nat := 121
  distinctCC : Nat := 27
  distinctDGI : Nat := 5
  deriving DecidableEq, Repr

def totales : TotalesAuditoriaScjn := {}

/-- All 59 high-severity actively cited SCJN invalidations (34 federal + 25 estatal),
    verbatim from `reviews/scjn_invalidations_audit.json`. -/
def highSeverityActivelyCited : List RegistroInvalidez := [
  { lawId := "aguascalientes-codigo-de-procedimientos-civiles", unitId := "article:846", level := .estatal, primaryCase := "AI 58/2018", instrument := .accionInconstitucionalidad, rulingDate := "2020-06-08", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "aguascalientes-codigo-penal", unitId := "article:149", level := .estatal, primaryCase := "AI 42/2026", instrument := .accionInconstitucionalidad, rulingDate := "2026-08-31", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "baja-california-codigo-civil", unitId := "article:441", level := .estatal, primaryCase := "AI 120/2017", instrument := .accionInconstitucionalidad, rulingDate := "2019-11-12", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "baja-california-codigo-penal", unitId := "article:164", level := .estatal, primaryCase := "AI 26/2015", instrument := .accionInconstitucionalidad, rulingDate := "2018-06-11", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "baja-california-codigo-penal", unitId := "article:164-bis", level := .estatal, primaryCase := "AI 26/2015", instrument := .accionInconstitucionalidad, rulingDate := "2018-06-11", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "baja-california-codigo-penal", unitId := "article:165", level := .estatal, primaryCase := "AI 26/2015", instrument := .accionInconstitucionalidad, rulingDate := "2018-06-11", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "baja-california-codigo-penal", unitId := "article:307-bis", level := .estatal, primaryCase := "AI 57/2018", instrument := .accionInconstitucionalidad, rulingDate := "2020-04-23", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "cdmx-codigo-penal", unitId := "article:357", level := .estatal, primaryCase := "AI 63/2017", instrument := .accionInconstitucionalidad, rulingDate := "2017-09-21", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "cdmx-codigo-penal", unitId := "article:69-quater", level := .estatal, primaryCase := "AI 187/2020", instrument := .accionInconstitucionalidad, rulingDate := "2023-02-20", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "chihuahua-constitucion", unitId := "article:170", level := .estatal, primaryCase := "CC 271/2017", instrument := .controversiaConstitucional, rulingDate := "2020-01-16", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "jalisco-codigo-de-procedimientos-civiles", unitId := "article:282-bis", level := .estatal, primaryCase := "AI 118/2021", instrument := .accionInconstitucionalidad, rulingDate := "2023-08-07", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "jalisco-codigo-de-procedimientos-civiles", unitId := "article:284", level := .estatal, primaryCase := "AI 118/2021", instrument := .accionInconstitucionalidad, rulingDate := "2023-08-07", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "jalisco-codigo-de-procedimientos-civiles", unitId := "article:52", level := .estatal, primaryCase := "AI 118/2021", instrument := .accionInconstitucionalidad, rulingDate := "2023-08-07", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "jalisco-codigo-penal", unitId := "article:122", level := .estatal, primaryCase := "AI 100/2016", instrument := .accionInconstitucionalidad, rulingDate := "2019-08-19", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "jalisco-codigo-penal", unitId := "article:154-a", level := .estatal, primaryCase := "AI 86/2019", instrument := .accionInconstitucionalidad, rulingDate := "2020-04-27", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "jalisco-codigo-penal", unitId := "article:154-b", level := .estatal, primaryCase := "AI 86/2019", instrument := .accionInconstitucionalidad, rulingDate := "2020-04-27", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "jalisco-codigo-penal", unitId := "article:154-d", level := .estatal, primaryCase := "AI 86/2019", instrument := .accionInconstitucionalidad, rulingDate := "2020-04-27", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "jalisco-codigo-penal", unitId := "article:154-h", level := .estatal, primaryCase := "AI 86/2019", instrument := .accionInconstitucionalidad, rulingDate := "2020-04-27", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "jalisco-codigo-penal", unitId := "article:154-i", level := .estatal, primaryCase := "AI 86/2019", instrument := .accionInconstitucionalidad, rulingDate := "2020-04-27", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "michoacan-codigo-familiar", unitId := "article:15", level := .estatal, primaryCase := "AI 107/2015", instrument := .accionInconstitucionalidad, rulingDate := "2018-06-18", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "morelos-constitucion", unitId := "article:24", level := .estatal, primaryCase := "AI 90/2025", instrument := .accionInconstitucionalidad, rulingDate := "2025-11-25", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "sinaloa-codigo-penal", unitId := "article:164-bis", level := .estatal, primaryCase := "AI 34/2018", instrument := .accionInconstitucionalidad, rulingDate := "2019-10-03", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "tlaxcala-codigo-penal", unitId := "article:242", level := .estatal, primaryCase := "AI 89/2024", instrument := .accionInconstitucionalidad, rulingDate := "2025-12-02", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "veracruz-codigo-penal", unitId := "article:163", level := .estatal, primaryCase := "AI 15/2018", instrument := .accionInconstitucionalidad, rulingDate := "2019-10-08", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "veracruz-codigo-penal", unitId := "article:167", level := .estatal, primaryCase := "AI 15/2018", instrument := .accionInconstitucionalidad, rulingDate := "2019-10-08", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "cnpp", unitId := "article:167", level := .federal, primaryCase := "AI 130/2019", instrument := .accionInconstitucionalidad, rulingDate := "2022-11-24", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "ley-de-la-fiscalia-general-de-la-republica", unitId := "article:72", level := .federal, primaryCase := "AI 98/2021", instrument := .accionInconstitucionalidad, rulingDate := "2023-03-23", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "ley-de-la-fiscalia-general-de-la-republica", unitId := "article:73", level := .federal, primaryCase := "AI 98/2021", instrument := .accionInconstitucionalidad, rulingDate := "2023-03-23", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "ley-de-la-fiscalia-general-de-la-republica", unitId := "article:74", level := .federal, primaryCase := "AI 98/2021", instrument := .accionInconstitucionalidad, rulingDate := "2023-03-23", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "ley-de-la-fiscalia-general-de-la-republica", unitId := "article:77", level := .federal, primaryCase := "AI 98/2021", instrument := .accionInconstitucionalidad, rulingDate := "2023-03-23", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "ley-general-de-comunicacion-social", unitId := "article:14", level := .federal, primaryCase := "AI 29/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-05-08", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "ley-general-de-comunicacion-social", unitId := "article:2", level := .federal, primaryCase := "AI 29/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-05-08", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "ley-general-de-comunicacion-social", unitId := "article:3", level := .federal, primaryCase := "AI 29/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-05-08", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "ley-general-de-comunicacion-social", unitId := "article:42", level := .federal, primaryCase := "AI 29/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-05-08", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "ley-general-de-comunicacion-social", unitId := "article:5-bis", level := .federal, primaryCase := "AI 29/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-05-08", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "ley-general-de-partidos-politicos", unitId := "article:10", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "ley-general-de-partidos-politicos", unitId := "article:23", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "ley-general-de-partidos-politicos", unitId := "article:85", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "ley-general-de-partidos-politicos", unitId := "article:94", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "ley-general-de-partidos-politicos", unitId := "article:95", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "lgipe", unitId := "article:11", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "lgipe", unitId := "article:11-bis", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "lgipe", unitId := "article:135", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "lgipe", unitId := "article:173", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "lgipe", unitId := "article:195", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "lgipe", unitId := "article:253", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "lgipe", unitId := "article:254", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "lgipe", unitId := "article:258", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "lgipe", unitId := "article:261", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "lgipe", unitId := "article:290", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "lgipe", unitId := "article:294", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "lgipe", unitId := "article:311", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "lgipe", unitId := "article:336", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "lgipe", unitId := "article:349", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .articuloCompleto, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "lgipe", unitId := "article:351", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "lgipe", unitId := "article:44", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "lgipe", unitId := "article:45", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "lgipe", unitId := "article:65", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado },
  { lawId := "lgipe", unitId := "article:76", level := .federal, primaryCase := "AI 71/2023", instrument := .accionInconstitucionalidad, rulingDate := "2023-06-22", scope := .fraccionOParrafo, stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado }
]

/-- Witness of a partial invalidation whose incoming citation hits a still-live portion
    (CDMX Constitución Art. 29 under AI 15/2017; Art. 30 cites Apartado D inciso p). -/
def testigoParcialVigente : RegistroInvalidez :=
  { lawId := "cdmx-constitucion", unitId := "article:29", level := .estatal,
    primaryCase := "AI 15/2017", instrument := .accionInconstitucionalidad,
    rulingDate := "2017-08-17", scope := .porcionParcial,
    stillUnrepealedInText := true, citationHit := .porcionVigente }

/-- Witness of a partial invalidation whose incoming citations directly hit the invalidated
    paragraph (CNPP Art. 167 ¶7 under AI 130/2019, cited by CNPP Arts. 187/192 and LSN Art. 5). -/
def testigoParcialDirecto : RegistroInvalidez :=
  { lawId := "cnpp", unitId := "article:167", level := .federal,
    primaryCase := "AI 130/2019", instrument := .accionInconstitucionalidad,
    rulingDate := "2022-11-24", scope := .fraccionOParrafo,
    stillUnrepealedInText := true, citationHit := .directaSobreTextoInvalidado }

/-- Helper: true iff `law` contains an unrepealed article with exact key `k`. -/
def hasPrintedActiveArticle (law : Law) (k : String) : Bool :=
  law.articles.any (fun u => u.key == k && !u.repealed)

/-- Theorem 1 (Universal): Whenever an article remains unrepealed in printed text and carries
    a non-trivial SCJN invalidation, its effective constitutional status is NEVER `vigenteEnTexto`
    nor `derogadoLegislativamente`, proving pure Level-1 statutory text parsing misses it. -/
theorem scjn_invalidation_overrides_printed_text (r : RegistroInvalidez)
    (h : textoDivergeDeScjn r = true) :
    estatusEfectivo r = .invalidoTotalmente ∨ estatusEfectivo r = .parcialmenteInvalido := by
  unfold textoDivergeDeScjn at h
  unfold estatusEfectivo
  cases hu : r.stillUnrepealedInText <;> cases hs : r.scope <;> simp_all

/-- Theorem 2 (Universal model implication): Whenever `todaCitaEntranteAfectada r` holds
    (unrepealed printed text + full-article invalidation scope), the model classifies the
    record as both `estatusEfectivo r = .invalidoTotalmente` and `textoDivergeDeScjn r = true`. -/
theorem full_article_invalidation_taints_all_citations (r : RegistroInvalidez)
    (h : todaCitaEntranteAfectada r = true) :
    estatusEfectivo r = .invalidoTotalmente ∧ textoDivergeDeScjn r = true := by
  unfold todaCitaEntranteAfectada at h
  unfold estatusEfectivo textoDivergeDeScjn
  cases hu : r.stillUnrepealedInText <;> cases hs : r.scope <;> simp_all

/-- Theorem 3 (Two-witness separation): Two concrete partial-invalidation records both map to
    `estatusEfectivo = .parcialmenteInvalido` at the article level yet carry distinct
    `citationHit` outcomes (`directaSobreTextoInvalidado` vs. `porcionVigente`), illustrating
    that article-level scope alone does not determine citation impact. -/
theorem partial_invalidation_needs_subarticle_disambiguation :
    estatusEfectivo testigoParcialDirecto = .parcialmenteInvalido ∧
    estatusEfectivo testigoParcialVigente = .parcialmenteInvalido ∧
    testigoParcialDirecto.citationHit = .directaSobreTextoInvalidado ∧
    testigoParcialVigente.citationHit = .porcionVigente ∧
    testigoParcialDirecto.citationHit ≠ testigoParcialVigente.citationHit := by
  decide

/-- Theorem 4 (Audit partition arithmetic): Verifies internal sum invariants over the recorded
    mechanical-candidate (`868`) and reviewed (`163` cited + `333` other federal, including `12`
    non-invalidations and `1` already-repealed fraction) totals. Exact agreement with
    `reviews/scjn_invalidations_audit.json` is enforced by `tools/check_evidence_parity.py`. -/
theorem scjn_audit_partition_consistent :
    totales.liveStillUnrepealedArticles + totales.laterRepealedArticles = totales.mechanicalCandidateArticles ∧
    totales.lawsAffectedFederal + totales.lawsAffectedEstatal = totales.lawsAffectedTotal ∧
    totales.activelyCitedConfirmedUnrepealed + totales.activelyCitedNotInvalidation + totales.activelyCitedAlreadyRepealedFraction = totales.activelyCitedAudited ∧
    totales.otherFederalConfirmedUnrepealed + totales.otherFederalNotInvalidation = totales.otherFederalAudited ∧
    totales.citedScopeFracOrPara + totales.citedScopeFullArticle + totales.citedScopePartialPortion + totales.citedScopeNotInvalidation = totales.activelyCitedAudited ∧
    totales.citedHitDirect + totales.citedHitPartial + totales.citedHitStillLive = totales.activelyCitedAudited ∧
    totales.citedSevHigh + totales.citedSevMedium + totales.citedSevLow + totales.citedSevFalsePositive = totales.activelyCitedAudited ∧
    totales.distinctAI + totales.distinctCC + totales.distinctDGI = totales.distinctRulingsAudited := by
  decide

/-- Theorem 5: Exact verified counts across all 59 high-severity actively cited SCJN invalidations
    embedded from `reviews/scjn_invalidations_audit.json`. -/
theorem high_severity_registry_exact_counts :
    highSeverityActivelyCited.length = 59 ∧
    (highSeverityActivelyCited.filter (fun r => r.level == .federal)).length = 34 ∧
    (highSeverityActivelyCited.filter (fun r => r.level == .estatal)).length = 25 ∧
    (highSeverityActivelyCited.filter (fun r => r.scope == .articuloCompleto)).length = 25 ∧
    (highSeverityActivelyCited.filter (fun r => r.scope == .fraccionOParrafo)).length = 34 ∧
    highSeverityActivelyCited.all textoDivergeDeScjn = true ∧
    highSeverityActivelyCited.all (fun r => r.citationHit == .directaSobreTextoInvalidado) = true ∧
    (highSeverityActivelyCited.filter (fun r => r.lawId == "lgipe")).length = 19 ∧
    (highSeverityActivelyCited.filter (fun r => r.lawId == "ley-de-la-fiscalia-general-de-la-republica")).length = 4 ∧
    (highSeverityActivelyCited.filter (fun r => r.lawId == "jalisco-codigo-penal")).length = 6 := by
  decide

/-- Theorem 6 (Direct Corpus Anchoring): Proves directly against compiled `MxLaw.Gen.L_cnpp` and
    `MxLaw.Gen.L_ley_de_la_fiscalia_general_de_la_republica` that landmark SCJN-invalidated
    articles (`CNPP Art. 167` under `AI 130/2019`; `LFGR Arts. 72, 73, 74, 77` under `AI 98/2021`)
    remain marked `repealed = false` in printed official text. -/
theorem federal_landmarks_still_active_in_generated_corpus :
    MxLaw.Gen.L_cnpp.law.id = "cnpp" ∧
    MxLaw.Gen.L_cnpp.law.edition = "2025-11-28" ∧
    MxLaw.Gen.L_cnpp.law.articles.length = 490 ∧
    hasPrintedActiveArticle MxLaw.Gen.L_cnpp.law "167" = true ∧
    MxLaw.Gen.L_ley_de_la_fiscalia_general_de_la_republica.law.id = "ley-de-la-fiscalia-general-de-la-republica" ∧
    MxLaw.Gen.L_ley_de_la_fiscalia_general_de_la_republica.law.edition = "2025-11-14" ∧
    MxLaw.Gen.L_ley_de_la_fiscalia_general_de_la_republica.law.articles.length = 101 ∧
    (["72", "73", "74", "77"] : List String).all
      (hasPrintedActiveArticle MxLaw.Gen.L_ley_de_la_fiscalia_general_de_la_republica.law) = true := by
  decide +kernel

end MxLaw.ScjnInvalidaciones
