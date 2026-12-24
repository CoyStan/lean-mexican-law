import MxLaw.Basic
import MxLaw.Gen.L_ley_de_instituciones_de_seguros_y_de_fianzas
import MxLaw.Gen.L_ley_de_proteccion_y_defensa_al_usuario_de_servicios_financieros
import MxLaw.Gen.L_ley_sobre_el_contrato_de_seguro

/-!
# MxLaw.Sgmm2026: medical-expense insurance decree (DOF 2026-12-23, nota 5808800)

Structural and temporal formalization of the "Decreto por el que se reforman, adicionan y derogan
diversas disposiciones de la Ley Federal de Protección al Consumidor; la Ley sobre el Contrato de
Seguro; la Ley de Instituciones de Seguros y de Fianzas; la Ley de Protección y Defensa al Usuario
de Servicios Financieros, y la Ley General de Salud", as published in the *Diario Oficial de la
Federación* on 2026-12-23, morning edition.

Abbreviations: LSCS (Ley sobre el Contrato de Seguro), LISF (Ley de Instituciones de Seguros y de
Fianzas), LPDUSF (Ley de Protección y Defensa al Usuario de Servicios Financieros), LGS (Ley
General de Salud), CNSF (Comisión Nacional de Seguros y Fianzas).

## Sources
- Enacted text: `reviews/dof_2026_12/nota_5808800.txt` (hash pinned below), extracted from
  `https://dof.gob.mx/nota_detalle.php?codigo=5808800&fecha=23/12/2026` and compared line by line
  with the PDF of the morning edition (`reviews/dof_2026_12/sources_manifest.json`).
- Text before the reform: the `MxLaw.Gen` modules (LISF and LPDUSF edition 2025-11-14, LSCS edition
  2013-04-04), which do not yet consolidate this decree.
- Verbatim quotes with SHA-256: `reviews/sgmm_2026_audit.json`.

## What is proved
1. LPDUSF Art. 94 fr. XV Bis cites LISF Art. 200 fr. VI inciso c). That inciso EXISTS in the
   decree, which creates it; it does not exist in the edition before the reform. The target is not
   missing. The apparent mismatch is one of subject: inciso c) is a duty to inform about care in and
   out of network, while fr. XV Bis lists three other conducts.
2. LISF Art. 201 fr. II is reprinted without the paragraph on the `dictamen jurídico` and without
   an ellipsis, while fr. III, left unchanged, still requires the signature of whoever signed it.
3. The Transitorios as a function of the calendar date, of the date on which the secondary rules
   enter into force, and of two open questions on their scope.

Where the text admits two readings, both are defined and the theorem states where they diverge.

## Disclaimer
This module documents the structure of the published text. It is not legal, insurance or compliance
advice, it does not state how a court or authority will read these provisions, and it is not an
official determination of *vigencia*.
-/

namespace MxLaw.Sgmm2026

/-! ## 1. Source pins -/

def dofCodNota : Nat := 5808800
def dofPublicationDate : String := "2026-12-23"
def dofUrl : String := "https://dof.gob.mx/nota_detalle.php?codigo=5808800&fecha=23/12/2026"
/-- SHA-256 of the normalized decree text in `reviews/dof_2026_12/nota_5808800.txt`. -/
def dofTextSha256 : String := "2bb1ec6ff854f68b9f46d4b93eb550137752dbb259f846bf1798343328cf0e21"

private def lisf : Law := MxLaw.Gen.L_ley_de_instituciones_de_seguros_y_de_fianzas.law
private def lpdusf : Law :=
  MxLaw.Gen.L_ley_de_proteccion_y_defensa_al_usuario_de_servicios_financieros.law
private def lscs : Law := MxLaw.Gen.L_ley_sobre_el_contrato_de_seguro.law

def incisosOf (l : Law) (key : String) : Option (List String) :=
  (l.articles.find? (·.key == key)).map (·.incisos)

def fraccionesOf (l : Law) (key : String) : Option (List String) :=
  (l.articles.find? (·.key == key)).map (·.fracciones)

/-! ## 2. LPDUSF Art. 94 fr. XV Bis and its reference to LISF Art. 200 fr. VI inciso c) -/

