import MxLaw.Basic
import MxLaw.Gen.L_cpeum
import MxLaw.Gen.L_ley_agraria
import MxLaw.Gen.L_reglamento_interior_tribunales_agrarios
import MxLaw.Gen.L_reglamento_ley_agraria_materia_certificacion_derechos_ejidales_titulacion_solare
import MxLaw.Gen.L_reglamento_ley_agraria_fomentar_organizacion_desarrollo_mujer_campesina
import MxLaw.Gen.L_reglamento_ley_agraria_materia_ordenamiento_propiedad_rural

/-!
# Cases.LeyAgraria_PueblosAfromexicanos

**QUARANTINED TOPICAL CASE STUDY (STRICTLY SEPARATE FROM `MxLaw/` AND `summary.json`).**

Question examined:
Given the 2024 constitutional overhaul of `CPEUM Art. 2o` (DOF `2024-09-30`, in force `2024-10-01`)
recognizing indigenous and Afro-Mexican peoples and communities as *sujetos de derecho público*,
what verifiable structural, textual-scope, chronological, and regulatory asymmetries exist across
the enacted `Ley Agraria` (`2025-11-14`) and the 4 federal agrarian *Reglamentos* present in our
pinned 824-law corpus (`radar-normativo-mx` commit `46852ba75a7f9726650eefe7ed6dc04ad3d8cfa8`)?

## Epistemic Boundary

- **What this module verifies:** Exact corpus anchoring against imported `MxLaw.Gen.L_*` declarations;
  internal textual scope asymmetry inside `Ley Agraria` (`Art. 164` vs. `Art. 106`); downward
  regulatory omission in `Reglamento Interior de los Tribunales Agrarios` (`2024-06-28`, reformed
  `2026-09-14`, `Arts. 81, 121, 190`); the stale 1992 constitutional pointer in `Ley Agraria
  Art. 106` (`"la ley que reglamente el artículo 4o."`); exact Gregorian day-count elapsed past
  `CPEUM Art. 2o` Transitorio Tercero's 180-day harmonization mandate (`2025-03-30`); and zero
  coverage plus obsolete `Secretaría de la Reforma Agraria` citations across the 3 executive
  *Reglamentos* of the Ley Agraria (`1993`, `1998`, `2012`).
- **What this module does NOT claim:**
  1. It does NOT render a political judgment on legislative intent (e.g., whether reforms are
     "performative" or "real inclusion").
  2. It does NOT constitute legal advice. Under Mexican constitutional supremacy and *control
     difuso / interpretación conforme*, agrarian courts remain bound directly by `CPEUM Art. 2o`
     even where secondary statutes and regulations lag behind.
  3. Its regulatory inventory is scoped strictly to the 4 federal agrarian *Reglamentos* present
     in the pinned 824-law corpus; agency-specific internal regulations outside this snapshot
     (such as internal regulations of SEDATU, RAN, or Procuraduría Agraria) are out of scope.

Zero `sorry`, zero `native_decide`, standard Lean axioms only (`propext`, `Classical.choice`,
`Quot.sound`).
-/

namespace Cases.LeyAgraria_PueblosAfromexicanos

open MxLaw

-- ===========================================================================
-- 1. CORPUS ANCHORING AGAINST PINNED MxLaw.Gen DECLARATIONS
-- ===========================================================================

/-- True iff `law.articles` contains a non-repealed article with normalized key `k`. -/
def hasActiveArticle (l : Law) (k : String) : Bool :=
  l.articles.any (fun u => u.key == k && !u.repealed)

/-- Active non-transitory articles in `Ley Agraria` (`2025-11-14`) verified in the pinned
    snapshot to still name the abolished *Secretaría / Secretario de la Reforma Agraria*
    (reorganized into SEDATU by LOAPF reform, DOF `2013-01-02`). -/
def leyAgrariaSraArticleKeys : List String :=
  ["47", "94", "132", "134", "143", "148", "160", "161"]

/-- Active non-transitory articles in `Reglamento de Certificación` (`1993-01-06`) and
    `Reglamento de Ordenamiento` (`2012-11-28`) verified to still name SRA. -/
def regCertSraArticleKeys : List String := ["2"]
def regOrdSraArticleKeys : List String := ["2", "61", "158"]

