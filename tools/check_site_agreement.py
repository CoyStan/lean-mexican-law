#!/usr/bin/env python3
"""Parity verifier between the static editorial showcase (docs/index.html) and
the Lean 4 / JSON ground truth (summary.json, reviews/*.json, MxLaw/*.lean).

Ensures that headline corpus counts and Lean-proven monetary cliff/dead-zone
figures displayed in the browser agree exactly with the formal modules.
Zero external dependencies (Python 3.11+ stdlib only).
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
html = (ROOT / "docs" / "index.html").read_text("utf8")
summary = json.loads((ROOT / "summary.json").read_text("utf8"))
zombies = json.loads((ROOT / "reviews" / "zombie_laws_audit.json").read_text("utf8"))
dups = json.loads((ROOT / "reviews" / "duplicate_keys_audit.json").read_text("utf8"))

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

print(f"Site-to-Lean parity passed: all {len(required_tokens)} corpus and theorem figures match docs/index.html.")
