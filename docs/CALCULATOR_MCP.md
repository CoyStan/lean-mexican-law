# Calculator, MCP evaluation tools and kernels

`mxlaw-calc` is a compiled Lean program. It calls the functions that the theorems of this repository are about, so its answer does not depend on a second implementation in Python or JavaScript. `tools/mcp_server.py` offers the same program to MCP clients.

It covers four questions at pinned editions of the texts. It does not know the facts of a case, it does not choose between readings that are open, and it is not legal advice or a statement of *vigencia*.

## Build and run

```bash
lake build mxlaw-calc
.lake/build/bin/mxlaw-calc --list
.lake/build/bin/mxlaw-calc '{"calculator": "isr_payroll_2026", "input": {"gross_monthly_cents": 1149267}}'
.lake/build/bin/mxlaw-calc < request.json
```

The program has no dependencies outside core Lean. One request gives one JSON report. The exit code is `0` with a result, `2` for an invalid input and `3` for a valid input that the model does not cover.

## Report

| Field | Content |
| --- | --- |
| `status` | `ok`, `invalid_input` or `unsupported` |
| `result` | The calculated values, or `null` if the status is not `ok` |
| `inputs_echo` | The facts that were evaluated, defaults included |
| `defaulted_inputs` | The facts that were not given and took a default |
| `edition_and_basis` | Editions of the laws (read from the `MxLaw.Gen` modules), articles, official documents and parameters |
| `interpretive_warnings` | Contested readings, caps that applied, assumptions, and what the calculator leaves out |
| `unsupported_inputs` | Every problem of the input, with its field and whether it is `invalid` or `unsupported` |
| `theorem_ids` | Full names of the theorems behind the calculation. The program does not compile if one of them does not exist. |

Amounts are integers in centavos, working time is in half-hours and penalties are in days. A number with decimals is rejected. A field that the calculator does not know is also rejected, because it may be a fact that changes the answer.

## Calculators

### `isr_payroll_2026`

Withholding on wages for February to December 2026 (LISR Art. 96, RMF 2026 Anexo 8 and the employment subsidy), with the functions of `MxLaw.IsrTarifas`.

- Required: `gross_monthly_cents`. Optional: `month` (2 to 12), `subsidy_eligible`.
- `subsidy_cliff_at_limit` appears at MXN 11,492.66, where one more centavo of gross pay lowers net pay by MXN 535.64.
- `subsidy_dead_zone` appears from MXN 11,492.67 to MXN 12,093.69. `MxLaw.Calc.Isr.dead_zone_flag_exact` proves that these are exactly the amounts above the limit with less net pay than at the limit. MXN 12,093.70 is the first that recovers it.
- January 2026 is rejected: the subsidy had another amount, which is not in the model.

### `jornada_2027`

Ordinary, double and triple hours of a week from 2026 to 2030, with the functions of `MxLaw.Jornada2027`.

- Required: `year` and either `daily_half_hours` (a list, one number per day) or `weekly_half_hours`. Optional: `days_worked`, `shift`, `art_58_agreement`.
- `readings` has one row for each reading of the overtime threshold in LFT Art. 68 (the figure of transitorio Cuarto or the twelve hours of Art. 66). With a written agreement under LFT Art. 58 it also has the two readings of that article.
- `pay_resolution` is `escalation_needed` when the two readings of Art. 68 give different pay. In 2030 they never do.
- `over_constitutional_limit` compares the overtime with the twelve weekly hours of CPEUM Art. 123-A fr. XI.
- Work on the seventh day is rejected. It has its own rules.

### `liquidacion_laboral`

Severance and final pay for separations from 2026-02-01 to 2027-01-31, with the engine of `Cases.LiquidacionLaboral`.

- Required: `separation` (`despido_injustificado`, `renuncia_voluntaria`, `rescision_imputable_al_patron`), `zone`, `daily_salary_cents`, `hire_date`, `separation_date`.
- Optional: `aguinaldo_days`, `prima_vacacional_bps`, `pending_vacation_days`, `pending_wages_cents`, `fixed_daily_benefits_cents`, `twenty_days_per_year`, `back_pay_months` with `back_pay_monthly_salary_cents`.
- The result has the 90 days, the 20 days per year, the *prima de antigüedad* with its cap, *aguinaldo*, vacation, *prima vacacional*, an estimate of the withholding, the total and the time limits.
- Back pay is reported apart, with the simple interest of SCJN 2a./J. 165/2016 and the compound reading for comparison.
- `Cases/` stays quarantined: `MxLaw.lean` does not import it or the calculator.

### `apologia_33`

One act of expression against one of the 33 penal codes, or `"ALL"`, with `MxLaw.ApologiaDelito33.decideAct`.

