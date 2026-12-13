import MxLaw.Basic
import MxLaw.Gen.L_cpeum
import MxLaw.Gen.L_ley_agraria
import MxLaw.Gen.L_ley_organica_de_los_tribunales_agrarios
import MxLaw.Gen.L_reglamento_interior_tribunales_agrarios
import MxLaw.Gen.L_reglamento_ley_agraria_materia_certificacion_derechos_ejidales_titulacion_solare
import MxLaw.Gen.L_reglamento_ley_agraria_fomentar_organizacion_desarrollo_mujer_campesina
import MxLaw.Gen.L_reglamento_ley_agraria_materia_ordenamiento_propiedad_rural

/-!
# Cases.LeyAgraria_PueblosAfromexicanos

**QUARANTINED TOPICAL CASE STUDY (STRICTLY SEPARATE FROM `MxLaw/` AND `summary.json`).**

Question examined:
Given the 2024 constitutional overhaul of `CPEUM Art. 2o` (DOF `2024-09-30`, effective `2024-10-01`)
recognizing indigenous and Afro-Mexican peoples and communities as *sujetos de derecho público*,
what verifiable structural, explicit-naming, chronological, and legacy-terminology asymmetries exist
across the enacted `Ley Agraria` (`2025-11-14`), `Ley Orgánica de los Tribunales Agrarios`
(`1998-01-23`), and the 4 federal agrarian *Reglamentos* present in our pinned 824-law corpus
(`radar-normativo-mx` commit `46852ba75a7f9726650eefe7ed6dc04ad3d8cfa8`)?

## Epistemic Boundary (Reviewed Textual Premises vs. Kernel-Verified Consequences)

- **Directly kernel-verified against imported `MxLaw.Gen.L_*` data (no external assumptions):**
  1. All 7 instrument IDs, edition dates, exact article counts, exact transitorio counts, and
     non-repealed presence of every cited provision (`CPEUM` Arts. `2`, `4`, `27`; `Ley Agraria`
     Arts. `99`, `106`, `164`, `167` + 8 active SRA-citing articles; `LOTA` Art. `8`; `RITA` Arts.
     `1`, `2`, `81`, `121`, `188`, `190`, `191`, `192`; and the 3 executive *Reglamentos* of the
     `Ley Agraria` + 4 active SRA-citing articles).
  2. Exact presence in `MxLaw.Gen.L_cpeum.refs` of the extracted citation from
     `ley-agraria/article:106` to `CPEUM Art. 27, fr. VII` (noting explicitly in the manifest that
     the automated extractor resolved `Art. 106`'s `"artículo 4o."` internally to `ley-agraria`,
     a known parser discrepancy documented alongside the verbatim text).
  3. Exact `List.Nodup` uniqueness of all 12 active SRA-citing article keys (`8` statutory + `4`
     regulatory) and exact proleptic Gregorian calendar arithmetic (`toEpochDay`) for publication
     vs. effective dates and calendar-day offsets.
