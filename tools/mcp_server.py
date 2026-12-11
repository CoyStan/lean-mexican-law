#!/usr/bin/env python3
"""Read-only Model Context Protocol (MCP) JSON-RPC 2.0 server over stdio for Mexican law verification.

Pure Python 3.11+ stdlib (zero external dependencies). Reads the released canonical SQLite registry
(`mx_law_registry.sqlite`, downloadable from GitHub Releases) in strict read-only mode (`mode=ro`).

Usage:
  python3 tools/mcp_server.py --db /path/to/mx_law_registry.sqlite
  MX_LAW_REGISTRY_DB=/path/to/mx_law_registry.sqlite python3 tools/mcp_server.py
"""
import argparse
import hashlib
import json
import os
import re
import sqlite3
import sys
import unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_DB = Path(os.environ.get("MX_LAW_REGISTRY_DB") or (ROOT / "mx_law_registry.sqlite"))
PROTOCOL_VERSION = "2024-11-05"
SERVER_INFO = {"name": "mx-law-verifier", "version": "0.1.0"}


def _fold(text):
    return re.sub(r"\s+", " ", unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode().lower()).strip()


def _sha256_str(text):
    return hashlib.sha256(text.encode("utf8")).hexdigest()


def _slugify_frac(marker):
    return re.sub(r"[^a-z0-9]+", "-", _fold(marker)).strip("-")


SPANISH_ORDINALS = {
    "primer": 1, "primero": 1, "1": 1, "1o": 1,
    "segundo": 2, "2": 2, "2o": 2,
    "tercer": 3, "tercero": 3, "3": 3, "3o": 3,
    "cuarto": 4, "4": 4, "4o": 4,
    "quinto": 5, "5": 5, "5o": 5,
    "sexto": 6, "6": 6, "6o": 6,
    "septimo": 7, "7": 7, "7o": 7,
    "octavo": 8, "8": 8, "8o": 8,
    "noveno": 9, "9": 9, "9o": 9,
    "decimo": 10, "10": 10, "10o": 10,
    "decimo primer": 11, "decimo primero": 11, "decimoprimer": 11, "decimoprimero": 11, "undecimo": 11, "11": 11,
    "decimo segundo": 12, "decimosegundo": 12, "duodecimo": 12, "12": 12,
    "decimo tercer": 13, "decimo tercero": 13, "decimotercer": 13, "decimotercero": 13, "13": 13,
    "decimo cuarto": 14, "decimocuarto": 14, "14": 14,
    "decimo quinto": 15, "decimoquinto": 15, "15": 15,
    "decimo sexto": 16, "decimosexto": 16, "16": 16,
    "decimo septimo": 17, "decimoseptimo": 17, "17": 17,
    "decimo octavo": 18, "decimooctavo": 18, "18": 18,
    "decimo noveno": 19, "decimonoveno": 19, "19": 19,
    "vigesimo": 20, "20": 20,
}
_ORD_ALT = "|".join(re.escape(k) for k in sorted(SPANISH_ORDINALS, key=len, reverse=True))
_PARA_BEFORE = re.compile(rf"\b({_ORD_ALT})\s+parrafos?\b")
_PARA_AFTER = re.compile(rf"\bparrafos?\s+({_ORD_ALT})(?:\s*(?:,|y|e)\s*({_ORD_ALT}))*")
_FRAC_CITE = re.compile(
    r"\bfraccion(?:es)?\s+([ivxlcdm]+(?:\s*(?:bis|ter|quater|quinquies|sexies|septies|octies|nonies)(?:\s+\d+)?)?"
    r"(?:\s*(?:,|y|e|a|al)\s*[ivxlcdm]+(?:\s*(?:bis|ter|quater|quinquies|sexies|septies|octies|nonies)(?:\s+\d+)?)?)*)\b"
)
_FRAC_RANGE = re.compile(r"\b([ivxlcdm]+)\s+(?:a|al)\s+([ivxlcdm]+)\b")
_ROMAN = re.compile(r"\b([ivxlcdm]+(?:\s+(?:bis|ter|quater|quinquies|sexies|septies|octies|nonies)(?:\s+\d+)?)?)\b")
_RVAL = {"i": 1, "v": 5, "x": 10, "l": 50, "c": 100, "d": 500, "m": 1000}


