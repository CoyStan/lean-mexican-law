#!/usr/bin/env python3
"""Inventory all three DOF editions, retain literal timing clauses, join to the reviewed calendar.

Full build:
    python3 tools/calendar_dof_index.py --cache /tmp/dof --through 2026-12-24

Incremental update (adds only days after the existing index's `through`, keeping past records byte-identical):
    python3 tools/calendar_dof_index.py --cache /tmp/dof --append --through 2026-12-26
    python3 tools/calendar_dof_index.py --cache /tmp/dof --existing reviews/calendario_dof_2026_12.json --through 2026-12-26 --out /tmp/out.json

A missing page stops the run. The cache keeps the original bytes, including volatile navigation.
For embedded documents save the iframe as CODE.embedded and its UTF-8 text as CODE.txt:
for HTML wrap in <div id='DivDetalleNota'> before extract_dof_note.py, for PDF use PyMuPDF
page.get_text("blocks"), one whitespace-normalized block per line. Review those files before rerunning.
The text scan is deliberately inclusive. It records conditional terms, earlier clauses and references
to other years for review. Only the separately edited calendar decides which dates become reminders.
"""
import argparse
import hashlib
import html
import json
import re
import subprocess
import sys
import time
from datetime import date, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MONTHS = "enero febrero marzo abril mayo junio julio agosto septiembre octubre noviembre diciembre".split()
DATES = re.compile(
    r"\b(0?[1-9]|[12]\d|3[01]|primero)(?:o\.?|º|°)? de (" + "|".join(MONTHS)
    + r") de(?:l)? (?:año )?(20\d\d)\b", re.I)
TERM = re.compile(
    r"\b(?:plazos?|días? (?:naturales|hábiles|posteriores|siguientes)|meses? (?:posteriores|siguientes)|"
    r"entr(?:a|ará|an|arán) en vigor|surtir[áa]n? (?:sus )?efectos|vigencia|a más tardar|"
    r"posteriores? a|a partir de|contados? a partir|dentro de|en un periodo de|a los \w+ días)", re.I)
HEADER = re.compile(r"^(?:(?:artículos?|disposiciones|reglas?) )?transitori[oa]s?\b", re.I)
EXCLUSIONS = [
    ("Expropiación u ocupación individual", r"se expropia|se ordena la ocupación temporal"),
    ("Convocatoria de contratación", r"licitación pública"),
    ("Actuación judicial", r"^sentencia|^edictos?|^aviso judicial"),
    ("Tipo de cambio", r"^tipo de cambio"),
    ("Calendario presupuestario", r"^calendarios? .*presupuesto|calendario .*ministración"),
    ("Días inhábiles o suspensión de labores", r"inhábiles|no laborables|vacacional|suspensión de labores|"
     r"no se consideran hábiles|no se considerarán hábiles|suspenderán labores|receso de invierno"),
    ("Código de conducta", r"código de conducta"),
]
REASONS = {
    "5806483": "Cambio territorial y traslado de expedientes de cuatro tribunales agrarios.",
    "5807147": "Oposición al reconocimiento de una denominación de origen extranjera. Plazo de dos meses.",
    "5807148": "Oposición al reconocimiento de una denominación de origen extranjera. Plazo de dos meses.",
    "5807606": "Publicidad de las administradoras de ahorro para el retiro. Los plazos parten de un día hábil.",
    "5808133": "Trámites de investigación clínica ante la COFEPRIS. Inicio a los treinta días hábiles.",
    "5808287": "Bancos de importancia sistémica. El plazo depende de la publicación de la evaluación de abril.",
    "5808923": "Plazo interno del FOVISSSTE que corre desde el día hábil siguiente a la publicación.",
    "5808110": "Registro de reaseguradoras extranjeras y grupos atómicos. No regula los seguros médicos del público.",
    "5808630": "Norma técnica para la distribución de petrolíferos para aeronaves en aeródromos.",
    "5807947": "Reporte regulatorio C-0441 de las sociedades financieras populares, incluidos créditos renovados.",
    "5808537": "Calendario fitosanitario del SITAEX para aguacate de exportación.",
    "5805253": "Especificaciones de diseño, operación e inspección para estaciones de servicio.",
    "5803778": "Anexo técnico de seguridad informática para instituciones de crédito.",
    "5806331": "Calendario de registro, interoperabilidad e intercambio entre participantes de redes de tarjetas.",
    "5806355": "Obligaciones de cámaras de compensación para pagos con tarjetas.",
    "5807436": "Requerimientos de información al Banco de México para entidades financieras.",
    "5808803": "Plazo de la serie R08 para organismos y entidades de fomento.",
    "5807946": "La fecha de presentación se refiere al Sistema de Claves Vehiculares durante el periodo vacacional.",
    "5808906": "Estímulo semanal por zona fronteriza, sin cambio al régimen general del IEPS.",
    "5808907": "Estímulo semanal por zona fronteriza, sin cambio al régimen general del IEPS.",
    "5808138": "Lineamientos de operación y coordinación institucional del programa, sin convocatoria individual.",
}
# Independently reviewed intervals for technical notes. No business-day arithmetic.
OFFSETS = {
    "5804097": [180], "5804217": [46, 61], "5805253": [180], "5805844": [180],
    "5806115": [180], "5808630": [180, 360], "5808803": [366],
    "5806908": [60], "5806909": [60], "5806910": [60],
    "5807608": [181], "5807609": [181], "5807792": [181],
    "5807793": [181], "5807952": [181], "5808623": [180], "5808841": [16],
    "5803861": [732], "5808911": [1],
}
EMBEDDED = {"5804799", "5805734", "5805723", "5808803"}


