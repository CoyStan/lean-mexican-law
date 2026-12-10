# Mexican Law in Lean 4

[![Lean 4 CI](https://github.com/CoyStan/lean-mexican-law/actions/workflows/lean.yml/badge.svg)](https://github.com/CoyStan/lean-mexican-law/actions/workflows/lean.yml)

> **Work in progress:** This repository is an active, evolving research project. Comments, corrections, issues, and PRs are very welcome — see [CONTRIBUTING.md](CONTRIBUTING.md) and our public [CORRECTIONS.md](CORRECTIONS.md) log.
>
> **Visual showcase (Spanish):** [https://coystan.github.io/lean-mexican-law/](https://coystan.github.io/lean-mexican-law/) (built from [docs/index.html](docs/index.html))

A machine-checked **Level-1 structural index of 758 Mexican laws, state constitutions and state codes** (including both intra-law and cross-law reference verification, per-fracción repeal checking across 10,805 fraction citations, a Level-0 official DOF vs. SCJN compilation audit, a Level-1.5 abolished-organs audit, a **pre-publication legislative bill linter** over all 758 laws, complete end-to-end audits of the **Mexican Constitution**, ***Ley de Amparo***, and **CNPP**, and **25 verified legislative hygiene & design patches**) paired with **sixteen formal Lean 4 proof modules** — **nine Level-2/3 statutory modules**, **two Level-3.5 SCJN jurisprudence modules**, a **Lean 4 Bill Linter (`MxLaw.BillLinter`)**, **three full-statute audits (`MxLaw.CpeumAuditoria`, `MxLaw.AmparoAuditoria`, `MxLaw.CnppAuditoria`)**, and **Before/After Verified Patches (`MxLaw.ParchesVerificados`)** — plus **139 official-source-verified live statutory defects** and a zero-dependency interactive editorial page ([docs/index.html](docs/index.html)).

- **758 texts**: 462 federal laws, codes and regulations + **296 state constitutions, codes and everyday state laws** (all 32 states)
- **247,266 articles**, **37,389 transitorios**, **259,348 fracciones** (with **2,628 individually repealed fracciones** tracked), **44,972 incisos**
- **57,936 article citations** (**49,545 intra-law** + **8,391 cross-law**) + **10,805 fracción-level checks** verified by the **Lean 4.36.0 kernel** (core Lean only, no Mathlib, zero `sorry`, zero `native_decide`)
- **775 Lean modules** (`MxLaw.Basic`, 9 Level-2/3 statutory modules, 2 Level-3.5 SCJN jurisprudence modules, `MxLaw.BillLinter`, `MxLaw.CpeumAuditoria`, `MxLaw.AmparoAuditoria`, `MxLaw.CnppAuditoria`, `MxLaw.ParchesVerificados`, and **758 per-law modules**)

---

## 1. Confirmed Live Statutory Defects (139 across 45 families)

Every row below was flagged by the structural/Lean pipeline, triaged, and checked against official gazette dates and current texts ([faults/confirmed_defects.csv](faults/confirmed_defects.csv), [reviews/official_verifications.json](reviews/official_verifications.json)).

### Highlights — Constitution & Major Federal Laws / Regulations

| Jurisdiction | Instrument & Citing Provision | Defect Class | What Is Broken |
| --- | --- | --- | --- |
| **Federal (Constitution)** | **CPEUM** Art. 79 | Repealed fracción *(caught by v2 per-fracción check)* | Still requires the head of the Auditoría Superior de la Federación (ASF) to meet *"las fracciones I, II, IV, V y VI del artículo 95 de esta Constitución"* — **Art. 95 fr. II was repealed by the Judicial Reform (DOF 2024-09-15)**. |
| **Federal (Law)** | **LFCE** Art. 138 (2 refs) | Repealed fracción *(v2)* | Prescribes public consultation and 5-year review for technical guidelines under *"artículo 12, fracción XXII"* — **repealed by the antitrust reform (DOF 2025-07-16)** in the SCJN consolidated edition. |
| **Federal (Law)** | **LGDNNA** Art. 135 Ter | Nonexistent article | Sanctions false or omitted child-support debtor income reports *"en términos del artículo 157 de esta Ley"* — **LGDNNA ends at Art. 154**. |
| **Federal (Code)** | **CFF** Art. 82 frs. XIII & XV | Orphan sanction *(proven in `MxLaw.CffArt81_82`)* | Sets live, RMF 2026 inflation-adjusted fines (**$15,200–$50,710** and **$126,820–$253,640 MXN**) for Art. 81 fractions **repealed in DOF 2013-12-09**. |
| **Federal (Reglamento)** | **Reglamento LOPSRM** Art. 61 | Missing fracción *(v2)* | Still cites *"la fracción III del artículo 37 de la Ley"*; the **DOF 2025-04-16** public-works reform digitized bid openings and reduced LOPSRM Art. 37 to **fracciones I and II** only. |
| **Federal (Reglamento)** | **Reglamento Interior del SAT (RISAT)** Art. 31 | Missing fracción *(v2)* | Delegates *"fracciones VI, XLIII y XLV del artículo 12 de este Reglamento"* — **RISAT Art. 12 ends at catch-all fracción XLIV** (DOF 2015-08-24). |
| **Federal (Law)** | **LISSFAM** Art. 94 | Missing fracción | Military retirement-insurance tax exemption cites *"artículo 77 fracción V de la Ley del Impuesto Sobre la Renta"* (1980 numbering). Current LISR Art. 77 governs corporate CUFIN and has only **fracciones I–III**. |
| **Federal (Reglamento)** | **Reglamento de la Ley de la Guardia Nacional** Arts. 19, 23, 33, 259 (5 refs) | Nonexistent articles | Still cites Arts. 100, 103, 104 and 105 of *"la Ley"*; the new *Ley de la Guardia Nacional* (DOF 2025-07-16) has **96 articles total**. |
| **Federal (Reglamento)** | **RLGS en Materia de Publicidad** Art. 100 (3 refs) | Repealed fracciones *(v2)* | Grants notice exemptions for *"artículo 86 fracciones II, III y V"* — **all three fracciones were repealed** (II & V in DOF 2006-04-06; III in DOF 2014-02-14). |
| **Federal (Reglamento)** | **RLFPRH** Art. 120-A | Repealed fracción *(v2)* | Directs federal ADEFAS registration under *"artículo 107, fracción VIII"*, repealed **DOF 2009-09-04**. |
| **Federal (Reglamento)** | **RLISR** Arts. 133, 141, 186 (6 refs) | Repealed targets | Still cites LISR Art. 84 (repealed DOF 2020-12-08) and Art. 111 (RIF, repealed DOF 2021-11-12; grandfathered RIF caveat applies). |
| **Federal (Reglamento)** | **RLIVA** Arts. 1 fr. IV, 22-B (4 refs) | Repealed target | Last reformed 2014-09-25; still cites LIVA Art. 5o.-E (repealed DOF 2021-11-12, eff. 2022-01-01). |
| **Federal (Reglamento)** | **Reglamento de la Ley de Aguas Nacionales** Arts. 46–49, 66 & 72 (6 refs) | Cross-law repealed targets | Arts. 46–49 invoke LAN Art. 27 frs. II, III, V (repealed DOF 2004-04-29); Arts. 66 & 72 still cite **LAN Arts. 34 & 35, repealed DOF 2025-12-11**. |
| **Federal (Reglamento)** | **Reglamento LFPPI** Arts. 182 & 183 (2 refs) | Cross-law repealed target | Regulate IMPI technical opinions under **LFPPI Art. 405 — repealed DOF 2026-11-13**. |
| **Federal (Reglamento)** | **Reglamento de la Ley General de Víctimas** Arts. 29, 32, 72, 74 & 75 (7 refs) | Cross-law repealed targets | Arts. 29 & 32 cite Junta Directiva Arts. 175–177 (repealed DOF 2017-01-03); Arts. 72, 74 & 75 still mandate operating the **Fondo de Ayuda fideicomiso under LGV Arts. 135, 137 & 138 (repealed DOF 2020-11-06)**. |
| **Federal (Law)** | **LVGC** Art. 29 fr. X (2 refs) | Repealed targets | Reformed DOF 2025-07-16, yet still cites Arts. 102–103 repealed by LCPAF transitorio (DOF 1993-12-22). |

### State Constitutions, Codes & Everyday State Laws

| Jurisdiction | Instrument & Citing Provision | Defect Class | What Is Broken |
| --- | --- | --- | --- |
| **State (Constitution)** | **Constitución de Guanajuato** Art. 66 *(ed. 2026-11-06)* | Repealed fracción *(exact mirror of federal CPEUM Art. 79)* | Requires the head of Guanajuato's *Auditoría Superior* to meet *"las fracciones I, II, V y VI del artículo 85"* — **Art. 85 fr. II was repealed by Guanajuato's local judicial reform (P.O. 2025-08-15)**. |
| **State (Constitution)** | **Constitución de Campeche** Art. 71 fr. XXXV *(ed. 2026-10-12)* | Nonexistent article | Directs the Governor to submit annual budget bills *"dentro del plazo previsto en el primer párrafo del Artículo 57 bis"* — **Art. 57 bis does not exist** (the Nov 19 deadline is in **Art. 54 Bis**). |
| **State (Mobility / Hacienda)** | **Colima Movilidad** Art. 305, **Sinaloa Hacienda Municipal** Art. 19, **Sonora Hacienda** Art. 83 | Missing / repealed fracciones | Colima Mobility Art. 305 cites nonexistent Art. 279 fr. VII (ends at V); Sinaloa Hacienda Art. 19 cites Art. 15 fr. II (repealed P.O. 2016-12-13); Sonora Hacienda Art. 83 cites Art. 69 fr. IV (repealed B.O. 1979-12-31). |
| **State (Penal)** | **Aguascalientes Código Penal** Art. 163-A | Nonexistent article | Reformed 2024-01-08; directs judges to apply *"el artículo 163 Ter de este Código"*, which **does not exist** (Capítulo X runs `163-A → 163-B → 163-C → 164`). |
| **State (Penal)** | **Estado de México Código Penal** Art. 9 (7 refs) | Repealed targets | Reformed **2026-02-04** (Decreto 268), yet still lists *feminicidio* under repealed Art. 242 Bis (G.G. 2016-03-14, moved to Art. 281) and 6 articles repealed in G.G. 2017-05-30. |
| **State (Penal)** | **CDMX Código Penal** Art. 71 Ter (2 refs) & Art. 76 (2 refs, *v2*) | Repealed targets / fr. | Art. 71 Ter excludes repealed torture Arts. 294–295 (G.O.D.F. 2012-06-06); Art. 76 twice cites repealed Art. 259 fr. IV (G.O.CDMX 2021-06-07). |
| **State (Penal)** | **Coahuila Código Penal** Art. 286 (*v2*) | Repealed fracción | Lists *"fracciones I, II, V, VI, VII y VIII del artículo 284"* — fr. VII was repealed **P.O. 2020-02-28**. |
| **State (Penal)** | **Colima Código Penal** Art. 119 | Repealed target | Reformed 2025-09-13, yet still lists *"calumnia tipificado en el artículo 222"* (repealed P.O. 2018-09-29). |
| **8 States (Civil)** | **Chiapas, Chihuahua, Colima, Guanajuato, Guerrero, Nayarit, Nuevo León & Tamaulipas Civil Codes** (9 arts., *v2*) | Repealed fracciones | Marriage-nullity standing articles still cite repealed marriage-impediment fractions removed between 2007 and 2022. |
| **State (Civil)** | **Puebla Código Civil** Arts. 415, 717, 718 (3 refs, *v2*) | Missing fracciones | Art. 415 cites Art. 298 fr. XI (Art. 298 covers *concubinato* and ends at IV; marriage impediments are in Art. 299); Arts. 717–718 cite Art. 31 fr. IX (ends at VIII). |
| **State (Civil / Fiscal)** | **Oaxaca CC** Art. 102, **Jalisco CC** Art. 653-Sexies, **Sonora CF** Art. 173, **Tabasco CF** Art. 50-Bis, **Zacatecas CF** Art. 271 & 7 more state codes (*v4*) | Repealed / missing fracciones | Includes Dec 2025–Oct 2026 editions: Oaxaca CC Art. 102 cites Art. 100 fr. III repealed P.O. 2025-12-13; Jalisco CC Art. 653-Sexies cites nonexistent Art. 648 fr. III; Tabasco CF Art. 50-Bis cites Art. 42 fr. IX (ends at VIII); Zacatecas CF Art. 271 cites Art. 272 fr. III where the statute was published as duplicate `"II (SIC)."` |
| **State (Civil)** | **Sonora Código Civil** (32 live refs across 16 arts.) | Repealed targets | Systematic omission: *Código de Familia* (Ley No. 261, B.O. 2009-10-15) repealed family-law articles without updating surviving Civil Code cross-references. |
| **State (Civil)** | **Hidalgo Código Civil** (19 live refs across 14 arts.) | Repealed targets | Systematic omission since *Código Familiar* (P.O. 1983-11-08) left 19 live internal references pointing to repealed family-law articles. |

**Honest non-defects logged during verification (16 rows):** We also record candidates that turned out *not* to be statutory bugs — e.g. `campeche-codigo-penal` Art. 219 Quáter (`corpus_gap`), `guanajuato-ley-de-movilidad` Art. 249 fr. VII (`corpus_gap`: missing period after `"VII"`), `ley-de-coordinacion-fiscal` Art. 25 (`corpus_gap`), `sinaloa-codigo-civil` Art. 625 (`corpus_gap`: pinned 1975 edition superseded by Sinaloa's 2013 *Código Familiar*), and 12 cross-law citations misattributed to the citing law (`extractor_error`, including `rliva` Art. 51 → *Ley Aduanera* and `reglamento-lfda` Art. 177 → *Ley de la Propiedad Industrial*). See [CORRECTIONS.md](CORRECTIONS.md) for the full methodological log.

**Complementary UMA desindexación scan:** A read-only structural scan across all **758 texts** ([reviews/uma_desindexacion_audit.json](reviews/uma_desindexacion_audit.json)) found **550 active articles across 158 laws** (92 federal, 66 state laws and codes) that still index amounts or fines to *veces/días de salario mínimo* ten years after the 2016 constitutional UMA reform (DOF 2016-01-27).

**Complementary Level-1.5 abolished-organs & abrogated-codes audit:** A triaged scan ([reviews/zombie_organs_audit.json](reviews/zombie_organs_audit.json)) flagged **162 live references across 79 active laws** to extinguished federal bodies or the abrogated 1934 CFPP — including **Código Penal Federal Art. 254-bis** (still requiring criminal antitrust *querella* from COFECE/IFT), **CFF Art. 69** (tax-secrecy exception for COFECE/IFT), **Ley de Amparo Art. 107**, **CNPCF Art. 865**, **LFCE Art. 138** (requiring IFT opinion), **CNPP Arts. 291 & 437** (wiretaps & international legal assistance assigned to PGR), **Ley de Migración Art. 81** (Policía Federal), **LGDNNA Art. 132** (CONEVAL), **LFT Art. 590-D** (INAI), and **LGS Art. 480 / LFDA Art. 200** (1934 CFPP). *(Legal caveat: transitory decrees generally instruct that references to abolished organs be read as referring to their successor agencies; this audit measures un-updated statutory text, not legal invalidity.)*

---

## 2. Level-2 & Level-3 Formal Statutory Proofs (Where Lean Goes Beyond Python)

Unlike finite table checks, these nine standalone modules prove **universally quantified (`∀`) theorems** and **constructive counterexamples** directly over pinned statutory rules, with zero `sorry`, zero `native_decide`, and standard Lean axioms only.

### A. 2026–2030 Workweek Transition (`MxLaw/Jornada2027.lean`)
Formalizes CPEUM Art. 123-A IV & XI (DOF `2026-03-03`, código `5781417`) and the LFT reform to Arts. 58–68 and transitorios Segundo, Cuarto, Quinto & Séptimo (DOF `2026-05-01`, código `5786537`), taking effect **1 January 2027**, in exact half-hour natural arithmetic (`HalfHours := Nat`).

Key machine-checked theorems (11 total):
- `constitutional_compatibility`: `∀ y ∈ 2026..2030`, LFT's transitional overtime limit (`Cuarto`: 9, 9, 10, 11, 12 h) never exceeds CPEUM 123-A XI's 12 h ceiling.
- `hours_conservation` & `overtime_tier_partition`: structural induction over *all* work schedules showing no hour is lost or double-counted across ordinary, double-pay, triple-pay, and beyond-cap bands.
- `art68_threshold_ambiguity_2027` / `_2028` / `_2029`: constructive schedules proving the two literal readings of LFT Art. 68 ¶2 produce **strictly different overtime wages** (`+1×h` in 2027, `+2×h` in 2028, `+1×h` in 2029).
- `transition_convergence_2030_full`: **`∀ w r`**, in **2030** both the Art. 68 threshold ambiguity and the current/literal LSS Art. 27 IX margin split **provably vanish**.
- `art58_distribution_ambiguity_2027`, `sbc_margins_three_way_divergence_2027`, `hourly_divisor_spread_all_years`: exact divergence witnesses and cross-multiplied hourly-divisor inequalities (`1/8 < 6/C < 7/C` for `C ∈ {46, 44, 42, 40}`).

### B. 2026 Monthly ISR Tariff & Subsidio al Empleo Cliff (`MxLaw/IsrTarifas.lean`)
Formalizes the official 11-bracket **RMF 2026 Anexo 8** monthly ISR table (LISR Arts. 96 & 106, DOF `2025-12-28`) and the **2026 Subsidio para el Empleo** decree (DOF `2025-12-31`: flat `$535.65 MXN` credit for monthly gross income `≤ $11,492.66 MXN`, truncated at zero tax) in exact centavo arithmetic (`Centavos := Nat`).

Key machine-checked theorems (18 total):
- `brackets_cover_all_positive`, `brackets_disjoint`, `marginal_rates_strictly_increasing`, `gross_isr_le_income`: every positive centavo income falls in a unique bracket with strictly rising marginal rates (`1.92%`–`35.00%`) and `ISR ≤ gross`.
- `subsidio_empleo_cliff_2026`: a **`$0.01 MXN` raise** from `$11,492.66` to `$11,492.67` drops monthly net take-home pay by **`-$535.64 MXN`** (`$11,136.90 → $10,601.26`).
- `dead_zone_theorem_2026`: **`∀ g : Centavos`**, every gross income in the **`$601.03 MXN` dead zone** (`$11,492.67`–`$12,093.69`) leaves strictly less net pay than `$11,492.66`, breaking even at **`$12,093.70`** and remaining `≥ $11,136.90` for all `g ≥ $12,093.70`.
- `subsidy_effective_zero_tax_band`: **`∀ g`**, `netIsrWithSubsidy g = 0` up to **`$8,222.83 MXN`** and `> 0` for every `g ≥ $8,222.84`.
- **Bonus discovery caught by Lean (`rmf_2026_b9_b10_micro_cliff`, `pure_art96_net_pay_almost_monotone`):** Across 9 of 10 bracket boundaries, pure Art. 96 net pay is non-decreasing; at **`$141,880.66 → $141,880.67`** (Bracket 9 → 10), SAT's published 2-decimal `cuota fija` (`$37,009.69` vs `$37,009.6812` extrapolated) creates a unique **1-centavo net-pay drop** (`$104,870.99 → $104,870.98`) across all `Nat × Nat`.

### C. 2026 Real Net Payroll: ISR + Subsidio + IMSS (`MxLaw/ImssNomina2026.lean`)
Combines `MxLaw.IsrTarifas` with **LSS worker social-security quotas** (`2.375%` base + `0.400%` excess above 3 UMAs, capped at 25 UMAs; UMA 2026 `$117.31`/day; Salario Mínimo General 2026 `$315.04`/day; Year-1 LFT integration factor `1.0493`; LSS Art. 36 minimum-wage exemption).

Key machine-checked theorems (8 total):
- `lss_art36_smg_cliff_2026` & `lss_art36_dead_zone_2026`: **Payroll Cliff #1** — earning `$0.01` above the 30-day minimum wage (`$9,451.20 → $9,451.21`) ends LSS Art. 36's employer-absorbed IMSS exemption, dropping real pocket net pay by **`-$235.52`** (`$9,317.55 → $9,082.03`), with a universally proven **`$271.87` dead zone** (`$9,451.21`–`$9,723.07`, break-even `$9,723.08`).
- `combined_subsidio_cliff_2026` & `combined_subsidio_dead_zone_2026`: **Payroll Cliff #2** — at `$11,492.66 → $11,492.67`, real pocket net pay drops **`-$535.64`** (`$10,844.50 → $10,308.86`), and including IMSS **widens the dead zone from `$601.03` to `$621.34`** (`$11,492.67`–`$12,114.00`, break-even `$12,114.01`).
- `worker_imss_le_gross` & `cap_25_uma_marginal_zero`: **`∀ g₁ g₂ ≥ $83,848.76/mo`**, worker IMSS caps flat at **`$2,399.27/mo`** (`0.000%` marginal IMSS rate above 25 UMAs).

### D. RESICO Cliffs & 2027 `$5M` Cap (`MxLaw/Resico.lean`)
Formalizes **LISR Arts. 113-E & 113-F** (SCJN `reformaId=10`, DOF `2026-11-13` raising the annual ceiling from `$3,500,000` to **`$5,000,000`** effective `2027-01-01`) alongside the RMF 2026 Anexo 8 Art. 152 annual table.

Key machine-checked theorems (14 total):
- `resico_monthly_four_cliffs` & `resico_annual_four_cliffs`: because RESICO applies each bracket's flat rate to **100% of total revenue** (not marginal excess), *every* bracket boundary is a tax cliff — dropping net income on a `$0.01` invoice by **`-$24.99`**, **`-$199.99`**, **`-$416.66`**, and **`-$1,041.66`** monthly, and **`-$299.99`**, **`-$2,399.99`**, **`-$4,999.99`**, and **`-$12,499.99`** annually (at `$2,500,000.01`).
- `resico_monthly_top_dead_zone` & `resico_annual_top_dead_zone`: **`∀ yr g`**, proves the **`$1,068.37` monthly dead zone** (`$208,333.34`–`$209,401.70`) and **`$12,820.50` annual dead zone** (`$2,500,000.01`–`$2,512,820.50`, break-even `$2,512,820.51`).
- `resico_lumpiness_penalty`: identical `$240,000` annual revenue incurs `2.5×` more monthly provisional ISR (`$6,000` vs `$2,400`) when billed in one lumpy month vs. evenly.
- `resico_vs_art152_low_expense_advantage`, `resico_vs_art152_high_expense_crossover` & `resico_2027_cap_expansion_savings`: at 20% expenses, RESICO saves **`$729,743.11`** (at `$3.5M`) and **`$1,100,243.11`** (at `$5.0M`, unlocked in 2027); at 90% expenses, regular Art. 152 beats RESICO by **`$35,400.10`** / **`$39,226.14`**.

### E. 2026 Aguinaldo UMA Drift, Vacaciones Dignas & PTU Cap (`MxLaw/AguinaldoPtu2026.lean`)
Formalizes **LFT Arts. 76, 80, 87 & 127 fr. VIII** alongside **LISR Art. 93 fr. XIV** (`30 UMAs` aguinaldo exemption, `15 UMAs` prima vacacional / PTU exemption) vs. the un-updated literal text (`salario mínimo general`) ten years after the 2016 constitutional UMA reform (DOF `2016-01-27`).

Key machine-checked theorems (7 total):
- `uma_drift_aguinaldo_2026` & `aguinaldo_taxable_for_all_above_smg`: **`∀ w ≥ $234.63/day`**, even the statutory minimum 15-day *aguinaldo* now exceeds the `30-UMA` (`$3,519.30`) exemption — leaving **`$1,206.30`** taxable on the 2026 General minimum wage (`$4,725.60`) and **`$3,093.75`** taxable on the Border-Zone (ZLFN) minimum wage (`$6,613.05`), whereas `30 UMAs` covers only ~11.17 days General and ~7.98 days ZLFN. *(Caveat: LISR Art. 96 ¶1 separately forbids employer ISR withholding when a worker receives solely one general minimum wage in the month; the theorem measures the Art. 93 fr. XIV taxable base.)*
- `vacaciones_dignas_schedule_and_monotone` & `prima_vacacional_uma_threshold`: proves the exact *Vacaciones Dignas* schedule (`12→20` days yrs 1–5, `+2` every 5 yrs) and universal monotonicity, plus that by Year 5 the minimum 25% *prima vacacional* exceeds `15 UMAs` (`$1,759.65`) for every daily wage **`≥ $351.94/day`** (`1.12×` SMG).
- `ptu_cap_bounds_and_favorability`, `ptu_new_hire_vs_senior_divergence` & `ptu_cap_monotone_in_history`: proves LFT Art. 127 fr. VIII's `max(3 months salary, 3-yr avg PTU)` cap is always worker-favorable relative to 3 months' salary, yet creates a **`$25,000` divergence** (`$60,000` vs `$85,000`) between a new hire and a senior colleague earning the same `$20,000/mo` salary on an identical `$90,000` uncapped share.

### F. LFT Severance, 15-Year Resignation Cliff & Border-Zone Tax Crossover (`MxLaw/LiquidacionLft.lean`)
Formalizes **LFT Arts. 48, 50, 162 & 486** (*prima de antigüedad*, 12-month `salarios caídos` cap + 2% monthly interest on a 15-month base) alongside **LISR Art. 93 fr. XIII** (`90 UMAs/yr` severance exemption).

Key machine-checked theorems (6 total):
- `voluntary_resignation_15yr_cliff_general` & `_zlfn`: **`∀ w`**, resigning voluntarily at **14 years** yields **`$0`** *prima de antigüedad*, while working to **15 years** unlocks **all 15 years at once** — jumping to **`$113,414.40`** (General, capped at `2×SMG`) or **`$158,713.20`** (ZLFN) on a single threshold day.
- `prima_antiguedad_general_exempt_vs_zlfn_taxable`: **Border-Zone (ZLFN) Tax Crossover** — in the rest of Mexico, capped *prima de antigüedad* (`12 × 2 × $315.04 = $7,560.96/yr`) is **`∀ w y`** always 100% exempt under `90 UMAs` (`$10,557.90/yr`); in the **ZLFN**, capped *prima de antigüedad* (`12 × 2 × $440.87 = $10,580.88/yr`) **provably exceeds `90 UMAs` by `$22.98/yr`** for every worker earning `≥ 2×ZLFN`!
- `art48_backpay_cap_vs_uncapped`: proves exact equality up to 12 months, strict sub-linearity beyond 12 months for all salaries `≥ $1`, and a **`-$126,000` (`-35%`) reduction** (`$234,000` vs `$360,000`) on a 24-month lawsuit at `$15,000/mo`.
- `severance_uma_erosion_2026`: applying `90 UMAs` (`$10,557.90/yr`) instead of literal `90 × SMG` reduces tax-exempt severance by **`$17,795.70/yr`** (General) and **`$29,120.40/yr`** (ZLFN).

### G. CPEUM Art. 54 Congressional Seat Caps (`MxLaw/Art54Pluris.lean`)
A strictly neutral, non-partisan formalization of the arithmetic constraints in **CPEUM Art. 54 frs. I–VI** (500-seat Cámara de Diputados: 300 MR + 200 RP, 3% threshold, 300-seat per-party cap, +8% overrepresentation ceiling, MR-victories exception). Takes no legal or political position on which reading of fraction V controls.

Key machine-checked theorems (8 total):
- `supermajority_exact_threshold`: two-thirds of 500 seats is **334** (`3 × 334 ≥ 1000 ∧ 3 × 333 < 1000`).
- `overrepCap_satisfies_8pct_bound` & `overrepCap_next_violates_8pct_bound`: `∀ partyVne vne > 0`, integer division gives the exact maximum whole-seat cap within `+8%`.
- `statutoryMaxSeats_le_300` & `mr_exception_theorem`: the 300-seat ceiling always binds, while capped MR victories above the `+8%` line are retained.
- `threshold_amplifies_share` & `coalition_bonus_scales_with_party_count`: removing sub-3% parties strictly raises surviving shares, and the `+8%` margin scales linearly (`40 × k` seats) with the number `k` of distinct party registrations.
- `coalition_vs_party_supermajority_divergence`: constructive 500-seat witness (`54%` combined coalition vote across 3 registered parties) where every party satisfies the individual 300-seat and `+8%` limits and the bloc reaches **334 seats** (2/3 supermajority), whereas applying `+8%` to the coalition as a single unit caps it at **310 seats** (`24`-seat divergence).

### H. Federal Tax Code Infraction–Sanction Map (`MxLaw/CffArt81_82.lean`)
Formalizes all 46 fractions of CFF Art. 81 (40 active, 6 repealed) and all 59 live fine brackets of CFF Art. 82 (SCJN `reformaId 127`, RMF 2026 Anexo 5).

Key machine-checked theorems (8 total):
- `every_active_infraction_covered`: 100% of Art. 81's 40 active fractions have at least one live sanction bracket in Art. 82.
- `exact_orphan_sanctions`: across all 59 live brackets, *precisely* `cff82.xiii` and `cff82.xv` sanction fractions repealed in DOF 2013-12-09.
- `rmf_update_preserves_coverage`, `rmf_update_preserves_orphans`, `rmf_cannot_fix_cff_orphans`: **`∀ upd : String → Nat × Nat`**, executive RMF Anexo 5 inflation updates can never alter the infraction-to-sanction graph or clear those two 2013 orphan sanctions — only a congressional decree can.

### I. 2023–2030 Employer Pensions & Personal Deductions Cap (`MxLaw/PensionesLss2030.lean`)
Formalizes the **LSS Art. 168 fr. II a) & Transitorio Segundo** (DOF `2020-12-16`) 8-band employer CEAV pension ramp (`2023→2030`), LSS Art. 168 fr. IV *Cuota Social*, and **LISR Art. 151 último párrafo** (`min(5 UMAs anuales, 15% ingresos)`) against 2026 INEGI UMA (`$117.31/day`, `$42,794.64/yr`) and CONASAMI minimum wages (`$315.04` General, `$440.87` ZLFN).

Key machine-checked theorems (6 total):
- `lss168_dead_bands_general_2026` & `lss168_dead_bands_zlfn_2026`: proves Row 2 (`[1.01 SM = $318.19, 1.50 UMA = $175.96]`) is **mathematically inverted/empty (`∅`)**, leaving **3 unreachable dead bands** in Zona General (`∀ sbc ≥ 31504, 4 ≤ ceavBand false sbc`) and **5 unreachable dead bands** in Border Zone ZLFN (`∀ sbc ≥ 44087, 6 ≤ ceavBand false sbc`).
- `lss168_smg_employer_cliff_2026_and_2030`: paying `$0.01/day` above minimum wage (`SBC $330.57 → $330.58` General; `$462.60 → $462.61` ZLFN) jumps 30-day employer CEAV by **`+$285.24/mo`** (2026) and **`+$570.46/mo` (`2.83×`)** (2030) in General zone, and by **`+$480.62/mo`** (2026) and **`+$961.36/mo` (`3.20×`)** (2030) in ZLFN.
- `lss168_4_uma_cliff_2026_and_2030` & `lss168_rates_strictly_increasing_across_bands`: crossing `4.00 UMA` (`$469.24 → $469.25` SBC) adds **`+$126.72/mo`** (2026) / **`+$253.15/mo`** (2030) in employer CEAV (plus loss of federal *Cuota Social*), with strictly rising rates across all 8 bands and `2026 → 2030`.
- `lisr151_deduction_cap_crossover_and_erosion`: **`∀ income ≥ $1,426,488.00/yr` (`$118,874.00/mo`)**, LISR Art. 151 personal deductions freeze flat at **`$213,973.20/yr`** (`5 UMAs anuales`), reflecting **`-$360,974.80/yr`** in UMA erosion relative to literal `5 × 365 SMG` (`$574,948.00/yr`).

---

## 2B. Beyond Statutory Text: SCJN Jurisprudence, Bill Linter & Full-Statute Audits (Level 3.5 & Level 0)

Unlike Sections 1–2 (which verify statutory text and formulas as written), these modules and audits explicitly cross into the boundary where **Supreme Court jurisprudence reshapes statutory arithmetic**, where **official gazette promulgation diverges from consolidated repositories**, and where **entire foundational statutes (CPEUM & Ley de Amparo) are audited end-to-end**. Lean proves the exact mathematical consequences of each judicial reading; deciding legal validity remains a human judicial (Level-4) act.

### J. SCJN "Error de Salto" Doctrine (`MxLaw/ErrorDeSaltoScjn.lean`)
Imports `MxLaw.IsrTarifas`, `MxLaw.ImssNomina2026`, and `MxLaw.Resico` directly and tests them against a single formal specification of **SCJN Pleno Jurisprudencia `P./J. 90/99`** (Registro digital `193366`, CPEUM Art. 31 fr. IV — plus `P./J. 109/99` Reg. `192849` and `P./J. 10/2003` Reg. `184291`):

Key machine-checked theorems (8 total):
- `no_jump_error_iff_not_has_jump`: formal equivalence between `SatisfiesNoJumpError net lo` (`∀ x < y, net x ≤ net y`) and `¬ HasJumpError net lo`.
- `pure_art96_satisfies_on_clean_range_and_unique_rounding_micro_cliff`: pure LISR Art. 96 passes across all 8 lower bracket boundaries up to `$141,880.66/mo` (9 of 10 boundaries overall), failing *solely* by `-$0.01` at `$141,880.66 → $141,880.67` due to SAT's 2-decimal `cuota fija` rounding.
- `subsidio_empleo_2026_has_jump_error`, `imss_nomina_2026_has_two_distinct_jump_errors`, `resico_violates_no_jump_error_all_years`: constructive `HasJumpError` proofs on Subsidio (`-$535.64`), IMSS LSS Art. 36 (`-$235.52`) + Subsidio (`-$535.64`), and RESICO monthly (`-$1,041.66`) / annual (`-$12,499.99`) for both `2026` and `2027`.
- `marginal_bracket_structure_prevents_jump_error` & `whole_base_rate_jump_forces_jump_error`: **universal design theorems** proving every exact marginal-excess tariff (`r₁, r₂ < 100%`) is mathematically immune to `error de salto`, whereas *any* whole-base rate jump where `(r₂ - r₁) × t > 10000` necessarily violates monotonicity. *(Level-4 caveat: proving a mathematical jump does not itself declare an opt-in regime or tax subsidy unconstitutional; courts evaluate holistic proportionality.)*

### K. Binding SCJN Labor & Pension Precedent vs. Literal Text (`MxLaw/JurisprudenciaLaboral.lean`)
Formalizes two landmark Segunda Sala jurisprudencias where judicial interpretation dramatically changes the statutory formula (8 theorems total):
- **LFT Art. 48 (`2a./J. 165/2016 (10a.)`, Reg. `2013286` + `2a./J. 28/2016`, Reg. `2011180`):** compares SCJN's binding simple-interest reading (`2%/mo` on 15 months' salary) against literal monthly compounding of `"capitalizable al momento del pago"` (`art48_readings_agree_up_to_13_months`, `art48_compound_ge_simple`, `art48_scjn_vs_compound_witnesses_15k`: at `$15,000/mo`, gap grows from `+$6,354.36` at 24m to `+$28,898.25` at 36m and **`+$141,090.44` at 60m**). `art48_compound_overtakes_uncapped_at_month_118` proves that at **month 118**, literal monthly compounding (`$1,790,693.98`) actually overtakes pre-2012 uncapped full salary (`$1,770,000.00`), mathematically vindicating SCJN's rationale.
- **ISSSTE 10-UMA Pension Cap (`2a./J. 30/2021 (10a.)`, CT `200/2020`, Reg. `2023299`):** compares binding `10 UMAs` (`$35,193.00/mo` in 2026) against the statutory text's literal `10 salarios mínimos` (`$94,512.00/mo`), proving a **`-$59,319.00/mo` (`-62.76%`, `-$711,828/yr`, `-$14,236,560` over 20 years)** reduction for all pensionable salaries `≥ 10 SMG` (`issste_2026_cap_divergence`, `issste_uma_cap_universal_impact`).

### L. Level-0 Official Provenance Audit (`reviews/level0_dof_audit.json`)
Verifies official gazette fidelity against consolidated texts:
- **Direct DOF-to-SCJN cotejo:** `11/11` substantive clauses and `11/11` transitorios from SHA-256-pinned DOF decrees (`2026-03-03` CPEUM 123-A, código `5781417`; `2026-05-01` LFT, código `5786537`) match SCJN consolidated text word-for-word — while flagging the **vacatio legis trap** where SCJN overwrote LFT Arts. 59 (`"cuarenta horas"`) and 66 (`"doce horas"`) immediately while keeping the active 2026–2029 gradual schedules solely in `decree:55` transitories.
- **Corpus-wide Level-0 forensics across 587 laws:** **`3,597` articles across `352` laws (`60.0%`)** preserve verbatim official gazette typos marked `(SIC)`; **`6,195` articles across `140` laws** carry SCJN `N. DE E.` editorial warnings; `268` editions are from 2025–2026 while `188` predate 2020 (oldest: 1927), alongside documented compilation cases (Zacatecas `"II (SIC)."`, Campeche `"Artículo. 219 Quáter.-"`, LISR Art. 113-E premature `$5M` overwrite before `2027-01-01`, Sinaloa 1975 edition).

### M. Legislative Bill Linter: Pre-Publication Checks (`MxLaw/BillLinter.lean` + `tools/lint_bill.py`)
Applies typed legislative amendment patches (`repealArticle`, `repealFraccion`, `addArticle`, `modifyArticle`, `set_parameter`) **before publication** across the 587-law citation graph (`tools/lint_bill.py`, stdlib-only, `<3 s`) and inside Lean 4 (`MxLaw/BillLinter.lean`, 9 theorems):
- **Engine meta-theorems:** `applyBill_nil`, `applyBill_append`, `lintBill_empty_is_clean`.
- **Historical DOF replays (proving pre-publication catch):**
  - `replay_dof_2024_09_15_cpeum_art95_caught`: repealing CPEUM Art. 95 fr. II automatically flags `cpeum/article:79 → Art. 95 fr. II` before enactment (and verifies the companion Art. 79 patch clears it).
  - `replay_dof_2025_04_16_lopsrm_art37_caught`: repealing LOPSRM Art. 37 fr. III automatically flags cross-law collateral breakage in `reglamento-lopsrm/article:61`.
- **Live active bill lint — Pending 30-Day Aguinaldo Bill (`LFT Art. 87`: 15 → 30 days without LISR/LSS companion amendments):**
  - `lint_aguinaldo_30d_tax_explosion` & `lint_aguinaldo_30d_universal_threshold`: doubling aguinaldo while leaving LISR Art. 93 fr. XIV stuck at `30 UMAs` (`$3,519.30`) multiplies minimum-wage taxable aguinaldo **`4.92×`** in General zone (`$1,206.30 → $5,931.90`, `62.8%` taxable) and **`3.14×`** in ZLFN (`$3,093.75 → $9,706.80`, `73.4%` taxable), making every daily wage `≥ $117.32/day` (`1 UMA + $0.01`) taxable *(Art. 96 ¶1 sole-SMG non-withholding caveat still applies)*.
  - `lint_aguinaldo_30d_imss_ripple`: Year-1 minimum SBC integration factor jumps **`1.0493 → 1.0904`**, deepening the LSS Art. 36 cliff from `-$235.52` to **`-$244.74`** and shifting the 25-UMA cap down by **`$3,160.48/mo`** (`$83,848.76 → $80,688.28`).
  - `lint_aguinaldo_30d_companion_fix`: updating LISR Art. 93 fr. XIV to `30 × SMG` restores `0` taxable base on minimum wage.

```bash
# Lint all 3 example bills across all 587 laws & 50,141 citations (<3 s, stdlib only)
python3 tools/lint_bill.py --self-test
# Or lint your own bill JSON patch:
python3 tools/lint_bill.py examples/bills/iniciativa_aguinaldo_30_dias.json
```

### N. Complete 136-Article Logic Audit of the Mexican Constitution (`MxLaw/CpeumAuditoria.lean` + `reviews/cpeum_rules.jsonl` + `reviews/cpeum_audit.json`)
Covers **100% of all 136 articles** of the *Constitución Política de los Estados Unidos Mexicanos* (490,953 chars): **499 verbatim-quote-verified typed normative rules** ([reviews/cpeum_rules.jsonl](reviews/cpeum_rules.jsonl)) and **14 objective, second-reading-verified findings** ([reviews/cpeum_audit.json](reviews/cpeum_audit.json)) plus **16 official `(sic)` gazette typos across 12 articles**, with **8 machine-checked Lean 4 theorems**:
- **Direct contradiction (`scjn_presidency_art94_vs_art97_contradiction`):** Art. 94 párr. 3 (DOF `2024-09-15`) mandates a **2-year rotating SCJN Presidency by popular vote**, while unamended Art. 97 párr. 5 still mandates a **4-year SCJN President elected by the Pleno**.
- **Pigeonhole impossibility (`tdj_art100_pigeonhole_recusal_impossible`):** Art. 100 staffs the *Tribunal de Disciplina Judicial* with **5** magistrates, assigns first instance to **3**-judge commissions, and requires **4 votes** on appeal in the Pleno — leaving only `2` non-commission judges, so at least **2 of the 3 appealed judges must vote on their own appeal**.
- **Vacuous constitutional exception (`art127_iii_exception_vacuous_above_half_president`):** Art. 127 fr. III allows a specialized subordinate to exceed their superior's pay only if total pay is `≤ 50%` of the President's — provably empty (`∅`) whenever the superior earns `≥ 50%` of the President.
- **Zero-day federal budget window (`art74_iv_transition_budget_zero_days`):** in presidential transition years (Art. 83), Executive submission (`15 Nov`) and Chamber of Deputies approval (`15 Nov`) fall on the **exact same day** (`0` days vs. `68` days in normal years).
- **Broken / off-by-one citations & duplicate labels (`art3_vi_paragraph_off_by_one`, `art72_and_art123b_duplicate_labels`):** Art. 3o fr. VI cites a nonexistent **12th paragraph** before Fr. I (only 11 exist); BOTH **Art. 79** and **Art. 122 Base IV** still cite repealed **Art. 95 fr. II**; Art. 27 fr. VIII inc. c) cites `"la fracción anterior"` instead of inciso b); Art. 72 duplicates inciso **`I (SIC).-`** (missing `J`); Art. 123-B duplicates fraction **`XI (SIC).-`** (missing `IX`).
- **Residual abolished institutions:** `"Distrito Federal"` in 4 live articles (Arts. 26, 73, 79, 109) + `"Asamblea Legislativa del Distrito Federal"` (Art. 73, 10 years after 2016); `"auto de formal prisión"` (Art. 38 fr. II, 18 years after 2008); `"Consejos de las Judicaturas Locales"` (Art. 108 vs. Art. 110); Art. 89 fr. XVI vs. Art. 102-A FGR recess appointment clash.
- **Quorum & amendment bounds (`constitutional_quorums_and_amendment_bounds`):** Art. 63 quorums (`251/500`, `65/128`), Art. 105 `33%` standing (`165`, `43`) & `6/9` SCJN invalidation, Art. 135 `2/3` of present Deputies (`168` at minimum quorum up to `334` full attendance) + `≥ 17/32` state legislatures.

