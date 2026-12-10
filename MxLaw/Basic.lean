/-!
# MxLaw.Basic: Mexican law as structural data, fast O(N + M) checks, and soundness/completeness proofs

Each text (ley, código, reglamento, constitución) is represented as a list of `articles` and a list
of `transitorios` in document order. Each `Unit` carries its normalised article `key` (e.g.
`"33-bis"`), whether the consolidated text marks it `repealed` («Se deroga»), the markers of its
`fracciones`, which of those fracciones are individually marked repealed (`repealedFracciones`),
its `incisos`, and its paragraph count.

References (`Ref`) are explicit article citations extracted from the text by pattern matching
(«artículo 985», «artículos 2302, 2305 y 2316», «fracciones I, II, IV, V y VI del artículo 95»).
Mexican official texts carry no citation markup, so every reference here is an extraction, not a tag.

To keep Lean 4 kernel checking laptop-friendly even on 3,500-article civil codes:
1. `scanRefs` walks `articles` and position-sorted `refs` in a **single O(N + M) pass**, checking
   article resolution, repealed article targets, repealed fracción targets, and missing fracciones
   simultaneously.
2. `scanDups` walks `articles` once against a UTF-8 `ByteTrie` oracle, certifying **both**
   completeness of `duplicate_keys` (no duplicate article number was missed) **and** key-absence
   soundness (every unresolved key occurs nowhere in `articles`).
3. Every meta-theorem below is proven once by structural induction in core Lean 4 (no Mathlib,
   no `sorry`, no `native_decide`).
-/

namespace MxLaw

/-- One article or transitorio. `key` is the normalised number; `sectionPath` records its
    structural AST path (`book/.../title/.../chapter/.../section/...`) when parsed. -/
structure Unit where
  key : String
  repealed : Bool
  fracciones : List String
  repealedFracciones : List String := []
  incisos : List String
  parrafos : Nat
  sectionPath : String := ""
  deriving Repr, DecidableEq

/-- One text: its identifier in radar-normativo-mx, edition date, AST section paths,
    articles and transitorios in document order. -/
structure Law where
  id : String
  edition : String := ""
  sections : List String := []
  articles : List Unit
  transitorios : List Unit
  deriving Repr, DecidableEq

/-- An incoming reference to a text, carrying the generator's claimed article index `pos`,
    citing `site` (`"law_id/unit_id"`), `citedKey`, and normalised `citedFracs`. -/
structure Ref where
  pos : Nat
  site : String
  citedKey : String
  citedFracs : List String := []
  deriving Repr, DecidableEq

/-- Output of the single-pass `scanRefs` kernel check. -/
structure ScanOut where
  misplaced : List (String × String)
  repealed : List (String × String)
  repealedFracs : List (String × String × String)
  missingFracs : List (String × String × String)
  deriving Repr, DecidableEq

/-- UTF-8 byte trie mapping an article key to its first position in `articles`.
    Using raw UTF-8 bytes (`String.toByteArray.data.toList`) avoids UTF-8 decoding in the kernel. -/
inductive ByteTrie where
  | node (val : Option Nat) (children : List (UInt8 × ByteTrie))