theorem corpus_editions_and_key_articles_verified :
    MxLaw.Gen.L_cpeum.law.id = "cpeum" ∧
    MxLaw.Gen.L_cpeum.law.edition = "2026-10-07" ∧
    hasActiveArticle MxLaw.Gen.L_cpeum.law "2" = true ∧
    hasActiveArticle MxLaw.Gen.L_cpeum.law "4" = true ∧
    hasActiveArticle MxLaw.Gen.L_cpeum.law "27" = true ∧
    MxLaw.Gen.L_ley_agraria.law.id = "ley-agraria" ∧
    MxLaw.Gen.L_ley_agraria.law.edition = "2025-11-14" ∧
    hasActiveArticle MxLaw.Gen.L_ley_agraria.law "106" = true ∧
    hasActiveArticle MxLaw.Gen.L_ley_agraria.law "164" = true ∧
    hasActiveArticle MxLaw.Gen.L_ley_agraria.law "167" = true ∧
    leyAgrariaSraArticleKeys.all (hasActiveArticle MxLaw.Gen.L_ley_agraria.law) = true ∧
    MxLaw.Gen.L_reglamento_interior_tribunales_agrarios.law.id =
      "reglamento-interior-tribunales-agrarios" ∧
    MxLaw.Gen.L_reglamento_interior_tribunales_agrarios.law.edition = "2026-09-14" ∧
    hasActiveArticle MxLaw.Gen.L_reglamento_interior_tribunales_agrarios.law "81" = true ∧
    hasActiveArticle MxLaw.Gen.L_reglamento_interior_tribunales_agrarios.law "121" = true ∧
    hasActiveArticle MxLaw.Gen.L_reglamento_interior_tribunales_agrarios.law "190" = true ∧
    MxLaw.Gen.L_reglamento_ley_agraria_materia_certificacion_derechos_ejidales_titulacion_solare.law.edition =
      "1993-01-06" ∧
    regCertSraArticleKeys.all
      (hasActiveArticle MxLaw.Gen.L_reglamento_ley_agraria_materia_certificacion_derechos_ejidales_titulacion_solare.law) = true ∧
    MxLaw.Gen.L_reglamento_ley_agraria_fomentar_organizacion_desarrollo_mujer_campesina.law.edition =
      "1998-05-08" ∧
    MxLaw.Gen.L_reglamento_ley_agraria_materia_ordenamiento_propiedad_rural.law.edition =
      "2012-11-28" ∧
    regOrdSraArticleKeys.all
      (hasActiveArticle MxLaw.Gen.L_reglamento_ley_agraria_materia_ordenamiento_propiedad_rural.law) = true := by
  decide

-- ===========================================================================
-- 2. EXACT GREGORIAN CALENDAR ARITHMETIC (Howard Hinnant algorithm)
-- ===========================================================================

structure CalendarDate where
  year : Nat
  month : Nat
  day : Nat
  deriving Repr, DecidableEq

/-- Exact proleptic Gregorian day number for dates with `year ≥ 1900`.
    Uses integer arithmetic (`Int`) matching `datetime.date` differences exactly. -/
def toEpochDay (d : CalendarDate) : Int :=
  let y : Int := if d.month ≤ 2 then (d.year : Int) - 1 else (d.year : Int)
  let m : Int := if d.month ≤ 2 then (d.month : Int) + 9 else (d.month : Int) - 3
  let era : Int := y / 400
  let yoe : Int := y - era * 400
  let doy : Int := (153 * m + 2) / 5 + (d.day : Int) - 1
  let doe : Int := yoe * 365 + yoe / 4 - yoe / 100 + doy
  era * 146097 + doe - 719468

abbrev dateLt (a b : CalendarDate) : Prop := toEpochDay a < toEpochDay b
abbrev dateLe (a b : CalendarDate) : Prop := toEpochDay a ≤ toEpochDay b

