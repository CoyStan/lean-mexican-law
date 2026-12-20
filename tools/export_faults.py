#!/usr/bin/env python3
"""Unified, deterministic export of every verified finding in lean-mexican-law.

Python 3.11+ stdlib only. Fails fast on any missing/malformed input.
Usage: python3 tools/export_faults.py [--out-dir faults/unified] | --self-test
"""
import argparse
import csv
import hashlib
import json
import re
import sqlite3
import sys
import tempfile
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
COLUMNS = [
    "fault_id", "family", "kind", "basis", "legal_status", "effective_date",
    "jurisprudence_ref", "law_id", "unit_id", "target_law_id", "cited_key",
    "cited_fraccion", "title", "summary", "quote", "official_dates",
    "verified_date", "source_file", "lean_theorem",
]
FAMILIES = {"reference", "numbering", "logic", "outdated", "wording"}
BASES = {"proved", "mechanical", "reading"}
LEGAL_STATUSES = {
    "open_defect",
    "resolved_by_jurisprudence",
    "contested_interpretation",
    "pending_vacatio_legis",
    "resolved_by_transitorio",
    "orphan_sanction_inapplicable",
}
OUTPUTS = ["all_faults.csv", "all_faults.jsonl", "all_faults.sqlite", "summary.json"]

# audit finding group -> family (finding ids in AUDIT_FAMILY_OVERRIDE take precedence)
GROUP_FAMILY = {
    "broken_or_misnumbered": "numbering",
    "logical_or_mathematical": "logic",
    "logical_or_procedural": "logic",
    "residual_abolished": "outdated",
}
# these cite a fraction that no longer exists, i.e. a dangling reference, not a numbering slip
AUDIT_FAMILY_OVERRIDE = {
    "cpeum_art79_repealed_95_ii": "reference",
    "cpeum_art122_repealed_95_ii": "reference",
}
# amparo/cnpp audit JSON carry no `proved_in_lean`; the theorems live in the Lean modules.
# Each id is mapped to the theorem that covers it; existence is checked against the .lean file.
LEAN_THEOREM_BY_FINDING = {
    "lamp_art126_vs_127_extradicion": "extradition_art126_vs_art127_antinomy",
    "lamp_art158_wrong_title": "art158_wrong_title_reference",
    "lamp_art88_wrong_paragraph": "art88_and_art129_paragraph_shifts",
    "lamp_art129_xii_cpeum22_para_shift": "art88_and_art129_paragraph_shifts",
    "lamp_art254_unitless_fine": "art254_unitless_fine_vs_uma_clause",
    "cnpp_art476_disjoint_hearing_windows": "art476_hearing_windows_disjoint",
    "cnpp_art82_vs_87_notif_electronica": "electronic_notification_art82_vs_art87_clash",
    "cnpp_art417_imputable_inversion": "art417_imputable_polarity_inversion",
    "cnpp_art239_vs_240_inverted_polarity": "art239_art240_seizure_polarity_inversion",
    "cnpp_art337_discovery_cost_contradiction": "art337_cost_bearer_and_art410_422_contradictions",
    "cnpp_art410_vs_422_corporate_culpability": "art337_cost_bearer_and_art410_422_contradictions",
    "cnpp_art187_192_para7_shift": "art187_192_art471_shifts_and_core_timelines",
    "cnpp_art471_para2_vs_para3": "art187_192_art471_shifts_and_core_timelines",
}
# level0 documented divergences: (family, basis); the Sinaloa entry is deliberately absent because
# the audit itself says it is a corpus gap "rather than falsely claimed as a current defect".
LEVEL0_CLASS = {
    "official_gazette_typo": ("numbering", "reading"),
    "compilation_formatting_glitch": ("wording", "reading"),
    "premature_consolidation_overwrite": ("outdated", "reading"),
}


def rel(path):
    return str(path.relative_to(ROOT))


def load_json(rel_path):
    return json.loads((ROOT / rel_path).read_text(encoding="utf-8"))


def row(**kw):
    unknown = set(kw) - set(COLUMNS)
    assert not unknown, unknown
    r = {c: "" for c in COLUMNS}
    r.update({k: ("" if v is None else str(v)) for k, v in kw.items()})
    if not r["legal_status"]:
        r["legal_status"] = "open_defect"
    assert r["family"] in FAMILIES, r["family"]
    assert r["basis"] in BASES, r["basis"]
    assert r["legal_status"] in LEGAL_STATUSES, r["legal_status"]
    assert r["fault_id"] and r["law_id"] and r["source_file"], r
    return r


