# Mexican Law in Lean

[![Lean CI](https://github.com/CoyStan/lean-mexican-law/actions/workflows/lean.yml/badge.svg)](https://github.com/CoyStan/lean-mexican-law/actions/workflows/lean.yml)

> **Interactive platform & live law reader (Spanish):** [radar-normativo.com.mx](https://radar-normativo.com.mx/) · **Plain findings table:** [FINDINGS.md](FINDINGS.md) · **Agent skill:** [SKILL.md](SKILL.md)
>
> **Open to corrections:** Issues and PRs are welcome; see [CONTRIBUTING.md](CONTRIBUTING.md) and our public [CORRECTIONS.md](CORRECTIONS.md) log.

Machine-checked compilation of **824 enacted Mexican federal and state statutes** (`261,220` articles, `65,235` kernel-checked citations) paired with **27 formal Lean proof modules** (`201` audited enacted-law theorems in [Audit.lean](Audit.lean)), a **quarantined pre-vote legislative bill track** ([Iniciativas/](Iniciativas/), `15` theorems), a **quarantined topical case-study track** ([Cases/](Cases/), `51` theorems), and a **cross-jurisdiction EU AI Act vs. Mexico AI Bill formal bridge** ([comparative/eu_mx_ai_act/](comparative/eu_mx_ai_act/), `12` theorems importing `eu-law-lean`).

Built on core Lean (`v4.36.0`, no Mathlib): zero `sorry`, zero `admit`, zero `native_decide`, standard Lean axioms only, lexed and verified in CI across all **883 tracked Lean files** by [tools/audit.sh](tools/audit.sh) and evidence-checked by [tools/check_evidence_parity.py](tools/check_evidence_parity.py). The audit covers the axioms of **every** theorem in the hand-written modules, private ones included (`622` in the main package and `12` in the comparative one), and not only of the listed ones.

### Headline Results

1. **Citation graph, SCJN constitutional invalidations & legal-status triage (824 statutes):**
   - `242` confirmed citation defects across `113` families ([faults/confirmed_defects.csv](faults/confirmed_defects.csv)), triaged by `legal_status` (`233` `open_defect`, `8` `resolved_by_transitorio`, `1` `pending_vacatio_legis`) so pending DOF effective dates and SCJN-resolved clashes are never conflated with open defects.
   - **SCJN Constitutional Invalidations ([ScjnInvalidaciones.lean](MxLaw/ScjnInvalidaciones.lean)):** `868` mechanically detected articles carrying candidate SCJN invalidation notes across `143` laws (`28` federal + `115` state; `851` still unrepealed in printed text), with `496` candidate articles audited across `153` distinct SCJN rulings (`121` AI, `27` CC, `5` DGI), yielding `483` confirmed unrepealed invalidations (`158` actively cited + `325` other federal), `12` non-invalidations (`4` cited + `8` other federal), and `1` already-repealed fraction. Embeds all `59` high-severity actively cited records (parity-checked by [tools/check_evidence_parity.py](tools/check_evidence_parity.py)) and directly checks `5` article `repealed = false` flags in compiled `MxLaw.Gen` statutes (`CNPP Art. 167`, `LFGR Arts. 72, 73, 74, 77`).
   - **Historical-mode Reform CI Scorecard ([reviews/reform_ci_scorecard_2024_2026.json](reviews/reform_ci_scorecard_2024_2026.json)):** Deterministic replay of `92` consecutive 2024-2026 DOF instruments (`86` decrees, `4` anexos, `2` acuerdos) across `15` flagship federal codes with article-level historical existence checks, flagging `237` shifted paragraphs and `127` blast-radius findings (`92` high, `12` medium, `23` low) across `17` flagged decrees.
2. **Orphaned & overdue federal *Reglamentos* audit ([ReglamentosBrechas.lean](MxLaw/ReglamentosBrechas.lean)):**
   - Exact partition of all `161` federal *Reglamentos* in the 824-law snapshot (`46852ba`, `2026-12-13`; distinct from the narrower citation-based `3`-reglamento/`21`-article metric in `site/site-data.json`), identifying **`15` orphaned *Reglamentos* (`1,304` articles)** still published after their parent statute was abrogated (`10` corpus-self-certified pairs totaling `957` articles where both the orphaned *Reglamento* and the successor statute coexist in the 824-law corpus: `8` with express compatibility-conditioned continuation clauses and `2` without; `1` conditional Pleno abrogation trigger, `1` provably inside its active 180-business-day 2026 transition window at `145` weekdays elapsed, and `8` past deterministic abrogation/mandate dates).
   - Proves the **chained transitory clock theorem** across `4` federal statutes with overdue secondary-norm mandates and no matching *Reglamento* in the 824-law snapshot (`3` express standalone *Reglamento* mandates + `1` broader regulatory-and-administrative-provisions mandate in *Humanidades*, exact leap-year anniversary `948` days overdue), distinguishing entry-into-force (`+90d` in *Alimentación Adecuada*) vs. publication (`+180d` in *Economía Circular*) triggers.
3. **Closed-form payroll cliff & optimal reform synthesis (encoded 2026 formulas):**
   - Proves a `$0.01` raise above the 2026 minimum wage cuts monthly take-home pay (`-$369.17` Zona General; `-$1,455.04` ZLFN; `-$535.64` at the Subsidio threshold), proves the **Payroll Reform Trilemma**, and proves pointwise fiscal optimality of a 2-instrument self-indexing fix for any wage distribution ([ImssNomina2026.lean](MxLaw/ImssNomina2026.lean), [OptimoSalarial.lean](MxLaw/OptimoSalarial.lean)).
4. **Pre-vote Senate AI bill audit & EU AI Act formal comparison ([Iniciativas/](Iniciativas/), [comparative/eu_mx_ai_act/](comparative/eu_mx_ai_act/)):**
   - Quarantined formal audit of freshly filed Senate AI Bill `LXVI/3PPO-383/165643` (`240` articles, Dec 10, 2026): checks `144/144` internal refs, catches `1` abrogated federal law cited (`Art. 9 #18`, LGMR abrogated July 16, 2025), `8` restarted fraction lists, and the Exposición de Motivos p. 15 (`CPEUM Art. 73`) vs. `Transitorio Primero` enablement gap.
   - Cross-jurisdiction Lean bridge importing `ValentinStrach/eu-law-lean` directly (`12` theorems, `34` `#guard` startup scenarios) comparing the EU AI Act (plus Digital Omnibus) against Mexico's bill on seed-startup fine caps, ex-ante conformity pathways, emotion/deepfake prohibitions, and horizontal duties.
5. **Agent-ready verification ([SKILL.md](SKILL.md), [tools/mcp_server.py](tools/mcp_server.py)):**
   - Ships a drop-in public agent skill ([SKILL.md](SKILL.md)) and zero-dependency read-only MCP server (`resolve_urn`, `list_subarticles`, `citations_to`, `search_faults` with `legal_status` filtering, `verify_text_hash`, `check_reform_impact`, `find_relocated_nodes`) backed by the downloadable SQLite canonical registry (`835,714` sub-article URNs + SHA-256 hashes).

6. **Compiled calculator and evaluation tools for agents ([docs/CALCULATOR_MCP.md](docs/CALCULATOR_MCP.md)):**
   - `mxlaw-calc` runs the proved Lean functions for payroll tax in 2026, the workweek from 2026 to 2030, severance and *apología del delito* in the 33 penal codes. It returns the facts used, the edition, the contested readings, the inputs it does not cover and the theorem names. Four MCP tools give the same report.
   - Two reusable kernels: [Bitemporal.lean](MxLaw/Kernel/Bitemporal.lean) separates the date whose law is asked for from the date up to which rulings are known, and [Defeasible.lean](MxLaw/Kernel/Defeasible.lean) resolves conflicts by rank, speciality and date, or says that they are not resolved.
   - `111` worked and boundary cases, a second calculation written from the statutes, and `36` semantic mutations (`24` noticed by a proof, `12` by a case, `0` unnoticed). All were written for this repository and no second person has reviewed them.

> **Epistemic boundary:** Structural checks certify properties of the pinned statutory texts; formal modules certify exact mathematical consequences **of the encoded statutory models** (not legal advice, not official *vigencia*, and not a prediction of how a court will rule). The editorial labels for jurisprudence, interpretation, transitional rules, pending reforms and orphan sanctions are documented in [faults/SCHEMA.md](faults/SCHEMA.md).

---

## At a Glance

| Metric | Value | Source |
| --- | --- | --- |
| **Enacted statutes compiled in Lean** | **824** (`475` federal + `349` state across all 32 states, including all 32 state constitutions and 27 state condominium laws) | [data/laws.csv](data/laws.csv) |
| **Structural units & AST** | **261,220** articles (`259,819` with `Libro/Título/Capítulo/Sección` AST paths), **42,912** transitorios, **280,022** fracciones, **48,777** incisos | [data/units.csv](data/units.csv) |
| **Kernel-verified citations** | **65,235** (`52,017` intra-law + `13,218` cross-law) + **12,725** fracción checks (`45` Apartado-qualified units) | [data/references.csv](data/references.csv) |
| **Confirmed citation defects (triaged)** | **242** across **113** families (`233` `open_defect` + `8` `resolved_by_transitorio` + `1` `pending_vacatio_legis`); plus `2` CFF Art. 82 orphan sanctions (`orphan_sanction_inapplicable`) with missing counterparts proved in `CffArt81_82.lean` | [faults/confirmed_defects.csv](faults/confirmed_defects.csv) |
| **SCJN invalidations & regulatory gaps** | **868** candidate SCJN-note articles (`143` laws; `483` confirmed unrepealed in `496` audited, `59` high-severity cited) · **15** orphaned *Reglamentos* (`1,304` arts.) · **4** overdue secondary-norm mandates (`3` express *Reglamento* + `1` regulatory provisions; `2` chained clocks) · **39** gazette duplicate keys · **520** live citations to `16` abrogated federal laws | [reviews/](reviews/) |
| **Enacted Lean modules** | **30** hand-written modules (`Basic`, `Params`, `27` formal analyses, `Mutation`) + **824** per-law modules (**854 total**, **201** audited theorems) | [MxLaw/](MxLaw/) |
| **Quarantined pre-vote bills** | **3** modules (`LeyGeneralIA_2026_12_10`, `LeyGeneralIA_2026_12_10_StressTest`, `ReformaSGMM_2026_12_10`, **15** audited theorems; isolated from `MxLaw/` and `summary.json`) | [Iniciativas/](Iniciativas/) |
| **Quarantined topical case studies** | **4** modules (`LeyAgraria_PueblosAfromexicanos`, `LiquidacionLaboral`, `JornadaLaboral2027`, `NavidadMexicana`, **51** audited theorems; isolated from `MxLaw/` and `summary.json`) | [Cases/](Cases/) |
| **Cross-jurisdiction comparative package** | **1** standalone package (`comparative/eu_mx_ai_act/`, **12** audited theorems + **34** `#guard` startup checks bridging EU AI Act & MX AI Bill) | [comparative/eu_mx_ai_act/](comparative/eu_mx_ai_act/) |
| **Kernels and calculator** | **10** modules (`MxLaw/Kernel/`, `MxLaw/Calc/`, **57** audited theorems; not imported by `MxLaw.lean` and not counted as enacted law) | [AuditKernel.lean](AuditKernel.lean) |
| **Evidence behind each module** | Of `46` hand-written modules, `9` have quotations checked by hash, `9` have values read by code from a pinned text or record, `22` rest on manual transcription alone, and `6` state no rule | [reviews/evidence_coverage.json](reviews/evidence_coverage.json) |

---

## Formal Lean Modules

### Enacted Law (`MxLaw/`: 23 Formal + Core / Params / Mutation)

| Module | Topic | Key Machine-Checked Result |
| --- | --- | --- |
| [Basic.lean](MxLaw/Basic.lean) | Core Level-1 AST & verifier | Single-pass `O(N+M)` `scanRefs`, `ByteTrie` `scanDups`, 6 soundness/completeness meta-theorems. |
| [Params.lean](MxLaw/Params.lean) | Typed 2026 statutory constants | Exact centavo `SMG`, `UMA`, RMF 2026 brackets, integration factors, and ordering proofs. |
| [Mutation.lean](MxLaw/Mutation.lean) | Negative / mutation tests | Proves `scanRefs`, `scanDups`, Apartado checks, and `BillLinter` catch 8 injected failure modes. |
| [ImpuestosCarbono.lean](MxLaw/ImpuestosCarbono.lean) | Subnational & federal carbon taxes | 6 theorems across all 32 states / 79 state fiscal laws (`11` uninvalidated GHG-tax states + `1` SCJN-invalidated regime in Baja California `CC 119/2020` + `9` other environmental/extraction states + `11` none; `11.9x` 2026 spread `$58`–`$692.13/t`): Tamaulipas `$8.80M` single-ton whole-base jump, Morelos dual-branch SCE operational-phase model & `$500k` step jumps, CDMX/Edomex vs. Guanajuato marginal rule, cross-state IPCC GWP inversion (`CH4` vs. `N2O`), and compiled corpus anchoring. |
| [OptimizacionCarbono.lean](MxLaw/OptimizacionCarbono.lean) | Multi-law carbon mechanism design | 6 theorems stacking 10 federal + state statutes (`LISR`, `CFF`, `LIEPS`, `LGCC`, Querétaro, Yucatán, Tamaulipas, Guanajuato, Colima, Zacatecas; 29 anchored articles): Yucatán `Art. 47-AQ-Ter` zero marginal relief on additional admissible `47-AQ-Bis` deductions, 4-state dynamic non-monotonicity (verified above Tamaulipas's `25,000 t` threshold) + monotone cumulative-cap reform, conditional first-order `LISR` `30%` ISR liability model + `46.1x` stacked spread (`$10.50` vs. `$484.49/t`), Tamaulipas `2040 -> 2041` `2x` payment-factor jump + behavioral subadditivity equivalence (`T = 0`), and a formal two-point Pareto frontier. |
| [Sgmm2026.lean](MxLaw/Sgmm2026.lean) | Medical-expense insurance decree (DOF `2026-12-23`, nota `5808800`) | 11 theorems: the fine of `LPDUSF Art. 94 fr. XV Bis` cites `LISF Art. 200 fr. VI inciso c)`, which exists but is a duty to inform about care in and out of network, and the two readings diverge exactly when that duty was met; `LISF Art. 201 fr. III` still cites the *dictamen jurídico* missing from the printed `fr. II`; phase of 13 provisions on every date (`2026-12-24`, `2027-06-21`, and CNSF rules with no automatic start) under each reading of `Transitorio Cuarto` and `LSCS Art. 203 Quater`. |
| [ImssBienestar2026.lean](MxLaw/ImssBienestar2026.lean) | IMSS-Bienestar law (DOF `2026-12-22`, nota `5808618`) | 16 theorems: no sequence of acts completes an exit under `Art. 57` without the Junta de Gobierno and ten calendar years of transition (never before `2036-12-23`); the same-proportion and no-decrease rules for the state contribution exclude each other if federal resources fall; offset bounds against *participaciones* and two readings of the reference to `LCF Art. 9`. |
| [ApologiaDelito33.lean](MxLaw/ApologiaDelito33.lean) | *Apología del delito* in the Código Penal Federal and the 32 state penal codes | 20 theorems: 23 codes punish *apología* by itself, 3 only incitement and 7 neither; a literary work that incites nobody is reached by the printed text exactly in the 21 codes with no definition, no direct-incitement requirement and no cultural exemption (Jalisco `Art. 142` among them), and in none under the incitement standard of `CPEUM Arts. 6, 14` and `CADH Art. 13.5`; the same novel goes from no crime to 160 months of prison (Morelos `Art. 246`); drafting defects in Morelos, Chiapas, Nayarit and Michoacán; *vicio* undefined in 18 codes, struck from Jalisco by `AI 48/2026`. |
| [ScjnInvalidaciones.lean](MxLaw/ScjnInvalidaciones.lean) | SCJN constitutional invalidations | 6 theorems: model classification implications, partial-invalidation witness pair, 868-candidate/496-audited/153-ruling partitions, 59 embedded high-severity records, and 5 directly checked `MxLaw.Gen` article flags (`CNPP Art. 167`, `LFGR Arts. 72-77`). |
| [ReglamentosBrechas.lean](MxLaw/ReglamentosBrechas.lean) | Orphaned & overdue *Reglamentos* | 6 theorems: chained-clock delay arithmetic, expired deterministic-mandate transition rule, exact 161-reglamento partition (`15` orphaned / `1,304` arts.), 145-weekday transition bound for 2026 *Cine*, `4` overdue secondary-norm mandates (`3` express + `1` broader; `2` chained clocks), and structural `id`/`articles.length` anchoring to 10 `MxLaw.Gen` modules. |
| [OptimoSalarial.lean](MxLaw/OptimoSalarial.lean) | Closed-form payroll optimality | 10 theorems proving pointwise optimality of `N*_τ(g)` for any wage distribution, the Payroll Reform Trilemma, 2-instrument zero-gap realizability, and exact bounds for the Eternal 2-Slope reform. |
| [ImssNomina2026.lean](MxLaw/ImssNomina2026.lean) | Real net pay (ISR + IMSS) | Combined cliffs (`-$369.17` General / `-$1,455.04` ZLFN at SMG + `-$535.64` at Subsidio), `$426.16`/`$1,803.51`/`$621.34` dead zones, 25-UMA cap. |
| [IsrTarifas.lean](MxLaw/IsrTarifas.lean) | RMF 2026 ISR + Subsidio | Bracket partition, `-$535.64` cliff, `$601.03` dead zone, unique `-$0.01` rounding cliff at `$141,880.67`. |
| [SalarioMinimoCascada.lean](MxLaw/SalarioMinimoCascada.lean) | Minimum-wage quadruple shock | Proves `SMG + $0.01` triggers 4 simultaneous shocks (LSS 36, LSS 168, LISR 93-I overtime, LFT 97/110) + LISR 93 anti-cliff guard & LFT 486/502 death indemnity gap (`$1.26M`). |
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
| [AmparoAuditoria.lean](MxLaw/AmparoAuditoria.lean) | 272-article Amparo audit | 5 zero-axiom theorems: Art. 126/127 extradition, Art. 158 Title reference (`contested_interpretation`), Art. 88/129 shifts, Art. 254 (with SCJN `legal_status` tags). |
| [CnppAuditoria.lean](MxLaw/CnppAuditoria.lean) | 490-article CNPP audit | 7 theorems: Art. 476 disjoint windows, Art. 82/87 clash, Art. 417 & Art. 240 polarity flips (with SCJN `legal_status` tags). |
| [ParchesVerificados.lean](MxLaw/ParchesVerificados.lean) | Verified Before/After patches | 15 theorems proving proposed phase-outs, marginal tables, and universal self-indexing (`∀ S`) eliminate each cliff. |

### Kernels and Calculator (`MxLaw/Kernel/`, `MxLaw/Calc/`)

| Module | Topic | Key Machine-Checked Result |
| --- | --- | --- |
| [Bitemporal.lean](MxLaw/Kernel/Bitemporal.lean) | Two dates: effect and knowledge | An act not yet known changes no earlier answer; a prospective annulment leaves the past alone and a retrospective one gives a past date two texts; the replay does not depend on the order in which acts were filed; a provision that waits for rules is never operative without evidence. |
| [BitemporalMx.lean](MxLaw/Kernel/BitemporalMx.lean) | Jalisco `Art. 142`, two December 2026 decrees, time record | After `SCJN AI 48/2026` only the clause on *vicio* is void, with effects from `2026-03-08`, and the printed text still has it; the kernel agrees with `ApologiaDelito33`, `Sgmm2026.phase` and `ImssBienestar2026.inForce`. |
| [Defeasible.lean](MxLaw/Kernel/Defeasible.lean) | Rank, speciality, date and exceptions | One answer whatever the order of the rules; a superior rule in conflict always prevails; two rules from incomparable sources in conflict always give `escalationNeeded`. |
| [DefeasibleMx.lean](MxLaw/Kernel/DefeasibleMx.lean) | Morelos `Arts. 246` and `246 BIS`, workweek | Agreement with the hand-written modules for every act; the result for a critical song depends on reading `Art. 246 BIS` as the special or the later rule; overtime pay is decided exactly when the readings of `LFT Art. 68` agree. |
| [Calc/](MxLaw/Calc/) | `mxlaw-calc` | The subsidy warning is raised exactly for the amounts that lose net pay; hours and amounts of the output add up; the calculator of 2026 severance is the audited engine. |

### Quarantined Pre-Vote Bills, Case Studies & Comparative Bridge

| Track | Module / Package | Key Machine-Checked Result |
| --- | --- | --- |
| **Pre-vote bills** (`Iniciativas/`) | [LeyGeneralIA_2026_12_10.lean](Iniciativas/LeyGeneralIA_2026_12_10.lean), [StressTest](Iniciativas/LeyGeneralIA_2026_12_10_StressTest.lean) | 8 theorems on Senate AI Bill `LXVI/3PPO-383/165643` (`240` arts.): `144/144` internal refs valid, `48/49` named federal laws live + `1` abrogated (`Art. 9 #18`, LGMR), `8` restarted fraction lists, Art. 235 overlap, Exposición de Motivos p. 15 vs. `Transitorio Primero` gap, and Art. 161 non-contradiction. |
| **Case studies** (`Cases/`) | [LeyAgraria_PueblosAfromexicanos.lean](Cases/LeyAgraria_PueblosAfromexicanos.lean) | 6 theorems anchored to 7 `MxLaw.Gen` modules: Ley Agraria `Art. 164` vs. `Art. 106` & `RITA` explicit-naming asymmetries for Afro-Mexican communities, stale 1992 `Art. 4o` pointer, `Transitorio Tercero` day offsets, and 12 active legacy SRA articles across statutes and reglamentos. |
| **Case studies** (`Cases/`) | [NavidadMexicana.lean](Cases/NavidadMexicana.lean) | 18 theorems on December 24 and 25 in 16 federal instruments: Christmas pays `3x` (`3.25x` on a Sunday) and Christmas Eve `1x`; no federal list of non-working days prints December 24 and `LOPJF Art. 229` omits December 25; three deadlines for the aguinaldo; thirty UMA cover the minimum aguinaldo of no legal wage, and one peso over the minimum wage lowers the net aguinaldo by an estimated `$117.88` (`LISR Art. 93` frs. I and XIV); fireworks up to 10 kg and `CPF Art. 418`. |
| **Comparative bridge** (`comparative/`) | [comparative/eu_mx_ai_act/](comparative/eu_mx_ai_act/) | 12 theorems + 34 `#guard` checks importing `ValentinStrach/eu-law-lean`: EU AI Act (plus Digital Omnibus) vs. Mexico Senate AI Bill across 11 worked startup archetypes (fine caps, conformity pathways, prohibitions, GPAI copyright, horizontal duties). |

---

## Five Levels of Formalizing Law: What Lean Proves and What It Does Not

To stay strictly honest about what a proof assistant certifies versus what belongs to courts and legislatures, this repository follows the **five-level ladder (Levels 0-4)** articulated by **Michael Bommarito** in [*What It Would Mean to Compile the Law*](https://michaelbommarito.com/blog/what-it-would-mean-to-compile-the-law/) and [*What Compiling the Law Actually Looks Like*](https://michaelbommarito.com/blog/what-compiling-the-law-actually-looks-like/):

| Level (Bommarito, 2026) | What this layer covers in `lean-mexican-law` | What the machine certifies vs. what stays outside |
| --- | --- | --- |
| **Level 0 · Official source text** | Pinned corpus of 824 federal and state statutes (`data/provenance.json`) plus official DOF / SCJN captures verified by SHA-256. | Establishes exact text provenance; cannot detect gazette print errors until checked against official PDFs ([reviews/official_verifications.json](reviews/official_verifications.json)). |
| **Level 1 · Outline & cross-reference graph** | **824 generated modules** (`MxLaw/Gen/*.lean`) + [Basic.lean](MxLaw/Basic.lean) checking `261,220` articles and `65,235` citations. | Certifies structural keys, `scanRefs`, and `scanDups` with zero missed duplicates. Does **not** execute statutory prose or validate legal effect. |
| **Level 2 · Typed quantities, dates & definitions** | [Params.lean](MxLaw/Params.lean) (exact centavo `SMG`, `UMA`, RMF 2026 brackets, integration factors) and typed definitions across all formal modules. | Enforces exact integer sorts and explicit statutory parameters; cannot determine whether a future RMF or decree supersedes a parameter without updating the capture. |
| **Level 3 · Executable rules, proofs & mechanism design** | **27 hand-written enacted modules** (`201` audited theorems) + quarantined `Iniciativas/` (`15`), `Cases/` (`51`), and `comparative/eu_mx_ai_act/` (`12`). | Certifies exact universal properties (`∀`), counterexamples, contradictions, constitutional-review overlays, regulatory-gap cascades, multi-law carbon-tax mechanism design / Pareto frontiers, and before/after patch behavior of the encoded models. |
| **Level 4 · Disputed facts, judgment & legal authority** | Explicitly **outside** the Lean kernel. Where literal text clashes with binding SCJN *jurisprudencia* or two statutory readings diverge, both readings are modeled side by side and tagged via `legal_status`. | Constitutionality, *vigencia*, open-textured standards, fact-finding, and policy choices belong strictly to courts, agencies, legislatures, and affected citizens. |

> **Not legal advice:** Nothing in this repository or its web showcase constitutes legal, tax, labor, or compliance advice, nor an official determination of *vigencia*. Always consult the *Diario Oficial de la Federación*, state official gazettes, and qualified Mexican legal counsel.

---

## Quickstart & Reproducibility

Requires [elan](https://github.com/leanprover/elan) (pins `leanprover/lean4:v4.36.0`) and Python 3.11+ (stdlib only, no pip installs, no Mathlib). For AI coding agents, see [SKILL.md](SKILL.md) and [AGENTS.md](AGENTS.md).

```bash
# 1. Build core + all 23 formal enacted modules + quarantined Iniciativas & Cases (~20 s)
mapfile -t MODS < <(python3 -c 'import json; print("\n".join(m["lean_module"] for m in json.load(open("tools/modules.json"))["modules"]))')
lake build "${MODS[@]}" Iniciativas Cases

# 2. Run the automated lexer, 824-law parity, #print axioms and environment-wide axiom audit
bash tools/audit.sh

# 2b. Build the calculator, run the worked cases, the unit tests and the mutations
lake build mxlaw-calc
python3 tools/run_case_benchmark.py
python3 -m unittest discover -s tests
python3 tools/semantic_mutation_check.py --smoke   # without --smoke: all mutations, about 10 minutes

# 3. Pre-publication legislative bill linter across all 824 laws (< 3 s)
python3 tools/lint_bill.py --self-test
python3 tools/lint_bill.py examples/bills/iniciativa_aguinaldo_30_dias.json

# 4. Regenerate Lean modules / faults, site-data.json contract, Pages redirector, and parity gates
python3 tools/generate.py
python3 tools/export_site_data.py
python3 tools/build_pages_redirect.py
python3 tools/check_site_agreement.py
python3 tools/check_evidence_parity.py

# 5. Build and audit the standalone EU AI Act vs. Mexico AI Bill comparative package
(cd comparative/eu_mx_ai_act && lake build EuMxAiCompare && lake env lean AuditCompare.lean)
python3 tools/check_env_axioms.py --comparative

# 6. Optional: RAM-safe tiered kernel rebuild of all 850 enacted modules (16 GB RAM laptop)
./tools/build_all.sh 1 2 3
```

---

## Open Canonical Registry, Reform CI Scorecard & MCP Server

- **2024-2026 Federal Reform CI Scorecard (`historical` mode):** [reviews/reform_ci_scorecard_2024_2026.json](reviews/reform_ci_scorecard_2024_2026.json) replays **92** consecutive DOF instruments (`86` decrees, `4` anexos, `2` acuerdos) across **15** flagship federal laws/codes with article-level historical existence checks, detecting **237** shifted paragraphs and **127** blast-radius findings (`92` high, `12` medium, `23` low) across **17** flagged decrees, each with content-addressed `receipt_id`, `impact_summary_id`, and `input_digest`.
- **Downloadable Open Registry & Fault Bundle:** [GitHub Releases](https://github.com/CoyStan/lean-mexican-law/releases) distributes the deterministic, indexed SQLite registry (`mx_law_registry.sqlite.zst`: `824` laws, `304,132` units, `835,714` sub-article canonical `node_urn`s with `raw_sha256` / `norm_sha256`, resolved citation edges, and `1,085` verified Nivel 0-3 faults) plus standalone `all_faults.{sqlite,csv,jsonl}` and `SHA256SUMS.txt`.
- **Read-Only MCP Server (`mx-law-verifier`):** Connect any MCP-compatible AI client directly to the local SQLite registry via pure-stdlib [tools/mcp_server.py](tools/mcp_server.py) (`resolve_urn`, `list_subarticles`, `citations_to`, `search_faults`, `verify_text_hash`, `check_reform_impact`, `find_relocated_nodes`). It also runs the compiled calculator with four `eval_*` tools ([docs/CALCULATOR_MCP.md](docs/CALCULATOR_MCP.md)). Setup guide: [docs/MCP.md](docs/MCP.md).

---

## Repository Layout

- `MxLaw/`: 26 hand-written Lean modules (`Basic`, `Params`, 23 formal analyses, `Mutation`) + `MxLaw/Gen/` (824 generated per-law modules; `850` total)
- `MxLaw/Kernel/` and `MxLaw/Calc/`: reusable kernels with their Mexican instances, and the calculator `mxlaw-calc`
- `benchmarks/` and `tests/`: worked cases, second calculation, mutation report and unit tests
- `Iniciativas/`: quarantined pre-vote legislative bill modules (separate `[[lean_lib]]`, never imported by `MxLaw.lean`)
- `Cases/`: quarantined topical and reader-requested cross-instrument case studies (separate `[[lean_lib]]`, never imported by `MxLaw.lean` or counted in `summary.json`)
- `comparative/eu_mx_ai_act/`: standalone comparative Lean package importing `ValentinStrach/eu-law-lean`
- `Audit.lean`, `AuditIniciativas.lean`, `AuditCases.lean`, `AuditKernel.lean` & `tools/audit.sh`: automated single-pass lexer + 824-law parity + `#print axioms` verification gates (`201` enacted + `15` bill + `51` case + `57` kernel and calculator + `12` comparative = `318` listed theorems), and `lake exe audit-env` over every declaration
- `SKILL.md` & `AGENTS.md`: public agent skill and operating rules for AI coding and legal-analysis agents
- `site/site-data.json` & `FINDINGS.md`: theorem-verified JSON contract and plain Markdown findings table
- `data/`: pinned CSV exports (`laws.csv`, `units.csv`, `references.csv`, `definitions.csv`, `provenance.json`)
- `faults/`: kernel-checked defect tables with `legal_status` triage (`confirmed_defects.csv`, `unresolved.csv`, `repealed_targets.csv`, `repealed_fracciones.csv`, `missing_fracciones.csv`, `duplicate_keys.csv`, `relative_range_defects.csv`, `SCHEMA.md`)
- `reviews/`: official-source verifications, duplicate-key audit, UMA scan, abolished-organs & abrogated-laws audits, SCJN invalidations, orphaned & mandated reglamentos (`reglamentos_brechas_audit.json`), 79-law subnational carbon-tax audit (`impuestos_carbono_mexico_audit.json`), vacatio legis, relative/range verifications, full-statute JSON audits, 25 legislative patches, 2024-2026 Reform CI scorecard, and quarantined `reviews/iniciativas/` and `reviews/cases/` manifests
- `tools/`: `modules.json`, `generate.py`, `lint_bill.py`, `export_site_data.py`, `export_faults.py`, `check_freshness.py`, `mcp_server.py`, `build_pages_redirect.py`, `check_site_agreement.py`, `check_evidence_parity.py`, `check_env_axioms.py`, `run_case_benchmark.py`, `semantic_mutation_check.py`, `build_all.sh`, `audit.sh`
- `docs/`: `MCP.md`, `CALCULATOR_MCP.md`, plus `index.html` & `404.html` lightweight GitHub Pages redirector (preserves legacy `#hash` deep links to `radar-normativo.com.mx`)
- [CONTRIBUTING.md](CONTRIBUTING.md) · [CORRECTIONS.md](CORRECTIONS.md) · [CITATION.cff](CITATION.cff)

## License

- **Code** (`MxLaw/`, `Iniciativas/`, `Cases/`, `comparative/`, `Audit.lean`, `AuditIniciativas.lean`, `AuditCases.lean`, `tools/`): [MIT License](LICENSE)
- **Compiled datasets & audits** (`data/`, `faults/`, `reviews/`, `site/site-data.json`): [CC0 1.0 Universal](DATA-LICENSE.md) (Mexican statutes and judicial texts are also outside copyright under LFDA Art. 14 fr. VIII)
