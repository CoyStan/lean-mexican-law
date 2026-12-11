# Quarantined Legislative Initiatives (`Iniciativas/`)

This directory holds **unapproved legislative bills (*iniciativas*)** formalized in Lean 4 as pre-vote structural audits.

## Quarantine Rules

1. **Strict separation from enacted law:** `Iniciativas` is a separate `[[lean_lib]]` in `lakefile.toml` and is never imported by `MxLaw.lean`, never counted in `summary.json` (`824` enacted laws), and never mixed into `faults/unified/` (`1,096` enacted-law faults).
2. **Timestamped snapshots:** Every module name and manifest includes the official introduction date (`YYYY_MM_DD`), exact `gacetaId`, UTC `snapshotTimestampUtc`, and `sourcePdfSha256`. Revised committee drafts (*dictámenes*) are added as new dated snapshots rather than overwriting earlier ones.
3. **No cross-initiative verification:** Initiatives are frequently noisy and superseded during legislative markup. Every module sets `crossInitiativeVerified := false` and verifies citations **only** against the pinned enacted 824-law corpus in `MxLaw`.
4. **Same Lean 4 kernel standard:** All theorems in `Iniciativas/*.lean` are verified by `AuditIniciativas.lean` via `bash tools/audit.sh` with zero `sorry`, zero `native_decide`, and standard Lean 4 axioms only.

## Tracked Initiatives

| Module | Bill | Gaceta | Introduced | Snapshot UTC | Findings |
| --- | --- | --- | --- | --- | --- |
| `Iniciativas.LeyGeneralIA_2026_12_10` | Ley General para Regular y Fomentar el Uso de la Inteligencia Artificial en México (240 arts., 14 títulos, 11 transitorios) | `LXVI/3PPO-383/165643` (Senado) | `2026-12-10` | `2026-12-11T18:32:22Z` | Level-1 structural audit (6 zero-axiom theorems): 144 internal citations in range (`1..240`); 48/49 named federal laws live; **1 abrogated law** (`Art. 9 #18`); **8 articles** with restarted `I..N` fraction lists |
| `Iniciativas.LeyGeneralIA_2026_12_10_StressTest` | Same snapshot (Level-3 / Level-3.5 adversarial stress-test) | `LXVI/3PPO-383/165643` (Senado) | `2026-12-10` | `2026-12-11T18:32:22Z` | 10 theorems (standard axioms only): infinite cure loop (`Arts. 226/230/231/239`), deploy-unclassified dominance (`Arts. 144/150/227`), `Art. 235` vs `Art. 236` unsat, GPAI accountability vacuum (`Arts. 166/180/185`), financial silent veto & electoral deepfake deadlock (`Arts. 157/161`), Cohort B Day-1 cliff & pocket veto (`Trans. 7/11`), `Art. 8` binary-vs-ternary contradiction, and Day-1 `CPEUM Art. 73` enablement gap |