def lean_theorems():
    names = set()
    for p in sorted((ROOT / "MxLaw").glob("*.lean")):
        names.update(re.findall(r"^theorem\s+([A-Za-z0-9_.']+)", p.read_text(encoding="utf-8"), re.M))
    return names


def rows_confirmed_defects():
    src = "faults/confirmed_defects.csv"
    out = []
    radar, positioned = set(), set()
    with open(ROOT / src, encoding="utf-8", newline="") as fh:
        for d in csv.DictReader(fh):
            key = (d["law_id"], d["unit_id"], d["target_law_id"], d["cited_key"], d["cited_fraccion"])
            (radar if "|radar|" in d["ref_key"] else positioned).add(key)
            out.append(row(
                fault_id="reference:" + d["ref_key"] + ("#" + d["cited_fraccion"] if d["cited_fraccion"] else ""), family="reference", kind=d["fault_kind"],
                basis="proved", legal_status=d.get("legal_status") or "open_defect",
                effective_date=d.get("effective_date") or "", law_id=d["law_id"], unit_id=d["unit_id"],
                target_law_id=d["target_law_id"], cited_key=d["cited_key"],
                cited_fraccion=d["cited_fraccion"], title=d["title"], summary=d["summary"],
                quote=d["citing_quote"], official_dates=d["official_dates"],
                verified_date=d["verified_date"], source_file=src))
    assert radar.isdisjoint(positioned), f"redundant radar faults: {sorted(radar & positioned)}"
    assert len(out) == len({r["fault_id"] for r in out}), "duplicate (ref_key, cited_fraccion) in confirmed_defects"
    return out


def rows_cff_orphans():
    src = "MxLaw/CffArt81_82.lean"
    text = (ROOT / src).read_text(encoding="utf-8")
    m = re.search(r"theorem exact_orphan_sanctions\s*:\s*orphanBrackets art81Fractions art82Brackets = \[([^\]]*)\]", text)
    assert m, "exact_orphan_sanctions theorem not found"
    orphans = re.findall(r'"([^"]+)"', m.group(1))
    assert orphans == ["cff82.xiii", "cff82.xv"], orphans
    repealed = set(re.findall(r'marker := "([^"]+)", repealed := true', text))
    brackets = {}
    for b in re.finditer(r'paramId := "([^"]+)", art82Fraction := "([^"]+)".*?targetArt81 := \[([^\]]*)\]', text):
        brackets[b.group(1)] = (b.group(2), re.findall(r'"([^"]+)"', b.group(3)))
    out = []
    for pid in orphans:
        frac82, targets = brackets[pid]
        dead = [t for t in targets if t in repealed]
        assert dead, pid
        for t in dead:
            out.append(row(
                fault_id=f"reference:cff:art82:{pid}->art81:{t}", family="reference",
                kind="orphan_sanction", basis="proved", law_id="cff", unit_id="article:82",
                target_law_id="cff", cited_key="81", cited_fraccion=t,
                legal_status="orphan_sanction_inapplicable",
                title=f"CFF art. 82 fr. {frac82}. Sanción sin infracción típica correlativa",
                summary=(f"La fracción {t} del art. 81 fue derogada. El monto del art. 82 fr. {frac82} "
                         "por sí solo no tipifica la conducta. El art. 5o. del CFF exige aplicación estricta "
                         "de las infracciones y sanciones (cf. SCJN P./J. 100/2006). "
                         "La prueba identifica la remisión huérfana. La calificación jurídica es editorial."),
                official_dates="DOF 2013-12-09 (repeal)", source_file=src,
                lean_theorem="exact_orphan_sanctions"))
    return out


def rows_duplicates():
    src = "reviews/duplicate_keys_audit.json"
    d = load_json(src)
    out = []
    for e in d["entries"]:
        if e["verdict"] != "confirmed_gazette_duplicate":
            assert e["verdict"] == "parser_or_capture_artifact", e["verdict"]
            continue
        out.append(row(
            fault_id=f"numbering:duplicate:{e['law_id']}:{e['second_unit_id']}", family="numbering",
            kind="duplicate_article_number", basis="proved", law_id=e["law_id"],
            unit_id=e["second_unit_id"], cited_key=e["article_key"],
            title=f"{e['law_id']} has two distinct articles numbered {e['article_key']}",
            summary=e["note_es"], quote=e["second_quote"], verified_date=d["verified_date"],
            source_file=src))
    assert len(out) == d["confirmed_gazette_duplicates"]
    return out


