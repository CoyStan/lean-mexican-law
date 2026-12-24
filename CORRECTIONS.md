# Corrections & Methodological Log

This file records every substantive correction, false positive caught during verification, and methodological refinement made to `lean-mexican-law`, so readers can audit how numbers changed over time.

## 2026-12-24: Months That End in a Shorter Month (`Cases.LiquidacionLaboral`)
- **What was wrong:** `antiguedadCalendario` lost days when the day of hiring does not exist in the month before the separation. From 2024-08-31 to 2026-03-01 it counted 1 year, 6 months and 0 days. The sixth month ends on 2026-02-28, so there is one more day. The fraction then exceeds six months and LISR Art. 93 fr. XIII counts another year.
- **Effect:** only for hirings on days 29 to 31 and separations on days 1 to 3 of some months. In those cases the exemption was one year short (MXN 10,557.90) and the estimated withholding was too high. Gross amounts and the worked cases of the module do not change.
- **How it was found:** a second calculation written from the statutes ([benchmarks/oracle.py](benchmarks/oracle.py)) gave another result.
- **Fix:** the last completed month ends on the last day of the shorter month. `MxLaw.Calc.Liquidacion.month_end_fraction_over_six_months` and the case `liquidacion-isr-month-end` cover it.

## 2026-12-24: Provenance Check That Could Be Skipped
- **What was wrong:** `tools/generate.py` returned without checking anything if `data/provenance.json` or its hashes were missing.
- **Fix:** a missing manifest, base commit, file hash or bundle hash now stops the generator before it writes anything. The generated files do not change.

## 2026-12-23: Three Articles Missing From `data/units.csv` (Issue #8, Point 1)
- **What was wrong (reported by `@Ar0d3x`):** three articles in force had no unit, because their headings are misspelled in the source text and the upstream parser left them in the front matter:
  - `ley-de-fondos-de-inversion` `article:14-bis-4` (published as `ARTICULO BIS 14.`)
  - `ley-de-responsabilidad-civil-por-danos-nucleares` `article:23` (published as `ARICULO (sic) 23.-`)
  - `durango-codigo-civil` `article:640` (published as `ART.- 640.-`)
- **Fix:** `radar-normativo-mx` PR #382 (`b65fe23e`) reads those headings by the SCJN's own article reference and adds a gate that fails when an SCJN article has no unit. `data/*.csv` was rebuilt from that commit.
- **Audit impact:** units go from `304,129` to `304,132` and articles from `261,217` to `261,220`. `references.csv`, `definitions.csv`, the `242` confirmed citation defects and the `1,085` fault rows do not change. Later articles of the same three laws only move one position in `ordinal`.
- **Scope:** the reviews under `reviews/` keep the base commit they were checked against.

