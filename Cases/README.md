# Quarantined Topical Case Studies (`Cases/`)

This directory holds **topical and reader-requested cross-instrument legal case studies** formalized in Lean.

## Quarantine Rules

1. **Strict separation from core enacted-corpus metrics:** `Cases` is a separate `[[lean_lib]]` in `lakefile.toml`. It is never imported by `MxLaw.lean`, never counted in `summary.json` (`824` enacted laws, `130` core theorems), and never mixed into `faults/unified/` (`1,096` enacted-law faults) or `Iniciativas/` (unapproved bills).
2. **Direct corpus anchoring:** Every case study imports the relevant pinned `MxLaw.Gen.L_*` declarations and records exact `compiler_urn` and `body_sha256` digests from the pinned `radar-normativo-mx` snapshot (`46852ba75a7f9726650eefe7ed6dc04ad3d8cfa8`).
3. **Explicit epistemic boundary:** Case studies check only machine-verifiable textual, structural, chronological, and scope properties across official texts. They do not make political value judgments, do not substitute for legal advice, and do not claim to exhaust regulations outside the pinned corpus.
4. **Same Lean kernel standard:** All theorems in `Cases/*.lean` are verified by `AuditCases.lean` via `bash tools/audit.sh` with zero `sorry`, zero `native_decide`, and standard Lean axioms only (`propext`, `Classical.choice`, `Quot.sound`).

## Tracked Cases

| Module | Topic | Manifest | Theorems |
| --- | --- | --- | --- |
| `Cases.LeyAgraria_PueblosAfromexicanos` | Ley Agraria (`2025-11-14`), CPEUM Art. 2o (`2024-09-30`), and 4 agrarian *Reglamentos* on indigenous and Afro-Mexican communities | `reviews/cases/ley_agraria_pueblos_afromexicanos.json` | 6 theorems (standard axioms only): pinned corpus anchors, `Art. 164` vs. `Art. 106` internal scope asymmetry, `RITA 2026-09-14` downward regulatory drop, `Art. 106` stale 1992 `Art. 4o` constitutional pointer, Transitorio Tercero 180-day deadline check, and 3 pre-2013 *Reglamentos* (`0` coverage + 12 active SRA citations) |
