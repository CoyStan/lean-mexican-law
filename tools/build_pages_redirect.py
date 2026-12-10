#!/usr/bin/env python3
"""Deterministically generates the lightweight GitHub Pages redirector (docs/index.html,
docs/404.html) and the plain Markdown findings index (FINDINGS.md) from site/site-data.json.

Preserves all legacy #anchor links shared from coystan.github.io/lean-mexican-law/
(including aliases like #jornada-2027 -> #jornada) by forwarding them via JS
location.replace to https://radar-normativo.com.mx/. Stdlib only, zero mock data.
"""
import hashlib
import html
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SITE_ORIGIN = "https://radar-normativo.com.mx"
DATA = json.loads((ROOT / "site" / "site-data.json").read_text("utf8"))
COUNTS = DATA["counts"]
ALIASES = DATA["anchors"]["legacy_aliases"]

HALLAZGOS_NAV = [
    ("hallazgos", f"1 · Remisiones rotas confirmadas ({COUNTS['confirmed_defects_total']})"),
    ("jornada", "2 · Reforma laboral 2027–2030 (40 horas)"),
    ("isr", "3 · ISR e IMSS 2026: doble precipicio de nómina"),
    ("resico", "4 · RESICO: saltos sobre base total y tope 2027"),
    ("aguinaldo", "5 · Aguinaldo, prima vacacional y PTU 2026"),
    ("liquidacion", "6 · Liquidación laboral y cruce en frontera norte"),
    ("art54", "7 · Artículo 54 constitucional: sobrerrepresentación"),
    ("cff", "8 · Código Fiscal: multas a fracciones derogadas en 2013"),
    ("pensiones", "9 · Cuotas patronales de pensiones 2026–2030 (LSS art. 168)"),
    ("salario-minimo", "10 · Cascada del salario mínimo (+$0.01 y 260 leyes)"),
    ("frontera", "Apartado especial: Suprema Corte, DOF, Linter, CPEUM, Amparo y CNPP"),
    ("propuestas", f"Propuestas de reforma verificadas ({COUNTS['proposals_total']})"),
]

esc = html.escape
aliases_js = json.dumps(ALIASES, ensure_ascii=False, separators=(",", ":"))
desc = (
    f"{COUNTS['laws']} leyes, constituciones y códigos mexicanos verificados en Lean 4 "
    f"({COUNTS['references']:,} remisiones comprobadas, {COUNTS['confirmed_defects_total']} "
    f"errores confirmados, {COUNTS['formal_modules']} análisis formales y "
    f"{COUNTS['proposals_total']} propuestas de corrección). "
    f"Ahora integrado con la biblioteca completa en Radar Normativo MX."
)

links_html = "\n".join(
    f'      <li><a href="{SITE_ORIGIN}/#{anchor}">{esc(label)}</a></li>'
    for anchor, label in HALLAZGOS_NAV
)

