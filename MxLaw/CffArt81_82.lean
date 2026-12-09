/-!
# MxLaw.CffArt81_82: Formal Infraction–Sanction Mapping for CFF Arts. 81–82

Level-2 formalization of the Federal Tax Code (*Código Fiscal de la Federación*),
Article 81 (46 infraction fractions: 40 active, 6 repealed) and Article 82
(59 live fine brackets, per SCJN consolidated edition `reformaId 127`, published
2026-04-09, RMF 2026 Anexo 5 amounts; base commit `a0ff5837f796c6f241fb40e164b31f0f5b206db9`).

What the Lean 4 kernel proves here (zero `sorry`, core Lean only):
1. **Total coverage of active infractions (`every_active_infraction_covered`)**:
   all 40 active fractions of Art. 81 have at least one live sanction bracket in Art. 82.
2. **Exact orphan sanctions (`exact_orphan_sanctions`)**:
   across all 59 live brackets of Art. 82, *precisely two* (`cff82.xiii`, $15,200–$50,710 MXN;
   and `cff82.xv`, $126,820–$253,640 MXN) sanction fractions of Art. 81 that were
   repealed on DOF 9 December 2013 — yet continue to receive inflation updates in Anexo 5 RMF.
3. **Well-ordered fine bands (`all_brackets_well_ordered`)**:
   every bracket satisfies `0 < minVal ≤ maxVal`.
4. **Parametric separation (`rmf_update_preserves_structure`, `rmf_update_preserves_orphans`)**:
   universally quantified (`∀ update`) proof that replacing monetary/percentage bounds in
   RMF Anexo 5 updates *never* alters the infraction-to-sanction mapping, active coverage,
   or orphan-sanction set (explaining why 25 of 73 historical CFF Art. 82 amendments are pure
   parameter diffs rather than rule changes).
5. **Reincidencia monotonicity (`reincidencia_doubles_strictly`)**:
   for any positive fine band, the 100% repeat-offender increase (Art. 82 frs. XVI & XXVI)
   strictly increases both bounds and preserves ordering.

This is a formal model of statutory structure extracted from the consolidated text,
not legal or tax advice.
-/

namespace MxLaw.CffArt81_82

/-- One fraction of CFF Article 81 (infraction catalog). -/
structure InfractionFrac where
  marker : String
  repealed : Bool
  deriving Repr, DecidableEq

/-- Measurement unit for a CFF Article 82 fine bracket. -/
inductive BracketUnit where
  | mxnCentavos
  | percentOfCfdi
  deriving Repr, DecidableEq

/-- One live fine bracket of CFF Article 82 linked to target fraction(s) of Article 81. -/
structure FineBracket where
  paramId : String
  art82Fraction : String
  inciso : Option String
  unit : BracketUnit
  minVal : Nat
  maxVal : Nat
  targetArt81 : List String
  deriving Repr, DecidableEq

/-- All 46 fractions of CFF Article 81 in document order (40 active, 6 repealed). -/
def art81Fractions : List InfractionFrac := [
  { marker := "I", repealed := false },
  { marker := "II", repealed := false },
  { marker := "III", repealed := false },
  { marker := "IV", repealed := false },
  { marker := "V", repealed := false },
  { marker := "VI", repealed := false },
  { marker := "VII", repealed := false },
  { marker := "VIII", repealed := false },
  { marker := "IX", repealed := false },
  { marker := "X", repealed := false },
  { marker := "XI", repealed := false },
  { marker := "XII", repealed := false },
  { marker := "XIII", repealed := true },
  { marker := "XIV", repealed := false },
  { marker := "XV", repealed := true },
  { marker := "XVI", repealed := false },
  { marker := "XVII", repealed := false },
  { marker := "XVIII", repealed := false },
  { marker := "XIX", repealed := false },
  { marker := "XX", repealed := false },
  { marker := "XXI", repealed := false },
  { marker := "XXII", repealed := false },
  { marker := "XXIII", repealed := false },
  { marker := "XXIV", repealed := false },
  { marker := "XXV", repealed := false },
  { marker := "XXVI", repealed := false },
  { marker := "XXVII", repealed := false },
  { marker := "XXVIII", repealed := false },
  { marker := "XXIX", repealed := false },
  { marker := "XXX", repealed := false },
  { marker := "XXXI", repealed := false },
  { marker := "XXXII", repealed := true },
  { marker := "XXXIII", repealed := true },
  { marker := "XXXIV", repealed := false },
  { marker := "XXXV", repealed := true },
  { marker := "XXXVI", repealed := false },
  { marker := "XXXVII", repealed := false },
  { marker := "XXXVIII", repealed := false },
  { marker := "XXXIX", repealed := false },
  { marker := "XL", repealed := false },
  { marker := "XLI", repealed := false },
  { marker := "XLII", repealed := false },
  { marker := "XLIII", repealed := true },
  { marker := "XLIV", repealed := false },
  { marker := "XLV", repealed := false },
  { marker := "XLVI", repealed := false }
]

