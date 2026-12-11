import MxLaw.Basic
import MxLaw.AguinaldoPtu2026
import MxLaw.IsrTarifas
import MxLaw.ImssNomina2026

/-!
# MxLaw.BillLinter: Typed Legislative Bill-Patch & Structural Linter Engine

Reusable Mexican legislative bill-patch and structural lint engine over `MxLaw.Law` and incoming
citation tables `List MxLaw.Ref`, plus three real-world Mexican legislative case studies:

1. **Historical DOF `2024-09-15` Replay (Judicial Reform, CPEUM Art. 95 fr. II)**:
   Repealing CPEUM Art. 95 fr. II without a companion amendment to CPEUM Art. 79 leaves a
   dangling reference to repealed fracción II.
2. **Historical DOF `2025-04-16` Replay (LOPSRM Art. 37 fr. III)**:
   Repealing LOPSRM Art. 37 fr. III without updating `reglamento-lopsrm` Art. 61 leaves a
   dangling cross-statute reference to repealed fracción III.
3. **Active Pending Bill Lint (LFT Art. 87: 15 → 30-Day Aguinaldo)**:
   Doubling statutory aguinaldo from 15 to 30 days without companion amendments to LISR Art. 93
   fr. XIV (still capped at 30 UMAs under the 2016 UMA reform) and LSS triggers a 4.9×/3.1×
   taxable-base jump at minimum wages, makes aguinaldo taxable for every worker earning ≥ `$117.32/day`,
   deepens the LSS Art. 36 minimum-wage cliff by `$9.22/mo`, and shifts the 25-UMA IMSS ceiling
   down by `$3,160.48/mo`.

All theorems in this module are kernel-checked in core Lean 4.36.0 with no incomplete proofs and
no custom assumptions.

## Disclaimer
This module is a formal structural and arithmetic model of published statutory rules and legislative
proposals. It does not constitute legal, tax, payroll, or compliance advice, does not determine
vigencia or applicability, and makes no predictions of legislative passage.
-/

namespace MxLaw.BillLinter

/-! ## Part 1: Reusable Typed Bill-Patch & Structural Linter Engine -/

/-- Typed legislative amendment operations applied to a consolidated `MxLaw.Law` and its incoming
    citation index `List MxLaw.Ref`. -/
inductive AmendmentOp where
  | repealArticle (key : String)
  | repealFraccion (key : String) (frac : String)
  | addArticle (unit : MxLaw.Unit)
  | addFraccion (key : String) (frac : String)
  | replaceCitedFracs (site : String) (citedKey : String) (newFracs : List String)
  | addRef (ref : MxLaw.Ref)
  deriving Repr, DecidableEq

/-- A statute paired with its incoming reference table. -/
structure CorpusSlice where
  law : MxLaw.Law
  refs : List MxLaw.Ref
  deriving Repr, DecidableEq

private def addUniqueStr (xs : List String) (s : String) : List String :=
  if xs.contains s then xs else xs ++ [s]

private def removeStr (xs : List String) (s : String) : List String :=
  xs.filter (· != s)

/-- Apply a single typed amendment operation to a `CorpusSlice`. -/
def applyOp (cs : CorpusSlice) : AmendmentOp → CorpusSlice
  | .repealArticle k =>
    { cs with
        law := { cs.law with
          articles := cs.law.articles.map fun u =>
            if u.key == k then { u with repealed := true } else u } }
  | .repealFraccion k f =>
    { cs with
        law := { cs.law with
          articles := cs.law.articles.map fun u =>
            if u.key == k then
              { u with
                  repealedFracciones := addUniqueStr u.repealedFracciones f
                  fracciones := removeStr u.fracciones f }
            else u } }
  | .addArticle u =>
    { cs with
        law := { cs.law with
          articles := cs.law.articles ++ [u] } }
  | .addFraccion k f =>
    { cs with
        law := { cs.law with
          articles := cs.law.articles.map fun u =>
            if u.key == k then
              { u with
                  fracciones := addUniqueStr u.fracciones f
                  repealedFracciones := removeStr u.repealedFracciones f }
            else u } }
  | .replaceCitedFracs s ck nfs =>
    { cs with
        refs := cs.refs.map fun r =>
          if r.site == s && r.citedKey == ck then { r with citedFracs := nfs } else r }
  | .addRef r =>
    { cs with refs := cs.refs ++ [r] }

/-- Apply an ordered list of amendment operations (a legislative bill) to a `CorpusSlice`. -/
def applyBill (cs : CorpusSlice) (ops : List AmendmentOp) : CorpusSlice :=
  ops.foldl applyOp cs

/-- Find the first article unit matching key `k` in `arts`. -/
def findUnit (arts : List MxLaw.Unit) (k : String) : Option MxLaw.Unit :=
  arts.find? (fun u => u.key == k)

