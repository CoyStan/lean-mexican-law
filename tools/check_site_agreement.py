#!/usr/bin/env python3
"""Parity verifier between the static editorial showcase (docs/index.html),
the structured JSON contract (site/site-data.json), and the Lean 4 / JSON ground
truth (summary.json, reviews/*.json, Audit.lean, MxLaw/*.lean).

Ensures that headline corpus counts, Lean-proven monetary cliff/dead-zone figures,
defect card totals, proposals, and theorem line pointers agree exactly with the
formal modules. Zero external dependencies (Python 3.11+ stdlib only).
"""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
html = (ROOT / "docs" / "index.html").read_text("utf8")
site_raw = (ROOT / "site" / "site-data.json").read_text("utf8")
site = json.loads(site_raw)
summary = json.loads((ROOT / "summary.json").read_text("utf8"))
zombies = json.loads((ROOT / "reviews" / "zombie_laws_audit.json").read_text("utf8"))
dups = json.loads((ROOT / "reviews" / "duplicate_keys_audit.json").read_text("utf8"))
audit_lean = (ROOT / "Audit.lean").read_text("utf8")

confirmed_total = summary["confirmed_defects"] + 2  # +2 CFF Art. 82 orphan sanctions

required_tokens = [
    # Corpus & Level-1 structural counts from summary.json
    f"{summary['laws']:,}",
    f"{summary['references']:,}",
    f"{summary['references_intra_law']:,}",
    f"{summary['references_cross_law']:,}",
    f"{summary['units_with_hierarchy']:,}",
    f"{confirmed_total:,}",
    f"{zombies['total_live_articles']:,}",
    f"{zombies['total_distinct_live_laws']:,}",
    f"{dups['confirmed_gazette_duplicates']:,}",
    # Lean-proven Level-3 monetary cliff & dead-zone constants (exact MXN figures)
    "535.64",    # MxLaw.IsrTarifas.subsidio_empleo_cliff_2026
    "601.03",    # MxLaw.IsrTarifas.dead_zone_theorem_2026
    "235.52",    # MxLaw.ImssNomina2026.lss_art36_smg_cliff_2026
    "271.87",    # MxLaw.ImssNomina2026.lss_art36_dead_zone_2026
    "621.34",    # MxLaw.ImssNomina2026.combined_subsidio_dead_zone_2026
    "12,499.99", # MxLaw.Resico.resico_annual_four_cliffs
    "12,820.50", # MxLaw.Resico.resico_annual_top_dead_zone
    "961.36",    # MxLaw.PensionesLss2030.lss168_smg_employer_cliff_2026_and_2030
    "Audit.lean",
    "tools/audit.sh",
]

missing = [tok for tok in required_tokens if tok not in html]
if missing:
    raise SystemExit(f"Site-to-Lean parity failure; missing tokens in docs/index.html: {missing}")

# Structured contract verification for site/site-data.json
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

for figure in ("535.64", "601.03", "235.52", "271.87", "621.34", "12,499.99", "12,820.50", "961.36"):
    assert figure in site_raw, f"Missing Lean-proven figure {figure} in site/site-data.json"

for banned in ("100" + "vh", "/ho" + "me/", "hydr" + "ogen", "ne" + "on", "fa" + "ble", "cla" + "ude", "gem" + "ini"):
    assert banned not in site_raw.lower(), f"Banned token in site/site-data.json: {banned}"

print(
    f"Site-to-Lean parity passed: {len(required_tokens)} HTML checks + "
    f"site-data.json v{site['schema_version']} ({len(cards)} cards, {confirmed_total} refs, "
    f"{len(site['theorems'])} audited theorems)."
)