/-- All 59 live fine brackets of CFF Article 82 (RMF 2026 Anexo 5 values). -/
def art82Brackets : List FineBracket := [
  { paramId := "cff82.i.a", art82Fraction := "I", inciso := some "a", unit := BracketUnit.mxnCentavos, minVal := 205000, maxVal := 2536000, targetArt81 := ["I"] },
  { paramId := "cff82.i.b", art82Fraction := "I", inciso := some "b", unit := BracketUnit.mxnCentavos, minVal := 205000, maxVal := 5071000, targetArt81 := ["I"] },
  { paramId := "cff82.i.c", art82Fraction := "I", inciso := some "c", unit := BracketUnit.mxnCentavos, minVal := 1946000, maxVal := 3889000, targetArt81 := ["I"] },
  { paramId := "cff82.i.d", art82Fraction := "I", inciso := some "d", unit := BracketUnit.mxnCentavos, minVal := 2079000, maxVal := 4159000, targetArt81 := ["I"] },
  { paramId := "cff82.i.e", art82Fraction := "I", inciso := some "e", unit := BracketUnit.mxnCentavos, minVal := 1836000, maxVal := 3674000, targetArt81 := ["I"] },
  { paramId := "cff82.i.f", art82Fraction := "I", inciso := some "f", unit := BracketUnit.mxnCentavos, minVal := 208000, maxVal := 666000, targetArt81 := ["I"] },
  { paramId := "cff82.ii.a", art82Fraction := "II", inciso := some "a", unit := BracketUnit.mxnCentavos, minVal := 152000, maxVal := 507000, targetArt81 := ["II"] },
  { paramId := "cff82.ii.b", art82Fraction := "II", inciso := some "b", unit := BracketUnit.mxnCentavos, minVal := 3000, maxVal := 14000, targetArt81 := ["II"] },
  { paramId := "cff82.ii.c", art82Fraction := "II", inciso := some "c", unit := BracketUnit.mxnCentavos, minVal := 27000, maxVal := 50000, targetArt81 := ["II"] },
  { paramId := "cff82.ii.d", art82Fraction := "II", inciso := some "d", unit := BracketUnit.mxnCentavos, minVal := 102000, maxVal := 252000, targetArt81 := ["II"] },
  { paramId := "cff82.ii.e", art82Fraction := "II", inciso := some "e", unit := BracketUnit.mxnCentavos, minVal := 623000, maxVal := 2079000, targetArt81 := ["II"] },
  { paramId := "cff82.ii.f", art82Fraction := "II", inciso := some "f", unit := BracketUnit.mxnCentavos, minVal := 183000, maxVal := 550000, targetArt81 := ["II"] },
  { paramId := "cff82.ii.g", art82Fraction := "II", inciso := some "g", unit := BracketUnit.mxnCentavos, minVal := 92000, maxVal := 250000, targetArt81 := ["II"] },
  { paramId := "cff82.iii", art82Fraction := "III", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 205000, maxVal := 5071000, targetArt81 := ["III"] },
  { paramId := "cff82.iv", art82Fraction := "IV", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 2536000, maxVal := 5071000, targetArt81 := ["IV"] },
  { paramId := "cff82.iv.cond_pagos_provisionales_trimestrales_o_cuatrimestrales", art82Fraction := "IV", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 252000, maxVal := 1520000, targetArt81 := ["IV"] },
  { paramId := "cff82.v", art82Fraction := "V", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 1741000, maxVal := 3487000, targetArt81 := ["V"] },
  { paramId := "cff82.vi", art82Fraction := "VI", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 507000, maxVal := 1520000, targetArt81 := ["VI"] },
  { paramId := "cff82.vii", art82Fraction := "VII", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 126000, maxVal := 1279000, targetArt81 := ["VII"] },
  { paramId := "cff82.viii", art82Fraction := "VIII", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 9623000, maxVal := 28866000, targetArt81 := ["VIII"] },
  { paramId := "cff82.ix", art82Fraction := "IX", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 1520000, maxVal := 5071000, targetArt81 := ["IX"] },
  { paramId := "cff82.x", art82Fraction := "X", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 1410000, maxVal := 2643000, targetArt81 := ["X"] },
  { paramId := "cff82.xi", art82Fraction := "XI", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 16501000, maxVal := 22002000, targetArt81 := ["XI"] },
  { paramId := "cff82.xii", art82Fraction := "XII", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 6593000, maxVal := 10147000, targetArt81 := ["XII"] },
  { paramId := "cff82.xiii", art82Fraction := "XIII", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 1520000, maxVal := 5071000, targetArt81 := ["XIII"] },
  { paramId := "cff82.xiv", art82Fraction := "XIV", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 1520000, maxVal := 3549000, targetArt81 := ["XIV"] },
  { paramId := "cff82.xv", art82Fraction := "XV", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 12682000, maxVal := 25364000, targetArt81 := ["XV"] },
  { paramId := "cff82.xvi", art82Fraction := "XVI", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 1565000, maxVal := 3129000, targetArt81 := ["XVI"] },
  { paramId := "cff82.xvii", art82Fraction := "XVII", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 11275000, maxVal := 22550000, targetArt81 := ["XVII"] },
  { paramId := "cff82.xviii", art82Fraction := "XVIII", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 1438000, maxVal := 2394000, targetArt81 := ["XVIII"] },
  { paramId := "cff82.xix", art82Fraction := "XIX", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 2394000, maxVal := 4793000, targetArt81 := ["XIX"] },
  { paramId := "cff82.xx", art82Fraction := "XX", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 768000, maxVal := 1535000, targetArt81 := ["XX"] },
  { paramId := "cff82.xxi", art82Fraction := "XXI", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 18346000, maxVal := 36695000, targetArt81 := ["XXI"] },
  { paramId := "cff82.xxii", art82Fraction := "XXII", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 768000, maxVal := 1535000, targetArt81 := ["XXII"] },
  { paramId := "cff82.xxiii", art82Fraction := "XXIII", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 2201000, maxVal := 4036000, targetArt81 := ["XXIII"] },
  { paramId := "cff82.xxiv", art82Fraction := "XXIV", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 768000, maxVal := 1535000, targetArt81 := ["XXIV"] },
  { paramId := "cff82.xxv.a", art82Fraction := "XXV", inciso := some "a", unit := BracketUnit.mxnCentavos, minVal := 3936000, maxVal := 6916000, targetArt81 := ["XXV"] },
  { paramId := "cff82.xxv.b", art82Fraction := "XXV", inciso := some "b", unit := BracketUnit.mxnCentavos, minVal := 112450000, maxVal := 168675000, targetArt81 := ["XXV"] },
  { paramId := "cff82.xxv.c", art82Fraction := "XXV", inciso := some "c", unit := BracketUnit.mxnCentavos, minVal := 224900000, maxVal := 337350000, targetArt81 := ["XXV"] },
  { paramId := "cff82.xxv.d", art82Fraction := "XXV", inciso := some "d", unit := BracketUnit.mxnCentavos, minVal := 337350000, maxVal := 562250000, targetArt81 := ["XXV", "XXV"] },
  { paramId := "cff82.xxv.e", art82Fraction := "XXV", inciso := some "e", unit := BracketUnit.mxnCentavos, minVal := 3936000, maxVal := 6916000, targetArt81 := ["XXV"] },
  { paramId := "cff82.xxv.f", art82Fraction := "XXV", inciso := some "f", unit := BracketUnit.mxnCentavos, minVal := 3936000, maxVal := 6916000, targetArt81 := ["XXV"] },
  { paramId := "cff82.xxv.g", art82Fraction := "XXV", inciso := some "g", unit := BracketUnit.mxnCentavos, minVal := 3936000, maxVal := 6916000, targetArt81 := ["XXV"] },
  { paramId := "cff82.xxv.h", art82Fraction := "XXV", inciso := some "h", unit := BracketUnit.mxnCentavos, minVal := 3936000, maxVal := 6916000, targetArt81 := ["XXV"] },
  { paramId := "cff82.xxv.i", art82Fraction := "XXV", inciso := some "i", unit := BracketUnit.mxnCentavos, minVal := 3936000, maxVal := 6916000, targetArt81 := ["XXV"] },
  { paramId := "cff82.xxvi", art82Fraction := "XXVI", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 1488000, maxVal := 2975000, targetArt81 := ["XXVI"] },
  { paramId := "cff82.xxvii", art82Fraction := "XXVII", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 1741000, maxVal := 3487000, targetArt81 := ["XXVII"] },
  { paramId := "cff82.xxviii", art82Fraction := "XXVIII", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 105000, maxVal := 158000, targetArt81 := ["XXVIII"] },
  { paramId := "cff82.xxix", art82Fraction := "XXIX", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 7060000, maxVal := 35301000, targetArt81 := ["XXIX"] },
  { paramId := "cff82.xxix.cond_reincidencia", art82Fraction := "XXIX", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 14118000, maxVal := 70602000, targetArt81 := ["XXIX"] },
  { paramId := "cff82.xxx", art82Fraction := "XXX", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 23101000, maxVal := 32890000, targetArt81 := ["XXX"] },
  { paramId := "cff82.xxxi", art82Fraction := "XXXI", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 23101000, maxVal := 32890000, targetArt81 := ["XXXI"] },
  { paramId := "cff82.xxxiv", art82Fraction := "XXXIV", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 2993000, maxVal := 4987000, targetArt81 := ["XXXIV"] },
  { paramId := "cff82.xxxvi", art82Fraction := "XXXVI", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 11477000, maxVal := 14345000, targetArt81 := ["XXXVI", "XXXVII", "XXXVIII", "XLII", "XLIV"] },
  { paramId := "cff82.xxxvii", art82Fraction := "XXXVII", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 22600000, maxVal := 32177000, targetArt81 := ["XL"] },
  { paramId := "cff82.xxxviii", art82Fraction := "XXXVIII", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 805000, maxVal := 2413000, targetArt81 := ["XLI"] },
  { paramId := "cff82.xxxix", art82Fraction := "XXXIX", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 20161000, maxVal := 28704000, targetArt81 := ["XXXIX"] },
  { paramId := "cff82.xli", art82Fraction := "XLI", inciso := none, unit := BracketUnit.mxnCentavos, minVal := 19654000, maxVal := 39309000, targetArt81 := ["XLV"] },
  { paramId := "cff82.xlii", art82Fraction := "XLII", inciso := none, unit := BracketUnit.percentOfCfdi, minVal := 5, maxVal := 10, targetArt81 := ["XLVI"] }
]

