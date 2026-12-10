#!/usr/bin/env python3
"""Freshness and confirmed-defect collision checker (stdlib only, Python 3.11+).

For every law in ``data/laws.csv`` it asks SCJN's Reforma API for the law's
reform history and reports:

* the latest reform **by publication date** (never by raw ``reformaId``: SCJN
  sometimes backfills old reforms with higher ids, e.g. ley-de-coordinacion-fiscal
  reformaId=41 is a 1982 erratum while reformaId=40 is the 2024-01-03 decree);
* whether that reform is newer than the edition we compiled
  (``edition_published_at``);
* whether any newer reform mentions an article tied to a row of
  ``faults/confirmed_defects.csv`` (a decree can refill a repealed slot, e.g.
  tamaulipas-codigo-civil Decreto 66-1543 refilling art. 138 fr. X);
* a ``NO VIGENTE`` / abrogated flag when the endpoint exposes one.

The sibling ``radar-normativo-mx`` checkout is read strictly read-only, only to
resolve each law's SCJN ``idOrdenamiento`` from ``public/data/laws/index.json``
(``laws[].sourceUrl`` carries ``idOrd=<n>``).

Usage:
    python3 tools/check_freshness.py --self-test
    python3 tools/check_freshness.py [--law-id SLUG] [--limit N] [--delay 0.5]
                                     [--radar-dir DIR] [--out report.json]
"""

from __future__ import annotations

import argparse
import csv
import json
import re
import sys
import time
import unicodedata
import urllib.request
from datetime import date, datetime
from pathlib import Path

repo_root = Path(__file__).resolve().parent.parent
scow_reforma_url = (
    "https://legislacion.scjn.gob.mx/SCOW-API/api/Scow/Reforma"
    "?idOrdenamiento={id_ord}&numeroPagina={page}&tamanioPagina={size}"
)
user_agent = "lean-mexican-law-freshness-check/1.0 (research; read-only)"

spanish_months = {
    "enero": 1, "febrero": 2, "marzo": 3, "abril": 4, "mayo": 5, "junio": 6,
    "julio": 7, "agosto": 8, "septiembre": 9, "setiembre": 9, "octubre": 10,
    "noviembre": 11, "diciembre": 12,
}


# ---------------------------------------------------------------- dates

def parse_scjn_date(value) -> date:
    """Parse a SCJN publication date; raise ValueError if unparseable."""
    if not isinstance(value, str) or not value.strip():
        raise ValueError(f"unparseable publication date: {value!r}")
    text = value.strip()
    m = re.fullmatch(r"(\d{4})-(\d{2})-(\d{2})(?:[T ].*)?", text)
    if m:
        return date(int(m[1]), int(m[2]), int(m[3]))
    m = re.fullmatch(r"(\d{1,2})/(\d{1,2})/(\d{4})(?:[T ].*)?", text)
    if m:
        return date(int(m[3]), int(m[2]), int(m[1]))
    m = re.fullmatch(
        r"(\d{1,2})\s+de\s+([a-záéíóú]+)\s+de(?:l)?\s+(\d{4})", text.lower()
    )
    if m and m[2] in spanish_months:
        return date(int(m[3]), spanish_months[m[2]], int(m[1]))
    raise ValueError(f"unparseable publication date: {value!r}")


def pick_latest_reform(reforms: list[dict]) -> dict:
    """Return the reform with the maximum publication date.

    Ties are broken by the highest ``reformaId``. Raises ValueError on an empty
    list or on any unparseable ``fechaPublicacion`` (no silent skipping).
    """
    if not reforms:
        raise ValueError("no reforms to pick from")
    return max(
        reforms,
        key=lambda r: (parse_scjn_date(r["fechaPublicacion"]), int(r["reformaId"])),
    )


# ---------------------------------------------------------------- vigencia

def detect_no_vigente(reforms: list[dict]) -> bool:
    """True if SCJN's structured vigencia field flags the law as NO VIGENTE / abrogated."""
    for r in reforms:
        for key in ("vigencia", "estatus", "estatusVigencia"):
            value = r.get(key)
            if isinstance(value, str) and re.search(r"\bNO\s+VIGENTE\b|ABROGAD", value.upper()):
                return True
        if r.get("vigente") is False:
            return True
    return False


# ---------------------------------------------------------------- articles