/-- Incoming article references targeting nonexistent or repealed articles. -/
def brokenArticleRefs (cs : CorpusSlice) : List (String × String) :=
  cs.refs.filterMap fun r =>
    match findUnit cs.law.articles r.citedKey with
    | none => some (r.site, r.citedKey)
    | some u => if u.repealed then some (r.site, r.citedKey) else none

/-- Incoming fracción references targeting a repealed or missing fracción on an existing article. -/
def brokenFracRefs (cs : CorpusSlice) : List (String × String × String) :=
  cs.refs.flatMap fun r =>
    match findUnit cs.law.articles r.citedKey with
    | none => []
    | some u =>
      r.citedFracs.filterMap fun f =>
        if u.repealedFracciones.contains f || !u.fracciones.contains f then
          some (r.site, r.citedKey, f)
        else
          none

private def dupKeysGo (seen dups : List String) : List String → List String
  | [] => dups.reverse
  | k :: ks =>
    if seen.contains k then
      let dups' := if dups.contains k then dups else k :: dups
      dupKeysGo seen dups' ks
    else
      dupKeysGo (k :: seen) dups ks

/-- Article keys appearing more than once in `arts`. -/
def duplicateKeys (arts : List MxLaw.Unit) : List String :=
  dupKeysGo [] [] (arts.map (·.key))

/-- Structural defects newly introduced by applying a bill to a `CorpusSlice`. -/
structure BillLintDiff where
  newlyBrokenArticles : List (String × String)
  newlyBrokenFracs : List (String × String × String)
  newlyIntroducedDups : List String
  deriving Repr, DecidableEq

/-- Lint a bill by comparing structural faults before and after applying `ops`. -/
def lintBill (before : CorpusSlice) (ops : List AmendmentOp) : BillLintDiff :=
  let after := applyBill before ops
  let bArtBefore := brokenArticleRefs before
  let bFracBefore := brokenFracRefs before
  let dupBefore := duplicateKeys before.law.articles
  { newlyBrokenArticles := (brokenArticleRefs after).filter (fun x => !bArtBefore.contains x)
    newlyBrokenFracs := (brokenFracRefs after).filter (fun x => !bFracBefore.contains x)
    newlyIntroducedDups := (duplicateKeys after.law.articles).filter (fun x => !dupBefore.contains x) }

/-- 1. Applying an empty bill leaves the `CorpusSlice` unchanged. -/
theorem applyBill_nil (cs : CorpusSlice) :
    applyBill cs [] = cs :=
  rfl

/-- 2. Sequential composition of bills equals applying their concatenation. -/
theorem applyBill_append (cs : CorpusSlice) (b₁ b₂ : List AmendmentOp) :
    applyBill cs (b₁ ++ b₂) = applyBill (applyBill cs b₁) b₂ := by
  simp [applyBill, List.foldl_append]

private theorem filter_not_contains_self {α : Type} [BEq α] [LawfulBEq α] (xs : List α) :
    xs.filter (fun x => !xs.contains x) = [] := by
  rw [List.filter_eq_nil_iff]
  intro x hx
  simp [hx]

/-- 3. An empty bill introduces zero new structural defects on any `CorpusSlice`. -/
theorem lintBill_empty_is_clean (cs : CorpusSlice) :
    let d := lintBill cs []
    d.newlyBrokenArticles = [] ∧ d.newlyBrokenFracs = [] ∧ d.newlyIntroducedDups = [] := by
  dsimp [lintBill, applyBill]
  exact ⟨filter_not_contains_self _, filter_not_contains_self _, filter_not_contains_self _⟩

/-! ## Part 2: Historical DOF Reform Replays -/

/-- Pre-2024-09-15 CPEUM slice covering Art. 79 (citing Art. 95 frs. I, II, IV, V, VI) and Art. 95. -/
def cpeumPre20240915 : CorpusSlice :=
  { law :=
      { id := "cpeum"
        articles :=
          [ { key := "79"
              repealed := false
              fracciones := ["I", "II", "III", "IV"]
              repealedFracciones := []
              incisos := []
              parrafos := 1 }
          , { key := "95"
              repealed := false
              fracciones := ["I", "II", "III", "IV", "V", "VI"]
              repealedFracciones := []
              incisos := []
              parrafos := 1 } ]
        transitorios := [] }
    refs :=
      [ { pos := 0
          site := "cpeum/article:79"
          citedKey := "95"
          citedFracs := ["I", "II", "IV", "V", "VI"] } ] }

/-- 4. **Historical Replay (DOF 2024-09-15 Judicial Reform)**:
    Repealing CPEUM Art. 95 fr. II on a clean pre-reform slice immediately surfaces the broken
    reference `("cpeum/article:79", "95", "II")`; pairing it with a companion update to Art. 79
    restores a clean lint diff. -/
