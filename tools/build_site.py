# Deterministically builds docs/index.html (GitHub Pages ready): a Spanish, reader-first page of
# confirmed findings and formal proofs from Mexican Law in Lean 4. Stdlib only, zero mock data.
# Every number on the page comes from summary.json, data/laws.csv, reviews/official_verifications.json
# or the two Level-2 Lean modules; a changed field or count crashes the build instead of drifting.
import csv
import html
import json
import re
from collections import defaultdict
from pathlib import Path

root = Path(__file__).resolve().parent.parent
docs_dir = root / "docs"
docs_dir.mkdir(parents=True, exist_ok=True)


def read_csv(rel):
    with (root / rel).open(encoding="utf8", newline="") as handle:
        return list(csv.DictReader(handle))


summary = json.loads((root / "summary.json").read_text("utf8"))
laws = {r["law_id"]: r for r in read_csv("data/laws.csv")}
verifications = json.loads((root / "reviews/official_verifications.json").read_text("utf8"))["entries"]

# ---------------------------------------------------------------------------------------------
# Hallazgo 1: confirmed defects only, grouped by family
# ---------------------------------------------------------------------------------------------

fam_groups = defaultdict(list)
for e in verifications:
    if e["status"] == "confirmed_defect":
        fam_groups[e["family"]].append(e)

EDITORIAL_ORDER = [
    "lgdnna_nonexistent_art_157",
    "cff_82_orphan_sanctions",
    "lissfam_stale_lisr_77_v",
    "guardia_nacional_outdated_numbering",
    "ags_cp_nonexistent_163_ter",
    "edomex_cp_art9_stale_crimes",
    "cdmx_cp_71ter_stale_tortura",
    "colima_cp_119_stale_calumnia",
    "rlisr_stale_lisr",
    "rliva_stale_liva_5e",
    "rlan_stale_lan_27",
    "rglv_stale_lgv_175_177",
    "lvgc_stale_102_103",
    "sonora_cc_family_split",
    "hidalgo_cc_family_split",
]
FEATURED = set(EDITORIAL_ORDER[:6])

# {n} = confirmed references in the family, {units} = distinct citing articles (both computed).
EDITORIAL_COPY = {
    "lgdnna_nonexistent_art_157": {
        "tag": "Artículo inexistente",
        "headline": "La ley de derechos de la niñez sanciona conforme a su artículo 157, pero termina en el 154",
        "takeaway": "El artículo 135 Ter regula el Registro Nacional de Obligaciones Alimentarias y castiga los informes falsos u omitidos sobre los ingresos del deudor con base en un artículo que no existe.",
        "where": "Ley General de los Derechos de Niñas, Niños y Adolescentes, art. 135 Ter",
        "reality": "La ley consta de 154 artículos. El 135 Ter se adicionó en el DOF del 8 de mayo de 2023.",
    },
    "lissfam_stale_lisr_77_v": {
        "tag": "Fracción inexistente",
        "headline": "La exención fiscal del seguro militar apunta a una fracción que ya no existe en la Ley del ISR",
        "takeaway": "El artículo 94 exenta del ISR la suma asegurada con base en el artículo 77, fracción V, de la LISR. Desde 2014, ese artículo regula la cuenta de utilidad fiscal neta (CUFIN) de las empresas y solo tiene tres fracciones.",
        "where": "Ley del ISSFAM, art. 94",
        "reality": "Las exenciones pasaron al art. 93 de la LISR publicada en el DOF el 11 de diciembre de 2013.",
    },
    "guardia_nacional_outdated_numbering": {
        "tag": "Artículos inexistentes",
        "headline": "El reglamento de la Guardia Nacional cita los artículos 100 a 105 de una ley que ahora tiene 96",
        "takeaway": "El reglamento de 2019 remite {n} veces a los artículos 100, 103, 104 y 105 «de la Ley». La nueva Ley de la Guardia Nacional, de julio de 2025, termina en el artículo 96.",
        "where": "Reglamento de la Ley de la Guardia Nacional, arts. 19, 23, 33 y 259",
        "reality": "Nueva ley publicada en el DOF el 16 de julio de 2025, con 96 artículos.",
    },
    "ags_cp_nonexistent_163_ter": {
        "tag": "Artículo inexistente",
        "headline": "El Código Penal de Aguascalientes ordena a los jueces aplicar un artículo que no existe",
        "takeaway": "El artículo 163-A, reformado en enero de 2024, remite al artículo 163 Ter. El capítulo se numera 163-A, 163-B, 163-C y 164.",
        "where": "Código Penal para el Estado de Aguascalientes, art. 163-A",
        "reality": "No existe un artículo 163 Ter. Los criterios de sanción están en el 163-B.",
    },
    "edomex_cp_art9_stale_crimes": {
        "tag": "Delitos derogados",
        "headline": "El catálogo de delitos graves del Estado de México cita un artículo de feminicidio derogado en 2016",
        "takeaway": "El artículo 9 se reformó el 4 de febrero de 2026. Aún remite al feminicidio del artículo 242 Bis, que pasó al 281 en 2016, y a seis artículos derogados en 2017.",
        "where": "Código Penal del Estado de México, art. 9",
        "reality": "Art. 242 Bis derogado el 14 de marzo de 2016. Arts. 129 a 131, 136, 137 y 140 derogados el 30 de mayo de 2017.",
    },
    "cdmx_cp_71ter_stale_tortura": {
        "tag": "Delito derogado",
        "headline": "El Código Penal de la Ciudad de México remite a los artículos de tortura derogados en 2012",
        "takeaway": "El artículo 71 Ter se reformó en 2021 y todavía menciona la tortura de los artículos 294 y 295. Ambos se derogaron en 2012 y desde 2017 la tortura se rige por una ley general.",
        "where": "Código Penal para el Distrito Federal, art. 71 Ter",
        "reality": "Arts. 294 a 298 derogados en la Gaceta Oficial del 6 de junio de 2012.",
    },
    "colima_cp_119_stale_calumnia": {
        "tag": "Delito derogado",
        "headline": "El Código Penal de Colima, reformado en 2025, todavía lista la calumnia del artículo 222",
        "takeaway": "El artículo 119 enumera los delitos de querella necesaria y aún incluye la calumnia del artículo 222, derogado en 2018.",
        "where": "Código Penal para el Estado de Colima, art. 119",
        "reality": "Art. 222 derogado por el Decreto 536, Periódico Oficial del 29 de septiembre de 2018.",
    },
    "rlisr_stale_lisr": {
        "tag": "Reglamento desactualizado",
        "headline": "El Reglamento del ISR se apoya en artículos de la ley derogados en 2020 y 2021",
        "takeaway": "Los artículos 133, 141 y 186 del reglamento invocan el artículo 84 de la LISR y el 111, que regulaba el Régimen de Incorporación Fiscal.",
        "where": "Reglamento de la Ley del ISR, arts. 133, 141 y 186",
        "reality": "Art. 84 derogado en el DOF del 8 de diciembre de 2020. Art. 111 derogado en el DOF del 12 de noviembre de 2021, con un transitorio para quienes ya tributaban en ese régimen.",
    },
    "rliva_stale_liva_5e": {
        "tag": "Reglamento desactualizado",
        "headline": "El Reglamento del IVA, sin reformas desde 2014, cita un artículo derogado en 2021",
        "takeaway": "Los artículos 1 y 22-B del reglamento remiten al artículo 5o.-E de la Ley del IVA, que desapareció junto con el Régimen de Incorporación Fiscal.",
        "where": "Reglamento de la Ley del IVA, arts. 1 y 22-B",
        "reality": "Art. 5o.-E derogado en el DOF del 12 de noviembre de 2021, con efectos desde el 1 de enero de 2022.",
    },
    "rlan_stale_lan_27": {
        "tag": "Reglamento desactualizado",
        "headline": "El Reglamento de Aguas Nacionales aplica un artículo de la ley derogado en 2004",
        "takeaway": "Los artículos 46 a 49 del reglamento regulan las concesiones de agua con base en las fracciones II, III y V del artículo 27 de la Ley de Aguas Nacionales. Ese artículo ya no existe.",
        "where": "Reglamento de la Ley de Aguas Nacionales, arts. 46 a 49",
        "reality": "Art. 27 de la LAN derogado en el DOF del 29 de abril de 2004.",
    },
    "rglv_stale_lgv_175_177": {
        "tag": "Reglamento desactualizado",
        "headline": "El Reglamento de la Ley General de Víctimas organiza una Junta Directiva suprimida en 2017",
        "takeaway": "Los artículos 29 y 32 del reglamento regulan la Junta Directiva con base en los artículos 175, 176 y 177 de la ley. Los tres se derogaron en enero de 2017.",
        "where": "Reglamento de la Ley General de Víctimas, arts. 29 y 32",
        "reality": "Arts. 175 a 177 de la LGV derogados en el DOF del 3 de enero de 2017.",
    },
    "lvgc_stale_102_103": {
        "tag": "Artículos derogados",
        "headline": "La Ley de Vías Generales de Comunicación, reformada en 2025, cita artículos derogados en 1993",
        "takeaway": "La fracción X del artículo 29 se reformó en julio de 2025. Aún vincula la caducidad de las concesiones con los artículos 102 y 103, derogados 32 años antes.",
        "where": "Ley de Vías Generales de Comunicación, art. 29, fracción X",
        "reality": "Arts. 102 y 103 derogados por un transitorio de la Ley de Caminos, Puentes y Autotransporte Federal, DOF del 22 de diciembre de 1993.",
    },
    "sonora_cc_family_split": {
        "tag": "Código dividido",
        "headline": "El Código Civil de Sonora conserva {n} remisiones a artículos de familia derogados",
        "takeaway": "Cuando Sonora trasladó el derecho de familia a su Código de Familia (Ley 261), {units} artículos del Código Civil quedaron apuntando a la numeración anterior.",
        "where": "Código Civil para el Estado de Sonora, {units} artículos",
        "reality": "Libro de familia derogado por la Ley 261, Boletín Oficial del 15 de octubre de 2009, vigente desde el 1 de abril de 2011.",
    },
    "hidalgo_cc_family_split": {
        "tag": "Código dividido",
        "headline": "El Código Civil de Hidalgo conserva {n} remisiones a artículos derogados, la mayoría desde 1983",
        "takeaway": "Hidalgo separó el derecho de familia de su Código Civil en 1983, pero dejó {units} artículos vigentes apuntando a la numeración derogada.",
        "where": "Código Civil para el Estado de Hidalgo, {units} artículos",
        "reality": "Artículos de familia derogados desde el Periódico Oficial del 8 de noviembre de 1983. El art. 2476 se derogó en 2017.",
    },
}

