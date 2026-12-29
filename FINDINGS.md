# Findings Summary (`lean-mexican-law`)

> **Interactive platform & live law reader:** [https://radar-normativo.com.mx](https://radar-normativo.com.mx/)
> **Audit cutoff:** `2026-12-11` · **Lean toolchain:** `v4.36.0` · **Pinned corpus commit:** `0740098c9684`

Generated deterministically from [site/site-data.json](site/site-data.json) by `tools/build_pages_redirect.py`.

## Corpus & Verification Totals

| Metric | Count |
| --- | ---: |
| Statutes compiled in Lean (`federal` + `estatal`) | **824** (475 + 349) |
| Articles (`units_with_hierarchy`) | **261,220** (259,819) |
| Transitorios | **42,912** |
| Kernel-verified citations (`intra` + `cross`) | **65,235** (52,017 + 13,218) |
| Fraction references checked | **12,725** |
| Confirmed structural findings (`families` / `cards`) | **244** (114 / 101) |
| Active articles citing 16 abrogated federal laws | **520** across **186** laws |
| Confirmed gazette duplicate article keys | **39** across **20** state laws |
| Active *salario mínimo* articles classified | **938** across **260** laws |
| Verified legislative proposals (`hygiene` + `alternatives`) | **25** (14 + 11) |
| Total Lean modules (`hand-written` + `per-law`) | **854** (30 + 824) |
| Axiom-audited theorems (`Audit.lean`) | **202** (standard axioms only) |

## Key Machine-Checked Monetary & Structural Figures

| Finding | Live URL | Verified Figure |
| --- | --- | --- |
| Subsidio al empleo 2026 cliff (`+$0.01` at `$11,492.66`) | [/#isr](https://radar-normativo.com.mx/#isr) | `$535.64` drop (`$601.03` dead zone) |
| LSS art. 36 IMSS cliff (`SMG + $0.01`) | [/#isr](https://radar-normativo.com.mx/#isr) | `$235.52` drop (`$271.87` dead zone; `$621.34` combined) |
| RESICO annual cliff (`+$0.01` at `$2,500,000.00`) | [/#resico](https://radar-normativo.com.mx/#resico) | `$12,499.99` drop (`$12,820.50` dead zone) |
| LSS art. 168 employer CEAV 2030 jump (`SMG + $0.01`, ZLFN) | [/#pensiones](https://radar-normativo.com.mx/#pensiones) | `+$961.36/mo` |
| CPEUM art. 54 coalition vs. party seats | [/#art54](https://radar-normativo.com.mx/#art54) | `334` seats vs. `310` cap (`+24`) |
| CFF art. 82 orphan sanctions (repealed `2013`) | [/#cff](https://radar-normativo.com.mx/#cff) | `2` fines still updated in RMF `2026` |

## Audited Lean Theorems (202)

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
| 29 | `MxLaw.ImssNomina2026` | `combined_smg_art36_art96_cliff_2026` | [MxLaw/ImssNomina2026.lean#L382](MxLaw/ImssNomina2026.lean#L382) |
| 30 | `MxLaw.ImssNomina2026` | `combined_smg_art36_art96_dead_zone_2026` | [MxLaw/ImssNomina2026.lean#L394](MxLaw/ImssNomina2026.lean#L394) |
| 31 | `MxLaw.ImssNomina2026` | `combined_zlfn_art36_art96_cliff_2026` | [MxLaw/ImssNomina2026.lean#L529](MxLaw/ImssNomina2026.lean#L529) |
| 32 | `MxLaw.ImssNomina2026` | `combined_zlfn_art36_art96_dead_zone_2026` | [MxLaw/ImssNomina2026.lean#L542](MxLaw/ImssNomina2026.lean#L542) |
| 33 | `MxLaw.Resico` | `resico_annual_four_cliffs` | [MxLaw/Resico.lean#L413](MxLaw/Resico.lean#L413) |
| 34 | `MxLaw.Resico` | `resico_annual_top_dead_zone` | [MxLaw/Resico.lean#L507](MxLaw/Resico.lean#L507) |
| 35 | `MxLaw.Resico` | `resico_2027_cap_expansion_savings` | [MxLaw/Resico.lean#L621](MxLaw/Resico.lean#L621) |
| 36 | `MxLaw.AguinaldoPtu2026` | `uma_drift_aguinaldo_2026` | [MxLaw/AguinaldoPtu2026.lean#L107](MxLaw/AguinaldoPtu2026.lean#L107) |
| 37 | `MxLaw.AguinaldoPtu2026` | `aguinaldo_taxable_for_all_above_smg` | [MxLaw/AguinaldoPtu2026.lean#L128](MxLaw/AguinaldoPtu2026.lean#L128) |
| 38 | `MxLaw.AguinaldoPtu2026` | `ptu_new_hire_vs_senior_divergence` | [MxLaw/AguinaldoPtu2026.lean#L246](MxLaw/AguinaldoPtu2026.lean#L246) |
| 39 | `MxLaw.LiquidacionLft` | `voluntary_resignation_15yr_cliff_general` | [MxLaw/LiquidacionLft.lean#L108](MxLaw/LiquidacionLft.lean#L108) |
| 40 | `MxLaw.LiquidacionLft` | `prima_antiguedad_general_exempt_vs_zlfn_taxable` | [MxLaw/LiquidacionLft.lean#L165](MxLaw/LiquidacionLft.lean#L165) |
| 41 | `MxLaw.LiquidacionLft` | `art48_backpay_cap_vs_uncapped` | [MxLaw/LiquidacionLft.lean#L197](MxLaw/LiquidacionLft.lean#L197) |
| 42 | `MxLaw.LiquidacionLft` | `rescision_imputable_patron_exceeds_voluntary_under_15` | [MxLaw/LiquidacionLft.lean#L264](MxLaw/LiquidacionLft.lean#L264) |
| 43 | `MxLaw.Art54Pluris` | `supermajority_exact_threshold` | [MxLaw/Art54Pluris.lean#L40](MxLaw/Art54Pluris.lean#L40) |
| 44 | `MxLaw.Art54Pluris` | `coalition_vs_party_supermajority_divergence` | [MxLaw/Art54Pluris.lean#L159](MxLaw/Art54Pluris.lean#L159) |
| 45 | `MxLaw.CffArt81_82` | `every_active_infraction_covered` | [MxLaw/CffArt81_82.lean#L204](MxLaw/CffArt81_82.lean#L204) |
| 46 | `MxLaw.CffArt81_82` | `exact_orphan_sanctions` | [MxLaw/CffArt81_82.lean#L215](MxLaw/CffArt81_82.lean#L215) |
| 47 | `MxLaw.CffArt81_82` | `rmf_cannot_fix_cff_orphans` | [MxLaw/CffArt81_82.lean#L252](MxLaw/CffArt81_82.lean#L252) |
| 48 | `MxLaw.PensionesLss2030` | `lss168_dead_bands_general_2026` | [MxLaw/PensionesLss2030.lean#L91](MxLaw/PensionesLss2030.lean#L91) |
| 49 | `MxLaw.PensionesLss2030` | `lss168_dead_bands_zlfn_2026` | [MxLaw/PensionesLss2030.lean#L117](MxLaw/PensionesLss2030.lean#L117) |
| 50 | `MxLaw.PensionesLss2030` | `lss168_smg_employer_cliff_2026_and_2030` | [MxLaw/PensionesLss2030.lean#L137](MxLaw/PensionesLss2030.lean#L137) |
| 51 | `MxLaw.PensionesLss2030` | `lisr151_deduction_cap_crossover_and_erosion` | [MxLaw/PensionesLss2030.lean#L184](MxLaw/PensionesLss2030.lean#L184) |
| 52 | `MxLaw.ErrorDeSaltoScjn` | `no_jump_error_iff_not_has_jump` | [MxLaw/ErrorDeSaltoScjn.lean#L80](MxLaw/ErrorDeSaltoScjn.lean#L80) |
| 53 | `MxLaw.ErrorDeSaltoScjn` | `subsidio_empleo_2026_has_jump_error` | [MxLaw/ErrorDeSaltoScjn.lean#L140](MxLaw/ErrorDeSaltoScjn.lean#L140) |
| 54 | `MxLaw.ErrorDeSaltoScjn` | `marginal_bracket_structure_prevents_jump_error` | [MxLaw/ErrorDeSaltoScjn.lean#L278](MxLaw/ErrorDeSaltoScjn.lean#L278) |
| 55 | `MxLaw.JurisprudenciaLaboral` | `art48_compound_overtakes_uncapped_at_month_118` | [MxLaw/JurisprudenciaLaboral.lean#L170](MxLaw/JurisprudenciaLaboral.lean#L170) |
| 56 | `MxLaw.JurisprudenciaLaboral` | `issste_2026_cap_divergence` | [MxLaw/JurisprudenciaLaboral.lean#L206](MxLaw/JurisprudenciaLaboral.lean#L206) |
| 57 | `MxLaw.BillLinter` | `lintBill_empty_is_clean` | [MxLaw/BillLinter.lean#L171](MxLaw/BillLinter.lean#L171) |
| 58 | `MxLaw.BillLinter` | `replay_dof_2024_09_15_cpeum_art95_caught` | [MxLaw/BillLinter.lean#L207](MxLaw/BillLinter.lean#L207) |
| 59 | `MxLaw.BillLinter` | `lint_aguinaldo_30d_tax_explosion` | [MxLaw/BillLinter.lean#L276](MxLaw/BillLinter.lean#L276) |
| 60 | `MxLaw.CpeumAuditoria` | `cpeum_complete_coverage_136` | [MxLaw/CpeumAuditoria.lean#L68](MxLaw/CpeumAuditoria.lean#L68) |
| 61 | `MxLaw.CpeumAuditoria` | `scjn_presidency_art94_vs_art97_contradiction` | [MxLaw/CpeumAuditoria.lean#L95](MxLaw/CpeumAuditoria.lean#L95) |
| 62 | `MxLaw.CpeumAuditoria` | `tdj_art100_pigeonhole_recusal_impossible` | [MxLaw/CpeumAuditoria.lean#L111](MxLaw/CpeumAuditoria.lean#L111) |
| 63 | `MxLaw.CpeumAuditoria` | `art74_iv_transition_budget_zero_days` | [MxLaw/CpeumAuditoria.lean#L149](MxLaw/CpeumAuditoria.lean#L149) |
| 64 | `MxLaw.AmparoAuditoria` | `amparo_audit_counts` | [MxLaw/AmparoAuditoria.lean#L47](MxLaw/AmparoAuditoria.lean#L47) |
| 65 | `MxLaw.AmparoAuditoria` | `extradition_art126_vs_art127_antinomy` | [MxLaw/AmparoAuditoria.lean#L66](MxLaw/AmparoAuditoria.lean#L66) |
| 66 | `MxLaw.AmparoAuditoria` | `art158_wrong_title_reference` | [MxLaw/AmparoAuditoria.lean#L90](MxLaw/AmparoAuditoria.lean#L90) |
| 67 | `MxLaw.CnppAuditoria` | `cnpp_audit_counts` | [MxLaw/CnppAuditoria.lean#L30](MxLaw/CnppAuditoria.lean#L30) |
| 68 | `MxLaw.CnppAuditoria` | `art476_hearing_windows_disjoint` | [MxLaw/CnppAuditoria.lean#L54](MxLaw/CnppAuditoria.lean#L54) |
| 69 | `MxLaw.CnppAuditoria` | `electronic_notification_art82_vs_art87_clash` | [MxLaw/CnppAuditoria.lean#L78](MxLaw/CnppAuditoria.lean#L78) |
| 70 | `MxLaw.CnppAuditoria` | `art239_art240_seizure_polarity_inversion` | [MxLaw/CnppAuditoria.lean#L127](MxLaw/CnppAuditoria.lean#L127) |
| 71 | `MxLaw.ParchesVerificados` | `parches_inventory` | [MxLaw/ParchesVerificados.lean#L82](MxLaw/ParchesVerificados.lean#L82) |
| 72 | `MxLaw.ParchesVerificados` | `subsidio_phaseout_eliminates_cliff` | [MxLaw/ParchesVerificados.lean#L417](MxLaw/ParchesVerificados.lean#L417) |
| 73 | `MxLaw.ParchesVerificados` | `lss_art36_phaseout_eliminates_cliff` | [MxLaw/ParchesVerificados.lean#L1113](MxLaw/ParchesVerificados.lean#L1113) |
| 74 | `MxLaw.ParchesVerificados` | `partial_two_cliff_patch_still_fails_at_smg` | [MxLaw/ParchesVerificados.lean#L1243](MxLaw/ParchesVerificados.lean#L1243) |
| 75 | `MxLaw.ParchesVerificados` | `three_cliff_phaseout_zero_losers_and_emtr_bound_2026` | [MxLaw/ParchesVerificados.lean#L1477](MxLaw/ParchesVerificados.lean#L1477) |
| 76 | `MxLaw.ParchesVerificados` | `zlfn_phaseout_zero_losers_and_emtr_bound_2026` | [MxLaw/ParchesVerificados.lean#L1765](MxLaw/ParchesVerificados.lean#L1765) |
| 77 | `MxLaw.ParchesVerificados` | `self_indexing_decree_and_art36_for_any_smg` | [MxLaw/ParchesVerificados.lean#L1874](MxLaw/ParchesVerificados.lean#L1874) |
| 78 | `MxLaw.ParchesVerificados` | `resico_marginal_eliminates_all_cliffs` | [MxLaw/ParchesVerificados.lean#L560](MxLaw/ParchesVerificados.lean#L560) |
| 79 | `MxLaw.ParchesVerificados` | `cpeum_art100_tdj_recusal_fix_iff` | [MxLaw/ParchesVerificados.lean#L717](MxLaw/ParchesVerificados.lean#L717) |
| 80 | `MxLaw.SalarioMinimoCascada` | `overtime_above_smg_always_taxable` | [MxLaw/SalarioMinimoCascada.lean#L111](MxLaw/SalarioMinimoCascada.lean#L111) |
| 81 | `MxLaw.SalarioMinimoCascada` | `overtime_cliff_general_9h_and_12h` | [MxLaw/SalarioMinimoCascada.lean#L123](MxLaw/SalarioMinimoCascada.lean#L123) |
| 82 | `MxLaw.SalarioMinimoCascada` | `overtime_cliff_zlfn_hits_5uma_cap_in_2030` | [MxLaw/SalarioMinimoCascada.lean#L141](MxLaw/SalarioMinimoCascada.lean#L141) |
| 83 | `MxLaw.SalarioMinimoCascada` | `fonacot_cap_doubles_above_smg` | [MxLaw/SalarioMinimoCascada.lean#L176](MxLaw/SalarioMinimoCascada.lean#L176) |
| 84 | `MxLaw.SalarioMinimoCascada` | `prevision_social_floor_prevents_cliff` | [MxLaw/SalarioMinimoCascada.lean#L226](MxLaw/SalarioMinimoCascada.lean#L226) |
| 85 | `MxLaw.SalarioMinimoCascada` | `prevision_social_uma_erosion_2026` | [MxLaw/SalarioMinimoCascada.lean#L239](MxLaw/SalarioMinimoCascada.lean#L239) |
| 86 | `MxLaw.SalarioMinimoCascada` | `workplace_death_indemnity_2026_general_vs_zlfn` | [MxLaw/SalarioMinimoCascada.lean#L269](MxLaw/SalarioMinimoCascada.lean#L269) |
| 87 | `MxLaw.SalarioMinimoCascada` | `smg_plus_one_cent_quadruple_shock_2026` | [MxLaw/SalarioMinimoCascada.lean#L348](MxLaw/SalarioMinimoCascada.lean#L348) |
| 88 | `MxLaw.RetiroAfore2026` | `transitorio_cuarto_ramp_2021_2031` | [MxLaw/RetiroAfore2026.lean#L106](MxLaw/RetiroAfore2026.lean#L106) |
| 89 | `MxLaw.RetiroAfore2026` | `one_week_cliff` | [MxLaw/RetiroAfore2026.lean#L124](MxLaw/RetiroAfore2026.lean#L124) |
| 90 | `MxLaw.RetiroAfore2026` | `january_first_trap` | [MxLaw/RetiroAfore2026.lean#L142](MxLaw/RetiroAfore2026.lean#L142) |
| 91 | `MxLaw.RetiroAfore2026` | `art170_matrix_closed_form` | [MxLaw/RetiroAfore2026.lean#L250](MxLaw/RetiroAfore2026.lean#L250) |
| 92 | `MxLaw.RetiroAfore2026` | `cliff_2026_874_vs_875` | [MxLaw/RetiroAfore2026.lean#L268](MxLaw/RetiroAfore2026.lean#L268) |
| 93 | `MxLaw.RetiroAfore2026` | `waiting_penalty_during_ramp` | [MxLaw/RetiroAfore2026.lean#L332](MxLaw/RetiroAfore2026.lean#L332) |
| 94 | `MxLaw.RetiroAfore2026` | `five_year_wait_2026_vs_2031` | [MxLaw/RetiroAfore2026.lean#L366](MxLaw/RetiroAfore2026.lean#L366) |
| 95 | `MxLaw.RetiroAfore2026` | `wage_row_cliffs` | [MxLaw/RetiroAfore2026.lean#L410](MxLaw/RetiroAfore2026.lean#L410) |
| 96 | `MxLaw.RetiroAfore2026` | `art170_first_row_empty_2026` | [MxLaw/RetiroAfore2026.lean#L426](MxLaw/RetiroAfore2026.lean#L426) |
| 97 | `MxLaw.RetiroAfore2026` | `art170_uncovered_band_2026` | [MxLaw/RetiroAfore2026.lean#L448](MxLaw/RetiroAfore2026.lean#L448) |
| 98 | `MxLaw.RetiroAfore2026` | `art158_early_retirement_band` | [MxLaw/RetiroAfore2026.lean#L504](MxLaw/RetiroAfore2026.lean#L504) |
| 99 | `MxLaw.RetiroAfore2026` | `ley73_ley97_week_gap_at_65` | [MxLaw/RetiroAfore2026.lean#L560](MxLaw/RetiroAfore2026.lean#L560) |
| 100 | `MxLaw.RetiroAfore2026` | `bienestar_complement_flattens_matrix` | [MxLaw/RetiroAfore2026.lean#L593](MxLaw/RetiroAfore2026.lean#L593) |
| 101 | `MxLaw.RetiroAfore2026` | `cuota_social_dead_rows_2026` | [MxLaw/RetiroAfore2026.lean#L664](MxLaw/RetiroAfore2026.lean#L664) |
| 102 | `MxLaw.CondominioMexico` | `coverage_complete` | [MxLaw/CondominioMexico.lean#L175](MxLaw/CondominioMexico.lean#L175) |
| 103 | `MxLaw.CondominioMexico` | `last_call_single_vote_binds` | [MxLaw/CondominioMexico.lean#L192](MxLaw/CondominioMexico.lean#L192) |
| 104 | `MxLaw.CondominioMexico` | `last_call_collapse_26_of_29` | [MxLaw/CondominioMexico.lean#L200](MxLaw/CondominioMexico.lean#L200) |
| 105 | `MxLaw.CondominioMexico` | `edomex_puebla_valid_but_powerless` | [MxLaw/CondominioMexico.lean#L213](MxLaw/CondominioMexico.lean#L213) |
| 106 | `MxLaw.CondominioMexico` | `slp_only_floor_on_last_call` | [MxLaw/CondominioMexico.lean#L223](MxLaw/CondominioMexico.lean#L223) |
| 107 | `MxLaw.CondominioMexico` | `quorum_ladder_never_rises` | [MxLaw/CondominioMexico.lean#L231](MxLaw/CondominioMexico.lean#L231) |
| 108 | `MxLaw.CondominioMexico` | `veracruz_second_call_17_percent_binds` | [MxLaw/CondominioMexico.lean#L250](MxLaw/CondominioMexico.lean#L250) |
| 109 | `MxLaw.CondominioMexico` | `first_call_boycott_map` | [MxLaw/CondominioMexico.lean#L269](MxLaw/CondominioMexico.lean#L269) |
| 110 | `MxLaw.CondominioMexico` | `extraordinary_permanent_deadlock` | [MxLaw/CondominioMexico.lean#L291](MxLaw/CondominioMexico.lean#L291) |
| 111 | `MxLaw.CondominioMexico` | `delinquency_lock_by_state` | [MxLaw/CondominioMexico.lean#L434](MxLaw/CondominioMexico.lean#L434) |
| 112 | `MxLaw.CondominioMexico` | `forced_sale_enforcement_paradox` | [MxLaw/CondominioMexico.lean#L454](MxLaw/CondominioMexico.lean#L454) |
| 113 | `MxLaw.CondominioMexico` | `rescaled_base_never_locks` | [MxLaw/CondominioMexico.lean#L463](MxLaw/CondominioMexico.lean#L463) |
| 114 | `MxLaw.CondominioMexico` | `chiapas_rescaled_concentration` | [MxLaw/CondominioMexico.lean#L470](MxLaw/CondominioMexico.lean#L470) |
| 115 | `MxLaw.CondominioMexico` | `nl_vote_without_quorum_paradox` | [MxLaw/CondominioMexico.lean#L484](MxLaw/CondominioMexico.lean#L484) |
| 116 | `MxLaw.CondominioMexico` | `nl_delinquents_hold_deed_veto` | [MxLaw/CondominioMexico.lean#L493](MxLaw/CondominioMexico.lean#L493) |
| 117 | `MxLaw.CondominioMexico` | `attendance_cliff_not_monotone` | [MxLaw/CondominioMexico.lean#L600](MxLaw/CondominioMexico.lean#L600) |
| 118 | `MxLaw.CondominioMexico` | `bcs_art32_vs_32bis_conflict` | [MxLaw/CondominioMexico.lean#L607](MxLaw/CondominioMexico.lean#L607) |
| 119 | `MxLaw.CondominioMexico` | `same_building_different_outcomes` | [MxLaw/CondominioMexico.lean#L624](MxLaw/CondominioMexico.lean#L624) |
| 120 | `MxLaw.CondominioMexico` | `same_law_threshold_conflict` | [MxLaw/CondominioMexico.lean#L688](MxLaw/CondominioMexico.lean#L688) |
| 121 | `MxLaw.CondominioMexico` | `slp_fine_unit_conflict` | [MxLaw/CondominioMexico.lean#L869](MxLaw/CondominioMexico.lean#L869) |
| 122 | `MxLaw.OptimoSalarial` | `envelope_feasible` | [MxLaw/OptimoSalarial.lean#L82](MxLaw/OptimoSalarial.lean#L82) |
| 123 | `MxLaw.OptimoSalarial` | `envelope_pointwise_optimal` | [MxLaw/OptimoSalarial.lean#L176](MxLaw/OptimoSalarial.lean#L176) |
| 124 | `MxLaw.OptimoSalarial` | `envelope_minimizes_total_cost_for_any_distribution` | [MxLaw/OptimoSalarial.lean#L207](MxLaw/OptimoSalarial.lean#L207) |
| 125 | `MxLaw.OptimoSalarial` | `payroll_reform_trilemma` | [MxLaw/OptimoSalarial.lean#L250](MxLaw/OptimoSalarial.lean#L250) |
| 126 | `MxLaw.OptimoSalarial` | `four_account_accounting_identity` | [MxLaw/OptimoSalarial.lean#L292](MxLaw/OptimoSalarial.lean#L292) |
| 127 | `MxLaw.OptimoSalarial` | `two_instrument_exact_realization` | [MxLaw/OptimoSalarial.lean#L305](MxLaw/OptimoSalarial.lean#L305) |
| 128 | `MxLaw.OptimoSalarial` | `mexico_2026_general_optimal_for_any_emtr_ge_38` | [MxLaw/OptimoSalarial.lean#L474](MxLaw/OptimoSalarial.lean#L474) |
| 129 | `MxLaw.OptimoSalarial` | `mexico_2026_zlfn_optimal_for_any_emtr_ge_38` | [MxLaw/OptimoSalarial.lean#L513](MxLaw/OptimoSalarial.lean#L513) |
| 130 | `MxLaw.OptimoSalarial` | `mexico_2026_optimal_catchup_brackets` | [MxLaw/OptimoSalarial.lean#L544](MxLaw/OptimoSalarial.lean#L544) |
| 131 | `MxLaw.OptimoSalarial` | `eternal_two_slope_closed_form_optimality` | [MxLaw/OptimoSalarial.lean#L576](MxLaw/OptimoSalarial.lean#L576) |
| 132 | `MxLaw.ScjnInvalidaciones` | `scjn_invalidation_overrides_printed_text` | [MxLaw/ScjnInvalidaciones.lean#L233](MxLaw/ScjnInvalidaciones.lean#L233) |
| 133 | `MxLaw.ScjnInvalidaciones` | `full_article_invalidation_taints_all_citations` | [MxLaw/ScjnInvalidaciones.lean#L243](MxLaw/ScjnInvalidaciones.lean#L243) |
| 134 | `MxLaw.ScjnInvalidaciones` | `partial_invalidation_needs_subarticle_disambiguation` | [MxLaw/ScjnInvalidaciones.lean#L254](MxLaw/ScjnInvalidaciones.lean#L254) |
| 135 | `MxLaw.ScjnInvalidaciones` | `scjn_audit_partition_consistent` | [MxLaw/ScjnInvalidaciones.lean#L266](MxLaw/ScjnInvalidaciones.lean#L266) |
| 136 | `MxLaw.ScjnInvalidaciones` | `high_severity_registry_exact_counts` | [MxLaw/ScjnInvalidaciones.lean#L279](MxLaw/ScjnInvalidaciones.lean#L279) |
| 137 | `MxLaw.ScjnInvalidaciones` | `federal_landmarks_still_active_in_generated_corpus` | [MxLaw/ScjnInvalidaciones.lean#L296](MxLaw/ScjnInvalidaciones.lean#L296) |
| 138 | `MxLaw.ReglamentosBrechas` | `chained_downstream_clock_shifts_by_delay` | [MxLaw/ReglamentosBrechas.lean#L281](MxLaw/ReglamentosBrechas.lean#L281) |
| 139 | `MxLaw.ReglamentosBrechas` | `expired_continuation_calendar_mandate_leaves_transition` | [MxLaw/ReglamentosBrechas.lean#L292](MxLaw/ReglamentosBrechas.lean#L292) |
| 140 | `MxLaw.ReglamentosBrechas` | `reglamentos_corpus_partition_exact` | [MxLaw/ReglamentosBrechas.lean#L312](MxLaw/ReglamentosBrechas.lean#L312) |
| 141 | `MxLaw.ReglamentosBrechas` | `corpus_certified_orphans_exact_counts` | [MxLaw/ReglamentosBrechas.lean#L331](MxLaw/ReglamentosBrechas.lean#L331) |
| 142 | `MxLaw.ReglamentosBrechas` | `mandated_reglamentos_deadlines_and_chains` | [MxLaw/ReglamentosBrechas.lean#L357](MxLaw/ReglamentosBrechas.lean#L357) |
| 143 | `MxLaw.ReglamentosBrechas` | `orphaned_reglamentos_anchored_in_generated_corpus` | [MxLaw/ReglamentosBrechas.lean#L372](MxLaw/ReglamentosBrechas.lean#L372) |
| 144 | `MxLaw.ImpuestosCarbono` | `tamaulipas_25000t_whole_base_cliff_2026` | [MxLaw/ImpuestosCarbono.lean#L266](MxLaw/ImpuestosCarbono.lean#L266) |
| 145 | `MxLaw.ImpuestosCarbono` | `morelos_sce_regressive_inversion_and_cliffs_2026` | [MxLaw/ImpuestosCarbono.lean#L281](MxLaw/ImpuestosCarbono.lean#L281) |
| 146 | `MxLaw.ImpuestosCarbono` | `cdmx_edomex_monthly_cliff_vs_guanajuato_marginal` | [MxLaw/ImpuestosCarbono.lean#L300](MxLaw/ImpuestosCarbono.lean#L300) |
| 147 | `MxLaw.ImpuestosCarbono` | `gwp_cross_state_inversion_ch4_vs_n2o` | [MxLaw/ImpuestosCarbono.lean#L326](MxLaw/ImpuestosCarbono.lean#L326) |
| 148 | `MxLaw.ImpuestosCarbono` | `carbon_tax_atlas_partition_and_spread_2026` | [MxLaw/ImpuestosCarbono.lean#L341](MxLaw/ImpuestosCarbono.lean#L341) |
| 149 | `MxLaw.ImpuestosCarbono` | `carbon_tax_statutes_anchored_in_generated_corpus` | [MxLaw/ImpuestosCarbono.lean#L366](MxLaw/ImpuestosCarbono.lean#L366) |
| 150 | `MxLaw.OptimizacionCarbono` | `yucatan_exclusividad_desplaza_energia_limpia` | [MxLaw/OptimizacionCarbono.lean#L233](MxLaw/OptimizacionCarbono.lean#L233) |
| 151 | `MxLaw.OptimizacionCarbono` | `estimulo_interanual_premia_contaminar_mas` | [MxLaw/OptimizacionCarbono.lean#L289](MxLaw/OptimizacionCarbono.lean#L289) |
| 152 | `MxLaw.OptimizacionCarbono` | `subsidio_cruzado_lisr_y_dispersion_efectiva_46x` | [MxLaw/OptimizacionCarbono.lean#L460](MxLaw/OptimizacionCarbono.lean#L460) |
| 153 | `MxLaw.OptimizacionCarbono` | `tamaulipas_acantilado_2041_y_fraccionamiento` | [MxLaw/OptimizacionCarbono.lean#L490](MxLaw/OptimizacionCarbono.lean#L490) |
| 154 | `MxLaw.OptimizacionCarbono` | `frontera_pareto_diseno_impuesto_carbono` | [MxLaw/OptimizacionCarbono.lean#L569](MxLaw/OptimizacionCarbono.lean#L569) |
| 155 | `MxLaw.OptimizacionCarbono` | `normas_multiley_ancladas_en_corpus` | [MxLaw/OptimizacionCarbono.lean#L616](MxLaw/OptimizacionCarbono.lean#L616) |
| 156 | `MxLaw.Sgmm2026` | `lisf200_VI_inciso_c_absent_before_and_present_in_decree` | [MxLaw/Sgmm2026.lean#L99](MxLaw/Sgmm2026.lean#L99) |
| 157 | `MxLaw.Sgmm2026` | `xvbis_readings_diverge_exactly_when_inciso_c_is_respected` | [MxLaw/Sgmm2026.lean#L144](MxLaw/Sgmm2026.lean#L144) |
| 158 | `MxLaw.Sgmm2026` | `inciso_c_two_disjoint_fine_bands` | [MxLaw/Sgmm2026.lean#L178](MxLaw/Sgmm2026.lean#L178) |
| 159 | `MxLaw.Sgmm2026` | `lisf201_III_cites_opinion_missing_from_printed_II` | [MxLaw/Sgmm2026.lean#L249](MxLaw/Sgmm2026.lean#L249) |
| 160 | `MxLaw.Sgmm2026` | `transitorios_calendar_dates` | [MxLaw/Sgmm2026.lean#L283](MxLaw/Sgmm2026.lean#L283) |
| 161 | `MxLaw.Sgmm2026` | `provisions_in_force_by_date` | [MxLaw/Sgmm2026.lean#L398](MxLaw/Sgmm2026.lean#L398) |
| 162 | `MxLaw.Sgmm2026` | `rule_dependent_provisions_wait_for_rules_not_for_deadline` | [MxLaw/Sgmm2026.lean#L444](MxLaw/Sgmm2026.lean#L444) |
| 163 | `MxLaw.Sgmm2026` | `provisions_that_change_with_the_reading` | [MxLaw/Sgmm2026.lean#L470](MxLaw/Sgmm2026.lean#L470) |
| 164 | `MxLaw.Sgmm2026` | `dated_witnesses_2026_12_23_to_2027_12_20` | [MxLaw/Sgmm2026.lean#L482](MxLaw/Sgmm2026.lean#L482) |
| 165 | `MxLaw.Sgmm2026` | `senior_products_not_named_in_transitorio_segundo` | [MxLaw/Sgmm2026.lean#L526](MxLaw/Sgmm2026.lean#L526) |
| 166 | `MxLaw.Sgmm2026` | `added_articles_absent_before_decree` | [MxLaw/Sgmm2026.lean#L533](MxLaw/Sgmm2026.lean#L533) |
| 167 | `MxLaw.ImssBienestar2026` | `two_starting_dates_and_first_amount_deadline` | [MxLaw/ImssBienestar2026.lean#L114](MxLaw/ImssBienestar2026.lean#L114) |
| 168 | `MxLaw.ImssBienestar2026` | `art7_names_24_of_32_states` | [MxLaw/ImssBienestar2026.lean#L139](MxLaw/ImssBienestar2026.lean#L139) |
| 169 | `MxLaw.ImssBienestar2026` | `termination_requires_board_and_ten_year_transition` | [MxLaw/ImssBienestar2026.lean#L300](MxLaw/ImssBienestar2026.lean#L300) |
| 170 | `MxLaw.ImssBienestar2026` | `no_exit_without_board_authorization` | [MxLaw/ImssBienestar2026.lean#L314](MxLaw/ImssBienestar2026.lean#L314) |
| 171 | `MxLaw.ImssBienestar2026` | `no_exit_completed_before_2036_12_23` | [MxLaw/ImssBienestar2026.lean#L322](MxLaw/ImssBienestar2026.lean#L322) |
| 172 | `MxLaw.ImssBienestar2026` | `ten_year_boundary_and_counterparty_answer` | [MxLaw/ImssBienestar2026.lean#L343](MxLaw/ImssBienestar2026.lean#L343) |
| 173 | `MxLaw.ImssBienestar2026` | `terms_before_plenary_add_up_to_180_business_days` | [MxLaw/ImssBienestar2026.lean#L365](MxLaw/ImssBienestar2026.lean#L365) |
| 174 | `MxLaw.ImssBienestar2026` | `notified_termination_moves_by_answer_or_by_filing` | [MxLaw/ImssBienestar2026.lean#L379](MxLaw/ImssBienestar2026.lean#L379) |
| 175 | `MxLaw.ImssBienestar2026` | `board_that_decides_exit_has_no_state_seat` | [MxLaw/ImssBienestar2026.lean#L417](MxLaw/ImssBienestar2026.lean#L417) |
| 176 | `MxLaw.ImssBienestar2026` | `proportion_implies_floor_unless_federal_falls` | [MxLaw/ImssBienestar2026.lean#L461](MxLaw/ImssBienestar2026.lean#L461) |
| 177 | `MxLaw.ImssBienestar2026` | `state_contribution_boundary_example` | [MxLaw/ImssBienestar2026.lean#L489](MxLaw/ImssBienestar2026.lean#L489) |
| 178 | `MxLaw.ImssBienestar2026` | `fund_transfer_exceeds_11_percent_of_federal` | [MxLaw/ImssBienestar2026.lean#L507](MxLaw/ImssBienestar2026.lean#L507) |
| 179 | `MxLaw.ImssBienestar2026` | `offset_bounds` | [MxLaw/ImssBienestar2026.lean#L541](MxLaw/ImssBienestar2026.lean#L541) |
| 180 | `MxLaw.ImssBienestar2026` | `offset_boundary_example` | [MxLaw/ImssBienestar2026.lean#L558](MxLaw/ImssBienestar2026.lean#L558) |
| 181 | `MxLaw.ImssBienestar2026` | `offset_readings_diverge_exactly_when_lcf_conditions_fail` | [MxLaw/ImssBienestar2026.lean#L609](MxLaw/ImssBienestar2026.lean#L609) |
| 182 | `MxLaw.ImssBienestar2026` | `lgs_anchors_before_decree` | [MxLaw/ImssBienestar2026.lean#L634](MxLaw/ImssBienestar2026.lean#L634) |
| 183 | `MxLaw.ApologiaDelito33` | `rules_anchored_in_corpus` | [MxLaw/ApologiaDelito33.lean#L337](MxLaw/ApologiaDelito33.lean#L337) |
| 184 | `MxLaw.ApologiaDelito33` | `aggregate_counts` | [MxLaw/ApologiaDelito33.lean#L358](MxLaw/ApologiaDelito33.lean#L358) |
| 185 | `MxLaw.ApologiaDelito33` | `named_groups` | [MxLaw/ApologiaDelito33.lean#L375](MxLaw/ApologiaDelito33.lean#L375) |
| 186 | `MxLaw.ApologiaDelito33` | `no_crime_without_direct_incitement` | [MxLaw/ApologiaDelito33.lean#L545](MxLaw/ApologiaDelito33.lean#L545) |
| 187 | `MxLaw.ApologiaDelito33` | `literal_liability_iff_no_guards` | [MxLaw/ApologiaDelito33.lean#L554](MxLaw/ApologiaDelito33.lean#L554) |
| 188 | `MxLaw.ApologiaDelito33` | `divergence_set` | [MxLaw/ApologiaDelito33.lean#L568](MxLaw/ApologiaDelito33.lean#L568) |
| 189 | `MxLaw.ApologiaDelito33` | `four_groups_partition` | [MxLaw/ApologiaDelito33.lean#L586](MxLaw/ApologiaDelito33.lean#L586) |
| 190 | `MxLaw.ApologiaDelito33` | `depiction_alone_is_never_reached` | [MxLaw/ApologiaDelito33.lean#L598](MxLaw/ApologiaDelito33.lean#L598) |
| 191 | `MxLaw.ApologiaDelito33` | `direct_incitement_stays_punishable` | [MxLaw/ApologiaDelito33.lean#L614](MxLaw/ApologiaDelito33.lean#L614) |
| 192 | `MxLaw.ApologiaDelito33` | `same_novel_across_codes` | [MxLaw/ApologiaDelito33.lean#L638](MxLaw/ApologiaDelito33.lean#L638) |
| 193 | `MxLaw.ApologiaDelito33` | `aguascalientes_book_and_reading` | [MxLaw/ApologiaDelito33.lean#L655](MxLaw/ApologiaDelito33.lean#L655) |
| 194 | `MxLaw.ApologiaDelito33` | `vicio_reaches_lawful_conduct` | [MxLaw/ApologiaDelito33.lean#L677](MxLaw/ApologiaDelito33.lean#L677) |
| 195 | `MxLaw.ApologiaDelito33` | `morelos_book_worse_than_song` | [MxLaw/ApologiaDelito33.lean#L704](MxLaw/ApologiaDelito33.lean#L704) |
| 196 | `MxLaw.ApologiaDelito33` | `chiapas_reaches_private_speech` | [MxLaw/ApologiaDelito33.lean#L730](MxLaw/ApologiaDelito33.lean#L730) |
| 197 | `MxLaw.ApologiaDelito33` | `publicidad_not_written_on_apologia_in_15_codes` | [MxLaw/ApologiaDelito33.lean#L743](MxLaw/ApologiaDelito33.lean#L743) |
| 198 | `MxLaw.ApologiaDelito33` | `chiapas_condition_defeats_itself` | [MxLaw/ApologiaDelito33.lean#L773](MxLaw/ApologiaDelito33.lean#L773) |
| 199 | `MxLaw.ApologiaDelito33` | `nayarit_misplaced_full_stop` | [MxLaw/ApologiaDelito33.lean#L801](MxLaw/ApologiaDelito33.lean#L801) |
| 200 | `MxLaw.ApologiaDelito33` | `crime_committed_leaves_five_codes` | [MxLaw/ApologiaDelito33.lean#L815](MxLaw/ApologiaDelito33.lean#L815) |
| 201 | `MxLaw.ApologiaDelito33` | `michoacan_punishes_allusion` | [MxLaw/ApologiaDelito33.lean#L831](MxLaw/ApologiaDelito33.lean#L831) |
| 202 | `MxLaw.ApologiaDelito33` | `baja_california_sur_title_and_text` | [MxLaw/ApologiaDelito33.lean#L843](MxLaw/ApologiaDelito33.lean#L843) |

> **Not legal advice:** Nothing in this repository constitutes legal, tax, labor, or compliance advice, nor an official determination of *vigencia*.