REDIRECT_HTML = f"""<!DOCTYPE html>
<html lang="es-MX">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Derecho mexicano en Lean — Radar Normativo MX</title>
<meta name="description" content="{esc(desc)}">
<link rel="canonical" href="{SITE_ORIGIN}/">
<meta property="og:type" content="website">
<meta property="og:locale" content="es_MX">
<meta property="og:site_name" content="Radar Normativo MX">
<meta property="og:title" content="Derecho mexicano en Lean — Radar Normativo MX">
<meta property="og:description" content="{esc(desc)}">
<meta property="og:url" content="{SITE_ORIGIN}/">
<meta property="og:image" content="{SITE_ORIGIN}/social-card.png">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="Derecho mexicano en Lean — Radar Normativo MX">
<meta name="twitter:description" content="{esc(desc)}">
<meta name="twitter:image" content="{SITE_ORIGIN}/social-card.png">
<script>
(function () {{
  var aliases = {aliases_js};
  var raw = (window.location.hash || "").replace(/^#\\/?/, "");
  var target = raw ? "#" + (aliases[raw] || raw) : "";
  window.location.replace("{SITE_ORIGIN}/" + target);
}})();
</script>
<noscript><meta http-equiv="refresh" content="0; url={SITE_ORIGIN}/"></noscript>
<style>
  body {{
    margin: 0; padding: 48px 20px; background: #FAF9F5; color: #141413;
    font-family: Georgia, "Times New Roman", serif; line-height: 1.6;
  }}
  main {{ max-width: 680px; margin: 0 auto; }}
  h1 {{ font-size: 28px; font-weight: 500; line-height: 1.2; margin: 0 0 12px; }}
  p {{ color: #30302E; margin: 0 0 18px; }}
  .cta {{
    display: inline-block; padding: 10px 18px; border-radius: 10px;
    background: #141413; color: #FAF9F5; text-decoration: none;
    font: 500 14px/1.2 -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
  }}
  ul {{ margin: 28px 0 0; padding: 0 0 0 20px; }}
  li {{ margin: 6px 0; }}
  a {{ color: #141413; }}
  footer {{ margin-top: 32px; padding-top: 16px; border-top: 1px solid #E8E6DC; font-size: 14px; color: #6B6A64; }}
</style>
</head>
<body>
  <main>
    <h1>El sitio de Derecho mexicano en Lean se mudó a Radar Normativo MX</h1>
    <p>Todos los hallazgos, pruebas formales en Lean 4, gráficas interactivas y propuestas de ley ahora viven junto con la biblioteca completa de leyes en <a href="{SITE_ORIGIN}/">radar-normativo.com.mx</a>.</p>
    <p><a class="cta" href="{SITE_ORIGIN}/">Ir a radar-normativo.com.mx &rarr;</a></p>
    <ul>
{links_html}
    </ul>
    <footer>
      Código abierto y pruebas verificables en Lean {esc(DATA['lean_version'])}:
      <a href="https://github.com/CoyStan/lean-mexican-law">github.com/CoyStan/lean-mexican-law</a>.
      No es asesoría legal ni certifica vigencia.
    </footer>
  </main>
</body>
</html>
"""

for banned in ("100" + "vh", "/ho" + "me/", "hydr" + "ogen", "ne" + "on", "fa" + "ble", "cla" + "ude", "gem" + "ini"):
    assert banned not in REDIRECT_HTML.lower(), f"Banned token in redirect HTML: {banned}"

docs_dir = ROOT / "docs"
docs_dir.mkdir(parents=True, exist_ok=True)
for name in ("index.html", "404.html"):
    out = docs_dir / name
    out.write_text(REDIRECT_HTML, "utf8")
    digest = hashlib.sha256(REDIRECT_HTML.encode("utf8")).hexdigest()
    print(f"Wrote {out} ({out.stat().st_size:,} bytes, sha256={digest})")

