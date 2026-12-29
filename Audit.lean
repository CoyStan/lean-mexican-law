import MxLaw.Basic
import MxLaw.Params
import MxLaw.Jornada2027
import MxLaw.IsrTarifas
import MxLaw.ImssNomina2026
import MxLaw.Resico
import MxLaw.AguinaldoPtu2026
import MxLaw.LiquidacionLft
import MxLaw.Art54Pluris
import MxLaw.CffArt81_82
import MxLaw.ErrorDeSaltoScjn
import MxLaw.JurisprudenciaLaboral
import MxLaw.BillLinter
import MxLaw.CpeumAuditoria
import MxLaw.PensionesLss2030
import MxLaw.AmparoAuditoria
import MxLaw.CnppAuditoria
import MxLaw.ParchesVerificados
import MxLaw.Mutation
import MxLaw.SalarioMinimoCascada
import MxLaw.RetiroAfore2026
import MxLaw.CondominioMexico
import MxLaw.OptimoSalarial
import MxLaw.ScjnInvalidaciones
import MxLaw.ReglamentosBrechas
import MxLaw.ImpuestosCarbono
import MxLaw.OptimizacionCarbono
import MxLaw.Sgmm2026
import MxLaw.ImssBienestar2026
import MxLaw.ApologiaDelito33

/-!
# Audit.lean: Automated Axiom Audit for All Formal Lean Proof Modules

Prints the exact axioms underlying headline theorems across all formal modules.
`tools/audit.sh` runs `lake env lean Audit.lean` and fails if any axiom outside Lean's
three standard axioms (`propext`, `Classical.choice`, `Quot.sound`) appears.
-/

-- 1. Core Level-1 structural soundness & completeness meta-theorems
#print axioms MxLaw.resolved_of_not_misplaced
#print axioms MxLaw.all_refs_resolved_of_nil
#print axioms MxLaw.absent_of_scanDups
#print axioms MxLaw.duplicates_complete
#print axioms MxLaw.keys_unique_of_scanDups_nil
#print axioms MxLaw.isDuplicate_sound
#print axioms MxLaw.Params.params_2026_ordering

-- 2. Negative / mutation test suite
#print axioms MxLaw.Mutation.baseline_is_clean
#print axioms MxLaw.Mutation.mutation_deleted_article_caught
#print axioms MxLaw.Mutation.mutation_repealed_article_caught
#print axioms MxLaw.Mutation.mutation_repealed_fraccion_caught
#print axioms MxLaw.Mutation.mutation_missing_fraccion_caught
#print axioms MxLaw.Mutation.mutation_apartado_b_missing_frac_caught
#print axioms MxLaw.Mutation.mutation_duplicate_key_caught
#print axioms MxLaw.Mutation.mutation_corrupted_trie_rejected
#print axioms MxLaw.Mutation.mutation_bill_linter_rejects_unpatched_repeal

-- 3. Level-2 / Level-3 statutory proof modules
#print axioms MxLaw.Jornada2027.constitutional_compatibility
#print axioms MxLaw.Jornada2027.hours_conservation
#print axioms MxLaw.Jornada2027.transition_convergence_2030_full
#print axioms MxLaw.Jornada2027.art68_threshold_ambiguity_2027

#print axioms MxLaw.IsrTarifas.brackets_cover_all_positive
#print axioms MxLaw.IsrTarifas.subsidio_empleo_cliff_2026
#print axioms MxLaw.IsrTarifas.dead_zone_theorem_2026
#print axioms MxLaw.IsrTarifas.rmf_2026_b9_b10_micro_cliff

#print axioms MxLaw.ImssNomina2026.lss_art36_smg_cliff_2026
#print axioms MxLaw.ImssNomina2026.lss_art36_dead_zone_2026
#print axioms MxLaw.ImssNomina2026.combined_subsidio_cliff_2026
#print axioms MxLaw.ImssNomina2026.combined_subsidio_dead_zone_2026
#print axioms MxLaw.ImssNomina2026.combined_smg_art36_art96_cliff_2026
#print axioms MxLaw.ImssNomina2026.combined_smg_art36_art96_dead_zone_2026
#print axioms MxLaw.ImssNomina2026.combined_zlfn_art36_art96_cliff_2026
#print axioms MxLaw.ImssNomina2026.combined_zlfn_art36_art96_dead_zone_2026