def rows_zombie_laws():
    src = "reviews/zombie_laws_audit.json"
    d = load_json(src)
    out = []
    for law in d["laws"]:
        out.append(row(
            fault_id="outdated:zombie_law:" + law["key"], family="outdated",
            kind="abrogated_law_live_citations", basis="mechanical", law_id=law["key"],
            cited_key=law["key"], title=f"Abrogated law still cited: {law['abrogated_law']}",
            summary=(f"Replaced by {law['replacement']}; still cited in {law['live_articles']} live "
                     f"articles across {law['live_laws']} laws ({law['live_federal_laws']} federal, "
                     f"{law['live_state_laws']} state)."),
            official_dates=law["abrogation_dof"], verified_date=d["verified_date"], source_file=src))
    for rid in d["orphan_reglamentos"]:
        out.append(row(
            fault_id="outdated:orphan_reglamento:" + rid, family="outdated",
            kind="orphan_reglamento", basis="mechanical", law_id=rid,
            title="Reglamento whose parent law was abrogated",
            summary="Regulation still in force whose enabling law has been abrogated.",
            verified_date=d["verified_date"], source_file=src))
    assert len(d["laws"]) == d["total_abrogated_laws_tracked"]
    assert len(d["orphan_reglamentos"]) == 3
    return out


def rows_zombie_organs():
    src = "reviews/zombie_organs_audit.json"
    d = load_json(src)
    out = []
    for r in d["live_references"]:
        out.append(row(
            fault_id=f"outdated:zombie_organ:{r['entity_key']}:{r['law_id']}:{r['unit_id']}",
            family="outdated", kind="abolished_organ_reference", basis="mechanical",
            law_id=r["law_id"], unit_id=r["unit_id"], cited_key=r["entity_key"],
            title=f"{r['title']} still refers to {r['entity_label']}",
            summary=f"[confidence: {r['confidence']}] {r['reason']}", quote=r["evidence_quote"],
            official_dates=r["abolished_ref"], source_file=src))
    assert len(out) == d["category_counts"]["live_zombie_reference"]
    return out


def rows_level0():
    src = "reviews/level0_dof_audit.json"
    d = load_json(src)
    out = []
    for x in d["documented_level0_divergences"]:
        if x["kind"] not in LEVEL0_CLASS:
            assert x["kind"] == "stale_state_capture", x["kind"]
            continue
        fam, basis = LEVEL0_CLASS[x["kind"]]
        out.append(row(
            fault_id="%s:level0:%s" % (fam, x["id"]), family=fam, kind=x["kind"], basis=basis,
            law_id=x["law_id"], title=x["provision"], summary=x["summary"],
            verified_date=d["audit_date"], source_file=src))
    return out


def rows_audit(src, theorems):
    d = load_json(src)
    law_id = d.get("law_id", "cpeum")
    out = []
    for f in d["findings"]:
        thm = f.get("proved_in_lean") or LEAN_THEOREM_BY_FINDING.get(f["id"], "")
        if thm:
            assert thm in theorems, f"{f['id']}: theorem {thm} not found in MxLaw/*.lean"
        fam = AUDIT_FAMILY_OVERRIDE.get(f["id"], GROUP_FAMILY[f["group"]])
        units = f["articles"]
        extra = f" [units: {'; '.join(units)}]" if len(units) > 1 else ""
        out.append(row(
            fault_id=f"{fam}:{law_id}:{f['id']}", family=fam, kind=f["group"],
            basis="proved" if thm else "reading",
            legal_status=f.get("legal_status") or "open_defect",
            effective_date=f.get("effective_date") or "",
            jurisprudence_ref=f.get("jurisprudence_ref") or "",
            law_id=law_id, unit_id=units[0],
            title=f["title_es"], summary=f["summary_es"] + extra,
            quote=" | ".join(q["quote"] for q in f["quotes"]), verified_date=d["audit_date"],
            source_file=src, lean_theorem=thm))
    assert len(out) == d["verified_findings_total"]
    return out