/-- Subject of each inciso of LISF Art. 200 fr. VI, in the order printed by the decree. -/
inductive NetworkDuty where
  | noticeOfNetworkChanges
  | plansOutsideNetwork
  | disclosureInAndOutOfNetwork
  | contractStatesFreeChoiceTimesAndCommission
  | portabilityMechanisms
  | optionsForInsuredAged60
  | voluntaryPreventionPrograms
  deriving Repr, DecidableEq

/-- LISF Art. 200 fr. VI as published in nota 5808800 (Artículo Tercero of the decree). -/
def art200FrVI : List (String × NetworkDuty) :=
  [ ("a", .noticeOfNetworkChanges)
  , ("b", .plansOutsideNetwork)
  , ("c", .disclosureInAndOutOfNetwork)
  , ("d", .contractStatesFreeChoiceTimesAndCommission)
  , ("e", .portabilityMechanisms)
  , ("f", .optionsForInsuredAged60)
  , ("g", .voluntaryPreventionPrograms) ]

/-- Inciso cited by LPDUSF Art. 94 fr. XV Bis: "el inciso c) fracción VI del artículo 200". -/
def xvBisCitedInciso : String := "c"

/--
**The cited inciso exists, and it is a disclosure duty.**
In the LISF edition before the reform (2025-11-14) Art. 200 has only incisos a) and b), so a check
against that edition reports inciso c) as absent. The decree itself prints incisos a) to g), and the
reference of fr. XV Bis resolves to the duty to inform about care in and out of network. LPDUSF
Art. 94 had no fr. XV Bis before the decree.
-/
theorem lisf200_VI_inciso_c_absent_before_and_present_in_decree :
    lisf.edition = "2025-11-14" ∧
    incisosOf lisf "200" = some ["a", "b"] ∧
    (art200FrVI.map (·.1)) = ["a", "b", "c", "d", "e", "f", "g"] ∧
    art200FrVI.lookup xvBisCitedInciso = some .disclosureInAndOutOfNetwork ∧
    (fraccionesOf lpdusf "94").map (·.contains "XV BIS") = some false := by
  decide +kernel

/-- The three conducts listed by LPDUSF Art. 94 fr. XV Bis. -/
inductive XvBisConduct where
  | unilateralCoverageChange          -- "cambios unilaterales de cobertura"
  | premiumAdjustmentWithoutBasis     -- "ajustes de primas sin justificación técnica"
  | cancellationOutsideContract       -- "cancelaciones no previstas en la documentación contractual"
  deriving Repr, DecidableEq

structure XvBisFacts where
  duringContract : Bool               -- "durante la vigencia del contrato"
  /-- Did not give, clearly and beforehand, some disclosure of inciso c): differences between care in
      and out of network, applicable fee schedules (*tabuladores*), possible costs to the insured. -/
  breachesIncisoC : Bool
  conducts : List XvBisConduct
  deriving Repr, DecidableEq

/-- Literal reading: "contraviniendo lo dispuesto en el inciso c)" is an element of the infraction,
    joined to the conduct. -/
def xvBisLiteral (f : XvBisFacts) : Prop :=
  f.duringContract = true ∧ f.breachesIncisoC = true ∧ f.conducts ≠ []

/-- Alternative reading: the citation is a drafting slip and the listed conduct is enough. -/
def xvBisConductOnly (f : XvBisFacts) : Prop :=
  f.duringContract = true ∧ f.conducts ≠ []

/-- LISF Art. 485 fr. IV inciso t) punishes, among others, breach of "200, fracción VI, incisos c)". -/
def lisf485IVtByIncisoC (f : XvBisFacts) : Prop := f.breachesIncisoC = true

/--
**Effect of the mismatched reference on the scope of fr. XV Bis.**
1. For each of the three conducts there are facts, with every disclosure duly given, that the
   conduct-only reading punishes and the literal reading does not.
2. The two readings diverge exactly on the facts where inciso c) was respected.
3. Under the literal reading, every fr. XV Bis infraction also meets the description of LISF
   Art. 485 fr. IV inciso t), since both need the breach of inciso c).