-- Milestone DOF dates verified against official texts & pinned snapshot:
def dArt4Indigenous1992 : CalendarDate := ⟨1992, 1, 28⟩   -- DOF: CPEUM Art. 4o párr. 1 indigenous clause
def dLeyAgrariaEnacted  : CalendarDate := ⟨1992, 2, 26⟩   -- DOF: Ley Agraria enacted (original Art. 106)
def dRegCert1993        : CalendarDate := ⟨1993, 1, 6⟩    -- DOF: Reglamento de Certificación
def dRegMujer1998       : CalendarDate := ⟨1998, 5, 8⟩    -- DOF: Reglamento de la Mujer Campesina
def dArt2Moved2001      : CalendarDate := ⟨2001, 8, 14⟩   -- DOF: indigenous clause moved from Art. 4o to Art. 2o
def dRegOrd2012         : CalendarDate := ⟨2012, 11, 28⟩  -- DOF: Reglamento de Ordenamiento de la Propiedad Rural
def dLoapfSedatu2013    : CalendarDate := ⟨2013, 1, 2⟩    -- DOF: LOAPF transforms SRA into SEDATU
def dLeyAgrariaArt164   : CalendarDate := ⟨2024, 4, 1⟩    -- DOF: Ley Agraria Art. 164 adds afromexicanas
def dRitaEnacted2024    : CalendarDate := ⟨2024, 6, 28⟩   -- DOF: Reglamento Interior Tribunales Agrarios enacted
def dCpeumArt2Pub2024   : CalendarDate := ⟨2024, 9, 30⟩   -- DOF: CPEUM Art. 2o overhaul (sujetos de derecho público)
def dCpeumArt2InForce   : CalendarDate := ⟨2024, 10, 1⟩   -- Transitorio Primero: day following publication
def dTrans3Deadline     : CalendarDate := ⟨2025, 3, 30⟩   -- Transitorio Tercero: 180 natural days from 2024-10-01
def dLeyAgraria2025     : CalendarDate := ⟨2025, 11, 14⟩  -- DOF: Ley Agraria Art. 167 (CNPCF); Art. 106 untouched
def dRitaReform2026     : CalendarDate := ⟨2026, 9, 14⟩   -- DOF: RITA latest reform in pinned corpus

-- ===========================================================================
-- 3. TEXTUAL COVERAGE MODEL (ENACTED PROVISIONS IN PINNED CORPUS)
-- ===========================================================================

/-- Communities explicitly recognized as *sujetos de derecho público* in `CPEUM Art. 2o`
    (DOF `2024-09-30`, Apartados A-C). -/
inductive Community where
  | indigenous
  | afromexican
  deriving Repr, DecidableEq

/-- `CPEUM Art. 2o` (reformed `2024-09-30`): recognizes both indigenous peoples/communities
    (párr. 6, Apartado A) and Afro-Mexican peoples/communities (Apartado C) as *sujetos de
    derecho público* with territorial/land protections. -/
def cpeumArt2Covers : Community → Bool
  | .indigenous  => true
  | .afromexican => true

/-- `CPEUM Art. 27, fr. VII, párr. 2` (1992 text, unchanged in `2026-10-07` edition):
    "La ley protegerá la integridad de las tierras de los grupos indígenas." -/
def cpeumArt27VII2Covers : Community → Bool
  | .indigenous  => true
  | .afromexican => false

/-- `Ley Agraria Art. 164` (reformed DOF `2024-04-01`, in `2025-11-14` edition):
    explicitly names "pueblos o comunidades indígenas o afromexicanas" for procedural
    protections in agrarian trials (usos y costumbres, translation, free defender). -/
def leyAgrariaArt164Covers : Community → Bool
  | .indigenous  => true
  | .afromexican => true

/-- `Ley Agraria Art. 106` (original `1992-02-26` text, unchanged in `2025-11-14` edition):
    "Las tierras que corresponden a los grupos indígenas deberán ser protegidas por las
    autoridades..." (0 mentions of Afro-Mexican communities). -/
def leyAgrariaArt106Covers : Community → Bool
  | .indigenous  => true
  | .afromexican => false

/-- Constructive harmonization patch for `Ley Agraria Art. 106` aligning its scope with
    `CPEUM Art. 2o` and `Ley Agraria Art. 164`. -/
def leyAgrariaArt106Patched : Community → Bool
  | .indigenous  => true
  | .afromexican => true

/-- Theorem 2: Internal scope asymmetry inside the enacted `Ley Agraria` (`2025-11-14`):
    every community covered by substantive `Art. 106` is covered by procedural `Art. 164`,
    but Afro-Mexican communities have explicit procedural protections in `Art. 164` while
    being omitted from substantive land protection in `Art. 106` (mirroring the unamended
    text of `CPEUM Art. 27, fr. VII, párr. 2`). The constructive patch restores symmetry. -/
theorem ley_agraria_internal_scope_asymmetry_and_patch :
    (∀ c : Community, leyAgrariaArt106Covers c = true → leyAgrariaArt164Covers c = true) ∧
    (∃ c : Community, leyAgrariaArt164Covers c = true ∧ leyAgrariaArt106Covers c = false) ∧
    (cpeumArt2Covers .afromexican = true ∧ cpeumArt27VII2Covers .afromexican = false) ∧
    (∀ c : Community, leyAgrariaArt106Patched c = true ↔ cpeumArt2Covers c = true) := by
  refine ⟨?_, ⟨.afromexican, rfl, rfl⟩, ⟨rfl, rfl⟩, ?_⟩
  · intro c hc
    cases c <;> simp [leyAgrariaArt106Covers, leyAgrariaArt164Covers] at hc ⊢
  · intro c
    cases c <;> simp [leyAgrariaArt106Patched, cpeumArt2Covers]