- Required: `jurisdiction`, `is_public`, `praises_crime`, `incitement` (`none`, `indirect`, `direct`). The other facts default to false and are listed in `defaulted_inputs`.
- Each code gives an outcome and a penalty under three readings: the printed text, the text after SCJN AI 48/2026, and the incitement standard. It also gives the article, its edition and the drafting defects found in it.
- Whether a work praises or incites is an input. The program does not read the work.
- Morelos Art. 246 punishes with a third of the penalty of the crime praised. Without `crime_min_days` and `crime_max_days` the report says so and gives no number.

## MCP

`tools/mcp_server.py` keeps its seven registry tools and adds `eval_isr_payroll_2026`, `eval_jornada_2027`, `eval_liquidacion_laboral` and `eval_apologia_33`. Each one passes its arguments to the program and returns the report without changes.

```json
{
  "mcpServers": {
    "mx-law-verifier": {
      "command": "python3",
      "args": ["/path/to/lean-mexican-law/tools/mcp_server.py", "--db", "/path/to/mx_law_registry.sqlite"]
    }
  }
}
```

`--calc-only` serves only the four new tools and needs no registry. `--calc-bin PATH` points to a program built elsewhere. If the program is not built, the tool answers with `calculator_unavailable` and the command to build it, and the registry tools keep working.

## How it is tested

| Check | What it does | Last result |
| --- | --- | --- |
| `tools/run_case_benchmark.py` | Runs [benchmarks/worked_cases.json](../benchmarks/worked_cases.json) against the program. A missing or skipped case is an error. | 111 of 111 passed |
| `benchmarks/oracle.py` | Calculates the three calculators with amounts a second time, from the statutes and the pinned official values, without reading Lean. The unit tests compare it with the expected values and with the program on 240 sampled inputs. | No differences |
| `tools/semantic_mutation_check.py` | Changes one threshold, cap, rounding rule, date, priority or exception at a time in a copy, and rebuilds it. | 36 mutations: 24 killed by a proof, 12 by the benchmark, 0 survived, 0 invalid |
| `tests/test_mcp_calculators.py` | Sends every worked case through MCP over stdio. | All equal |

Two things these numbers do not say. The cases and the oracle were written for this repository from the same texts: they are not official examples, and no second person has reviewed them. The mutations were chosen by hand, so a rate of 100% speaks of that list ([benchmarks/mutation_report.json](../benchmarks/mutation_report.json)) and not of every possible error.

Comparing the engine with the oracle found one defect, in how `Cases.LiquidacionLaboral` counted months that end in a shorter month. It is corrected and described in [CORRECTIONS.md](../CORRECTIONS.md).

## Kernels

### Two dates: [MxLaw/Kernel/Bitemporal.lean](../MxLaw/Kernel/Bitemporal.lean)

A question has the day whose law is asked for and the day up to which gazettes and rulings have been read. The kernel has staged commencement with implementing rules, replay of dated amendments over a list of clauses, and a status that tells apart prospective annulment, retrospective annulment, partial annulment, repeal and lack of evidence.

[MxLaw/Kernel/BitemporalMx.lean](../MxLaw/Kernel/BitemporalMx.lean) uses it on four texts:

- **Jalisco penal code Art. 142.** SCJN AI 48/2026 was decided on 2026-09-28, and its official note gives it effects from 2026-03-08. The clause "o de algún tipo de vicio" is active before 2026-09-28 only for someone who asks at that time. For a conduct of May 2026, the answer after the ruling is that the clause was already void. The rest of the article stays in force, and the edition of 2026-10-30 still prints the clause.
- **Insurance decree (DOF 2026-12-23).** The kernel agrees with `MxLaw.Sgmm2026.phase` for every provision, date and reading when it is known whether the CNSF has issued its rules. When nobody has checked, it answers `undetermined`.
- **IMSS-Bienestar decree (DOF 2026-12-22).** It agrees with `MxLaw.ImssBienestar2026.inForce` on both starting dates.
- **Electronic time record.** The search for rules of the STPS ends on 2026-12-08, so for later dates the record says nothing.

### Priorities: [MxLaw/Kernel/Defeasible.lean](../MxLaw/Kernel/Defeasible.lean)

Rules have a source, a date, factual conditions, exceptions and a normative conclusion. *Lex superior*, *lex specialis* and *lex posterior* decide conflicts, and if they cannot, the answer is `escalationNeeded`. Sources form a partial order: a federal statute and a state code are incomparable, and a conflict between them is never settled in silence.

[MxLaw/Kernel/DefeasibleMx.lean](../MxLaw/Kernel/DefeasibleMx.lean) proves that:

- the kernel gives the outcome of `MxLaw.ApologiaDelito33` for Morelos Arts. 246 and 246 BIS for every act, if Art. 246 BIS is the special rule or only the later one. If the articles add up ("Además de lo previsto"), a critical song at a public event has no settled answer;
- the incitement standard over the 33 codes is a case of *lex superior*;
- the constitutional limit of twelve weekly hours prevails over any statutory figure, and it changes none of the figures from 2026 to 2030;
- the pay for overtime is decided exactly when the two readings of LFT Art. 68 agree.

The rank of human-rights treaties just below the Constitution is a modelling choice, explained in the module.