#print axioms MxLaw.Resico.resico_annual_four_cliffs
#print axioms MxLaw.Resico.resico_annual_top_dead_zone
#print axioms MxLaw.Resico.resico_2027_cap_expansion_savings

#print axioms MxLaw.AguinaldoPtu2026.uma_drift_aguinaldo_2026
#print axioms MxLaw.AguinaldoPtu2026.aguinaldo_taxable_for_all_above_smg
#print axioms MxLaw.AguinaldoPtu2026.ptu_new_hire_vs_senior_divergence

#print axioms MxLaw.LiquidacionLft.voluntary_resignation_15yr_cliff_general
#print axioms MxLaw.LiquidacionLft.prima_antiguedad_general_exempt_vs_zlfn_taxable
#print axioms MxLaw.LiquidacionLft.art48_backpay_cap_vs_uncapped
#print axioms MxLaw.LiquidacionLft.rescision_imputable_patron_exceeds_voluntary_under_15

#print axioms MxLaw.Art54Pluris.supermajority_exact_threshold
#print axioms MxLaw.Art54Pluris.coalition_vs_party_supermajority_divergence

#print axioms MxLaw.CffArt81_82.every_active_infraction_covered
#print axioms MxLaw.CffArt81_82.exact_orphan_sanctions
#print axioms MxLaw.CffArt81_82.rmf_cannot_fix_cff_orphans

#print axioms MxLaw.PensionesLss2030.lss168_dead_bands_general_2026
#print axioms MxLaw.PensionesLss2030.lss168_dead_bands_zlfn_2026
#print axioms MxLaw.PensionesLss2030.lss168_smg_employer_cliff_2026_and_2030
#print axioms MxLaw.PensionesLss2030.lisr151_deduction_cap_crossover_and_erosion

-- 4. Level-3.5 SCJN jurisprudence, Bill Linter, full-statute audits & verified patches
#print axioms MxLaw.ErrorDeSaltoScjn.no_jump_error_iff_not_has_jump
#print axioms MxLaw.ErrorDeSaltoScjn.subsidio_empleo_2026_has_jump_error
#print axioms MxLaw.ErrorDeSaltoScjn.marginal_bracket_structure_prevents_jump_error

#print axioms MxLaw.JurisprudenciaLaboral.art48_compound_overtakes_uncapped_at_month_118
#print axioms MxLaw.JurisprudenciaLaboral.issste_2026_cap_divergence

#print axioms MxLaw.BillLinter.lintBill_empty_is_clean
#print axioms MxLaw.BillLinter.replay_dof_2024_09_15_cpeum_art95_caught
#print axioms MxLaw.BillLinter.lint_aguinaldo_30d_tax_explosion

#print axioms MxLaw.CpeumAuditoria.cpeum_complete_coverage_136
#print axioms MxLaw.CpeumAuditoria.scjn_presidency_art94_vs_art97_contradiction
#print axioms MxLaw.CpeumAuditoria.tdj_art100_pigeonhole_recusal_impossible
#print axioms MxLaw.CpeumAuditoria.art74_iv_transition_budget_zero_days

#print axioms MxLaw.AmparoAuditoria.amparo_audit_counts
#print axioms MxLaw.AmparoAuditoria.extradition_art126_vs_art127_antinomy
#print axioms MxLaw.AmparoAuditoria.art158_wrong_title_reference

#print axioms MxLaw.CnppAuditoria.cnpp_audit_counts
#print axioms MxLaw.CnppAuditoria.art476_hearing_windows_disjoint
#print axioms MxLaw.CnppAuditoria.electronic_notification_art82_vs_art87_clash
#print axioms MxLaw.CnppAuditoria.art239_art240_seizure_polarity_inversion

#print axioms MxLaw.ParchesVerificados.parches_inventory
#print axioms MxLaw.ParchesVerificados.subsidio_phaseout_eliminates_cliff
#print axioms MxLaw.ParchesVerificados.lss_art36_phaseout_eliminates_cliff
#print axioms MxLaw.ParchesVerificados.partial_two_cliff_patch_still_fails_at_smg
#print axioms MxLaw.ParchesVerificados.three_cliff_phaseout_zero_losers_and_emtr_bound_2026
#print axioms MxLaw.ParchesVerificados.zlfn_phaseout_zero_losers_and_emtr_bound_2026
#print axioms MxLaw.ParchesVerificados.self_indexing_decree_and_art36_for_any_smg
#print axioms MxLaw.ParchesVerificados.resico_marginal_eliminates_all_cliffs
#print axioms MxLaw.ParchesVerificados.cpeum_art100_tdj_recusal_fix_iff