The theorem does not decide which reading is correct.
-/
theorem xvbis_readings_diverge_exactly_when_inciso_c_is_respected :
    (∀ c : XvBisConduct, ∃ f : XvBisFacts,
      f.conducts = [c] ∧ f.breachesIncisoC = false ∧ xvBisConductOnly f ∧ ¬ xvBisLiteral f) ∧
    (∀ f : XvBisFacts, xvBisConductOnly f →
      (¬ xvBisLiteral f ↔ f.breachesIncisoC = false)) ∧
    (∀ f : XvBisFacts, xvBisLiteral f → xvBisConductOnly f ∧ lisf485IVtByIncisoC f) := by
  refine ⟨?_, ?_, ?_⟩
  · intro c
    refine ⟨⟨true, false, [c]⟩, rfl, rfl, ⟨rfl, by simp⟩, ?_⟩
    intro h
    exact Bool.false_ne_true h.2.1
  · intro f ⟨hd, hc⟩
    constructor
    · intro hn
      cases hb : f.breachesIncisoC with
      | false => rfl
      | true => exact absurd ⟨hd, hb, hc⟩ hn
    · intro hb h
      exact Bool.false_ne_true (hb ▸ h.2.1)
  · intro f ⟨hd, hb, hc⟩
    exact ⟨⟨hd, hc⟩, hb⟩

/-- Fine band in UMA. -/
structure UmaBand where
  minUma : Nat
  maxUma : Nat
  deriving Repr, DecidableEq

def lpdusf94XvBisBand : UmaBand := ⟨1000, 5000⟩
def lpdusf94XvTerBand : UmaBand := ⟨22000, 110000⟩
def lisf485IVBand : UmaBand := ⟨40000, 150000⟩

/-- The two bands that touch inciso c) do not overlap: the LISF floor is eight times the LPDUSF
    ceiling. -/
theorem inciso_c_two_disjoint_fine_bands :
    lpdusf94XvBisBand.maxUma < lisf485IVBand.minUma ∧
    lisf485IVBand.minUma = 8 * lpdusf94XvBisBand.maxUma ∧
    ∀ uma : Nat, ¬ ((lpdusf94XvBisBand.minUma ≤ uma ∧ uma ≤ lpdusf94XvBisBand.maxUma) ∧
      (lisf485IVBand.minUma ≤ uma ∧ uma ≤ lisf485IVBand.maxUma)) := by
  refine ⟨by decide, by decide, ?_⟩
  intro uma ⟨⟨_, h1⟩, ⟨h2, _⟩⟩
  have h3 : lpdusf94XvBisBand.maxUma < lisf485IVBand.minUma := by decide
  omega

/-! ## 3. LISF Art. 201: the legal opinion leaves fr. II and stays cited in fr. III -/

/-- Content units of LISF Art. 201 fr. I (closing paragraph) and fr. II. -/
inductive Art201Text where
  | notaTecnicaSignedByActuary          -- fr. I, closing paragraph
  | documentationMadeOfContracts        -- fr. II, first paragraph
  | documentationInLegibleSpanish       -- fr. II, first paragraph before; inciso b) after
  | portabilityRulesInDocumentation     -- fr. II, inciso a), new
  | dictamenJuridico                    -- fr. II, second paragraph before the decree
  deriving Repr, DecidableEq

/-- One printed element of a reform decree: new text, or "..." standing for text kept as it was. -/
inductive Printed where
  | text (t : Art201Text)
  | ellipsis
  deriving Repr, DecidableEq

/-- Reading a reform decree: "..." keeps the remaining earlier text, and what is neither printed nor
    covered by "..." is gone. -/
def applyPrinted (kept : List Art201Text) (printed : List Printed) : List Art201Text :=
  printed.flatMap fun
    | .text t => [t]
    | .ellipsis => kept

def frIClosingBefore : List Art201Text := [.notaTecnicaSignedByActuary]
def frIIBefore : List Art201Text :=
  [.documentationMadeOfContracts, .documentationInLegibleSpanish, .dictamenJuridico]

/-- Fr. I closes with "..." after inciso k) in nota 5808800. -/
def frIClosingPrinted : List Printed := [.ellipsis]
/-- Fr. II goes from inciso b) ("..., y") straight to "III. ...", with no "..." of its own. -/
def frIIPrinted : List Printed :=
  [ .text .documentationMadeOfContracts
  , .text .portabilityRulesInDocumentation
  , .text .documentationInLegibleSpanish ]

inductive OmissionReading where
  | printedTextControls            -- the paragraph was removed with the rest of the old fr. II
  | omittedParagraphSurvives       -- the omission is a slip and the old paragraph is still law
  deriving Repr, DecidableEq

