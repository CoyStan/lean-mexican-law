# Quarantined Topical Case Studies (`Cases/`)

This directory holds **topical and reader-requested cross-instrument legal case studies** formalized in Lean.

## Quarantine Rules

1. **Strict separation from core enacted-corpus metrics:** `Cases` is a separate `[[lean_lib]]` in `lakefile.toml`. It is never imported by `MxLaw.lean`, never counted in `summary.json` (`824` enacted laws, `130` core theorems), and never mixed into `faults/unified/` (`1,096` enacted-law faults) or `Iniciativas/` (unapproved bills).
2. **Direct corpus anchoring:** Every case study imports the relevant pinned `MxLaw.Gen.L_*` declarations (checking exact IDs, edition dates, article/transitorio counts, active target articles, and `Nodup`) and records exact `compiler_urn` and `body_sha256` digests from the pinned `radar-normativo-mx` snapshot (`46852ba75a7f9726650eefe7ed6dc04ad3d8cfa8`).
3. **Explicit epistemic boundary:** Case studies distinguish reviewed textual premises from kernel-verified consequences. They check only verifiable textual, structural, chronological, and explicit-naming properties across official texts. They do not make political value judgments, do not substitute for legal advice, and do not claim to exhaust regulations outside the pinned corpus.
4. **Same Lean kernel standard:** All theorems in `Cases/*.lean` are verified by `AuditCases.lean` via `bash tools/audit.sh` (which fails closed if `AuditCases.lean` is missing or if any declared theorem is omitted from `AuditCases.lean` or its manifest), with zero `sorry`, zero `native_decide`, and standard Lean axioms only (`propext`, `Classical.choice`, `Quot.sound`).

## Tracked Cases

| Module | Topic | Manifest | Theorems |
| --- | --- | --- | --- |
| `Cases.LeyAgraria_PueblosAfromexicanos` | Ley Agraria (`2025-11-14`), CPEUM Art. 2o (`2024-09-30`), LOTA (`1998-01-23`), and 4 agrarian *Reglamentos* on indigenous and Afro-Mexican communities | `reviews/cases/ley_agraria_pueblos_afromexicanos.json` | 6 theorems (standard axioms only): 7-instrument corpus anchoring + `L_cpeum.refs` + `Nodup`, `Art. 164` vs. `Art. 106` internal explicit-naming asymmetry, `RITA` (`2026-09-14`) explicit-naming asymmetry vs. `Art. 164`, `Art. 106` stale 1992 `Art. 4o` pointer (effective `2001-08-15` transition), `Transitorio Tercero` calendar-day offsets, and 3 pre-2013 *Reglamentos* (`0` explicit naming + `8` statutory + `4` regulatory active legacy SRA articles) |
| `Cases.LiquidacionLaboral` | LFT (`2026-05-14`), LISR (`2026-11-13`), and pinned 2026 and January 2027 CONASAMI / INEGI UMA / SAT Anexo 8 RMF parameters for severance, finiquito, ISR withholding, and prescription | `reviews/cases/liquidacion_laboral.json` | 15 theorems (standard axioms only): LFT/LISR corpus anchoring & 2026 parameters, Vacaciones Dignas monotonicity, 2x SMG cap on prima de antiguedad, 15-year voluntary resignation cliff, >6-month ISR exemption rule, net <= gross bound, Art. 518/522 month-end clamping, 3 exact centavo-verified worked worker cases, January 2027 parameter verification, universal 2027 >= 2026 prima de antiguedad monotonicity, and 2 exact 10-year 2026 vs. January 2027 comparison cases (General `+$7,939.20`, ZLFN `+$5,289.60`) |