_NETWORK_FETCHES = 0


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def fetch(path, url, delay=0.0):
    global _NETWORK_FETCHES
    if not path.exists():
        if _NETWORK_FETCHES > 0 and delay > 0:
            time.sleep(delay)
        tmp = path.with_suffix(".part")
        subprocess.run(["curl", "-fsSL", "--retry", "3", "--max-time", "120", url, "-o", tmp], check=True)
        tmp.replace(path)
        _NETWORK_FETCHES += 1
    return path.read_text("utf8")


def read_note(cache, code, day, delay=0.0):
    url = f"https://dof.gob.mx/nota_detalle.php?codigo={code}&fecha={day:%d/%m/%Y}"
    page = cache / f"{code}.html"
    text = cache / f"{code}.txt"
    body = fetch(page, url, delay=delay).split("id='DivDetalleNota'")[1].split("En el documento que usted")[0]
    frame = re.search(r"""<iframe\b[^>]*?src=["']([^"']+)""", body, re.I)
    extra = {}
    if frame:
        embedded = cache / f"{code}.embedded"
        assert embedded.exists() and text.exists(), f"Review the embedded document {code}: {frame[1]}"
        extra = {"embedded_url": html.unescape(frame[1]), "embedded_sha256": digest(embedded)}
    elif not text.exists():
        subprocess.run([sys.executable, ROOT / "tools/extract_dof_note.py", page, text], check=True)
    lines = [s.strip() for s in text.read_text("utf8").splitlines() if s.strip()]
    assert lines and not lines[0].startswith("En el documento que usted"), code
    return lines, dict(url=url, html_sha256=digest(page), text_sha256=digest(text), **extra)