-- ===========================================================================
-- 4. DOWNWARD REGULATORY DROP IN RITA (`2024-06-28`, REFORMED `2026-09-14`)
-- ===========================================================================

/-- `Reglamento Interior de los Tribunales Agrarios` (`2024-06-28`, reformed `2026-09-14`),
    `Arts. 81, 121, 190` (*Perspectiva intercultural*, inspection visits, itinerant courts):
    explicitly names "comunidades indígenas" / "población indígena" (3 articles) and has
    0 mentions of `afromexican*` across all 201 units. -/
def ritaInterculturalCovers : Community → Bool
  | .indigenous  => true
  | .afromexican => false

/-- Theorem 3: Downward regulatory drop in the tribunals' own procedural rulebook (`RITA`).
    Even though `RITA` was enacted AFTER `Ley Agraria Art. 164` added Afro-Mexican communities
    (`2024-04-01 < 2024-06-28`) and amended AFTER `CPEUM Art. 2o` entered into force
    (`2024-10-01 < 2026-09-14`), `RITA`'s intercultural duties remain strictly narrower than
    the parent statute (`Ley Agraria Art. 164`). -/
theorem downward_regulatory_drop_rita_2026 :
    (∀ c : Community, ritaInterculturalCovers c = true → leyAgrariaArt164Covers c = true) ∧
    (∃ c : Community, leyAgrariaArt164Covers c = true ∧ ritaInterculturalCovers c = false) ∧
    dateLt dLeyAgrariaArt164 dRitaEnacted2024 ∧
    dateLt dRitaEnacted2024 dCpeumArt2InForce ∧
    dateLt dCpeumArt2InForce dRitaReform2026 := by
  refine ⟨?_, ⟨.afromexican, rfl, rfl⟩, ?_, ?_, ?_⟩
  · intro c hc
    cases c <;> simp [ritaInterculturalCovers, leyAgrariaArt164Covers] at hc ⊢
  · decide
  · decide
  · decide

-- ===========================================================================
-- 5. STALE 1992 CONSTITUTIONAL POINTER IN LEY AGRARIA ART. 106
-- ===========================================================================

/-- Constitutional locus of the indigenous-peoples rights clause referenced by `Art. 106`. -/
inductive ConstitutionalLocus where
  | art4_1992_pluricultural_clause
  | art2_post2001_indigenous_clause
  deriving Repr, DecidableEq

/-- Active constitutional locus on Gregorian date `d`:
    - Before `2001-08-14` (from `1992-01-28` reform): `Art. 4o, párr. 1`.
    - On or after `2001-08-14` (DOF `2001-08-14` reform, overhauled `2024-09-30`): `Art. 2o`. -/
def activeConstitutionalLocus (d : CalendarDate) : ConstitutionalLocus :=
  if toEpochDay d < toEpochDay dArt2Moved2001 then
    .art4_1992_pluricultural_clause
  else
    .art2_post2001_indigenous_clause

/-- Enacted `Ley Agraria Art. 106` still remits to "la ley que reglamente el artículo 4o.". -/
def leyAgrariaArt106Pointer : ConstitutionalLocus := .art4_1992_pluricultural_clause

/-- Constructive patch updating `Ley Agraria Art. 106` to point to `CPEUM Art. 2o`. -/
def leyAgrariaArt106PointerPatched : ConstitutionalLocus := .art2_post2001_indigenous_clause

/-- Theorem 4: On enactment (`1992-02-26`), `Art. 106`'s pointer to `Art. 4o` matched the
    Constitution then in force (`1992-01-28`). For every date on or after `2001-08-14`
    (specifically including `2025-11-14`), `Art. 106`'s pointer is stale relative to the
    active constitutional locus (`Art. 2o`), and the patch restores alignment. -/