# ---------------------------------------------------------------------------------------------
# Hallazgo 3: CFF arts. 81-82, parsed from the Lean module that proves the orphan sanctions
# (MxLaw/CffArt81_82.lean: art81Fractions, art82Brackets, exact_orphan_sanctions)
# ---------------------------------------------------------------------------------------------

cff_src = (root / "MxLaw/CffArt81_82.lean").read_text("utf8")
art81 = [(m, rep == "true") for m, rep in re.findall(r'\{ marker := "([IVXL]+)", repealed := (true|false) \}', cff_src)]
brackets = [
    {"fraction": frac, "unit": unit, "lo": int(lo), "hi": int(hi), "targets": re.findall(r'"([IVXL]+)"', targets)}
    for frac, unit, lo, hi, targets in re.findall(
        r'art82Fraction := "([IVXL]+)".*?unit := BracketUnit\.(\w+), minVal := (\d+), maxVal := (\d+), targetArt81 := \[([^\]]*)\]',
        cff_src,
    )
]
repealed_81 = {m for m, rep in art81 if rep}
orphan_brackets = [b for b in brackets if repealed_81 & set(b["targets"])]
assert len(art81) == 46 and len(brackets) == 59, (len(art81), len(brackets))
assert [b["fraction"] for b in orphan_brackets] == ["XIII", "XV"], orphan_brackets
assert all(b["unit"] == "mxnCentavos" and b["targets"] == [b["fraction"]] for b in orphan_brackets)

# DOF 2013-12-09 repeal and RMF 2026 Anexo 5 amounts, per the module docstring of CffArt81_82.lean.
CFF_REPEAL_YEAR, CFF_RMF_YEAR = 2013, 2026
CFF_REPEAL_DATE = "9 de diciembre de 2013"
assert "9 December 2013" in cff_src and "RMF 2026 Anexo 5" in cff_src
cff_years = CFF_RMF_YEAR - CFF_REPEAL_YEAR


def pesos(centavos):
    assert centavos % 100 == 0, centavos
    return f"${centavos // 100:,}"


orphans = {b["fraction"]: {"lo": pesos(b["lo"]), "hi": pesos(b["hi"])} for b in orphan_brackets}
cff_tiles = []
for marker, rep in art81:
    n_brackets = sum(marker in b["targets"] for b in brackets)
    state = "orphan" if marker in orphans else ("repealed" if rep else "active")
    assert (state == "active") == (not rep) and (state == "repealed") == (rep and n_brackets == 0), marker
    assert state != "active" or n_brackets > 0, marker
    cff_tiles.append({"m": marker, "s": state, "n": n_brackets})
cff_counts = {s: sum(t["s"] == s for t in cff_tiles) for s in ("active", "repealed", "orphan")}

# ---------------------------------------------------------------------------------------------
# Hallazgo 2: jornada 2026-2030, parsed from MxLaw/Jornada2027.lean
# ---------------------------------------------------------------------------------------------

jornada_src = (root / "MxLaw/Jornada2027.lean").read_text("utf8")


