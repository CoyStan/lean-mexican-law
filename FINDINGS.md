# Findings Summary (`lean-mexican-law`)

> **Interactive platform & live law reader:** [https://radar-normativo.com.mx](https://radar-normativo.com.mx/)
> **Audit cutoff:** `2026-12-11` · **Lean toolchain:** `v4.36.0` · **Pinned corpus commit:** `0740098c9684`

Generated deterministically from [site/site-data.json](site/site-data.json) by `tools/build_pages_redirect.py`.

## Corpus & Verification Totals

| Metric | Count |
| --- | ---: |
| Statutes compiled in Lean 4 (`federal` + `estatal`) | **824** (475 + 349) |
| Articles (`units_with_hierarchy`) | **261,217** (259,816) |
| Transitorios | **42,912** |
| Kernel-verified citations (`intra` + `cross`) | **67,591** (52,017 + 15,574) |
| Fraction references checked | **12,721** |
| Confirmed live defects (`families` / `cards`) | **255** (114 / 101) |
| Active articles citing 16 abrogated federal laws | **520** across **186** laws |
| Confirmed gazette duplicate article keys | **39** across **20** state laws |
| Active *salario mínimo* articles classified | **938** across **260** laws |
| Verified legislative proposals (`hygiene` + `alternatives`) | **25** (15 + 10) |
| Total Lean modules (`hand-written` + `per-law`) | **846** (22 + 824) |
| Axiom-audited theorems (`Audit.lean`) | **112** (standard axioms only) |

## Key Machine-Checked Monetary & Structural Figures

| Finding | Live URL | Verified Figure |
| --- | --- | --- |
| Subsidio al empleo 2026 cliff (`+$0.01` at `$11,492.66`) | [/#isr](https://radar-normativo.com.mx/#isr) | `$535.64` drop (`$601.03` dead zone) |
| LSS art. 36 IMSS cliff (`SMG + $0.01`) | [/#isr](https://radar-normativo.com.mx/#isr) | `$235.52` drop (`$271.87` dead zone; `$621.34` combined) |
| RESICO annual cliff (`+$0.01` at `$2,500,000.00`) | [/#resico](https://radar-normativo.com.mx/#resico) | `$12,499.99` drop (`$12,820.50` dead zone) |
| LSS art. 168 employer CEAV 2030 jump (`SMG + $0.01`, ZLFN) | [/#pensiones](https://radar-normativo.com.mx/#pensiones) | `+$961.36/mo` |
| CPEUM art. 54 coalition vs. party seats | [/#art54](https://radar-normativo.com.mx/#art54) | `334` seats vs. `310` cap (`+24`) |
| CFF art. 82 orphan sanctions (repealed `2013`) | [/#cff](https://radar-normativo.com.mx/#cff) | `2` fines still updated in RMF `2026` |

## Audited Lean 4 Theorems (112)

| # | Module | Theorem | Source |
| ---: | --- | --- | --- |
| 1 | `MxLaw.Basic` | `resolved_of_not_misplaced` | [MxLaw/Basic.lean#L255](MxLaw/Basic.lean#L255) |
| 2 | `MxLaw.Basic` | `all_refs_resolved_of_nil` | [MxLaw/Basic.lean#L265](MxLaw/Basic.lean#L265) |
| 3 | `MxLaw.Basic` | `absent_of_scanDups` | [MxLaw/Basic.lean#L345](MxLaw/Basic.lean#L345) |
| 4 | `MxLaw.Basic` | `duplicates_complete` | [MxLaw/Basic.lean#L357](MxLaw/Basic.lean#L357) |
| 5 | `MxLaw.Basic` | `keys_unique_of_scanDups_nil` | [MxLaw/Basic.lean#L376](MxLaw/Basic.lean#L376) |
| 6 | `MxLaw.Basic` | `isDuplicate_sound` | [MxLaw/Basic.lean#L391](MxLaw/Basic.lean#L391) |
| 7 | `MxLaw.Params` | `params_2026_ordering` | [MxLaw/Params.lean#L36](MxLaw/Params.lean#L36) |
| 8 | `MxLaw.Mutation` | `baseline_is_clean` | [MxLaw/Mutation.lean#L46](MxLaw/Mutation.lean#L46) |
| 9 | `MxLaw.Mutation` | `mutation_deleted_article_caught` | [MxLaw/Mutation.lean#L56](MxLaw/Mutation.lean#L56) |
| 10 | `MxLaw.Mutation` | `mutation_repealed_article_caught` | [MxLaw/Mutation.lean#L65](MxLaw/Mutation.lean#L65) |
| 11 | `MxLaw.Mutation` | `mutation_repealed_fraccion_caught` | [MxLaw/Mutation.lean#L73](MxLaw/Mutation.lean#L73) |
| 12 | `MxLaw.Mutation` | `mutation_missing_fraccion_caught` | [MxLaw/Mutation.lean#L81](MxLaw/Mutation.lean#L81) |
| 13 | `MxLaw.Mutation` | `mutation_apartado_b_missing_frac_caught` | [MxLaw/Mutation.lean#L90](MxLaw/Mutation.lean#L90) |
| 14 | `MxLaw.Mutation` | `mutation_duplicate_key_caught` | [MxLaw/Mutation.lean#L101](MxLaw/Mutation.lean#L101) |
| 15 | `MxLaw.Mutation` | `mutation_corrupted_trie_rejected` | [MxLaw/Mutation.lean#L113](MxLaw/Mutation.lean#L113) |
| 16 | `MxLaw.Mutation` | `mutation_bill_linter_rejects_unpatched_repeal` | [MxLaw/Mutation.lean#L119](MxLaw/Mutation.lean#L119) |
| 17 | `MxLaw.Jornada2027` | `constitutional_compatibility` | [MxLaw/Jornada2027.lean#L473](MxLaw/Jornada2027.lean#L473) |
| 18 | `MxLaw.Jornada2027` | `hours_conservation` | [MxLaw/Jornada2027.lean#L535](MxLaw/Jornada2027.lean#L535) |
| 19 | `MxLaw.Jornada2027` | `transition_convergence_2030_full` | [MxLaw/Jornada2027.lean#L685](MxLaw/Jornada2027.lean#L685) |
| 20 | `MxLaw.Jornada2027` | `art68_threshold_ambiguity_2027` | [MxLaw/Jornada2027.lean#L752](MxLaw/Jornada2027.lean#L752) |
| 21 | `MxLaw.IsrTarifas` | `brackets_cover_all_positive` | [MxLaw/IsrTarifas.lean#L183](MxLaw/IsrTarifas.lean#L183) |
| 22 | `MxLaw.IsrTarifas` | `subsidio_empleo_cliff_2026` | [MxLaw/IsrTarifas.lean#L921](MxLaw/IsrTarifas.lean#L921) |
| 23 | `MxLaw.IsrTarifas` | `dead_zone_theorem_2026` | [MxLaw/IsrTarifas.lean#L956](MxLaw/IsrTarifas.lean#L956) |
| 24 | `MxLaw.IsrTarifas` | `rmf_2026_b9_b10_micro_cliff` | [MxLaw/IsrTarifas.lean#L424](MxLaw/IsrTarifas.lean#L424) |
| 25 | `MxLaw.ImssNomina2026` | `lss_art36_smg_cliff_2026` | [MxLaw/ImssNomina2026.lean#L134](MxLaw/ImssNomina2026.lean#L134) |
| 26 | `MxLaw.ImssNomina2026` | `lss_art36_dead_zone_2026` | [MxLaw/ImssNomina2026.lean#L238](MxLaw/ImssNomina2026.lean#L238) |
| 27 | `MxLaw.ImssNomina2026` | `combined_subsidio_cliff_2026` | [MxLaw/ImssNomina2026.lean#L262](MxLaw/ImssNomina2026.lean#L262) |
| 28 | `MxLaw.ImssNomina2026` | `combined_subsidio_dead_zone_2026` | [MxLaw/ImssNomina2026.lean#L303](MxLaw/ImssNomina2026.lean#L303) |
| 29 | `MxLaw.Resico` | `resico_annual_four_cliffs` | [MxLaw/Resico.lean#L413](MxLaw/Resico.lean#L413) |
| 30 | `MxLaw.Resico` | `resico_annual_top_dead_zone` | [MxLaw/Resico.lean#L507](MxLaw/Resico.lean#L507) |
| 31 | `MxLaw.Resico` | `resico_2027_cap_expansion_savings` | [MxLaw/Resico.lean#L621](MxLaw/Resico.lean#L621) |
| 32 | `MxLaw.AguinaldoPtu2026` | `uma_drift_aguinaldo_2026` | [MxLaw/AguinaldoPtu2026.lean#L107](MxLaw/AguinaldoPtu2026.lean#L107) |
| 33 | `MxLaw.AguinaldoPtu2026` | `aguinaldo_taxable_for_all_above_smg` | [MxLaw/AguinaldoPtu2026.lean#L128](MxLaw/AguinaldoPtu2026.lean#L128) |
| 34 | `MxLaw.AguinaldoPtu2026` | `ptu_new_hire_vs_senior_divergence` | [MxLaw/AguinaldoPtu2026.lean#L246](MxLaw/AguinaldoPtu2026.lean#L246) |
| 35 | `MxLaw.LiquidacionLft` | `voluntary_resignation_15yr_cliff_general` | [MxLaw/LiquidacionLft.lean#L105](MxLaw/LiquidacionLft.lean#L105) |
| 36 | `MxLaw.LiquidacionLft` | `prima_antiguedad_general_exempt_vs_zlfn_taxable` | [MxLaw/LiquidacionLft.lean#L160](MxLaw/LiquidacionLft.lean#L160) |
| 37 | `MxLaw.LiquidacionLft` | `art48_backpay_cap_vs_uncapped` | [MxLaw/LiquidacionLft.lean#L192](MxLaw/LiquidacionLft.lean#L192) |
| 38 | `MxLaw.Art54Pluris` | `supermajority_exact_threshold` | [MxLaw/Art54Pluris.lean#L40](MxLaw/Art54Pluris.lean#L40) |
| 39 | `MxLaw.Art54Pluris` | `coalition_vs_party_supermajority_divergence` | [MxLaw/Art54Pluris.lean#L159](MxLaw/Art54Pluris.lean#L159) |
| 40 | `MxLaw.CffArt81_82` | `every_active_infraction_covered` | [MxLaw/CffArt81_82.lean#L204](MxLaw/CffArt81_82.lean#L204) |
| 41 | `MxLaw.CffArt81_82` | `exact_orphan_sanctions` | [MxLaw/CffArt81_82.lean#L215](MxLaw/CffArt81_82.lean#L215) |
| 42 | `MxLaw.CffArt81_82` | `rmf_cannot_fix_cff_orphans` | [MxLaw/CffArt81_82.lean#L252](MxLaw/CffArt81_82.lean#L252) |
| 43 | `MxLaw.PensionesLss2030` | `lss168_dead_bands_general_2026` | [MxLaw/PensionesLss2030.lean#L91](MxLaw/PensionesLss2030.lean#L91) |
| 44 | `MxLaw.PensionesLss2030` | `lss168_dead_bands_zlfn_2026` | [MxLaw/PensionesLss2030.lean#L117](MxLaw/PensionesLss2030.lean#L117) |
| 45 | `MxLaw.PensionesLss2030` | `lss168_smg_employer_cliff_2026_and_2030` | [MxLaw/PensionesLss2030.lean#L137](MxLaw/PensionesLss2030.lean#L137) |
| 46 | `MxLaw.PensionesLss2030` | `lisr151_deduction_cap_crossover_and_erosion` | [MxLaw/PensionesLss2030.lean#L184](MxLaw/PensionesLss2030.lean#L184) |
| 47 | `MxLaw.ErrorDeSaltoScjn` | `no_jump_error_iff_not_has_jump` | [MxLaw/ErrorDeSaltoScjn.lean#L80](MxLaw/ErrorDeSaltoScjn.lean#L80) |
| 48 | `MxLaw.ErrorDeSaltoScjn` | `subsidio_empleo_2026_has_jump_error` | [MxLaw/ErrorDeSaltoScjn.lean#L140](MxLaw/ErrorDeSaltoScjn.lean#L140) |
| 49 | `MxLaw.ErrorDeSaltoScjn` | `marginal_bracket_structure_prevents_jump_error` | [MxLaw/ErrorDeSaltoScjn.lean#L278](MxLaw/ErrorDeSaltoScjn.lean#L278) |
| 50 | `MxLaw.JurisprudenciaLaboral` | `art48_compound_overtakes_uncapped_at_month_118` | [MxLaw/JurisprudenciaLaboral.lean#L170](MxLaw/JurisprudenciaLaboral.lean#L170) |
| 51 | `MxLaw.JurisprudenciaLaboral` | `issste_2026_cap_divergence` | [MxLaw/JurisprudenciaLaboral.lean#L206](MxLaw/JurisprudenciaLaboral.lean#L206) |
| 52 | `MxLaw.BillLinter` | `lintBill_empty_is_clean` | [MxLaw/BillLinter.lean#L171](MxLaw/BillLinter.lean#L171) |
| 53 | `MxLaw.BillLinter` | `replay_dof_2024_09_15_cpeum_art95_caught` | [MxLaw/BillLinter.lean#L207](MxLaw/BillLinter.lean#L207) |
| 54 | `MxLaw.BillLinter` | `lint_aguinaldo_30d_tax_explosion` | [MxLaw/BillLinter.lean#L276](MxLaw/BillLinter.lean#L276) |
| 55 | `MxLaw.CpeumAuditoria` | `cpeum_complete_coverage_136` | [MxLaw/CpeumAuditoria.lean#L68](MxLaw/CpeumAuditoria.lean#L68) |
| 56 | `MxLaw.CpeumAuditoria` | `scjn_presidency_art94_vs_art97_contradiction` | [MxLaw/CpeumAuditoria.lean#L95](MxLaw/CpeumAuditoria.lean#L95) |
| 57 | `MxLaw.CpeumAuditoria` | `tdj_art100_pigeonhole_recusal_impossible` | [MxLaw/CpeumAuditoria.lean#L111](MxLaw/CpeumAuditoria.lean#L111) |
| 58 | `MxLaw.CpeumAuditoria` | `art74_iv_transition_budget_zero_days` | [MxLaw/CpeumAuditoria.lean#L149](MxLaw/CpeumAuditoria.lean#L149) |
| 59 | `MxLaw.AmparoAuditoria` | `amparo_audit_counts` | [MxLaw/AmparoAuditoria.lean#L44](MxLaw/AmparoAuditoria.lean#L44) |
| 60 | `MxLaw.AmparoAuditoria` | `extradition_art126_vs_art127_antinomy` | [MxLaw/AmparoAuditoria.lean#L63](MxLaw/AmparoAuditoria.lean#L63) |
| 61 | `MxLaw.AmparoAuditoria` | `art158_wrong_title_reference` | [MxLaw/AmparoAuditoria.lean#L85](MxLaw/AmparoAuditoria.lean#L85) |
| 62 | `MxLaw.CnppAuditoria` | `cnpp_audit_counts` | [MxLaw/CnppAuditoria.lean#L30](MxLaw/CnppAuditoria.lean#L30) |
| 63 | `MxLaw.CnppAuditoria` | `art476_hearing_windows_disjoint` | [MxLaw/CnppAuditoria.lean#L54](MxLaw/CnppAuditoria.lean#L54) |
| 64 | `MxLaw.CnppAuditoria` | `electronic_notification_art82_vs_art87_clash` | [MxLaw/CnppAuditoria.lean#L78](MxLaw/CnppAuditoria.lean#L78) |
| 65 | `MxLaw.CnppAuditoria` | `art239_art240_seizure_polarity_inversion` | [MxLaw/CnppAuditoria.lean#L127](MxLaw/CnppAuditoria.lean#L127) |
| 66 | `MxLaw.ParchesVerificados` | `parches_inventory` | [MxLaw/ParchesVerificados.lean#L82](MxLaw/ParchesVerificados.lean#L82) |
| 67 | `MxLaw.ParchesVerificados` | `subsidio_phaseout_eliminates_cliff` | [MxLaw/ParchesVerificados.lean#L417](MxLaw/ParchesVerificados.lean#L417) |
| 68 | `MxLaw.ParchesVerificados` | `lss_art36_phaseout_eliminates_cliff` | [MxLaw/ParchesVerificados.lean#L1113](MxLaw/ParchesVerificados.lean#L1113) |
| 69 | `MxLaw.ParchesVerificados` | `resico_marginal_eliminates_all_cliffs` | [MxLaw/ParchesVerificados.lean#L560](MxLaw/ParchesVerificados.lean#L560) |
| 70 | `MxLaw.ParchesVerificados` | `cpeum_art100_tdj_recusal_fix_iff` | [MxLaw/ParchesVerificados.lean#L717](MxLaw/ParchesVerificados.lean#L717) |
| 71 | `MxLaw.SalarioMinimoCascada` | `overtime_above_smg_always_taxable` | [MxLaw/SalarioMinimoCascada.lean#L111](MxLaw/SalarioMinimoCascada.lean#L111) |
| 72 | `MxLaw.SalarioMinimoCascada` | `overtime_cliff_general_9h_and_12h` | [MxLaw/SalarioMinimoCascada.lean#L123](MxLaw/SalarioMinimoCascada.lean#L123) |
| 73 | `MxLaw.SalarioMinimoCascada` | `overtime_cliff_zlfn_hits_5uma_cap_in_2030` | [MxLaw/SalarioMinimoCascada.lean#L141](MxLaw/SalarioMinimoCascada.lean#L141) |
| 74 | `MxLaw.SalarioMinimoCascada` | `fonacot_cap_doubles_above_smg` | [MxLaw/SalarioMinimoCascada.lean#L176](MxLaw/SalarioMinimoCascada.lean#L176) |
| 75 | `MxLaw.SalarioMinimoCascada` | `prevision_social_floor_prevents_cliff` | [MxLaw/SalarioMinimoCascada.lean#L226](MxLaw/SalarioMinimoCascada.lean#L226) |
| 76 | `MxLaw.SalarioMinimoCascada` | `prevision_social_uma_erosion_2026` | [MxLaw/SalarioMinimoCascada.lean#L239](MxLaw/SalarioMinimoCascada.lean#L239) |
| 77 | `MxLaw.SalarioMinimoCascada` | `workplace_death_indemnity_2026_general_vs_zlfn` | [MxLaw/SalarioMinimoCascada.lean#L269](MxLaw/SalarioMinimoCascada.lean#L269) |
| 78 | `MxLaw.SalarioMinimoCascada` | `smg_plus_one_cent_quadruple_shock_2026` | [MxLaw/SalarioMinimoCascada.lean#L348](MxLaw/SalarioMinimoCascada.lean#L348) |
| 79 | `MxLaw.RetiroAfore2026` | `transitorio_cuarto_ramp_2021_2031` | [MxLaw/RetiroAfore2026.lean#L106](MxLaw/RetiroAfore2026.lean#L106) |
| 80 | `MxLaw.RetiroAfore2026` | `one_week_cliff` | [MxLaw/RetiroAfore2026.lean#L124](MxLaw/RetiroAfore2026.lean#L124) |
| 81 | `MxLaw.RetiroAfore2026` | `january_first_trap` | [MxLaw/RetiroAfore2026.lean#L142](MxLaw/RetiroAfore2026.lean#L142) |
| 82 | `MxLaw.RetiroAfore2026` | `art170_matrix_closed_form` | [MxLaw/RetiroAfore2026.lean#L250](MxLaw/RetiroAfore2026.lean#L250) |
| 83 | `MxLaw.RetiroAfore2026` | `cliff_2026_874_vs_875` | [MxLaw/RetiroAfore2026.lean#L268](MxLaw/RetiroAfore2026.lean#L268) |
| 84 | `MxLaw.RetiroAfore2026` | `waiting_penalty_during_ramp` | [MxLaw/RetiroAfore2026.lean#L332](MxLaw/RetiroAfore2026.lean#L332) |
| 85 | `MxLaw.RetiroAfore2026` | `five_year_wait_2026_vs_2031` | [MxLaw/RetiroAfore2026.lean#L366](MxLaw/RetiroAfore2026.lean#L366) |
| 86 | `MxLaw.RetiroAfore2026` | `wage_row_cliffs` | [MxLaw/RetiroAfore2026.lean#L410](MxLaw/RetiroAfore2026.lean#L410) |
| 87 | `MxLaw.RetiroAfore2026` | `art170_first_row_empty_2026` | [MxLaw/RetiroAfore2026.lean#L426](MxLaw/RetiroAfore2026.lean#L426) |
| 88 | `MxLaw.RetiroAfore2026` | `art170_uncovered_band_2026` | [MxLaw/RetiroAfore2026.lean#L448](MxLaw/RetiroAfore2026.lean#L448) |
| 89 | `MxLaw.RetiroAfore2026` | `art158_early_retirement_band` | [MxLaw/RetiroAfore2026.lean#L504](MxLaw/RetiroAfore2026.lean#L504) |
| 90 | `MxLaw.RetiroAfore2026` | `ley73_ley97_week_gap_at_65` | [MxLaw/RetiroAfore2026.lean#L560](MxLaw/RetiroAfore2026.lean#L560) |
| 91 | `MxLaw.RetiroAfore2026` | `bienestar_complement_flattens_matrix` | [MxLaw/RetiroAfore2026.lean#L593](MxLaw/RetiroAfore2026.lean#L593) |
| 92 | `MxLaw.RetiroAfore2026` | `cuota_social_dead_rows_2026` | [MxLaw/RetiroAfore2026.lean#L664](MxLaw/RetiroAfore2026.lean#L664) |
| 93 | `MxLaw.CondominioMexico` | `coverage_complete` | [MxLaw/CondominioMexico.lean#L175](MxLaw/CondominioMexico.lean#L175) |
| 94 | `MxLaw.CondominioMexico` | `last_call_single_vote_binds` | [MxLaw/CondominioMexico.lean#L192](MxLaw/CondominioMexico.lean#L192) |
| 95 | `MxLaw.CondominioMexico` | `last_call_collapse_26_of_29` | [MxLaw/CondominioMexico.lean#L200](MxLaw/CondominioMexico.lean#L200) |
| 96 | `MxLaw.CondominioMexico` | `edomex_puebla_valid_but_powerless` | [MxLaw/CondominioMexico.lean#L213](MxLaw/CondominioMexico.lean#L213) |
| 97 | `MxLaw.CondominioMexico` | `slp_only_floor_on_last_call` | [MxLaw/CondominioMexico.lean#L223](MxLaw/CondominioMexico.lean#L223) |
| 98 | `MxLaw.CondominioMexico` | `quorum_ladder_never_rises` | [MxLaw/CondominioMexico.lean#L231](MxLaw/CondominioMexico.lean#L231) |
| 99 | `MxLaw.CondominioMexico` | `veracruz_second_call_17_percent_binds` | [MxLaw/CondominioMexico.lean#L250](MxLaw/CondominioMexico.lean#L250) |
| 100 | `MxLaw.CondominioMexico` | `first_call_boycott_map` | [MxLaw/CondominioMexico.lean#L269](MxLaw/CondominioMexico.lean#L269) |
| 101 | `MxLaw.CondominioMexico` | `extraordinary_permanent_deadlock` | [MxLaw/CondominioMexico.lean#L291](MxLaw/CondominioMexico.lean#L291) |
| 102 | `MxLaw.CondominioMexico` | `delinquency_lock_by_state` | [MxLaw/CondominioMexico.lean#L434](MxLaw/CondominioMexico.lean#L434) |
| 103 | `MxLaw.CondominioMexico` | `forced_sale_enforcement_paradox` | [MxLaw/CondominioMexico.lean#L454](MxLaw/CondominioMexico.lean#L454) |
| 104 | `MxLaw.CondominioMexico` | `rescaled_base_never_locks` | [MxLaw/CondominioMexico.lean#L463](MxLaw/CondominioMexico.lean#L463) |
| 105 | `MxLaw.CondominioMexico` | `chiapas_rescaled_concentration` | [MxLaw/CondominioMexico.lean#L470](MxLaw/CondominioMexico.lean#L470) |
| 106 | `MxLaw.CondominioMexico` | `nl_vote_without_quorum_paradox` | [MxLaw/CondominioMexico.lean#L484](MxLaw/CondominioMexico.lean#L484) |
| 107 | `MxLaw.CondominioMexico` | `nl_delinquents_hold_deed_veto` | [MxLaw/CondominioMexico.lean#L493](MxLaw/CondominioMexico.lean#L493) |
| 108 | `MxLaw.CondominioMexico` | `attendance_cliff_not_monotone` | [MxLaw/CondominioMexico.lean#L600](MxLaw/CondominioMexico.lean#L600) |
| 109 | `MxLaw.CondominioMexico` | `bcs_art32_vs_32bis_conflict` | [MxLaw/CondominioMexico.lean#L607](MxLaw/CondominioMexico.lean#L607) |
| 110 | `MxLaw.CondominioMexico` | `same_building_different_outcomes` | [MxLaw/CondominioMexico.lean#L624](MxLaw/CondominioMexico.lean#L624) |
| 111 | `MxLaw.CondominioMexico` | `same_law_threshold_conflict` | [MxLaw/CondominioMexico.lean#L688](MxLaw/CondominioMexico.lean#L688) |
| 112 | `MxLaw.CondominioMexico` | `slp_fine_unit_conflict` | [MxLaw/CondominioMexico.lean#L869](MxLaw/CondominioMexico.lean#L869) |

> **Not legal advice:** Nothing in this repository constitutes legal, tax, labor, or compliance advice, nor an official determination of *vigencia*.