def frIIAfter : OmissionReading → List Art201Text
  | .printedTextControls => applyPrinted frIIBefore frIIPrinted
  | .omittedParagraphSurvives => applyPrinted frIIBefore frIIPrinted ++ [.dictamenJuridico]

/-- Fr. III ("III. ...", unchanged) asks for the signature of "quien haya suscrito el dictamen
    jurídico [...] conforme a lo dispuesto en la fracción II". It has a referent only if fr. II still
    contains that opinion. -/
def frIIICitationResolves (frII : List Art201Text) : Bool := frII.contains .dictamenJuridico

/--
**LISF Art. 201 fr. III keeps citing a legal opinion that the printed fr. II no longer contains.**
Before the decree the citation resolves. In the printed text it does not, although fr. I, printed
with "...", keeps its own closing paragraph. If the omission is read as a slip, the citation
resolves again. The reference is thus broken under exactly one of the two readings.

The theorem does not weigh them. For removal: the enacting clause reforms "la fracción II del
artículo 201" as a whole, while in the same sentence it says "el primer párrafo de la fracción I del
artículo 96" when only a paragraph changes. For survival: the clause has a list of repealed text
("se derogan"), and this paragraph is not in it.
-/
theorem lisf201_III_cites_opinion_missing_from_printed_II :
    fraccionesOf lisf "201" = some ["I", "II", "III"] ∧
    frIIICitationResolves frIIBefore = true ∧
    applyPrinted frIClosingBefore frIClosingPrinted = frIClosingBefore ∧
    (∀ r : OmissionReading,
      frIIICitationResolves (frIIAfter r) = false ↔ r = .printedTextControls) := by
  refine ⟨by decide +kernel, by decide, by decide, ?_⟩
  intro r
  cases r <;> decide

/-! ## 4. Transitorios Primero, Segundo, Cuarto and Séptimo as a function of the date -/

def isLeap (y : Nat) : Bool := (y % 4 == 0 && y % 100 != 0) || y % 400 == 0

def daysBeforeMonth : Nat → Nat
  | 2 => 31 | 3 => 59 | 4 => 90 | 5 => 120 | 6 => 151 | 7 => 181
  | 8 => 212 | 9 => 243 | 10 => 273 | 11 => 304 | 12 => 334 | _ => 0

/-- Proleptic Gregorian ordinal (`0001-01-01 = 1`), the same convention as
    `MxLaw.ReglamentosBrechas.snapshotDay`. -/
def ordinal (y m d : Nat) : Nat :=
  365 * (y - 1) + (y - 1) / 4 - (y - 1) / 100 + (y - 1) / 400 +
    daysBeforeMonth m + (if m > 2 && isLeap y then 1 else 0) + d

def publicationDay : Nat := ordinal 2026 12 23
/-- Primero: "entrará en vigor el día siguiente al de su publicación". -/
def generalStart : Nat := publicationDay + 1
/-- Séptimo: "a los ciento ochenta días naturales siguientes a la publicación", taken as the 180th
    day itself (2027-06-21). If the 180 days had to elapse in full, it would be one day later. -/
def septimoStart : Nat := publicationDay + 180
/-- Segundo: last day of "dentro de los ciento ochenta días naturales siguientes a la entrada en
    vigor". It is a deadline for the CNSF, not a date on which anything enters into force. -/
def cnsfDeadline : Nat := generalStart + 180

theorem transitorios_calendar_dates :
    generalStart = ordinal 2026 12 24 ∧
    septimoStart = ordinal 2027 6 21 ∧
    cnsfDeadline = ordinal 2027 6 22 ∧
    publicationDay < generalStart ∧ generalStart < septimoStart ∧
    septimoStart < cnsfDeadline := by
  decide

/-- Provisions of the decree classified in this module. -/
inductive Provision where
  | lisf200VIa_networkNotice           -- notice of network changes within 10 calendar days
  | lisf294XXII_coercionBan            -- no coercion on the choice of physician or hospital
  | lpdusf68Bis1_opinionIn30Days       -- opinion of the CONDUSEF within 30 business days
  | lpdusf94XVBis_fine                 -- fine examined in section 2
  | lgs43Bis_dailyStatement            -- itemized daily statement of private hospitals
  | lscs203Quater_seniorityKept        -- closing paragraph: seniority and waiting periods
  | lisf200VIe_seniorityRecognized     -- second sentence of inciso e)
  | lisf208Bis_homogeneousDefinitions  -- insurers use the CNSF definitions
  | lisf208Quater_seniorPremiumFund    -- individual fund for premiums after age 60
  | lisf208Quinquies_products60Plus    -- products for persons aged 60 or more
  | lpdusf50Ter_urgencyChannel
  | lpdusf94XVTer_fine
  | lpdusfTituloNoveno_urgencyProcedure
  deriving Repr, DecidableEq