def lean_year_table(name):
    block = re.search(rf"def {name} : TransitionYear → HalfHours\n((?:  \| \.y\d{{4}} => \d+.*\n)+)", jornada_src).group(1)
    table = {int(y): int(v) for y, v in re.findall(r"\.y(\d{4}) => (\d+)", block)}
    assert all(v % 2 == 0 for v in table.values()), table
    return {y: v // 2 for y, v in table.items()}


ordinary = lean_year_table("segundoWeeklyOrdinary")
cuarto = lean_year_table("cuartoWeeklyOvertime")
literal_66 = int(re.search(r"def art66LiteralWeekly : HalfHours := (\d+)", jornada_src).group(1)) // 2
years = sorted(ordinary)
assert years == [2026, 2027, 2028, 2029, 2030] and sorted(cuarto) == years
reform_years = years[1:]
# 2026 is the pre-reform year: the reformed art. 66 enters into force on 2027-01-01, so both
# readings share the transitorio Cuarto figure there.
literal_path = [cuarto[2026]] + [literal_66] * len(reform_years)
ambiguous_years = [y for y in reform_years if cuarto[y] != literal_66]
assert ambiguous_years == [2027, 2028, 2029] and cuarto[2030] == literal_66

# Witness weeks of art68_threshold_ambiguity_2027/_2028/_2029 (overtime hours in each schedule).
WITNESS_OVERTIME = {2027: 10, 2028: 12, 2029: 12}
for y, ot in WITNESS_OVERTIME.items():
    assert f"witness{y}Overtime{ot}h" in jornada_src, (y, ot)
# art58_distribution_ambiguity_2027: 4x10 h + 6 h gives 8 h or 0 h of overtime.
assert "totalOvertime w .y2027 .dailyCapBinds = 16" in jornada_src
assert "totalOvertime w .y2027 .agreementRedistributes = 0" in jornada_src


def overtime_pay(hours, double_cap):
    return 2 * min(hours, double_cap) + 3 * max(hours - double_cap, 0)


def spread_pct(y):
    # transitorio Séptimo divisors: daily wage / 8 against seven daily wages / weekly cap
    return f"{(7 * 8 / ordinary[y] - 1) * 100:.1f}"


JORNADA_COPY = {
    2027: {
        "lead": "2027, primer año de la reforma.",
        "callout": "En una semana de 56 horas (46 ordinarias y 10 extra), las dos lecturas del artículo 68 difieren en una hora de salario. Esa misma semana arroja tres bases distintas de cotización ante el IMSS, según cómo se interprete el artículo 27, fracción IX, de la Ley del Seguro Social.",
        "pay": "La décima hora extra se paga al triple si rige el tope de 9 horas del transitorio Cuarto, o al doble si prevalece el de 12 del artículo 66.",
    },
    2028: {
        "lead": "2028, la brecha en el pago se duplica.",
        "callout": "La semana ordinaria baja a 44 horas y el tope transitorio sube a 10. En una semana con 12 horas extra, ambas lecturas se separan por dos horas de salario.",
        "pay": "Las horas extra 11 y 12 se pagan al triple con el tope transitorio de 10 horas, o al doble con el límite de 12 del artículo 66.",
    },
    2029: {
        "lead": "2029, último año de transición.",
        "callout": "La semana ordinaria baja a 42 horas y el tope transitorio sube a 11. Solo la duodécima hora extra queda en disputa, pero sigue pagándose distinto según la lectura.",
        "pay": "La hora extra número 12 se paga al triple con el tope transitorio de 11 horas, o al doble con el límite de 12.",
    },
    2030: {
        "lead": "2030, las dos lecturas coinciden.",
        "callout": "El tope transitorio alcanza las 12 horas —el mismo límite que fija el artículo 66. Lean demuestra que, para cualquier horario posible, ambas lecturas pagan exactamente lo mismo.",
        "pay": "Sin brecha. El transitorio Cuarto y el artículo 66 fijan el mismo tope de 12 horas, así que cualquier semana se paga igual.",
    },
}

jornada = {}
for y in reform_years:
    ot = WITNESS_OVERTIME.get(y, literal_66)
    pay_a, pay_b = overtime_pay(ot, cuarto[y]), overtime_pay(ot, literal_66)
    jornada[str(y)] = {**JORNADA_COPY[y], "ot": ot, "pay_a": pay_a, "pay_b": pay_b, "spread": spread_pct(y)}
# README / theorem statements: +1, +2, +1 hourly wages in 2027-2029, none in 2030.
assert [jornada[str(y)]["pay_a"] - jornada[str(y)]["pay_b"] for y in reform_years] == [1, 2, 1, 0]
assert [jornada[str(y)]["spread"] for y in reform_years] == ["21.7", "27.3", "33.3", "40.0"]

# ---------------------------------------------------------------------------------------------
# Cards
# ---------------------------------------------------------------------------------------------

cards = []
for fam in EDITORIAL_ORDER:
    if fam == "cff_82_orphan_sanctions":
        xiii, xv = orphans["XIII"], orphans["XV"]
        cards.append({
            "family": fam,
            "level": "federal",
            "jurisdiction": "Federal",
            "tag": "Multas sin infracción",
            "count": len(orphans),
            "count_noun": "multas",
            "headline": f"El Código Fiscal conserva multas de hasta {xv['hi']} para dos infracciones derogadas en {CFF_REPEAL_YEAR}",
            "takeaway": f"El artículo 82 multa las fracciones XIII ({xiii['lo']} a {xiii['hi']}) y XV ({xv['lo']} a {xv['hi']}) del artículo 81. Las dos fracciones se derogaron en diciembre de {CFF_REPEAL_YEAR} y sus montos se han seguido actualizando por inflación.",
            "where": "Código Fiscal de la Federación, art. 82, fracciones XIII y XV",
            "quote": f"De {xv['lo']}.00 a {xv['hi']}.00, para la establecida en la fracción XV.",
            "reality": f"Fracciones XIII y XV del art. 81 derogadas en el DOF del {CFF_REPEAL_DATE}.",
        })
        continue
    items = fam_groups[fam]
    assert items, fam
    first = items[0]
    meta = laws[first["law_id"]]
    level = {"federal": "federal", "estatal": "state"}[meta["level"]]
    fmt = {"n": len(items), "units": len({i["unit_id"] for i in items})}
    copy = {k: v.format(**fmt) for k, v in EDITORIAL_COPY[fam].items()}
    cards.append({
        "family": fam,
        "level": level,
        "jurisdiction": meta["jurisdiction"],
        "count": len(items),
        "count_noun": "remisiones",
        "quote": first["citing_quote"],
        **copy,
    })
assert len(cards) == len(EDITORIAL_ORDER) and set(fam_groups) | {"cff_82_orphan_sanctions"} == set(EDITORIAL_ORDER)

confirmed_total = summary["confirmed_defects"] + len(orphans)
assert confirmed_total == sum(c["count"] for c in cards), confirmed_total
n_featured = sum(c["family"] in FEATURED for c in cards)
n_federal = sum(c["level"] == "federal" for c in cards)
n_state = sum(c["level"] == "state" for c in cards)

esc = html.escape


def card_html(c):
    featured = c["family"] in FEATURED
    count = f'<span class="count">{c["count"]} {c["count_noun"]}</span>' if c["count"] > 1 else ""
    return (
        f'<article class="card" data-level="{c["level"]}" data-featured="{str(featured).lower()}"'
        f'{"" if featured else " hidden"}>'
        f'<p class="card-top"><span class="tag">{esc(c["tag"])}</span>'
        f'<span class="where-pill">{esc(c["jurisdiction"])}</span>{count}</p>'
        f'<h3>{esc(c["headline"])}</h3>'
        f'<p class="card-body">{esc(c["takeaway"])}</p>'
        f'<blockquote lang="es">«{esc(c["quote"])}»</blockquote>'
        f'<dl><div><dt>Dónde</dt><dd>{esc(c["where"])}</dd></div>'
        f'<div><dt>Estado actual</dt><dd>{esc(c["reality"])}</dd></div></dl>'
        f"</article>"
    )


payload = {
    "years": years,
    "ordinary": [ordinary[y] for y in years],
    "cuarto": [cuarto[y] for y in years],
    "literal": literal_path,
    "jornada": jornada,
    "tiles": cff_tiles,
    "orphans": orphans,
    "repeal_date": CFF_REPEAL_DATE,
    "rmf_year": CFF_RMF_YEAR,
}
data_json = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")

CSS = r"""
:root {
  color-scheme: light;
  --paper: #FAF9F5; --surface: #F5F4ED; --white: #FFFFFF;
  --line: #E8E6DC; --line-2: #D1CFC5;
  --ink: #141413; --body: #30302E; --muted: #6B6A64; --faint: #87867F;
  --rose: #C96A76; --rose-2: #D9778A; --rose-ink: #A24857;
  --sage: #788C5D; --sage-2: #8AA16D; --sage-ink: #55683D;
  --blue: #5B8AB8; --blue-2: #6A9BCC; --blue-ink: #3D6A96;
  --ochre: #C89446; --ochre-2: #D4A359; --stone: #C8C5BA;
  --serif: "Newsreader", "Source Serif 4", Georgia, "Times New Roman", serif;
  --sans: "Inter", -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
  --gutter: 32px; --page: 1200px;
}
* { box-sizing: border-box; }
html { scroll-behavior: smooth; -webkit-text-size-adjust: 100%; }
body {
  margin: 0; background: var(--paper); color: var(--body);
  font-family: var(--serif); font-size: 18px; line-height: 1.5;
  font-variant-numeric: lining-nums; font-optical-sizing: auto;
  -webkit-font-smoothing: antialiased; text-rendering: optimizeLegibility;
}
h1, h2, h3, p, dl, dd, blockquote, figure { margin: 0; }
h1, h2, h3 { font-family: var(--serif); font-weight: 400; color: var(--ink); text-wrap: balance; }
strong { font-weight: 500; color: var(--ink); }
.shell { max-width: var(--page); margin: 0 auto; padding: 0 var(--gutter); }
:focus-visible { outline: 2px solid var(--blue); outline-offset: 3px; border-radius: 4px; }

/* pills */
.pill {
  display: inline-flex; align-items: center; gap: 7px; height: 34px; padding: 0 14px;
  border-radius: 10px; background: var(--surface); border: 1px solid var(--line);
  font: 500 13.5px/1 var(--sans); color: var(--body); letter-spacing: -.003em;
  text-decoration: none; cursor: pointer; white-space: nowrap;
  transition: background-color .16s, border-color .16s, color .16s;
}
.pill:hover { background: #EFEDE3; border-color: var(--line-2); color: var(--ink); }
.pill[aria-pressed="true"] { background: var(--ink); border-color: var(--ink); color: var(--paper); }
.pills { display: flex; flex-wrap: wrap; gap: 8px; }

/* nav */
.nav { display: flex; align-items: center; justify-content: space-between; gap: 16px; height: 68px; }
.wordmark { font: 600 16.5px/1 var(--sans); letter-spacing: -.012em; color: var(--ink); text-decoration: none; }
.wordmark i { font-style: normal; color: var(--faint); font-weight: 500; }

/* hero */
.hero {
  display: grid; align-items: center;
  grid-template-columns: minmax(0, 1fr) calc(min(100vw, var(--page)) * 0.39 + max(0px, (100vw - var(--page)) / 2));
  min-height: clamp(430px, 43vw, 570px); overflow-x: clip;
}
.hero-art { position: relative; align-self: stretch; min-width: 0; }
.hero-plot { position: absolute; inset: 0; }
.hero-plot svg { position: absolute; inset: 0; width: 100%; height: 100%; display: block; overflow: visible; }
.hero-art figcaption {
  position: absolute; left: var(--gutter); top: 22px; max-width: 250px;
  font: 400 12.5px/1.45 var(--sans); color: var(--muted);
}
.hero-text {
  padding: 20px max(var(--gutter), calc((100vw - var(--page)) / 2 + var(--gutter))) 20px 44px;
}
h1 { font-size: clamp(30px, 2.75vw, 40px); line-height: 1.14; letter-spacing: -.014em; margin-bottom: 22px; }
.hero-text p { font-size: clamp(16.5px, 1.4vw, 18.5px); line-height: 1.5; color: var(--body); }
.hero-text p + p { margin-top: 14px; }
.hero-text .pills { margin-top: 26px; }

/* headline numbers */
.strip {
  display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 0 28px;
  border-top: 1px solid var(--line); border-bottom: 1px solid var(--line);
}
.strip > div { padding: 20px 0 21px; }
.strip .n { font: 400 36px/1.05 var(--serif); color: var(--ink); letter-spacing: -.012em; white-space: nowrap; }
.strip .l { font: 400 13.5px/1.4 var(--sans); color: var(--muted); margin-top: 8px; max-width: 25ch; }

/* sections */
.finding { padding-top: 128px; scroll-margin-top: -64px; }
.head { max-width: 700px; margin: 0 auto 44px; }
.kicker { font-size: 26px; line-height: 1.25; color: var(--faint); }
h2 { font-size: 26px; line-height: 1.25; letter-spacing: -.006em; }
.stand { margin-top: 22px; font-size: 19px; line-height: 1.5; color: var(--body); }
.head .pills { margin-top: 30px; }

/* cards */
.cards { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 20px; }
.card {
  display: flex; flex-direction: column; gap: 14px; padding: 28px 30px 24px;
  background: var(--white); border: 1px solid var(--line); border-radius: 14px;
  transition: border-color .18s, box-shadow .18s;
}
.card[hidden] { display: none; }
.card:hover { border-color: var(--line-2); box-shadow: 0 14px 30px -24px rgba(20, 20, 19, .28); }
.card-top { display: flex; flex-wrap: wrap; align-items: center; gap: 8px 10px; font: 500 12.5px/1 var(--sans); }
.tag { color: var(--rose-ink); }
.where-pill {
  padding: 5px 9px; border-radius: 7px; background: var(--surface); border: 1px solid var(--line);
  color: var(--body); font-weight: 500;
}
.count { margin-left: auto; color: var(--muted); font-weight: 400; }
.card h3 { font-size: 22px; line-height: 1.26; letter-spacing: -.006em; }
.card-body { font-size: 16.5px; line-height: 1.52; }
.card blockquote {
  padding: 1px 0 1px 16px; border-left: 1px solid var(--rose-2);
  font-size: 16px; line-height: 1.5; font-style: italic; color: var(--body);
}
.card dl {
  margin-top: auto; padding-top: 16px; border-top: 1px solid var(--line);
  display: grid; gap: 7px; font: 400 13px/1.45 var(--sans);
}
.card dl div { display: grid; grid-template-columns: 96px minmax(0, 1fr); gap: 10px; }
.card dt { color: var(--muted); }
.card dd { color: var(--ink); }

/* graph-paper canvases */
.canvas { position: relative; padding: 44px 52px 40px; }
.canvas > .paper { position: absolute; inset: 0; width: 100%; height: 100%; pointer-events: none; }
.canvas > :not(.paper) { position: relative; }
.fig-title { font: 600 14px/1.4 var(--sans); color: var(--ink); letter-spacing: -.004em; }
.legend { display: flex; flex-wrap: wrap; gap: 6px 20px; margin-top: 10px; font: 400 13px/1.4 var(--sans); color: var(--muted); }
.legend span { display: inline-flex; align-items: center; gap: 8px; }
.dab { width: 13px; height: 9px; border-radius: 3px 4px 3px 5px; display: inline-block; flex: none; }
.dab.rose { background: var(--rose-2); } .dab.blue { background: var(--blue-2); }
.dab.sage { background: var(--sage-2); } .dab.stone { background: var(--stone); }
.dab.ochre { background: var(--ochre-2); }

/* jornada */
.year-row { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 16px 28px; }
#chart { margin-top: 18px; }
#chart svg { display: block; width: 100%; overflow: visible; }
#chart text, .hero-art text { font-family: var(--sans); paint-order: stroke; stroke: var(--paper); stroke-width: 5px; stroke-linejoin: round; }
.veil { transition: opacity .4s ease; }
.col-hit { cursor: pointer; }
.note { animation: note-in .38s ease both; }
@keyframes note-in { from { opacity: 0; } to { opacity: 1; } }
.callout { max-width: 700px; margin: 40px auto 0; font-size: 20px; line-height: 1.48; color: var(--body); }
.metrics {
  display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); margin-top: 48px;
  border-top: 1px solid var(--line); border-bottom: 1px solid var(--line);
}
.metric { padding: 26px 30px 28px; border-left: 1px solid var(--line); }
.metric:first-child { border-left: 0; padding-left: 0; }
.metric:last-child { padding-right: 0; }
.metric .k { display: flex; align-items: center; gap: 9px; font: 500 13px/1.35 var(--sans); color: var(--muted); }
.metric .v { margin-top: 14px; font-size: 44px; line-height: 1.02; color: var(--ink); letter-spacing: -.018em; white-space: nowrap; }
.metric .v small { font: 400 14px/1 var(--sans); color: var(--muted); letter-spacing: 0; margin: 0 .5em; vertical-align: .5em; }
.metric .u { margin-top: 8px; font: 400 13px/1.4 var(--sans); color: var(--muted); }
.metric .d { margin-top: 14px; font-size: 16px; line-height: 1.5; }
.steps { display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px; margin-top: 18px; align-items: end; }
.steps button {
  all: unset; cursor: pointer; display: grid; gap: 6px; font: 400 12px/1.2 var(--sans); color: var(--muted);
  font-variant-numeric: tabular-nums;
}
.steps button:focus-visible { outline: 2px solid var(--blue); outline-offset: 3px; border-radius: 4px; }
.steps i { display: block; border-radius: 3px 4px 2px 3px; background: var(--ochre-2); opacity: .32; transition: opacity .3s; }
.steps [aria-current="true"] { color: var(--ink); font-weight: 500; }
.steps [aria-current="true"] i { opacity: 1; }

/* cff */
.cff { display: grid; grid-template-columns: minmax(0, 1.28fr) minmax(0, 1fr); gap: 56px; align-items: center; }
#waffle { margin-top: 22px; }
#waffle svg { display: block; overflow: visible; max-width: 100%; }
.tile { cursor: pointer; outline: none; }
.tile text { font-family: var(--serif); font-size: 13px; text-anchor: middle; pointer-events: none; }
.tile .ring { fill: none; stroke: var(--ink); stroke-width: 1.2; opacity: 0; transition: opacity .15s; }
.tile:hover .ring { opacity: .3; }
.tile:focus-visible .ring { opacity: .6; stroke: var(--blue); stroke-width: 2; }
.tile[aria-pressed="true"] .ring { opacity: 1; }
.inspect { min-height: 228px; }
.inspect .k { font: 500 13px/1.35 var(--sans); color: var(--muted); display: flex; align-items: center; gap: 9px; }
.inspect .s { margin-top: 12px; font-size: 26px; line-height: 1.22; color: var(--ink); letter-spacing: -.006em; text-wrap: balance; }
.inspect .v { margin-top: 18px; font-size: 38px; line-height: 1.05; color: var(--ink); letter-spacing: -.018em; }
.inspect .v small { font: 400 14px/1 var(--sans); color: var(--muted); letter-spacing: 0; margin-left: .45em; }
.inspect .d { margin-top: 12px; font: 400 14px/1.5 var(--sans); color: var(--muted); max-width: 40ch; }
.takeaways {
  display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); margin-top: 48px;
  border-top: 1px solid var(--line); border-bottom: 1px solid var(--line);
}
.takeaways > div { padding: 28px 40px 30px 0; }
.takeaways > div + div { padding: 28px 0 30px 40px; border-left: 1px solid var(--line); }
.takeaways h3 { font-size: 22px; line-height: 1.26; }
.takeaways p { margin-top: 12px; font-size: 17px; line-height: 1.52; }

/* colophon */
.colophon {
  margin-top: 136px; padding: 26px 0 56px; border-top: 1px solid var(--line);
  display: grid; grid-template-columns: minmax(0, 1.6fr) minmax(0, 1fr); gap: 16px 56px;
  font: 400 13px/1.6 var(--sans); color: var(--muted);
}
.colophon p + p { margin-top: 4px; }
.colophon .right { text-align: right; }
.colophon code { font: inherit; }

@media (max-width: 900px) {
  :root { --gutter: 20px; }
  .nav { height: auto; padding-block: 16px; flex-wrap: wrap; }
  .hero { grid-template-columns: minmax(0, 1fr); min-height: 0; }
  .hero-plot { position: relative; inset: auto; height: 62vw; min-height: 240px; max-height: 420px; }
  .hero-art figcaption { position: static; max-width: none; padding: 6px var(--gutter) 0; }
  .hero-text { padding: 20px var(--gutter) 36px; max-width: 640px; }
  .strip { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  .strip > div:nth-child(-n+2) { border-bottom: 1px solid var(--line); }
  .finding { padding-top: 88px; }
  .cards { grid-template-columns: 1fr; }
  .canvas { padding: 28px 0 28px; }
  .metrics, .takeaways { grid-template-columns: 1fr; }
  .metric, .metric:first-child, .metric:last-child { padding: 24px 0 26px; border-left: 0; }
  .metric + .metric { border-top: 1px solid var(--line); }
  .takeaways > div, .takeaways > div + div { padding: 24px 0 26px; border-left: 0; }
  .takeaways > div + div { border-top: 1px solid var(--line); }
  .cff { grid-template-columns: minmax(0, 1fr); gap: 32px; }
  .inspect { min-height: 0; }
  .colophon { grid-template-columns: 1fr; margin-top: 96px; }
  .colophon .right { text-align: left; }
}
@media (max-width: 560px) {
  body { font-size: 17px; }
  .kicker, h2 { font-size: 23px; }
  .card { padding: 22px 20px 20px; }
  .card h3 { font-size: 20px; }
  .card dl div { grid-template-columns: 1fr; gap: 1px; }
  .count { margin-left: 0; }
  .metric .v { font-size: 38px; }
  .strip { gap: 0 20px; }
  .strip .n { font-size: 29px; }
  .inspect .v { font-size: 30px; }
  .inspect .v small { display: block; margin: 8px 0 0; }
  .pill { height: 38px; }
  .nav .pill { height: 34px; padding: 0 11px; }
}
@media (prefers-reduced-motion: reduce) {
  html { scroll-behavior: auto; }
  *, *::before, *::after { transition: none !important; animation: none !important; }
}
"""

JS = r"""
const D = __DATA__;
const NS = 'http://www.w3.org/2000/svg';
const INK = '#141413', PAPER = '#FAF9F5', MUTED = '#6B6A64';
const TINT = {
  rose: ['#C96A76', '#D9778A', '#E6A6B1'],
  sage: ['#788C5D', '#8AA16D', '#B1C19B'],
  blue: ['#5B8AB8', '#6A9BCC', '#A9C6E2'],
  ochre: ['#C89446', '#D4A359', '#E6CA9B'],
  stone: ['#B8B5A9', '#C8C5BA', '#D9D6CC'],
};
const TEXT = { rose: '#A24857', sage: '#55683D', blue: '#3D6A96' };
const $ = (s, root) => (root || document).querySelector(s);
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const n1 = v => Math.round(v * 10) / 10;

// mulberry32: every drawing below is a pure function of its seed and the container size
function prng(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6D2B79F5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
function el(tag, attrs, parent) {
  const n = document.createElementNS(NS, tag);
  for (const k in attrs) n.setAttribute(k, attrs[k]);
  if (parent) parent.appendChild(n);
  return n;
}
function label(parent, x, y, str, attrs) {
  const t = el('text', Object.assign({ x: n1(x), y: n1(y), 'font-size': 12.5, fill: MUTED, 'text-anchor': 'middle' }, attrs || {}), parent);
  t.textContent = str;
  return t;
}

// Hand-ruled graph paper: 24px cells, ragged line ends, a few skipped and doubled rules.
function drawPaper(parent, W, H, seed, cell) {
  const r = prng(seed), d = ['', ''];
  const rule = (vertical, pos, i) => {
    const span = vertical ? H : W;
    if (r() < 0.1) return;
    const a = span * 0.24 * r() * r(), b = span - span * 0.24 * r() * r();
    const p = Math.round(pos) + 0.5, k = i % 4 === 0 ? 1 : 0;
    d[k] += vertical ? `M${p} ${n1(a)}V${n1(b)}` : `M${n1(a)} ${p}H${n1(b)}`;
    if (r() < 0.09) {
      const a2 = a + span * 0.1 * r(), b2 = b - span * 0.2 * r();
      d[0] += vertical ? `M${p + 2} ${n1(a2)}V${n1(b2)}` : `M${n1(a2)} ${p + 2}H${n1(b2)}`;
    }
  };
  let i = 0;
  for (let x = cell * 0.5; x < W; x += cell) rule(true, x, i++);
  i = 2;
  for (let y = cell * 0.5; y < H; y += cell) rule(false, y, i++);
  el('path', { d: d[0], fill: 'none', stroke: INK, 'stroke-opacity': 0.075 }, parent);
  el('path', { d: d[1], fill: 'none', stroke: INK, 'stroke-opacity': 0.13 }, parent);
}

// Dabs are short pastel strokes, batched into one path per tint, width and opacity.
function Dabs() { this.buckets = new Map(); }
Dabs.prototype.add = function (color, width, opacity, x1, y1, x2, y2) {
  const key = color + '|' + width + '|' + opacity;
  this.buckets.set(key, (this.buckets.get(key) || '') + `M${n1(x1)} ${n1(y1)}L${n1(x2)} ${n1(y2)}`);
};
Dabs.prototype.render = function (parent) {
  const g = el('g', { fill: 'none', 'stroke-linecap': 'round', filter: 'url(#crayon)' }, parent);
  for (const [key, d] of this.buckets) {
    const [color, width, opacity] = key.split('|');
    el('path', { d, stroke: color, 'stroke-width': width, 'stroke-opacity': opacity }, g);
  }
  return g;
};
const WIDTHS = [0.78, 1, 1.24], ALPHAS = [0.58, 0.76, 0.93];

// One stream: `n` parallel strands of dabs following y = f(x).
// alive(x) thins a stream where another takes over; sparse(x) opens the gaps between dabs.
function stream(dabs, r, o) {
  for (let s = 0; s < o.n; s++) {
    const off = (o.n === 1 ? 0 : (s / (o.n - 1) - 0.5) * o.thick) + (o.shift || 0);
    let x = o.x0 - r() * o.len;
    while (x < o.x1) {
      const len = o.len * (0.62 + 0.76 * r());
      const sp = o.sparse ? o.sparse(x) : 0;
      const keep = o.alive ? o.alive(x) : 1;
      const a = r(), b = r(), c = r(), e = r(), f = r(), g = r();
      if (a < keep && b >= sp * 0.5) {
        const j = o.jit * (1 + sp * 2.2);
        const tint = o.tint[c < 0.46 ? 0 : (c < 0.82 ? 1 : 2)];
        dabs.add(tint, n1(o.w * WIDTHS[Math.floor(e * 3)]), ALPHAS[Math.floor(f * 3)],
          x, o.f(x) + off + (g - 0.5) * j, x + len, o.f(x + len) + off + (r() - 0.5) * j);
      }
      x += len + o.gap * (0.35 + 1.3 * r()) * (1 + sp * 3.4);
    }
  }
}

// A year-by-year series as a path: flat inside each year, eased across each 1 January.
function stepped(vals, xs, soft) {
  const step = xs[1] - xs[0];
  return x => {
    let v = vals[0];
    for (let k = 0; k < vals.length - 1; k++) {
      const t = clamp((x - (xs[k] + xs[k + 1]) / 2) / (step * soft) + 0.5, 0, 1);
      v += (vals[k + 1] - vals[k]) * t * t * (3 - 2 * t);
    }
    return v;
  };
}

// The two readings of LFT art. 68: one sage stream while they agree (2026 and 2030),
// a blue and a rose stream while they differ (2027-2029).
function readings(dabs, r, g) {
  const fB = x => g.y(stepped(D.literal, g.xs, g.soft)(x));
  const fR = x => g.y(stepped(D.cuarto, g.xs, g.soft)(x));
  const step = g.xs[1] - g.xs[0];
  const xSplit = (g.xs[0] + g.xs[1]) / 2 - step * g.soft / 2;
  const xJoin = (g.xs[3] + g.xs[4]) / 2 + step * g.soft / 2;
  const mIn = step * g.blend, mOut = step * 0.09;
  const apart = x => clamp((x - xSplit + mIn) / (2 * mIn), 0, 1) * clamp((xJoin + mOut - x) / (2 * mOut), 0, 1);
  const base = { n: g.n, thick: g.thick, w: g.w, len: g.len, gap: g.gap, jit: g.jit };
  if (g.between) {
    for (let k = 1; k <= g.between; k++) {
      const t = k / (g.between + 1);
      const tint = t < 0.36 ? [TINT.blue[2], TINT.blue[2], TINT.blue[1]]
        : t > 0.64 ? [TINT.rose[2], TINT.rose[2], TINT.rose[1]] : [TINT.ochre[2], TINT.ochre[1], TINT.ochre[2]];
      const edge = Math.abs(t - 0.5) * 2;
      stream(dabs, r, Object.assign({}, base, {
        n: 1, f: x => fB(x) * (1 - t) + fR(x) * t, x0: xSplit, x1: xJoin, tint,
        w: g.w * 0.9, jit: g.jit * 2.6,
        alive: x => clamp((fR(x) - fB(x) - g.thick * 1.1) / (g.thick * 1.4), 0, 1) * apart(x),
        sparse: () => g.betweenSparse * (1 - 0.45 * edge * edge),
      }));
    }
  }
  const lean = g.thick * g.lean;
  stream(dabs, r, Object.assign({}, base, { f: fR, x0: xSplit - mIn, x1: xJoin + mOut, tint: TINT.rose, alive: apart, shift: lean }));
  stream(dabs, r, Object.assign({}, base, { f: fB, x0: xSplit - mIn, x1: xJoin + mOut, tint: TINT.blue, alive: apart, shift: -lean }));
  stream(dabs, r, Object.assign({}, base, {
    f: fB, x0: g.x0, x1: g.x1, tint: TINT.sage, thick: g.thick * (1 + 2 * g.lean),
    alive: x => 1 - apart(x), sparse: g.tail,
  }));
  return { fB, fR, xJoin };
}

function drawHero() {
  const box = $('#hero-plot'), svg = $('svg', box);
  const W = box.clientWidth, H = box.clientHeight;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.replaceChildren();
  drawPaper(svg, W * 0.97, H, 11, 24);
  const k = clamp(W / 780, 0.5, 1.5);
  const xs = D.years.map((_, i) => W * (0.14 + 0.172 * i));
  const y = v => H * 0.74 - (v - D.cuarto[0]) / (D.literal[4] - D.cuarto[0]) * H * 0.44;
  const thick = 46 * k, dabs = new Dabs();
  const tailFrom = xs[4] + 0.05 * W, tailTo = W;
  const { fB, fR } = readings(dabs, prng(2027), {
    xs, y, soft: 0.96, blend: 0.2, lean: 0.2, n: 12, thick, w: 3.6 * k, len: 13 * k, gap: 4 * k, jit: 2.6 * k,
    x0: -12, x1: tailTo, between: 11, betweenSparse: 0.6,
    tail: x => Math.pow(clamp((x - tailFrom) / (tailTo - tailFrom), 0, 1), 1.3) * 0.95,
  });
  dabs.render(svg);
  const small = W < 520, yAxis = H - (small ? 12 : 22);
  D.years.forEach((yr, i) => {
    el('path', { d: `M${n1(xs[i])} ${yAxis - 20}v6`, stroke: INK, 'stroke-opacity': 0.35 }, svg);
    label(svg, xs[i], yAxis, yr, { 'font-size': small ? 11 : 12.5 });
  });
  const fs = small ? 11 : 12.5;
  label(svg, xs[2], fB(xs[2]) - thick * 0.7 - 13 * k, small ? 'Art. 66 literal' : 'Lectura literal del art. 66', { fill: TEXT.blue, 'font-size': fs, 'font-weight': 500 });
  label(svg, xs[2] + (xs[1] - xs[0]) * 0.36, fR(xs[2]) + thick * 0.7 + 26 * k, small ? 'Transitorio Cuarto' : 'Lectura del transitorio Cuarto', { fill: TEXT.rose, 'font-size': fs, 'font-weight': 500 });
  label(svg, xs[4] - (xs[1] - xs[0]) * 0.05, fB(xs[4]) - thick * 0.7 - 13 * k, small ? 'Coinciden' : 'En 2030 coinciden', { fill: TEXT.sage, 'font-size': fs, 'font-weight': 500 });
}

// ---- Hallazgo 1: filters --------------------------------------------------------------------
const cards = [...document.querySelectorAll('#cards .card')];
document.querySelectorAll('#filters .pill').forEach(btn => btn.addEventListener('click', () => {
  document.querySelectorAll('#filters .pill').forEach(b => b.setAttribute('aria-pressed', b === btn));
  const f = btn.dataset.filter;
  cards.forEach(c => { c.hidden = !(f === 'all' || (f === 'featured' ? c.dataset.featured === 'true' : c.dataset.level === f)); });
}));

// ---- Hallazgo 2: jornada --------------------------------------------------------------------
let year = 2027;
let chart = null;

function drawChart() {
  const box = $('#chart'), svg = $('svg', box);
  const W = box.clientWidth, small = W < 640, H = small ? 330 : 430;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  const mL = small ? 30 : 58, mR = small ? 2 : 18, mT = 34, mB = small ? 52 : 62;
  const colW = (W - mL - mR) / 5;
  const xs = D.years.map((_, i) => mL + colW * (i + 0.5));
  const lo = D.cuarto[0] - 0.8, hi = D.literal[4] + 0.75;
  const y = v => mT + (hi - v) / (hi - lo) * (H - mT - mB);
  const thick = small ? 15 : 23;
  for (let v = D.cuarto[0]; v <= D.literal[4]; v++) {
    el('path', { d: `M${mL} ${n1(y(v))}H${W - mR}`, stroke: INK, 'stroke-opacity': 0.16, 'stroke-dasharray': '1 7', 'stroke-linecap': 'round' }, svg);
    label(svg, mL - 10, y(v) + 4, v + ' h', { 'text-anchor': 'end', 'font-size': small ? 11.5 : 12.5 });
  }
  const dabs = new Dabs();
  const geo = readings(dabs, prng(68), {
    xs, y, soft: 0.5, n: small ? 6 : 8, thick, w: small ? 2.5 : 3.1, len: small ? 8 : 11, gap: small ? 3 : 3.8, jit: small ? 1.6 : 2.2,
    x0: mL + 6, x1: W - mR + 2, blend: 0.07, lean: 0, between: 0,
  });
  dabs.render(svg);
  const veils = D.years.map((_, i) => el('rect', {
    class: 'veil', x: n1(mL + colW * i), y: 0, width: n1(colW), height: H - mB + 12, fill: PAPER,
  }, svg));
  const axis = el('g', {}, svg), notes = el('g', {}, svg);
  D.years.forEach((yr, i) => {
    if (i === 0) return;
    const hit = el('rect', { class: 'col-hit', x: n1(mL + colW * i), y: 0, width: n1(colW), height: H, fill: 'transparent' }, svg);
    hit.addEventListener('click', () => setYear(yr));
  });
  chart = { xs, y, thick, H, mB, mL, mR, W, colW, small, veils, axis, notes };
  paintYear();
}

function paintYear() {
  if (!chart) return;
  const c = chart, sel = D.years.indexOf(year);
  c.veils.forEach((v, i) => v.setAttribute('opacity', i === sel ? 0 : 0.44));
  c.axis.replaceChildren();
  D.years.forEach((yr, i) => {
    const on = i === sel;
    label(c.axis, c.xs[i], c.H - c.mB + 32, yr, { fill: on ? INK : MUTED, 'font-weight': on ? 600 : 400, 'font-size': c.small ? 12 : 13.5 });
    label(c.axis, c.xs[i], c.H - c.mB + 50, (c.small ? '' : 'semana de ') + D.ordinary[i] + ' h', { fill: on ? INK : '#87867F', 'font-size': c.small ? 11 : 12.5 });
  });
  c.notes.replaceChildren();
  const g = el('g', { class: 'note' }, c.notes);
  const x = c.xs[sel], vB = D.literal[sel], vR = D.cuarto[sel];
  const tx = (str) => clamp(x, c.mL + str.length * 3.4, c.W - c.mR - str.length * 3.4);
  const fs = c.small ? 12 : 13.5;
  if (vB !== vR) {
    const top = c.y(vB) + c.thick / 2 + 9, bot = c.y(vR) - c.thick / 2 - 9;
    el('path', { d: `M${n1(x - 5)} ${n1(top)}h10M${n1(x)} ${n1(top)}V${n1(bot)}M${n1(x - 5)} ${n1(bot)}h10`, fill: 'none', stroke: INK, 'stroke-width': 1.1 }, g);
    const gap = vB - vR, mid = (top + bot) / 2 + 4;
    const right = x + 12 + 80 < c.W - c.mR;
    label(g, right ? x + 12 : x - 12, mid, `brecha de ${gap} h`, { fill: INK, 'font-weight': 600, 'font-size': fs, 'text-anchor': right ? 'start' : 'end' });
    const a = c.small ? `Art. 66: ${vB} h` : `Art. 66 literal: ${vB} h al doble`;
    const b = c.small ? `Cuarto: ${vR} h` : `Transitorio Cuarto: ${vR} h al doble`;
    label(g, tx(a), c.y(vB) - c.thick / 2 - 12, a, { fill: TEXT.blue, 'font-weight': 600, 'font-size': fs });
    label(g, tx(b), c.y(vR) + c.thick / 2 + 23, b, { fill: TEXT.rose, 'font-weight': 600, 'font-size': fs });
  } else {
    const a = c.small ? `Ambas: ${vB} h` : `Ambas lecturas: ${vB} h al doble`;
    label(g, tx(a), c.y(vB) - c.thick / 2 - 12, a, { fill: TEXT.sage, 'font-weight': 600, 'font-size': fs });
    label(g, tx('sin brecha'), c.y(vB) + c.thick / 2 + 23, 'sin brecha', { fill: INK, 'font-weight': 600, 'font-size': fs });
  }
}

function paintMetrics() {
  const j = D.jornada[year];
  $('#callout').innerHTML = `<strong>${j.lead}</strong> ${j.callout}`;
  const gap = j.pay_a - j.pay_b;
  $('#m-pay-dab').className = 'dab ' + (gap ? 'rose' : 'sage');
  $('#m-pay-v').innerHTML = gap ? `${j.pay_a}<small>frente a</small>${j.pay_b}` : '0';
  $('#m-pay-u').textContent = gap
    ? `horas de salario por una semana con ${j.ot} horas extra, en ${year}`
    : `horas de salario de diferencia, en ${year}`;
  $('#m-pay-d').textContent = j.pay;
  $('#m-spread-v').textContent = `+${j.spread}%`;
  $('#m-spread-u').textContent = `entre el valor más bajo y el más alto de una hora de trabajo, en ${year}`;
  document.querySelectorAll('#m-spread-steps button').forEach(b => b.setAttribute('aria-current', +b.dataset.year === year));
}

function setYear(yr) {
  year = yr;
  document.querySelectorAll('#year-pills .pill').forEach(b => b.setAttribute('aria-pressed', +b.dataset.year === yr));
  paintYear();
  paintMetrics();
}
document.querySelectorAll('[data-year]').forEach(b => b.addEventListener('click', () => setYear(+b.dataset.year)));
{
  const steps = $('#m-spread-steps'), max = Math.max(...Object.values(D.jornada).map(j => +j.spread));
  steps.querySelectorAll('button').forEach(b => { $('i', b).style.height = Math.round(+D.jornada[b.dataset.year].spread / max * 44) + 'px'; });
}

// ---- Hallazgo 3: CFF art. 81 waffle ---------------------------------------------------------
let fraction = 'XV';
const TILE = {
  active: { tint: TINT.sage, text: '#27311A' },
  repealed: { tint: TINT.stone, text: '#5E5D57' },
  orphan: { tint: TINT.rose, text: INK },
};

function drawWaffle() {
  const box = $('#waffle'), svg = $('svg', box);
  const W = box.clientWidth, cols = W >= 440 ? 8 : 6, gap = W >= 440 ? 11 : 8;
  const size = Math.min(58, (W - gap * (cols - 1)) / cols);
  const rows = Math.ceil(D.tiles.length / cols), H = rows * size + (rows - 1) * gap;
  const width = cols * size + (cols - 1) * gap;
  svg.setAttribute('viewBox', `-4 -4 ${width + 8} ${H + 8}`);
  svg.setAttribute('width', width + 8);
  svg.setAttribute('height', H + 8);
  svg.replaceChildren();
  const fills = el('g', { filter: 'url(#crayon)' }, svg), r = prng(81);
  D.tiles.forEach((t, i) => {
    const x = (i % cols) * (size + gap), y = Math.floor(i / cols) * (size + gap);
    const st = TILE[t.s], j = () => (r() - 0.5) * 2.4;
    const cx = x + size / 2, cy = y + size / 2;
    el('rect', {
      x: n1(x + j()), y: n1(y + j()), width: n1(size + j()), height: n1(size + j()), rx: 4.5,
      fill: st.tint[t.s === 'orphan' ? 1 : Math.floor(r() * 2)], 'fill-opacity': t.s === 'active' ? n1(0.66 + 0.3 * r()) : 0.97,
      transform: `rotate(${n1((r() - 0.5) * 3)} ${n1(cx)} ${n1(cy)})`,
    }, fills);
    const g = el('g', { class: 'tile', tabindex: 0, role: 'button', 'aria-pressed': t.m === fraction, 'aria-label': 'Fracción ' + t.m + ', ' + tileStatus(t).s }, svg);
    el('rect', { x, y, width: size, height: size, fill: 'transparent' }, g);
    el('rect', { class: 'ring', x: x - 3.5, y: y - 3.5, width: size + 7, height: size + 7, rx: 8 }, g);
    const text = el('text', { x: n1(cx), y: n1(cy + 4.5), fill: st.text, 'font-weight': t.s === 'orphan' ? 600 : 400 }, g);
    text.textContent = t.m;
    const fit = (size - 6) / (t.m.length * 0.69);
    if (fit < 13) text.setAttribute('font-size', n1(Math.max(9, fit)));
    const pick = () => { fraction = t.m; svg.querySelectorAll('.tile').forEach(n => n.setAttribute('aria-pressed', n === g)); paintInspector(); };
    g.addEventListener('click', pick);
    g.addEventListener('keydown', e => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); pick(); } });
  });
}

function tileStatus(t) {
  if (t.s === 'orphan') return { dab: 'rose', s: `Derogada el ${D.repeal_date}. Su multa sigue en el artículo 82.` };
  if (t.s === 'repealed') return { dab: 'stone', s: 'Derogada. El artículo 82 ya no prevé multa para ella.' };
  return { dab: 'sage', s: 'Infracción vigente, con multa en el artículo 82.' };
}

function paintInspector() {
  const t = D.tiles.find(x => x.m === fraction), st = tileStatus(t), o = D.orphans[t.m];
  let more = '';
  if (o) {
    more = `<p class="v">${o.lo} a ${o.hi}<small>MXN</small></p>
      <p class="d">Multa vigente en ${D.rmf_year} por una infracción que ya no existe en el artículo 81.</p>`;
  } else if (t.s === 'active') {
    more = `<p class="d">El artículo 82 le asigna ${t.n === 1 ? 'un rango de multa' : t.n + ' rangos de multa'}.</p>`;
  }
  $('#inspect').innerHTML = `<p class="k"><i class="dab ${st.dab}"></i>Artículo 81, fracción ${t.m}</p><p class="s">${st.s}</p>${more}`;
}

// ---- paper backgrounds and layout -----------------------------------------------------------
function drawCanvasPaper() {
  document.querySelectorAll('.canvas').forEach((c, i) => {
    const svg = $('.paper', c), W = c.clientWidth, H = c.clientHeight;
    svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
    svg.replaceChildren();
    drawPaper(svg, W, H, 31 + i * 7, 24);
  });
}
function drawAll() {
  drawHero();
  drawChart();
  drawWaffle();
  paintInspector();
  paintMetrics();
  drawCanvasPaper();
}
let lastW = window.innerWidth, timer = 0;
window.addEventListener('resize', () => {
  clearTimeout(timer);
  timer = setTimeout(() => {
    if (window.innerWidth === lastW && window.innerWidth > 900) { drawHero(); return; }
    lastW = window.innerWidth;
    drawAll();
  }, 120);
});
drawAll();
"""

year_pills = "".join(
    f'<button class="pill" type="button" data-year="{y}" aria-pressed="{str(y == reform_years[0]).lower()}">'
    f"{y} · {ordinary[y]} h</button>"
    for y in reform_years
)
spread_steps = "".join(
    f'<button type="button" data-year="{y}" aria-label="{y}: más {spread_pct(y)} por ciento"><i></i>{y}<br>+{spread_pct(y)}%</button>'
    for y in reform_years
)
xiii, xv = orphans["XIII"], orphans["XV"]
window_label = f"{ambiguous_years[0]}–{ambiguous_years[-1]}"

PAGE = """<!DOCTYPE html>
<html lang="es-MX">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Derecho mexicano en Lean: hallazgos y pruebas formales</title>
<meta name="description" content="__LAWS__ leyes mexicanas verificadas, __DEFECTS__ defectos vigentes confirmados y pruebas formales sobre la reforma de la jornada laboral de 2027 y el Código Fiscal de la Federación.">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600&amp;family=Newsreader:ital,opsz,wght@0,6..72,400;0,6..72,500;1,6..72,400&amp;display=swap" rel="stylesheet">
<style>__CSS__</style>
</head>
<body>
<svg width="0" height="0" style="position:absolute" aria-hidden="true" focusable="false">
  <defs>
    <filter id="crayon" x="-4%" y="-12%" width="108%" height="124%" color-interpolation-filters="sRGB">
      <feTurbulence type="fractalNoise" baseFrequency="0.09" numOctaves="2" seed="7" result="wobble"/>
      <feDisplacementMap in="SourceGraphic" in2="wobble" scale="4.5" xChannelSelector="R" yChannelSelector="G" result="rough"/>
      <feTurbulence type="fractalNoise" baseFrequency="0.62" numOctaves="2" seed="3" result="grain"/>
      <feColorMatrix in="grain" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 -2.1 2.0" result="speckle"/>
      <feComposite in="rough" in2="speckle" operator="in"/>
    </filter>
  </defs>
</svg>

<header class="shell nav">
  <a class="wordmark" href="#top">Derecho mexicano <i>en Lean</i></a>
  <nav class="pills" aria-label="Secciones">
    <a class="pill" href="#hallazgos">Hallazgos</a>
    <a class="pill" href="#jornada">Jornada 2027</a>
    <a class="pill" href="#cff">Código Fiscal</a>
  </nav>
</header>

<main id="top">
  <section class="hero">
    <figure class="hero-art">
      <div class="hero-plot" id="hero-plot"><svg role="img" aria-label="Dos lecturas del pago de horas extra parten juntas en 2026, se separan de 2027 a 2029 y vuelven a coincidir en 2030."></svg></div>
      <figcaption>Horas extra por semana que se pagan al doble, según dos lecturas literales de la Ley Federal del Trabajo.</figcaption>
    </figure>
    <div class="hero-text">
      <h1>Verificamos __LAWS__ leyes mexicanas. Esto fue lo que encontramos.</h1>
      <p>Cotejamos el texto vigente de __LAWS__ leyes, reglamentos y códigos —federales y estatales— con las normas a las que remiten. Confirmamos __DEFECTS__ defectos activos: en su mayoría, remisiones a artículos derogados o que nunca existieron.</p>
      <p>Además, formalizamos en Lean 4 —un verificador de demostraciones matemáticas— la reforma laboral que arranca en 2027 y el catálogo de multas del Código Fiscal. Las pruebas señalan con precisión dónde la ley admite dos lecturas incompatibles y dónde sigue sancionando faltas que dejaron de existir.</p>
      <div class="pills">
        <a class="pill" href="#hallazgos">Ver los hallazgos ↓</a>
        <a class="pill" href="#jornada">Explorar Jornada 2027</a>
      </div>
    </div>
  </section>

  <div class="shell">
    <div class="strip">
      <div><p class="n">__DEFECTS__</p><p class="l">defectos vigentes confirmados</p></div>
      <div><p class="n">__LAWS__</p><p class="l">leyes, reglamentos y códigos verificados</p></div>
      <div><p class="n">__WINDOW__</p><p class="l">años en que la reforma laboral admite dos lecturas del pago de horas extra</p></div>
      <div><p class="n">__CFF_YEARS__ años</p><p class="l">de multas actualizadas para dos infracciones fiscales derogadas</p></div>
    </div>
  </div>

  <section class="finding shell" id="hallazgos">
    <div class="head">
      <p class="kicker">Hallazgo 1: Remisiones rotas</p>
      <h2>Leyes vigentes remiten a artículos derogados o que nunca existieron</h2>
      <p class="stand">Son __DEFECTS__ defectos repartidos en __N_ALL__ ordenamientos federales y estatales. Cada caso fue cotejado contra el texto oficial y el decreto que derogó o reformó la norma citada.</p>
      <div class="pills" id="filters" role="group" aria-label="Filtrar hallazgos">
        <button class="pill" type="button" data-filter="featured" aria-pressed="true">Destacados (__N_FEATURED__)</button>
        <button class="pill" type="button" data-filter="all" aria-pressed="false">Todos (__N_ALL__)</button>
        <button class="pill" type="button" data-filter="federal" aria-pressed="false">Federales (__N_FEDERAL__)</button>
        <button class="pill" type="button" data-filter="state" aria-pressed="false">Códigos estatales (__N_STATE__)</button>
      </div>
    </div>
    <div class="cards" id="cards">__CARDS__</div>
  </section>

  <section class="finding shell" id="jornada">
    <div class="head">
      <p class="kicker">Hallazgo 2: Jornada laboral 2027–2030</p>
      <h2>Dos lecturas literales del artículo 68 de la Ley Federal del Trabajo se separan en 2027 y vuelven a coincidir en 2030</h2>
      <p class="stand">Entre 2027 y 2030, la semana ordinaria baja gradualmente de __ORD_FIRST__ a __ORD_LAST__ horas. El artículo 68 ordena pagar al triple el tiempo extra que exceda «lo establecido en el artículo 66»: ese artículo fija __LITERAL__ horas, pero el transitorio Cuarto fija __CUARTO_SEQ__.</p>
    </div>
    <div class="canvas">
      <svg class="paper" aria-hidden="true"></svg>
      <div class="year-row">
        <div>
          <p class="fig-title">Horas extra por semana que se pagan al doble antes de pagarse al triple</p>
          <p class="legend">
            <span><i class="dab blue"></i>Lectura literal del art. 66</span>
            <span><i class="dab rose"></i>Lectura del transitorio Cuarto</span>
            <span><i class="dab sage"></i>Ambas coinciden</span>
          </p>
        </div>
        <div class="pills" id="year-pills" role="group" aria-label="Elegir año">__YEAR_PILLS__</div>
      </div>
      <figure id="chart"><svg role="img" aria-label="Tope semanal de horas extra a pago doble según cada lectura, de 2026 a 2030. La lectura literal fija __LITERAL__ horas desde 2027. La del transitorio Cuarto fija __CUARTO_SEQ__."></svg></figure>
    </div>
    <p class="callout" id="callout" aria-live="polite"></p>
    <div class="metrics">
      <div class="metric">
        <p class="k"><i class="dab rose" id="m-pay-dab"></i>Brecha en pago de horas extra</p>
        <p class="v" id="m-pay-v"></p>
        <p class="u" id="m-pay-u"></p>
        <p class="d" id="m-pay-d"></p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab stone"></i>Semana comprimida, 4×10 h + 6 h</p>
        <p class="v">8<small>frente a</small>0</p>
        <p class="u">horas extra en una misma semana de 46 horas, en 2027</p>
        <p class="d">Cuatro días de 10 horas y uno de 6 no generan tiempo extra si un acuerdo del artículo 58 redistribuye la semana. Si prevalece el tope diario del artículo 61, generan 8 horas extra.</p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab ochre"></i>Dispersión del salario por hora</p>
        <p class="v" id="m-spread-v"></p>
        <p class="u" id="m-spread-u"></p>
        <p class="d">El transitorio Séptimo protege el salario, pero no define cómo calcular la tarifa por hora. Dividir el salario diario entre 8 da un valor; dividir el pago de seis o siete días entre el tope semanal da otros dos. La brecha crece cada año y no desaparece en 2030.</p>
        <div class="steps" id="m-spread-steps">__SPREAD_STEPS__</div>
      </div>
    </div>
  </section>

  <section class="finding shell" id="cff">
    <div class="head">
      <p class="kicker">Hallazgo 3: Código Fiscal de la Federación</p>
      <h2>__CFF_YEARS_WORD__ años de multas para infracciones que ya no existen</h2>
      <p class="stand">El artículo 81 del Código Fiscal enumera __N_TILES__ infracciones y el artículo 82 fija sus multas. Dos infracciones se derogaron en __CFF_REPEAL_YEAR__. Sus multas siguen en el texto y sus montos se actualizan por inflación.</p>
    </div>
    <div class="canvas">
      <svg class="paper" aria-hidden="true"></svg>
      <div class="cff">
        <div>
          <p class="fig-title">Las __N_TILES__ fracciones del artículo 81 del Código Fiscal</p>
          <p class="legend">
            <span><i class="dab sage"></i>Vigentes y con multa (__N_ACTIVE__)</span>
            <span><i class="dab stone"></i>Derogadas, sin multa (__N_REPEALED__)</span>
            <span><i class="dab rose"></i>Derogadas, con multa vigente (__N_ORPHAN__)</span>
          </p>
          <div id="waffle"><svg role="group" aria-label="Fracciones del artículo 81. Elige una para ver su estado."></svg></div>
        </div>
        <div class="inspect" id="inspect" aria-live="polite"></div>
      </div>
    </div>
    <div class="takeaways">
      <div>
        <h3>Dos multas vigentes, sin infracción que sancionar</h3>
        <p>De los __N_BRACKETS__ rangos de multa del artículo 82, exactamente dos castigan fracciones que el artículo 81 derogó el __CFF_REPEAL_DATE__: la fracción XIII conserva una multa de __XIII_LO__ a __XIII_HI__ MXN y la XV, de __XV_LO__ a __XV_HI__ MXN.</p>
      </div>
      <div>
        <h3>Actualizar los montos nunca corregirá el error</h3>
        <p>El Anexo 5 de la Resolución Miscelánea Fiscal ajusta las cantidades por inflación. Lean demuestra que ninguna actualización de montos, sin importar sus cifras, elimina estas dos multas huérfanas: solo una reforma del Congreso puede hacerlo.</p>
      </div>
    </div>
  </section>

  <footer class="shell">
    <div class="colophon">
      <div>
        <p>Fuentes: textos consolidados de la Suprema Corte de Justicia de la Nación y decretos publicados en el Diario Oficial de la Federación y en los periódicos oficiales de los estados.</p>
        <p>Demostraciones verificadas íntegramente por el núcleo de Lean 4.36.0 (sin axiomas adicionales ni pasos pendientes). Proyecto en desarrollo: comentarios, correcciones y sugerencias son bienvenidos en <a href="https://github.com/CoyStan/lean-mexican-law" style="color:var(--ink);text-decoration-color:var(--line-2);text-underline-offset:3px;">el repositorio</a>, donde seguimos ampliando la cobertura de leyes y análisis formales.</p>
      </div>
      <p class="right">Investigación en curso con fines informativos. No constituye asesoría legal ni una determinación sobre la vigencia de ninguna norma.</p>
    </div>
  </footer>
</main>
<script>__JS__</script>
</body>
</html>
"""

assert cff_years == 13
tokens = {
    "__CSS__": CSS,
    "__JS__": JS.replace("__DATA__", data_json),
    "__CARDS__": "".join(card_html(c) for c in cards),
    "__YEAR_PILLS__": year_pills,
    "__SPREAD_STEPS__": spread_steps,
    "__LAWS__": str(summary["laws"]),
    "__DEFECTS__": str(confirmed_total),
    "__WINDOW__": window_label,
    "__CFF_YEARS_WORD__": "Trece",
    "__CFF_YEARS__": str(cff_years),
    "__CFF_REPEAL_YEAR__": str(CFF_REPEAL_YEAR),
    "__CFF_REPEAL_DATE__": CFF_REPEAL_DATE,
    "__N_ALL__": str(len(cards)),
    "__N_FEATURED__": str(n_featured),
    "__N_FEDERAL__": str(n_federal),
    "__N_STATE__": str(n_state),
    "__ORD_FIRST__": str(ordinary[2026]),
    "__ORD_LAST__": str(ordinary[2030]),
    "__LITERAL__": str(literal_66),
    "__CUARTO_SEQ__": ", ".join(str(cuarto[y]) for y in reform_years[:-1]) + f" y {cuarto[reform_years[-1]]}",
    "__N_TILES__": str(len(cff_tiles)),
    "__N_ACTIVE__": str(cff_counts["active"]),
    "__N_REPEALED__": str(cff_counts["repealed"]),
    "__N_ORPHAN__": str(cff_counts["orphan"]),
    "__N_BRACKETS__": str(len(brackets)),
    "__XIII_LO__": xiii["lo"], "__XIII_HI__": xiii["hi"],
    "__XV_LO__": xv["lo"], "__XV_HI__": xv["hi"],
}
page = PAGE
for token, value in tokens.items():
    assert token in page, token
    page = page.replace(token, value)
leftover = re.findall(r"__[A-Z0-9_]+__", page)
assert not leftover, leftover

out = docs_dir / "index.html"
out.write_text(page, "utf8")
print(f"Wrote {out} ({out.stat().st_size:,} bytes)")