## 2026-12-23: Ley de Amparo Art. 158, Citation and Patch Reconciliation (PR #13)
- **What was wrong (follow-up to Issue #5, reported by `@fronteranorte`):** After PR #6 reclassified Art. 158 as `contested_interpretation`, three places still disagreed with that status.
  - `reviews/amparo_audit.json` cited `SCJN 2a./J. 121/2017 (10a.)` as support. That thesis is real and mentions Art. 158, but it decides when the *recurso de queja* is available; it does not address the reference to Título Quinto.
  - `reviews/parches_legislativos.json` still listed `patch_lamp_art158_titulo3` as an unambiguous one-answer correction.
  - `README.md` and the comments in `MxLaw/AmparoAuditoria.lean` still said "wrong Title".
- **Fix:**
  - The citation now names three isolated circuit court theses (not SCJN): `I.7o.C.4 K (11a.)` as primary support, plus `I.3o.C.69 K (10a.)` and `XXVI.2 K (10a.)`. All three read the reference to Título Quinto as written.
  - The entry also records that on a related point, binding authorities not named as responsible, the First Chamber of the SCJN later reached the opposite result from `I.7o.C.4 K (11a.)` in `1a./J. 2/2025 (11a.)` (CC 203/2024), relying on Art. 158 and, by analogy, Art. 197 of Título Tercero.
  - The patch was withdrawn from the one-answer corrections and replaced by the design alternative `alt_lamp_art158_remision_titulo`, with an explicit caveat about the contested reading.
- **Audit impact:** proposals go from `15` corrections + `10` alternatives to `14` + `11` (total unchanged at `25`). The theorem `art158_wrong_title_reference` is unchanged: it proves only that the two Titles differ and do not overlap. Its name is kept so existing links stay stable.

## 2026-12-20: Repeal Detection, Duplicate Rows, and LISR/CFF Status (PR #12)
- **Root cause (points 2 to 5 of Issue #8, reported by `@Ar0d3x`):** Editorial `N. DE E.` notes and leftover amounts hid some repeal marks; the same citation could be exported twice, once with a position and once as an unpositioned `radar` row; and two groups of findings needed a more precise legal status.
- **Fix and audit impact:**
  - **Repeals:** repealed articles across the 824 laws went from `20,582` to `20,590` (`LFD 61-D` plus 7 state cases).
  - **Duplicates:** 11 redundant federal rows removed. `confirmed_defects.csv` went from `253` to `242` rows and `all_faults.*` from `1,096` to `1,085`. The two distinct `RLISR 141` citations to `LISR 84` were kept.
  - **LISR 59 to 71:** 8 CFF and RLISR citations moved from `pending_vacatio_legis` to `resolved_by_transitorio` (`effective_date` `2027-01-01`), per Art. Segundo, fr. V of the transitory provisions in DOF 2026-11-13.
  - **CFF 82 frs. XIII and XV:** marked `orphan_sanction_inapplicable`, with a note on the strict-application rule in CFF Art. 5o. The theorem is unchanged.
- **Point 1 of Issue #8** (articles missing from `data/units.csv`, such as LFI 14 Bis 4 and LRCDN 23) needed a fix in the upstream parser. Resolved on 2026-12-23 (see above).

## 2026-12-11: Legal Status Separated from Literal Text (PR #6)
- **What was wrong (Issue #5, reported by `@fronteranorte`):** The fault layer described literal textual clashes without saying whether courts had resolved them or whether a repeal had taken effect.
- **Fix:** Added `legal_status`, `effective_date`, and `jurisprudence_ref` to the reviews, the fault export, and the site data. The literal-text theorems did not change.
- **Audit impact:**
  - CNPP arts. 82 and 87 (`1a./J. 46/2023 (11a.)`, reg. `2026152`) and Ley de Amparo arts. 126 and 127 (`1a./J. 165/2024 (11a.)`, reg. `2029664`): `resolved_by_jurisprudence`.
  - Ley de Amparo Art. 158: `contested_interpretation`. The citation recorded then was corrected on 2026-12-23 (see above).
  - 13 citations affected by the DOF 2026-11-13 decree: `pending_vacatio_legis`, effective `2027-01-01`. PR #12 later removed 4 of these rows as duplicates and moved 8 to `resolved_by_transitorio`.

## 2026-12-11 — Partial-Paragraph Repeal Notes & Active Derogation Clauses (`is_repealed` Fix)
- **Root cause (reported in Issue #4 by `@Ar0d3x`):** The upstream `is_repealed` regex in `mx-law-compiler/pipeline/01_load_snapshot.py` checked only whether the opening text started with `(DEROGADO...` or `Se deroga`, which falsely flagged articles whose first block is a **partial-paragraph repeal annotation** followed by active paragraphs (such as `cff article:154`, `lfpa article:69-c`, and `lgsm article:117`) as well as active statutory derogation clauses (`Se deroga el/la...`).
- **Fix:** Tightened `is_unit_repealed()` upstream so only full-unit repeal tombstones set `is_repealed=true`, added regression assertions in `mx-law-compiler/verifiers/test_snapshot.py` and `tools/generate.py`, and rebuilt all `MxLaw/Gen/*.lean` modules.
- **Audit impact:**
  - `24` active articles (23 with leading `(DEROGADO PRIMER PÁRRAFO, ...)` / `(DEROGADO [N. DE E. ESTE PÁRRAFO], ...)` notes + `ley-sobre-el-contrato-de-seguro article:207`) and `187` active transitory derogation clauses flipped from `is_repealed=true` to `false` in `data/units.csv`.
  - **`0` of the `255` confirmed defects changed** (all confirmed defects are individually verified against full statutory text).
  - `faults/repealed_targets.csv` dropped from `930` to `908` (`-22` false positives cleared, including the 4 `LFPA 69-C` `corpus_gap` rows, 1 `Ley de Minería 16` `corpus_gap` row, and 1 `LCF 3o` `extractor_error` row; cross-law repealed targets dropped `163` → `157`).

## 2026-12-11 — Upstream SCJN Reform-Date Fix (15 Refreshed Laws), 824-Law Sync, and Tamaulipas CC Art. 230
- **Root cause (reported in Issue #1 by `@alan-yahya`):** Upstream captures in `radar-normativo-mx` selected the highest SCJN `reformaId` as the newest edition, but SCJN occasionally backfills older historical errata with higher `reformaId` values (e.g., `ley-de-coordinacion-fiscal` `reformaId=41` was a 1982 erratum while `reformaId=40` was the 2024-01-03 decree).
- **Upstream fix (`radar-normativo-mx` PR #337, `0740098c`):** Fixed reform selection to sort by publication date and refreshed 15 stale texts, including `ley-de-coordinacion-fiscal` (`1982-04-15` → `2024-01-03`, `26` → `67` articles), `sinaloa-codigo-civil` (`1975-08-15` → `2022-03-11`, `2,925` → `2,962` articles), `tlaxcala-codigo-de-procedimientos-civiles` (`2002-01-10` → `2018-09-04`), `tabasco-ley-de-hacienda-municipal` (`2000-09-27` → `2020-08-21`), and `ley-de-reclamaciones-por-danos-provenientes-de-la-revolucion` (`1927-03-26` → `1927-05-30`).
- **Audit impact:**
  - Unresolved cross-law citations dropped from `100` → `30` (`-70` phantom corpus gaps cleared by `LCF` 2024).
  - All `222` previously confirmed defects remained present (including both `tlaxcala-codigo-de-procedimientos-civiles` rows in the 2018 edition), and `31` new confirmed defects surfaced (`19` across 66 newly added laws including 3 state condominium laws, `Ley Federal de Derechos`, Sonora Código de Familia and Código Penal; plus `2` cross-law `LCF` arts. 26/26-A → `LGE` art. 12 fr. X defects and `10` `sinaloa-codigo-civil` citations to 2013-repealed family articles), bringing the verified total to **`255`** (`253` structural + `2` CFF Art. 82 orphan sanctions).
  - `sinaloa-codigo-civil` duplicate keys were re-verified against the 2022 edition (`138`, `460`, `1578`, `1579` derogated in both copies; `774` in the first copy; `2639` unchanged), bringing confirmed gazette duplicates to **`39`**.
  - **Tamaulipas Civil Code Art. 230 → Art. 138 fr. X:** SCJN's consolidated text still reflects `2026-03-30` (where fr. X is marked repealed on `2021-05-20`), because SCJN has not yet uploaded text for the 4 Dec 2026 reform. Per Decreto No. 66-1543 (`P.O. Tamaulipas 2026-12-04`, `reformaId=75`), the legislature refilled fr. X with coerced customary marriages without updating Art. 230 (*"el otro cónyuge o el tutor del incapacitado"*), turning the repealed-fraction citation into a semantically misaimed reference. The entry in `reviews/official_verifications.json` is reworded accordingly.
  - Added `tools/check_freshness.py` (date-ordered SCJN freshness + confirmed-defect collision checker) and `tools/export_faults.py` (unified CSV/JSONL/SQLite exporter with explicit `proved`/`mechanical`/`reading` epistemic basis).

## 2026-12-09 — Multi-Apartado Repealed Fractions (False Positive Elimination)
- **What happened:** The first per-fracción repeal pass flagged `cdmx-codigo-penal` Art. 248 → Art. 224 fr. III as a repealed-fracción defect.
- **What verification showed:** CDMX Penal Code Art. 224 has multiple *apartados*; fraction `III` was repealed in one *apartado* but remains live in another.
- **Fix:** Updated the export pipeline to exclude any fraction marker from `repealed_fractions` if that same marker also appears live in another *apartado* of the same article.

## 2026-12-09 — Corpus Gaps & Extractor Errors Logged Openly (13 Rows)
During official-source verification, 13 flagged candidates turned out **not** to be statutory defects and are permanently recorded as non-defects in `reviews/official_verifications.json`:
- `campeche-codigo-penal` Art. 219 Quáter (`corpus_gap`): exists in Decreto 53 (P.O. 2019-06-10), but a stray period in `"Artículo. 219 Quáter.-"` prevented article splitting.
- `ley-de-coordinacion-fiscal` Art. 25 (`corpus_gap`): consolidation split artifact.
- `sinaloa-codigo-civil` Art. 625 (`corpus_gap`): pinned 1975 edition superseded by Sinaloa's 2013 *Código Familiar*.
- 10 cross-law citations misattributed by pattern extraction (`extractor_error`), including Querétaro CC Art. 405 → Art. 386 fr. III and Sonora CF Art. 173 / Ley de Amparo Art. 257 (excluded from verified findings after second reading showed Art. 257 plausibly sanctions Art. 191 direct-amparo criminal suspension).

## 2026-12-09 — RMF 2026 Art. 96 Micro-Cliff Discovery
- **What happened:** While attempting to prove global monotonicity of pure LISR Art. 96 monthly net pay in `MxLaw/IsrTarifas.lean`, Lean rejected the proof at `$141,880.66 → $141,880.67` (Bracket 9 → 10).
- **Finding:** SAT's published 2-decimal `cuota fija` (`$37,009.69` vs. `$37,009.6812` extrapolated) introduces a real, unique 1-centavo net-pay drop (`$104,870.99 → $104,870.98`). Documented and proven exact in `rmf_2026_b9_b10_micro_cliff` and `pure_art96_net_pay_almost_monotone`.

## 2026-12-09 — LSS Art. 168 & Subsidio Centavo Truncation Bounds
- In `MxLaw/ParchesVerificados.lean`, independent integer truncation (`/ 10000` and `/ 150000` for Subsidio phase-out; `/ 50000` for LSS Art. 36 phase-out) can introduce a 1–2 centavo rounding wobble on single-centavo raises even though the dead zone is `$0.00` universally. Rather than glossing over this, the Lean theorems explicitly prove exact-unit monotonicity and the exact 2-centavo / 4-centavo centavo-step bounds.