### O. Complete 272-Article Audit of the *Ley de Amparo* (`MxLaw/AmparoAuditoria.lean` + `reviews/amparo_audit.json`)
Covers **100% of all 272 articles** of the *Ley de Amparo* (238,554 chars): **113 extracted procedural deadlines & thresholds** and **8 objective, second-reading-verified findings** ([reviews/amparo_audit.json](reviews/amparo_audit.json)) with **5 zero-axiom Lean 4 theorems**:
- **Direct procedural antinomy (`extradition_art126_vs_art127_antinomy`):** Art. 126 mandates *suspensión de oficio y de plano* in the admission order for `extradición`, while Art. 127 fr. I mandates opening an *incidente de suspensión de oficio* under party-requested rules for the exact same `extradición` case (`¬ ∃ t, satisfiesBothExtraditionTracks t`).
- **Wrong Title cross-reference (`art158_wrong_title_reference`):** Art. 158 directs suspension execution & compliance to **`Título Quinto`** (Fines & Crimes, Arts. 236–271) instead of **`Título Tercero`** (Compliance & Execution, Arts. 192–214).
- **Paragraph off-by-one shifts (`art88_and_art129_paragraph_shifts`):** Art. 88 ¶4 sanctions omitting *"la transcripción a que se refiere el párrafo primero"* (located in **paragraph 2**); Art. 129 fr. XII still cites *"el párrafo segundo del artículo 22"* CPEUM for *extinción de dominio* (moved to **paragraph 3** since March 2019).
- **Unitless fine (`art254_unitless_fine_vs_uma_clause`):** Art. 254 clause 1 imposes *"multa de cincuenta a quinientos días"* with **no statutory unit** (`none`), right before *"230 a 2,295 Unidades de Medida y Actualización"* (`some .uma`) in the very same sentence.
- **Residual abolished bodies & texts:** Art. 107 fr. IX retains indirect amparo against extinguished `COFECE` & `IFT`; Arts. 107 fr. I c) & 232 still cite the abolished `Estatuto de Gobierno del Distrito Federal`; Art. 263 still lists *"las juntas"* (abolished labor boards) in criminal liability; Art. 232 retains plural verbs (*"Cuando el Pleno ... establezcan ... determinen"*) after Salas were deleted in March 2025.

