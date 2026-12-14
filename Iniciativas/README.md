# Quarantined Pre-DOF Legislative Instruments (`Iniciativas/`)

This directory holds **pre-vote legislative bills (*iniciativas*) and ratified pre-DOF decrees** formalized in Lean as structural and behavioral audits before publication in the *Diario Oficial de la Federación* (DOF).

## Quarantine Rules

1. **Strict separation from enacted law:** `Iniciativas` is a separate `[[lean_lib]]` in `lakefile.toml` and is never imported by `MxLaw.lean`, never counted in `summary.json` (`824` enacted laws), and never mixed into `faults/unified/` (`1,096` enacted-law faults).
2. **Timestamped snapshots:** Every module name and manifest includes the official legislative date (`YYYY_MM_DD`), exact `gacetaId` / SIL identifier, UTC `snapshotTimestampUtc`, and `sourcePdfSha256`. Revised committee drafts (*dictámenes*) or returned *minutas* are recorded as dated snapshots rather than overwriting earlier ones.
3. **No cross-initiative verification:** Pre-DOF legislative texts are frequently amended or superseded during markup. Every module sets `crossInitiativeVerified := false` and verifies enacted-law citations **only** against the pinned 824-law corpus in `MxLaw`.
4. **Same Lean kernel standard:** All theorems in `Iniciativas/*.lean` are verified by `AuditIniciativas.lean` via `bash tools/audit.sh` with zero `sorry`, zero `native_decide`, and standard Lean axioms only.

## Tracked Pre-DOF Instruments

| Module | Instrument | Legislative Stage & Date | Gaceta / SIL | Snapshot UTC | Findings |
| --- | --- | --- | --- | --- | --- |
| `Iniciativas.LeyGeneralIA_2026_12_10` | Ley General para Regular y Fomentar el Uso de la Inteligencia Artificial en México (240 arts., 14 títulos, 11 transitorios) | Proposed bill (`2026-12-10`) | `LXVI/3PPO-383/165643` (Senado) | `2026-12-11T18:32:22Z` | Level-1 structural audit (6 zero-axiom theorems): 144 internal citations in range (`1..240`); 48/49 named federal laws live; **1 abrogated law** (`Art. 9 #18`); **8 articles** with restarted `I..N` fraction lists |
| `Iniciativas.LeyGeneralIA_2026_12_10_StressTest` | Same snapshot (Level-3 focused formal checks) | Proposed bill (`2026-12-10`) | `LXVI/3PPO-383/165643` (Senado) | `2026-12-11T18:32:22Z` | 2 theorems (standard axioms only): sequencing gap between Exposición de Motivos p. 15 (`CPEUM Art. 73`) and `Transitorio Primero`, plus positive consistency verification of `Art. 161` last-paragraph carve-out |
| `Iniciativas.ReformaSGMM_2026_12_10` | Reforma Integral de Seguros de Gastos Médicos Mayores (5 federal laws: `LFPC`, `LSCS`, `LISF`, `LPDUSF`, `LGS`) | Ratified by Deputies awaiting DOF (`2026-12-10`; Senate return `2026-12-09`) | `7185-I-1` Anexo I-1 (SIL `5233261`) | `2026-12-14T16:27:00Z` | 7 theorems (standard axioms only): 5-statute (`1,772`-article / `30` anchored articles) verification; textual deletion of `LISF Art. 201 fr. II` ¶2 (`dictamen jurídico` + CNSF delegation, marked `"Se elimina"` in Senate comparison table) breaking `fr. III`; cross-law sanction mismatch (`LPDUSF Art. 94 fr. XV Bis` → `LISF Art. 200 fr. VI inc. c`); `LFPC Art. 96` predecessor shift + `LFPC 24` / `LPDUSF 94` contradictory shift clauses; behavioral emergency-protocol model (`≤96h` vs. conditional unbounded exceptional branch + `Art. 114`/`116`/`119` & `LSCS 203 Ter IV`); `60/70/80` senior cap floors vs. underwriting & individual/collective scope; 10-endpoint `LISF 485` fine surge + `Art. 489` gap + `LPDUSF 94` comparators (`36⅔x` fr. VI / `55x` 2,000-unit bands); separated transitory clocks (`Day 1`, `180`, `181`, `361` conditional) |