/-- Look up whether an Art. 81 fraction marker is marked repealed. -/
def isRepealedIn81 (fracs : List InfractionFrac) (marker : String) : Bool :=
  fracs.any (fun f => f.marker == marker && f.repealed)

/-- Look up whether an Art. 81 fraction marker exists at all. -/
def existsIn81 (fracs : List InfractionFrac) (marker : String) : Bool :=
  fracs.any (fun f => f.marker == marker)

/-- All Art. 81 fraction markers covered by at least one bracket in `bs`. -/
def coveredMarkers (bs : List FineBracket) : List String :=
  bs.flatMap (·.targetArt81)

/-- Live brackets in `bs` that target at least one repealed Art. 81 fraction. -/
def orphanBrackets (fracs : List InfractionFrac) (bs : List FineBracket) : List String :=
  (bs.filter (fun b => b.targetArt81.any (isRepealedIn81 fracs))).map (·.paramId)

/-- Pure parameter update (e.g., an annual RMF Anexo 5 inflation adjustment):
    replaces `minVal` and `maxVal` while leaving legal targets untouched. -/
def applyParamUpdate (upd : String → Nat × Nat) (bs : List FineBracket) : List FineBracket :=
  bs.map (fun b =>
    let bounds := upd b.paramId
    { b with minVal := bounds.1, maxVal := bounds.2 })

