# Mexican Law Canonical Registry & Read-Only MCP Server (`mx-law-verifier`)

Connect any MCP-compatible AI client to a deterministic, read-only local registry of **824 Mexican laws**, **304,132 units**, **835,714 canonical sub-article nodes** (`apartado`, `fracción`, `inciso`, `párrafo`) with exact SHA-256 hashes, **152,676 resolved citation edges**, and **1,085 verified Nivel 0-3 faults** with `legal_status` triage.

Zero external Python dependencies: `tools/mcp_server.py` uses only the Python 3.11+ standard library and opens the SQLite database strictly in read-only mode (`mode=ro`). Compatible with schema v1 and schema v2 registry databases (requesting the `legal_status` filter on a schema v1 database returns an explicit unsupported-filter error instead of silently ignoring it).

## Quick start (30 seconds)

1. Download the latest compressed registry bundle from [GitHub Releases](https://github.com/CoyStan/lean-mexican-law/releases):

```bash
curl -fsSLO https://github.com/CoyStan/lean-mexican-law/releases/latest/download/mx_law_registry.sqlite.zst
curl -fsSLO https://github.com/CoyStan/lean-mexican-law/releases/latest/download/SHA256SUMS.txt
sha256sum --ignore-missing -c SHA256SUMS.txt
zstd -d mx_law_registry.sqlite.zst
```

2. Configure your MCP client (example JSON config):

```json
{
  "mcpServers": {
    "mx-law-verifier": {
      "command": "python3",
      "args": [
        "/path/to/lean-mexican-law/tools/mcp_server.py",
        "--db",
        "/path/to/mx_law_registry.sqlite"
      ]
    }
  }
}
```

## Available MCP tools

| Tool | Purpose |
| --- | --- |
| `resolve_urn` | Resolve any `law_urn`, `compiler_urn`, `radar_urn`, sub-article `node_urn`, or `(law_id, unit_id)` to exact metadata, lifecycle status, SHA-256 hashes, and verbatim official text. |
| `list_subarticles` | List all canonical `apartado`, `fraction`, `inciso`, and `paragraph` `node_urn`s inside an article. |
| `citations_to` | Return active incoming citations across the 824-law corpus pointing to a target article (including canonical citation `correction` metadata when present). |
| `search_faults` | Search all 1,085 verified Nivel 0-3 faults by `law_id`, `family`, epistemic `basis` (`proved`, `mechanical`, `reading`), `legal_status` (`open_defect`, `pending_vacatio_legis`, `resolved_by_transitorio`, `orphan_sanction_inapplicable`, `resolved_by_jurisprudence`, `contested_interpretation`), or text query. |
| `verify_text_hash` | Cryptographically check whether a quoted excerpt matches the official pinned `raw_sha256` or `norm_sha256` at a given URN. |
| `check_reform_impact` | Compute deterministic citation blast radius and composed sequential paragraph-shift collisions (apartado-aware) for proposed reform operations, returning content-addressed `receipt_id`, `impact_summary_id`, and `input_digest`. |
| `find_relocated_nodes` | Find exact normalized-text (`norm_sha256`) matches across all 835,714 sub-article nodes to trace provisions relocated intra-article, cross-article, or cross-law. |

## Evaluation tools

Four more tools run the compiled Lean calculator and return its report. They need `lake build mxlaw-calc` and not the registry. Inputs, report and limits: [CALCULATOR_MCP.md](CALCULATOR_MCP.md).

| Tool | Purpose |
| --- | --- |
| `eval_isr_payroll_2026` | Monthly withholding on wages for February to December 2026, with the subsidy cliff. |
| `eval_jornada_2027` | Ordinary, double and triple hours of a week from 2026 to 2030 under each open reading. |
| `eval_liquidacion_laboral` | Severance and final pay for separations from 2026-02-01 to 2027-01-31. |
| `eval_apologia_33` | One act of expression against one of the 33 penal codes, or all of them, under three readings. |

## Legal boundary

Every response of the registry tools carries the pinned `base_commit`, `snapshot_sha256`, and a disclaimer: outputs represent structural and arithmetic verification against a dated official snapshot, not legal advice, compliance determinations, or statements of vigencia.
