# Contributing to Mexican Law in Lean

Contributions from **lawyers, legal scholars, economists, data researchers, and Lean / Python engineers** are welcome. You can write issues and pull requests in **Spanish or English**.

> **Not legal, tax, or compliance advice.** This repository proves mathematical and structural consequences of pinned statutory texts. Every substantive correction is logged publicly in [CORRECTIONS.md](CORRECTIONS.md).

---

## Four Ways to Contribute

### 1. Contest or Refine a Finding (No Lean or Code Required)

If a theorem, statutory reading, rate calculation, or confirmed defect in [FINDINGS.md](FINDINGS.md), `reviews/*.json`, or `faults/confirmed_defects.csv` has been superseded by a recent reform, misses an applicable transitory article or binding SCJN thesis, or admits a second defensible legal reading, please open a **[Contest a finding](https://github.com/CoyStan/lean-mexican-law/issues/new?template=contest-finding.yml)** issue.

Please include:
- The finding ID, module/theorem name (e.g. `MxLaw.ImpuestosCarbono`), or `fault_id` / `ref_key` from `faults/*.csv`.
- What the repository currently states vs. what the official text says.
- The official gazette source (*Diario Oficial de la Federación*, state *Periódico Oficial*, or SCJN *Semanario Judicial* registry number) and publication date.

**Editorial rule on readings:** when statutory text admits two defensible readings, we do not pick one by opinion; we document both and, where formalizable, prove the consequence of each. Human legal reviews and AI-assisted reviews are always labeled separately.

---

### 2. Verify Unverified Candidates or Report Parsing / Freshness Bugs

Every flagged row in `faults/unresolved.csv`, `faults/repealed_targets.csv`, `faults/repealed_fracciones.csv`, `faults/missing_fracciones.csv`, and `faults/duplicate_keys.csv` stays unverified until checked against official gazette texts (see [faults/SCHEMA.md](faults/SCHEMA.md)).

To verify a candidate or flag a bad capture, stale edition, or regex false positive, open a **[Corpus or parsing bug](https://github.com/CoyStan/lean-mexican-law/issues/new?template=corpus-or-parsing-bug.yml)** issue (or a PR updating `reviews/`) with:
- `fault_kind` (`unresolved`, `repealed_target`, `repealed_fraccion`, `missing_fraccion`, or `duplicate_key`) and `ref_key` (or `law_id` + `unit_id`).
- Proposed classification:
  - `confirmed_defect`: the citing provision is active and points to a repealed or nonexistent target in the official published text.
  - Use `resolved_by_transitorio` for references expressly addressed by a transitional clause. Cite the decree, provision, scope and effective date.
  - Use `orphan_sanction_inapplicable` for a sanction whose corresponding offense was repealed. Distinguish the proof of that link from the editorial assessment.
  - `pending_vacatio_legis`: a future effective date explains the clash (`YYYY-MM-DD`).
  - `resolved_by_jurisprudence`: a binding SCJN thesis resolves or construes the textual clash (include thesis & *registro digital*).
  - `corpus_gap`: the official published text is valid, and the discrepancy comes from a stale, truncated, or mis-split consolidation.
  - `extractor_error`: the citation regex misattributed a cross-law, multi-*apartado*, or historical reference.
- Official source URL and publication date.

**Common false-alarm patterns in Mexican statutory text to watch for:**
- **Multi-*apartado* fractions:** fraction `III` repealed in *Apartado A* while still live in *Apartado B* of the same article.
- **Partial-paragraph repeal notes:** an article opening with `(DEROGADO PRIMER PÁRRAFO, ...)` whose remaining paragraphs are still in force.
- **Active derogation clauses:** transitory or reform text that intentionally cites a repealed article to repeal or amend it (`Se deroga el artículo...`).
- **Pending *vacatio legis*:** a published decree whose repeal or reform takes effect on a future date.
- **Transitional ultra-activity:** a transitory clause keeping an older provision alive for pending proceedings or prior fiscal years.
- **Omitted tables in plain-text captures:** GWP conversion tables or annexes missing from plain-text consolidations (a `corpus_gap`, not a statutory defect).

---

### 3. Propose or Write a Lean Formalization

Lean works best on **quantitative rules, cross-law interactions, thresholds, deadlines, and structural invariants** (such as UMA vs. minimum-wage overlaps, tax cliffs, transition schedules, or comparative statutory rules) rather than open-ended interpretive standards.

To pitch a concrete statutory question before coding, open a **[Propose a formalization](https://github.com/CoyStan/lean-mexican-law/issues/new?template=propose-formalization.yml)** issue.

**Where new modules belong:**
- `MxLaw/`: enacted Mexican federal or state statutes (audited in [Audit.lean](Audit.lean)).
- `Iniciativas/`: pre-vote legislative bills (quarantined from enacted-law counts).
- `Cases/`: topical case studies (quarantined from enacted-law counts).
- `comparative/`: standalone cross-jurisdiction packages (e.g. [comparative/eu_mx_ai_act/](comparative/eu_mx_ai_act/)).

**Standards for formal Lean modules:**
- **Core Lean only** (version pinned in [lean-toolchain](lean-toolchain), no Mathlib).
- **Zero `sorry`, zero `admit`, zero `native_decide`, zero custom axioms** (every audited theorem must rely only on standard Lean axioms, checked by `tools/audit.sh`).
- **Pinned provenance:** cite exact DOF / *Periódico Oficial* decree dates, SCJN edition dates, or official parameters (INEGI UMA, CONASAMI SMG, RMF) in the module docstring and record verbatim quotes with SHA-256 hashes in `reviews/*.json`.
- **Neutral framing:** strictly non-partisan language, explicit non-legal-advice notice, and explicit assumptions/limitations whenever a model omits administrative rules, amparos, or secondary interpretations.
- **Registration:** wire enacted modules into `MxLaw.lean`, `Audit.lean`, `tools/modules.json`, and `tools/check_evidence_parity.py`, and regenerate `reviews/evidence_coverage.json` with `python3 tools/check_evidence_parity.py --write-coverage`. New files in `reviews/` must state the full `base_commit` of the corpus they used.

---

### 4. Build Empirical Companions on Top of the Pinned Parameters

This repository and [radar-normativo.com.mx](https://radar-normativo.com.mx/) focus strictly on the **statutory text and its formal consequences**. Pairing the verified formulas and thresholds here with public empirical datasets (INEGI ENOE/ENIGH, SHCP, SAT, SEMARNAT, etc.) in external companion repositories is strongly encouraged:
- Pin the exact commit SHA of `CoyStan/lean-mexican-law` you are reproducing.
- Add parity tests checking your numerical implementation against the exact centavo/integer values proved in Lean.
- Feel free to open an issue or mention your companion project so others can find it.

---

## Local Verification Before Opening a PR

All checks below run offline with Lean (via [elan](https://github.com/leanprover/elan)) and Python 3.11+ (standard library only):

```bash
# Build all hand-written enacted modules + quarantined tracks
python3 -c 'import json; print("\n".join(m["lean_module"] for m in json.load(open("tools/modules.json"))["modules"]))' \
  | xargs lake build Iniciativas Cases mxlaw-calc audit-env

# Run lexer + axiom audit across all tracked Lean files
bash tools/audit.sh

# Run evidence, schema, and quote parity checks
python3 tools/check_evidence_parity.py

# Run worked cases, unit tests and the mutation smoke test
python3 tools/run_case_benchmark.py
python3 -m unittest discover -s tests
python3 tools/semantic_mutation_check.py --smoke

# Run deterministic CLI & exporter self-tests
python3 tools/lint_bill.py --self-test
python3 tools/check_freshness.py --self-test
python3 tools/export_faults.py --self-test

# Verify site & redirector build cleanly
python3 tools/build_site.py
python3 tools/build_pages_redirect.py
```

If your PR touches [comparative/eu_mx_ai_act/](comparative/eu_mx_ai_act/), also run:

```bash
(cd comparative/eu_mx_ai_act && lake build EuMxAiCompare && lake env lean AuditCompare.lean)
```