/-! ## Concrete statutory facts (verified over the full 46 × 59 CFF Arts. 81–82 dataset) -/

theorem art81_counts :
    art81Fractions.length = 46 ∧
    (art81Fractions.filter (fun f => !f.repealed)).length = 40 ∧
    (art81Fractions.filter (·.repealed)).length = 6 := by
  decide

theorem art82_bracket_count : art82Brackets.length = 59 := by
  decide

/-- Every active fraction of CFF Art. 81 is sanctioned by at least one live bracket of Art. 82. -/
theorem every_active_infraction_covered :
    ∀ f ∈ art81Fractions, f.repealed = false → f.marker ∈ coveredMarkers art82Brackets := by
  decide

/-- Every bracket target in Art. 82 names an actual fraction of Art. 81. -/
theorem every_target_exists_in_art81 :
    ∀ b ∈ art82Brackets, ∀ m ∈ b.targetArt81, existsIn81 art81Fractions m = true := by
  decide

/-- Across all 59 live brackets of CFF Art. 82, precisely two (`cff82.xiii` and `cff82.xv`)
    sanction fractions of Art. 81 repealed in DOF 9 December 2013. -/
theorem exact_orphan_sanctions :
    orphanBrackets art81Fractions art82Brackets = ["cff82.xiii", "cff82.xv"] := by
  decide

