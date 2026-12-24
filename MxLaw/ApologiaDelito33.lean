import MxLaw.Basic
import MxLaw.Gen.L_codigo_penal_federal
import MxLaw.Gen.L_aguascalientes_codigo_penal
import MxLaw.Gen.L_baja_california_codigo_penal
import MxLaw.Gen.L_baja_california_sur_codigo_penal
import MxLaw.Gen.L_campeche_codigo_penal
import MxLaw.Gen.L_chiapas_codigo_penal
import MxLaw.Gen.L_chihuahua_codigo_penal
import MxLaw.Gen.L_cdmx_codigo_penal
import MxLaw.Gen.L_coahuila_codigo_penal
import MxLaw.Gen.L_colima_codigo_penal
import MxLaw.Gen.L_durango_codigo_penal
import MxLaw.Gen.L_edomex_codigo_penal
import MxLaw.Gen.L_guanajuato_codigo_penal
import MxLaw.Gen.L_guerrero_codigo_penal
import MxLaw.Gen.L_hidalgo_codigo_penal
import MxLaw.Gen.L_jalisco_codigo_penal
import MxLaw.Gen.L_michoacan_codigo_penal
import MxLaw.Gen.L_morelos_codigo_penal
import MxLaw.Gen.L_nayarit_codigo_penal
import MxLaw.Gen.L_nl_codigo_penal
import MxLaw.Gen.L_oaxaca_codigo_penal
import MxLaw.Gen.L_puebla_codigo_penal
import MxLaw.Gen.L_queretaro_codigo_penal
import MxLaw.Gen.L_quintana_roo_codigo_penal
import MxLaw.Gen.L_san_luis_potosi_codigo_penal
import MxLaw.Gen.L_sinaloa_codigo_penal
import MxLaw.Gen.L_sonora_codigo_penal
import MxLaw.Gen.L_tabasco_codigo_penal
import MxLaw.Gen.L_tamaulipas_codigo_penal
import MxLaw.Gen.L_tlaxcala_codigo_penal
import MxLaw.Gen.L_veracruz_codigo_penal
import MxLaw.Gen.L_yucatan_codigo_penal
import MxLaw.Gen.L_zacatecas_codigo_penal

/-!
# MxLaw.ApologiaDelito33: apología del delito in the 33 Mexican penal codes

Structural formalization of the rules on public provocation of crime and *apología* in the Código
Penal Federal and the 32 state penal codes, at the editions pinned in this repository, and of when
each text reaches a literary work that does not incite anybody.

## Sources
- Penal codes: `MxLaw.Gen` modules (edition and article checked in `rules_anchored_in_corpus`). The
  full text of every article used, with SHA-256, is in `reviews/apologia_delito_33_audit.json`.
- CPEUM Arts. 6, 7 and 14 (edition 2026-10-07), same file.
- Convención Americana sobre Derechos Humanos (CADH) Art. 13.5, as published in the DOF of
  1981-05-07 (nota 4645612), same file.
- SCJN, acción de inconstitucionalidad 48/2026 (2026-09-28): official note printed in Jalisco
  Art. 142, same file.

## What is proved
1. Counts over the 33 codes: who punishes *apología*, who only punishes incitement, who has neither,
   and which safeguards and penalties each text has.
2. When a literary work that incites nobody can be reached: never under the incitement standard, and
   under the printed text exactly in the 21 codes without definition, incitement requirement or
   cultural exemption.
3. The same work gets results that go from no crime to 160 months of prison.
4. Drafting defects confirmed in the text, each with the reading that produces it.

