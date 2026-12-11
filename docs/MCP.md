# Mexican Law Canonical Registry & Read-Only MCP Server (`mx-law-verifier`)

Connect any MCP-compatible AI client to a deterministic, read-only local registry of **824 Mexican laws**, **304,129 units**, **835,709 canonical sub-article nodes** (`apartado`, `fracción`, `inciso`, `párrafo`) with exact SHA-256 hashes, **152,667 citation edges**, and **1,096 verified Nivel 0-3 faults**.

Zero external Python dependencies: `tools/mcp_server.py` uses only the Python 3.11+ standard library and opens the SQLite database strictly in read-only mode (`mode=ro`).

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
| `citations_to` | Return active incoming citations across the 824-law corpus pointing to a target article. |
| `search_faults` | Search all 1,096 verified Nivel 0-3 faults by `law_id`, `family`, epistemic `basis` (`proved`, `mechanical`, `reading`), or text query. |
| `verify_text_hash` | Cryptographically check whether a quoted excerpt matches the official pinned `raw_sha256` or `norm_sha256` at a given URN. |
| `check_reform_impact` | Compute deterministic citation blast radius and paragraph-shift collisions for proposed reform operations, returning a content-addressed `receipt_id`. |

## Legal boundary

Every response carries the pinned `base_commit`, `snapshot_sha256`, and a disclaimer: outputs represent structural and arithmetic verification against a dated official snapshot, not legal advice, compliance determinations, or statements of vigencia.
