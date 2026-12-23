/-!
# MxLaw.AmparoAuditoria: Structural & Procedural Audit of Mexico's Ley de Amparo (272 Articles)

Pure Lean 4.36.0 formalization (core Lean Prelude only, zero imports, no incomplete proofs,
kernel-checked with standard Lean axioms only) of key objective structural and procedural
inconsistencies identified in the complete 272-article audit of the *Ley de Amparo,
Reglamentaria de los Artículos 103 y 107 de la Constitución Política de los Estados Unidos
Mexicanos* (SCJN consolidated edition, 238,554 chars, 113 extracted deadlines/thresholds,
8 second-reading-verified objective findings).

## Summary of Kernel-Verified Theorems
1. `amparo_audit_counts`: exact inventory constants (`272` articles, `113` extracted
   deadlines/thresholds, `8` verified findings: `2` logical/procedural, `3` broken/misnumbered
   citations, `3` residual abolished institutions).
2. `extradition_art126_vs_art127_antinomy`: proves Art. 126 (`deOficioYDePlano`) and Art. 127 fr. I
   (`incidenteDeOficio`) assign mutually exclusive suspension procedures to the exact same act
   (`extradición`).
3. `art158_wrong_title_reference`: proves only the textual fact that Art. 158 routes suspension
   compliance to `Título Quinto` (Fines & Crimes, Arts. 236–271) and not to `Título Tercero`
   (Compliance & Execution, Arts. 192–214), which are disjoint titles (`5 ≠ 3`). Whether that is
   a drafting error is a `contested_interpretation`: circuit court theses I.7o.C.4 K (11a.),
   I.3o.C.69 K (10a.) and XXVI.2 K (10a.) read the reference as written. The theorem name is
   kept so existing links stay stable.
4. `art88_and_art129_paragraph_shifts`: proves both paragraph off-by-one shifts: Art. 88 ¶4 cites
   paragraph `1` instead of paragraph `2` (`1 ≠ 2`), and Art. 129 fr. XII cites CPEUM Art. 22
   paragraph `2` instead of paragraph `3` (`2 ≠ 3`).
5. `art254_unitless_fine_vs_uma_clause`: proves Art. 254's first sanction clause lacks a statutory
   unit (`none`) while its second clause specifies `UMA` (`230–2,295 UMA`), and proves the Art. 232
   SCJN declaratoria threshold (`6` of `9` Ministros = exact `2/3` supermajority).

## Disclaimer
Strictly objective textual and procedural audit; does not constitute legal advice or predict
how federal amparo courts resolve antinomies in individual cases.
-/

namespace MxLaw.AmparoAuditoria

/-! ## 1. Audit Inventory Constants -/

def amparoArticleCount : Nat := 272
def amparoDeadlinesExtracted : Nat := 113
def amparoVerifiedFindings : Nat := 8
def amparoLogicalFindings : Nat := 2
def amparoBrokenCitationFindings : Nat := 3
def amparoResidualAbolishedFindings : Nat := 3

theorem amparo_audit_counts :
    amparoArticleCount = 272 ∧
    amparoDeadlinesExtracted = 113 ∧
    amparoLogicalFindings + amparoBrokenCitationFindings + amparoResidualAbolishedFindings =
      amparoVerifiedFindings := by decide

/-! ## 2. Direct Procedural Antinomy on Extradition (Art. 126 vs. Art. 127 fr. I) -/

inductive SuspensionTrack where
  | deOficioYDePlano    -- Art. 126: granted outright in admission order, no incident
  | incidenteDeOficio   -- Art. 127 fr. I: opens separate suspension incident under party-requested rules
  deriving Repr, DecidableEq

def art126ExtraditionTrack : SuspensionTrack := .deOficioYDePlano
def art127ExtraditionTrack : SuspensionTrack := .incidenteDeOficio

def satisfiesBothExtraditionTracks (t : SuspensionTrack) : Prop :=
  t = art126ExtraditionTrack ∧ t = art127ExtraditionTrack

theorem extradition_art126_vs_art127_antinomy :
    art126ExtraditionTrack ≠ art127ExtraditionTrack ∧
    ¬ (∃ t : SuspensionTrack, satisfiesBothExtraditionTracks t) := by
  refine ⟨by decide, ?_⟩
  rintro ⟨t, h1, h2⟩
  rw [h1] at h2
  cases h2

/-! ## 3. Contested Title Reference in Art. 158 (Título Quinto vs. Título Tercero) -/

def art158CitedTitle : Nat := 5         -- Título Quinto: Medidas Disciplinarias, Sanciones y Delitos (Arts. 236-271)
def complianceActualTitle : Nat := 3    -- Título Tercero: Cumplimiento y Ejecución (Arts. 192-214)

def titleArticleRange (titleNum : Nat) : Nat × Nat :=
  match titleNum with
  | 1 => (1, 106)
  | 2 => (107, 191)
  | 3 => (192, 214)
  | 4 => (215, 235)
  | 5 => (236, 271)
  | _ => (0, 0)

/-- Textual fact only: the cited Title differs from, and does not overlap, the Title on compliance.
It does not decide the `contested_interpretation` of whether the reference is an error. -/
theorem art158_wrong_title_reference :
    art158CitedTitle ≠ complianceActualTitle ∧
    (titleArticleRange complianceActualTitle).2 < (titleArticleRange art158CitedTitle).1 := by
  decide

/-! ## 4. Off-by-One Paragraph Citations (Art. 88 ¶4 & Art. 129 fr. XII) -/

def art88CitedPara : Nat := 1
def art88ActualTranscriptionPara : Nat := 2

def art129CitedCpeum22Para : Nat := 2
def cpeum22ActualExtincionDominioPara : Nat := 3

theorem art88_and_art129_paragraph_shifts :
    art88CitedPara ≠ art88ActualTranscriptionPara ∧
    art88CitedPara + 1 = art88ActualTranscriptionPara ∧
    art129CitedCpeum22Para ≠ cpeum22ActualExtincionDominioPara ∧
    art129CitedCpeum22Para + 1 = cpeum22ActualExtincionDominioPara := by
  decide

/-! ## 5. Art. 254 Unitless Fine vs. UMA Clause & Art. 232 SCJN 6-of-9 Threshold -/

inductive FineUnit where
  | uma
  deriving Repr, DecidableEq

structure FineClause where
  minAmount : Nat
  maxAmount : Nat
  unit : Option FineUnit
  deriving Repr, DecidableEq

/-- Art. 254 clause 1: "multa de cincuenta a quinientos días" (unit omitted). -/
def art254Clause1 : FineClause := ⟨50, 500, none⟩
/-- Art. 254 clause 2: "multa de 230 a 2,295 Unidades de Medida y Actualización". -/
def art254Clause2 : FineClause := ⟨230, 2295, some .uma⟩

def art232DeclaratoriaVotes : Nat := 6
def scjnPlenoMinistros : Nat := 9

theorem art254_unitless_fine_vs_uma_clause :
    art254Clause1.unit = none ∧
    art254Clause2.unit = some .uma ∧
    art254Clause1.unit ≠ art254Clause2.unit ∧
    3 * art232DeclaratoriaVotes = 2 * scjnPlenoMinistros := by
  decide

end MxLaw.AmparoAuditoria
