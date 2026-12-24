import MxLaw.Calc.Apologia
import MxLaw.Calc.Core
import MxLaw.Calc.Isr
import MxLaw.Calc.Jornada
import MxLaw.Calc.Liquidacion
import MxLaw.Calc.Main
import MxLaw.Kernel.Bitemporal
import MxLaw.Kernel.BitemporalMx
import MxLaw.Kernel.Defeasible
import MxLaw.Kernel.DefeasibleMx

/-!
# AuditKernel.lean

Axioms of the public theorems of `MxLaw/Kernel/` and `MxLaw/Calc/`. `tools/audit.sh` checks that the list is
complete. These modules are infrastructure and case studies on top of the enacted-law modules, so they are not
part of the counts of `Audit.lean`.
-/

-- Calculator Apologia
#print axioms MxLaw.Calc.Apologia.codes_cover_all
#print axioms MxLaw.Calc.Apologia.crime_range_irrelevant_elsewhere
#print axioms MxLaw.Calc.Apologia.defect_counts

-- Calculator Isr
#print axioms MxLaw.Calc.Isr.payroll_adds_up
#print axioms MxLaw.Calc.Isr.dead_zone_flag_exact

-- Calculator Jornada
#print axioms MxLaw.Calc.Jornada.spread_keeps_total
#print axioms MxLaw.Calc.Jornada.bands_add_up

-- Calculator Liquidacion
#print axioms MxLaw.Calc.Liquidacion.params_2026_engine_is_audited_engine
#print axioms MxLaw.Calc.Liquidacion.totals_add_up
#print axioms MxLaw.Calc.Liquidacion.month_end_fraction_over_six_months

-- Two-date kernel: commencement, replay, status
#print axioms MxLaw.Kernel.Bitemporal.operative_requires_evidence
#print axioms MxLaw.Kernel.Bitemporal.missing_evidence_is_undetermined
#print axioms MxLaw.Kernel.Bitemporal.search_expires
#print axioms MxLaw.Kernel.Bitemporal.no_hindsight
#print axioms MxLaw.Kernel.Bitemporal.not_effective_yet
#print axioms MxLaw.Kernel.Bitemporal.prospective_annulment_leaves_past
#print axioms MxLaw.Kernel.Bitemporal.retrospective_annulment_reaches_past
#print axioms MxLaw.Kernel.Bitemporal.replay_independent_of_filing_order
#print axioms MxLaw.Kernel.Bitemporal.undetermined_without_text
#print axioms MxLaw.Kernel.Bitemporal.whole_unit_endings_are_distinct

-- Jalisco Art. 142, insurance decree, IMSS-Bienestar decree, time record
#print axioms MxLaw.Kernel.BitemporalMx.art142_anchored
#print axioms MxLaw.Kernel.BitemporalMx.jalisco142_as_known_before_ruling
#print axioms MxLaw.Kernel.BitemporalMx.jalisco142_as_known_after_ruling
#print axioms MxLaw.Kernel.BitemporalMx.jalisco142_same_day_switch
#print axioms MxLaw.Kernel.BitemporalMx.jalisco142_past_conduct_depends_on_effects
#print axioms MxLaw.Kernel.BitemporalMx.jalisco142_printed_text_diverges
#print axioms MxLaw.Kernel.BitemporalMx.jalisco142_undetermined_before_decree
#print axioms MxLaw.Kernel.BitemporalMx.jalisco142_agrees_with_apologia
#print axioms MxLaw.Kernel.BitemporalMx.sgmm_phase_agrees
#print axioms MxLaw.Kernel.BitemporalMx.sgmm_missing_rules_evidence
#print axioms MxLaw.Kernel.BitemporalMx.sgmm_seniority_dated_example
#print axioms MxLaw.Kernel.BitemporalMx.imss_phase_agrees
#print axioms MxLaw.Kernel.BitemporalMx.imss_staged_commencement
#print axioms MxLaw.Kernel.BitemporalMx.time_record_rules_undetermined_after_search

-- Priorities, exceptions and ambiguity
#print axioms MxLaw.Kernel.Defeasible.above_strict_partial_order
#print axioms MxLaw.Kernel.Defeasible.hierarchy_is_partial
#print axioms MxLaw.Kernel.Defeasible.beats_asymm
#print axioms MxLaw.Kernel.Defeasible.mem_undefeated
#print axioms MxLaw.Kernel.Defeasible.resolve_decided_iff
#print axioms MxLaw.Kernel.Defeasible.resolve_noRule_iff
#print axioms MxLaw.Kernel.Defeasible.resolve_order_irrelevant
#print axioms MxLaw.Kernel.Defeasible.defeated_never_supports
#print axioms MxLaw.Kernel.Defeasible.superior_defeats
#print axioms MxLaw.Kernel.Defeasible.prevailing_rule_decides
#print axioms MxLaw.Kernel.Defeasible.undefeated_monotone
#print axioms MxLaw.Kernel.Defeasible.decided_monotone
#print axioms MxLaw.Kernel.Defeasible.inapplicable_rule_irrelevant
#print axioms MxLaw.Kernel.Defeasible.ambiguity_preserved
#print axioms MxLaw.Kernel.Defeasible.incomparable_conflict_escalates

-- Morelos Arts. 246 and 246 BIS, 33-code filter, workweek
#print axioms MxLaw.Kernel.DefeasibleMx.morelos_kernel_agrees
#print axioms MxLaw.Kernel.DefeasibleMx.morelos_later_rule_gives_same_result
#print axioms MxLaw.Kernel.DefeasibleMx.morelos_critical_song_depends_on_reading
#print axioms MxLaw.Kernel.DefeasibleMx.incitement_filter_is_lex_superior
#print axioms MxLaw.Kernel.DefeasibleMx.overtime_limit_is_min_with_constitution
#print axioms MxLaw.Kernel.DefeasibleMx.overtime_limit_agrees_with_transition
#print axioms MxLaw.Kernel.DefeasibleMx.pay_decided_iff_readings_agree
#print axioms MxLaw.Kernel.DefeasibleMx.pay_escalates_until_2030