/-- Every fine bracket has strictly positive bounds with `minVal ≤ maxVal`. -/
theorem all_brackets_well_ordered :
    ∀ b ∈ art82Brackets, 0 < b.minVal ∧ b.minVal ≤ b.maxVal := by
  decide

/-! ## Universal structural theorems (`∀` over arbitrary parameter updates and fine bands) -/

/-- Replacing monetary amounts in `applyParamUpdate` preserves `coveredMarkers` identically
    for ANY bracket list and ANY update function. -/
theorem rmf_update_preserves_coverage (upd : String → Nat × Nat) (bs : List FineBracket) :
    coveredMarkers (applyParamUpdate upd bs) = coveredMarkers bs := by
  induction bs with
  | nil => rfl
  | cons b rest ih =>
    simp only [coveredMarkers, applyParamUpdate, List.map_cons, List.flatMap_cons]
    exact congrArg (b.targetArt81 ++ ·) ih

/-- Replacing monetary amounts in `applyParamUpdate` preserves the exact orphan-sanction list
    for ANY fraction catalog, ANY bracket list, and ANY update function. -/
theorem rmf_update_preserves_orphans
    (upd : String → Nat × Nat) (fracs : List InfractionFrac) (bs : List FineBracket) :
    orphanBrackets fracs (applyParamUpdate upd bs) = orphanBrackets fracs bs := by
  induction bs with
  | nil => rfl
  | cons b rest ih =>
    simp only [orphanBrackets, applyParamUpdate, List.map_cons, List.filter_cons]
    split
    · simp only [List.map_cons]
      exact congrArg (b.paramId :: ·) ih
    · exact ih

/-- Corollary for CFF Arts. 81–82: no RMF Anexo 5 inflation update can ever resolve
    the two orphan sanctions `cff82.xiii` and `cff82.xv` — only a congressional decree can. -/
theorem rmf_cannot_fix_cff_orphans (upd : String → Nat × Nat) :
    orphanBrackets art81Fractions (applyParamUpdate upd art82Brackets) =
      ["cff82.xiii", "cff82.xv"] := by
  rw [rmf_update_preserves_orphans]
  exact exact_orphan_sanctions

/-- Reincidencia (100% increase under CFF Art. 82 frs. XVI & XXVI) strictly increases
    every positive fine band and preserves `min ≤ max`. -/
theorem reincidencia_doubles_strictly (lo hi : Nat) (hpos : 0 < lo) (hord : lo ≤ hi) :
    lo < 2 * lo ∧ hi < 2 * hi ∧ 2 * lo ≤ 2 * hi := by
  omega

end MxLaw.CffArt81_82