- **Reviewed textual premises (verified against `mx_law_registry.sqlite` via pinned `compiler_urn`
  and `body_sha256` digests in `reviews/cases/ley_agraria_pueblos_afromexicanos.json`, then encoded
  as typed predicates whose logical consequences and constructive patches Lean checks):**
  - Explicit-naming coverage of indigenous vs. Afro-Mexican communities in `CPEUM Art. 2o`
    (párr. 6, Apartado A fr. VIII, Apartado C extending preceding rights *en lo conducente*, and
    Apartado D on women's rights), `CPEUM Art. 27 fr. VII párr. 2`, `Ley Agraria Arts. 106 & 164`,
    `RITA Arts. 81, 121, 190`, and the 3 pre-2013 *Reglamentos* of the `Ley Agraria`.
  - Note on `CPEUM Art. 4o`: current `Art. 4o` mentions indigenous and Afro-Mexican peoples in its
    native-maize paragraph, not the 1992 pluricultural land-protection clause that moved to `Art. 2o`
    effective `2001-08-15`.
  - Note on `RITA` legal authority: `RITA` Art. 1 implements `Ley Orgánica de los Tribunales
    Agrarios` (whose Art. 8 fr. X authorizes the Tribunal Superior Agrario to approve `RITA`);
    `RITA` Arts. 2 and 188 incorporate adherence to the `Ley Agraria`, and Arts. 191-192 provide
    general vulnerability protections. The `2026-09-14` `RITA` amendment modified Arts. 2, 10,
    157 bis, and 197.
  - Note on `SRA -> SEDATU` succession: LOAPF reform (DOF `2013-01-02`, Transitorio Quinto) legally
    redirects legacy `Secretaría de la Reforma Agraria` references to `SEDATU`; these 12 active
    articles represent legacy statutory/regulatory terminology drift, not ineffective authority.
- **What this module does NOT claim:**
  1. No political judgment on legislative intent ("performative" vs. "substantive" inclusion).
  2. Not legal advice. Under Mexican constitutional supremacy and *control difuso / interpretación
     conforme*, agrarian tribunals remain bound directly by `CPEUM Art. 2o`.
  3. Scoped strictly to the 7 agrarian/constitutional instruments in our pinned 824-law corpus;
     internal regulations of SEDATU, RAN, or Procuraduría Agraria outside this snapshot are out of
     scope.

Zero `sorry`, zero `native_decide`, standard Lean axioms only (`propext`, `Classical.choice`,
`Quot.sound`).
-/

namespace Cases.LeyAgraria_PueblosAfromexicanos

set_option maxRecDepth 100000

open MxLaw

-- ===========================================================================
-- 1. CORPUS ANCHORING AGAINST PINNED MxLaw.Gen DECLARATIONS (ALL 7 LAWS)
-- ===========================================================================

/-- True iff `law.articles` contains a non-repealed article with normalized key `k`. -/
def hasActiveArticle (l : Law) (k : String) : Bool :=
  l.articles.any (fun u => u.key == k && !u.repealed)

/-- Active non-transitory articles in `Ley Agraria` (`2025-11-14`) verified against
    `mx_law_registry.sqlite` to still name the legacy *Secretaría / Secretario de la Reforma
    Agraria* (legally redirected to SEDATU by LOAPF DOF `2013-01-02`, Transitorio Quinto). -/
def leyAgrariaSraArticleKeys : List String :=
  ["47", "94", "132", "134", "143", "148", "160", "161"]

/-- Active non-transitory articles in `Reglamento de Certificación` (`1993-01-06`) and
    `Reglamento de Ordenamiento` (`2012-11-28`) verified to still name SRA. -/
def regCertSraArticleKeys : List String := ["2"]
def regOrdSraArticleKeys : List String := ["2", "61", "158"]

/-- Theorem 1: Directly kernel-verified corpus anchoring across all 7 imported `MxLaw.Gen.L_*`
    declarations: exact `id`, `edition`, `articles.length`, `transitorios.length`, active target
    articles, `List.Nodup` uniqueness of the SRA key lists, and the `L_cpeum.refs` citation from
    `ley-agraria/article:106` to `CPEUM Art. 27 fr. VII`. -/
theorem corpus_editions_and_key_articles_verified :
    -- 1. CPEUM (2026-10-07, 136 articles + 19 transitorios = 155 units)
    MxLaw.Gen.L_cpeum.law.id = "cpeum" ∧
    MxLaw.Gen.L_cpeum.law.edition = "2026-10-07" ∧
    MxLaw.Gen.L_cpeum.law.articles.length = 136 ∧
    MxLaw.Gen.L_cpeum.law.transitorios.length = 19 ∧
    hasActiveArticle MxLaw.Gen.L_cpeum.law "2" = true ∧
    hasActiveArticle MxLaw.Gen.L_cpeum.law "4" = true ∧
    hasActiveArticle MxLaw.Gen.L_cpeum.law "27" = true ∧
    MxLaw.Gen.L_cpeum.refs.any (fun r =>
      r.site == "ley-agraria/article:106" && r.citedKey == "27" && r.citedFracs == ["VII"]) = true ∧
    -- 2. Ley Agraria (2025-11-14, 201 articles + 8 transitorios = 209 units)
    MxLaw.Gen.L_ley_agraria.law.id = "ley-agraria" ∧
    MxLaw.Gen.L_ley_agraria.law.edition = "2025-11-14" ∧
    MxLaw.Gen.L_ley_agraria.law.articles.length = 201 ∧
    MxLaw.Gen.L_ley_agraria.law.transitorios.length = 8 ∧
    hasActiveArticle MxLaw.Gen.L_ley_agraria.law "99" = true ∧
    hasActiveArticle MxLaw.Gen.L_ley_agraria.law "106" = true ∧
    hasActiveArticle MxLaw.Gen.L_ley_agraria.law "164" = true ∧
    hasActiveArticle MxLaw.Gen.L_ley_agraria.law "167" = true ∧
    leyAgrariaSraArticleKeys.all (hasActiveArticle MxLaw.Gen.L_ley_agraria.law) = true ∧
    leyAgrariaSraArticleKeys.Nodup ∧
    -- 3. Ley Orgánica de los Tribunales Agrarios (1998-01-23, 30 articles + 5 transitorios = 35 units)
    MxLaw.Gen.L_ley_organica_de_los_tribunales_agrarios.law.id =
      "ley-organica-de-los-tribunales-agrarios" ∧
    MxLaw.Gen.L_ley_organica_de_los_tribunales_agrarios.law.edition = "1998-01-23" ∧
    MxLaw.Gen.L_ley_organica_de_los_tribunales_agrarios.law.articles.length = 30 ∧
    MxLaw.Gen.L_ley_organica_de_los_tribunales_agrarios.law.transitorios.length = 5 ∧
    hasActiveArticle MxLaw.Gen.L_ley_organica_de_los_tribunales_agrarios.law "8" = true ∧
    -- 4. Reglamento Interior de los Tribunales Agrarios (2026-09-14, 198 articles + 3 transitorios = 201 units)
    MxLaw.Gen.L_reglamento_interior_tribunales_agrarios.law.id =
      "reglamento-interior-tribunales-agrarios" ∧
    MxLaw.Gen.L_reglamento_interior_tribunales_agrarios.law.edition = "2026-09-14" ∧
    MxLaw.Gen.L_reglamento_interior_tribunales_agrarios.law.articles.length = 198 ∧
    MxLaw.Gen.L_reglamento_interior_tribunales_agrarios.law.transitorios.length = 3 ∧
    ["1", "2", "81", "121", "188", "190", "191", "192"].all
      (hasActiveArticle MxLaw.Gen.L_reglamento_interior_tribunales_agrarios.law) = true ∧
    -- 5. Reglamento de Certificación (1993-01-06, 68 articles + 2 transitorios = 70 units)
    MxLaw.Gen.L_reglamento_ley_agraria_materia_certificacion_derechos_ejidales_titulacion_solare.law.id =
      "reglamento-ley-agraria-materia-certificacion-derechos-ejidales-titulacion-solare" ∧
    MxLaw.Gen.L_reglamento_ley_agraria_materia_certificacion_derechos_ejidales_titulacion_solare.law.edition =
      "1993-01-06" ∧
    MxLaw.Gen.L_reglamento_ley_agraria_materia_certificacion_derechos_ejidales_titulacion_solare.law.articles.length = 68 ∧
    MxLaw.Gen.L_reglamento_ley_agraria_materia_certificacion_derechos_ejidales_titulacion_solare.law.transitorios.length = 2 ∧
    regCertSraArticleKeys.all
      (hasActiveArticle MxLaw.Gen.L_reglamento_ley_agraria_materia_certificacion_derechos_ejidales_titulacion_solare.law) = true ∧
    regCertSraArticleKeys.Nodup ∧
    -- 6. Reglamento Mujer Campesina (1998-05-08, 15 articles + 2 transitorios = 17 units)
    MxLaw.Gen.L_reglamento_ley_agraria_fomentar_organizacion_desarrollo_mujer_campesina.law.id =
      "reglamento-ley-agraria-fomentar-organizacion-desarrollo-mujer-campesina" ∧
    MxLaw.Gen.L_reglamento_ley_agraria_fomentar_organizacion_desarrollo_mujer_campesina.law.edition =
      "1998-05-08" ∧
    MxLaw.Gen.L_reglamento_ley_agraria_fomentar_organizacion_desarrollo_mujer_campesina.law.articles.length = 15 ∧
    MxLaw.Gen.L_reglamento_ley_agraria_fomentar_organizacion_desarrollo_mujer_campesina.law.transitorios.length = 2 ∧
    -- 7. Reglamento Ordenamiento Propiedad Rural (2012-11-28, 164 articles + 5 transitorios = 169 units)
    MxLaw.Gen.L_reglamento_ley_agraria_materia_ordenamiento_propiedad_rural.law.id =
      "reglamento-ley-agraria-materia-ordenamiento-propiedad-rural" ∧
    MxLaw.Gen.L_reglamento_ley_agraria_materia_ordenamiento_propiedad_rural.law.edition =
      "2012-11-28" ∧
    MxLaw.Gen.L_reglamento_ley_agraria_materia_ordenamiento_propiedad_rural.law.articles.length = 164 ∧
    MxLaw.Gen.L_reglamento_ley_agraria_materia_ordenamiento_propiedad_rural.law.transitorios.length = 5 ∧
    regOrdSraArticleKeys.all
      (hasActiveArticle MxLaw.Gen.L_reglamento_ley_agraria_materia_ordenamiento_propiedad_rural.law) = true ∧
    regOrdSraArticleKeys.Nodup := by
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
    Matches `datetime.date` day offsets across all 146,097 days of 1900-2299. -/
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

-- Milestone DOF publication and effective dates verified against official decrees:
def dArt4Pub1992         : CalendarDate := ⟨1992, 1, 28⟩   -- DOF publication: CPEUM Art. 4o párr. 1
def dArt4Effective1992   : CalendarDate := ⟨1992, 1, 29⟩   -- Effective: day following publication (Art. Único Trans.)
def dLeyAgrariaPub1992   : CalendarDate := ⟨1992, 2, 26⟩   -- DOF publication: Ley Agraria (original Art. 106)
def dLeyAgrariaEff1992   : CalendarDate := ⟨1992, 2, 27⟩   -- Effective: day following publication (Trans. Primero)
def dRegCert1993         : CalendarDate := ⟨1993, 1, 6⟩    -- DOF: Reglamento de Certificación
def dRegMujer1998        : CalendarDate := ⟨1998, 5, 8⟩    -- DOF: Reglamento de la Mujer Campesina
def dArt2Pub2001         : CalendarDate := ⟨2001, 8, 14⟩   -- DOF publication: indigenous clause moved to Art. 2o
def dArt2Effective2001   : CalendarDate := ⟨2001, 8, 15⟩   -- Effective: day following publication (Trans. Primero)
def dRegOrd2012          : CalendarDate := ⟨2012, 11, 28⟩  -- DOF: Reglamento de Ordenamiento de la Propiedad Rural
def dLoapfSedatu2013     : CalendarDate := ⟨2013, 1, 2⟩    -- DOF: LOAPF transforms SRA into SEDATU (Trans. Quinto)
def dLeyAgrariaArt164    : CalendarDate := ⟨2024, 4, 1⟩    -- DOF: Ley Agraria Art. 164 adds afromexicanas
def dRitaEnacted2024     : CalendarDate := ⟨2024, 6, 28⟩   -- DOF: Reglamento Interior Tribunales Agrarios enacted
def dCpeumArt2Pub2024    : CalendarDate := ⟨2024, 9, 30⟩   -- DOF: CPEUM Art. 2o overhaul (sujetos de derecho público)
def dCpeumArt2Eff2024    : CalendarDate := ⟨2024, 10, 1⟩   -- Effective: day following publication (Trans. Primero)
def dPlus180CalendarDays : CalendarDate := ⟨2025, 3, 30⟩   -- 2024-10-01 + 180 elapsed calendar days
def dLeyAgraria2025      : CalendarDate := ⟨2025, 11, 14⟩  -- DOF: Ley Agraria Art. 167 (CNPCF gradual regime)
def dRitaReform2026      : CalendarDate := ⟨2026, 9, 14⟩   -- DOF: RITA reform (Arts. 2, 10, 157 bis, 197)
def dCpeumSnapshot2026   : CalendarDate := ⟨2026, 10, 7⟩   -- Pinned CPEUM edition date in corpus

-- ===========================================================================
-- 3. REVIEWED TEXTUAL-NAMING PREMISES (EXPLICIT NAMING IN PINNED CORPUS)
-- ===========================================================================

/-- Communities explicitly recognized as *sujetos de derecho público* in `CPEUM Art. 2o`
    (DOF `2024-09-30`, párr. 6, Apartado A fr. VIII, Apartado C *en lo conducente*, Apartado D). -/
inductive Community where
  | indigenous
  | afromexican
  deriving Repr, DecidableEq

/-- Reviewed textual premise (`CPEUM Art. 2o`, `2026-10-07` edition): explicitly names both
    indigenous and Afro-Mexican peoples and communities as *sujetos de derecho público*. -/
def cpeumArt2Names : Community → Bool
  | .indigenous  => true
  | .afromexican => true

/-- Reviewed textual premise (`CPEUM Art. 27, fr. VII, párr. 2`, `2026-10-07` edition):
    "La ley protegerá la integridad de las tierras de los grupos indígenas." -/
def cpeumArt27VII2Names : Community → Bool
  | .indigenous  => true
  | .afromexican => false

/-- Reviewed textual premise (`Ley Agraria Art. 164`, reformed DOF `2024-04-01`, `2025-11-14`
    edition): explicitly names "pueblos o comunidades indígenas o afromexicanas" for procedural
    guarantees in agrarian trials. -/
def leyAgrariaArt164Names : Community → Bool
  | .indigenous  => true
  | .afromexican => true

/-- Reviewed textual premise (`Ley Agraria Art. 106`, original `1992-02-26` text, `2025-11-14`
    edition; the sole article in Title III Chapter V expressly naming indigenous groups, while
    Art. 99 fr. III protects communal lands generally): names only "grupos indígenas". -/
def leyAgrariaArt106Names : Community → Bool
  | .indigenous  => true
  | .afromexican => false

/-- Constructive harmonization patch for `Ley Agraria Art. 106` aligning explicit naming with
    `CPEUM Art. 2o` and `Ley Agraria Art. 164`. -/
def leyAgrariaArt106Patched : Community → Bool
  | .indigenous  => true
  | .afromexican => true

/-- Theorem 2: Given the reviewed textual-naming premises for the enacted `Ley Agraria`
    (`2025-11-14`), every community named in `Art. 106` is named in `Art. 164`, while
    `Community.afromexican` is explicitly named in procedural `Art. 164` and omitted from
    `Art. 106` (mirroring the unamended wording of `CPEUM Art. 27, fr. VII, párr. 2`).
    The constructive patch restores explicit-naming parity with `CPEUM Art. 2o`. -/
theorem ley_agraria_internal_scope_asymmetry_and_patch :
    (∀ c : Community, leyAgrariaArt106Names c = true → leyAgrariaArt164Names c = true) ∧
    (∃ c : Community, leyAgrariaArt164Names c = true ∧ leyAgrariaArt106Names c = false) ∧
    (cpeumArt2Names .afromexican = true ∧ cpeumArt27VII2Names .afromexican = false) ∧
    (∀ c : Community, leyAgrariaArt106Patched c = true ↔ cpeumArt2Names c = true) := by
  refine ⟨?_, ⟨.afromexican, rfl, rfl⟩, ⟨rfl, rfl⟩, ?_⟩
  · intro c hc
    cases c <;> simp [leyAgrariaArt106Names, leyAgrariaArt164Names] at hc ⊢
  · intro c
    cases c <;> simp [leyAgrariaArt106Patched, cpeumArt2Names]

-- ===========================================================================
-- 4. EXPLICIT-NAMING ASYMMETRY IN RITA (`2024-06-28`, REFORMED `2026-09-14`)
-- ===========================================================================

/-- Reviewed textual premise (`Reglamento Interior de los Tribunales Agrarios`, issued under
    `LOTA Art. 8 fr. X`, incorporating adherence to `Ley Agraria` via `RITA Arts. 2 & 188`, and
    containing general vulnerability protections in `Arts. 191-192`): its three intercultural
    articles (`Arts. 81, 121, 190`) explicitly name indigenous communities/population and have
    0 mentions of `afromexican*` across all 201 units (including after the `2026-09-14` amendment
    to Arts. 2, 10, 157 bis, and 197). -/
def ritaInterculturalNames : Community → Bool
  | .indigenous  => true
  | .afromexican => false

/-- Theorem 3: Explicit-naming asymmetry between `Ley Agraria Art. 164` and `RITA Arts. 81, 121,
    190` alongside verified DOF chronology: `RITA` was enacted after `Ley Agraria Art. 164` added
    Afro-Mexican communities (`2024-04-01 < 2024-06-28`) and amended after `CPEUM Art. 2o` took
    effect (`2024-10-01 < 2026-09-14`), yet `RITA`'s intercultural articles explicitly name only
    indigenous communities. -/
theorem rita_explicit_naming_asymmetry_vs_art164 :
    (∀ c : Community, ritaInterculturalNames c = true → leyAgrariaArt164Names c = true) ∧
    (∃ c : Community, leyAgrariaArt164Names c = true ∧ ritaInterculturalNames c = false) ∧
    dateLt dLeyAgrariaArt164 dRitaEnacted2024 ∧
    dateLt dRitaEnacted2024 dCpeumArt2Eff2024 ∧
    dateLt dCpeumArt2Eff2024 dRitaReform2026 := by
  refine ⟨?_, ⟨.afromexican, rfl, rfl⟩, ?_, ?_, ?_⟩
  · intro c hc
    cases c <;> simp [ritaInterculturalNames, leyAgrariaArt164Names] at hc ⊢
  · decide
  · decide
  · decide

-- ===========================================================================
-- 5. STALE 1992 CONSTITUTIONAL POINTER IN LEY AGRARIA ART. 106
-- ===========================================================================

/-- Historical constitutional locus of the pluricultural indigenous-peoples clause referenced by
    `Ley Agraria Art. 106` (distinct from current `CPEUM Art. 4o`'s native-maize paragraph). -/
inductive ConstitutionalLocus where
  | pre1992_no_explicit_clause
  | art4_1992_pluricultural_clause
  | art2_post2001_indigenous_clause
  deriving Repr, DecidableEq

/-- Active constitutional locus bounded by exact effective dates:
    - Before `1992-01-29`: no explicit pluricultural clause in Art. 4o or Art. 2o.
    - From `1992-01-29` through `2001-08-14`: `Art. 4o, párr. 1` (DOF `1992-01-28`, effective next day).
    - From `2001-08-15` onward (through snapshot `2026-10-07`): `Art. 2o` (DOF `2001-08-14`, effective
      `2001-08-15`; overhauled DOF `2024-09-30`, effective `2024-10-01`). -/
def activeConstitutionalLocus (d : CalendarDate) : ConstitutionalLocus :=
  if toEpochDay d < toEpochDay dArt4Effective1992 then
    .pre1992_no_explicit_clause
  else if toEpochDay d < toEpochDay dArt2Effective2001 then
    .art4_1992_pluricultural_clause
  else
    .art2_post2001_indigenous_clause

/-- Enacted `Ley Agraria Art. 106` remits to "la ley que reglamente el artículo 4o.". -/
def leyAgrariaArt106Pointer : ConstitutionalLocus := .art4_1992_pluricultural_clause

/-- Constructive patch updating `Ley Agraria Art. 106` to point to `CPEUM Art. 2o`. -/
def leyAgrariaArt106PointerPatched : ConstitutionalLocus := .art2_post2001_indigenous_clause

/-- Theorem 4: On `Ley Agraria`'s enactment (`1992-02-26`) and effective date (`1992-02-27`), and
    through the publication day `2001-08-14`, `Art. 106`'s pointer to `Art. 4o` matched the active
    constitutional locus. Starting on the exact effective day `2001-08-15` and for every date `d`
    in `[2001-08-15, 2026-10-07]` (including `2025-11-14`), `Art. 106`'s pointer is stale relative
    to `Art. 2o`, and the patched pointer restores alignment. -/
theorem art106_stale_constitutional_pointer_and_patch :
    activeConstitutionalLocus dArt4Pub1992 = .pre1992_no_explicit_clause ∧
    activeConstitutionalLocus dArt4Effective1992 = leyAgrariaArt106Pointer ∧
    activeConstitutionalLocus dLeyAgrariaPub1992 = leyAgrariaArt106Pointer ∧
    activeConstitutionalLocus dLeyAgrariaEff1992 = leyAgrariaArt106Pointer ∧
    activeConstitutionalLocus dArt2Pub2001 = leyAgrariaArt106Pointer ∧
    activeConstitutionalLocus dArt2Effective2001 = leyAgrariaArt106PointerPatched ∧
    (∀ d : CalendarDate, dateLe dArt2Effective2001 d → dateLe d dCpeumSnapshot2026 →
      leyAgrariaArt106Pointer ≠ activeConstitutionalLocus d ∧
      leyAgrariaArt106PointerPatched = activeConstitutionalLocus d) ∧
    leyAgrariaArt106Pointer ≠ activeConstitutionalLocus dLeyAgraria2025 := by
  refine ⟨by decide, by decide, by decide, by decide, by decide, by decide, ?_, by decide⟩
  intro d hlo _hhi
  have hge1992 : ¬ (toEpochDay d < toEpochDay dArt4Effective1992) := by
    have hstep : toEpochDay dArt4Effective1992 ≤ toEpochDay dArt2Effective2001 := by decide
    exact Int.not_lt.mpr (Int.le_trans hstep hlo)
  have hge2001 : ¬ (toEpochDay d < toEpochDay dArt2Effective2001) := Int.not_lt.mpr hlo
  simp [activeConstitutionalLocus, hge1992, hge2001, leyAgrariaArt106Pointer, leyAgrariaArt106PointerPatched]

-- ===========================================================================
-- 6. TRANSITORIO TERCERO (DOF 2024-09-30) CALENDAR-DAY OFFSETS
-- ===========================================================================

/-- Theorem 5: Pure Gregorian calendar-day arithmetic around the DOF `2024-09-30` `CPEUM Art. 2o`
    decree (effective `2024-10-01` under Transitorio Primero). Under an explicit calendar-day
    counting convention (noting that Transitorio Tercero writes "ciento ochenta días" for Congress,
    Transitorio Quinto explicitly specifies "días naturales", and Transitorio Cuarto grants the
    federal executive a separate window triggered by the general law's entry into force),
    `2024-10-01 + 180` elapsed calendar days falls on `2025-03-30`. The subsequent `Ley Agraria`
    `2025-11-14` CNPCF reform (`Art. 167`, subject to gradual applicability transitorios) occurred
    `229` calendar days later (`409` days after `2024-10-01`), and the `2026-09-14` `RITA` reform
    occurred `533` calendar days later (`713` days after `2024-10-01`). This theorem certifies
    chronology only. -/
theorem transitorio_tercero_calendar_day_offsets :
    toEpochDay dCpeumArt2Eff2024 - toEpochDay dCpeumArt2Pub2024 = 1 ∧
    toEpochDay dPlus180CalendarDays - toEpochDay dCpeumArt2Eff2024 = 180 ∧
    toEpochDay dLeyAgraria2025 - toEpochDay dCpeumArt2Eff2024 = 409 ∧
    toEpochDay dLeyAgraria2025 - toEpochDay dPlus180CalendarDays = 229 ∧
    toEpochDay dRitaReform2026 - toEpochDay dCpeumArt2Eff2024 = 713 ∧
    toEpochDay dRitaReform2026 - toEpochDay dPlus180CalendarDays = 533 ∧
    dateLt dPlus180CalendarDays dLeyAgraria2025 ∧
    dateLt dPlus180CalendarDays dRitaReform2026 := by
  decide

-- ===========================================================================
-- 7. THREE EXECUTIVE REGLAMENTOS OF LEY AGRARIA (ZERO EXPLICIT NAMING + SRA)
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

/-- Reviewed textual premise (`mx_law_registry.sqlite`): across all 256 combined units of these
    3 *Reglamentos* (`70 + 17 + 169`), there are 0 matching units for `indígena`, `originari*`,
    or `afromexican*`. -/
def reglamentoLeyAgrariaNames : LeyAgrariaReglamento → Community → Bool
  | _, _ => false

/-- Theorem 6: Under the reviewed textual-naming premise, all 3 executive *Reglamentos* of the
    `Ley Agraria` in the pinned corpus have zero explicit naming of indigenous or Afro-Mexican
    communities, all 3 edition dates strictly predate both the `2013-01-02` LOAPF reorganization
    (`SRA -> SEDATU`) and the `2024-09-30` `CPEUM Art. 2o` reform, and the unique active
    non-transitory legacy-SRA key lists verified in Theorem 1 total `8` statutory + `4` regulatory
    = `12` active articles (`8 + 1 + 3 = 12`). -/
theorem three_ley_agraria_reglamentos_zero_coverage_and_sra_drift :
    (∀ (r : LeyAgrariaReglamento) (c : Community), reglamentoLeyAgrariaNames r c = false) ∧
    (∀ (r : LeyAgrariaReglamento),
      dateLt (reglamentoEditionDate r) dLoapfSedatu2013 ∧
      dateLt (reglamentoEditionDate r) dCpeumArt2Pub2024) ∧
    leyAgrariaSraArticleKeys.length = 8 ∧
    regCertSraArticleKeys.length + regOrdSraArticleKeys.length = 4 ∧
    leyAgrariaSraArticleKeys.length + regCertSraArticleKeys.length + regOrdSraArticleKeys.length = 12 := by
  refine ⟨?_, ?_, rfl, rfl, rfl⟩
  · intro r c
    cases r <;> cases c <;> rfl
  · intro r
    cases r <;> constructor <;> decide

end Cases.LeyAgraria_PueblosAfromexicanos
