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
| `Iniciativas.LeyGeneralIA_2026_12_10_StressTest` | Same snapshot (Level-3 focused formal checks) | `LXVI/3PPO-383/165643` (Senado) | `2026-12-10` | `2026-12-11T18:32:22Z` | 2 theorems (standard axioms only): sequencing gap between Exposición de Motivos p. 15 (`CPEUM Art. 73`) and `Transitorio Primero`, plus positive consistency verification of `Art. 161` last-paragraph carve-out |
| `Iniciativas.ReformaSGMM_2026_12_10` | Reforma Integral de Seguros de Gastos Médicos Mayores (5 federal laws: `LFPC`, `LSCS`, `LISF`, `LPDUSF`, `LGS`; ratified by Deputies `2026-12-10`, awaiting DOF) | `7185-I-1` (Anexo I-1, SIL `5233261`) | `2026-12-10` | `2026-12-14T16:27:00Z` | 7 theorems (standard axioms only): 5-statute (`1,772`-article) corpus anchoring; accidental deletion of `LISF Art. 201 fr. II` ¶2 (`dictamen jurídico`) breaking `fr. III`; cross-law sanction mismatch (`LPDUSF Art. 94 fr. XV Bis` → `LISF Art. 200 fr. VI inc. c`); `LFPC Art. 96` paragraph-shift clash (`de oficio` vs. `a solicitud de CONDUSEF`); bounded (`≤96h`) vs. unbounded (`Art. 50 Ter` ¶3) emergency protocol; `60/70/80` senior age floors; `LISF Art. 485` / `LPDUSF Art. 94` fine surge; chained `180+180` `vacatio legis` clock |