# A lone letter suffix is accepted after a hyphen, or after a space only when
# uppercase and not a conjunction/preposition (Y, E, O, U, or A before a digit).
_words = r"bis|ter|quater|quinquies|sexies|septies|octies|nonies|decies"
_art_token = re.compile(
    rf"\b(\d+)(?:(?:\s*-\s*|\s+)((?i:{_words})(?![a-z]))|-\s*([a-zA-Z])(?![a-zA-Z])"
    rf"|\s+(?![YEOU](?![a-zA-Z]))(?!A\s*\d)([A-Z])(?![a-zA-Z]))?"
)
_art_intro = re.compile(r"\b(?:articulos?|arts?\.?)\s", re.IGNORECASE)


def _normalize(text: str) -> str:
    decomposed = unicodedata.normalize("NFD", text)
    return "".join(c for c in decomposed if not unicodedata.combining(c))


def _reform_text(reform: dict) -> str:
    return " ".join(
        str(reform.get(k) or "") for k in ("descripcion", "reforma", "extracto", "decreto", "resumen")
    )


def normalize_article_key(key: str) -> str:
    """Normalize ``59 A`` / ``59-A`` / ``Article 59-A`` -> ``59-a``."""
    m = _art_token.search(_normalize(key))
    if not m:
        raise ValueError(f"not an article key: {key!r}")
    return _token_key(m)


def _token_key(m: re.Match) -> str:
    suffix = m[2] or m[3] or m[4]
    return f"{m[1]}-{suffix.lower()}" if suffix else m[1]


def extract_article_mentions(text: str) -> set[str]:
    """Article keys named after ``Artículo(s)`` / ``Art.`` (lists included)."""
    plain = _normalize(text)
    found: set[str] = set()
    for intro in _art_intro.finditer(plain):
        pos = intro.end()
        while True:
            m = _art_token.match(plain, pos)
            if not m:
                break
            found.add(_token_key(m))
            sep = re.match(r"\s*(?:,|\by\b|\be\b|\bal\b|\ba\b)\s*", plain[m.end():], re.IGNORECASE)
            if not sep:
                break
            pos = m.end() + sep.end()
    return found


def detect_defect_collisions(
    law_id: str,
    newer_reforms: list[dict],
    confirmed_defects: list[dict],
    edition_published_at: str | None = None,
) -> list[dict]:
    """Flag reforms newer than the edition that mention a defect's articles.

    A defect row is relevant if ``law_id`` equals its ``law_id`` (citing side,
    matched on the article of ``unit_id``) or its ``target_law_id`` (cited side,
    matched on ``cited_key``). ``newer_reforms`` are expected to be pre-filtered;
    if ``edition_published_at`` is given, older reforms are skipped.
    """
    cutoff = parse_scjn_date(edition_published_at) if edition_published_at else None
    collisions = []
    for reform in newer_reforms:
        reform_date = parse_scjn_date(reform["fechaPublicacion"])
        if cutoff is not None and reform_date <= cutoff:
            continue
        mentioned = extract_article_mentions(_reform_text(reform))
        matched: set[str] = set()
        ref_keys: set[str] = set()
        for row in confirmed_defects:
            hits = set()
            if row["law_id"] == law_id and row["unit_id"].startswith("article:"):
                unit_key = normalize_article_key(row["unit_id"].split(":", 1)[1])
                if unit_key in mentioned:
                    hits.add(unit_key)
            if row["target_law_id"] == law_id and row["cited_key"]:
                cited = normalize_article_key(row["cited_key"])
                if cited in mentioned:
                    hits.add(cited)
            if hits:
                matched |= hits
                ref_keys.add(row["ref_key"])
        if ref_keys:
            collisions.append({
                "law_id": law_id,
                "reform_date": reform_date.isoformat(),
                "reforma_id": int(reform["reformaId"]),
                "matched_articles": sorted(matched),
                "ref_keys": sorted(ref_keys),
            })
    return sorted(collisions, key=lambda c: (c["reform_date"], c["reforma_id"]))


# ---------------------------------------------------------------- data io

def read_csv(path: Path) -> list[dict]:
    with path.open(newline="", encoding="utf-8") as fh:
        return list(csv.DictReader(fh))


def _read_json_maybe_gz(path: Path) -> dict | None:
    if path.exists():
        return json.loads(path.read_text(encoding="utf-8"))
    gz = path.with_name(path.name + ".gz")
    if gz.exists():
        import gzip
        with gzip.open(gz, "rt", encoding="utf-8") as fh:
            return json.load(fh)
    return None