## Reading conventions
- `printedText` applies the words of each article. It takes *apología* as public praise of a crime.
  Only Campeche defines the term. Aguascalientes describes the conduct ("exalten, justifiquen o
  glorifiquen") and the other 21 codes that punish it say nothing. Whether a given novel "praises" a
  crime is an input of the model (`praisesCrime`), not a result.
- `afterScjn48` is the printed text minus the words struck from Jalisco Art. 142 by AI 48/2026.
- `incitementStandard` accepts a penalty only if the text provides it and the expression directly
  incites a concrete crime. It combines CPEUM Art. 14 ("una ley exactamente aplicable al delito de
  que se trata"), CPEUM Art. 6 (expression may be pursued if it "provoque algún delito") and CADH
  Art. 13.5 (*apología* that "constituyan incitaciones a la violencia"). The word "directa" is in
  none of those three texts. It is in Campeche Art. 280. The other limits of CPEUM Art. 6 (morals,
  private life, rights of others, public order) are not modelled.
- Durations are days, with months of 30 days and years of 12 months.
- "Neither" means no general offence of public incitement or *apología*. Those codes keep the
  general rules on participation and special offences such as incitement to hatred or sedition.
  Guerrero Art. 203 also names "apología de la violencia contra las mujeres y las niñas" inside a
  definition for the offence of gender violence.
- The model leaves out fines, aggravated penalties, praise of offenders (named by Aguascalientes,
  Campeche, Morelos Art. 246 BIS and Puebla), and the general part of each code.

## Disclaimer
This module documents the structure of the pinned texts. It is not legal advice, it does not state
how a court or prosecutor will apply them, and it is not an official determination of *vigencia*. In
the penal code of Jalisco, AI 48/2026 struck only the words about "vicio". It is not a ruling on the
rest of that article or on the other codes, and neither is this module.
-/

namespace MxLaw.ApologiaDelito33

/-! ## 1. The 33 codes -/

inductive Jurisdiction where
  | federal | aguascalientes | bajaCalifornia | bajaCaliforniaSur | campeche | chiapas | chihuahua
  | ciudadDeMexico | coahuila | colima | durango | estadoDeMexico | guanajuato | guerrero | hidalgo
  | jalisco | michoacan | morelos | nayarit | nuevoLeon | oaxaca | puebla | queretaro | quintanaRoo
  | sanLuisPotosi | sinaloa | sonora | tabasco | tamaulipas | tlaxcala | veracruz | yucatan
  | zacatecas
  deriving Repr, DecidableEq

def allJurisdictions : List Jurisdiction :=
  [ .federal, .aguascalientes, .bajaCalifornia, .bajaCaliforniaSur, .campeche, .chiapas, .chihuahua,
    .ciudadDeMexico, .coahuila, .colima, .durango, .estadoDeMexico, .guanajuato, .guerrero,
    .hidalgo, .jalisco, .michoacan, .morelos, .nayarit, .nuevoLeon, .oaxaca, .puebla, .queretaro,
    .quintanaRoo, .sanLuisPotosi, .sinaloa, .sonora, .tabasco, .tamaulipas, .tlaxcala, .veracruz,
    .yucatan, .zacatecas ]

inductive RuleKind where
  /-- Making *apología* is punished by itself, next to provoking a crime. -/
  | standaloneApologia
  /-- Only inciting or provoking is punished. -/
  | publicIncitementOnly
  | neither
  deriving Repr, DecidableEq

def days (n : Nat) : Nat := n
def months (n : Nat) : Nat := 30 * n
def years (n : Nat) : Nat := 360 * n

/-- Penalty stated for the base case, without the fine. -/
inductive Penalty where
  | noneStated
  | prison (min max : Nat)
  /-- Morelos Art. 246: from one third of the minimum to one third of the maximum of the crime
      praised. -/
  | thirdOfPraisedCrime
  /-- *Jornadas* of work for the community. -/
  | communityWork (min max : Nat)
  /-- Tabasco Art. 19: "privación de libertad alternada con tratamiento en libertad". -/
  | semiLiberty (min max : Nat)
  deriving Repr, DecidableEq

structure Rule where
  lawId : String
  edition : String
  /-- Key of the article in the `MxLaw.Gen` module. -/
  article : Option String := none
  kind : RuleKind := .neither
  /-- The code says what *apología* means ("Se entiende por apología [...]"). -/
  definesApologia : Bool := false
  /-- *Apología* is punished only if it is a direct incitement. -/
  requiresDirectIncitement : Bool := false
  /-- The offence is excluded for a cultural purpose. -/
  hasCulturalSafeHarbor : Bool := false
  /-- The offence is excluded for journalism only (Michoacán Art. 163 Sexies). -/
  hasPressExemption : Bool := false
  /-- The printed text punishes *apología* of "vicio" or provoking "conductas viciosas". -/
  punishesUndefinedVicio : Bool := false
  vicioStruckByScjn : Bool := false
  /-- The text says "de manera pública o privada". -/
  coversPrivateSpeech : Bool := false
  onlyAtPublicShows : Bool := false
  /-- "públicamente" is written after "provoque" (or "induzca"), before *apología* is mentioned. -/
  publicidadOnlyOnProvocar : Bool := false
  /-- The penalty is stated for the case that the crime is not committed. -/
  onlyIfCrimeNotCommitted : Bool := false
  penalty : Penalty := .noneStated
  deriving Repr, DecidableEq

/-- One row per code. Yucatán Art. 217, which had this offence, is repealed since 2010; the row is
    Art. 298, on spreading information that "provoque algún delito". Baja California Sur Art. 176 is
    titled *Apología*, but its text punishes only inciting a crime and provoking or recommending
    "conductas viciosas". -/
def rule : Jurisdiction → Rule
  | .federal =>
    { lawId := "codigo-penal-federal", edition := "2026-11-13", article := some "208",
      kind := .standaloneApologia, punishesUndefinedVicio := true, publicidadOnlyOnProvocar := true,
      onlyIfCrimeNotCommitted := true, penalty := .communityWork 10 180 }
  | .aguascalientes =>
    { lawId := "aguascalientes-codigo-penal", edition := "2026-10-12", article := some "178-e",
      kind := .standaloneApologia, hasCulturalSafeHarbor := true, onlyAtPublicShows := true,
      onlyIfCrimeNotCommitted := true, penalty := .prison (months 6) (months 12) }
  | .bajaCalifornia =>
    { lawId := "baja-california-codigo-penal", edition := "2026-11-13", article := some "249",
      kind := .standaloneApologia, punishesUndefinedVicio := true, publicidadOnlyOnProvocar := true,
      onlyIfCrimeNotCommitted := true, penalty := .prison (years 1) (years 3) }
  | .bajaCaliforniaSur =>
    { lawId := "baja-california-sur-codigo-penal", edition := "2026-10-28", article := some "176",
      kind := .publicIncitementOnly, punishesUndefinedVicio := true,
      penalty := .prison (months 6) (years 3) }
  | .campeche =>
    { lawId := "campeche-codigo-penal", edition := "2026-10-14", article := some "280",
      kind := .standaloneApologia, definesApologia := true, requiresDirectIncitement := true,
      punishesUndefinedVicio := true, onlyIfCrimeNotCommitted := true,
      penalty := .communityWork 24 144 }
  | .chiapas =>
    { lawId := "chiapas-codigo-penal", edition := "2026-10-28", article := some "378-bis",
      kind := .standaloneApologia, punishesUndefinedVicio := true, coversPrivateSpeech := true,
      onlyIfCrimeNotCommitted := true, penalty := .prison (months 6) (years 3) }
  | .chihuahua =>
    { lawId := "chihuahua-codigo-penal", edition := "2026-08-29" }
  | .ciudadDeMexico =>
    { lawId := "cdmx-codigo-penal", edition := "2026-08-21" }
  | .coahuila =>
    { lawId := "coahuila-codigo-penal", edition := "2026-11-06", article := some "337",
      kind := .publicIncitementOnly, penalty := .prison (months 3) (years 1) }
  | .colima =>
    { lawId := "colima-codigo-penal", edition := "2026-10-10" }
  | .durango =>
    { lawId := "durango-codigo-penal", edition := "2026-06-07", article := some "288",
      kind := .standaloneApologia, punishesUndefinedVicio := true, publicidadOnlyOnProvocar := true,
      onlyIfCrimeNotCommitted := true, penalty := .prison (months 3) (months 6) }
  | .estadoDeMexico =>
    { lawId := "edomex-codigo-penal", edition := "2026-11-24", article := some "211-bis",
      kind := .standaloneApologia, punishesUndefinedVicio := true, publicidadOnlyOnProvocar := true,
      onlyIfCrimeNotCommitted := true, penalty := .prison (months 3) (months 6) }
  | .guanajuato =>
    { lawId := "guanajuato-codigo-penal", edition := "2026-05-14" }
  | .guerrero =>
    { lawId := "guerrero-codigo-penal", edition := "2026-05-22" }
  | .hidalgo =>
    { lawId := "hidalgo-codigo-penal", edition := "2026-09-25" }
  | .jalisco =>
    { lawId := "jalisco-codigo-penal", edition := "2026-10-30", article := some "142",
      kind := .standaloneApologia, punishesUndefinedVicio := true, vicioStruckByScjn := true,
      publicidadOnlyOnProvocar := true, onlyIfCrimeNotCommitted := true,
      penalty := .prison (months 6) (years 1) }
  | .michoacan =>
    { lawId := "michoacan-codigo-penal", edition := "2026-10-07", article := some "163-quinquies",
      kind := .standaloneApologia, hasPressExemption := true, publicidadOnlyOnProvocar := true,
      onlyIfCrimeNotCommitted := true, penalty := .prison (months 3) (months 6) }
  | .morelos =>
    { lawId := "morelos-codigo-penal", edition := "2026-11-18", article := some "246",
      kind := .standaloneApologia, penalty := .thirdOfPraisedCrime }
  | .nayarit =>
    { lawId := "nayarit-codigo-penal", edition := "2026-11-06", article := some "238",
      kind := .standaloneApologia, punishesUndefinedVicio := true, publicidadOnlyOnProvocar := true,
      penalty := .prison (years 1) (years 5) }
  | .nuevoLeon =>
    { lawId := "nl-codigo-penal", edition := "2026-11-13", article := some "205",
      kind := .standaloneApologia, punishesUndefinedVicio := true, publicidadOnlyOnProvocar := true,
      onlyIfCrimeNotCommitted := true, penalty := .prison (months 6) (years 3) }
  | .oaxaca =>
    { lawId := "oaxaca-codigo-penal", edition := "2026-07-25", article := some "165-bis",
      kind := .standaloneApologia, publicidadOnlyOnProvocar := true,
      onlyIfCrimeNotCommitted := true, penalty := .prison (days 3) (years 1) }
  | .puebla =>
    { lawId := "puebla-codigo-penal", edition := "2026-07-28", article := some "229",
      kind := .standaloneApologia, punishesUndefinedVicio := true, onlyIfCrimeNotCommitted := true,
      penalty := .prison (days 15) (months 6) }
  | .queretaro =>
    { lawId := "queretaro-codigo-penal", edition := "2026-07-15", article := some "221",
      kind := .standaloneApologia, penalty := .prison (months 3) (years 1) }
  | .quintanaRoo =>
    { lawId := "quintana-roo-codigo-penal", edition := "2026-04-10" }
  | .sanLuisPotosi =>
    { lawId := "san-luis-potosi-codigo-penal", edition := "2026-12-01", article := some "188",
      kind := .standaloneApologia, punishesUndefinedVicio := true, publicidadOnlyOnProvocar := true,
      onlyIfCrimeNotCommitted := true, penalty := .prison (months 3) (years 1) }
  | .sinaloa =>
    { lawId := "sinaloa-codigo-penal", edition := "2026-10-07", article := some "254",
      kind := .standaloneApologia, punishesUndefinedVicio := true, publicidadOnlyOnProvocar := true,
      onlyIfCrimeNotCommitted := true, penalty := .prison (months 3) (years 2) }
  | .sonora =>
    { lawId := "sonora-codigo-penal", edition := "2026-06-11", article := some "175",
      kind := .standaloneApologia, punishesUndefinedVicio := true, publicidadOnlyOnProvocar := true,
      onlyIfCrimeNotCommitted := true, penalty := .communityWork 10 180 }
  | .tabasco =>
    { lawId := "tabasco-codigo-penal", edition := "2026-09-12", article := some "230",
      kind := .standaloneApologia, penalty := .semiLiberty (months 4) (years 1) }
  | .tamaulipas =>
    { lawId := "tamaulipas-codigo-penal", edition := "2026-12-04", article := some "202",
      kind := .standaloneApologia, punishesUndefinedVicio := true, publicidadOnlyOnProvocar := true,
      onlyIfCrimeNotCommitted := true, penalty := .prison (days 3) (years 1) }
  | .tlaxcala =>
    { lawId := "tlaxcala-codigo-penal", edition := "2026-06-05", article := some "359",
      kind := .standaloneApologia, punishesUndefinedVicio := true, publicidadOnlyOnProvocar := true,
      onlyIfCrimeNotCommitted := true, penalty := .prison (months 3) (months 6) }
  | .veracruz =>
    { lawId := "veracruz-codigo-penal", edition := "2026-10-19", article := some "268",
      kind := .standaloneApologia, punishesUndefinedVicio := true,
      penalty := .prison (years 1) (years 3) }
  | .yucatan =>
    { lawId := "yucatan-codigo-penal", edition := "2026-11-03", article := some "298",
      kind := .publicIncitementOnly, penalty := .prison (years 1) (years 4) }
  | .zacatecas =>
    { lawId := "zacatecas-codigo-penal", edition := "2026-09-16", article := some "190",
      kind := .standaloneApologia, punishesUndefinedVicio := true, publicidadOnlyOnProvocar := true,
      onlyIfCrimeNotCommitted := true, penalty := .prison (months 3) (months 6) }

def genLaw : Jurisdiction → MxLaw.Law
  | .federal => MxLaw.Gen.L_codigo_penal_federal.law
  | .aguascalientes => MxLaw.Gen.L_aguascalientes_codigo_penal.law
  | .bajaCalifornia => MxLaw.Gen.L_baja_california_codigo_penal.law
  | .bajaCaliforniaSur => MxLaw.Gen.L_baja_california_sur_codigo_penal.law
  | .campeche => MxLaw.Gen.L_campeche_codigo_penal.law
  | .chiapas => MxLaw.Gen.L_chiapas_codigo_penal.law
  | .chihuahua => MxLaw.Gen.L_chihuahua_codigo_penal.law
  | .ciudadDeMexico => MxLaw.Gen.L_cdmx_codigo_penal.law
  | .coahuila => MxLaw.Gen.L_coahuila_codigo_penal.law
  | .colima => MxLaw.Gen.L_colima_codigo_penal.law
  | .durango => MxLaw.Gen.L_durango_codigo_penal.law
  | .estadoDeMexico => MxLaw.Gen.L_edomex_codigo_penal.law
  | .guanajuato => MxLaw.Gen.L_guanajuato_codigo_penal.law
  | .guerrero => MxLaw.Gen.L_guerrero_codigo_penal.law
  | .hidalgo => MxLaw.Gen.L_hidalgo_codigo_penal.law
  | .jalisco => MxLaw.Gen.L_jalisco_codigo_penal.law
  | .michoacan => MxLaw.Gen.L_michoacan_codigo_penal.law
  | .morelos => MxLaw.Gen.L_morelos_codigo_penal.law
  | .nayarit => MxLaw.Gen.L_nayarit_codigo_penal.law
  | .nuevoLeon => MxLaw.Gen.L_nl_codigo_penal.law
  | .oaxaca => MxLaw.Gen.L_oaxaca_codigo_penal.law
  | .puebla => MxLaw.Gen.L_puebla_codigo_penal.law
  | .queretaro => MxLaw.Gen.L_queretaro_codigo_penal.law
  | .quintanaRoo => MxLaw.Gen.L_quintana_roo_codigo_penal.law
  | .sanLuisPotosi => MxLaw.Gen.L_san_luis_potosi_codigo_penal.law
  | .sinaloa => MxLaw.Gen.L_sinaloa_codigo_penal.law
  | .sonora => MxLaw.Gen.L_sonora_codigo_penal.law
  | .tabasco => MxLaw.Gen.L_tabasco_codigo_penal.law
  | .tamaulipas => MxLaw.Gen.L_tamaulipas_codigo_penal.law
  | .tlaxcala => MxLaw.Gen.L_tlaxcala_codigo_penal.law
  | .veracruz => MxLaw.Gen.L_veracruz_codigo_penal.law
  | .yucatan => MxLaw.Gen.L_yucatan_codigo_penal.law
  | .zacatecas => MxLaw.Gen.L_zacatecas_codigo_penal.law

def hasStandaloneApologia (j : Jurisdiction) : Bool := (rule j).kind == .standaloneApologia
def hasPublicIncitementOnly (j : Jurisdiction) : Bool := (rule j).kind == .publicIncitementOnly
def hasNeither (j : Jurisdiction) : Bool := (rule j).kind == .neither

/-- Prison, either fixed or as a fraction of the prison of another crime. Semi-liberty is not
    counted. -/
def hasPrisonPenalty (j : Jurisdiction) : Bool :=
  match (rule j).penalty with
  | .prison _ _ | .thirdOfPraisedCrime => true
  | _ => false

def codesWhere (p : Jurisdiction → Bool) : List Jurisdiction := allJurisdictions.filter p

private def liveArticle (j : Jurisdiction) (key : String) : Bool :=
  (genLaw j).articles.any fun u => u.key == key && !u.repealed

/--
**The table matches the pinned corpus.**
The list has the 33 codes without repetition. Each row has the id and edition of its `MxLaw.Gen`
module, and its article exists there and is not marked repealed. The other articles used below are
also live, and Yucatán Art. 217 is marked repealed.
-/
theorem rules_anchored_in_corpus :
    allJurisdictions.length = 33 ∧ allJurisdictions.Nodup ∧ (∀ j, j ∈ allJurisdictions) ∧
    (allJurisdictions.all fun j =>
      (genLaw j).id == (rule j).lawId && (genLaw j).edition == (rule j).edition &&
      (rule j).article.all (liveArticle j) &&
      (rule j).article.isNone == hasNeither j) = true ∧
    liveArticle .morelos "246-bis" = true ∧ liveArticle .morelos "106" = true ∧
    liveArticle .michoacan "163-sexies" = true ∧
    ((genLaw .yucatan).articles.any fun u => u.key == "217" && u.repealed) = true := by
  refine ⟨by decide, by decide, ?_, by decide +kernel, by decide +kernel, by decide +kernel,
    by decide +kernel, by decide +kernel⟩
  intro j
  cases j <;> decide

/--
**Counts over the 33 codes.**
23 punish *apología* by itself, 3 punish only incitement and 7 have neither. Of the 23, one defines
the term, the same one requires direct incitement, one exempts cultural purposes, 19 state prison
(18 fixed, one proportional), 3 state community work and one semi-liberty. "Vicio" is printed in 18
codes, and in 17 after AI 48/2026. One text names private speech.
-/
theorem aggregate_counts :
    (codesWhere hasStandaloneApologia).length = 23 ∧
    (codesWhere hasPublicIncitementOnly).length = 3 ∧
    (codesWhere hasNeither).length = 7 ∧
    (codesWhere fun j => (rule j).definesApologia).length = 1 ∧
    (codesWhere fun j => (rule j).requiresDirectIncitement).length = 1 ∧
    (codesWhere fun j => (rule j).hasCulturalSafeHarbor).length = 1 ∧
    (codesWhere fun j => (rule j).punishesUndefinedVicio).length = 18 ∧
    (codesWhere fun j =>
      (rule j).punishesUndefinedVicio && !(rule j).vicioStruckByScjn).length = 17 ∧
    (codesWhere fun j => (rule j).coversPrivateSpeech).length = 1 ∧
    (codesWhere fun j => hasStandaloneApologia j && hasPrisonPenalty j).length = 19 ∧
    (codesWhere fun j => hasStandaloneApologia j && !hasPrisonPenalty j).length = 4 ∧
    codesWhere (fun j => (rule j).penalty == .thirdOfPraisedCrime) = [.morelos] := by
  decide

/-- **Who is in each group.** -/
theorem named_groups :
    codesWhere hasNeither = [.chihuahua, .ciudadDeMexico, .colima, .guanajuato, .guerrero, .hidalgo,
      .quintanaRoo] ∧
    codesWhere hasPublicIncitementOnly = [.bajaCaliforniaSur, .coahuila, .yucatan] ∧
    codesWhere (fun j => (rule j).definesApologia) = [.campeche] ∧
    codesWhere (fun j => (rule j).requiresDirectIncitement) = [.campeche] ∧
    codesWhere (fun j => (rule j).hasCulturalSafeHarbor) = [.aguascalientes] ∧
    codesWhere (fun j => (rule j).coversPrivateSpeech) = [.chiapas] ∧
    (codesWhere fun j => hasStandaloneApologia j && !hasPrisonPenalty j) =
      [.federal, .campeche, .sonora, .tabasco] := by
  decide

/-! ## 2. Decision model -/

inductive Incitement where
  | noIncitement
  | indirect
  /-- A call to commit a concrete crime. -/
  | direct
  deriving Repr, DecidableEq

inductive Vicio where
  | notMentioned
  | praised
  | recommended
  deriving Repr, DecidableEq

/-- An expression and its circumstances. Every field is an input: the model does not decide whether
    a work praises, recommends or incites. -/
structure SpeechAct where
  isPublic : Bool
  atPublicShow : Bool := false
  isMusic : Bool := false
  hasCulturalPurpose : Bool := false
  /-- Informative, critical or social denunciation purpose (Morelos Art. 246 BIS). -/
  hasCriticalPurpose : Bool := false
  isJournalism : Bool := false
  /-- It spreads "información" (Yucatán Art. 298). -/
  isInformation : Bool := false
  praisesCrime : Bool := false
  vicio : Vicio := .notMentioned
  /-- It alludes to a criminal group (Michoacán Art. 163 quinquies, second paragraph). -/
  alludesToCriminalGroup : Bool := false
  incitement : Incitement := .noIncitement
  /-- The crime incited is determinate and its average penalty exceeds five years (Coahuila
      Art. 337). -/
  incitesSeriousCrime : Bool := false
  crimeCommitted : Bool := false
  /-- Prison for the crime praised or incited, used by Morelos Art. 246. -/
  crimeMin : Nat := 0
  crimeMax : Nat := 0
  deriving Repr, DecidableEq

inductive ConstitutionalFilter where
  | printedText
  | afterScjn48
  | incitementStandard
  deriving Repr, DecidableEq

inductive Outcome where
  /-- No rule of the code reaches the act. -/
  | noCrime
  /-- The text describes the act and then excludes it for its purpose. -/
  | exempt
  | punished (p : Penalty)
  /-- The crime was committed and the text refers to the penalty for taking part in it. -/
  | punishedAsParticipant
  /-- The crime was committed, the stated penalty covers only the opposite case, and the person did
      not incite it. The text gives no penalty. -/
  | noPenaltyStated
  deriving Repr, DecidableEq

def Outcome.liable : Outcome → Bool
  | .punished _ | .punishedAsParticipant => true
  | _ => false

def incites (a : SpeechAct) : Bool := a.incitement != .noIncitement

/-- Penalty of a rule for an act that it reaches. -/
def sanction (r : Rule) (a : SpeechAct) : Outcome :=
  if a.crimeCommitted && r.onlyIfCrimeNotCommitted then
    if incites a then .punishedAsParticipant else .noPenaltyStated
  else
    match r.penalty with
    | .thirdOfPraisedCrime => .punished (.prison (a.crimeMin / 3) (a.crimeMax / 3))
    | p => .punished p

/-- Morelos Art. 246 BIS: performed music at public events. -/
def morelosMusicRule : Rule :=
  { lawId := "morelos-codigo-penal", edition := "2026-11-18", article := some "246-bis"
    kind := .standaloneApologia, onlyIfCrimeNotCommitted := true
    penalty := .prison (months 6) (years 1) }

/-- Outcome under the words of the code. `vicioCounts` says whether *apología* of "vicio" is
    applied. Art. 246 BIS of Morelos opens with "Además de lo previsto en el artículo inmediato
    anterior"; it is read as the special rule for music, which displaces Art. 246. -/
def byText (vicioCounts : Bool) (a : SpeechAct) (j : Jurisdiction) : Outcome :=
  let r := rule j
  let vicio := vicioCounts && r.punishesUndefinedVicio && a.vicio != .notMentioned
  match j with
  | .bajaCaliforniaSur =>
      if a.isPublic && incites a then .punished r.penalty
      else if a.isPublic && vicioCounts && a.vicio == .recommended then
        .punished (.communityWork 10 50)
      else .noCrime
  | .coahuila =>
      if a.isPublic && incites a && a.incitesSeriousCrime then .punished r.penalty else .noCrime
  | .yucatan =>
      if a.isPublic && a.isInformation && incites a then .punished r.penalty else .noCrime
  | .campeche =>
      if a.isPublic && a.incitement == .direct then sanction r a else .noCrime
  | .aguascalientes =>
      if a.isPublic && a.atPublicShow && a.praisesCrime then
        if (a.hasCulturalPurpose || a.hasCriticalPurpose || a.isJournalism) && !incites a then
          .exempt
        else sanction r a
      else .noCrime
  | .michoacan =>
      if a.isJournalism then .exempt
      else if a.alludesToCriminalGroup then .punished r.penalty
      else if a.isPublic && (incites a || a.praisesCrime) then sanction r a
      else .noCrime
  | .morelos =>
      if a.isPublic && (incites a || a.praisesCrime) then
        if a.isMusic && a.atPublicShow then
          if (a.hasCriticalPurpose || a.isJournalism) && !incites a then .exempt
          else sanction morelosMusicRule a
        else sanction r a
      else .noCrime
  | _ =>
      if r.kind == .standaloneApologia && (a.isPublic || r.coversPrivateSpeech) &&
          (incites a || a.praisesCrime || vicio) then sanction r a
      else .noCrime

/-- `SpeechAct → Jurisdiction → ConstitutionalFilter → Outcome`. -/
def decideAct (a : SpeechAct) (j : Jurisdiction) : ConstitutionalFilter → Outcome
  | .printedText => byText true a j
  | .afterScjn48 => byText (!(rule j).vicioStruckByScjn) a j
  | .incitementStandard =>
      if a.incitement == .direct then byText false a j else .noCrime

/-! ## 3. When can it apply? -/

/-- A public literary or artistic work, not music, that praises a crime (or is read as doing so),
    does not incite at all, and says nothing about "vicio" or criminal groups; the crime was not
    committed. Being shown at a public event, and the penalty of the crime, are left free. -/
structure NonIncitingWork (a : SpeechAct) : Prop where
  isPublic : a.isPublic = true
  notMusic : a.isMusic = false
  cultural : a.hasCulturalPurpose = true
  notJournalism : a.isJournalism = false
  praises : a.praisesCrime = true
  noVicio : a.vicio = .notMentioned
  noAllusion : a.alludesToCriminalGroup = false
  noIncitement : a.incitement = .noIncitement
  notCommitted : a.crimeCommitted = false

/-- Codes that punish *apología* and omit the three guards: definition, direct incitement and
    cultural exemption. -/
def lacksAllGuards (j : Jurisdiction) : Bool :=
  hasStandaloneApologia j && !(rule j).definesApologia && !(rule j).requiresDirectIncitement &&
    !(rule j).hasCulturalSafeHarbor

def exposedCodes : List Jurisdiction :=
  [ .federal, .bajaCalifornia, .chiapas, .durango, .estadoDeMexico, .jalisco, .michoacan, .morelos
  , .nayarit, .nuevoLeon, .oaxaca, .puebla, .queretaro, .sanLuisPotosi, .sinaloa, .sonora, .tabasco
  , .tamaulipas, .tlaxcala, .veracruz, .zacatecas ]

/-- **No direct incitement, no crime under the incitement standard.** For every act, not only
    literary ones, and in every code. This is the content of the standard as defined above. -/
theorem no_crime_without_direct_incitement (a : SpeechAct) (h : a.incitement ≠ .direct)
    (j : Jurisdiction) : decideAct a j .incitementStandard = .noCrime := by
  simp [decideAct, h]

/--
**When the printed text reaches a work that incites nobody.**
Exactly in the codes that omit the three guards, Jalisco among them. AI 48/2026 does not change it,
because it struck the words on "vicio" and left "haga apología de éste" in place.
-/
theorem literal_liability_iff_no_guards (a : SpeechAct) (h : NonIncitingWork a) (j : Jurisdiction) :
    ((decideAct a j .printedText).liable = true ↔ lacksAllGuards j = true) ∧
    ((decideAct a j .afterScjn48).liable = true ↔ lacksAllGuards j = true) := by
  obtain ⟨h1, h2, h3, h4, h5, h6, h7, h8, h9⟩ := h
  cases j <;>
    simp [decideAct, byText, sanction, incites, Outcome.liable, lacksAllGuards,
      hasStandaloneApologia, rule, h1, h2, h3, h4, h5, h6, h7, h8, h9] <;>
    (cases a.atPublicShow <;> simp)

/--
**Exact set where the two readings diverge.**
For any such work the printed text and the incitement standard give different answers on liability
in 21 codes and the same answer in the other 12.
-/
theorem divergence_set (a : SpeechAct) (h : NonIncitingWork a) :
    (codesWhere fun j => (decideAct a j .printedText).liable !=
      (decideAct a j .incitementStandard).liable) = exposedCodes ∧
    exposedCodes = codesWhere lacksAllGuards ∧ exposedCodes.length = 21 ∧
    Jurisdiction.jalisco ∈ exposedCodes := by
  refine ⟨?_, by decide, by decide, by decide⟩
  have key : ∀ j, ((decideAct a j .printedText).liable !=
      (decideAct a j .incitementStandard).liable) = lacksAllGuards j := by
    intro j
    rw [no_crime_without_direct_incitement a (by simp [h.noIncitement]) j]
    have := (literal_liability_iff_no_guards a h j).1
    cases hl : (decideAct a j .printedText).liable <;> cases hg : lacksAllGuards j <;>
      simp_all [Outcome.liable]
  simp only [key]
  decide

/-- **The 33 codes in four groups for that work.** 10 do not punish praise of a crime, 2 punish it
    with a guard that saves the work, 3 reach it without prison and 18 reach it with prison. -/
theorem four_groups_partition :
    (codesWhere fun j => !hasStandaloneApologia j).length = 10 ∧
    (codesWhere fun j => hasStandaloneApologia j && !lacksAllGuards j) =
      [.aguascalientes, .campeche] ∧
    (codesWhere fun j => lacksAllGuards j && !hasPrisonPenalty j) = [.federal, .sonora, .tabasco] ∧
    (codesWhere fun j => lacksAllGuards j && hasPrisonPenalty j).length = 18 ∧
    10 + 2 + 3 + 18 = 33 := by
  decide

/-- **Showing a crime is not praising it.** A work that neither praises, incites nor touches "vicio"
    or a criminal group is outside every code, also under the printed text. What remains is who
    decides that a story "praises", and 21 codes give no test for it. -/
theorem depiction_alone_is_never_reached (a : SpeechAct) (j : Jurisdiction)
    (f : ConstitutionalFilter) (h1 : a.praisesCrime = false)
    (h2 : a.incitement = .noIncitement) (h3 : a.vicio = .notMentioned)
    (h4 : a.alludesToCriminalGroup = false) : (decideAct a j f).liable = false := by
  cases f <;> cases j <;>
    simp [decideAct, byText, incites, rule, h1, h2, h3, h4, Outcome.liable] <;>
    (cases a.isJournalism <;> simp)

/-- A public call, by information spread at a public show, to commit a concrete serious crime. -/
def directCall : SpeechAct :=
  { isPublic := true, atPublicShow := true, isInformation := true, praisesCrime := true
    incitement := .direct, incitesSeriousCrime := true, crimeMin := years 20, crimeMax := years 40 }

/-- **The standard does not acquit everybody.** A direct public call to commit a serious crime is
    punished under the incitement standard in the 26 codes that have a rule. In the other 7 there is
    no general offence to apply. -/
theorem direct_incitement_stays_punishable :
    (codesWhere fun j => (decideAct directCall j .incitementStandard).liable) =
      (codesWhere fun j => !hasNeither j) ∧
    (codesWhere fun j => (decideAct directCall j .incitementStandard).liable).length = 26 := by
  decide

/-! ## 4. The same work across the codes -/

/-- A novel read aloud at a public literary event. It is read as praising a homicide, incites
    nobody, and no homicide was committed. Penalty of homicide: Morelos Art. 106, 20 to 40 years. -/
def novelAtReading : SpeechAct :=
  { isPublic := true, atPublicShow := true, hasCulturalPurpose := true, praisesCrime := true
    crimeMin := years 20, crimeMax := years 40 }

/-- The same novel, only printed. -/
def novelInPrint : SpeechAct := { novelAtReading with atPublicShow := false }

/--
**Same novel, different country.**
Under the text left after AI 48/2026: no crime in Ciudad de México, Campeche and Coahuila; exempt in
Aguascalientes; 10 to 180 days of community work in the federal code; semi-liberty in Tabasco; 3 to
6 months of prison in Durango; 6 to 12 in Jalisco; 1 to 5 years in Nayarit; and 80 to 160 months in
Morelos, where the penalty is a third of that of the crime.
-/
theorem same_novel_across_codes :
    let out (j : Jurisdiction) := decideAct novelAtReading j .afterScjn48
    NonIncitingWork novelAtReading ∧
    out .ciudadDeMexico = .noCrime ∧ out .campeche = .noCrime ∧ out .coahuila = .noCrime ∧
    out .aguascalientes = .exempt ∧
    out .federal = .punished (.communityWork 10 180) ∧
    out .tabasco = .punished (.semiLiberty (months 4) (months 12)) ∧
    out .durango = .punished (.prison (months 3) (months 6)) ∧
    out .jalisco = .punished (.prison (months 6) (months 12)) ∧
    out .nayarit = .punished (.prison (years 1) (years 5)) ∧
    out .morelos = .punished (.prison (months 80) (months 160)) := by
  refine ⟨⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩, ?_⟩
  decide

/-- **Aguascalientes reaches only public shows.** The novel that is only printed is outside
    Art. 178 E, and the one read at a public event is exempt for its cultural purpose. If the same
    reading calls directly to commit a crime, the exemption is lost. -/
theorem aguascalientes_book_and_reading :
    decideAct novelInPrint .aguascalientes .printedText = .noCrime ∧
    decideAct novelAtReading .aguascalientes .printedText = .exempt ∧
    decideAct { novelAtReading with incitement := .direct } .aguascalientes .printedText =
      .punished (.prison (months 6) (months 12)) := by
  decide

/-! ## 5. Defects confirmed in the text -/

/-- A public work that praises a "vicio" and no crime. -/
def praiseOfVicio : SpeechAct :=
  { isPublic := true, hasCulturalPurpose := true, vicio := .praised }

/--
**"Algún vicio", without a definition.**
The federal code and 17 states punish it (Baja California Sur writes "conductas viciosas") and none
says what it covers. A work that praises a "vicio" and no crime is reached by 16 texts, and by 15
after AI 48/2026 struck "o de algún tipo de vicio" from Jalisco Art. 142. The two codes that print
it and do not reach the work are Campeche, whose definition speaks only of crimes, and Baja
California Sur, which asks for provoking or recommending. Under the incitement standard no code
reaches it.
-/
theorem vicio_reaches_lawful_conduct :
    (codesWhere fun j => (decideAct praiseOfVicio j .printedText).liable).length = 16 ∧
    (codesWhere fun j => (decideAct praiseOfVicio j .afterScjn48).liable).length = 15 ∧
    (codesWhere fun j => (decideAct praiseOfVicio j .printedText).liable !=
      (decideAct praiseOfVicio j .afterScjn48).liable) = [.jalisco] ∧
    (codesWhere fun j => (rule j).punishesUndefinedVicio &&
      !(decideAct praiseOfVicio j .printedText).liable) = [.bajaCaliforniaSur, .campeche] ∧
    (codesWhere fun j => (decideAct praiseOfVicio j .incitementStandard).liable) = [] := by
  decide

/-- The novel turned into a song performed at a public event, with a critical purpose or without. -/
def songAtEvent (critical : Bool) (crimeMin crimeMax : Nat) : SpeechAct :=
  { isPublic := true, atPublicShow := true, isMusic := true, hasCulturalPurpose := true
    hasCriticalPurpose := critical, praisesCrime := true
    crimeMin := crimeMin, crimeMax := crimeMax }

/--
**Morelos: the book is worse off than the song.**
Art. 246 BIS caps performed music at public events at 6 to 12 months and excludes an informative,
journalistic, critical or social denunciation purpose. Art. 246, for everything else, has neither.
1. For any crime, a critical song is exempt and the same critical work outside music is punished.
2. The maximum of the book exceeds the cap of the song exactly when the maximum of the crime exceeds
   36 months. For homicide it is 160 months against 12. For theft of the lowest value (Art. 174
   fr. I, 6 to 12 months) it is 4 months, below the song.

The exemption of Art. 246 BIS does not name cultural or artistic purposes.
-/
theorem morelos_book_worse_than_song :
    (∀ lo hi : Nat,
      decideAct (songAtEvent true lo hi) .morelos .afterScjn48 = .exempt ∧
      decideAct { songAtEvent true lo hi with isMusic := false } .morelos .afterScjn48 =
        .punished (.prison (lo / 3) (hi / 3)) ∧
      decideAct (songAtEvent false lo hi) .morelos .afterScjn48 =
        .punished (.prison (months 6) (years 1))) ∧
    (∀ m : Nat, years 1 < months m / 3 ↔ 36 < m) ∧
    months 160 = years 40 / 3 ∧ months 4 = months 12 / 3 := by
  refine ⟨?_, ?_, by decide, by decide⟩
  · intro lo hi
    refine ⟨?_, ?_, ?_⟩ <;>
      simp [decideAct, byText, songAtEvent, sanction, incites, rule, morelosMusicRule]
  · intro m
    simp only [years, months]
    omega

/-- Praise of a crime in private, without incitement. -/
def privatePraise : SpeechAct := { isPublic := false, praisesCrime := true }

/--
**Chiapas names private speech.**
Art. 378 Bis punishes who "por cualquier medio de manera pública o privada" incites or makes
*apología*. With publicity required wherever the other texts mention it, Chiapas is the only code
that reaches praise in private.
-/
theorem chiapas_reaches_private_speech :
    (codesWhere fun j => (decideAct privatePraise j .printedText).liable) = [.chiapas] ∧
    decideAct privatePraise .chiapas .printedText = .punished (.prison (months 6) (years 3)) ∧
    decideAct privatePraise .chiapas .incitementStandard = .noCrime := by
  decide

/--
**Where "públicamente" is written.**
In 15 codes the word follows "provoque" or "induzca", and *apología* comes later without it ("Al que
provoque públicamente a cometer un delito, o haga la apología de éste"). In 6 it opens the sentence
and covers both. Aguascalientes requires "difusión pública" and Chiapas adds private speech. The
model requires publicity in the 15 codes; read word by word, they do not ask for it.
-/
theorem publicidad_not_written_on_apologia_in_15_codes :
    (codesWhere fun j => (rule j).publicidadOnlyOnProvocar).length = 15 ∧
    (codesWhere fun j => hasStandaloneApologia j && !(rule j).publicidadOnlyOnProvocar &&
      !(rule j).coversPrivateSpeech && !(rule j).onlyAtPublicShows) =
      [.campeche, .morelos, .puebla, .queretaro, .tabasco, .veracruz] := by
  decide

/-- What did take place, for the condition of Chiapas Art. 378 Bis. -/
structure ChiapasFacts where
  violence : Bool
  crime : Bool
  apologia : Bool
  vicio : Bool
  deriving Repr, DecidableEq

/-- "si la violencia, el delito, la apología de éste o algún vicio no se ejecutare", if none of the
    four took place. -/
def chiapasNoneOccurred (f : ChiapasFacts) : Bool :=
  !f.violence && !f.crime && !f.apologia && !f.vicio

/-- The same words, if at least one of the four did not take place. -/
def chiapasSomeMissing (f : ChiapasFacts) : Bool :=
  !f.violence || !f.crime || !f.apologia || !f.vicio

/--
**Chiapas: the penalty for *apología* depends on the *apología* not taking place.**
Read as "none of the four", the condition never holds for someone who did make it, so the 6 months
to 3 years never apply to completed *apología*. Read as "at least one is missing", it holds unless
the violence, the crime and the "vicio" all took place. The model uses the second reading.
-/
theorem chiapas_condition_defeats_itself :
    (∀ f : ChiapasFacts, f.apologia = true → chiapasNoneOccurred f = false) ∧
    (∀ f : ChiapasFacts, f.apologia = true →
      (chiapasSomeMissing f = false ↔ f.violence = true ∧ f.crime = true ∧ f.vicio = true)) := by
  constructor <;> intro ⟨v, c, a, w⟩ h <;> cases v <;> cases c <;> cases a <;> cases w <;> simp_all
    [chiapasNoneOccurred, chiapasSomeMissing]

/-- Two punctuations of Nayarit Art. 238. -/
inductive NayaritReading where
  /-- As printed: "[...] multa de diez a cincuenta días. Si el delito no se ejecutare en caso
      contrario, se aplicará al provocador la sanción anterior, sin perjuicio de la que corresponda
      por su participación en el delito cometido." -/
  | printed
  /-- As in the other codes: "[...] si el delito no se ejecutare. En caso contrario, [...]". -/
  | repaired
  deriving Repr, DecidableEq

/-- Whether the penalty for taking part in "el delito cometido" is added. -/
def nayaritAddsParticipation : NayaritReading → (crimeCommitted : Bool) → Bool
  | .printed, committed => !committed
  | .repaired, committed => committed

/--
**Nayarit: the full stop is in the wrong place.**
As printed, the penalty for taking part in "el delito cometido" is added when the crime was not
committed, and not mentioned when it was. The two punctuations give opposite answers in both cases.
The 1 to 5 years do not depend on it: they apply whether or not the crime is committed.
-/
theorem nayarit_misplaced_full_stop :
    (∀ c : Bool, nayaritAddsParticipation .printed c ≠ nayaritAddsParticipation .repaired c) ∧
    nayaritAddsParticipation .printed false = true ∧
    (∀ c : Bool, decideAct { novelInPrint with crimeCommitted := c } .nayarit .printedText =
      .punished (.prison (years 1) (years 5))) := by
  decide

/--
**If someone else commits the crime, most texts stop punishing the author who did not incite it.**
In 18 codes the penalty is stated for the case that the crime is not committed; for the opposite
case they refer to the share of the "provocador" or instigator, or say nothing. For a work that
incites nobody, 16 of the 21 exposed codes then state no penalty, Jalisco among them. The penalty
stays in Morelos, Nayarit, Querétaro, Tabasco and Veracruz.
-/
theorem crime_committed_leaves_five_codes :
    let a : SpeechAct := { novelInPrint with crimeCommitted := true }
    (codesWhere fun j => (rule j).onlyIfCrimeNotCommitted).length = 18 ∧
    (codesWhere fun j => (decideAct a j .afterScjn48).liable) =
      [.morelos, .nayarit, .queretaro, .tabasco, .veracruz] ∧
    (codesWhere fun j => decideAct a j .afterScjn48 == .noPenaltyStated).length = 16 ∧
    decideAct a .jalisco .afterScjn48 = .noPenaltyStated := by
  decide

/--
**Michoacán punishes an allusion.**
Art. 163 quinquies, second paragraph, gives 3 to 6 months to who by "cualquier otro medio u objeto
haga alusión o promoción de grupos delictivos". A novel that only mentions a criminal group, without
praise or incitement, is reached there and in no other code. Art. 163 Sexies exempts journalism, not
literature.
-/
theorem michoacan_punishes_allusion :
    let a : SpeechAct :=
      { isPublic := true, hasCulturalPurpose := true, alludesToCriminalGroup := true }
    (codesWhere fun j => (decideAct a j .printedText).liable) = [.michoacan] ∧
    decideAct a .michoacan .printedText = .punished (.prison (months 3) (months 6)) ∧
    decideAct { a with isJournalism := true } .michoacan .printedText = .exempt := by
  decide

/-- **Baja California Sur punishes indirect incitement and not praise.** Art. 176 is titled
    *Apología*, but its text reaches who incites "en forma directa o indirecta". Praise alone is
    outside it. Indirect incitement gets 6 months to 3 years there, and nothing under the incitement
    standard. -/
theorem baja_california_sur_title_and_text :
    decideAct novelAtReading .bajaCaliforniaSur .printedText = .noCrime ∧
    decideAct { novelAtReading with incitement := .indirect } .bajaCaliforniaSur .printedText =
      .punished (.prison (months 6) (years 3)) ∧
    decideAct { novelAtReading with incitement := .indirect }
      .bajaCaliforniaSur .incitementStandard = .noCrime := by
  decide

end MxLaw.ApologiaDelito33