inductive Gate where
  | ownText          -- its text does not refer its terms to general rules of the CNSF
  | secondaryRules   -- its terms, or its adaptation period, depend on secondary rules
  | septimo          -- listed in Transitorio Séptimo
  deriving Repr, DecidableEq

/-- Classification by the words of each provision. It is an input of the model, not a result. -/
def gate : Provision → Gate
  | .lisf200VIa_networkNotice | .lisf294XXII_coercionBan | .lpdusf68Bis1_opinionIn30Days
  | .lpdusf94XVBis_fine | .lgs43Bis_dailyStatement => .ownText
  | .lscs203Quater_seniorityKept | .lisf200VIe_seniorityRecognized
  | .lisf208Bis_homogeneousDefinitions | .lisf208Quater_seniorPremiumFund
  | .lisf208Quinquies_products60Plus => .secondaryRules
  | .lpdusf50Ter_urgencyChannel | .lpdusf94XVTer_fine
  | .lpdusfTituloNoveno_urgencyProcedure => .septimo

/-- Duties of insurers or private hospitals that need contracts, systems, vouchers or internal
    procedures, the matters named by Transitorio Cuarto. -/
def needsAdaptation : Provision → Bool
  | .lisf200VIa_networkNotice | .lisf294XXII_coercionBan | .lgs43Bis_dailyStatement => true
  | _ => false

def aboutSeniority : Provision → Bool
  | .lscs203Quater_seniorityKept | .lisf200VIe_seniorityRecognized => true
  | _ => false

/--
Two questions that the text leaves open.
- `cuartoIsGeneral`: Transitorio Cuarto gives "las instituciones de seguros, hospitales privados y
  demás sujetos obligados" 180 days counted from "las disposiciones secundarias que correspondan",
  and Transitorio Séptimo calls it "plazo general de adecuación". If `true`, it also reaches duties
  whose own text cites no secondary rule. If `false`, it reaches only those that do.
- `seniorityBindsAlready`: LSCS Art. 203 Quater says that changing insurer "no implicará, por sí
  misma, la pérdida de antigüedad", "en los términos de las disposiciones de carácter general". If
  `true`, that bar binds from the entry into force of the decree. If `false`, it waits for the rules.
-/
structure Readings where
  cuartoIsGeneral : Bool
  seniorityBindsAlready : Bool
  deriving Repr, DecidableEq

def gateUnder (r : Readings) (p : Provision) : Gate :=
  match gate p with
  | .ownText => if r.cuartoIsGeneral && needsAdaptation p then .secondaryRules else .ownText
  | .secondaryRules =>
      if r.seniorityBindsAlready && !r.cuartoIsGeneral && aboutSeniority p then .ownText
      else .secondaryRules
  | .septimo => .septimo

inductive Phase where
  | notInForce
  | awaitingRules   -- in force; the secondary rules it depends on are not
  | adaptation      -- secondary rules in force, 180-day period of Transitorio Cuarto running
  | operative       -- in force, with no secondary rule or adaptation period pending in this model
  deriving Repr, DecidableEq

/-- Transitorio Cuarto counts 180 calendar days "a partir de la entrada en vigor" of the secondary
    rules. The text does not say whether the first day counts, so both computations are kept. -/
inductive DayCount where
  | firstDayCounts
  | firstDayExcluded
  deriving Repr, DecidableEq

def lastAdaptationDay : DayCount → Nat → Nat
  | .firstDayCounts, r => r + 179
  | .firstDayExcluded, r => r + 180

/-- Phase of a provision on day `d`. `rules` is the day on which the secondary rules it depends on
    enter into force, or `none` while they have not. -/