-- 5. Minimum-wage quadruple shock & 2026–2030 cascade
#print axioms MxLaw.SalarioMinimoCascada.overtime_above_smg_always_taxable
#print axioms MxLaw.SalarioMinimoCascada.overtime_cliff_general_9h_and_12h
#print axioms MxLaw.SalarioMinimoCascada.overtime_cliff_zlfn_hits_5uma_cap_in_2030
#print axioms MxLaw.SalarioMinimoCascada.fonacot_cap_doubles_above_smg
#print axioms MxLaw.SalarioMinimoCascada.prevision_social_floor_prevents_cliff
#print axioms MxLaw.SalarioMinimoCascada.prevision_social_uma_erosion_2026
#print axioms MxLaw.SalarioMinimoCascada.workplace_death_indemnity_2026_general_vs_zlfn
#print axioms MxLaw.SalarioMinimoCascada.smg_plus_one_cent_quadruple_shock_2026

-- 6. AFORE / LSS Art. 170 retirement guarantee matrix & dead bands
#print axioms MxLaw.RetiroAfore2026.transitorio_cuarto_ramp_2021_2031
#print axioms MxLaw.RetiroAfore2026.one_week_cliff
#print axioms MxLaw.RetiroAfore2026.january_first_trap
#print axioms MxLaw.RetiroAfore2026.art170_matrix_closed_form
#print axioms MxLaw.RetiroAfore2026.cliff_2026_874_vs_875
#print axioms MxLaw.RetiroAfore2026.waiting_penalty_during_ramp
#print axioms MxLaw.RetiroAfore2026.five_year_wait_2026_vs_2031
#print axioms MxLaw.RetiroAfore2026.wage_row_cliffs
#print axioms MxLaw.RetiroAfore2026.art170_first_row_empty_2026
#print axioms MxLaw.RetiroAfore2026.art170_uncovered_band_2026
#print axioms MxLaw.RetiroAfore2026.art158_early_retirement_band
#print axioms MxLaw.RetiroAfore2026.ley73_ley97_week_gap_at_65
#print axioms MxLaw.RetiroAfore2026.bienestar_complement_flattens_matrix
#print axioms MxLaw.RetiroAfore2026.cuota_social_dead_rows_2026

-- 7. Cross-state condominium governance across 29 modeled states (+ 3 corpus gaps)
#print axioms MxLaw.CondominioMexico.coverage_complete
#print axioms MxLaw.CondominioMexico.last_call_single_vote_binds
#print axioms MxLaw.CondominioMexico.last_call_collapse_26_of_29
#print axioms MxLaw.CondominioMexico.edomex_puebla_valid_but_powerless
#print axioms MxLaw.CondominioMexico.slp_only_floor_on_last_call
#print axioms MxLaw.CondominioMexico.quorum_ladder_never_rises
#print axioms MxLaw.CondominioMexico.veracruz_second_call_17_percent_binds
#print axioms MxLaw.CondominioMexico.first_call_boycott_map
#print axioms MxLaw.CondominioMexico.extraordinary_permanent_deadlock
#print axioms MxLaw.CondominioMexico.delinquency_lock_by_state
#print axioms MxLaw.CondominioMexico.forced_sale_enforcement_paradox
#print axioms MxLaw.CondominioMexico.rescaled_base_never_locks
#print axioms MxLaw.CondominioMexico.chiapas_rescaled_concentration
#print axioms MxLaw.CondominioMexico.nl_vote_without_quorum_paradox
#print axioms MxLaw.CondominioMexico.nl_delinquents_hold_deed_veto
#print axioms MxLaw.CondominioMexico.attendance_cliff_not_monotone
#print axioms MxLaw.CondominioMexico.bcs_art32_vs_32bis_conflict
#print axioms MxLaw.CondominioMexico.same_building_different_outcomes
#print axioms MxLaw.CondominioMexico.same_law_threshold_conflict
#print axioms MxLaw.CondominioMexico.slp_fine_unit_conflict

