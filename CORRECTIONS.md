# Corrections & Methodological Log

This file records every substantive correction, false positive caught during verification, and methodological refinement made to `lean-mexican-law`, so readers can audit how numbers changed over time.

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