theorem replay_dof_2024_09_15_cpeum_art95_caught :
    let pre := cpeumPre20240915
    (brokenArticleRefs pre = [] ∧ brokenFracRefs pre = []) ∧
    (lintBill pre [.repealFraccion "95" "II"]).newlyBrokenFracs = [("cpeum/article:79", "95", "II")] ∧
    (let fix := lintBill pre
      [ .repealFraccion "95" "II"
      , .replaceCitedFracs "cpeum/article:79" "95" ["I", "IV", "V", "VI"] ]
     fix.newlyBrokenFracs = [] ∧ fix.newlyBrokenArticles = [] ∧ fix.newlyIntroducedDups = []) := by
  decide

/-- Pre-2025-04-16 LOPSRM slice covering Art. 37 and the incoming `reglamento-lopsrm/article:61` ref. -/
def lopsrmPre20250416 : CorpusSlice :=
  { law :=
      { id := "lopsrm"
        articles :=
          [ { key := "37"
              repealed := false
              fracciones := ["I", "II", "III"]
              repealedFracciones := []
              incisos := []
              parrafos := 1 } ]
        transitorios := [] }
    refs :=
      [ { pos := 0
          site := "reglamento-lopsrm/article:61"
          citedKey := "37"
          citedFracs := ["III"] } ] }

/-- 5. **Historical Replay (DOF 2025-04-16 LOPSRM Reform)**:
    Repealing LOPSRM Art. 37 fr. III without updating `reglamento-lopsrm` Art. 61 surfaces the
    dangling cross-law reference `("reglamento-lopsrm/article:61", "37", "III")`. -/
theorem replay_dof_2025_04_16_lopsrm_art37_caught :
    let pre := lopsrmPre20250416
    (brokenArticleRefs pre = [] ∧ brokenFracRefs pre = []) ∧
    (lintBill pre [.repealFraccion "37" "III"]).newlyBrokenFracs =
      [("reglamento-lopsrm/article:61", "37", "III")] := by
  decide

/-! ## Part 3: Active Bill Lint — Pending 30-Day Aguinaldo Bill (LFT Art. 87: 15 → 30 days) -/

/-- Annual aguinaldo in centavos for `days` of `dailyWage`. -/
def aguinaldoForDays (days dailyWage : Nat) : Nat :=
  days * dailyWage

/-- LFT Art. 76/80/87 first-year salary integration factor scaled by 10,000
    (12 vacation days × 25% prima vacacional = 3 days, plus `aguinaldoDays`). -/
def integrationFactor10000 (aguinaldoDays : Nat) : Nat :=
  ((365 + aguinaldoDays + 3) * 10000) / 365

/-- Worker monthly IMSS quota in centavos parameterized by `factor10000`, modeling LSS Arts. 25,
    28, 36, 106, 107, 147, and 168 at 2026 UMA (`$117.31/day`, 25-UMA monthly cap `8798250`,
    3-UMA threshold `1055790`) and 2026 General SMG (`945120` centavos/mo). -/
def workerImssWithFactor (factor10000 g : Nat) : Nat :=
  if g ≤ 945120 then 0
  else
    let sbcMonth := min ((g * factor10000) / 10000) 8798250
    let baseQ := (sbcMonth * 2375) / 100000
    let exc := sbcMonth - 1055790
    let excQ := (exc * 400) / 100000
    baseQ + excQ

/-- Monthly pocket net pay in centavos parameterized by `factor10000` (LISR Art. 96 + Subsidio + IMSS). -/
def realNetPayWithFactor (factor10000 g : Nat) : Nat :=
  g - MxLaw.IsrTarifas.netIsrWithSubsidy g - workerImssWithFactor factor10000 g

/-- 6. **30-Day Aguinaldo Tax-Base Explosion at Minimum Wages**:
    Without amending LISR Art. 93 fr. XIV (`30 UMAs = $3,519.30`), raising LFT Art. 87 from 15 to
    30 days increases the taxable aguinaldo base more than 4.9× at General SMG (`$1,206.30 → $5,931.90`,
    > 62% taxable) and more than 3.1× at ZLFN SMG (`$3,093.75 → $9,706.80`, > 73% taxable). -/