def _roman_to_int(s):
    if not s or any(c not in _RVAL for c in s):
        return None
    t, p = 0, 0
    for c in reversed(s):
        v = _RVAL[c]
        t = t - v if v < p else t + v
        p = v
    return t if 1 <= t <= 200 else None


def _int_to_roman(n):
    out = []
    for v, sym in ((100, "c"), (90, "xc"), (50, "l"), (40, "xl"), (10, "x"), (9, "ix"), (5, "v"), (4, "iv"), (1, "i")):
        while n >= v:
            out.append(sym)
            n -= v
    return "".join(out)


def _extract_fracs(ctx):
    f = _fold(ctx)
    found = set()
    for m in _FRAC_CITE.finditer(f):
        g = m.group(1)
        for lo_s, hi_s in _FRAC_RANGE.findall(g):
            lo, hi = _roman_to_int(lo_s), _roman_to_int(hi_s)
            if lo and hi and lo < hi and hi - lo <= 30:
                for k in range(lo, hi + 1):
                    found.add(_int_to_roman(k))
        for tok in _ROMAN.findall(g):
            if tok not in ("y", "e", "a", "al"):
                found.add(_slugify_frac(tok))
    return found


def _extract_paras(ctx):
    f = _fold(ctx)
    found = set()
    for m in _PARA_BEFORE.finditer(f):
        found.add(SPANISH_ORDINALS[m.group(1)])
    for m in _PARA_AFTER.finditer(f):
        for tok in re.findall(rf"\b({_ORD_ALT})\b", f[m.start():m.end()]):
            found.add(SPANISH_ORDINALS[tok])
    return found


TOOLS = [
    {
        "name": "resolve_urn",
        "description": "Resolve any Mexican law_urn, compiler_urn, radar_urn, sub-article node_urn, or (law_id, unit_id) to canonical metadata, lifecycle status, SHA-256 hashes, and exact verbatim official text.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "urn": {"type": "string", "description": "Canonical law_urn, compiler_urn, radar_urn, or sub-article node_urn"},
                "law_id": {"type": "string", "description": "Optional law_id (used with unit_id when urn is omitted)"},
                "unit_id": {"type": "string", "description": "Optional unit_id such as article:95 (used with law_id)"},
            },
        },
    },
    {
        "name": "list_subarticles",
        "description": "List all canonical sub-article nodes (apartado, fraction, inciso, paragraph) with node_urns, lifecycle status, and text hashes for a Mexican legal article or transitory unit.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "compiler_urn": {"type": "string"},
                "law_id": {"type": "string"},
                "unit_id": {"type": "string"},
            },
        },
    },
    {
        "name": "citations_to",
        "description": "Return active incoming citations across the 824-law Mexican legal corpus that point to a target article (blast radius).",
        "inputSchema": {
            "type": "object",
            "properties": {
                "compiler_urn": {"type": "string"},
                "law_id": {"type": "string"},
                "unit_id": {"type": "string"},
                "limit": {"type": "integer", "minimum": 1, "maximum": 200, "default": 50},
            },
        },
    },
    {
        "name": "search_faults",
        "description": "Query the unified verified Mexican legal fault registry (Nivel 0-3) by law_id, family, epistemic basis (proved, mechanical, reading), or text query.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "law_id": {"type": "string"},
                "family": {"type": "string", "enum": ["reference", "numbering", "logic", "outdated", "wording"]},
                "basis": {"type": "string", "enum": ["proved", "mechanical", "reading"]},
                "query": {"type": "string"},
                "limit": {"type": "integer", "minimum": 1, "maximum": 200, "default": 50},
            },
        },
    },
    {
        "name": "verify_text_hash",
        "description": "Cryptographically verify whether a supplied text excerpt matches the official pinned raw_sha256 or norm_sha256 at a canonical compiler_urn or sub-article node_urn.",
        "inputSchema": {
            "type": "object",
            "required": ["urn", "text"],
            "properties": {
                "urn": {"type": "string", "description": "compiler_urn or sub-article node_urn"},
                "text": {"type": "string", "description": "Text excerpt to verify against the pinned official snapshot"},
            },
        },
    },
    {
        "name": "check_reform_impact",
        "description": "Compute deterministic structural blast radius (broken citations and paragraph-shift collisions) for proposed reform operations against the 824-law corpus, returning a content-addressed receipt_id.",
        "inputSchema": {
            "type": "object",
            "required": ["operations"],
            "properties": {
                "title": {"type": "string"},
                "operations": {
                    "type": "array",
                    "minItems": 1,
                    "items": {
                        "type": "object",
                        "required": ["op", "law_id", "unit_id"],
                        "properties": {
                            "op": {"type": "string", "enum": ["repeal_article", "repeal_fraction", "insert_paragraph"]},
                            "law_id": {"type": "string"},
                            "unit_id": {"type": "string"},
                            "fraction": {"type": "string"},
                            "at_ordinal": {"type": "integer", "minimum": 1},
                        },
                    },
                },
            },
        },
    },
]