def load_idords(radar_dir: Path, law_ids: list[str] | None = None) -> dict[str, int]:
    """Map law_id -> SCJN idOrdenamiento from radar's index and law provenance (read-only)."""
    index = json.loads((radar_dir / "public/data/laws/index.json").read_text(encoding="utf-8"))
    result: dict[str, int] = {}
    for law in index["laws"]:
        lid = law["sourceId"]
        m = re.search(r"[?&]idOrd=(\d+)", law.get("sourceUrl") or "")
        if m:
            result[lid] = int(m[1])
            continue
        doc = _read_json_maybe_gz(radar_dir / "public/data/laws" / f"{lid}.json")
        scjn = (doc or {}).get("provenance", {}).get("scjn") or {}
        if scjn.get("idOrdenamiento"):
            result[lid] = int(scjn["idOrdenamiento"])
    # Also resolve curated texts (stored outside laws/index.json) via their provenance.scjn.idOrdenamiento
    for lid in law_ids or []:
        if lid in result:
            continue
        for candidate in (
            radar_dir / "public/data" / lid / "latest.json",
            radar_dir / "public/data/laws" / f"{lid}.json",
        ):
            doc = _read_json_maybe_gz(candidate)
            scjn = (doc or {}).get("provenance", {}).get("scjn") or {}
            if scjn.get("idOrdenamiento"):
                result[lid] = int(scjn["idOrdenamiento"])
                break
    return result


def fetch_reforms(id_ord: int, delay: float, size: int = 100) -> list[dict]:
    """Fetch every page of the Reforma list (key ``resultados``)."""
    items: list[dict] = []
    page = 1
    while True:
        req = urllib.request.Request(
            scow_reforma_url.format(id_ord=id_ord, page=page, size=size),
            headers={"Accept": "application/json", "User-Agent": user_agent},
        )
        with urllib.request.urlopen(req, timeout=60) as resp:
            body = json.load(resp)
        batch = body.get("resultados") or []
        items.extend(batch)
        if not batch or len(items) >= int(body.get("tamanio") or 0):
            return items
        page += 1
        time.sleep(delay)


# ---------------------------------------------------------------- live

def check_law(law: dict, id_ord: int, defects: list[dict], delay: float) -> dict:
    reforms = fetch_reforms(id_ord, delay)
    row = {
        "law_id": law["law_id"],
        "id_ord": id_ord,
        "edition_published_at": law["edition_published_at"],
        "reform_count": len(reforms),
        "latest_reform_date": None,
        "latest_reforma_id": None,
        "stale": False,
        "no_vigente": detect_no_vigente(reforms),
        "collisions": [],
    }
    if not reforms:
        return row
    latest = pick_latest_reform(reforms)
    latest_date = parse_scjn_date(latest["fechaPublicacion"])
    cutoff = parse_scjn_date(law["edition_published_at"])
    row["latest_reform_date"] = latest_date.isoformat()
    row["latest_reforma_id"] = int(latest["reformaId"])
    row["stale"] = latest_date > cutoff
    newer = [r for r in reforms if parse_scjn_date(r["fechaPublicacion"]) > cutoff]
    row["collisions"] = detect_defect_collisions(law["law_id"], newer, defects, law["edition_published_at"])
    return row


def run_live(args) -> int:
    laws = read_csv(repo_root / "data/laws.csv")
    defects = read_csv(repo_root / "faults/confirmed_defects.csv")
    if args.law_id:
        laws = [l for l in laws if l["law_id"] == args.law_id]
        if not laws:
            raise SystemExit(f"unknown law id: {args.law_id}")
    laws.sort(key=lambda l: l["law_id"])
    if args.limit:
        laws = laws[: args.limit]
    id_ords = load_idords(Path(args.radar_dir), [row["law_id"] for row in laws])
    rows = []
    for i, law in enumerate(laws):
        if i:
            time.sleep(args.delay)
        rows.append(check_law(law, id_ords[law["law_id"]], defects, args.delay))
    print("| law_id | edition | latest reform | reforma_id | stale | no_vigente | collisions |")
    print("| --- | --- | --- | --- | --- | --- | --- |")
    for r in rows:
        print(
            f"| {r['law_id']} | {r['edition_published_at']} | {r['latest_reform_date']} "
            f"| {r['latest_reforma_id']} | {'YES' if r['stale'] else 'no'} "
            f"| {'YES' if r['no_vigente'] else 'no'} | {len(r['collisions'])} |"
        )
    for r in rows:
        for c in r["collisions"]:
            print(
                f"\nCOLLISION {c['law_id']} reform {c['reform_date']} (reforma_id {c['reforma_id']}): "
                f"articles {', '.join(c['matched_articles'])}; ref_keys: {'; '.join(c['ref_keys'])}"
            )
    if args.out:
        Path(args.out).write_text(
            json.dumps({"laws": rows}, ensure_ascii=False, indent=2, sort_keys=True) + "\n",
            encoding="utf-8",
        )
    return 0


