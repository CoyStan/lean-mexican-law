---
name: mexican-law-lean-verifier
description: Inspect, query, and formally verify Mexican federal and state legislation (824 laws, 201+ audited Lean theorems, SCJN invalidations, orphaned/mandated reglamentos, subnational carbon taxes & multi-law optimization, quarantined pre-vote bills, and comparative EU-vs-MX proofs) using CoyStan/lean-mexican-law.
---

# Mexican Law in Lean: Agent Skill

Use this skill when working with Mexican statutory structure, cross-references, fiscal/labor/constitutional formal proofs, SCJN constitutional invalidations, orphaned/mandated reglamentos, or pre-vote legislative bills in `CoyStan/lean-mexican-law`.

## 1. Repository Map (Strict Track Separation)

Never mix quarantined tracks into enacted-law counts (`MxLaw/`, `summary.json`, `site/site-data.json`):

| Path | Track | Contents | Audit Gate |
| --- | --- | --- | --- |
| `MxLaw/*.lean` + `MxLaw/Gen/L_*.lean` | **Enacted Law** | 30 hand-written modules (27 formal analyses + `Basic`, `Params`, `Mutation`) + 824 generated per-law modules (475 federal + 349 state) | `Audit.lean` (`201` theorems) |
| `MxLaw/Kernel/*.lean` + `MxLaw/Calc/*.lean` | **Kernels and Calculator** | Two reusable kernels (`Bitemporal`, `Defeasible`) with their Mexican instances, and `mxlaw-calc`. Registered as `support_modules` in `tools/modules.json`. Never imported by `MxLaw.lean`. | `AuditKernel.lean` (`57` theorems) |
| `Iniciativas/*.lean` | **Quarantined Bills** | Pre-vote legislative proposals (e.g., Senate AI Bill `LXVI/3PPO-383/165643`). Never imported by `MxLaw.lean`. | `AuditIniciativas.lean` (`15` theorems) |
| `Cases/*.lean` | **Quarantined Case Studies** | Reader-requested or topical multi-instrument analyses (e.g., `LeyAgraria_PueblosAfromexicanos`). Never imported by `MxLaw.lean`. | `AuditCases.lean` (`51` theorems) |
| `comparative/eu_mx_ai_act/` | **Comparative Bridge** | Standalone Lean package importing `ValentinStrach/eu-law-lean` alongside Mexico's AI Bill (`12` theorems, `34` `#guard` startup checks). | `AuditCompare.lean` |
| `data/` | **Pinned Structural CSVs** | `laws.csv` (824), `units.csv` (304,132), `references.csv` (65,235), `definitions.csv` (7,042), `provenance.json`. | `tools/generate.py` |
| `faults/` | **Kernel-Checked Faults** | `confirmed_defects.csv` (242 across 113 families), `unresolved.csv`, `repealed_targets.csv`, `repealed_fracciones.csv`, `missing_fracciones.csv`, `duplicate_keys.csv`, `relative_range_defects.csv`, `SCHEMA.md`. | `tools/export_faults.py` |
| `reviews/` | **Audited Evidence JSONs** | `official_verifications.json`, `scjn_invalidations_audit.json`, `reglamentos_brechas_audit.json`, `impuestos_carbono_mexico_audit.json`, `optimizacion_carbono_multiley.json`, `vacatio_legis_audit.json`, `zombie_laws_audit.json`, `zombie_organs_audit.json`, `reform_ci_scorecard_2024_2026.json`, `kernel_2027_evidence.json`, `evidence_coverage.json`, `iniciativas/`, `cases/`. | `tools/check_site_agreement.py` & `tools/check_evidence_parity.py` |

## 2. Fast Agent Workflows (Zero External Python Dependencies)

Requires `elan` (pinned `leanprover/lean4:v4.36.0`) and Python 3.11+ stdlib only (no Mathlib, no pip packages).

