# Mexican Law in Lean 4

> **Work in progress:** This repository is an active, evolving research project. Comments, corrections, issues, and PRs are very welcome — we plan to keep expanding both the coverage of Mexican federal and state legislation and deeper Level-2 formal analyses.
>
> **Visual showcase (Spanish):** [https://coystan.github.io/lean-mexican-law/](https://coystan.github.io/lean-mexican-law/) (built from [docs/index.html](docs/index.html))

A machine-checked **Level-1 structural index of 587 Mexican laws and state codes** paired with **Level-2 formal proofs of live statutory rules** (Mexico's 2027 workweek reform and the Federal Tax Code's infraction–sanction map) — plus **91 official-source-verified live statutory defects** and a zero-dependency interactive editorial page ([docs/index.html](docs/index.html)).

- **587 texts**: 462 federal laws, codes and regulations + 125 state codes
- **208,151 articles**, **18,076 transitorios**, **189,940 fracciones**, **27,749 incisos**
- **50,141 article citations** + **1,740 fracción-level checks** verified by the **Lean 4.36.0 kernel** (core Lean only, no Mathlib, zero `sorry`, zero `native_decide`)
- **590 Lean modules** (`MxLaw.Basic`, `MxLaw.Jornada2027`, `MxLaw.CffArt81_82`, and 587 per-law modules)

---

## 1. Confirmed Live Statutory Defects (91 refs across 15 families)

Every row below was flagged by the structural/Lean pipeline, triaged, and checked against official gazette dates and current texts ([faults/confirmed_defects.csv](faults/confirmed_defects.csv), [reviews/official_verifications.json](reviews/official_verifications.json)).

| Jurisdiction | Instrument & Citing Provision | Defect Class | What Is Broken |
| --- | --- | --- | --- |
| **Federal (Law)** | **LGDNNA** Art. 135 Ter | Nonexistent article | Sanctions false or omitted child-support debtor income reports *"en términos del artículo 157 de esta Ley"* — **LGDNNA ends at Art. 154**. |
| **Federal (Law)** | **LISSFAM** Art. 94 | Missing fracción *(caught only by fracción-level check)* | Military retirement-insurance tax exemption cites *"artículo 77 fracción V de la Ley del Impuesto Sobre la Renta"* (1980 numbering). Current LISR Art. 77 governs corporate CUFIN and has only **fracciones I–III** (exemptions moved to Art. 93 in 2014). |
| **Federal (Code)** | **CFF** Art. 82 frs. XIII & XV | Orphan sanction *(proven in `MxLaw.CffArt81_82`)* | Sets live, RMF 2026 inflation-adjusted fines (**$15,200–$50,710** and **$126,820–$253,640 MXN**) for Art. 81 fractions **repealed in DOF 2013-12-09**. |
| **Federal (Reglamento)** | **Reglamento de la Ley de la Guardia Nacional** Arts. 19, 23, 33, 259 (5 refs) | Nonexistent articles | Still cites Arts. 100, 103, 104 and 105 of *"la Ley"*; the new *Ley de la Guardia Nacional* (DOF 2025-07-16, Edición Vespertina) has **96 articles total**. |
| **Federal (Reglamento)** | **RLISR** Arts. 133, 141, 186 (6 refs) | Repealed targets | Live income-tax regulation still cites LISR Art. 84 (repealed DOF 2020-12-08) and Art. 111 (RIF, repealed DOF 2021-11-12; grandfathered RIF caveat applies). |
| **Federal (Reglamento)** | **RLIVA** Arts. 1 fr. IV, 22-B (4 refs) | Repealed target | Last reformed 2014-09-25; still cites LIVA Art. 5o.-E (repealed DOF 2021-11-12, eff. 2022-01-01). |
| **Federal (Reglamento)** | **Reglamento de la Ley de Aguas Nacionales** Arts. 46–49 (4 refs) | Repealed target | Still invokes LAN Art. 27 frs. II, III, V — **repealed DOF 2004-04-29** (22 years ago). |
| **Federal (Reglamento)** | **Reglamento de la Ley General de Víctimas** Arts. 29, 32 (4 refs) | Repealed targets | Still cites Junta Directiva Arts. 175–177, repealed DOF 2017-01-03. |
| **Federal (Law)** | **LVGC** Art. 29 fr. X (2 refs) | Repealed targets | Reformed DOF 2025-07-16, yet still cites Arts. 102–103 repealed by LCPAF transitorio (DOF 1993-12-22). |
| **State (Penal)** | **Aguascalientes Código Penal** Art. 163-A | Nonexistent article | Reformed 2024-01-08; directs judges to apply *"el artículo 163 Ter de este Código"*, which **does not exist** (Capítulo X runs `163-A → 163-B → 163-C → 164`). |
| **State (Penal)** | **Estado de México Código Penal** Art. 9 (7 refs) | Repealed targets | Reformed **2026-02-04** (Decreto 268), yet still lists *feminicidio* under repealed Art. 242 Bis (G.G. 2016-03-14, moved to Art. 281) and 6 corruption articles repealed in G.G. 2017-05-30. |
| **State (Penal)** | **CDMX Código Penal** Art. 71 Ter (2 refs) | Repealed targets | Still excludes *"Tortura, previsto en los artículos 294 y 295"*, repealed G.O.D.F. 2012-06-06. |
| **State (Penal)** | **Colima Código Penal** Art. 119 | Repealed target | Reformed 2025-09-13, yet still lists *"calumnia tipificado en el artículo 222"* (repealed P.O. 2018-09-29). |
| **State (Civil)** | **Sonora Código Civil** (32 live refs across 16 arts.) | Repealed targets | Systematic omission: *Código de Familia* (Ley No. 261, B.O. 2009-10-15) repealed family-law articles without updating surviving Civil Code cross-references. |
| **State (Civil)** | **Hidalgo Código Civil** (19 live refs across 14 arts.) | Repealed targets | Systematic omission since *Código Familiar* (P.O. 1983-11-08) left 19 live internal references pointing to repealed family-law articles. |

**Honest non-defects logged during verification (12 rows):** We also record candidates that turned out *not* to be statutory bugs — e.g. `campeche-codigo-penal` Art. 219 Quáter (`corpus_gap`: exists in Decreto 53, P.O. 2019-06-10, but a stray period in `"Artículo. 219 Quáter.-"` prevented article splitting), `ley-de-coordinacion-fiscal` Art. 25 (`corpus_gap`: corpus copy ends at Art. 23), and 10 cross-law citations misattributed to the citing law (`extractor_error`, such as LISF Arts. 492–493 citing LIC Art. 46 fr. XV and LGS Art. 15 citing CPEUM Art. 73 fr. XVI).

---

## 2. Level-2 Formal Statutory Proofs (Where Lean Goes Beyond Python)

Unlike finite table checks, these two standalone modules prove **universally quantified (`∀`) theorems** and **constructive ambiguity counterexamples** directly over pinned statutory rules, with zero `sorry` and standard Lean axioms only.

### A. 2026–2030 Workweek Transition (`MxLaw/Jornada2027.lean`)
Formalizes the constitutional reform to CPEUM Art. 123-A IV & XI (DOF `2026-03-03`, código `5781417`) and the LFT reform to Arts. 58–68 and transitorios Segundo, Cuarto, Quinto & Séptimo (DOF `2026-05-01`, código `5786537`), taking effect **1 January 2027**, using exact half-hour natural arithmetic (`HalfHours := Nat`).

Key machine-checked theorems (11 total):
- `constitutional_compatibility`: `∀ y ∈ 2026..2030`, LFT's transitional overtime limit (`Cuarto`: 9, 9, 10, 11, 12 h) never exceeds CPEUM 123-A XI's 12 h ceiling.
- `hours_conservation` & `overtime_tier_partition`: structural induction proofs over *all* possible work schedules that no worked hour is lost or double-counted across ordinary, double-pay (Art. 66), triple-pay (Art. 68), and beyond-cap bands.
- `art68_threshold_ambiguity_2027` / `_2028` / `_2029`: constructive daily-ceiling-compliant schedules proving that the two literal readings of LFT Art. 68 ¶2 (*"lo establecido en el artículo 66"*: Cuarto transitional cap vs. Art. 66 literal 12 h) produce **strictly different statutory overtime wages** (`+1×h` in 2027, `+2×h` in 2028, `+1×h` in 2029).
- `transition_convergence_2030_full`: **`∀ w r`**, in **2030** the `art68_threshold` ambiguity and the current/literal LSS Art. 27 IX margin split **provably vanish** for every possible schedule.
- `art58_distribution_ambiguity_2027`: proves a compressed 46 h week (`4×10 h + 1×6 h`) yields `0 h` overtime under Art. 58 redistribution vs. `8 h` overtime under strict Art. 61 daily caps.
- `sbc_margins_three_way_divergence_2027`: proves the 3 readings of LSS Art. 27 IX (`legacy_3x3`, `lft_current`, `art66_literal`) produce 3 pairwise-distinct IMSS SBC exclusions on the same 2027 schedule.
- `hourly_divisor_spread_all_years`: proves exact cross-multiplied inequalities for transitorio Séptimo's 3 candidate hourly divisors (`1/8 = 6/48 < 7/48` in 2026, flipping to `1/8 < 6/C < 7/C` across 2027–2030 — a 21.7% spread in 2027, rising to 40.0% in 2030).

### B. Federal Tax Code Infraction–Sanction Map (`MxLaw/CffArt81_82.lean`)
Formalizes all 46 fractions of CFF Art. 81 (40 active, 6 repealed) and all 59 live fine brackets of CFF Art. 82 (SCJN `reformaId 127`, RMF 2026 Anexo 5).

Key machine-checked theorems (8 total):
- `every_active_infraction_covered`: 100% of Art. 81's 40 active fractions have at least one live sanction bracket in Art. 82.
- `exact_orphan_sanctions`: across all 59 live brackets, *precisely* `cff82.xiii` and `cff82.xv` sanction fractions repealed in DOF 2013-12-09.
- `rmf_update_preserves_coverage`, `rmf_update_preserves_orphans`, `rmf_cannot_fix_cff_orphans`: **`∀ upd : String → Nat × Nat`**, executive RMF Anexo 5 inflation updates can never alter the infraction-to-sanction graph or clear those two 2013 orphan sanctions — only a congressional decree can.

---

## 3. Level-1 Structural Verification Across All 587 Texts

`lake build` proves four kernel-checked theorems per law (`MxLaw/Gen/L_<law_id>.lean`), backed by **6 inductive soundness and completeness meta-theorems** in [MxLaw/Basic.lean](MxLaw/Basic.lean):

| Check | Total Flagged | Confirmed Defects | File | Lean Guarantee |
| --- | --- | --- | --- | --- |
| Unresolved article citations | 442 | 7 | [faults/unresolved.csv](faults/unresolved.csv) | `scan_eq` + `unresolved_absent` + `absent_of_scanDups` |
| Citations to repealed articles | 561 | 81 | [faults/repealed_targets.csv](faults/repealed_targets.csv) | `scan_eq` (`toRepealed` in single pass) |
| Missing fracciones (of 1,740 checked) | 26 | 1 | [faults/missing_fracciones.csv](faults/missing_fracciones.csv) | `scan_eq` (`missingFracs` against active `Unit.fracciones`) |
| Duplicate article numbers | 45 | — | [faults/duplicate_keys.csv](faults/duplicate_keys.csv) | `dups_complete_eq` (`duplicates_complete`) + `duplicates_sound` (`isDuplicate_sound`) |

### Kernel Engineering: 4.4× Lower Peak RAM + Completeness Proofs
Earlier naive O(N × M) list indexing inside `decide +kernel` caused large civil codes (`L_puebla_codigo_civil`, 3,569 articles) to consume **7.3 GB RAM** and **139.4 s** each, and only checked soundness (not completeness) of duplicate keys.

We redesigned `MxLaw/Basic.lean` with:
1. **`scanRefs`**: a single-pass O(N + M) structural merge over `articles` and position-sorted `refs`, checking resolution, repealed targets, and missing fracciones simultaneously, proven sound by `resolved_of_not_misplaced`.
2. **`ByteTrie` + `scanDups`**: a raw UTF-8 byte trie (`String.toByteArray.data.toList`) that avoids UTF-8 decoding inside the kernel and proves **both** `duplicates_complete` (no hidden duplicate was missed) and `absent_of_scanDups` (every unresolved key occurs nowhere in `articles`).

Result on `L_puebla_codigo_civil`: **7.3 GB / 139.4 s → 1.65 GB / 35.7 s** (4.4× less RAM, 3.9× faster) with strictly stronger guarantees and pure `decide +kernel`.

---

## 4. AI First-Pass Triage (Separate from Verification)

Every unresolved citation (442) and repealed-target citation (561) was triaged in a first-pass LLM review with verbatim quote checking (`tools/merge_ai_review.py` rejects any verdict whose quote is absent from the context), then audited on samples by a second model:
- **Unresolved (442):** 305 cites another law, 70 cites decree/transitorio, 28 possibly missing article (27/28 held up on audit), 26 unclear, 13 parser error; 30/30 random non-defect rows held up.
- **Repealed targets (561):** 291 stale references (28/30 random sample held up), 219 historical/repealed context (15/15 held up), 28 cites another law, 16 unclear, 7 parser error.

AI verdicts live in `reviews/ai_review_*.csv`; rows remain `unverified` until checked against official sources in `reviews/official_verifications.json`.

---

## 5. Read This Before Citing Any Number

- **Extracted, not tagged:** Mexican official texts carry no cross-reference markup. All 50,141 citations are pattern-extracted (with 3 labelled export corrections in `correction`: 227 `retargeted_by_full_title`, 483 `thousands_separator`, 728 `extended_key`).
- **Unverified rows are candidates, not findings:** Only rows with `status = confirmed_defect` (listed in `faults/confirmed_defects.csv`) have been checked against official sources.
- **What Lean proves vs. does not prove:** Level-1 proofs guarantee internal consistency, completeness of duplicate detection, and key absence relative to `data/*.csv`; Level-2 proofs guarantee mathematical consequences of the explicitly encoded statutory readings. Neither certifies that consolidated texts match the DOF or constitutes legal advice.

---

## 6. Reproduce & Explore

```bash
# Regenerate all 587 L1 modules, faults/*.csv and summary.json (stdlib only, deterministic)
python3 tools/generate.py

# Build all 590 Lean 4.36.0 modules (size-tiered for laptop RAM)
./tools/build_all.sh

# Rebuild the zero-dependency Spanish showcase page (docs/index.html, GitHub Pages ready)
python3 tools/build_site.py
```

**Measured build:** All 590 modules (`Build completed successfully (1184 jobs)`) built cleanly in **38 min 16 s** (`2,296 s`) on an 8-core / 15 GB RAM machine with zero errors, zero warnings, and zero OOMs (`./tools/build_all.sh 2 3 4`; largest single module `L_puebla_codigo_civil`: 1.65 GB peak RSS / 35.7 s, down from 7.3 GB / 139.4 s before the O(N + M) + `ByteTrie` redesign).

**Mutation tests (verified non-vacuous):** Dropping a misplaced ref (`mut_a`), claiming an existing key is absent (`mut_b`), dropping a missing fracción (`mut_c`), or omitting a duplicate article (`mut_d`) are all rejected by Lean's `decide +kernel`.

### Sources & Related Work
- **Texts:** SCJN consolidated legislation via `radar-normativo-mx` (`a0ff5837f796c6f241fb40e164b31f0f5b206db9`) and pinned DOF decrees (`2026-03-03`, `2026-05-01`). Mexican legislative texts are excluded from copyright (LFDA Art. 14 fr. VIII).
- **Related work:** Richardson Dackam ([lean-canadian-law](https://github.com/richardsondx/lean-canadian-law)) for the L1 structural paradigm; Lexifina ([mexico-law](https://github.com/lexifina/mexico-law)) for Mexican legislation as git history.
- **Comments & contributions welcome:** This is a work in progress and we are actively expanding legislative coverage and formal analyses. Open an issue or PR with a `ref_key` and official gazette citation to move any `unverified` row to `confirmed_defect`, `extractor_error`, or `corpus_gap`, or to suggest new statutes and formal checks.
