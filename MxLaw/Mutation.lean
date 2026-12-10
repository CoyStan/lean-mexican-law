import MxLaw.Basic
import MxLaw.BillLinter

/-!
# MxLaw.Mutation: Negative / Mutation Tests for the Level-1 Checker and Bill Linter

A structural checker that accepted everything would also accept true statutes. This module injects
deliberate single-point defects into clean statutory slices and proves in the Lean 4 kernel
(`decide +kernel`, zero `sorry`, zero `native_decide`) that `MxLaw.Basic.scanRefs`,
`MxLaw.Basic.scanDups`, and `MxLaw.BillLinter.lintBill` catch every single mutation:

1. Deleting a cited article (`misplaced`)
2. Repealing a cited article (`repealed`)
3. Repealing a cited fracción (`repealedFracs`)
4. Removing a cited fracción (`missingFracs`)
5. Apartado-qualified mismatch (`B:IX` absent even when `A:IX` and `IX` exist in Apartado A)
6. Injecting a duplicate article key (`scanDups` + `isDuplicate`)
7. Corrupting the `ByteTrie` lookup oracle (`scanDups` rejects with `none`)
8. Dropping a companion fix in a legislative bill (`BillLinter.lintBill` catches the breakage)
-/

namespace MxLaw.Mutation
open MxLaw

/-- Clean 3-article baseline slice with Apartado-qualified fractions on Art. 123. -/
def cleanArticles : List MxLaw.Unit :=
  [ { key := "79", repealed := false, fracciones := ["I", "II"], incisos := [], parrafos := 3,
      sectionPath := "title:iii/chapter:ii" },
    { key := "95", repealed := false, fracciones := ["I", "II", "III"], incisos := [], parrafos := 2,
      sectionPath := "title:iii/chapter:iv" },
    { key := "123", repealed := false,
      fracciones := ["I", "IX", "A:I", "A:IX", "B:I", "B:VIII", "B:X"],
      incisos := [], parrafos := 4, sectionPath := "title:vi" } ]

def cleanRefs : List MxLaw.Ref :=
  [ { pos := 1, site := "cpeum/article:79", citedKey := "95", citedFracs := ["I", "II"] },
    { pos := 2, site := "lft/article:1", citedKey := "123", citedFracs := ["A:IX", "B:X"] } ]

def cleanTrie : ByteTrie :=
  ByteTrie.node none
    [ (49, ByteTrie.node none [(50, ByteTrie.node none [(51, ByteTrie.node (some 2) [])])]),
      (55, ByteTrie.node none [(57, ByteTrie.node (some 0) [])]),
      (57, ByteTrie.node none [(53, ByteTrie.node (some 1) [])]) ]

/-- Baseline check: the unmutated slice passes with zero faults and zero duplicates. -/
theorem baseline_is_clean :
    scanRefs cleanArticles cleanRefs =
      { misplaced := [], repealed := [], repealedFracs := [], missingFracs := [] } ∧
    scanDups cleanTrie.lookup cleanArticles = some [] := by
  decide +kernel

/-- Mutation 1: deleting cited Art. 95 (shifting Art. 123 to pos 1) is caught in `misplaced`. -/
def mutDeletedArt95 : List MxLaw.Unit :=
  cleanArticles.filter (fun u => u.key != "95")

theorem mutation_deleted_article_caught :
    (scanRefs mutDeletedArt95 [ { pos := 1, site := "cpeum/article:79", citedKey := "95", citedFracs := ["I", "II"] } ]).misplaced =
      [("cpeum/article:79", "95")] := by
  decide +kernel

/-- Mutation 2: marking cited Art. 95 repealed is caught in `repealed`. -/
def mutRepealedArt95 : List MxLaw.Unit :=
  cleanArticles.map (fun u => if u.key == "95" then { u with repealed := true } else u)

theorem mutation_repealed_article_caught :
    (scanRefs mutRepealedArt95 cleanRefs).repealed = [("cpeum/article:79", "95")] := by
  decide +kernel

/-- Mutation 3: repealing cited Art. 95 fr. II is caught in `repealedFracs`. -/
def mutRepealedFracII : List MxLaw.Unit :=
  cleanArticles.map (fun u => if u.key == "95" then { u with repealedFracciones := ["II"] } else u)

theorem mutation_repealed_fraccion_caught :
    (scanRefs mutRepealedFracII cleanRefs).repealedFracs = [("cpeum/article:79", "95", "II")] := by
  decide +kernel

/-- Mutation 4: dropping cited Art. 95 fr. II from `fracciones` is caught in `missingFracs`. -/
def mutMissingFracII : List MxLaw.Unit :=
  cleanArticles.map (fun u => if u.key == "95" then { u with fracciones := ["I", "III"] } else u)

theorem mutation_missing_fraccion_caught :
    (scanRefs mutMissingFracII cleanRefs).missingFracs = [("cpeum/article:79", "95", "II")] := by
  decide +kernel

/-- Mutation 5: citing nonexistent Apartado B fr. IX (`"B:IX"`) on Art. 123 is caught in
    `missingFracs` even though bare `"IX"` and `"A:IX"` exist in Apartado A. -/
def mutApartadoBCrossRef : List MxLaw.Ref :=
  [ { pos := 2, site := "test/article:1", citedKey := "123", citedFracs := ["B:IX"] } ]

theorem mutation_apartado_b_missing_frac_caught :
    (scanRefs cleanArticles mutApartadoBCrossRef).missingFracs =
      [("test/article:1", "123", "B:IX")] := by
  decide +kernel

/-- Mutation 6: injecting a duplicate key `"79"` at index 3 is caught by `scanDups` and
    certified genuine by `isDuplicate`. -/
def mutDupArticles : List MxLaw.Unit :=
  cleanArticles ++
    [ { key := "79", repealed := false, fracciones := [], incisos := [], parrafos := 1 } ]

theorem mutation_duplicate_key_caught :
    scanDups cleanTrie.lookup mutDupArticles = some [(3, 0)] ∧
    isDuplicate (mutDupArticles.map (·.key)) (3, 0) = true := by
  decide +kernel

/-- Mutation 7: corrupting the `ByteTrie` oracle by removing key `"95"` causes `scanDups`
    to reject the corpus with `none`. -/
def corruptedTrie : ByteTrie :=
  ByteTrie.node none
    [ (49, ByteTrie.node none [(50, ByteTrie.node none [(51, ByteTrie.node (some 2) [])])]),
      (55, ByteTrie.node none [(57, ByteTrie.node (some 0) [])]) ]

theorem mutation_corrupted_trie_rejected :
    scanDups corruptedTrie.lookup cleanArticles = none := by
  decide +kernel

/-- Mutation 8: in `MxLaw.BillLinter`, repealing CPEUM Art. 95 fr. II without the companion
    Art. 79 patch flips `newlyBrokenFracs` from empty to catching `("cpeum/article:79", "95", "II")`. -/
theorem mutation_bill_linter_rejects_unpatched_repeal :
    (BillLinter.lintBill BillLinter.cpeumPre20240915
      [BillLinter.AmendmentOp.repealFraccion "95" "II"]).newlyBrokenFracs =
      [("cpeum/article:79", "95", "II")] ∧
    (BillLinter.lintBill BillLinter.cpeumPre20240915
      [BillLinter.AmendmentOp.repealFraccion "95" "II",
       BillLinter.AmendmentOp.replaceCitedFracs "cpeum/article:79" "95" ["I", "IV", "V", "VI"]]).newlyBrokenFracs = [] := by
  decide +kernel

end MxLaw.Mutation
