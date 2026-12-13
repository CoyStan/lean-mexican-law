# Mexican Law in Lean 4

[![Lean 4 CI](https://github.com/CoyStan/lean-mexican-law/actions/workflows/lean.yml/badge.svg)](https://github.com/CoyStan/lean-mexican-law/actions/workflows/lean.yml)

> **Interactive platform & live law reader (Spanish):** [radar-normativo.com.mx](https://radar-normativo.com.mx/) · **Plain findings table:** [FINDINGS.md](FINDINGS.md)
>
> **Open to corrections:** Issues and PRs are welcome; see [CONTRIBUTING.md](CONTRIBUTING.md) and our public [CORRECTIONS.md](CORRECTIONS.md) log.

Machine-checked compilation of **824 enacted Mexican federal and state statutes** paired with **20 formal Lean 4 proof modules** (`130` audited theorems in [Audit.lean](Audit.lean)) and a quarantined pre-vote bill track ([Iniciativas/](Iniciativas/), `8` audited theorems in [AuditIniciativas.lean](AuditIniciativas.lean)). Built on core Lean 4.36.0 only (no Mathlib, zero `sorry`, zero `native_decide`, standard Lean 4 axioms only, verified in CI by [tools/audit.sh](tools/audit.sh)).

### Three Headline Results

1. **Citation graph & legal-status triage across 824 statutes:** `261,217` articles and `67,591` kernel-checked citations yield **`253` confirmed citation defects** across `113` families ([faults/confirmed_defects.csv](faults/confirmed_defects.csv)), explicitly triaged by `legal_status` (`240` `open_defect`, `13` `pending_vacatio_legis`) so pending DOF effective dates and SCJN-resolved clashes are never conflated with open errors. A deterministic replay of **92 consecutive 2024-2026 DOF decrees** across 15 flagship federal codes flags `237` shifted paragraphs and `158` blast-radius hits ([reviews/reform_ci_scorecard_2024_2026.json](reviews/reform_ci_scorecard_2024_2026.json)).
2. **Closed-form payroll cliff & optimal reform synthesis (under the encoded 2026 formulas):** Proves that a `$0.01` raise above the 2026 minimum wage reduces monthly take-home pay (`-$369.17` Zona General; `-$1,455.04` ZLFN; `-$535.64` at the Subsidio threshold), proves the **Payroll Reform Trilemma**, and proves pointwise fiscal optimality of a 2-instrument self-indexing fix for any wage distribution ([ImssNomina2026.lean](MxLaw/ImssNomina2026.lean), [OptimoSalarial.lean](MxLaw/OptimoSalarial.lean)).
3. **Quarantined pre-vote bill auditing ([Iniciativas/](Iniciativas/)):** First formal audit of a freshly filed federal bill (Senate AI bill `LXVI/3PPO-383/165643`, Dec 10, 2026; `240` articles, kept strictly isolated from the 824 enacted laws). Checks all `144/144` internal citations in range, identifies `1` abrogated federal law cited in `Art. 9 #18` (LGMR, abrogated July 16, 2025), `8` articles with restarted `I..N` fraction lists, and the sequencing gap between Exposición de Motivos p. 15 (`CPEUM Art. 73`) and `Transitorio Primero`.

> **Epistemic boundary:** Structural checks certify properties of the pinned statutory texts; formal modules certify exact mathematical consequences **of the encoded statutory models** (not legal advice, not official *vigencia*, and not a prediction of how a court will rule). Where binding SCJN *jurisprudencia* resolves or contests a literal textual clash, we tag it explicitly (`resolved_by_jurisprudence`, `contested_interpretation`, `pending_vacatio_legis`) per [faults/SCHEMA.md](faults/SCHEMA.md).

---

## At a Glance

| Metric | Value | Source |
| --- | --- | --- |
| **Enacted statutes compiled in Lean 4** | **824** (`475` federal + `349` state across all 32 states, including all 32 state constitutions and 27 state condominium laws) | [data/laws.csv](data/laws.csv) |
| **Structural units & AST** | **261,217** articles (`259,816` with `Libro/Título/Capítulo/Sección` AST paths), **42,912** transitorios, **280,022** fracciones, **48,777** incisos | [data/units.csv](data/units.csv) |
| **Kernel-verified citations** | **67,591** (`52,017` intra-law + `15,574` cross-law) + **12,721** fracción checks (`45` Apartado-qualified units) | [data/references.csv](data/references.csv) |
| **Confirmed citation defects (triaged)** | **253** across **113** families (`240` `open_defect` + `13` `pending_vacatio_legis`); plus `2` CFF Art. 82 orphan sanctions proved in `CffArt81_82.lean` | [faults/confirmed_defects.csv](faults/confirmed_defects.csv) |
| **Other structural audits** | **39** confirmed gazette duplicate article keys · **938** active *salario mínimo* articles classified across `260` laws · **520** active articles citing `16` abrogated federal laws (`186` distinct laws) · **162** live abolished-organ refs (`79` laws) | [reviews/](reviews/) |
| **Enacted Lean 4 modules** | **23** hand-written modules (`Basic`, `Params`, `20` formal analyses, `Mutation`) + **824** per-law modules (**847 total**, **130** audited theorems) | [MxLaw/](MxLaw/) |
| **Quarantined pre-vote bills** | **2** modules (`LeyGeneralIA_2026_12_10`, `LeyGeneralIA_2026_12_10_StressTest`, **8** audited theorems; never mixed into `MxLaw/` or `summary.json`) | [Iniciativas/](Iniciativas/) |
| **Quarantined topical case studies** | **1** module (`LeyAgraria_PueblosAfromexicanos`, **6** audited theorems; never mixed into `MxLaw/` or `summary.json`) | [Cases/](Cases/) |

---

## Selected Findings

| Finding | Scope | What Lean / Verification Shows (Under the Encoded Model) | Module / Dataset |
| --- | --- | --- | --- |
| **Payroll cliffs & optimal reform (2026)** | LISR + Subsidio + LSS Art. 36 | A `$0.01` raise above minimum wage drops monthly take-home pay `-$369.17` (Zona General) / `-$1,455.04` (ZLFN); a `$0.01` raise at `$11,492.66` drops net pay `-$535.64`. Proves the Payroll Reform Trilemma and pointwise fiscal optimality of a 2-instrument self-indexing fix (`∀` wage distributions). | [ImssNomina2026.lean](MxLaw/ImssNomina2026.lean), [OptimoSalarial.lean](MxLaw/OptimoSalarial.lean) |
| **Pre-vote Senate AI bill audit (Dec 2026)** | `LXVI/3PPO-383/165643` (`240` arts., quarantined) | `144/144` internal citations valid; `48/49` named federal laws in corpus; **`1` abrogated law** (`Art. 9 #18` cites LGMR, abrogated July 16, 2025); `8` articles restart `I..N` fraction lists; sequencing gap between Exposición de Motivos p. 15 (`CPEUM Art. 73`) and `Transitorio Primero`; positive consistency check on `Art. 161` carve-out. | [LeyGeneralIA_2026_12_10.lean](Iniciativas/LeyGeneralIA_2026_12_10.lean), [StressTest](Iniciativas/LeyGeneralIA_2026_12_10_StressTest.lean) |
| **RESICO whole-base cliffs** | LISR Arts. 113-E & 113-F | All 4 bracket thresholds drop net income (`-$12,499.99` on `$0.01` at `$2.5M`, `$12,820.50` annual dead zone); 2027 `$5M` cap modeled against Art. 152. | [Resico.lean](MxLaw/Resico.lean) |
| **Dead pension bands (2026-2030)** | LSS Art. 168 & LISR Art. 151 | Row 2 (`[1.01 SM, 1.50 UMA]`) is mathematically empty (`∅`), leaving `3` dead employer bands in Zona General and `5` in ZLFN; `+$0.01` above SMG spikes employer CEAV up to `+$961.36/mo` by 2030. | [PensionesLss2030.lean](MxLaw/PensionesLss2030.lean) |
| **Mexican Constitution (136/136 arts.)** | CPEUM | Direct textual clash between Art. 94 (2-yr rotating SCJN Presidency) and Art. 97 (4-yr Pleno election); Art. 100 TDJ 5-judge / 3-commission / 4-vote pigeonhole impossibility; Art. 79 & Guanajuato Constitution Art. 66 broken judicial-reform citations. | [CpeumAuditoria.lean](MxLaw/CpeumAuditoria.lean) |
| **Cross-law broken citations** | Federal & State (`15,574` refs) | `LGE` Art. 111 & `Ley Reglamentaria Art. 3o` cite repealed `CPEUM` Art. 3o fr. IX (2024); `LCF` Arts. 26 & 26-A (FONE) cite nonexistent `LGE` Art. 12 fr. X (1993 numbering); `CFF` Arts. 36-bis & 81 cite `LIVA` Art. 29 fr. VIII (repealed 2002) and `LISR` ROGS arts. (`pending_vacatio_legis` `2027-01-01`); Sonora Código de Familia Art. 105 cites 5 repealed Sonora Civil Code articles. | [confirmed_defects.csv](faults/confirmed_defects.csv) |
| **CNPP (490/490 arts.)** | Criminal Procedure | Art. 476 appellate hearing windows are strictly disjoint (`∅`); Art. 417 (`imputable`) & Art. 240 (seizure) invert boolean polarity. *(Literal Art. 82 vs. Art. 87 electronic-notification clash is tagged `resolved_by_jurisprudence`: SCJN `1a./J. 46/2023 (11a.)`.)* | [CnppAuditoria.lean](MxLaw/CnppAuditoria.lean) |
| **Ley de Amparo (272/272 arts.)** | Constitutional Litigation | Art. 254 unitless fine and Art. 88/129 reference shifts. *(Literal Art. 126 vs. Art. 127 extradition clash is tagged `resolved_by_jurisprudence`: SCJN `1a./J. 165/2024 (11a.)`; Art. 158 `Título Quinto` reference is tagged `contested_interpretation`: `2a./J. 121/2017 (10a.)`.)* | [AmparoAuditoria.lean](MxLaw/AmparoAuditoria.lean) |
| **2027-2030 Workweek Transition** | CPEUM 123-A & LFT Arts. 58-68 | Two literal readings of LFT Art. 68 ¶2 diverge in overtime pay during 2027-2029 and **provably converge in 2030** (`∀ w r`). | [Jornada2027.lean](MxLaw/Jornada2027.lean) |
| **Verified Before/After Patches** | 25 legislative proposals | Separates `15` unambiguous hygiene diffs from `10` multi-option policy designs, proving linear phase-outs & marginal brackets eliminate each modeled payroll/RESICO cliff (`∀ g`). | [ParchesVerificados.lean](MxLaw/ParchesVerificados.lean) |

---

## Formal Lean 4 Modules

### Enacted Law (`MxLaw/`: 20 Formal + Core / Params / Mutation)

| Module | Topic | Key Machine-Checked Result |
| --- | --- | --- |
| [Basic.lean](MxLaw/Basic.lean) | Core Level-1 AST & verifier | Single-pass `O(N+M)` `scanRefs`, `ByteTrie` `scanDups`, 6 soundness/completeness meta-theorems. |
| [Params.lean](MxLaw/Params.lean) | Typed 2026 statutory constants | Exact centavo `SMG`, `UMA`, RMF 2026 brackets, integration factors, and ordering proofs. |
| [Mutation.lean](MxLaw/Mutation.lean) | Negative / mutation tests | Proves `scanRefs`, `scanDups`, Apartado checks, and `BillLinter` catch 8 injected failure modes. |
| [OptimoSalarial.lean](MxLaw/OptimoSalarial.lean) | Closed-form payroll optimality | 10 theorems proving pointwise optimality of `N*_τ(g)` for any wage distribution, the Payroll Reform Trilemma, 2-instrument zero-gap realizability, and exact closed-form bounds for the Eternal 2-Slope (`1.22 / 80.5% / 1.15 / 1.52 SMG`, Clause A & B) reform. |
| [ImssNomina2026.lean](MxLaw/ImssNomina2026.lean) | Real net pay (ISR + IMSS) | Combined cliffs (`-$369.17` General / `-$1,455.04` ZLFN at SMG + `-$535.64` at Subsidio), `$426.16`/`$1,803.51`/`$621.34` dead zones, 25-UMA cap. |
| [IsrTarifas.lean](MxLaw/IsrTarifas.lean) | RMF 2026 ISR + Subsidio | Bracket partition, `-$535.64` cliff, `$601.03` dead zone, unique `-$0.01` rounding cliff at `$141,880.67`. |
| [SalarioMinimoCascada.lean](MxLaw/SalarioMinimoCascada.lean) | Minimum-wage quadruple shock | Proves `SMG + $0.01` simultaneously triggers 4 shocks (LSS 36, LSS 168, LISR 93-I overtime, LFT 97/110 FONACOT/INFONAVIT) + LISR 93 anti-cliff guard & LFT 486/502 death indemnity gap (`$1.26M`). |
| [Jornada2027.lean](MxLaw/Jornada2027.lean) | 2026-2030 LFT workweek | Hours conservation, 2027-2029 Art. 68 divergence witnesses, universal 2030 convergence. |
| [Resico.lean](MxLaw/Resico.lean) | RESICO & 2027 `$5M` cap | 4 monthly & 4 annual cliffs (`-$12,499.99`), `$12,820.50` dead zone, Art. 152 crossovers. |
| [AguinaldoPtu2026.lean](MxLaw/AguinaldoPtu2026.lean) | Aguinaldo, Vacaciones, PTU | UMA drift leaves minimum-wage aguinaldo taxable above `$234.63/day`; `$25k` PTU tenure gap. |
| [LiquidacionLft.lean](MxLaw/LiquidacionLft.lean) | Severance & ZLFN crossover | 15-year resignation cliff (`$0 -> $113k/$158k`); ZLFN *prima de antigüedad* crosses `90 UMAs`. |
| [Art54Pluris.lean](MxLaw/Art54Pluris.lean) | CPEUM Art. 54 seat caps | Neutral arithmetic of `300`, `+8%`, `334` supermajority, and party vs. coalition `24`-seat divergence. |
| [CffArt81_82.lean](MxLaw/CffArt81_82.lean) | CFF Arts. 81-82 fines | `40/40` active coverage, exact `2` 2013 orphan sanctions, RMF updates cannot clear them (`∀ upd`). |
| [PensionesLss2030.lean](MxLaw/PensionesLss2030.lean) | LSS Art. 168 & LISR Art. 151 | Inverted empty band, `3`/`5` dead bands, SMG & 4-UMA employer cliffs, `$213,973` deduction cap. |
| [RetiroAfore2026.lean](MxLaw/RetiroAfore2026.lean) | LSS Art. 170 retirement matrix | Exact 330-cell closed form, 874 vs. 875 week cliff, January 1 trap, empty 2026 row & *cuota social* dead rows. |
| [CondominioMexico.lean](MxLaw/CondominioMexico.lean) | 32-state condominium rules | 29 modeled states (+ 3 corpus gaps), 26/29 last-call single-vote collapse, quorum & delinquency deadlocks. |
| [ErrorDeSaltoScjn.lean](MxLaw/ErrorDeSaltoScjn.lean) | SCJN `P./J. 90/99` doctrine | Universal theorems: marginal brackets prevent `error de salto`; whole-base jumps force it. |
| [JurisprudenciaLaboral.lean](MxLaw/JurisprudenciaLaboral.lean) | SCJN labor & ISSSTE rulings | Art. 48 simple vs. compound crossover at month 118; ISSSTE 10-UMA vs. 10-SMG (`-$59,319/mo`). |
| [BillLinter.lean](MxLaw/BillLinter.lean) | Pre-publication bill linter | Replays DOF 2024-09-15 & 2025-04-16 breakages; quantifies pending 30-day aguinaldo ripple (`4.92x`). |
| [CpeumAuditoria.lean](MxLaw/CpeumAuditoria.lean) | 136-article CPEUM audit | 8 theorems covering Art. 94/97, Art. 100 TDJ pigeonhole, Art. 127 III, Art. 74 IV, quorums. |
| [AmparoAuditoria.lean](MxLaw/AmparoAuditoria.lean) | 272-article Amparo audit | 5 zero-axiom theorems: Art. 126/127 extradition, Art. 158 wrong Title, Art. 88/129 shifts, Art. 254 (with SCJN `legal_status` tags in `reviews/amparo_audit.json`). |
| [CnppAuditoria.lean](MxLaw/CnppAuditoria.lean) | 490-article CNPP audit | 7 theorems: Art. 476 disjoint windows, Art. 82/87 clash, Art. 417 & Art. 240 polarity flips (with SCJN `legal_status` tags in `reviews/cnpp_audit.json`). |
| [ParchesVerificados.lean](MxLaw/ParchesVerificados.lean) | Verified Before/After patches | 15 theorems proving proposed phase-outs, marginal tables, and universal self-indexing (`∀ S`) eliminate each cliff. |

### Quarantined Pre-Vote Bills (`Iniciativas/`: Never Mixed with Enacted Law)

| Module | Bill | Key Machine-Checked Result |
| --- | --- | --- |
| [LeyGeneralIA_2026_12_10.lean](Iniciativas/LeyGeneralIA_2026_12_10.lean) | Senate AI Bill (`LXVI/3PPO-383/165643`, Dec 10, 2026) | 6 zero-axiom theorems: `240` articles in range, `144/144` internal refs valid, `48/49` named federal laws live + `1` abrogated (`Art. 9 #18`, LGMR), `8` restarted-fraction articles, Art. 235 fine-band overlap, Transitorio Séptimo phase-in ordering. |
| [LeyGeneralIA_2026_12_10_StressTest.lean](Iniciativas/LeyGeneralIA_2026_12_10_StressTest.lean) | Same snapshot (focused Level-3 checks) | 2 theorems (`[propext]`): sequencing gap between Exposición de Motivos p. 15 (`CPEUM Art. 73`) and `Transitorio Primero`, plus positive non-contradiction proof on `Art. 161` last-paragraph carve-out. |

### Quarantined Topical Case Studies (`Cases/`: Separate from Core Metrics)

| Module | Topic | Key Machine-Checked Result |
| --- | --- | --- |
| [LeyAgraria_PueblosAfromexicanos.lean](Cases/LeyAgraria_PueblosAfromexicanos.lean) | Ley Agraria (`2025-11-14`), CPEUM Art. 2o (`2024-09-30`), LOTA (`1998-01-23`), and 4 agrarian *Reglamentos* | 6 theorems (standard axioms only): anchors directly to 7 pinned `MxLaw.Gen.L_*` declarations (`id`, `edition`, exact unit counts, `L_cpeum.refs`, `Nodup`); checks internal `Art. 164` vs. `Art. 106` explicit-naming asymmetry for Afro-Mexican communities, `RITA` (`2026-09-14`, `Arts. 81, 121, 190`) explicit-naming asymmetry vs. `Art. 164`, stale 1992 `Art. 4o` pointer in `Art. 106` (effective `2001-08-15` transition), `Transitorio Tercero` calendar-day offsets, and `0` explicit naming in the 3 pre-2013 *Reglamentos* plus `8` statutory + `4` regulatory active legacy SRA articles (`12` total). |

---

## Five Levels of Formalizing Law: What Lean Proves and What It Does Not

To keep our claims strictly honest about what a proof assistant checks versus what belongs to courts and legislatures, this repository adopts the **five-level ladder (Levels 0-4)** articulated by **Michael Bommarito** in [*What It Would Mean to Compile the Law*](https://michaelbommarito.com/blog/what-it-would-mean-to-compile-the-law/) and [*What Compiling the Law Actually Looks Like*](https://michaelbommarito.com/blog/what-compiling-the-law-actually-looks-like/) (see also the companion *Formalizing Law* / *Verifiable Law* work with Damien Riehl, Daniel Martin Katz, and Dirk Hartung). As Bommarito emphasizes, **linking citations (Level 1) is not compiling executable rules (Level 3), and neither settles human judgment or legal authority (Level 4)**:

| Level (Bommarito, 2026) | What this layer covers in `lean-mexican-law` | What the machine certifies vs. what stays outside |
| --- | --- | --- |
| **Level 0 · Official source text** | Pinned corpus of 824 federal and state statutes (`data/provenance.json`) plus official DOF / SCJN captures verified by SHA-256. | Establishes exact text provenance; cannot detect gazette print errors until checked against official PDFs ([reviews/official_verifications.json](reviews/official_verifications.json)). |
| **Level 1 · Outline & cross-reference graph** | **824 generated modules** (`MxLaw/Gen/*.lean`) + [Basic.lean](MxLaw/Basic.lean) checking `261,217` articles and `67,591` citations. | Certifies structural keys, `scanRefs`, and `scanDups` with zero missed duplicates. Does **not** execute statutory prose or validate legal effect. |
| **Level 2 · Typed quantities, dates & definitions** | [Params.lean](MxLaw/Params.lean) (exact centavo `SMG`, `UMA`, RMF 2026 brackets, integration factors) and typed definitions across the 20 formal modules. | Enforces exact integer sorts and explicit statutory parameters; cannot determine whether a future RMF or decree supersedes a parameter without updating the capture. |
| **Level 3 · Executable rules, proofs & mechanism design** | **20 hand-written enacted modules** (`130` audited theorems) + **2 quarantined bill modules** (`8` audited theorems): payroll cliffs, RESICO, AFORE, 32-state condominiums, full-statute audits, verified patches, and closed-form optimality ([OptimoSalarial.lean](MxLaw/OptimoSalarial.lean)). | Certifies exact universal properties (`∀`), counterexamples, contradictions, and before/after behavior of the encoded statutory formulas. Does **not** resolve unmodeled facts or external decrees. |
| **Level 4 · Disputed facts, judgment & legal authority** | Explicitly **outside** the Lean kernel. Where literal text clashes with binding SCJN *jurisprudencia* ([ErrorDeSaltoScjn.lean](MxLaw/ErrorDeSaltoScjn.lean), [JurisprudenciaLaboral.lean](MxLaw/JurisprudenciaLaboral.lean)) or two statutory readings diverge ([Jornada2027.lean](MxLaw/Jornada2027.lean)), both readings are modeled side by side and tagged via `legal_status`. | Constitutionality, *vigencia*, open-textured standards, fact-finding, and policy choices (e.g., Clause A vs. Clause B) belong strictly to courts, agencies, legislatures, and affected citizens. |

> **Not legal advice:** Nothing in this repository or its web showcase constitutes legal, tax, labor, or compliance advice, nor an official determination of *vigencia*. Always consult the *Diario Oficial de la Federación*, state official gazettes, and qualified Mexican legal counsel.

---

## Quickstart & Reproducibility

Requires [elan](https://github.com/leanprover/elan) (pins `leanprover/lean4:v4.36.0`) and Python 3.11+ (stdlib only, no pip installs, no Mathlib).

```bash
# 1. Build core + all 20 formal enacted modules + quarantined Iniciativas (~15 s)
lake build MxLaw.Basic MxLaw.Params MxLaw.Mutation \
  MxLaw.Jornada2027 MxLaw.IsrTarifas MxLaw.ImssNomina2026 \
  MxLaw.Resico MxLaw.AguinaldoPtu2026 MxLaw.LiquidacionLft MxLaw.Art54Pluris \
  MxLaw.CffArt81_82 MxLaw.ErrorDeSaltoScjn MxLaw.JurisprudenciaLaboral \
  MxLaw.BillLinter MxLaw.CpeumAuditoria MxLaw.PensionesLss2030 \
  MxLaw.RetiroAfore2026 MxLaw.CondominioMexico MxLaw.AmparoAuditoria \
  MxLaw.CnppAuditoria MxLaw.ParchesVerificados MxLaw.SalarioMinimoCascada \
  MxLaw.OptimoSalarial Iniciativas Cases

# 2. Run the automated axiom & trust-minimization audit (#print axioms)
bash tools/audit.sh

# 3. Pre-publication legislative bill linter across all 824 laws (<3 s)
python3 tools/lint_bill.py --self-test
python3 tools/lint_bill.py examples/bills/iniciativa_aguinaldo_30_dias.json

# 4. Regenerate Lean modules / faults, site-data.json contract, and Pages redirector
python3 tools/generate.py
python3 tools/export_site_data.py
python3 tools/build_pages_redirect.py
python3 tools/check_site_agreement.py

# 5. Optional: RAM-safe tiered kernel rebuild of all 847 enacted modules (16 GB RAM laptop)
./tools/build_all.sh 1 2 3
```

---

## Open Canonical Registry, Reform CI Scorecard & MCP Server

- **2024-2026 Federal Reform CI Scorecard:** [reviews/reform_ci_scorecard_2024_2026.json](reviews/reform_ci_scorecard_2024_2026.json) replays **92** consecutive DOF decrees across **15** flagship federal laws/codes (`CPEUM`, `CFF`, `LISR`, `LSS`, `LFT`, `LAMP`, `CNPP`, `CCF`, `CPF`, `LGE`, `LGIPE`, `LGSM`, `LFPA`, `Ley Aduanera`, `LCF`) against the 824-law citation graph, detecting **237** shifted paragraphs and **158** blast-radius findings (`110` high, `12` medium, `36` low) across **18** flagged decrees, each with a content-addressed `receipt_id`.
- **Downloadable Open Registry & Fault Bundle:** [GitHub Releases](https://github.com/CoyStan/lean-mexican-law/releases) distributes the deterministic, indexed SQLite registry (`mx_law_registry.sqlite.zst`: `824` laws, `304,129` units, `835,709` sub-article canonical `node_urn`s with `raw_sha256` / `norm_sha256`, `152,667` citation edges, and `1,096` verified Nivel 0-3 faults) plus standalone `all_faults.{sqlite,csv,jsonl}` and `SHA256SUMS.txt`.
- **Read-Only MCP Server (`mx-law-verifier`):** Connect any MCP-compatible AI client directly to the local SQLite registry via pure-stdlib [tools/mcp_server.py](tools/mcp_server.py) (`resolve_urn`, `list_subarticles`, `citations_to`, `search_faults`, `verify_text_hash`, `check_reform_impact`). Setup guide: [docs/MCP.md](docs/MCP.md).

---

## Repository Layout

- `MxLaw/`: 23 hand-written Lean 4 modules (`Basic`, `Params`, 20 formal analyses, `Mutation`) + `MxLaw/Gen/` (824 generated per-law modules; `847` total)
- `Iniciativas/`: quarantined pre-vote legislative bill modules (separate `[[lean_lib]]`, never imported by `MxLaw.lean`)
- `Cases/`: quarantined topical and reader-requested cross-instrument case studies (separate `[[lean_lib]]`, never imported by `MxLaw.lean` or counted in `summary.json`)
- `Audit.lean`, `AuditIniciativas.lean`, `AuditCases.lean` & `tools/audit.sh`: automated `#print axioms` verification gates (`130` enacted + `8` quarantined bill + `6` quarantined case theorems)
- `site/site-data.json` & `FINDINGS.md`: theorem-verified JSON contract and plain Markdown findings table
- `data/`: pinned CSV exports (`laws.csv`, `units.csv`, `references.csv`, `definitions.csv`, `provenance.json`)
- `faults/`: kernel-checked defect tables with `legal_status` triage (`confirmed_defects.csv`, `unresolved.csv`, `repealed_targets.csv`, `repealed_fracciones.csv`, `missing_fracciones.csv`, `duplicate_keys.csv`, `relative_range_defects.csv`, `SCHEMA.md`)
- `reviews/`: official-source verifications, duplicate-key audit, UMA scan, abolished-organs & abrogated-laws audits, SCJN invalidations, vacatio legis, relative/range verifications, full-statute JSON audits, 25 legislative patches, 2024-2026 Reform CI scorecard, and quarantined `reviews/iniciativas/` manifests
- `tools/`: `modules.json`, `generate.py`, `lint_bill.py`, `export_site_data.py`, `export_faults.py`, `check_freshness.py`, `mcp_server.py`, `build_pages_redirect.py`, `check_site_agreement.py`, `build_all.sh`, `audit.sh`
- `docs/`: `MCP.md`, plus `index.html` & `404.html` lightweight GitHub Pages redirector (preserves legacy `#hash` deep links to `radar-normativo.com.mx`)
- [CONTRIBUTING.md](CONTRIBUTING.md) · [CORRECTIONS.md](CORRECTIONS.md) · [CITATION.cff](CITATION.cff)

## License

- **Code** (`MxLaw/`, `Iniciativas/`, `Cases/`, `Audit.lean`, `AuditIniciativas.lean`, `AuditCases.lean`, `tools/`): [MIT License](LICENSE)
- **Compiled datasets & audits** (`data/`, `faults/`, `reviews/`, `site/site-data.json`): [CC0 1.0 Universal](DATA-LICENSE.md) (Mexican statutes and judicial texts are also outside copyright under LFDA Art. 14 fr. VIII)