def review(lines, code, title, day, entries, start):
    excluded = next((label for label, pat in EXCLUSIONS if re.search(pat, title, re.I)), None)
    clauses = []
    dates = set()
    in_transitory = False
    for line in lines:
        if HEADER.match(line):
            in_transitory = True
        elif re.match(r"^(?:Atentamente|Ciudad de México,|En cumplimiento de lo|Apéndice |Anexo |En el documento que)", line, re.I):
            in_transitory = False
        if excluded and not entries:
            continue
        found = []
        for match in DATES.finditer(line.lower()):
            dd, mm, yy = match.groups()
            try:
                value = date(int(yy), MONTHS.index(mm) + 1, 1 if dd == "primero" else int(dd))
            except ValueError:
                continue
            if value >= start:
                found.append(value.isoformat())
        if (found or re.search(r"de dos mil veinti(?:siete|ocho|nueve)|plazo improrrogable de dos meses", line, re.I)
                or (in_transitory and len(line) > 15) or
                (TERM.search(line) and re.search(r"publicación|entrada en vigor|en vigor|20(?:2[7-9]|3\d)|"
                                               r"veintisiete|días naturales|días hábiles|meses|años", line, re.I))):
            if line not in clauses:
                clauses.append(line)
            dates.update(found)
        if day + timedelta(days=1) >= start and re.search(r"entrará en vigor al día siguiente de su publicación", line, re.I):
            dates.add((day + timedelta(days=1)).isoformat())
    for days in OFFSETS.get(code, []):
        dates.add((day + timedelta(days=days)).isoformat())
    if code in {"5807128", "5807129", "5807130", "5807131"}:
        reason_hint = "El plazo de comentarios corre desde la publicación en la plataforma tecnológica, no desde este aviso."
    else:
        reason_hint = None
    if code == "5806483":
        dates.update(["2027-01-04", "2027-01-08", "2027-01-11", "2027-01-22"])
    if code == "5804626":
        dates.add("2027-05-24")  # Six months from the day after publication.
    if code in {"5807147", "5807148"}:
        dates.add("2027-02-09")  # Two months from publication.
    if code in {"5807950", "5808107", "5808108", "5808109"}:
        start_day = day + timedelta(days=1)
        dates.add(start_day.replace(year=start_day.year + 1).isoformat())
        reason_hint = "Doce meses para las entidades que opten por microfilmación o grabación."
    if code == "5805253":
        dates.add("2029-05-24")  # Sixth transitory, two years from commencement.
    if code == "5808537":
        dates.discard("2026-12-31")  # Recital quoting the superseded provision.
    dates = {value for value in dates if value >= start.isoformat()}
    for entry in entries:
        if entry["ics_eligible"] and entry["effective_date"] >= start.isoformat():
            dates.add(entry["effective_date"])
    if entries:
        reason = "Calendario. " + " / ".join(e["title_es"] for e in entries)
    elif excluded:
        reason = excluded + ". Fuera del alcance de la revisión de reformas."
    elif reason_hint:
        reason = reason_hint
    elif code in REASONS:
        reason = REASONS[code]
    elif title.startswith("Convenio"):
        reason = "Convenio entre las partes indicadas, sin plazo general para particulares."
    elif title.startswith(("Tasa ", "Tasas ", "Valor de la unidad", "Índice nacional", "Costo ")):
        reason = "Indicador financiero periódico, sin reforma."
    elif "Electoral" in title:
        reason = "Organización electoral o fiscalización de partidos y candidaturas."
    elif title.startswith("Aviso de consulta pública"):
        reason = "Consulta sobre un proyecto de norma. Plazo para comentarios, sin norma definitiva."
    elif dates:
        reason = "Acto sectorial, administrativo o de alcance individual. Se conservan sus fechas para revisión."
    elif clauses:
        reason = "Sin nueva fecha fija de alcance general desde el corte. Se conserva el texto de vigencia o plazo."
    else:
        reason = "No se identificó una entrada en vigor o plazo general posterior al corte."
    quote = next((e["quote"] for e in entries if e["quote"] in " ".join(lines)), None)
    if code == "5808537":
        quote = next(s for s in clauses if "15 de septiembre de 2027" in s)
    if not quote:
        quote = next((s for s in clauses if re.search(r"20(?:2[7-9]|3\d)|días naturales|en vigor", s, re.I)), lines[0])
    return dict(entries=[e["id"] for e in entries], reason=reason, quote=quote, dates_for_review=sorted(dates),
                clauses=clauses)


DEFAULT_SCOPE = (
    "Inventario de índices y cláusulas temporales. Las fechas detectadas son candidatas, incluidas referencias, "
    "no vencimientos certificados. Se conservan plazos literales sin convertir días hábiles. Si no hay cláusula, "
    "se cita el encabezado. Solo entries identifica las fichas seleccionadas."
)