### P. Complete 490-Article Audit of the CNPP (`MxLaw/CnppAuditoria.lean` + `reviews/cnpp_audit.json`)
Covers **100% of all 490 articles** of Mexico's *Código Nacional de Procedimientos Penales* (SCJN `2025-11-28` edition, `404,651` chars): **158 extracted deadlines & thresholds** and **12 objective, second-reading-verified findings** ([reviews/cnpp_audit.json](reviews/cnpp_audit.json)) with **7 machine-checked Lean 4 theorems**:
- **Disjoint appellate hearing windows (`art476_hearing_windows_disjoint`):** `∀ admissionDay adhesionEnd hearingDay`, whenever `adhesionEnd > admissionDay`, Art. 476 ¶1 (`[adhesionEnd + 5, adhesionEnd + 15]`) and Art. 476 ¶2 (`[admissionDay, admissionDay + 5]`) are **strictly disjoint (`∅`)** — no calendar day can satisfy both paragraphs simultaneously (plus verbatim duplication *"citará a audiencia de alegatos para la celebración de la audiencia"*).
- **Electronic-notification offset clash (`electronic_notification_art82_vs_art87_clash`):** Art. 82 fr. I b) & ¶final sets technological-means notifications to take effect **the following day (`+1`)**, while Art. 87 ¶1 sets electronic notifications to take effect **the same day (`+0`)**, shifting every appeal deadline by 1 full day.
- **Inverted predicate & boolean polarity (`art417_imputable_polarity_inversion`, `art239_art240_seizure_polarity_inversion`):** Art. 417 ¶2 (*Medidas cautelares aplicables a inimputables*) literally writes **`imputable`** instead of `inimputable`; Art. 240 triggers vehicle seizure *"En caso de que se presente alguno de los supuestos anteriores"* right after Art. 239's four conditions for **releasing** the vehicle (`∀ v, qualifiesForRelease v → literalTriggersSeizure v`).
- **Internal contradictions (`art337_cost_bearer_and_art410_422_contradictions`):** Art. 337 orders defense discovery copies *"a su costa"* (¶1) vs. *"con costo a cargo del Ministerio Público"* (¶3); Art. 410 ¶2 individualizes corporate sanctions *"solamente"* by gravity of the act while Art. 422 ¶2 cites Art. 410 and adds *"y el grado de culpabilidad correspondiente"*.
- **Paragraph shifts & PPO constitutional drift (`art187_192_art471_shifts_and_core_timelines`):** BOTH Arts. 187 and 192 bar alternative justice for *"fracciones I, II y III del párrafo séptimo del artículo 167"* (¶7 has `0` fractions; tax-crime fractions I–III sit in ¶6); Art. 471 ¶5 cites ¶2 instead of ¶3; Art. 167 ¶6 fr. II retains *defraudación fiscal* PPO absent from CPEUM Art. 19 ¶2.
- **Residual abolished institutions & SMG fines:** Art. 365 alone retains **three** abolished bodies (`Procurador General de la República`, `Consejeros del IFE`, `Asamblea Legislativa del Distrito Federal`); Arts. 3o, 291 & 437 retain `CJF` and live wiretap/international-assistance powers for `PGR`; Arts. 57, 104, 355 & 471 retain fines up to `5,000` *salarios mínimos*; Art. 178 retains *"riesgo objetivo en (sic) inminente de fuga"*.

