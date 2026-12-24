#!/usr/bin/env python3
"""Read-only Model Context Protocol (MCP) JSON-RPC 2.0 server over stdio for Mexican law verification.

Pure Python 3.11+ stdlib (zero external dependencies beyond the exported SQLite registry).
The seven registry tools are backed strictly by build/export/mx_law_registry.sqlite opened in
read-only mode. The four eval_* tools run the compiled Lean calculator (`lake build mxlaw-calc`) and
return its report as it is: no rule is computed in Python.

Usage:
  .venv/bin/python tools/mcp_server.py [--db build/export/mx_law_registry.sqlite] [--calc-bin PATH]
  python3 tools/mcp_server.py --calc-only     # only the eval_* tools, without the registry
"""
import argparse
import hashlib
import json
import re
import sqlite3
import subprocess
import sys
import unicodedata
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_DB = ROOT / "build" / "export" / "mx_law_registry.sqlite"
DEFAULT_CALC = ROOT / ".lake" / "build" / "bin" / "mxlaw-calc"
CALC_TIMEOUT_SECONDS = 30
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
_APARTADO_CITE = re.compile(r"\bapartados?\s+([a-d])(?:\s*(?:,|y|e)\s*([a-d]))*\b")
_RVAL = {"i": 1, "v": 5, "x": 10, "l": 50, "c": 100, "d": 500, "m": 1000}


def _extract_apartados(text):
    f = _fold(text)
    out = set()
    for m in _APARTADO_CITE.finditer(f):
        for ap in re.findall(r"\b([a-d])\b", m.group(0)):
            out.add(ap.upper())
    return out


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
                "legal_status": {
                    "type": "string",
                    "enum": ["open_defect", "resolved_by_jurisprudence", "contested_interpretation",
                             "pending_vacatio_legis", "resolved_by_transitorio", "orphan_sanction_inapplicable"],
                },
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
                            "apartado": {"type": "string", "description": "Optional apartado letter (A, B, C, D) for apartado-qualified articles"},
                            "at_ordinal": {"type": "integer", "minimum": 1},
                            "text": {"type": "string", "description": "Optional replacement or inserted text (bound into receipt input_digest)"},
                        },
                    },
                },
            },
        },
    },
    {
        "name": "find_relocated_nodes",
        "description": "Search across all 835,714 canonical sub-article nodes (824 Mexican laws) by exact norm_sha256 to trace where a provision or text excerpt appears in other articles or other laws.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "urn": {"type": "string", "description": "Optional sub-article node_urn whose norm_sha256 will be searched across the corpus"},
                "norm_sha256": {"type": "string", "description": "Optional 64-hex normalized SHA-256 digest"},
                "text": {"type": "string", "description": "Optional provision text to hash and match across all 824 laws"},
                "exclude_same_urn": {"type": "boolean", "default": True},
                "limit": {"type": "integer", "minimum": 1, "maximum": 100, "default": 25},
            },
        },
    },
]


def _cents(description, minimum=0):
    return {"type": "integer", "minimum": minimum, "description": f"{description}, in centavos (MXN 1.00 = 100)"}


def _flag(description):
    return {"type": "boolean", "default": False, "description": description}


def _date(description):
    return {"type": "string", "pattern": r"^\d{4}-\d{2}-\d{2}$", "description": f"{description}, YYYY-MM-DD"}


