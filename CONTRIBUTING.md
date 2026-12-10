# Contributing to Mexican Law in Lean 4

Contributions from **lawyers, legal scholars, public-policy researchers, and Lean / Python engineers** are very welcome.

## Ways to Contribute

### 1. Verify an `unverified` Level-1 Candidate (No Lean Required)
Every flagged row in `faults/unresolved.csv`, `faults/repealed_targets.csv`, `faults/repealed_fracciones.csv`, `faults/missing_fracciones.csv`, and `faults/duplicate_keys.csv` stays `unverified` until checked against an official gazette (*Diario Oficial de la Federación* or state *Periódico Oficial*) and current consolidated text.

To verify or dispute a row, open an issue or PR with:
- `fault_kind` (`unresolved`, `repealed_target`, `repealed_fraccion`, `missing_fraccion`, or `duplicate_key`)
- `ref_key` (from `faults/*.csv`)
- Proposed `status`:
  - `confirmed_defect` — the citing provision is active and points to a repealed/nonexistent target in the official text
  - `corpus_gap` — the official text is valid, and the discrepancy comes from a stale or mis-parsed consolidation
  - `extractor_error` — the citation pattern misattributed a cross-law or historical reference
- Official source URL + publication date (DOF / Periódico Oficial / Congreso estatal).

### 2. Report a Correction or False Positive
If any confirmed defect, calculation, or statutory citation has been superseded by a recent reform or contains an error, open an issue citing the exact DOF / Periódico Oficial decree date. Every substantive correction is logged publicly in [CORRECTIONS.md](CORRECTIONS.md).

### 3. Add a New Level-2 / Level-3 Formal Proof Module
Standards for formal Lean 4 modules under `MxLaw/`:
- **Core Lean 4.36.0 only** (no Mathlib), **zero `sorry`**, **zero `native_decide`**, **zero custom axioms** (verify every theorem with `#print axioms`).
- **Pinned provenance:** cite exact DOF decree dates/codes, SCJN edition dates, or official parameters (INEGI UMA, CONASAMI SMG, RMF Anexo 8) in the module docstring.
- **Explicit non-legal-advice disclaimer** and strictly neutral, non-partisan framing (when two legal readings exist, formalize both without claiming legal authority).
- Register the module in `MxLaw.lean`, `tools/build_all.sh`, `tools/generate.py`, and `.github/workflows/lean.yml`.

## Local Checks Before Opening a PR

```bash
# Build core + formal modules quickly
lake build MxLaw.Basic MxLaw.ParchesVerificados

# Run CLI Bill Linter self-test
python3 tools/lint_bill.py --self-test

# Rebuild static showcase and confirm determinism
python3 tools/build_site.py
```