### Q. Legislative Hygiene & Verified Before/After Patches (`MxLaw/ParchesVerificados.lean` + `reviews/parches_legislativos.json`)
Separates **15 unambiguous legislative hygiene patches** (verbatim Congress-style *texto vigente → texto propuesto* diffs fixing broken citations, inverted polarity, duplicate labels, 2013 orphan fines, defunct agencies, and un-deindexed UMA fines across CNPP, Ley de Amparo, and 498 articles in 134 laws) from **10 structured design alternatives** (Option A vs. Option B where Congress chooses the policy — covering every monetary and minimum-wage vs. UMA finding) with **11 machine-checked Lean 4 theorems**:
- `subsidio_phaseout_eliminates_cliff`: proves a linear `$1,500` phase-out (`$11,492.66 → $12,992.66`) eliminates the `-$535.64` Subsidio cliff (`1113690 → 1113690`) and cuts the `$601.03` dead zone to `$0.00` universally (`∀ g ≥ 1149266`).
- `lss_art36_phaseout_eliminates_cliff`: proves a linear `$500` employer-absorption phase-out (`$9,451.20 → $9,951.20`) eliminates the `-$235.52` LSS Art. 36 minimum-wage IMSS cliff (`931755 → 931756`) and cuts the `$271.87` dead zone to `$0.00` universally across `[945120, 1149266]`.
- `resico_marginal_eliminates_all_cliffs`: proves applying the exact same 5 statutory LISR Art. 113-F rates (`1.0%–2.5%`) to bracket excess eliminates all 4 annual cliffs (`∀ g₁ ≤ g₂, resicoAnnualMarginalNet g₁ ≤ resicoAnnualMarginalNet g₂`).
- `lss168_reanchored_bands_all_reachable`, `aguinaldo_and_zlfn_uma_patches_verified`, `lisr151_and_issste_cap_restoration_verified`: prove re-anchoring LSS Art. 168 bands to `SMG` multiples makes all 8 bands reachable (`0` dead bands); restoring `30 SM` / `80 UMA` eliminates minimum-wage aguinaldo tax; `100 UMAs` eliminates the ZLFN *prima de antigüedad* crossover (`∀ y`); `13 UMAs` restores `>96%` of literal 5-SMG LISR Art. 151 deductions; and `25 UMAs` (`$87,982.50/mo`, matching IMSS) recovers `>93%` of literal 10-SMG ISSSTE pension caps.
- `cff82_after_repeal_zero_orphans`, `cnpp_art240_negation_fix`, `cnpp_art476_single_window_nonempty`, `cpeum_art100_tdj_recusal_fix_iff`: prove repealing CFF Art. 82 frs. XIII & XV leaves `0` orphans and `40/40` active coverage; negating CNPP Art. 240 restores an exact release/seizure partition; dropping CNPP Art. 476 ¶2 restores `11` valid hearing days; and `total - comm ≥ votes ↔ total ≥ comm + votes` (`7 - 3 ≥ 4` or `5 - 1 ≥ 4`) eliminates TDJ self-review under CPEUM Art. 100.

