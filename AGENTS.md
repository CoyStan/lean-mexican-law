# AGENTS.md: Operating Rules for Agents in `lean-mexican-law`

See [SKILL.md](SKILL.md) for the complete agent workflow, repository map, and MCP server guide.

## Core Invariants

- **Trust minimization:** Core Lean only (pinned in `lean-toolchain`, no Mathlib). Zero `sorry`, `admit`, `native_decide`, custom `axiom`, `@[extern ...]`, or `implemented_by` anywhere in the repo. Always run `bash tools/audit.sh` after any Lean edit.
- **Strict quarantine:**
  - `MxLaw/` contains enacted Mexican law only (`tools/modules.json` + 824 generated `MxLaw/Gen/L_*.lean` modules).
  - `Iniciativas/` contains pre-vote legislative bills only (never imported by `MxLaw.lean` or counted in `summary.json`).
  - `MxLaw/Kernel/` and `MxLaw/Calc/` contain reusable kernels and the calculator (`support_modules` in `tools/modules.json`, audited in `AuditKernel.lean`). They are never imported by `MxLaw.lean` or counted as enacted law. The calculator calls the functions of the proof modules and never copies a rule.
  - `Cases/` contains topical / reader-requested cross-instrument studies only (never imported by `MxLaw.lean` or counted in `summary.json`).
  - `comparative/` contains standalone cross-jurisdiction Lake packages.
- **Deterministic outputs:** `python3 tools/generate.py`, `python3 tools/export_site_data.py`, `python3 tools/build_pages_redirect.py`, `python3 tools/check_site_agreement.py`, and `python3 tools/check_evidence_parity.py` must be 100% reproducible byte-for-byte with zero external Python dependencies (Python 3.11+ stdlib only).
- **Tested readings:** a change to a statutory module must keep `python3 tools/run_case_benchmark.py` at 100% and leave no survivor in `python3 tools/semantic_mutation_check.py`. Expected values are calculated from the statutes and never copied from the output of Lean.
- **Zero mock data:** Every statutory claim, quote, and date must trace to `data/*.csv`, `MxLaw/Gen/L_*.lean`, or pinned official DOF / SCJN captures documented in `reviews/`.
- **Legal boundary:** Never present machine-checked structural or arithmetic outputs as legal advice, compliance determinations, or statements of official *vigencia*.