def phase (r : Readings) (c : DayCount) (rules : Option Nat) (d : Nat) (p : Provision) : Phase :=
  match gateUnder r p with
  | .ownText => if d < generalStart then .notInForce else .operative
  | .septimo => if d < septimoStart then .notInForce else .operative
  | .secondaryRules =>
    if d < generalStart then .notInForce
    else match rules with
      | none => .awaitingRules
      | some day =>
        if d < day then .awaitingRules
        else if d ≤ lastAdaptationDay c day then .adaptation
        else .operative

/--
**What is in force on each date, under every reading.**
1. Before 2026-12-24 no provision is in force.
2. From 2026-12-24 every provision outside Transitorio Séptimo is in force, although it may be
   waiting for secondary rules.
3. The urgency block of Transitorio Séptimo is in force exactly from 2027-06-21, whatever the CNSF
   does.
-/
theorem provisions_in_force_by_date (r : Readings) (c : DayCount) (rules : Option Nat) (d : Nat)
    (p : Provision) :
    (d < generalStart → phase r c rules d p = .notInForce) ∧
    (gate p ≠ .septimo → (phase r c rules d p ≠ .notInForce ↔ generalStart ≤ d)) ∧
    (gate p = .septimo →
      phase r c rules d p = if septimoStart ≤ d then .operative else .notInForce) := by
  have hlt : generalStart < septimoStart := by decide
  have hsept : gateUnder r p = .septimo ↔ gate p = .septimo := by
    unfold gateUnder
    cases gate p <;> simp <;> split <;> simp
  refine ⟨?_, ?_, ?_⟩
  · intro hd
    have hd' : d < septimoStart := by omega
    unfold phase
    cases gateUnder r p <;> simp [hd, hd']
  · intro hg
    have hg' : gateUnder r p ≠ .septimo := fun h => hg (hsept.mp h)
    unfold phase
    by_cases hd : d < generalStart
    · have : ¬ generalStart ≤ d := by omega
      cases h : gateUnder r p <;> simp_all
    · have : generalStart ≤ d := by omega
      cases h : gateUnder r p <;> simp_all
      cases rules with
      | none => simp
      | some day =>
        simp only []
        repeat' split
        all_goals simp
  · intro hg
    unfold phase
    rw [hsept.mpr hg]
    by_cases hd : d < septimoStart
    · have : ¬ septimoStart ≤ d := by omega
      simp [hd, this]
    · have : septimoStart ≤ d := by omega
      simp [hd, this]

/--
**Where a provision depends on secondary rules, the gate is their entry into force, not the 180
days.** This is a consequence of the classification `gateUnder`, which is an input.
1. While the rules are not in force, the provision stays in `awaitingRules` on every date from
   2026-12-24 on, including every date after the deadline of the CNSF.
2. If the rules enter into force on day `day`, it is operative exactly after the last day of the
   Transitorio Cuarto period.
-/
theorem rule_dependent_provisions_wait_for_rules_not_for_deadline
    (r : Readings) (c : DayCount) (d : Nat) (p : Provision) (hp : gateUnder r p = .secondaryRules) :
    (generalStart ≤ d → phase r c none d p = .awaitingRules) ∧
    (∀ day : Nat, generalStart ≤ day →
      (phase r c (some day) d p = .operative ↔ lastAdaptationDay c day < d)) := by
  refine ⟨?_, ?_⟩
  · intro hd
    have : ¬ d < generalStart := by omega
    unfold phase
    simp [hp, this]
  · intro day hr
    have hlast : day ≤ lastAdaptationDay c day := by cases c <;> simp [lastAdaptationDay]
    unfold phase
    simp only [hp]
    split
    · simp; omega
    · split
      · simp; omega
      · split <;> simp <;> omega

/--
**Which provisions change with the reading.**
1. Reading Transitorio Cuarto as general changes the gate of exactly three classified provisions:
   the notice of network changes, the coercion ban and the daily hospital statement.
2. Reading the bar on losing seniority as binding already changes exactly the two on seniority.
-/
theorem provisions_that_change_with_the_reading (p : Provision) :
    (gateUnder ⟨true, false⟩ p ≠ gateUnder ⟨false, false⟩ p ↔
      (p = .lisf200VIa_networkNotice ∨ p = .lisf294XXII_coercionBan ∨
        p = .lgs43Bis_dailyStatement)) ∧
    (gateUnder ⟨false, true⟩ p ≠ gateUnder ⟨false, false⟩ p ↔
      (p = .lscs203Quater_seniorityKept ∨ p = .lisf200VIe_seniorityRecognized)) := by
  cases p <;> decide

/-- Dated witnesses for the coercion ban, the seniority rule and the urgency channel. The first five
    dates have no CNSF rules and use the narrow reading of both questions. The rest have rules that
    enter into force on the last day of the CNSF deadline. The last two show the other readings on
    2026-12-24. -/
theorem dated_witnesses_2026_12_23_to_2027_12_20 :
    let ban := Provision.lisf294XXII_coercionBan
    let seniority := Provision.lscs203Quater_seniorityKept
    let channel := Provision.lpdusf50Ter_urgencyChannel
    let noRules := phase ⟨false, false⟩ .firstDayExcluded none
    let onDeadline := fun c => phase ⟨false, false⟩ c (some cnsfDeadline)
    [ban, seniority, channel].map (noRules (ordinal 2026 12 23)) =
      [.notInForce, .notInForce, .notInForce] ∧
    [ban, seniority, channel].map (noRules (ordinal 2026 12 24)) =
      [.operative, .awaitingRules, .notInForce] ∧
    [ban, seniority, channel].map (noRules (ordinal 2027 6 20)) =
      [.operative, .awaitingRules, .notInForce] ∧
    [ban, seniority, channel].map (noRules (ordinal 2027 6 21)) =
      [.operative, .awaitingRules, .operative] ∧
    [ban, seniority, channel].map (noRules (ordinal 2027 6 23)) =
      [.operative, .awaitingRules, .operative] ∧
    onDeadline .firstDayExcluded (ordinal 2027 6 22) seniority = .adaptation ∧
    onDeadline .firstDayExcluded (ordinal 2027 12 19) seniority = .adaptation ∧
    onDeadline .firstDayExcluded (ordinal 2027 12 20) seniority = .operative ∧
    onDeadline .firstDayCounts (ordinal 2027 12 18) seniority = .adaptation ∧
    onDeadline .firstDayCounts (ordinal 2027 12 19) seniority = .operative ∧
    phase ⟨true, false⟩ .firstDayExcluded none (ordinal 2026 12 24) ban = .awaitingRules ∧
    phase ⟨false, true⟩ .firstDayExcluded none (ordinal 2026 12 24) seniority = .operative := by
  decide

/-- Subjects on which Transitorio Segundo orders the CNSF to issue rules within 180 days. -/
inductive SegundoSubject where
  | portability
  | portabilityCertificateContent
  | homogeneousDefinitions
  | commissionTransparency
  deriving Repr, DecidableEq

/-- Subject of Transitorio Segundo that names the matter of each rule-dependent provision, if any. -/
def segundoSubject : Provision → Option SegundoSubject
  | .lscs203Quater_seniorityKept | .lisf200VIe_seniorityRecognized => some .portability
  | .lisf208Bis_homogeneousDefinitions => some .homogeneousDefinitions
  | _ => none

/-- The premium fund of LISF Art. 208 Quater and the products for persons aged 60 or more of
    Art. 208 Quinquies depend on CNSF rules, but Transitorio Segundo does not name them. Two points
    stay open: whether the seniority and fund portability parts of those rules (208 Quinquies fr. IV,
    208 Quater fr. IV) fall under "portabilidad de pólizas", and whether Transitorio Tercero, which
    orders regulatory adjustments in general terms, reaches them. -/
theorem senior_products_not_named_in_transitorio_segundo (p : Provision) :
    (gate p = .secondaryRules ∧ segundoSubject p = none) ↔
      (p = .lisf208Quater_seniorPremiumFund ∨ p = .lisf208Quinquies_products60Plus) := by
  cases p <;> decide

/-- The articles 203 Bis to 203 Quinquies (LSCS) and 208 Bis to 208 Quinquies (LISF) are additions:
    none of them exists in the editions before the decree. -/
theorem added_articles_absent_before_decree :
    (["203-bis", "203-ter", "203-quater", "203-quinquies"].all fun k =>
      !(lscs.articles.any (·.key == k))) = true ∧
    (["208-bis", "208-ter", "208-quater", "208-quinquies"].all fun k =>
      !(lisf.articles.any (·.key == k))) = true ∧
    lscs.articles.any (·.key == "203") = true ∧
    lisf.articles.any (·.key == "208") = true := by
  decide +kernel

end MxLaw.Sgmm2026