---

## 3. Level-1 Structural Verification Across All 758 Texts

`lake build` proves four kernel-checked theorems per law (`MxLaw/Gen/L_<law_id>.lean`) covering **49,545 intra-law** and **8,391 cross-law** citations (**57,936 total**), backed by **6 inductive soundness and completeness meta-theorems** in [MxLaw/Basic.lean](MxLaw/Basic.lean):

| Check | Total Flagged | Cross-Law Flagged | Confirmed Defects | File | Lean Guarantee |
| --- | --- | --- | --- | --- | --- |
| Unresolved article citations | 590 | 18 | 8 | [faults/unresolved.csv](faults/unresolved.csv) | `scan_eq` + `unresolved_absent` + `absent_of_scanDups` |
| Citations to repealed articles | 770 | 47 | 88 | [faults/repealed_targets.csv](faults/repealed_targets.csv) | `scan_eq` (`repealed` in single pass) |
| Citations to repealed fracciones *(of 10,805 checked)* | 63 | 0 | 29 | [faults/repealed_fracciones.csv](faults/repealed_fracciones.csv) | `scan_eq` (`repealedFracs` against `Unit.repealedFracciones`) |
| Missing fracciones *(of 10,805 checked)* | 102 | 2 | 12 | [faults/missing_fracciones.csv](faults/missing_fracciones.csv) | `scan_eq` (`missingFracs` against active `Unit.fracciones`) |
| Duplicate article numbers | 47 | — | — | [faults/duplicate_keys.csv](faults/duplicate_keys.csv) | `dups_complete_eq` (`duplicates_complete`) + `duplicates_sound` (`isDuplicate_sound`) |