def findByte (b : UInt8) : List (UInt8 × ByteTrie) → Option ByteTrie
  | [] => none
  | (b', t) :: rest => if b == b' then some t else findByte b rest

def ByteTrie.lookupBytes : ByteTrie → List UInt8 → Option Nat
  | .node val _, [] => val
  | .node _ ch, b :: bs =>
    match findByte b ch with
    | none => none
    | some sub => sub.lookupBytes bs

def ByteTrie.lookup (t : ByteTrie) (s : String) : Option Nat :=
  t.lookupBytes s.toByteArray.data.toList

def keys (l : Law) : List String := l.articles.map (·.key)

/-- Check each cited fracción of a resolved reference against an active target article `u`. -/
def checkFracs (u : Unit) (site citedKey : String) :
    List String → List (String × String × String) → List (String × String × String) →
    List (String × String × String) × List (String × String × String)
  | [], rfr, mfr => (rfr, mfr)
  | fr :: frs, rfr, mfr =>
    let rfr' := if u.repealedFracciones.contains fr then (site, citedKey, fr) :: rfr else rfr
    let mfr' := if !u.repealedFracciones.contains fr && !u.fracciones.contains fr then (site, citedKey, fr) :: mfr else mfr
    checkFracs u site citedKey frs rfr' mfr'

/-- Consume all leading references targeting article index `i` (structurally recursive on `rs`). -/
def takeAt (i : Nat) (u : Unit) :
    List Ref →
    List (String × String) → List (String × String) →
    List (String × String × String) → List (String × String × String) →
    List Ref × List (String × String) × List (String × String) ×
    List (String × String × String) × List (String × String × String)
  | [], misp, rep, rfr, mfr => ([], misp, rep, rfr, mfr)
  | r :: rs, misp, rep, rfr, mfr =>
    if r.pos == i then
      if u.key == r.citedKey then
        let rep' := if u.repealed then (r.site, r.citedKey) :: rep else rep
        let (rfr', mfr') :=
          if !u.repealed && !u.fracciones.isEmpty && !r.citedFracs.isEmpty then
            checkFracs u r.site r.citedKey r.citedFracs rfr mfr
          else
            (rfr, mfr)
        takeAt i u rs misp rep' rfr' mfr'
      else
        takeAt i u rs ((r.site, r.citedKey) :: misp) rep rfr mfr
    else if r.pos < i then
      takeAt i u rs ((r.site, r.citedKey) :: misp) rep rfr mfr
    else
      (r :: rs, misp, rep, rfr, mfr)

/-- Single-pass O(N + M) scan over `articles` and `refs` sorted by `pos`. -/
def scanRefsGo :
    Nat → List Unit → List Ref →
    List (String × String) → List (String × String) →
    List (String × String × String) → List (String × String × String) →
    ScanOut
  | _, [], rs, misp, rep, rfr, mfr =>
    { misplaced := misp.reverse ++ rs.map (fun r => (r.site, r.citedKey))
      repealed := rep.reverse
      repealedFracs := rfr.reverse
      missingFracs := mfr.reverse }
  | i, u :: us, rs, misp, rep, rfr, mfr =>
    let (rs', misp', rep', rfr', mfr') := takeAt i u rs misp rep rfr mfr
    scanRefsGo (i + 1) us rs' misp' rep' rfr' mfr'

def scanRefs (us : List Unit) (rs : List Ref) : ScanOut :=
  scanRefsGo 0 us rs [] [] [] []

/-- Single-pass check of every article key against an index oracle `f : String → Option Nat`.
    Returns `some dups` iff every article key maps to either its own index (first occurrence)
    or a strictly earlier index `j < i` (recorded as `(i, j)` in `dups`). -/
def scanDupsGo (f : String → Option Nat) :
    Nat → List Unit → List (Nat × Nat) → Option (List (Nat × Nat))
  | _, [], acc => some acc.reverse
  | i, u :: us, acc =>
    match f u.key with
    | none => none
    | some j =>
      if j == i then scanDupsGo f (i + 1) us acc
      else if j < i then scanDupsGo f (i + 1) us ((i, j) :: acc)
      else none

def scanDups (f : String → Option Nat) (us : List Unit) : Option (List (Nat × Nat)) :=
  scanDupsGo f 0 us []

/-- A claimed duplicate `(later, earlier)` is genuine: `earlier < later` and both carry one key. -/
def isDuplicate (ks : List String) (d : Nat × Nat) : Bool :=
  d.2 < d.1 && (match ks[d.1]?, ks[d.2]? with
    | some a, some b => a == b
    | _, _ => false)

def subdivisions (l : Law) : Nat :=
  (l.articles ++ l.transitorios).foldl (fun n u => n + u.fracciones.length + u.incisos.length) 0

/-! ## Proven Meta-Theorems (Soundness & Completeness) -/

theorem takeAt_spec (i : Nat) (u : Unit) (rs : List Ref)
    (misp rep : List (String × String))
    (rfr mfr : List (String × String × String)) :
    let (rs', misp', _, _, _) := takeAt i u rs misp rep rfr mfr
    (∀ x ∈ misp, x ∈ misp') ∧
    (∀ r ∈ rs, r ∈ rs' ∨ (r.site, r.citedKey) ∈ misp' ∨ (r.pos = i ∧ u.key = r.citedKey)) := by
  induction rs generalizing misp rep rfr mfr with
  | nil =>
    simp [takeAt]
  | cons r rs ih =>
    simp only [takeAt]
    split
    · rename_i hpos
      split
      · rename_i hkey
        have hpos' : r.pos = i := by simpa [beq_iff_eq] using hpos
        have hkey' : u.key = r.citedKey := by simpa [beq_iff_eq] using hkey
        generalize hcf : (if !u.repealed && !u.fracciones.isEmpty && !r.citedFracs.isEmpty then
            checkFracs u r.site r.citedKey r.citedFracs rfr mfr else (rfr, mfr)) = cfRes
        rcases cfRes with ⟨rfr', mfr'⟩
        obtain ⟨hsub, hrest⟩ := ih misp (if u.repealed then (r.site, r.citedKey) :: rep else rep) rfr' mfr'
        refine ⟨hsub, ?_⟩
        intro r' hr'
        rcases List.mem_cons.mp hr' with rfl | hmem
        · exact Or.inr (Or.inr ⟨hpos', hkey'⟩)
        · exact hrest r' hmem
      · obtain ⟨hsub, hrest⟩ := ih ((r.site, r.citedKey) :: misp) rep rfr mfr
        refine ⟨fun x hx => hsub x (List.mem_cons_of_mem _ hx), ?_⟩
        intro r' hr'
        rcases List.mem_cons.mp hr' with rfl | hmem
        · exact Or.inr (Or.inl (hsub _ (List.mem_cons_self ..)))
        · exact hrest r' hmem
    · split
      · obtain ⟨hsub, hrest⟩ := ih ((r.site, r.citedKey) :: misp) rep rfr mfr
        refine ⟨fun x hx => hsub x (List.mem_cons_of_mem _ hx), ?_⟩
        intro r' hr'
        rcases List.mem_cons.mp hr' with rfl | hmem
        · exact Or.inr (Or.inl (hsub _ (List.mem_cons_self ..)))
        · exact hrest r' hmem
      · refine ⟨fun x hx => hx, ?_⟩
        intro r' hr'
        exact Or.inl hr'

theorem scanRefsGo_misp_subset (k : Nat) (us : List Unit) (rs : List Ref)
    (misp rep : List (String × String))
    (rfr mfr : List (String × String × String)) :
    ∀ x ∈ misp, x ∈ (scanRefsGo k us rs misp rep rfr mfr).misplaced := by
  induction us generalizing k rs misp rep rfr mfr with
  | nil =>
    intro x hx
    simp [scanRefsGo, List.mem_reverse.mpr hx]
  | cons u us ih =>
    simp only [scanRefsGo]
    have hspec := takeAt_spec k u rs misp rep rfr mfr
    generalize hta : takeAt k u rs misp rep rfr mfr = res at hspec ⊢
    rcases res with ⟨rs', misp', rep', rfr', mfr'⟩
    intro x hx
    exact ih (k + 1) rs' misp' rep' rfr' mfr' x (hspec.1 x hx)

theorem scanRefsGo_resolved_sound (k : Nat) (us : List Unit) (rs : List Ref)
    (misp rep : List (String × String))
    (rfr mfr : List (String × String × String)) :
    ∀ r ∈ rs, (r.site, r.citedKey) ∉ (scanRefsGo k us rs misp rep rfr mfr).misplaced →
      ∃ idx u, r.pos = k + idx ∧ us[idx]? = some u ∧ u.key = r.citedKey := by
  induction us generalizing k rs misp rep rfr mfr with
  | nil =>
    intro r hr hnot
    exfalso
    apply hnot
    simp only [scanRefsGo, List.mem_append, List.mem_map]
    right
    exact ⟨r, hr, rfl⟩
  | cons u us ih =>
    intro r hr hnot
    simp only [scanRefsGo] at hnot
    have hspec := takeAt_spec k u rs misp rep rfr mfr
    generalize hta : takeAt k u rs misp rep rfr mfr = res at hspec hnot
    rcases res with ⟨rs', misp', rep', rfr', mfr'⟩
    rcases hspec.2 r hr with hrem | hmisp | ⟨hpos, hkey⟩
    · obtain ⟨idx, u', hpos', hget', hkey'⟩ := ih (k + 1) rs' misp' rep' rfr' mfr' r hrem hnot
      exact ⟨idx + 1, u', by omega, by simpa using hget', hkey'⟩
    · exfalso
      exact hnot (scanRefsGo_misp_subset (k + 1) us rs' misp' rep' rfr' mfr' _ hmisp)
    · exact ⟨0, u, by omega, rfl, hkey⟩

/-- **Resolution Soundness**: any reference `r ∈ refs` not reported in `(scanRefs us refs).misplaced`
    genuinely points to an article `u` at `us[r.pos]?` with `u.key = r.citedKey`. -/
theorem resolved_of_not_misplaced (us : List Unit) (refs : List Ref) (r : Ref)
    (hr : r ∈ refs) (hnot : (r.site, r.citedKey) ∉ (scanRefs us refs).misplaced) :
    ∃ u, us[r.pos]? = some u ∧ u.key = r.citedKey := by
  obtain ⟨idx, u, hpos, hget, hkey⟩ := scanRefsGo_resolved_sound 0 us refs [] [] [] [] r hr hnot
  have : r.pos = idx := by omega
  subst this
  exact ⟨u, hget, hkey⟩

/-- **Zero-Misplaced Corollary**: when `(scanRefs us refs).misplaced = []`, every incoming reference
    resolves to an existing article in `us` with the exact cited key. -/
theorem all_refs_resolved_of_nil (us : List Unit) (refs : List Ref)
    (hnil : (scanRefs us refs).misplaced = []) :
    ∀ r ∈ refs, ∃ u, us[r.pos]? = some u ∧ u.key = r.citedKey := by
  intro r hr
  exact resolved_of_not_misplaced us refs r hr (by rw [hnil]; simp)

theorem scanDupsGo_acc_subset (f : String → Option Nat) (k : Nat) (us : List Unit)
    (acc dups : List (Nat × Nat))
    (h : scanDupsGo f k us acc = some dups) :
    ∀ x ∈ acc, x ∈ dups := by
  induction us generalizing k acc with
  | nil =>
    simp [scanDupsGo] at h
    subst h
    intro x hx
    exact List.mem_reverse.mpr hx
  | cons u us ih =>
    simp only [scanDupsGo] at h
    cases hf : f u.key with
    | none => simp [hf] at h
    | some j =>
      simp only [hf] at h
      split at h
      · exact ih (k + 1) acc h
      · split at h
        · intro x hx
          exact ih (k + 1) ((k, j) :: acc) h x (List.mem_cons_of_mem _ hx)
        · simp at h

theorem scanDupsGo_spec (f : String → Option Nat) (k : Nat) (us : List Unit)
    (acc dups : List (Nat × Nat))
    (h : scanDupsGo f k us acc = some dups) :
    ∀ (idx : Nat) (u : Unit), us[idx]? = some u →
      ∃ j, f u.key = some j ∧ (j = k + idx ∨ (j < k + idx ∧ (k + idx, j) ∈ dups)) := by
  induction us generalizing k acc with
  | nil =>
    intro idx u hget
    simp at hget
  | cons u₀ us ih =>
    simp only [scanDupsGo] at h
    cases hf : f u₀.key with
    | none => simp [hf] at h
    | some j₀ =>
      simp only [hf] at h
      intro idx u hget
      cases idx with
      | zero =>
        simp at hget
        subst hget
        refine ⟨j₀, hf, ?_⟩
        split at h
        · rename_i heq
          left
          simp [beq_iff_eq] at heq
          omega
        · split at h
          · rename_i hlt
            right
            refine ⟨by omega, ?_⟩
            have hmem := scanDupsGo_acc_subset f (k + 1) us ((k, j₀) :: acc) dups h (k, j₀) (by simp)
            simpa using hmem
          · simp at h
      | succ n =>
        simp at hget
        have hstep : ∀ acc', scanDupsGo f (k + 1) us acc' = some dups →
            ∃ j, f u.key = some j ∧ (j = k + (n + 1) ∨ (j < k + (n + 1) ∧ (k + (n + 1), j) ∈ dups)) := by
          intro acc' h'
          obtain ⟨j, hfj, hor⟩ := ih (k + 1) acc' h' n u hget
          refine ⟨j, hfj, ?_⟩
          have heq : k + 1 + n = k + (n + 1) := by omega
          rw [← heq]
          exact hor
        split at h
        · exact hstep acc h
        · split at h
          · exact hstep ((k, j₀) :: acc) h
          · simp at h

/-- **Oracle Absent Soundness**: if `scanDups f us = some dups` and `f key = none`,
    then `key` occurs nowhere in `us`. -/
theorem absent_of_scanDups (f : String → Option Nat) (us : List Unit) (dups : List (Nat × Nat))
    (h : scanDups f us = some dups) (key : String) (hnone : f key = none) :
    ∀ u ∈ us, u.key ≠ key := by
  intro u hmem heq
  obtain ⟨idx, hget⟩ := List.mem_iff_getElem?.mp hmem
  obtain ⟨j, hfj, _⟩ := scanDupsGo_spec f 0 us [] dups h idx u hget
  rw [heq, hnone] at hfj
  cases hfj

/-- **Duplicate Completeness**: if `scanDups f us = some dups`, then for any two distinct
    positions `i₁ < i₂` carrying the same article key, `(i₂, j)` is recorded in `dups`
    for some earlier `j < i₂`. -/
theorem duplicates_complete (f : String → Option Nat) (us : List Unit) (dups : List (Nat × Nat))
    (h : scanDups f us = some dups)
    {i₁ i₂ : Nat} {u₁ u₂ : Unit}
    (hlt : i₁ < i₂)
    (h₁ : us[i₁]? = some u₁) (h₂ : us[i₂]? = some u₂) (hkey : u₁.key = u₂.key) :
    ∃ j < i₂, (i₂, j) ∈ dups := by
  obtain ⟨j₁, hf₁, hor₁⟩ := scanDupsGo_spec f 0 us [] dups h i₁ u₁ h₁
  obtain ⟨j₂, hf₂, hor₂⟩ := scanDupsGo_spec f 0 us [] dups h i₂ u₂ h₂
  rw [← hkey, hf₁] at hf₂
  injection hf₂ with hjeq
  subst hjeq
  have hjle : j₁ ≤ i₁ := by
    rcases hor₁ with rfl | ⟨h', _⟩ <;> omega
  rcases hor₂ with h₂eq | ⟨h₂lt, hmem⟩
  · omega
  · exact ⟨j₁, by omega, by simpa using hmem⟩

/-- **Unique Keys Corollary**: if `scanDups f us = some []`, then all article keys in `us`
    are pairwise distinct. -/
theorem keys_unique_of_scanDups_nil (f : String → Option Nat) (us : List Unit)
    (h : scanDups f us = some [])
    {i₁ i₂ : Nat} {u₁ u₂ : Unit}
    (h₁ : us[i₁]? = some u₁) (h₂ : us[i₂]? = some u₂) (hkey : u₁.key = u₂.key) :
    i₁ = i₂ := by
  by_cases hlt : i₁ < i₂
  · obtain ⟨_, _, hmem⟩ := duplicates_complete f us [] h hlt h₁ h₂ hkey
    cases hmem
  · by_cases hgt : i₂ < i₁
    · obtain ⟨_, _, hmem⟩ := duplicates_complete f us [] h hgt h₂ h₁ hkey.symm
      cases hmem
    · omega

/-- **Duplicate Soundness**: if `isDuplicate ks (later, earlier) = true`, then `earlier < later`
    and both positions exist in `ks` with the exact same key. -/
theorem isDuplicate_sound (ks : List String) (d : Nat × Nat)
    (h : isDuplicate ks d = true) :
    d.2 < d.1 ∧ ∃ k, ks[d.1]? = some k ∧ ks[d.2]? = some k := by
  simp only [isDuplicate, Bool.and_eq_true, decide_eq_true_eq] at h
  rcases h with ⟨hlt, hmatch⟩
  refine ⟨hlt, ?_⟩
  cases h1 : ks[d.1]? with
  | none => simp [h1] at hmatch
  | some a =>
    cases h2 : ks[d.2]? with
    | none => simp [h1, h2] at hmatch
    | some b =>
      simp [h1, h2, beq_iff_eq] at hmatch
      exact ⟨a, rfl, by rw [hmatch]⟩

end MxLaw