class RegistryServer:
    def __init__(self, db_path: Path):
        if not db_path.exists():
            raise FileNotFoundError(
                f"Canonical registry SQLite not found: {db_path}. "
                "Download mx_law_registry.sqlite.zst from GitHub Releases and decompress with `zstd -d`."
            )
        self.con = sqlite3.connect(f"file:{db_path.resolve()}?mode=ro", uri=True)
        self.con.row_factory = sqlite3.Row
        self.meta = dict(self.con.execute("SELECT key, value FROM meta").fetchall())

    def _envelope(self, data):
        return {
            "base_commit": self.meta["base_commit"],
            "snapshot_sha256": self.meta["snapshot_sha256"],
            "disclaimer": self.meta["disclaimer"],
            **data,
        }

    def _lookup_compiler_urn(self, args):
        if args.get("compiler_urn"):
            return args["compiler_urn"]
        if args.get("law_id") and args.get("unit_id"):
            row = self.con.execute(
                "SELECT compiler_urn FROM units WHERE law_id = ? AND unit_id = ?",
                (args["law_id"], args["unit_id"]),
            ).fetchone()
            if row:
                return row["compiler_urn"]
        return None

    def tool_resolve_urn(self, args):
        urn = args.get("urn")
        if not urn and args.get("law_id") and args.get("unit_id"):
            urn = self._lookup_compiler_urn(args)
        if not urn:
            return self._envelope({"found": False, "error": "Provide urn or (law_id, unit_id)"})

        if "~" in urn:
            row = self.con.execute(
                "SELECT n.*, u.body_text FROM subarticle_nodes n JOIN units u ON u.compiler_urn = n.compiler_urn WHERE n.node_urn = ?",
                (urn,),
            ).fetchone()
            if not row:
                return self._envelope({"found": False, "urn": urn})
            s0, s1 = row["start_offset"], row["end_offset"]
            text = row["body_text"][s0:s1].strip() if (s0 is not None and s1 is not None) else ""
            return self._envelope({
                "found": True,
                "entity_kind": "subarticle_node",
                "node_urn": row["node_urn"],
                "compiler_urn": row["compiler_urn"],
                "law_id": row["law_id"],
                "unit_id": row["unit_id"],
                "block_type": row["block_type"],
                "apartado": row["apartado"],
                "parent_fraction_marker": row["parent_fraction_marker"],
                "marker": row["marker"],
                "para_ordinal": row["para_ordinal"],
                "sub_path": row["sub_path"],
                "lifecycle_status": row["lifecycle_status"],
                "is_repealed": bool(row["is_repealed"]),
                "raw_sha256": row["raw_sha256"],
                "norm_sha256": row["norm_sha256"],
                "text": text,
            })

        if "!" in urn:
            row = self.con.execute(
                "SELECT * FROM units WHERE compiler_urn = ? OR radar_urn = ? LIMIT 1",
                (urn, urn),
            ).fetchone()
            if not row:
                return self._envelope({"found": False, "urn": urn})
            return self._envelope({
                "found": True,
                "entity_kind": "unit",
                "compiler_urn": row["compiler_urn"],
                "radar_urn": row["radar_urn"],
                "law_id": row["law_id"],
                "unit_id": row["unit_id"],
                "unit_kind": row["unit_kind"],
                "lifecycle_status": row["lifecycle_status"],
                "is_repealed": bool(row["is_repealed"]),
                "body_sha256": row["body_sha256"],
                "norm_sha256": _sha256_str(_fold(row["body_text"].strip())),
                "body_text": row["body_text"],
            })

        row = self.con.execute("SELECT * FROM laws WHERE urn = ? OR law_id = ? LIMIT 1", (urn, urn)).fetchone()
        if not row:
            return self._envelope({"found": False, "urn": urn})
        return self._envelope({"found": True, "entity_kind": "law", **dict(row)})

    def tool_list_subarticles(self, args):
        comp_urn = self._lookup_compiler_urn(args)
        if not comp_urn:
            return self._envelope({"found": False, "nodes": []})
        u = self.con.execute("SELECT body_text, lifecycle_status FROM units WHERE compiler_urn = ?", (comp_urn,)).fetchone()
        if not u:
            return self._envelope({"found": False, "compiler_urn": comp_urn, "nodes": []})
        rows = self.con.execute(
            "SELECT node_urn, block_index, block_type, apartado, parent_fraction_marker, marker, para_ordinal, "
            "sub_path, identity_rule, lifecycle_status, is_repealed, start_offset, end_offset, raw_sha256, norm_sha256 "
            "FROM subarticle_nodes WHERE compiler_urn = ? ORDER BY block_index",
            (comp_urn,),
        ).fetchall()
        body = u["body_text"]
        nodes = []
        for r in rows:
            s0, s1 = r["start_offset"], r["end_offset"]
            preview = body[s0:s1].strip()[:140] if (s0 is not None and s1 is not None) else ""
            nodes.append({
                "node_urn": r["node_urn"],
                "block_type": r["block_type"],
                "apartado": r["apartado"],
                "parent_fraction_marker": r["parent_fraction_marker"],
                "marker": r["marker"],
                "para_ordinal": r["para_ordinal"],
                "sub_path": r["sub_path"],
                "lifecycle_status": r["lifecycle_status"],
                "is_repealed": bool(r["is_repealed"]),
                "raw_sha256": r["raw_sha256"],
                "norm_sha256": r["norm_sha256"],
                "preview": preview,
            })
        return self._envelope({"found": True, "compiler_urn": comp_urn, "unit_lifecycle_status": u["lifecycle_status"], "count": len(nodes), "nodes": nodes})

    def tool_citations_to(self, args):
        comp_urn = self._lookup_compiler_urn(args)
        limit = max(1, min(int(args.get("limit", 50)), 200))
        if not comp_urn:
            return self._envelope({"found": False, "total_active_citations": 0, "citations": []})
        total = self.con.execute(
            "SELECT COUNT(*) FROM edges e JOIN units u ON u.compiler_urn = e.source_compiler_urn "
            "WHERE e.target_compiler_urn = ? AND u.is_repealed = 0",
            (comp_urn,),
        ).fetchone()[0]
        rows = self.con.execute(
            "SELECT e.source_compiler_urn, e.source_law_id, e.source_unit_id, u.unit_kind, e.relation, e.confidence_tier, e.span_text "
            "FROM edges e JOIN units u ON u.compiler_urn = e.source_compiler_urn "
            "WHERE e.target_compiler_urn = ? AND u.is_repealed = 0 "
            "ORDER BY e.source_law_id, e.source_unit_id, e.edge_id LIMIT ?",
            (comp_urn, limit),
        ).fetchall()
        return self._envelope({
            "found": True,
            "target_compiler_urn": comp_urn,
            "total_active_citations": total,
            "returned": len(rows),
            "citations": [dict(r) for r in rows],
        })

    def tool_search_faults(self, args):
        limit = max(1, min(int(args.get("limit", 50)), 200))
        clauses = []
        params = []
        for col in ("law_id", "family", "basis"):
            if args.get(col):
                clauses.append(f"{col} = ?")
                params.append(args[col])
        if args.get("query"):
            q = f"%{args['query'].lower()}%"
            clauses.append("(LOWER(title) LIKE ? OR LOWER(summary) LIKE ? OR LOWER(quote) LIKE ? OR LOWER(unit_id) LIKE ?)")
            params.extend([q, q, q, q])
        where = ("WHERE " + " AND ".join(clauses)) if clauses else ""
        total = self.con.execute(f"SELECT COUNT(*) FROM faults {where}", params).fetchone()[0]
        rows = self.con.execute(
            f"SELECT fault_id, family, kind, basis, law_id, unit_id, target_law_id, cited_key, cited_fraccion, "
            f"title, summary, quote, official_dates, verified_date, source_file, lean_theorem "
            f"FROM faults {where} ORDER BY family, basis, law_id, unit_id, fault_id LIMIT ?",
            [*params, limit],
        ).fetchall()
        return self._envelope({"total_matches": total, "returned": len(rows), "faults": [dict(r) for r in rows]})

    def tool_verify_text_hash(self, args):
        urn = args["urn"]
        supplied = args["text"].strip()
        sup_raw = _sha256_str(supplied)
        sup_norm = _sha256_str(_fold(supplied))
        res = self.tool_resolve_urn({"urn": urn})
        if not res.get("found"):
            return self._envelope({"found": False, "urn": urn, "exact_match": False, "normalized_match": False})
        if res["entity_kind"] == "subarticle_node":
            off_raw, off_norm = res["raw_sha256"], res["norm_sha256"]
        elif res["entity_kind"] == "unit":
            off_raw, off_norm = res["body_sha256"], res["norm_sha256"]
        else:
            return self._envelope({"found": True, "urn": urn, "error": "verify_text_hash expects a unit or sub-article URN"})
        return self._envelope({
            "found": True,
            "urn": urn,
            "entity_kind": res["entity_kind"],
            "lifecycle_status": res["lifecycle_status"],
            "exact_match": sup_raw == off_raw,
            "normalized_match": sup_norm == off_norm,
            "official_raw_sha256": off_raw,
            "official_norm_sha256": off_norm,
            "supplied_raw_sha256": sup_raw,
            "supplied_norm_sha256": sup_norm,
        })

    def tool_check_reform_impact(self, args):
        ops = args["operations"]
        findings = []
        seen = set()
        affected_urns = []

        for op in ops:
            kind = op["op"]
            comp_urn = self._lookup_compiler_urn(op)
            if not comp_urn:
                return self._envelope({"error": f"target not found: {op['law_id']} {op['unit_id']}"})
            affected_urns.append(comp_urn)
            edges = self.con.execute(
                "SELECT e.source_compiler_urn, e.source_law_id, e.source_unit_id, e.span_start, e.span_end, e.span_text, "
                "u.unit_kind, u.body_text FROM edges e JOIN units u ON u.compiler_urn = e.source_compiler_urn "
                "WHERE e.target_compiler_urn = ? AND u.is_repealed = 0 ORDER BY e.source_law_id, e.source_unit_id, e.edge_id",
                (comp_urn,),
            ).fetchall()

            if kind == "repeal_article":
                for e in edges:
                    if e["source_compiler_urn"] == comp_urn:
                        continue
                    key = ("broken_unit_citation", e["source_compiler_urn"], comp_urn)
                    if key in seen:
                        continue
                    seen.add(key)
                    findings.append({
                        "kind": "broken_unit_citation",
                        "severity": "low" if e["unit_kind"] == "transitory" else "high",
                        "source_compiler_urn": e["source_compiler_urn"],
                        "target_compiler_urn": comp_urn,
                        "target_node_urn": None,
                        "summary": f"{e['source_law_id']} {e['source_unit_id']} cites {op['law_id']} {op['unit_id']}, which would be repealed.",
                    })
            elif kind == "repeal_fraction":
                slug = _slugify_frac(op["fraction"])
                target_node = f"{comp_urn}~fr-{slug}"
                for e in edges:
                    s0, s1 = e["span_start"], e["span_end"]
                    ctx = e["body_text"][max(0, s0 - 85):min(len(e["body_text"]), s1 + 95)] if (s0 is not None and s1 is not None) else (e["span_text"] or "")
                    if slug in _extract_fracs(ctx):
                        key = ("broken_fraction_citation", e["source_compiler_urn"], target_node)
                        if key in seen:
                            continue
                        seen.add(key)
                        findings.append({
                            "kind": "broken_fraction_citation",
                            "severity": "low" if e["unit_kind"] == "transitory" else "high",
                            "source_compiler_urn": e["source_compiler_urn"],
                            "target_compiler_urn": comp_urn,
                            "target_node_urn": target_node,
                            "summary": f"{e['source_law_id']} {e['source_unit_id']} cites fraction {slug.upper()} of {op['law_id']} {op['unit_id']}, which would be repealed.",
                        })
            elif kind == "insert_paragraph":
                at_ord = int(op["at_ordinal"])
                max_p = self.con.execute(
                    "SELECT COALESCE(MAX(para_ordinal), 0) FROM subarticle_nodes "
                    "WHERE compiler_urn = ? AND block_type = 'paragraph' AND apartado IS NULL AND parent_fraction_marker IS NULL",
                    (comp_urn,),
                ).fetchone()[0]
                shifted = set(range(at_ord, max_p + 1))
                for e in edges:
                    s0, s1 = e["span_start"], e["span_end"]
                    ctx = e["body_text"][max(0, s0 - 85):min(len(e["body_text"]), s1 + 95)] if (s0 is not None and s1 is not None) else (e["span_text"] or "")
                    for p_ord in sorted(_extract_paras(ctx) & shifted):
                        key = ("paragraph_shift_collision", e["source_compiler_urn"], f"{comp_urn}~p-{p_ord}")
                        if key in seen:
                            continue
                        seen.add(key)
                        findings.append({
                            "kind": "paragraph_shift_collision",
                            "severity": "low" if e["unit_kind"] == "transitory" else "high",
                            "source_compiler_urn": e["source_compiler_urn"],
                            "target_compiler_urn": comp_urn,
                            "target_node_urn": f"{comp_urn}~p-{p_ord + 1}",
                            "summary": f"{e['source_law_id']} {e['source_unit_id']} cites paragraph {p_ord} of {op['law_id']} {op['unit_id']}, which shifts to p-{p_ord + 1}.",
                        })

        findings.sort(key=lambda f: (f["severity"], f["kind"], f["source_compiler_urn"], f["target_node_urn"] or ""))
        payload = {
            "base_commit": self.meta["base_commit"],
            "title": args.get("title") or "Proposed reform impact check",
            "affected_compiler_urns": sorted(set(affected_urns)),
            "verdict": "findings_detected" if any(f["severity"] == "high" for f in findings) else "clean",
            "findings_count": len(findings),
            "findings": findings,
        }
        rcpt_hash = _sha256_str(json.dumps(payload, sort_keys=True, ensure_ascii=False, separators=(",", ":")))[:16]
        return self._envelope({"receipt_id": f"rcpt:{rcpt_hash}", **payload})

    def handle_request(self, req):
        method = req.get("method")
        req_id = req.get("id")
        params = req.get("params") or {}

        if method == "notifications/initialized":
            return None
        if method == "ping":
            return {"jsonrpc": "2.0", "id": req_id, "result": {}}
        if method == "initialize":
            return {
                "jsonrpc": "2.0",
                "id": req_id,
                "result": {
                    "protocolVersion": PROTOCOL_VERSION,
                    "capabilities": {"tools": {}},
                    "serverInfo": SERVER_INFO,
                },
            }
        if method == "tools/list":
            return {"jsonrpc": "2.0", "id": req_id, "result": {"tools": TOOLS}}
        if method == "tools/call":
            name = params.get("name")
            arguments = params.get("arguments") or {}
            dispatch = {
                "resolve_urn": self.tool_resolve_urn,
                "list_subarticles": self.tool_list_subarticles,
                "citations_to": self.tool_citations_to,
                "search_faults": self.tool_search_faults,
                "verify_text_hash": self.tool_verify_text_hash,
                "check_reform_impact": self.tool_check_reform_impact,
            }
            if name not in dispatch:
                return {"jsonrpc": "2.0", "id": req_id, "error": {"code": -32601, "message": f"Unknown tool: {name}"}}
            result = dispatch[name](arguments)
            return {
                "jsonrpc": "2.0",
                "id": req_id,
                "result": {"content": [{"type": "text", "text": json.dumps(result, ensure_ascii=False)}]},
            }
        return {"jsonrpc": "2.0", "id": req_id, "error": {"code": -32601, "message": f"Method not found: {method}"}}


def serve_stdio(db_path: Path):
    srv = RegistryServer(db_path)
    for raw_line in sys.stdin:
        line = raw_line.strip()
        if not line:
            continue
        req = json.loads(line)
        resp = srv.handle_request(req)
        if resp is not None:
            sys.stdout.write(json.dumps(resp, ensure_ascii=False) + "\n")
            sys.stdout.flush()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Read-only MCP stdio server for Mexican law canonical URN and fault verification.")
    parser.add_argument("--db", type=Path, default=DEFAULT_DB, help="path to mx_law_registry.sqlite")
    serve_stdio(parser.parse_args().db)