### Kernel Engineering: 4.4× Lower Peak RAM + Completeness Proofs
Earlier naive O(N × M) list indexing inside `decide +kernel` caused large civil codes (`L_puebla_codigo_civil`, 3,569 articles) to consume **7.3 GB RAM** and **139.4 s** each, and only checked soundness (not completeness) of duplicate keys.

We redesigned `MxLaw/Basic.lean` with:
1. **`scanRefs`**: a single-pass O(N + M) structural merge over `articles` and position-sorted `refs`, checking resolution, repealed articles, individually repealed fracciones (`checkFracs`), and missing fracciones simultaneously, proven sound by `resolved_of_not_misplaced`.
2. **`ByteTrie` + `scanDups`**: a raw UTF-8 byte trie (`String.toByteArray.data.toList`) that avoids UTF-8 decoding inside the kernel and proves **both** `duplicates_complete` (no hidden duplicate was missed) and `absent_of_scanDups` (every unresolved key occurs nowhere in `articles`).

Result on `L_puebla_codigo_civil`: **7.3 GB / 139.4 s → 1.65 GB / 35.7 s** (4.4× less RAM, 3.9× faster) with strictly stronger guarantees and pure `decide +kernel`.

---

## 4. AI First-Pass Triage (Separate from Verification)

Every unresolved citation (442), repealed-target citation (561), repealed-fracción candidate (40), and missing-fracción candidate (71) was triaged in a first-pass LLM review with verbatim quote checking (`tools/merge_ai_review.py` rejects any verdict whose quote is absent from the context), then audited on samples by a second model:
- **Unresolved (442):** 305 cites another law, 70 cites decree/transitorio, 28 possibly missing article (27/28 held up on audit), 26 unclear, 13 parser error; 30/30 random non-defect rows held up.
- **Repealed targets (561):** 291 stale references (28/30 random sample held up), 219 historical/repealed context (15/15 held up), 28 cites another law, 16 unclear, 7 parser error.

