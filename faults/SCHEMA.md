# Unified fault export — schema

Produced by `python3 tools/export_faults.py [--out-dir faults/unified]` (Python 3.11+, stdlib only).
Default output directory is `faults/unified/` so it never collides with the per-kind `faults/*.csv`
written by `generate.py`. `python3 tools/export_faults.py --self-test` runs the export twice into a
temp dir and checks byte-identical SHA-256 for all four outputs, count parity with `summary.json`,
and zero banned tokens.

## Outputs

| File | Content |
| --- | --- |
| `all_faults.csv` | one row per fault, columns below, UTF-8, `\n` line endings |
| `all_faults.jsonl` | same rows, one JSON object per line, key order = column order |
| `all_faults.sqlite` | table `faults` (PK `fault_id`, indexes on `family`, `basis`, `legal_status`, `law_id`), view `summary_by_family_basis`; byte-identical across runs |
| `summary.json` | `total_rows`, `by_family`, `by_basis`, `by_legal_status`, `by_kind`, `by_family_basis` (`"family|basis"` keys) |

Rows are sorted by `(family, basis, law_id, unit_id, fault_id)`. No timestamps are written.
Every row comes from a real file in this repo; a missing/malformed input aborts the run.

## Reading legal status

- `resolved_by_transitorio` records an express transitional rule. Under [DOF 2026-11-13, Artículo Segundo, fracción V and Transitorio Único](https://dof.gob.mx/nota_detalle_popup.php?codigo=5803758), references to the optional group regime in the CFF and RLISR are deemed repealed from 2027-01-01. The eight citations remain in the structural ledger. The clause does not name LIH or RISAT.
- `orphan_sanction_inapplicable` labels the two CFF Art. 82 brackets whose matching Art. 81 offenses were repealed. `basis=proved` covers the missing counterparts only. Inapplicability on that basis is an editorial reading of [CFF Art. 5o.](https://www.diputados.gob.mx/LeyesBiblio/pdf/CFF.pdf) and the principle of typicity (cf. [SCJN P./J. 100/2006](https://sjf2.scjn.gob.mx/detalle/tesis/174326)). The proof makes no ruling on a particular fine.

## Columns

| Column | Meaning |
| --- | --- |
| `fault_id` | unique stable id, `<family>:<…source-specific key…>` |
| `family` | `reference` · `numbering` · `logic` · `outdated` · `wording` |
| `kind` | source-specific subtype (e.g. `repealed_targets`, `duplicate_article_number`, `abolished_organ_reference`) |
| `basis` | epistemic status: `proved` · `mechanical` · `reading` |
| `legal_status` | operative legal status: `open_defect` · `resolved_by_jurisprudence` · `contested_interpretation` · `pending_vacatio_legis` · `resolved_by_transitorio` · `orphan_sanction_inapplicable` |
| `effective_date` | ISO date (`YYYY-MM-DD`) when a future repeal or reform enters into force (`vacatio legis`); empty if already in force |
| `jurisprudence_ref` | SCJN jurisprudence (with digital registry number when recorded) or circuit court theses that resolve or construe a textual clash; circuit court theses are labeled as such |
| `law_id` | law containing the fault (citing law for references) |
| `unit_id` | unit (`article:N`) inside `law_id`; empty for law-level rows. Multi-article audit findings use the first article; the rest are listed in `summary` as `[units: …]` |
| `target_law_id` | cited law (reference faults) |
| `cited_key` | cited article key / abolished entity key / abrogated-law key |
| `cited_fraccion` | cited fracción that is missing or repealed |
| `title`, `summary` | human-readable description (Spanish where the source is Spanish) |
| `quote` | verbatim evidence from the corpus (multiple quotes joined by ` | `) |
| `official_dates` | gazette dates attached to the fault, when the source provides them |
| `verified_date` | date of the verification pass, when the source provides one |
| `source_file` | repo file the row was read from |
| `lean_theorem` | Lean theorem name (bare, checked to exist in `MxLaw/*.lean`) when `basis = proved` and a named theorem exists |

## Families

- `reference` — a citation points at a repealed, missing or nonexistent unit.
- `numbering` — duplicated, misnumbered or shifted article/paragraph/fracción labels.
- `logic` — contradictions, disjoint windows, inverted polarity, vacuous clauses.
- `outdated` — text still refers to abrogated laws or abolished organs, unrepealed SCJN-invalidated provisions, active/phased vacatio legis notices, or consolidation timing issues.
- `wording` — formatting / typographic defects.

## Basis

- `proved` identifies structural facts certified by the Lean kernel. These include the
  references in `faults/confirmed_defects.csv`, the two orphan links in CFF Art. 82
  (`cff82.xiii`, `cff82.xv`, theorem `exact_orphan_sanctions`), the gazette duplicates
  classified as `confirmed_gazette_duplicate` in `reviews/duplicate_keys_audit.json`, and
  CPEUM/LAMP/CNPP audit findings backed by a Lean theorem (`proved_in_lean` in the JSON, or the explicit
  finding→theorem map `LEAN_THEOREM_BY_FINDING` in the exporter for LAMP/CNPP).
- `mechanical` — deterministic corpus-wide scans: `reviews/zombie_laws_audit.json` (one row per
  abrogated law + one per orphan reglamento), `reviews/zombie_organs_audit.json` (`live_zombie_reference`
  rows only).
- `reading` — audited by structured reading without an individual Lean theorem: net-new confirmed
  defects of `reviews/relative_range_verifications.json`, confirmed unrepealed SCJN-invalidated articles
  of `reviews/scjn_invalidations_audit.json` (`scjn_invalidated_actively_cited` and
  `scjn_invalidated_unrepealed_federal`), active/phased entries of `reviews/vacatio_legis_audit.json`
  (`active_vacatio_legis` and `conditional_or_phased`), remaining CPEUM/LAMP/CNPP findings, and the
  documented level-0 divergences of `reviews/level0_dof_audit.json`.

## Mapping rules and exclusions

- Audit `group` → family: `broken_or_misnumbered`→`numbering` (except `cpeum_art79_repealed_95_ii`,
  `cpeum_art122_repealed_95_ii`→`reference`), `logical_*`→`logic`, `residual_abolished`→`outdated`.
- Level-0 divergences: `official_gazette_typo`→`numbering`, `compilation_formatting_glitch`→`wording`,
  `premature_consolidation_overwrite`→`outdated` (all `reading`). `stale_state_capture` (Sinaloa) is
  excluded: the audit itself labels it a corpus gap, not a defect.
- Excluded: the 11 `parser_or_capture_artifact` duplicate keys; zombie-organ rows that are not
  `live_zombie_reference` (those are not itemized in the audit JSON).
- A radar link without an offset fills a gap only when no positioned citation covers the same
  source unit, target law and article key. Repeated positioned mentions retain separate
  `ref_key` values, including RLISR Art. 141 at offsets 17 and 710.
- `confirmed_defects.csv` rows that share a `ref_key` are disambiguated with `#<cited_fraccion>` in `fault_id`.
- Citations are automated textual mentions, not legal advice or statements of vigencia.