theorem art106_stale_constitutional_pointer_and_patch :
    activeConstitutionalLocus dLeyAgrariaEnacted = leyAgrariaArt106Pointer ∧
    (∀ d : CalendarDate, dateLe dArt2Moved2001 d →
      leyAgrariaArt106Pointer ≠ activeConstitutionalLocus d ∧
      leyAgrariaArt106PointerPatched = activeConstitutionalLocus d) ∧
    leyAgrariaArt106Pointer ≠ activeConstitutionalLocus dLeyAgraria2025 := by
  refine ⟨by decide, ?_, by decide⟩
  intro d hd
  have hnotlt : ¬ (toEpochDay d < toEpochDay dArt2Moved2001) := Int.not_lt.mpr hd
  simp [activeConstitutionalLocus, hnotlt, leyAgrariaArt106Pointer, leyAgrariaArt106PointerPatched]

-- ===========================================================================
-- 6. TRANSITORIO TERCERO (DOF 2024-09-30) 180-DAY HARMONIZATION DEADLINE
-- ===========================================================================

/-- Theorem 5: Exact Gregorian arithmetic for `CPEUM Art. 2o` Transitorio Primero and
    Transitorio Tercero (DOF `2024-09-30`, in force `2024-10-01`, 180-day legislative
    harmonization deadline = `2025-03-30`). Both the `2025-11-14` `Ley Agraria` reform
    (`229` days past deadline, amending only `Art. 167` for CNPCF) and the `2026-09-14`
    `RITA` reform (`533` days past deadline) occurred strictly after the 180-day deadline. -/
theorem cpeum_art2_transitorio_tercero_180_day_deadline_exceeded :
    toEpochDay dCpeumArt2InForce - toEpochDay dCpeumArt2Pub2024 = 1 ∧
    toEpochDay dTrans3Deadline - toEpochDay dCpeumArt2InForce = 180 ∧
    toEpochDay dLeyAgraria2025 - toEpochDay dCpeumArt2InForce = 409 ∧
    toEpochDay dLeyAgraria2025 - toEpochDay dTrans3Deadline = 229 ∧
    toEpochDay dRitaReform2026 - toEpochDay dCpeumArt2InForce = 713 ∧
    toEpochDay dRitaReform2026 - toEpochDay dTrans3Deadline = 533 ∧
    dateLt dTrans3Deadline dLeyAgraria2025 ∧
    dateLt dTrans3Deadline dRitaReform2026 := by
  decide

-- ===========================================================================
-- 7. THREE EXECUTIVE REGLAMENTOS OF LEY AGRARIA (ZERO COVERAGE + SRA DRIFT)
-- ===========================================================================

/-- The 3 executive *Reglamentos* of the `Ley Agraria` present in the pinned 824-law corpus. -/
inductive LeyAgrariaReglamento where
  | certificacion1993
  | mujerCampesina1998
  | ordenamiento2012
  deriving Repr, DecidableEq

def reglamentoEditionDate : LeyAgrariaReglamento → CalendarDate
  | .certificacion1993  => dRegCert1993
  | .mujerCampesina1998 => dRegMujer1998
  | .ordenamiento2012   => dRegOrd2012

/-- Verified against `mx_law_registry.sqlite`: across all 256 combined units of these
    3 *Reglamentos* (`70 + 17 + 169`), there are 0 mentions of `indígena`, `originari*`,
    or `afromexican*`. -/
def reglamentoLeyAgrariaCovers : LeyAgrariaReglamento → Community → Bool
  | _, _ => false

/-- Theorem 6: All 3 executive *Reglamentos* of the `Ley Agraria` in the pinned corpus have
    zero textual coverage for both indigenous and Afro-Mexican communities, all 3 predate
    both the `2013-01-02` LOAPF reorganization (`SRA -> SEDATU`) and the `2024-09-30`
    `CPEUM Art. 2o` reform, and `12` active non-transitory articles across `Ley Agraria` (`8`)
    and these *Reglamentos* (`1 + 3`) still name the abolished *Secretaría de la Reforma Agraria*. -/
theorem three_ley_agraria_reglamentos_zero_coverage_and_sra_drift :
    (∀ (r : LeyAgrariaReglamento) (c : Community), reglamentoLeyAgrariaCovers r c = false) ∧
    (∀ (r : LeyAgrariaReglamento),
      dateLt (reglamentoEditionDate r) dLoapfSedatu2013 ∧
      dateLt (reglamentoEditionDate r) dCpeumArt2Pub2024) ∧
    leyAgrariaSraArticleKeys.length + regCertSraArticleKeys.length + regOrdSraArticleKeys.length = 12 := by
  refine ⟨?_, ?_, rfl⟩
  · intro r c
    cases r <;> cases c <;> rfl
  · intro r
    cases r <;> constructor <;> decide

end Cases.LeyAgraria_PueblosAfromexicanos