theorem lint_aguinaldo_30d_tax_explosion :
    (integrationFactor10000 15 = 10493 ∧ integrationFactor10000 30 = 10904) ∧
    (aguinaldoForDays 15 MxLaw.AguinaldoPtu2026.smgGeneral2026 = 472560 ∧
     MxLaw.AguinaldoPtu2026.taxablePart 472560 MxLaw.AguinaldoPtu2026.aguinaldoExemptUma = 120630 ∧
     aguinaldoForDays 30 MxLaw.AguinaldoPtu2026.smgGeneral2026 = 945120 ∧
     MxLaw.AguinaldoPtu2026.taxablePart 945120 MxLaw.AguinaldoPtu2026.aguinaldoExemptUma = 593190 ∧
     49 * 120630 < 10 * 593190 ∧
     62 * 945120 < 100 * 593190 ∧ 100 * 593190 < 63 * 945120) ∧
    (aguinaldoForDays 15 MxLaw.AguinaldoPtu2026.smgZlfn2026 = 661305 ∧
     MxLaw.AguinaldoPtu2026.taxablePart 661305 MxLaw.AguinaldoPtu2026.aguinaldoExemptUma = 309375 ∧
     aguinaldoForDays 30 MxLaw.AguinaldoPtu2026.smgZlfn2026 = 1322610 ∧
     MxLaw.AguinaldoPtu2026.taxablePart 1322610 MxLaw.AguinaldoPtu2026.aguinaldoExemptUma = 970680 ∧
     31 * 309375 < 10 * 970680 ∧
     73 * 1322610 < 100 * 970680 ∧ 100 * 970680 < 74 * 1322610) := by
  decide

/-- 7. **Universal 1-UMA Threshold Under 30-Day Aguinaldo**:
    Under a 30-day aguinaldo and an unchanged 30-UMA exemption, every daily wage `w ≥ 11732`
    centavos (`$117.32/day`, just 1 UMA + `$0.01`) produces a strictly positive taxable aguinaldo. -/
theorem lint_aguinaldo_30d_universal_threshold :
    ∀ w : Nat,
      (w ≤ 11731 →
        MxLaw.AguinaldoPtu2026.taxablePart (aguinaldoForDays 30 w)
          MxLaw.AguinaldoPtu2026.aguinaldoExemptUma = 0) ∧
      (11732 ≤ w →
        0 < MxLaw.AguinaldoPtu2026.taxablePart (aguinaldoForDays 30 w)
          MxLaw.AguinaldoPtu2026.aguinaldoExemptUma) := by
  intro w
  unfold MxLaw.AguinaldoPtu2026.taxablePart aguinaldoForDays
    MxLaw.AguinaldoPtu2026.aguinaldoExemptUma MxLaw.AguinaldoPtu2026.uma2026 MxLaw.Params.umaDaily2026
  dsimp [MxLaw.AguinaldoPtu2026.Centavos]
  constructor <;> intro hw <;> omega

/-- 8. **LSS / IMSS Cross-Statute Ripple Under 30-Day Aguinaldo**:
    Increasing the first-year integration factor from `1.0493` to `1.0904` deepens the LSS Art. 36
    minimum-wage cliff at `$9,451.21` (`-$235.52 → -$244.74`) and shifts the 25-UMA monthly IMSS
    ceiling threshold down by `$3,160.48/mo` (`$83,848.76 → $80,688.28`). -/
theorem lint_aguinaldo_30d_imss_ripple :
    (workerImssWithFactor 10493 945121 = 23553 ∧
     realNetPayWithFactor 10493 945120 - realNetPayWithFactor 10493 945121 = 23552) ∧
    (workerImssWithFactor 10904 945121 = 24475 ∧
     realNetPayWithFactor 10904 945120 - realNetPayWithFactor 10904 945121 = 24474) ∧
    (8384875 * 10493 / 10000 < 8798250 ∧ 8384876 * 10493 / 10000 ≥ 8798250) ∧
    (8068827 * 10904 / 10000 < 8798250 ∧ 8068828 * 10904 / 10000 ≥ 8798250) ∧
    8384876 - 8068828 = 316048 := by
  decide

/-- 9. **Companion LISR Art. 93 fr. XIV Fix**:
    Aligning the LISR Art. 93 fr. XIV exemption to 30 days of the applicable minimum wage
    (`aguinaldoExemptLiteralGeneral` / `aguinaldoExemptLiteralZlfn`) restores `taxablePart = 0`
    for 30-day aguinaldo at both 2026 minimum wages. -/
theorem lint_aguinaldo_30d_companion_fix :
    MxLaw.AguinaldoPtu2026.taxablePart
      (aguinaldoForDays 30 MxLaw.AguinaldoPtu2026.smgGeneral2026)
      MxLaw.AguinaldoPtu2026.aguinaldoExemptLiteralGeneral = 0 ∧
    MxLaw.AguinaldoPtu2026.taxablePart
      (aguinaldoForDays 30 MxLaw.AguinaldoPtu2026.smgZlfn2026)
      MxLaw.AguinaldoPtu2026.aguinaldoExemptLiteralZlfn = 0 := by
  decide

end MxLaw.BillLinter