# Plain Markdown findings summary generated directly from site/site-data.json
scalars = DATA["editorial_scalars"]
theorems = DATA["theorems"]
lines = [
    "# Findings Summary (`lean-mexican-law`)",
    "",
    f"> **Interactive platform & live law reader:** [{SITE_ORIGIN}]({SITE_ORIGIN}/)",
    f"> **Audit cutoff:** `{DATA['audit_cutoff_date']}` · **Lean toolchain:** `v{DATA['lean_version']}` · **Pinned corpus commit:** `{DATA['base_commit'][:12]}`",
    "",
    "Generated deterministically from [site/site-data.json](site/site-data.json) by `tools/build_pages_redirect.py`.",
    "",
    "## Corpus & Verification Totals",
    "",
    "| Metric | Count |",
    "| --- | ---: |",
    f"| Statutes compiled in Lean 4 (`federal` + `estatal`) | **{COUNTS['laws']:,}** ({COUNTS['federal_laws']:,} + {COUNTS['state_laws']:,}) |",
    f"| Articles (`units_with_hierarchy`) | **{COUNTS['articles']:,}** ({COUNTS['units_with_hierarchy']:,}) |",
    f"| Transitorios | **{COUNTS['transitorios']:,}** |",
    f"| Kernel-verified citations (`intra` + `cross`) | **{COUNTS['references']:,}** ({COUNTS['references_intra_law']:,} + {COUNTS['references_cross_law']:,}) |",
    f"| Fraction references checked | **{COUNTS['fraction_references_checked']:,}** |",
    f"| Confirmed live defects (`families` / `cards`) | **{COUNTS['confirmed_defects_total']:,}** ({COUNTS['confirmed_defect_families']:,} / {COUNTS['defect_cards_total']:,}) |",
    f"| Active articles citing {COUNTS['zombie_laws_tracked']} abrogated federal laws | **{COUNTS['zombie_live_articles']:,}** across **{COUNTS['zombie_live_laws']:,}** laws |",
    f"| Confirmed gazette duplicate article keys | **{COUNTS['dup_confirmed']:,}** across **{COUNTS['dup_laws']:,}** state laws |",
    f"| Active *salario mínimo* articles classified | **{COUNTS['smg_articles']:,}** across **{COUNTS['smg_laws']:,}** laws |",
    f"| Verified legislative proposals (`hygiene` + `alternatives`) | **{COUNTS['proposals_total']:,}** ({COUNTS['proposals_hygiene']:,} + {COUNTS['proposals_alternatives']:,}) |",
    f"| Total Lean modules (`hand-written` + `per-law`) | **{COUNTS['lean_modules_total']:,}** ({COUNTS['hand_modules']:,} + {COUNTS['laws']:,}) |",
    f"| Axiom-audited theorems (`Audit.lean`) | **{COUNTS['audited_theorems']:,}** (standard axioms only) |",
    "",
    "## Key Machine-Checked Monetary & Structural Figures",
    "",
    "| Finding | Live URL | Verified Figure |",
    "| --- | --- | --- |",
    f"| Subsidio al empleo 2026 cliff (`+$0.01` at `{scalars['isr_limit']}`) | [/#isr]({SITE_ORIGIN}/#isr) | `{scalars['isr_drop']}` drop (`{scalars['isr_dead_zone']}` dead zone) |",
    f"| LSS art. 36 IMSS cliff (`SMG + $0.01`) | [/#isr]({SITE_ORIGIN}/#isr) | `{scalars['nom_drop1']}` drop (`${scalars['nom_dead_lss36']}` dead zone; `${scalars['nom_dead_combined']}` combined) |",
    f"| RESICO annual cliff (`+$0.01` at `{scalars['resico_top_annual']}`) | [/#resico]({SITE_ORIGIN}/#resico) | `{scalars['resico_drop_annual']}` drop (`{scalars['resico_dead_annual']}` dead zone) |",
    f"| LSS art. 168 employer CEAV 2030 jump (`SMG + $0.01`, ZLFN) | [/#pensiones]({SITE_ORIGIN}/#pensiones) | `+${scalars['pensiones_cliff_2030']}/mo` |",
    f"| CPEUM art. 54 coalition vs. party seats | [/#art54]({SITE_ORIGIN}/#art54) | `{scalars['art54_coalition_seats']}` seats vs. `{scalars['art54_coalition_cap']}` cap (`+{scalars['art54_gap']}`) |",
    f"| CFF art. 82 orphan sanctions (repealed `{scalars['cff_repeal_year']}`) | [/#cff]({SITE_ORIGIN}/#cff) | `2` fines still updated in RMF `{scalars['cff_rmf_year']}` |",
    "",
    f"## Audited Lean 4 Theorems ({len(theorems)})",
    "",
    "| # | Module | Theorem | Source |",
    "| ---: | --- | --- | --- |",
]

for idx, t in enumerate(theorems, 1):
    lines.append(f"| {idx} | `MxLaw.{t['module']}` | `{t['theorem']}` | [{t['file']}#L{t['line']}]({t['file']}#L{t['line']}) |")

lines.extend([
    "",
    "> **Not legal advice:** Nothing in this repository constitutes legal, tax, labor, or compliance advice, nor an official determination of *vigencia*.",
    "",
])

findings_md = "\n".join(lines)
for banned in ("100" + "vh", "/ho" + "me/", "hydr" + "ogen", "ne" + "on", "fa" + "ble", "cla" + "ude", "gem" + "ini"):
    assert banned not in findings_md.lower(), f"Banned token in FINDINGS.md: {banned}"

findings_out = ROOT / "FINDINGS.md"
findings_out.write_text(findings_md, "utf8")
f_digest = hashlib.sha256(findings_md.encode("utf8")).hexdigest()
print(f"Wrote {findings_out} ({findings_out.stat().st_size:,} bytes, sha256={f_digest})")