def main():
    global _NETWORK_FETCHES
    _NETWORK_FETCHES = 0
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cache", type=Path, required=True)
    parser.add_argument("--since", type=date.fromisoformat, default=None)
    parser.add_argument("--through", type=date.fromisoformat, required=True)
    parser.add_argument("--out", type=Path, default=ROOT / "reviews/calendario_dof_2026_12.json")
    parser.add_argument("--existing", type=Path, default=None,
                        help="Existing index JSON to extend; past days are kept byte-identical without downloading.")
    parser.add_argument("--append", action="store_true",
                        help="Extend --out in place without downloading or rewriting past days.")
    parser.add_argument("--calendar", type=Path, default=ROOT / "reviews/calendario_reformas_2027.json")
    parser.add_argument("--delay", type=float, default=1.0,
                        help="Seconds to pause between network downloads (default: 1.0; ignored for cached files).")
    args = parser.parse_args()
    if args.append:
        if args.existing is not None and args.existing.resolve() != args.out.resolve():
            raise SystemExit("--append cannot be combined with a different --existing path")
        args.existing = args.out

    calendar = json.loads(args.calendar.read_text("utf8"))
    if args.existing is not None:
        existing = json.loads(args.existing.read_text("utf8"))
        since_day = date.fromisoformat(existing["since"])
        prev_through = date.fromisoformat(existing["through"])
        if args.since is not None and args.since != since_day:
            raise SystemExit(f"--since ({args.since}) does not match existing index since ({since_day})")
        if args.through < prev_through:
            raise SystemExit(f"--through ({args.through}) is earlier than existing index through ({prev_through})")
        editions = list(existing["editions"])
        notices = list(existing["notices"])
        if editions:
            assert editions[-1]["date"] == existing["through"], "Existing index editions do not end on through"
            assert all(ed["date"] <= existing["through"] for ed in editions), "Existing index has edition past through"
        assert all(n["date"] <= existing["through"] for n in notices), "Existing index has notice past through"
        seen_codes = {n["code"] for n in notices}
        assert len(seen_codes) == len(notices), "Existing index has duplicate notice codes"
        base_commit = existing["base_commit"]
        scope = existing["scope"]
        fetch_start = prev_through + timedelta(days=1)
    else:
        since_day = args.since or date(2026, 11, 13)
        if args.through < since_day:
            raise SystemExit(f"--through ({args.through}) is earlier than --since ({since_day})")
        editions, notices = [], []
        seen_codes = set()
        base_commit = calendar["base_commit"]
        scope = DEFAULT_SCOPE
        fetch_start = since_day

    if fetch_start <= args.through:
        args.cache.mkdir(exist_ok=True, parents=True)
        for offset in range((args.through - fetch_start).days + 1):
            day = fetch_start + timedelta(days=offset)
            for edition in ("MAT", "VES", "EXT"):
                url = f"https://dof.gob.mx/index.php?year={day:%Y}&month={day:%m}&day={day:%d}&edicion={edition}"
                page = html.unescape(fetch(args.cache / f"{day:%Y%m%d}{edition}", url, delay=args.delay))
                notes = {code: " ".join(re.sub("<[^>]+>", "", title).split()) for code, title in re.findall(
                    rf'nota_detalle.php\?codigo=(\d+)&fecha={day:%d/%m/%Y}[^>]*>(.*?)</a>', page, re.S)}
                assert set(notes) == set(re.findall(r"nota_detalle.php\?codigo=(\d+)", page)), url
                editions.append(dict(date=day.isoformat(), edition=edition, url=url, codes=list(notes)))
                for code, title in notes.items():
                    assert code not in seen_codes, f"Duplicate DOF code {code}"
                    seen_codes.add(code)
                    lines, source = read_note(args.cache, code, day, delay=args.delay)
                    entries = [e for e in calendar["entries"] if e.get("dof_code") == code]
                    data = review(lines, code, title, day, entries, args.through + timedelta(days=1))
                    notices.append(dict(date=day.isoformat(), edition=edition, code=code, title=title, **source, **data))
    assert len(notices) == len({n["code"] for n in notices})
    data = dict(base_commit=base_commit, since=since_day.isoformat(), through=args.through.isoformat(),
                scope=scope, editions=editions, notices=notices)
    args.out.parent.mkdir(exist_ok=True, parents=True)
    args.out.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", "utf8")


if __name__ == "__main__":
    main()