-- 8. Closed-form mechanism-design optimality & Eternal 2-Slope (Clause A & B)
#print axioms MxLaw.OptimoSalarial.envelope_feasible
#print axioms MxLaw.OptimoSalarial.envelope_pointwise_optimal
#print axioms MxLaw.OptimoSalarial.envelope_minimizes_total_cost_for_any_distribution
#print axioms MxLaw.OptimoSalarial.payroll_reform_trilemma
#print axioms MxLaw.OptimoSalarial.four_account_accounting_identity
#print axioms MxLaw.OptimoSalarial.two_instrument_exact_realization
#print axioms MxLaw.OptimoSalarial.mexico_2026_general_optimal_for_any_emtr_ge_38
#print axioms MxLaw.OptimoSalarial.mexico_2026_zlfn_optimal_for_any_emtr_ge_38
#print axioms MxLaw.OptimoSalarial.mexico_2026_optimal_catchup_brackets
#print axioms MxLaw.OptimoSalarial.eternal_two_slope_closed_form_optimality

-- 9. SCJN constitutional invalidations layer (868 invalidated articles across 143 laws)
#print axioms MxLaw.ScjnInvalidaciones.scjn_invalidation_overrides_printed_text
#print axioms MxLaw.ScjnInvalidaciones.full_article_invalidation_taints_all_citations
#print axioms MxLaw.ScjnInvalidaciones.partial_invalidation_needs_subarticle_disambiguation
#print axioms MxLaw.ScjnInvalidaciones.scjn_audit_partition_consistent
#print axioms MxLaw.ScjnInvalidaciones.high_severity_registry_exact_counts
#print axioms MxLaw.ScjnInvalidaciones.federal_landmarks_still_active_in_generated_corpus

-- 10. Orphaned & mandated federal reglamentos audit (161 reglamentos, 15 orphaned, 4 mandated absent)
#print axioms MxLaw.ReglamentosBrechas.chained_downstream_clock_shifts_by_delay
#print axioms MxLaw.ReglamentosBrechas.expired_continuation_calendar_mandate_leaves_transition
#print axioms MxLaw.ReglamentosBrechas.reglamentos_corpus_partition_exact
#print axioms MxLaw.ReglamentosBrechas.corpus_certified_orphans_exact_counts
#print axioms MxLaw.ReglamentosBrechas.mandated_reglamentos_deadlines_and_chains
#print axioms MxLaw.ReglamentosBrechas.orphaned_reglamentos_anchored_in_generated_corpus

-- 11. Mexican subnational & federal carbon taxes (79 state fiscal laws, 11 uninvalidated + 1 SCJN-invalidated GHG states)
#print axioms MxLaw.ImpuestosCarbono.tamaulipas_25000t_whole_base_cliff_2026
#print axioms MxLaw.ImpuestosCarbono.morelos_sce_regressive_inversion_and_cliffs_2026
#print axioms MxLaw.ImpuestosCarbono.cdmx_edomex_monthly_cliff_vs_guanajuato_marginal
#print axioms MxLaw.ImpuestosCarbono.gwp_cross_state_inversion_ch4_vs_n2o
#print axioms MxLaw.ImpuestosCarbono.carbon_tax_atlas_partition_and_spread_2026
#print axioms MxLaw.ImpuestosCarbono.carbon_tax_statutes_anchored_in_generated_corpus

-- 12. Multi-law carbon-tax optimization, dynamic non-monotonicity & Pareto frontier (10 coupled laws, 29 articles)
#print axioms MxLaw.OptimizacionCarbono.yucatan_exclusividad_desplaza_energia_limpia
#print axioms MxLaw.OptimizacionCarbono.estimulo_interanual_premia_contaminar_mas
#print axioms MxLaw.OptimizacionCarbono.subsidio_cruzado_lisr_y_dispersion_efectiva_46x
#print axioms MxLaw.OptimizacionCarbono.tamaulipas_acantilado_2041_y_fraccionamiento
#print axioms MxLaw.OptimizacionCarbono.frontera_pareto_diseno_impuesto_carbono
#print axioms MxLaw.OptimizacionCarbono.normas_multiley_ancladas_en_corpus