### Verify all formal modules and axioms (~15 s)
```bash
mapfile -t MODS < <(python3 -c 'import json; print("\n".join(m["lean_module"] for m in json.load(open("tools/modules.json"))["modules"]))')
lake build "${MODS[@]}" Iniciativas Cases
bash tools/audit.sh
```

### Query faults, citations, or statutory metadata locally
```bash
# Export unified 1,085-row fault SQLite / CSV / JSONL bundle (with legal_status triage)
python3 tools/export_faults.py --out-dir build/faults_bundle
python3 tools/export_faults.py --self-test

# Lint a proposed legislative bill against all 824 enacted laws (< 3 s)
python3 tools/lint_bill.py --self-test
python3 tools/lint_bill.py examples/bills/iniciativa_aguinaldo_30_dias.json

# Check SCJN freshness, site-to-Lean parity, and evidence-to-Lean parity
python3 tools/check_freshness.py --self-test
python3 tools/check_site_agreement.py
python3 tools/check_evidence_parity.py
```

### Connect an MCP agent to the full 824-law SQLite registry (835,714 sub-article URNs)
Download `mx_law_registry.sqlite.zst` from [GitHub Releases](https://github.com/CoyStan/lean-mexican-law/releases) and launch the read-only stdio MCP server (see [docs/MCP.md](docs/MCP.md)):
```bash
python3 tools/mcp_server.py --db /path/to/mx_law_registry.sqlite
```
Tools exposed: `resolve_urn`, `list_subarticles`, `citations_to`, `search_faults` (supports `legal_status` filter), `verify_text_hash`, `check_reform_impact`, and `find_relocated_nodes`.

### Calculate with the proved functions
Do not calculate payroll tax, overtime, severance or *apología* outcomes by hand or in another language. Run the compiled Lean functions and pass on their warnings (see [docs/CALCULATOR_MCP.md](docs/CALCULATOR_MCP.md)):
```bash
lake build mxlaw-calc
.lake/build/bin/mxlaw-calc '{"calculator": "isr_payroll_2026", "input": {"gross_monthly_cents": 1149267}}'
python3 tools/mcp_server.py --calc-only   # MCP tools eval_isr_payroll_2026, eval_jornada_2027, eval_liquidacion_laboral, eval_apologia_33
```
After a change in a statutory module, run `python3 tools/run_case_benchmark.py` and `python3 tools/semantic_mutation_check.py`. After a change in `reviews/` or in the list of modules, run `python3 tools/check_evidence_parity.py --write-coverage` and read the diff.

### Verify the EU vs. Mexico comparative AI package
```bash
cd comparative/eu_mx_ai_act
lake build EuMxAiCompare
lake env lean AuditCompare.lean
```

## 3. Non-Negotiable Verification Rules

1. **Zero trust escapes:** Never introduce `sorry`, `admit`, `native_decide`, custom `axiom`, `@[extern ...]`, or `implemented_by` anywhere in `MxLaw/`, `Iniciativas/`, `Cases/`, `tools/`, or `comparative/`. `tools/audit.sh` lexes all 883 tracked Lean files, checks `#print axioms` on `Audit.lean`, `AuditIniciativas.lean`, `AuditCases.lean`, and `AuditKernel.lean`, and runs `lake exe audit-env` over every declaration of the hand-written modules (`comparative/eu_mx_ai_act/AuditCompare.lean` runs in its own CI job).
2. **Anchor claims to pinned data:** Whenever writing a new formal proof about a Mexican statute, anchor to compiled `MxLaw.Gen.L_*` declarations (`id`, `edition`, `articles.length`, `refs`) and record exact official-source citations in `reviews/`.
3. **Respect `legal_status` triage:** Never present `pending_vacatio_legis`, `resolved_by_transitorio`, `orphan_sanction_inapplicable`, `resolved_by_jurisprudence`, or `contested_interpretation` entries as unambiguous open defects. Model competing statutory readings explicitly when text is ambiguous.
4. **Epistemic boundary:** Structural and formal proofs certify properties of the pinned statutory texts and encoded models. Never present outputs as legal advice, compliance determinations, or official statements of *vigencia*.