# One tool per calculator of MxLaw/Calc. The schema only describes the input: the binary validates it.
# tests/test_mcp_calculators.py checks that the fields are those that the binary accepts.
_CALC_NOTE = (
    " Runs proved Lean functions over pinned texts and returns the result, the facts used, the edition, the warnings on"
    " contested readings, the inputs that the model does not cover, and the theorem names. Not legal advice."
)
CALC_TOOLS = [
    {
        "name": "eval_isr_payroll_2026",
        "description": "Monthly income tax withholding on wages in Mexico for February to December 2026 (LISR Art. 96 and the employment subsidy), with the subsidy cliff flagged." + _CALC_NOTE,
        "inputSchema": {
            "type": "object",
            "required": ["gross_monthly_cents"],
            "additionalProperties": False,
            "properties": {
                "gross_monthly_cents": _cents("Taxable monthly pay", 1),
                "month": {"type": "integer", "minimum": 2, "maximum": 12, "description": "Month of 2026. January used another subsidy amount and is rejected."},
                "subsidy_eligible": {"type": "boolean", "default": True, "description": "Whether the payment gives a right to the employment subsidy"},
            },
        },
    },
    {
        "name": "eval_jornada_2027",
        "description": "Ordinary, double and triple hours of a working week in Mexico from 2026 to 2030, under each open reading of LFT Arts. 58 and 68, with the constitutional overtime limit." + _CALC_NOTE,
        "inputSchema": {
            "type": "object",
            "required": ["year"],
            "additionalProperties": False,
            "properties": {
                "year": {"type": "integer", "minimum": 2026, "maximum": 2030},
                "daily_half_hours": {"type": "array", "minItems": 1, "maxItems": 6, "items": {"type": "integer", "minimum": 0, "maximum": 48}, "description": "Half-hours worked each day, in order (8 hours = 16). Give this or weekly_half_hours."},
                "weekly_half_hours": {"type": "integer", "minimum": 0, "maximum": 288, "description": "Half-hours worked in the week, spread evenly over days_worked"},
                "days_worked": {"type": "integer", "minimum": 1, "maximum": 6, "default": 6, "description": "Only with weekly_half_hours"},
                "shift": {"type": "string", "enum": ["diurna", "nocturna", "mixta"], "default": "diurna"},
                "art_58_agreement": _flag("Whether there is a written agreement to distribute the week (LFT Art. 58)"),
            },
        },
    },
    {
        "name": "eval_liquidacion_laboral",
        "description": "Severance and final pay in Mexico for separations from 2026-02-01 to 2027-01-31: 90 days, 20 days per year, prima de antiguedad with its cap, aguinaldo, vacation, withholding and time limits." + _CALC_NOTE,
        "inputSchema": {
            "type": "object",
            "required": ["separation", "zone", "daily_salary_cents", "hire_date", "separation_date"],
            "additionalProperties": False,
            "properties": {
                "separation": {"type": "string", "enum": ["despido_injustificado", "renuncia_voluntaria", "rescision_imputable_al_patron"]},
                "zone": {"type": "string", "enum": ["general", "frontera_norte"], "description": "Minimum wage zone"},
                "daily_salary_cents": _cents("Daily base salary", 1),
                "hire_date": _date("First day of work"),
                "separation_date": _date("Day of separation"),
                "aguinaldo_days": {"type": "integer", "minimum": 15, "maximum": 365, "default": 15},
                "prima_vacacional_bps": {"type": "integer", "minimum": 2500, "maximum": 100000, "default": 2500, "description": "Vacation premium in basis points (25% = 2500)"},
                "pending_vacation_days": {"type": "integer", "minimum": 0, "maximum": 365, "default": 0},
                "pending_wages_cents": _cents("Wages owed"),
                "fixed_daily_benefits_cents": _cents("Other fixed benefits that integrate the daily salary"),
                "twenty_days_per_year": _flag("Add the 20 days per year of LFT Art. 50 fr. II"),
                "back_pay_months": {"type": "integer", "minimum": 0, "maximum": 240, "description": "Months from dismissal to payment. Needs back_pay_monthly_salary_cents."},
                "back_pay_monthly_salary_cents": _cents("Monthly salary for back pay", 1),
            },
        },
    },
    {
        "name": "eval_apologia_33",
        "description": "Whether an act of expression is reached by the offence of apologia del delito in one of the 33 Mexican penal codes or in all, under the printed text, after SCJN AI 48/2026 and under the incitement standard, with the penalty, the article and its drafting defects." + _CALC_NOTE,
        "inputSchema": {
            "type": "object",
            "required": ["jurisdiction", "is_public", "praises_crime", "incitement"],
            "additionalProperties": False,
            "properties": {
                "jurisdiction": {"type": "string", "description": "ALL, federal, or a state in snake_case, such as jalisco, nuevo_leon or ciudad_de_mexico"},
                "is_public": {"type": "boolean"},
                "praises_crime": {"type": "boolean", "description": "Whether the expression praises a crime. The tool does not read the work."},
                "incitement": {"type": "string", "enum": ["none", "indirect", "direct"]},
                "at_public_show": _flag("Performed at an event open to the public"),
                "is_music": _flag("Musical performance"),
                "cultural_purpose": _flag("Cultural or artistic purpose"),
                "critical_purpose": _flag("Informative, critical or social denunciation purpose"),
                "is_journalism": _flag("Journalism"),
                "is_information": _flag("Spreads information"),
                "vicio": {"type": "string", "enum": ["not_mentioned", "praised", "recommended"], "default": "not_mentioned"},
                "alludes_to_criminal_group": _flag("Mentions a criminal group"),
                "incites_serious_crime": _flag("The crime incited is determinate and its average penalty exceeds five years"),
                "crime_committed": _flag("The crime was committed"),
                "crime_min_days": {"type": "integer", "minimum": 0, "maximum": 100000, "description": "Minimum prison of the crime praised, in days (month = 30, year = 360). Used by Morelos Art. 246."},
                "crime_max_days": {"type": "integer", "minimum": 0, "maximum": 100000, "description": "Maximum prison of the crime praised, in days"},
            },
        },
    },
]