-- 13. Medical-expense insurance decree (DOF 2026-12-23, nota 5808800)
#print axioms MxLaw.Sgmm2026.lisf200_VI_inciso_c_absent_before_and_present_in_decree
#print axioms MxLaw.Sgmm2026.xvbis_readings_diverge_exactly_when_inciso_c_is_respected
#print axioms MxLaw.Sgmm2026.inciso_c_two_disjoint_fine_bands
#print axioms MxLaw.Sgmm2026.lisf201_III_cites_opinion_missing_from_printed_II
#print axioms MxLaw.Sgmm2026.transitorios_calendar_dates
#print axioms MxLaw.Sgmm2026.provisions_in_force_by_date
#print axioms MxLaw.Sgmm2026.rule_dependent_provisions_wait_for_rules_not_for_deadline
#print axioms MxLaw.Sgmm2026.provisions_that_change_with_the_reading
#print axioms MxLaw.Sgmm2026.dated_witnesses_2026_12_23_to_2027_12_20
#print axioms MxLaw.Sgmm2026.senior_products_not_named_in_transitorio_segundo
#print axioms MxLaw.Sgmm2026.added_articles_absent_before_decree

-- 14. IMSS-Bienestar law (DOF 2026-12-22, nota 5808618)
#print axioms MxLaw.ImssBienestar2026.two_starting_dates_and_first_amount_deadline
#print axioms MxLaw.ImssBienestar2026.art7_names_24_of_32_states
#print axioms MxLaw.ImssBienestar2026.termination_requires_board_and_ten_year_transition
#print axioms MxLaw.ImssBienestar2026.no_exit_without_board_authorization
#print axioms MxLaw.ImssBienestar2026.no_exit_completed_before_2036_12_23
#print axioms MxLaw.ImssBienestar2026.ten_year_boundary_and_counterparty_answer
#print axioms MxLaw.ImssBienestar2026.terms_before_plenary_add_up_to_180_business_days
#print axioms MxLaw.ImssBienestar2026.notified_termination_moves_by_answer_or_by_filing
#print axioms MxLaw.ImssBienestar2026.board_that_decides_exit_has_no_state_seat
#print axioms MxLaw.ImssBienestar2026.proportion_implies_floor_unless_federal_falls
#print axioms MxLaw.ImssBienestar2026.state_contribution_boundary_example
#print axioms MxLaw.ImssBienestar2026.fund_transfer_exceeds_11_percent_of_federal
#print axioms MxLaw.ImssBienestar2026.offset_bounds
#print axioms MxLaw.ImssBienestar2026.offset_boundary_example
#print axioms MxLaw.ImssBienestar2026.offset_readings_diverge_exactly_when_lcf_conditions_fail
#print axioms MxLaw.ImssBienestar2026.lgs_anchors_before_decree

-- 15. Apología del delito in the 33 penal codes
#print axioms MxLaw.ApologiaDelito33.rules_anchored_in_corpus
#print axioms MxLaw.ApologiaDelito33.aggregate_counts
#print axioms MxLaw.ApologiaDelito33.named_groups
#print axioms MxLaw.ApologiaDelito33.no_crime_without_direct_incitement
#print axioms MxLaw.ApologiaDelito33.literal_liability_iff_no_guards
#print axioms MxLaw.ApologiaDelito33.divergence_set
#print axioms MxLaw.ApologiaDelito33.four_groups_partition
#print axioms MxLaw.ApologiaDelito33.depiction_alone_is_never_reached
#print axioms MxLaw.ApologiaDelito33.direct_incitement_stays_punishable
#print axioms MxLaw.ApologiaDelito33.same_novel_across_codes
#print axioms MxLaw.ApologiaDelito33.aguascalientes_book_and_reading
#print axioms MxLaw.ApologiaDelito33.vicio_reaches_lawful_conduct
#print axioms MxLaw.ApologiaDelito33.morelos_book_worse_than_song
#print axioms MxLaw.ApologiaDelito33.chiapas_reaches_private_speech
#print axioms MxLaw.ApologiaDelito33.publicidad_not_written_on_apologia_in_15_codes
#print axioms MxLaw.ApologiaDelito33.chiapas_condition_defeats_itself
#print axioms MxLaw.ApologiaDelito33.nayarit_misplaced_full_stop
#print axioms MxLaw.ApologiaDelito33.crime_committed_leaves_five_codes
#print axioms MxLaw.ApologiaDelito33.michoacan_punishes_allusion
#print axioms MxLaw.ApologiaDelito33.baja_california_sur_title_and_text