def rows_relative_range():
    src = "reviews/relative_range_verifications.json"
    d = load_json(src)
    out = []
    for e in d["entries"]:
        if e["verdict"] != "confirmed_defect" or e.get("already_in_confirmed_defects"):
            continue
        tkey = (e.get("target_unit_id") or "").removeprefix("article:")
        fid = f"reference:relrange:{e['law_id']}:{e['unit_id']}:{e['span_start']}:{e['category']}:{tkey}"
        title = f"{e['law_id']} {e['unit_id']} ({e['category']}): «{e['span_text']}» -> {e['target_status']}"
        out.append(row(
            fault_id=fid, family="reference", kind="relative_range_" + e["category"],
            basis="reading", law_id=e["law_id"], unit_id=e["unit_id"],
            target_law_id=e["target_law_id"], cited_key=tkey,
            title=title, summary=e["target_finding"], quote=e["citing_quote"],
            verified_date=e["verified_date"], source_file=src))
    assert len(out) == d["net_new_confirmed_defects"], (len(out), d["net_new_confirmed_defects"])
    return out


def rows_scjn_invalidations():
    src = "reviews/scjn_invalidations_audit.json"
    d = load_json(src)
    vdate = d["verified_date"]
    out = []
    specs = (
        ("actively_cited_entries", "scjn_invalidated_actively_cited", "actively_cited_confirmed_invalidated_unrepealed"),
        ("other_federal_entries", "scjn_invalidated_unrepealed_federal", "other_federal_confirmed_invalidated_unrepealed"),
    )
    for field, kind, total_key in specs:
        n = 0
        for e in d[field]:
            if not e.get("still_unrepealed_in_text") or e.get("invalidation_scope") == "not_invalidation":
                continue
            cases = ", ".join(e.get("case_numbers") or [])
            scope = e["invalidation_scope"]
            hit = e.get("citation_hits_invalidated")
            suffix = f", {hit}" if hit else ""
            title = f"{e['law_id']} {e['unit_id']}: {cases} ({scope}{suffix})" if cases else f"{e['law_id']} {e['unit_id']} ({scope}{suffix})"
            out.append(row(
                fault_id=f"outdated:scjn_invalidation:{e['law_id']}:{e['unit_id']}",
                family="outdated", kind=kind, basis="reading",
                law_id=e["law_id"], unit_id=e["unit_id"],
                title=title, summary=e["ruling_summary_es"], quote=e["quote"],
                official_dates=e.get("ruling_date") or "", verified_date=vdate, source_file=src))
            n += 1
        assert n == d["verified_audit_totals"][total_key], (field, n, d["verified_audit_totals"][total_key])
    return out


def rows_vacatio_legis():
    src = "reviews/vacatio_legis_audit.json"
    d = load_json(src)
    vdate = d["verified_date"]
    out = []
    for e in d["active_and_phased_entries"]:
        status = e["vacatio_status"]
        eff = e.get("effective_date") or "conditional"
        dates = " | ".join(x for x in (e.get("decree_date"), e.get("effective_date")) if x)
        title = f"{e['law_id']} {e['unit_id']} ({status}, eff. {eff})"
        out.append(row(
            fault_id=f"outdated:vacatio_legis:{e['law_id']}:{e['unit_id']}",
            family="outdated", kind=status, basis="reading",
            legal_status="pending_vacatio_legis",
            effective_date=e.get("effective_date") or "",
            law_id=e["law_id"], unit_id=e["unit_id"],
            title=title, summary=e["summary_es"], quote=e["quote"],
            official_dates=dates, verified_date=vdate, source_file=src))
    expected = d["active_vacatio_legis_count"] + d["conditional_or_phased_count"]
    assert len(out) == expected, (len(out), expected)
    return out


def collect():
    theorems = lean_theorems()
    rows = []
    rows += rows_confirmed_defects()
    rows += rows_cff_orphans()
    rows += rows_relative_range()
    rows += rows_duplicates()
    rows += rows_zombie_laws()
    rows += rows_zombie_organs()
    rows += rows_scjn_invalidations()
    rows += rows_vacatio_legis()
    rows += rows_level0()
    for a in ("cpeum", "amparo", "cnpp"):
        rows += rows_audit(f"reviews/{a}_audit.json", theorems)
    ids = Counter(r["fault_id"] for r in rows)
    dup = [k for k, n in ids.items() if n > 1]
    assert not dup, f"non-unique fault_id: {dup[:5]}"
    rows.sort(key=lambda r: (r["family"], r["basis"], r["law_id"], r["unit_id"], r["fault_id"]))
    return rows


def build_summary(rows):
    def cnt(fn):
        c = Counter(fn(r) for r in rows)
        return {k: c[k] for k in sorted(c)}
    return {
        "total_rows": len(rows),
        "by_family": cnt(lambda r: r["family"]),
        "by_basis": cnt(lambda r: r["basis"]),
        "by_legal_status": cnt(lambda r: r["legal_status"]),
        "by_kind": cnt(lambda r: r["kind"]),
        "by_family_basis": cnt(lambda r: r["family"] + "|" + r["basis"]),
    }