AI verdicts live in `reviews/ai_review_*.csv`; rows remain `unverified` until checked against official sources in `reviews/official_verifications.json`.

---

## 5. Read This Before Citing Any Number

- **Extracted, not tagged:** Mexican official texts carry no cross-reference markup. All 50,141 citations are pattern-extracted (with 3 labelled export corrections in `correction`: 227 `retargeted_by_full_title`, 483 `thousands_separator`, 728 `extended_key`).
- **Unverified rows are candidates, not findings:** Only rows with `status = confirmed_defect` (listed in `faults/confirmed_defects.csv`, plus the 2 CFF Art. 81/82 orphan sanctions proven in `MxLaw/CffArt81_82.lean`) have been checked against official sources.
- **What Lean proves vs. does not prove:** Level-1 proofs guarantee internal consistency, completeness of duplicate detection, and key absence relative to `data/*.csv`; Level-2 proofs guarantee mathematical consequences of the explicitly encoded statutory readings. Neither certifies that consolidated texts match the DOF or constitutes legal advice.

---

## 6. Reproduce & Explore

```bash
# Regenerate all 758 L1 modules, faults/*.csv and summary.json (stdlib only, deterministic)
python3 tools/generate.py

# Build all 775 Lean 4.36.0 modules (size-tiered for laptop RAM)
./tools/build_all.sh

# Rebuild the zero-dependency Spanish showcase page (docs/index.html, GitHub Pages ready)
python3 tools/build_site.py
```