def run_calculator(binary: Path, tool: str, arguments: dict):
    """(report, is_error). The report is the JSON of `mxlaw-calc`, unchanged."""
    def unavailable(message):
        return {"status": "calculator_unavailable", "result": None, "message": message}, True

    request = json.dumps({"calculator": tool.removeprefix("eval_"), "input": arguments}, ensure_ascii=False)
    try:
        run = subprocess.run([str(binary)], input=request, capture_output=True, text=True, encoding="utf8", timeout=CALC_TIMEOUT_SECONDS)
    except subprocess.TimeoutExpired:
        return unavailable(f"mxlaw-calc did not finish in {CALC_TIMEOUT_SECONDS} seconds")
    except OSError as error:
        return unavailable(f"mxlaw-calc could not be run: {error}. Build it with: lake build mxlaw-calc")
    if run.returncode not in (0, 2, 3):
        return unavailable(f"mxlaw-calc ended with code {run.returncode}: {run.stderr.strip()[:500]}")
    try:
        report = json.loads(run.stdout)
    except json.JSONDecodeError:
        return unavailable(f"mxlaw-calc did not write JSON: {run.stdout[:200]!r}")
    return report, report["status"] == "invalid_input"


class RegistryServer:
    def __init__(self, db_path: Path | None, calc_binary: Path = DEFAULT_CALC):
        """Without `db_path` the server only has the eval_* tools."""
        self.calc_binary = calc_binary
        self.registry_tools = [] if db_path is None else TOOLS
        if db_path is None:
            return
        if not db_path.exists():
            raise FileNotFoundError(f"Canonical registry SQLite not found: {db_path}")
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
        raw_urn = args.get("compiler_urn")
        if raw_urn is not None:
            if not isinstance(raw_urn, str) or not raw_urn.strip():
                return None
            row = self.con.execute(
                "SELECT compiler_urn FROM units WHERE compiler_urn = ?",
                (raw_urn,),
            ).fetchone()
            return row["compiler_urn"] if row else None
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

        # 1. Sub-article node_urn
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

        # 2. Unit compiler_urn or radar_urn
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

        # 3. Law URN or law_id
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
        edge_cols = {r[1] for r in self.con.execute("PRAGMA table_info(edges)").fetchall()}
        corr_sel = ", e.correction" if "correction" in edge_cols else ""
        rows = self.con.execute(
            f"SELECT e.source_compiler_urn, e.source_law_id, e.source_unit_id, u.unit_kind, e.relation, e.confidence_tier, e.span_text{corr_sel} "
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
        fault_cols = {r[1] for r in self.con.execute("PRAGMA table_info(faults)").fetchall()}
        has_status = {"legal_status", "effective_date", "jurisprudence_ref"} <= fault_cols
        if args.get("legal_status") and not has_status:
            return self._envelope({
                "error": "legal_status filter requires registry schema v2 (database lacks faults.legal_status column)",
            })
        clauses = []
        params = []
        filter_cols = ("law_id", "family", "basis", "legal_status") if has_status else ("law_id", "family", "basis")
        for col in filter_cols:
            if args.get(col):
                clauses.append(f"{col} = ?")
                params.append(args[col])
        if args.get("query"):
            q = f"%{args['query'].lower()}%"
            clauses.append("(LOWER(title) LIKE ? OR LOWER(summary) LIKE ? OR LOWER(quote) LIKE ? OR LOWER(unit_id) LIKE ?)")
            params.extend([q, q, q, q])
        where = ("WHERE " + " AND ".join(clauses)) if clauses else ""
        total = self.con.execute(f"SELECT COUNT(*) FROM faults {where}", params).fetchone()[0]
        status_sel = "legal_status, effective_date, jurisprudence_ref, " if has_status else ""
        rows = self.con.execute(
            f"SELECT fault_id, family, kind, basis, {status_sel}law_id, unit_id, target_law_id, cited_key, cited_fraccion, "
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
        ops = args.get("operations")
        if not isinstance(ops, list) or not ops:
            return self._envelope({"error": "check_reform_impact requires a non-empty 'operations' list"})
        findings = []
        seen = set()
        affected_urns = []
        repealed_article_urns = set()

        # Track composed paragraph ordinal positions per (compiler_urn, apartado) so multiple
        # insert_paragraph operations on the same provision compose sequentially.
        para_positions = {}

        # Pre-validate all operations up front so invalid ops never emit partial or misleading receipts.
        supported_ops = {"repeal_article", "repeal_fraction", "insert_paragraph"}
        for idx, op in enumerate(ops):
            if not isinstance(op, dict):
                return self._envelope({"error": f"operation[{idx}] must be an object"})
            kind = op.get("op")
            if not isinstance(kind, str) or kind not in supported_ops:
                return self._envelope({"error": f"unsupported operation[{idx}]: {kind!r} (expected one of {sorted(supported_ops)})"})
            if not op.get("compiler_urn") and not (op.get("law_id") and op.get("unit_id")):
                return self._envelope({"error": f"operation[{idx}] requires (law_id, unit_id) or compiler_urn"})
            if kind == "repeal_fraction":
                frac = op.get("fraction")
                if not isinstance(frac, str) or not frac.strip():
                    return self._envelope({"error": f"operation[{idx}] repeal_fraction requires non-empty 'fraction'"})
            elif kind == "insert_paragraph":
                raw_ord = op.get("at_ordinal")
                if isinstance(raw_ord, bool) or not isinstance(raw_ord, int) or raw_ord < 1:
                    return self._envelope({"error": f"operation[{idx}] insert_paragraph requires integer 'at_ordinal' >= 1"})

        for op in ops:
            kind = op["op"]
            comp_urn = self._lookup_compiler_urn(op)
            if not comp_urn:
                target_desc = op.get("compiler_urn") or f"{op.get('law_id')} {op.get('unit_id')}"
                return self._envelope({"error": f"target not found: {target_desc}"})
            u_info = self.con.execute(
                "SELECT law_id, unit_id FROM units WHERE compiler_urn = ?", (comp_urn,)
            ).fetchone()
            op_law_id, op_unit_id = u_info["law_id"], u_info["unit_id"]
            affected_urns.append(comp_urn)
            edges = self.con.execute(
                "SELECT e.source_compiler_urn, e.source_law_id, e.source_unit_id, e.span_start, e.span_end, e.span_text, "
                "u.unit_kind, u.body_text FROM edges e JOIN units u ON u.compiler_urn = e.source_compiler_urn "
                "WHERE e.target_compiler_urn = ? AND u.is_repealed = 0 ORDER BY e.source_law_id, e.source_unit_id, e.edge_id",
                (comp_urn,),
            ).fetchall()

            if kind == "repeal_article":
                repealed_article_urns.add(comp_urn)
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
                        "summary": f"{e['source_law_id']} {e['source_unit_id']} cites {op_law_id} {op_unit_id}, which would be repealed.",
                    })
            elif kind == "repeal_fraction":
                slug = _slugify_frac(op["fraction"])
                ap = op.get("apartado")
                ap_norm = ap.strip().upper() if isinstance(ap, str) and ap.strip() else None
                if ap_norm:
                    target_sub = f"ap-{ap_norm.lower()}~fr-{slug}"
                    matches = self.con.execute(
                        "SELECT node_urn, apartado FROM subarticle_nodes WHERE compiler_urn = ? AND sub_path = ?",
                        (comp_urn, target_sub),
                    ).fetchall()
                else:
                    target_sub = f"fr-{slug}"
                    matches = self.con.execute(
                        "SELECT node_urn, apartado FROM subarticle_nodes WHERE compiler_urn = ? AND sub_path = ?",
                        (comp_urn, target_sub),
                    ).fetchall()
                    if not matches:
                        matches = self.con.execute(
                            "SELECT node_urn, apartado FROM subarticle_nodes WHERE compiler_urn = ? AND block_type = 'fraction' AND sub_path LIKE ?",
                            (comp_urn, f"%~fr-{slug}"),
                        ).fetchall()
                if not matches:
                    return self._envelope({"error": f"fraction target not found: {op_law_id} {op_unit_id} {target_sub}"})
                if len(matches) > 1:
                    return self._envelope({
                        "error": f"ambiguous apartado-qualified fraction target: specify 'apartado' for {op_law_id} {op_unit_id} fr-{slug}",
                        "candidates": [m[0] for m in matches],
                    })
                target_node = matches[0][0]
                resolved_ap = ap_norm or (matches[0][1].upper() if matches[0][1] else None)
                for e in edges:
                    s0, s1 = e["span_start"], e["span_end"]
                    ctx = e["body_text"][max(0, s0 - 85):min(len(e["body_text"]), s1 + 95)] if (s0 is not None and s1 is not None) else (e["span_text"] or "")
                    if slug not in _extract_fracs(ctx):
                        continue
                    cited_aps = _extract_apartados(ctx)
                    if resolved_ap and cited_aps and resolved_ap not in cited_aps:
                        continue
                    key = ("broken_fraction_citation", e["source_compiler_urn"], target_node)
                    if key in seen:
                        continue
                    seen.add(key)
                    ap_label = f" Apartado {resolved_ap}" if resolved_ap else ""
                    findings.append({
                        "kind": "broken_fraction_citation",
                        "severity": "low" if e["unit_kind"] == "transitory" else "high",
                        "source_compiler_urn": e["source_compiler_urn"],
                        "target_compiler_urn": comp_urn,
                        "target_node_urn": target_node,
                        "summary": f"{e['source_law_id']} {e['source_unit_id']} cites fraction {slug.upper()}{ap_label} of {op_law_id} {op_unit_id}, which would be repealed.",
                    })
            elif kind == "insert_paragraph":
                at_ord = int(op["at_ordinal"])
                ap = op.get("apartado")
                ap_norm = ap.strip().upper() if isinstance(ap, str) and ap.strip() else None
                scope_key = (comp_urn, ap_norm)
                if scope_key not in para_positions:
                    if ap_norm:
                        max_p = self.con.execute(
                            "SELECT COALESCE(MAX(para_ordinal), 0) FROM subarticle_nodes "
                            "WHERE compiler_urn = ? AND block_type = 'paragraph' AND apartado = ? AND parent_fraction_marker IS NULL",
                            (comp_urn, ap_norm),
                        ).fetchone()[0]
                    else:
                        max_p = self.con.execute(
                            "SELECT COALESCE(MAX(para_ordinal), 0) FROM subarticle_nodes "
                            "WHERE compiler_urn = ? AND block_type = 'paragraph' AND apartado IS NULL AND parent_fraction_marker IS NULL",
                            (comp_urn,),
                        ).fetchone()[0]
                    # Track mapping: original_ordinal -> current_ordinal (composed across ops)
                    para_positions[scope_key] = {p: p for p in range(1, max_p + 1)}
                pos_map = para_positions[scope_key]
                for orig_p, cur_p in list(pos_map.items()):
                    if cur_p >= at_ord:
                        pos_map[orig_p] = cur_p + 1

        # Emit composed paragraph-shift findings after all operations have composed;
        # whole-article repeal supersedes paragraph shifts on the same article.
        shifted_paragraphs = []
        for (comp_urn, ap_norm), pos_map in sorted(para_positions.items(), key=lambda item: (item[0][0], item[0][1] or "")):
            if comp_urn in repealed_article_urns:
                continue
            shifted_map = {orig_p: new_p for orig_p, new_p in pos_map.items() if new_p != orig_p}
            if not shifted_map:
                continue
            prefix = f"ap-{ap_norm.lower()}~" if ap_norm else ""
            for orig_p, new_p in sorted(shifted_map.items()):
                shifted_paragraphs.append({
                    "compiler_urn": comp_urn,
                    "apartado": ap_norm,
                    "old_node_urn": f"{comp_urn}~{prefix}p-{orig_p}",
                    "new_node_urn": f"{comp_urn}~{prefix}p-{new_p}",
                    "delta": new_p - orig_p,
                })
            u_meta = self.con.execute(
                "SELECT law_id, unit_id FROM units WHERE compiler_urn = ?", (comp_urn,)
            ).fetchone()
            edges = self.con.execute(
                "SELECT e.source_compiler_urn, e.source_law_id, e.source_unit_id, e.span_start, e.span_end, e.span_text, "
                "u.unit_kind, u.body_text FROM edges e JOIN units u ON u.compiler_urn = e.source_compiler_urn "
                "WHERE e.target_compiler_urn = ? AND u.is_repealed = 0 ORDER BY e.source_law_id, e.source_unit_id, e.edge_id",
                (comp_urn,),
            ).fetchall()
            for e in edges:
                s0, s1 = e["span_start"], e["span_end"]
                ctx = e["body_text"][max(0, s0 - 85):min(len(e["body_text"]), s1 + 95)] if (s0 is not None and s1 is not None) else (e["span_text"] or "")
                cited_aps = _extract_apartados(ctx)
                if ap_norm and cited_aps and ap_norm not in cited_aps:
                    continue
                for orig_p in sorted(_extract_paras(ctx) & set(shifted_map)):
                    new_p = shifted_map[orig_p]
                    key = ("paragraph_shift_collision", e["source_compiler_urn"], f"{comp_urn}~{prefix}p-{orig_p}")
                    if key in seen:
                        continue
                    seen.add(key)
                    findings.append({
                        "kind": "paragraph_shift_collision",
                        "severity": "low" if e["unit_kind"] == "transitory" else "high",
                        "source_compiler_urn": e["source_compiler_urn"],
                        "target_compiler_urn": comp_urn,
                        "target_node_urn": f"{comp_urn}~{prefix}p-{new_p}",
                        "summary": f"{e['source_law_id']} {e['source_unit_id']} cites paragraph {orig_p} of {u_meta['law_id']} {u_meta['unit_id']}, which shifts to {prefix}p-{new_p}.",
                    })

        findings.sort(key=lambda f: (f["severity"], f["kind"], f["source_compiler_urn"], f["target_node_urn"] or ""))
        title = args.get("title") or "Proposed reform impact check"
        canonical_input = {
            "engine": "mcp_server:v2",
            "base_commit": self.meta["base_commit"],
            "snapshot_sha256": self.meta.get("snapshot_sha256"),
            "title": title,
            "operations": ops,
        }
        input_digest = _sha256_str(json.dumps(canonical_input, sort_keys=True, ensure_ascii=False, separators=(",", ":")))
        payload = {
            "base_commit": self.meta["base_commit"],
            "title": title,
            "analysis_mode": "prospective",
            "input_digest": input_digest,
            "affected_compiler_urns": sorted(set(affected_urns)),
            "shifted_paragraphs": shifted_paragraphs,
            "verdict": "findings_detected" if any(f["severity"] == "high" for f in findings) else "clean",
            "findings_count": len(findings),
            "findings": findings,
        }
        impact_summary_id = "imp:" + _sha256_str(
            json.dumps(
                {k: payload[k] for k in ("base_commit", "affected_compiler_urns", "shifted_paragraphs", "verdict", "findings")},
                sort_keys=True,
                ensure_ascii=False,
                separators=(",", ":"),
            )
        )[:16]
        rcpt_hash = _sha256_str(
            json.dumps({"input_digest": input_digest, "impact_summary_id": impact_summary_id}, sort_keys=True, separators=(",", ":"))
        )[:16]
        return self._envelope({"receipt_id": f"rcpt:{rcpt_hash}", "impact_summary_id": impact_summary_id, **payload})

    def tool_find_relocated_nodes(self, args):
        limit = max(1, min(int(args.get("limit", 25)), 100))
        exclude_same = bool(args.get("exclude_same_urn", True))
        source_urn = args.get("urn")
        source_law = None
        target_hash = args.get("norm_sha256")

        if source_urn and not target_hash:
            row = self.con.execute(
                "SELECT norm_sha256, law_id FROM subarticle_nodes WHERE node_urn = ?",
                (source_urn,),
            ).fetchone()
            if not row:
                return self._envelope({"found": False, "urn": source_urn, "matches": []})
            target_hash = row["norm_sha256"]
            source_law = row["law_id"]
        elif args.get("text") and not target_hash:
            target_hash = _sha256_str(_fold(args["text"].strip()))

        if not target_hash:
            return self._envelope({"found": False, "error": "Provide urn, norm_sha256, or text", "matches": []})

        rows = self.con.execute(
            "SELECT n.node_urn, n.compiler_urn, n.law_id, n.unit_id, n.block_type, n.sub_path, "
            "n.lifecycle_status, n.is_repealed, n.start_offset, n.end_offset, u.body_text "
            "FROM subarticle_nodes n JOIN units u ON u.compiler_urn = n.compiler_urn "
            "WHERE n.norm_sha256 = ? ORDER BY n.law_id, n.unit_id, n.block_index LIMIT ?",
            (target_hash, limit + (1 if exclude_same else 0)),
        ).fetchall()

        matches = []
        for r in rows:
            if exclude_same and source_urn and r["node_urn"] == source_urn:
                continue
            s0, s1 = r["start_offset"], r["end_offset"]
            preview = r["body_text"][s0:s1].strip()[:160] if (s0 is not None and s1 is not None) else ""
            scope = "cross_law" if (source_law and r["law_id"] != source_law) else ("same_law" if source_law else "corpus_match")
            matches.append({
                "scope": scope,
                "node_urn": r["node_urn"],
                "compiler_urn": r["compiler_urn"],
                "law_id": r["law_id"],
                "unit_id": r["unit_id"],
                "block_type": r["block_type"],
                "sub_path": r["sub_path"],
                "lifecycle_status": r["lifecycle_status"],
                "is_repealed": bool(r["is_repealed"]),
                "preview": preview,
            })
            if len(matches) >= limit:
                break

        return self._envelope({
            "found": True,
            "norm_sha256": target_hash,
            "source_urn": source_urn,
            "match_count": len(matches),
            "matches": matches,
        })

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
            return {"jsonrpc": "2.0", "id": req_id, "result": {"tools": self.registry_tools + CALC_TOOLS}}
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
                "find_relocated_nodes": self.tool_find_relocated_nodes,
            } if self.registry_tools else {}
            is_calculator = any(tool["name"] == name for tool in CALC_TOOLS)
            if name not in dispatch and not is_calculator:
                return {"jsonrpc": "2.0", "id": req_id, "error": {"code": -32601, "message": f"Unknown tool: {name}"}}
            if not isinstance(arguments, dict):
                return {"jsonrpc": "2.0", "id": req_id, "error": {"code": -32602, "message": "Tool arguments must be an object"}}
            if is_calculator:
                report, is_error = run_calculator(self.calc_binary, name, arguments)
                content = [{"type": "text", "text": json.dumps(report, ensure_ascii=False)}]
                return {"jsonrpc": "2.0", "id": req_id, "result": {"content": content, "isError": is_error}}
            result = dispatch[name](arguments)
            return {
                "jsonrpc": "2.0",
                "id": req_id,
                "result": {"content": [{"type": "text", "text": json.dumps(result, ensure_ascii=False)}]},
            }
        return {"jsonrpc": "2.0", "id": req_id, "error": {"code": -32601, "message": f"Method not found: {method}"}}


def serve_stdio(db_path: Path | None, calc_binary: Path = DEFAULT_CALC):
    srv = RegistryServer(db_path, calc_binary)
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
    parser.add_argument("--calc-bin", type=Path, default=DEFAULT_CALC, help="path to the compiled mxlaw-calc")
    parser.add_argument("--calc-only", action="store_true", help="serve only the eval_* tools, without the registry")
    options = parser.parse_args()
    serve_stdio(None if options.calc_only else options.db, options.calc_bin)
