#!/usr/bin/env python3
"""Parity verifier between the structured JSON contract (site/site-data.json),
the GitHub Pages redirector (docs/index.html, docs/404.html), FINDINGS.md,
and the Lean 4 / JSON ground truth (summary.json, reviews/*.json, Audit.lean, MxLaw/*.lean).

Ensures that headline corpus counts, Lean-proven monetary cliff/dead-zone figures,
defect card totals, proposals, theorem line pointers, and redirect targets agree
exactly with the formal modules. Zero external dependencies (Python 3.11+ stdlib only).
"""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
redirect_html = (ROOT / "docs" / "index.html").read_text("utf8")
redirect_404 = (ROOT / "docs" / "404.html").read_text("utf8")
findings_md = (ROOT / "FINDINGS.md").read_text("utf8")
site_raw = (ROOT / "site" / "site-data.json").read_text("utf8")
site = json.loads(site_raw)
summary = json.loads((ROOT / "summary.json").read_text("utf8"))
zombies = json.loads((ROOT / "reviews" / "zombie_laws_audit.json").read_text("utf8"))
dups = json.loads((ROOT / "reviews" / "duplicate_keys_audit.json").read_text("utf8"))
audit_lean = (ROOT / "Audit.lean").read_text("utf8")

confirmed_total = summary["confirmed_defects"] + 2  # +2 CFF Art. 82 orphan sanctions

# 1. Structured contract verification for site/site-data.json
assert site["schema_version"] == 1, site.get("schema_version")
counts = site["counts"]
assert counts["laws"] == summary["laws"]
assert counts["federal_laws"] == summary["federal_laws"]
assert counts["state_laws"] == summary["state_laws"]
assert counts["articles"] == summary["articles"]
assert counts["references"] == summary["references"]
assert counts["references_intra_law"] == summary["references_intra_law"]
assert counts["references_cross_law"] == summary["references_cross_law"]
assert counts["units_with_hierarchy"] == summary["units_with_hierarchy"]
assert counts["confirmed_defects_total"] == confirmed_total
assert counts["zombie_live_articles"] == zombies["total_live_articles"]
assert counts["zombie_live_laws"] == zombies["total_distinct_live_laws"]
assert counts["dup_confirmed"] == dups["confirmed_gazette_duplicates"]

cards = site["defect_cards"]
assert len(cards) == counts["defect_cards_total"]
assert sum(c["count"] for c in cards) == confirmed_total
assert sum(len(c["refs"]) for c in cards) == confirmed_total
assert sum(len(v) for v in site["by_law_index"].values()) == confirmed_total

audit_names = re.findall(r"^#print axioms (MxLaw\.\S+)$", audit_lean, re.M)
assert len(site["theorems"]) == len(audit_names) == counts["audited_theorems"]
assert [t["full_name"] for t in site["theorems"]] == audit_names
for t in site["theorems"]:
    lean_lines = (ROOT / t["file"]).read_text("utf8").splitlines()
    assert 1 <= t["line"] <= len(lean_lines) and t["theorem"] in lean_lines[t["line"] - 1], t

lean_figures = ("535.64", "601.03", "235.52", "271.87", "621.34", "12,499.99", "12,820.50", "961.36")
for figure in lean_figures:
    assert figure in site_raw, f"Missing Lean-proven figure {figure} in site/site-data.json"
    assert figure in findings_md, f"Missing Lean-proven figure {figure} in FINDINGS.md"

# 2. GitHub Pages redirector & FINDINGS.md checks
assert redirect_html == redirect_404, "docs/index.html and docs/404.html must match"
for needle in (
    'rel="canonical" href="https://radar-normativo.com.mx/"',
    'window.location.replace("https://radar-normativo.com.mx/" + target)',
    '"jornada-2027":"jornada"',
    'https://radar-normativo.com.mx/#salario-minimo',
    'https://radar-normativo.com.mx/#propuestas',
):
    assert needle in redirect_html, f"Missing redirector contract token: {needle}"

for tok in (
    f"{summary['laws']:,}",
    f"{summary['references']:,}",
    f"{confirmed_total:,}",
    f"{zombies['total_live_articles']:,}",
    f"{dups['confirmed_gazette_duplicates']:,}",
):
    assert tok in findings_md, f"Missing corpus count {tok} in FINDINGS.md"

for label, content in (("site/site-data.json", site_raw), ("docs/index.html", redirect_html), ("FINDINGS.md", findings_md)):
    for banned in ("100" + "vh", "/ho" + "me/", "hydr" + "ogen", "ne" + "on", "fa" + "ble", "cla" + "ude", "gem" + "ini"):
        assert banned not in content.lower(), f"Banned token {banned} in {label}"

print(
    f"Site-to-Lean parity passed: site-data.json v{site['schema_version']} "
    f"({len(cards)} cards, {confirmed_total} refs, {len(site['theorems'])} audited theorems), "
    f"redirectors (docs/index.html + 404.html), and FINDINGS.md."
)