# ---------------------------------------------------------------- self-test

def run_self_test() -> int:
    # a) real ley-de-coordinacion-fiscal backfill pattern: id 41 is a 1982 erratum.
    reforms = [
        {"reformaId": 41, "fechaPublicacion": "1982-04-15"},
        {"reformaId": 40, "fechaPublicacion": "03/01/2024"},
        {"reformaId": 39, "fechaPublicacion": "2023-12-31T00:00:00"},
    ]
    latest = pick_latest_reform(reforms)
    assert latest["reformaId"] == 40 and parse_scjn_date(latest["fechaPublicacion"]) == date(2024, 1, 3), latest
    tie = pick_latest_reform([{"reformaId": 1, "fechaPublicacion": "2024-01-03"},
                              {"reformaId": 2, "fechaPublicacion": "3 de enero de 2024"}])
    assert tie["reformaId"] == 2
    try:
        pick_latest_reform([{"reformaId": 1, "fechaPublicacion": "n/a"}])
    except ValueError:
        pass
    else:
        raise AssertionError("unparseable date must fail fast")
    assert detect_no_vigente([{"reformaId": 1, "vigencia": "NO VIGENTE"}])
    assert not detect_no_vigente(reforms)
    print("ok a) pick_latest_reform picked reformaId=40 dated 2024-01-03 over backfilled id 41 (1982)")

    # c) real repo data.
    laws = read_csv(repo_root / "data/laws.csv")
    defects = read_csv(repo_root / "faults/confirmed_defects.csv")
    assert laws and defects
    for col in ("law_id", "edition_published_at", "source_url"):
        assert col in laws[0], col
    for col in ("ref_key", "law_id", "unit_id", "target_law_id", "cited_key"):
        assert col in defects[0], col
    for law in laws:
        parse_scjn_date(law["edition_published_at"])
    print(f"ok c) read {len(laws)} laws and {len(defects)} confirmed defects")

    # b) real tamaulipas-codigo-civil case: Decreto 66-1543 (2026-12-04) refills art. 138 fr. X.
    tam = next(l for l in laws if l["law_id"] == "tamaulipas-codigo-civil")
    assert tam["edition_published_at"] == "2026-03-30", tam["edition_published_at"]
    decree = {
        "reformaId": 1,
        "fechaPublicacion": "2026-12-04",
        "descripcion": "DECRETO 66-1543 SE REFORMA EL ARTÍCULO 138, FRACCIÓN X, DEL CÓDIGO CIVIL PARA EL ESTADO DE TAMAULIPAS",
    }
    hits = detect_defect_collisions(tam["law_id"], [decree], defects, tam["edition_published_at"])
    expected = next(d["ref_key"] for d in defects
                    if d["law_id"] == "tamaulipas-codigo-civil" and d["unit_id"] == "article:230"
                    and d["cited_key"] == "138" and d["cited_fraccion"] == "X")
    assert len(hits) == 1 and expected in hits[0]["ref_keys"] and "138" in hits[0]["matched_articles"], hits
    assert not detect_defect_collisions(tam["law_id"], [{**decree, "fechaPublicacion": "2026-01-01"}],
                                        defects, tam["edition_published_at"])
    assert extract_article_mentions("artículos 59-A, 60 y 61 Bis") == {"59-a", "60", "61-bis"}
    print(f"ok b) tamaulipas decree 2026-12-04 collides: {json.dumps(hits[0], ensure_ascii=False)}")
    print("self-test passed")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--self-test", action="store_true", help="offline checks, no network")
    ap.add_argument("--law-id", help="check only this law slug")
    ap.add_argument("--limit", type=int, default=0, help="check at most N laws (sorted by law_id)")
    ap.add_argument("--delay", type=float, default=0.5, help="seconds between requests")
    ap.add_argument("--radar-dir", default=str(repo_root.parent / "radar-normativo-mx"),
                    help="radar-normativo-mx checkout (read-only)")
    ap.add_argument("--out", help="write deterministic JSON report here")
    args = ap.parse_args()
    return run_self_test() if args.self_test else run_live(args)


sys.exit(main())