**Measured build:** All **775 modules** (`Build completed successfully`, `1554 jobs`) compile cleanly on Lean 4.36.0 with zero errors, zero warnings, zero `sorry`, and zero `native_decide` (incremental addition of 171 new state laws & constitutions + 36 updated modules + root `MxLaw`: `~8.5 min` in safe 2-job RAM mode; largest single module `L_puebla_codigo_civil`: 1.65 GB peak RSS / 35.7 s).

**Mutation tests (verified non-vacuous):** Dropping a repealed fracción (`mut_a` on `L_cpeum`: Art. 79 → Art. 95 fr. II), altering a repealed article (`mut_b`), claiming an existing key is absent (`mut_c`), altering a missing fracción (`mut_d` on `RISAT` Art. 31 → Art. 12 fr. XLV), or faking a duplicate article (`mut_e`) are all rejected by Lean's `decide +kernel`.

### Sources & Related Work
- **Texts:** SCJN consolidated legislation via `radar-normativo-mx` (`94600072479d9f0d21af69424f789f601e0305a3`, 758 texts) and pinned DOF decrees (`2025-12-28`, `2025-12-31`, `2026-03-03`, `2026-05-01`). Mexican legislative texts are excluded from copyright (LFDA Art. 14 fr. VIII).
- **Related work:** Richardson Dackam ([lean-canadian-law](https://github.com/richardsondx/lean-canadian-law)) for the L1 structural paradigm; Lexifina ([mexico-law](https://github.com/lexifina/mexico-law)) for Mexican legislation as git history.
- **Comments & contributions welcome:** This is a work in progress and we are actively expanding legislative coverage and formal analyses. Open an issue or PR with a `ref_key` and official gazette citation to move any `unverified` row to `confirmed_defect`, `extractor_error`, or `corpus_gap`, or to suggest new statutes and formal checks.