def write_sqlite(path, rows):
    if path.exists():
        path.unlink()
    con = sqlite3.connect(path)
    con.execute("PRAGMA page_size=4096")
    con.execute("PRAGMA journal_mode=DELETE")
    cols = ", ".join(f"{c} TEXT NOT NULL" for c in COLUMNS)
    con.execute(f"CREATE TABLE faults ({cols}, PRIMARY KEY (fault_id)) WITHOUT ROWID")
    for c in ("family", "basis", "legal_status", "law_id"):
        con.execute(f"CREATE INDEX idx_faults_{c} ON faults ({c})")
    con.execute("CREATE VIEW summary_by_family_basis AS SELECT family, basis, COUNT(*) AS n "
                "FROM faults GROUP BY family, basis ORDER BY family, basis")
    con.executemany(f"INSERT INTO faults VALUES ({', '.join('?' * len(COLUMNS))})",
                    [[r[c] for c in COLUMNS] for r in rows])
    con.commit()
    con.close()


def export(out_dir):
    out_dir.mkdir(parents=True, exist_ok=True)
    rows = collect()
    with open(out_dir / "all_faults.csv", "w", encoding="utf-8", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=COLUMNS, lineterminator="\n")
        w.writeheader()
        w.writerows(rows)
    with open(out_dir / "all_faults.jsonl", "w", encoding="utf-8", newline="\n") as fh:
        for r in rows:
            fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    write_sqlite(out_dir / "all_faults.sqlite", rows)
    summary = build_summary(rows)
    (out_dir / "summary.json").write_text(
        json.dumps(summary, ensure_ascii=False, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    return rows, summary


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def self_test():
    with tempfile.TemporaryDirectory() as tmp:
        hashes = []
        for i in (1, 2):
            export(Path(tmp) / f"run{i}")
            hashes.append({n: sha(Path(tmp) / f"run{i}" / n) for n in OUTPUTS})
        assert hashes[0] == hashes[1], f"non-deterministic output: {hashes}"
        out = Path(tmp) / "run1"
        summary = json.loads((out / "summary.json").read_text(encoding="utf-8"))
        repo = load_json("summary.json")
        fb = summary["by_family_basis"]
        assert fb["reference|proved"] == repo["confirmed_defects"] + 2, fb
        rows1 = collect()
        dups = sum(1 for r in rows1 if r["kind"] == "duplicate_article_number")
        assert dups == repo["confirmed_gazette_duplicates"], dups
        audit_num = sum(1 for r in rows1 if r["family"] == "numbering" and r["basis"] == "proved"
                        and r["kind"] != "duplicate_article_number")
        assert fb["numbering|proved"] == repo["confirmed_gazette_duplicates"] + audit_num, fb
        assert all(r["lean_theorem"] for r in rows1 if r["basis"] == "proved" and r["kind"] != "duplicate_article_number" and r["source_file"].endswith(("cpeum_audit.json", "amparo_audit.json", "cnpp_audit.json")))
        assert summary["total_rows"] == sum(fb.values()) == sum(summary["by_family"].values())
        zl = load_json("reviews/zombie_laws_audit.json")
        zo = load_json("reviews/zombie_organs_audit.json")
        assert fb["outdated|mechanical"] == (zl["total_abrogated_laws_tracked"] + len(zl["orphan_reglamentos"])
                                              + zo["category_counts"]["live_zombie_reference"]), fb
        for a in ("cpeum", "amparo", "cnpp"):
            n = load_json(f"reviews/{a}_audit.json")["verified_findings_total"]
            got = sum(1 for r in collect() if r["source_file"] == f"reviews/{a}_audit.json")
            assert got == n, (a, got, n)
        scjn = load_json("reviews/scjn_invalidations_audit.json")["verified_audit_totals"]
        scjn_exp = scjn["actively_cited_confirmed_invalidated_unrepealed"] + scjn["other_federal_confirmed_invalidated_unrepealed"]
        scjn_got = sum(1 for r in rows1 if r["source_file"] == "reviews/scjn_invalidations_audit.json")
        assert scjn_got == scjn_exp, (scjn_got, scjn_exp)
        vac = load_json("reviews/vacatio_legis_audit.json")
        vac_exp = vac["active_vacatio_legis_count"] + vac["conditional_or_phased_count"]
        vac_got = sum(1 for r in rows1 if r["source_file"] == "reviews/vacatio_legis_audit.json")
        assert vac_got == vac_exp, (vac_got, vac_exp)
        ls = summary["by_legal_status"]
        assert set(ls) == LEGAL_STATUSES, ls
        assert sum(ls.values()) == summary["total_rows"], ls
        resolved_ids = {r["fault_id"] for r in rows1 if r["legal_status"] == "resolved_by_jurisprudence"}
        assert {"logic:cnpp:cnpp_art82_vs_87_notif_electronica", "logic:lamp:lamp_art126_vs_127_extradicion"} <= resolved_ids, resolved_ids
        assert all(r["jurisprudence_ref"] for r in rows1 if r["legal_status"] == "resolved_by_jurisprudence")
        assert any(r["fault_id"] == "numbering:lamp:lamp_art158_wrong_title" and r["legal_status"] == "contested_interpretation" for r in rows1)
        conf_vac = [r for r in rows1 if r["source_file"] == "faults/confirmed_defects.csv" and r["legal_status"] == "pending_vacatio_legis"]
        assert [(r["law_id"], r["unit_id"], r["target_law_id"], r["cited_key"], r["effective_date"])
                for r in conf_vac] == [
            ("ley-federal-de-derechos", "article:244-k", "ley-federal-de-derechos", "244-e-1", "2027-01-01")
        ]
        transitory = [r for r in rows1 if r["legal_status"] == "resolved_by_transitorio"]
        assert len(transitory) == 8
        assert all(r["effective_date"] == "2027-01-01" and r["target_law_id"] == "lisr"
                   and "Artículo Segundo, fracción V" in r["official_dates"] for r in transitory)
        assert {(r["law_id"], r["unit_id"], r["cited_key"]) for r in transitory} == {
            ("cff", "article:36-bis", "59"), ("cff", "article:81", "63"),
            ("cff", "article:81", "66"), ("cff", "article:81", "68"),
            ("rlisr", "article:20", "61"), ("rlisr", "article:20", "63"),
            ("rlisr", "article:97", "68"), ("rlisr", "article:97", "69"),
        }
        orphans = [r for r in rows1 if r["legal_status"] == "orphan_sanction_inapplicable"]
        assert len(orphans) == 2 and {r["cited_fraccion"] for r in orphans} == {"XIII", "XV"}
        assert all(r["kind"] == "orphan_sanction" and r["basis"] == "proved"
                   and r["lean_theorem"] == "exact_orphan_sanctions" for r in orphans)
        assert {r["fault_id"] for r in rows1 if r["law_id"] == "rlisr" and r["unit_id"] == "article:141"
                and r["target_law_id"] == "lisr" and r["cited_key"] == "84"} == {
            "reference:rlisr|article:141|17|0|lisr|84", "reference:rlisr|article:141|710|0|lisr|84",
        }
        banned = [
            "/ho" + "me/", "100" + "vh", "cla" + "ude", "gem" + "ini",
            "g" + "pt", "son" + "net", "op" + "us", "co" + "dex",
            "anthr" + "opic", "open" + "ai",
        ]
        for n in ("all_faults.csv", "all_faults.jsonl", "summary.json"):
            text = (out / n).read_text(encoding="utf-8").lower()
            for tok in banned:
                assert tok not in text, f"banned token {tok!r} in {n}"
        con = sqlite3.connect(out / "all_faults.sqlite")
        view = {f"{f}|{b}": n for f, b, n in con.execute("SELECT family, basis, n FROM summary_by_family_basis")}
        con.close()
        assert view == fb, "sqlite view disagrees with summary.json"
        print("self-test OK")
        for n in OUTPUTS:
            print(f"  sha256 {hashes[0][n]}  {n}")
        print(f"  total_rows {summary['total_rows']}")
        for k, v in fb.items():
            print(f"  {k}: {v}")


def parse_args():
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    p.add_argument("--out-dir", type=Path, default=ROOT / "faults" / "unified")
    p.add_argument("--self-test", action="store_true",
                   help="export twice to a temp dir, check byte-identity, count parity, banned tokens")
    return p.parse_args()


args = parse_args()
if args.self_test:
    self_test()
else:
    _, summary = export(args.out_dir)
    print(json.dumps(summary["by_family_basis"], indent=2, sort_keys=True))
    print("total_rows", summary["total_rows"], "->", args.out_dir)
