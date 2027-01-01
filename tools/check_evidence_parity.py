#!/usr/bin/env python3
"""Read-only evidence-to-Lean parity validator for lean-mexican-law.

Fails closed if:
  1. `MxLaw/ScjnInvalidaciones.lean` drifts from `reviews/scjn_invalidations_audit.json`
     (totals + all 59 high-severity actively cited records).
  2. `MxLaw/ReglamentosBrechas.lean` drifts from `reviews/reglamentos_brechas_audit.json`
     (161-reglamento partition + all 10 corpus-certified orphans + all 4 overdue mandates).
  3. `reviews/reform_ci_scorecard_2024_2026.json` fails internal aggregate invariants.
  4. `MxLaw/Sgmm2026.lean` or `MxLaw/ImssBienestar2026.lean` drifts from the DOF texts pinned in
     `reviews/dof_2026_12/` (hashes, quotes, dates, printed structure, theorem list).
  5. `MxLaw/ApologiaDelito33.lean` drifts from the article texts of the 33 penal codes pinned in
     `reviews/apologia_delito_33_audit.json` (every flag and penalty is derived again from the text).
  6. The kernels, the workweek tables or the 2026 monetary parameters drift from
     `reviews/kernel_2027_evidence.json`, the penal-code audit or the pinned source manifests.
  7. `Cases/NavidadMexicana.lean` drifts from the article texts pinned in
     `reviews/navidad_mexicana_2026_audit.json` (lists of days, deadlines, fines and amounts are
     derived again).
  8. RMF 2027 theorem inventory, quote hashes, selected numeric inputs or citation projections
     disagree. DOF files are pinned locally. Radar text is embedded and editions are compared
     to the catalog. These checks do not verify legal interpretation or query live sources.
  9. `reviews/evidence_coverage.json` is not the manifest that this run computes. It states, for each
     hand-written module, what kind of check ties it to its sources and how many were made.

Usage: python3 tools/check_evidence_parity.py [--write-coverage]

Zero external Python dependencies (stdlib only).
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import json
import re
import sys
from collections import Counter, defaultdict
from datetime import date, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from lean_source import hand_written_modules, theorems

# From the strongest tie to the sources to the weakest. A module gets the strongest one it has.
TIERS = {
    "verbatim_hash": "A quotation is hashed again and compared with its recorded SHA-256. Where the source text is in the repository, the quotation is also searched in it.",
    "deterministic_extraction": "A value of the Lean source is read by code and compared with the same value read from a pinned text, table or reviewed record.",
    "aggregate_check": "Totals and internal sums are compared. Single values are not.",
    "human_classification": "No automated check ties the module to its sources. The rule and its parameters were transcribed and classified by hand.",
}
# Modules that state no rule of any instrument, so there is no source to compare them with.
WITHOUT_RULES = {
    "MxLaw.Basic", "MxLaw.Mutation", "MxLaw.Kernel.Bitemporal", "MxLaw.Kernel.Defeasible",
    "MxLaw.Calc.Core", "MxLaw.Calc.Main",
}
VERSIONED_LEAN_NAME = "Lean" + " 4"
COVERAGE: dict[str, Counter] = defaultdict(Counter)
EVIDENCE: dict[str, set] = defaultdict(set)


def cover(module: str, tier: str, count: int, *files: str) -> None:
    """Adds `count` checks, made just before the call, to the coverage manifest."""
    assert tier in TIERS and tier != "human_classification" and count > 0, (module, tier, count)
    COVERAGE[module][tier] += count
    EVIDENCE[module].update(files)


def _extract_struct_nats(src: str, struct_name: str) -> dict[str, int]:
    m = re.search(rf"structure {struct_name} where\n(.*?)\n  deriving", src, re.S)
    assert m, f"Missing structure {struct_name}"
    out: dict[str, int] = {}
    for line in m.group(1).splitlines():
        fm = re.match(r"\s+(\w+)\s*:\s*Nat\s*:=\s*(\d+)", line)
        if fm:
            out[fm.group(1)] = int(fm.group(2))
    return out


def check_scjn_parity() -> None:
    audit = json.loads((ROOT / "reviews/scjn_invalidations_audit.json").read_text("utf8"))
    src = (ROOT / "MxLaw/ScjnInvalidaciones.lean").read_text("utf8")
    t = _extract_struct_nats(src, "TotalesAuditoriaScjn")

    mech = audit["mechanical_scan_totals"]
    ver = audit["verified_audit_totals"]
    ac = audit["actively_cited_entries"]
    of = audit["other_federal_entries"]

    distinct_cases: set[str] = set()
    for row in ac + of:
        for c in row.get("case_numbers", []):
            distinct_cases.add(c)
    n_ai = sum(1 for c in distinct_cases if c.startswith("AI "))
    n_cc = sum(1 for c in distinct_cases if c.startswith("CC "))
    n_dgi = sum(1 for c in distinct_cases if c.startswith("DGI "))

    ac_not_inv = sum(1 for r in ac if r["invalidation_scope"] == "not_invalidation")
    ac_rep_frac = sum(
        1 for r in ac
        if r["invalidation_scope"] != "not_invalidation" and not r["still_unrepealed_in_text"]
    )
    of_not_inv = sum(1 for r in of if r["invalidation_scope"] == "not_invalidation")

    expected = {
        "lawsScanned": audit["laws_scanned"],
        "mechanicalCandidateArticles": mech["total_invalidated_articles"],
        "liveStillUnrepealedArticles": mech["live_still_unrepealed_articles"],
        "laterRepealedArticles": mech["later_repealed_articles"],
        "lawsAffectedTotal": mech["distinct_laws_affected"]["total"],
        "lawsAffectedFederal": mech["distinct_laws_affected"]["federal"],
        "lawsAffectedEstatal": mech["distinct_laws_affected"]["estatal"],
        "activelyCitedAudited": ver["actively_cited_articles_audited"],
        "activelyCitedConfirmedUnrepealed": ver["actively_cited_confirmed_invalidated_unrepealed"],
        "activelyCitedNotInvalidation": ac_not_inv,
        "activelyCitedAlreadyRepealedFraction": ac_rep_frac,
        "citedScopeFracOrPara": ver["cited_by_scope"]["fraction_or_paragraph"],
        "citedScopeFullArticle": ver["cited_by_scope"]["full_article"],
        "citedScopePartialPortion": ver["cited_by_scope"]["partial_portion"],
        "citedScopeNotInvalidation": ver["cited_by_scope"]["not_invalidation"],
        "citedHitDirect": ver["cited_by_hit"]["yes_direct"],
        "citedHitPartial": ver["cited_by_hit"]["partial_or_ambiguous"],
        "citedHitStillLive": ver["cited_by_hit"]["no_still_live"],
        "citedSevHigh": ver["cited_by_severity"]["high"],
        "citedSevMedium": ver["cited_by_severity"]["medium"],
        "citedSevLow": ver["cited_by_severity"]["low"],
        "citedSevFalsePositive": ver["cited_by_severity"]["false_positive"],
        "otherFederalAudited": ver["other_federal_articles_audited"],
        "otherFederalConfirmedUnrepealed": ver["other_federal_confirmed_invalidated_unrepealed"],
        "otherFederalNotInvalidation": of_not_inv,
        "distinctRulingsAudited": len(distinct_cases),
        "distinctAI": n_ai,
        "distinctCC": n_cc,
        "distinctDGI": n_dgi,
    }
    for k, v in expected.items():
        assert t.get(k) == v, f"SCJN scalar mismatch on {k}: Lean={t.get(k)} JSON={v}"

    # Verify all 59 high-severity embedded records
    m_list = re.search(
        r"def highSeverityActivelyCited : List RegistroInvalidez := \[(.*?)\n\]",
        src,
        re.S,
    )
    assert m_list, "Missing highSeverityActivelyCited list"
    rec_pat = re.compile(
        r'\{ lawId := "([^"]+)", unitId := "([^"]+)", level := \.(\w+), '
        r'primaryCase := "([^"]+)", instrument := \.(\w+), rulingDate := "([^"]+)", '
        r'scope := \.(\w+), stillUnrepealedInText := (true|false), citationHit := \.(\w+) \}'
    )
    lean_recs = rec_pat.findall(m_list.group(1))

    scope_map = {
        "full_article": "articuloCompleto",
        "fraction_or_paragraph": "fraccionOParrafo",
        "partial_portion": "porcionParcial",
        "not_invalidation": "sinInvalidez",
    }
    hit_map = {
        "yes_direct": "directaSobreTextoInvalidado",
        "partial_or_ambiguous": "parcialOAmbigua",
        "no_still_live": "porcionVigente",
    }
    inst_map = {
        "AI ": "accionInconstitucionalidad",
        "CC ": "controversiaConstitucional",
        "DGI ": "declaratoriaGeneral",
    }

    json_high = []
    for r in ac:
        if r["severity"] == "high":
            pcase = r["case_numbers"][0]
            inst = next(v for pref, v in inst_map.items() if pcase.startswith(pref))
            json_high.append((
                r["law_id"],
                r["unit_id"],
                r["level"],
                pcase,
                inst,
                r["ruling_date"],
                scope_map[r["invalidation_scope"]],
                "true" if r["still_unrepealed_in_text"] else "false",
                hit_map[r["citation_hits_invalidated"]],
            ))
    json_high.sort(key=lambda x: (x[0], x[1]))
    lean_sorted = sorted(lean_recs, key=lambda x: (x[0], x[1]))
    assert len(lean_recs) == 59 and lean_sorted == json_high, (
        f"SCJN high-severity mismatch: len(lean)={len(lean_recs)} len(json)={len(json_high)}"
    )
    source = "reviews/scjn_invalidations_audit.json"
    cover("MxLaw.ScjnInvalidaciones", "aggregate_check", len(expected), source)
    cover("MxLaw.ScjnInvalidaciones", "deterministic_extraction", len(lean_recs), source)
    print(f"[evidence parity] SCJN: 29 totals + {len(lean_recs)} high-severity records match verbatim.")


def check_reglamentos_parity() -> None:
    audit = json.loads((ROOT / "reviews/reglamentos_brechas_audit.json").read_text("utf8"))
    src = (ROOT / "MxLaw/ReglamentosBrechas.lean").read_text("utf8")

    # 1. Snapshot ordinal
    m_snap = re.search(r"def snapshotDay : Nat := (\d+)", src)
    assert m_snap and int(m_snap.group(1)) == audit["snapshot_ordinal"] == date.fromisoformat(audit["verified_date"]).toordinal()

    # 2. Partition struct
    p = _extract_struct_nats(src, "ParticionReglamentosCorpus")
    part = audit["corpus_reglamentos_partition"]
    totals = audit["totals"]
    expected_p = {
        "totalReglamentos": part["total_reglamentos"],
        "linkedToParentId": part["linked_to_parent_id"],
        "reglamentosInteriores": part["reglamentos_interiores_no_single_parent"],
        "orphanedAbrogationInCorpus": part["orphaned_abrogation_in_corpus"],
        "orphanedExternalOrDoubleAbrogation": part["orphaned_double_or_external_abrogation"],
        "unresolvedParentLink": part["unresolved_parent_link"],
        "corpusCertifiedOrphanArticles": totals["corpus_certified_orphaned_articles"],
        "externalOrDoubleOrphanArticles": totals["total_orphaned_articles"] - totals["corpus_certified_orphaned_articles"],
    }
    for k, v in expected_p.items():
        assert p.get(k) == v, f"Reglamentos partition mismatch on {k}: Lean={p.get(k)} JSON={v}"

    # 3. All 10 corpus-certified orphans
    m_orph = re.search(r"def huerfanosCertificados : List ReglamentoHuerfano := \[(.*?)\n\]", src, re.S)
    assert m_orph, "Missing huerfanosCertificados"
    blocks = re.findall(r"\{[^{}]+\}", m_orph.group(1))
    assert len(blocks) == len(audit["corpus_certified_orphans"]) == 10
    for blk, row in zip(blocks, audit["corpus_certified_orphans"]):
        rid = re.search(r'reglamentoId := "([^"]+)"', blk).group(1)
        arts = int(re.search(r"reglamentoArticles := (\d+)", blk).group(1))
        suc = re.search(r'successorLawId := "([^"]+)"', blk).group(1)
        pub_ord = int(re.search(r"successorPublishedDay := (\d+)", blk).group(1))
        assert rid == row["reglamento_id"], (rid, row["reglamento_id"])
        assert arts == row["reglamento_articles"], (rid, arts, row["reglamento_articles"])
        assert suc == row["successor_law_id"], (rid, suc, row["successor_law_id"])
        assert pub_ord == date.fromisoformat(row["successor_published_at"]).toordinal(), (rid, pub_ord)

        if row["abrogation_effective_date"] is None:
            assert "abrogationTrigger := .condicionalPleno" in blk, rid
        else:
            eff_ord = date.fromisoformat(row["abrogation_effective_date"]).toordinal()
            assert eff_ord == row["abrogation_effective_ordinal"], rid
            assert f"abrogationTrigger := .fechaDeterminada {eff_ord}" in blk, (rid, eff_ord)

        if row["has_continuation_clause"]:
            uid = row["continuation_unit_id"]
            assert f'continuation := .expresaSujetaCompatibilidad "{uid}"' in blk, (rid, uid)
        else:
            assert "continuation := .ninguna" in blk, rid

        if row["replacement_deadline_date"] is None:
            assert "replacementDeadlineDay := none" in blk, rid
        else:
            dl_ord = date.fromisoformat(row["replacement_deadline_date"]).toordinal()
            assert f"replacementDeadlineDay := some {dl_ord}" in blk, (rid, dl_ord)

    # 4. All 4 overdue secondary-norm mandates
    m_mand = re.search(r"def mandatosAusentes : List MandatoSecundario := \[(.*?)\n\]", src, re.S)
    assert m_mand, "Missing mandatosAusentes"
    mblocks = re.findall(r"\{[^{}]+\}", m_mand.group(1))
    assert len(mblocks) == len(audit["mandated_reglamentos_absent_from_corpus"]) == 4
    mtype_map = {
        "express_reglamento": "reglamentoExpreso",
        "regulatory_and_administrative_provisions": "disposicionesReglamentariasAdministrativas",
    }
    trig_map = {
        "reglamento_entry_into_force": "some .entradaEnVigorReglamento",
        "reglamento_publication": "some .publicacionReglamento",
        None: "none",
    }
    for blk, row in zip(mblocks, audit["mandated_reglamentos_absent_from_corpus"]):
        lid = re.search(r'lawId := "([^"]+)"', blk).group(1)
        pub_ord = int(re.search(r"publishedDay := (\d+)", blk).group(1))
        eff_ord = int(re.search(r"effectiveDay := (\d+)", blk).group(1))
        dl_ord = int(re.search(r"nominalDeadlineDay := (\d+)", blk).group(1))
        assert lid == row["law_id"]
        assert pub_ord == date.fromisoformat(row["published_at"]).toordinal()
        assert eff_ord == date.fromisoformat(row["effective_at"]).toordinal() == row["effective_ordinal"]
        assert dl_ord == date.fromisoformat(row["nominal_deadline_date"]).toordinal() == row["nominal_deadline_ordinal"]
        assert audit["snapshot_ordinal"] - dl_ord == row["days_overdue_at_snapshot"]
        assert f"mandateType := .{mtype_map[row['mandate_type']]}" in blk, lid
        assert f"downstreamTrigger := {trig_map[row['downstream_trigger_event']]}" in blk, lid
        if row["downstream_period_value"] is None:
            assert "downstreamDays := none" in blk, lid
        else:
            assert f"downstreamDays := some {row['downstream_period_value']}" in blk, lid

    source = "reviews/reglamentos_brechas_audit.json"
    cover("MxLaw.ReglamentosBrechas", "aggregate_check", len(expected_p), source)
    cover("MxLaw.ReglamentosBrechas", "deterministic_extraction", len(blocks) + len(mblocks), source)
    print("[evidence parity] Reglamentos: 161-item partition + 10 orphans + 4 mandates match verbatim.")


def check_scorecard_invariants() -> None:
    sc = json.loads((ROOT / "reviews/reform_ci_scorecard_2024_2026.json").read_text("utf8"))
    assert sc["schema_version"] == 2
    assert sc["analysis_mode"] == "historical", sc["analysis_mode"]
    assert sc["flagship_laws_count"] == len(sc["by_law"]) == 15
    t = sc["totals"]
    ik = sc["instrument_kinds"]
    assert ik["dof_decree"] == 86 and ik["dof_anexo"] == 4 and ik["dof_acuerdo"] == 2
    assert sum(ik.values()) == t["reforms_audited"] == 92
    assert t["reforms_with_findings"] + t["reforms_clean"] == t["reforms_audited"]
    assert t["reforms_with_findings"] == 17 and t["reforms_clean"] == 75
    assert t["findings_high"] == 92 and t["findings_medium"] == 12 and t["findings_low"] == 23
    assert t["findings_high"] + t["findings_medium"] + t["findings_low"] == t["findings_total"] == 127
    assert sum(sc["findings_by_kind"].values()) == t["findings_total"]
    assert t["shifted_paragraphs"] == 237
    print("[evidence parity] Reform CI scorecard: 92 instruments, 17 flagged, 237 shifts, 127 findings verified.")


def check_carbon_tax_parity() -> None:
    import hashlib

    audit = json.loads((ROOT / "reviews/impuestos_carbono_mexico_audit.json").read_text("utf8"))
    src = (ROOT / "MxLaw/ImpuestosCarbono.lean").read_text("utf8")
    assert audit["schema_version"] == 3, audit["schema_version"]
    assert audit.get("epistemic_note_es") and audit.get("rounding_policy_es")
    assert isinstance(audit.get("limitations_es"), list) and len(audit["limitations_es"]) >= 5

    def verify_quote_obj(q: dict, label: str) -> None:
        assert q.get("law_id") and q.get("unit_id") and q.get("quote"), f"Incomplete quote in {label}"
        digest = hashlib.sha256(q["quote"].encode("utf8")).hexdigest()
        assert q["sha256"] == digest, f"SHA-256 mismatch on quote {label}: {q['sha256']} != {digest}"

    quote_index: dict[tuple[str, str], dict] = {}

    # 1. Verify all 32 jurisdiction ledger rows & derived counts
    ledger = audit["jurisdiction_ledger_32"]
    assert len(ledger) == 32
    assert len({r["state"] for r in ledger}) == 32
    assert sum(r["fiscal_law_count"] for r in ledger) == 79
    part = audit["partition"]
    assert part["total_states"] == 32
    assert part["state_fiscal_laws_scanned"] == 79
    assert part["ghg_enacted_uninvalidated_states"] == sum(1 for r in ledger if r["classification"] == "ghg_enacted_uninvalidated") == 11
    assert part["ghg_scjn_invalidated_states"] == sum(1 for r in ledger if r["classification"] == "ghg_scjn_invalidated_in_text") == 1
    assert part["other_environmental_or_extraction_tax_states"] == sum(1 for r in ledger if r["classification"] == "other_environmental_or_extraction_tax") == 9
    assert part["no_environmental_or_ghg_tax_in_pinned_fiscal_laws"] == sum(1 for r in ledger if r["classification"] == "none_in_pinned_fiscal_laws") == 11

    m_pad = re.search(r"def padron32Estados : List RegistroEntidad32 := \[(.*?)\n\]", src, re.S)
    assert m_pad, "Missing padron32Estados"
    pblocks = re.findall(r"\{[^{}]+\}", m_pad.group(1))
    assert len(pblocks) == 32
    cls_map = {
        "ghg_enacted_uninvalidated": "geiVigenteSinNotaInvalidez",
        "ghg_scjn_invalidated_in_text": "geiInvalidadoScjn",
        "other_environmental_or_extraction_tax": "otroAmbientalOExtraccion",
        "none_in_pinned_fiscal_laws": "sinImpuestoAmbientalEnFiscales",
    }
    for blk, row in zip(pblocks, ledger):
        st = re.search(r'state := "([^"]+)"', blk).group(1)
        cnt = int(re.search(r"fiscalLawCount := (\d+)", blk).group(1))
        cls = re.search(r"clasificacion := \.(\w+)", blk).group(1)
        assert (st, cnt, cls) == (row["state"], row["fiscal_law_count"], cls_map[row["classification"]])

    # 2. Verify all 11 uninvalidated GHG states (including GWP, thresholds, offsets, natural gas, quotes)
    m_list = re.search(r"def estadosCarbonoVigentes2026 : List ImpuestoCarbonoEstatal := \[(.*?)\n\]", src, re.S)
    assert m_list, "Missing estadosCarbonoVigentes2026"
    blocks = re.findall(r"\{[^{}]+\}", m_list.group(1))
    states = audit["enacted_uninvalidated_ghg_states"]
    assert len(blocks) == len(states) == 11
    gwp_map = {
        "present_in_text": "presenteEnTexto",
        "externally_incorporated_2015_dof_acuerdo": "incorporadoExternamenteDof2015",
        "omitted_in_scjn_text": "omitidaEnTextoScjn",
    }
    for blk, row in zip(blocks, states):
        st = re.search(r'state := "([^"]+)"', blk).group(1)
        lid = re.search(r'lawId := "([^"]+)"', blk).group(1)
        thr = int(re.search(r"thresholdTons := (\d+)", blk).group(1))
        cliff = re.search(r"hasWholeBaseCliff := (true|false)", blk).group(1) == "true"
        off = re.search(r"hasOffsetMechanism := (true|false)", blk).group(1) == "true"
        ng = int(re.search(r"naturalGasReduction2026Pct := (\d+)", blk).group(1))
        gwp = re.search(r"gwpTableStatus := \.(\w+)", blk).group(1)
        assert st == row["state"] and lid == row["law_id"] and thr == row["threshold_tons"]
        assert cliff == ("cliff" in row["threshold_kind"])
        assert off == (row["offset_cap_pct"] is not None or bool(row.get("offset_delegated_to_lineamientos")))
        assert ng == (row["natural_gas_reduction_2026_pct"] or 0)
        assert gwp == gwp_map[row["gwp_table_status"]]
        assert row["raw_scjn_invalidation_on_carbon_articles"] is False
        exp_ch4 = "none" if row["gwp_ch4"] is None else f"some {row['gwp_ch4']}"
        exp_n2o = "none" if row["gwp_n2o"] is None else f"some {row['gwp_n2o']}"
        assert f"gwpCh4 := {exp_ch4}" in blk and f"gwpN2o := {exp_n2o}" in blk, st
        if row["rate_uma_hundredths"] is not None:
            assert f"cuota := .umaIndexada {row['rate_uma_hundredths']}" in blk, st
            assert f"rateCentavos2026 := umaHundredthsToCentavos2026 {row['rate_uma_hundredths']}" in blk, st
            assert (row["rate_uma_hundredths"] * audit["uma_2026_daily_centavos"] + 50) // 100 == row["rate_mxn_centavos_2026"], st
        else:
            assert f"rateCentavos2026 := {row['rate_mxn_centavos_2026']}" in blk, st
        for qk, qv in row["quotes"].items():
            verify_quote_obj(qv, f"{st}.{qk}")
            quote_index[(st, qk)] = qv
        for en_key in ("note", "sce_note", "statutory_discrepancy_note"):
            if row.get(en_key):
                assert row.get(f"{en_key}_es"), f"Missing {en_key}_es on {st}"

    # 3. Verify SCJN-invalidated Baja California record, 9 non-GHG states, and Federal LIEPS quote digests
    inv = audit["scjn_invalidated_ghg_provisions"]
    assert len(inv) == 1 and inv[0]["state"] == "Baja California" and inv[0]["scjn_effective_date"] == "2024-03-15"
    assert inv[0].get("dimensional_ambiguity_note_es"), "Missing dimensional_ambiguity_note_es on Baja California"
    for qk, qv in inv[0]["quotes"].items():
        verify_quote_obj(qv, f"BC.{qk}")
        quote_index[(inv[0]["state"], qk)] = qv

    other = audit["other_environmental_or_extraction_tax_states"]
    assert len(other) == 9
    for rec in other:
        assert rec.get("scope_es"), f"Missing scope_es on {rec['state']}"
        verify_quote_obj(rec["quote"], f"other.{rec['state']}")

    assert audit["federal_lieps_carbon_tax"].get("note_es") and audit["federal_lieps_carbon_tax"].get("section_es")
    for qk, qv in audit["federal_lieps_carbon_tax"]["quotes"].items():
        verify_quote_obj(qv, f"LIEPS.{qk}")
        quote_index[("Federal", qk)] = qv

    # 4. Verify schema v3 findings, exact IDs, short_title_es length/wording, Lean theorem names & evidence pointers
    findings = audit["findings"]
    assert [f["id"] for f in findings] == ["atlas_32_estados", "cuota_por_tonelada", "umbrales", "equivalencias_gases"]
    assert [f["order"] for f in findings] == [1, 2, 3, 4]
    for f in findings:
        st = f["short_title_es"]
        assert 0 < len(st) <= 60, f"short_title_es length {len(st)} out of bounds: {st}"
        assert f.get("headline_es") and f.get("summary_es")
        for text_field in (st, f["headline_es"], f["summary_es"]):
            assert VERSIONED_LEAN_NAME not in text_field, f"Disallowed versioned name in {f['id']}"
        for banned in ("cliff", "GWP", "SCE", "CBAM", "vigente", "activo", "regressive", "25,001x"):
            assert banned.lower() not in st.lower(), f"Banned token {banned!r} in short_title_es of {f['id']}"
        assert f["lean_theorems"], f"Empty lean_theorems on {f['id']}"
        for full_thm in f["lean_theorems"]:
            short_thm = full_thm.split(".")[-1]
            assert f"theorem {short_thm}" in src, f"Missing theorem {full_thm} in ImpuestosCarbono.lean"
        assert f["evidence"], f"Empty evidence on {f['id']}"
        for ev in f["evidence"]:
            key = (ev["state"], ev["quote_key"])
            assert key in quote_index, f"Unresolved evidence pointer {key} in {f['id']}"

    source = "reviews/impuestos_carbono_mexico_audit.json"
    cover("MxLaw.ImpuestosCarbono", "verbatim_hash", len(quote_index) + len(other), source)
    cover("MxLaw.ImpuestosCarbono", "deterministic_extraction", len(pblocks) + len(blocks), source)
    print("[evidence parity] Carbon taxes v3: 32-state/79-law ledger + 4 Spanish findings + all notes_es/scope_es + quote digests match JSON<->Lean.")


def check_carbon_optimization_parity() -> None:
    import hashlib

    audit = json.loads((ROOT / "reviews/optimizacion_carbono_multiley.json").read_text("utf8"))
    src = (ROOT / "MxLaw/OptimizacionCarbono.lean").read_text("utf8")
    assert audit["schema_version"] == 2
    assert audit["base_commit"] == "46852ba75a7f9726650eefe7ed6dc04ad3d8cfa8"
    assert audit["uma_2026_daily_centavos"] == 11731
    assert audit.get("epistemic_note_es") and audit.get("normalization_note_es")
    assert isinstance(audit.get("limitations_es"), list) and len(audit["limitations_es"]) >= 6

    # Parse actual anchored statutes and article lists directly from Lean Theorem 6
    m_anc = re.search(r"theorem normas_multiley_ancladas_en_corpus :(.*?)by\n  decide \+kernel", src, re.S)
    assert m_anc, "Missing normas_multiley_ancladas_en_corpus"
    anc_laws = re.findall(r'MxLaw\.Gen\.L_\w+\.law\.id = "([^"]+)"', m_anc.group(1))
    anc_lists = re.findall(r'\(\[([^\]]+)\] : List String\)\.all', m_anc.group(1))
    anc_art_count = sum(len(re.findall(r'"([^"]+)"', lst)) for lst in anc_lists)
    assert len(anc_laws) == len(set(anc_laws)) == audit["coupled_laws_count"] == 10, (len(anc_laws), audit["coupled_laws_count"])
    assert anc_art_count == audit["anchored_articles_count"] == 29, (anc_art_count, audit["anchored_articles_count"])

    quotes = audit["quotes"]
    assert len(quotes) == 17
    gen_law_ids = {
        re.search(r'id := "([^"]+)"', p.read_text("utf8")).group(1)
        for p in (ROOT / "MxLaw/Gen").glob("L_*.lean")
    }
    # Optional local verification against compiler unit_texts.parquet when sibling repo exists
    parquet_path = ROOT.parent / "mx-law-compiler" / "build" / "tables" / "unit_texts.parquet"
    unit_lookup: dict[tuple[str, str], str] | None = None
    if parquet_path.exists():
        try:
            import polars as pl
            df = pl.read_parquet(parquet_path)
            need_laws = list({q["law_id"] for q in quotes.values()})
            sub = df.filter(pl.col("law_id").is_in(need_laws))
            unit_lookup = {(r["law_id"], r["unit_id"]): r["body_text"] for r in sub.to_dicts()}
        except ImportError:
            unit_lookup = None

    for qk, qv in quotes.items():
        lid, uid, txt = qv.get("law_id"), qv.get("unit_id"), qv.get("quote")
        assert lid and uid and txt, f"Incomplete quote {qk}"
        assert lid in gen_law_ids, f"Quote {qk} law_id {lid!r} not in MxLaw/Gen"
        digest = hashlib.sha256(txt.encode("utf8")).hexdigest()
        assert qv["sha256"] == digest, f"SHA-256 mismatch on {qk}"
        if unit_lookup is not None:
            body = unit_lookup.get((lid, uid))
            assert body is not None and txt in body, f"Quote {qk} not verbatim in unit_texts.parquet ({lid} {uid})"

    findings = audit["findings"]
    expected_ids = [
        "yucatan_desplazamiento_limpias",
        "premio_interanual_contamina_mas",
        "subsidio_lisr_y_dispersion_46x",
        "tamaulipas_gas_2041",
        "umbral_y_division",
    ]
    assert [f["id"] for f in findings] == expected_ids, [f["id"] for f in findings]
    assert [f["order"] for f in findings] == [1, 2, 3, 4, 5]
    declared_theorems = set(re.findall(r"^theorem ([A-Za-z0-9_]+)", src, re.M))
    seen_theorems: set[str] = set()
    for f in findings:
        st = f["short_title_es"]
        assert 0 < len(st) <= 60, f"short_title_es too long ({len(st)}): {st}"
        assert isinstance(f.get("figure"), dict) and f["figure"], f"Missing figure object on {f['id']}"
        for text_field in (st, f["headline_es"], f["summary_es"]):
            assert VERSIONED_LEAN_NAME not in text_field, f"Disallowed versioned name in {f['id']}"
            for banned in ("subaditiva", "conductual", "domina a los esquemas", "frontera de Pareto"):
                assert banned.lower() not in text_field.lower(), f"Disallowed jargon {banned!r} in {f['id']}"
        for full_thm in f["lean_theorems"]:
            assert full_thm.startswith("MxLaw.OptimizacionCarbono."), full_thm
            short_thm = full_thm.split(".")[-1]
            assert short_thm in declared_theorems, f"Missing theorem {full_thm} in OptimizacionCarbono.lean"
            seen_theorems.add(short_thm)
        for ev in f["evidence"]:
            assert ev in quotes, f"Unknown quote key {ev} in {f['id']}"
    assert seen_theorems == declared_theorems and len(seen_theorems) == 6, (seen_theorems, declared_theorems)
    # Cross-check figure numerical invariants
    by_id = {f["id"]: f["figure"] for f in findings}
    yuc = by_id["yucatan_desplazamiento_limpias"]
    assert (yuc["base_tons_with_gas_option"] * yuc["rate_uma_hundredths"] * audit["uma_2026_daily_centavos"]) // 100 == yuc["tax_centavos"] == 22171590
    sched = by_id["tamaulipas_gas_2041"]["schedule"]
    assert len(sched) == 18 and sched[0] == {"year": 2024, "reduction_pct": 90} and sched[-2] == {"year": 2040, "reduction_pct": 50} and sched[-1] == {"year": 2041, "reduction_pct": 0}
    source = "reviews/optimizacion_carbono_multiley.json"
    cover("MxLaw.OptimizacionCarbono", "verbatim_hash", len(quotes), source)
    cover("MxLaw.OptimizacionCarbono", "deterministic_extraction", len(anc_laws) + anc_art_count, source)
    source_note = " + verbatim parquet check" if unit_lookup is not None else ""
    print(f"[evidence parity] Multi-law carbon optimization v2: {len(anc_laws)} laws / {anc_art_count} articles + {len(quotes)} SHA-256 quotes{source_note} + 5 Spanish findings with figure data + 6 Lean theorems verified.")


def check_sgmm_reform_parity() -> None:
    import hashlib
    audit = json.loads((ROOT / "reviews" / "iniciativas" / "reforma_sgmm_2026_12_10.json").read_text(encoding="utf8"))
    src = (ROOT / "Iniciativas" / "ReformaSGMM_2026_12_10.lean").read_text(encoding="utf8")
    audit_inic = (ROOT / "AuditIniciativas.lean").read_text(encoding="utf8")
    assert audit["schema_version"] == 3, audit["schema_version"]
    meta = audit["iniciativa"]
    assert meta["id"] == "reforma_sgmm_2026_12_10"
    assert meta["sil_asunto_final"] == 5233261
    assert meta["sil_asunto_senado_dictamen"] == 5231352
    assert meta["sil_asunto_diputados_v1"] == 5218388
    assert meta["cross_initiative_verified"] is False
    assert meta["uma_2026_daily_centavos"] == 11731
    assert len(meta["legislative_chronology"]) == 4

    # Verify individual per-statute article counts directly against MxLaw/Gen `articles` (excluding transitorios)
    gen_counts: dict[str, int] = {}
    for p in (ROOT / "MxLaw/Gen").glob("L_*.lean"):
        txt_p = p.read_text("utf8")
        m_id = re.search(r'id := "([^"]+)"', txt_p)
        if m_id:
            art_section = txt_p.split("def transitorios")[0]
            gen_counts[m_id.group(1)] = len(re.findall(r'\{ key := "', art_section))

    statutes = audit["affected_statutes"]
    expected_counts = {
        "lfpc": 190,
        "ley-sobre-el-contrato-de-seguro": 210,
        "ley-de-instituciones-de-seguros-y-de-fianzas": 510,
        "ley-de-proteccion-y-defensa-al-usuario-de-servicios-financieros": 129,
        "lgs": 733,
    }
    assert len(statutes) == 5, len(statutes)
    for st in statutes:
        lid = st["law_id"]
        assert lid in gen_counts, f"Affected law {lid} not in MxLaw/Gen"
        assert gen_counts[lid] == st["article_count"] == expected_counts[lid], (
            lid, gen_counts[lid], st["article_count"], expected_counts[lid]
        )
    assert sum(st["article_count"] for st in statutes) == 1772

    quotes = audit["corpus_quotes"]
    assert len(quotes) == 11, len(quotes)
    corpus_quote_ids = {q["id"] for q in quotes}
    parquet_path = ROOT.parent / "mx-law-compiler" / "build" / "tables" / "unit_texts.parquet"
    unit_lookup: dict[tuple[str, str], str] | None = None
    if parquet_path.exists():
        try:
            import polars as pl
            df = pl.read_parquet(parquet_path)
            need_laws = list({q["law_id"] for q in quotes})
            sub = df.filter(pl.col("law_id").is_in(need_laws))
            unit_lookup = {(r["law_id"], r["unit_id"]): r["body_text"] for r in sub.to_dicts()}
        except ImportError:
            unit_lookup = None

    for q in quotes:
        lid, uid, txt = q["law_id"], q["unit_id"], q["quote"]
        assert lid in gen_counts, f"Quote {q['id']} law_id {lid!r} not in MxLaw/Gen"
        digest = hashlib.sha256(txt.encode("utf8")).hexdigest()
        assert q["sha256"] == digest, f"SHA-256 mismatch on {q['id']}"
        if unit_lookup is not None:
            body = unit_lookup.get((lid, uid))
            assert body is not None and txt in body, f"Quote {q['id']} not verbatim in unit_texts.parquet ({lid} {uid})"

    decree_quotes = audit["decree_quotes"]
    assert len(decree_quotes) == 11, len(decree_quotes)
    decree_quote_ids = {dq["id"] for dq in decree_quotes}
    for dq in decree_quotes:
        assert dq["physical_pdf_page"] == dq["printed_page"] + 2, dq["id"]
        digest = hashlib.sha256(dq["quote"].encode("utf8")).hexdigest()
        assert dq["sha256"] == digest, f"SHA-256 mismatch on decree quote {dq['id']}"

    # Optional local verification of official SIL PDF hashes when sibling sources directory exists
    pdf_dir = ROOT.parent / "mx-law-compiler" / "sources" / "sgmm_2026"
    pdf_verified = False
    if pdf_dir.exists():
        expected_pdfs = {
            "asun_5233261_20261210_minuta_final.pdf": meta["source_pdf_sha256_final"],
            "asun_5231352_20261209_dictamen_senado.pdf": meta["source_pdf_sha256_senado_dictamen"],
            "asun_5218388_20261202_minuta_diputados.pdf": meta["source_pdf_sha256_diputados_v1"],
        }
        for fname, exp_sha in expected_pdfs.items():
            fpath = pdf_dir / fname
            assert fpath.exists(), f"Missing local PDF {fpath}"
            got_sha = hashlib.sha256(fpath.read_bytes()).hexdigest()
            assert got_sha == exp_sha, f"PDF SHA-256 mismatch on {fname}"
        pdf_verified = True

    findings = audit["findings"]
    assert len(findings) == 7, len(findings)
    assert [f["order"] for f in findings] == [1, 2, 3, 4, 5, 6, 7]
    assert isinstance(audit.get("limitations_es"), list) and len(audit["limitations_es"]) >= 7
    declared_theorems = set(re.findall(r"^theorem ([A-Za-z0-9_]+)", src, re.M))
    audited_theorems = set(re.findall(r"^#print axioms Iniciativas\.ReformaSGMM_2026_12_10\.([A-Za-z0-9_]+)", audit_inic, re.M))
    assert audited_theorems == declared_theorems and len(declared_theorems) == 7, (audited_theorems, declared_theorems)
    seen_theorems: set[str] = set()
    used_corpus_quotes: set[str] = set()
    used_decree_quotes: set[str] = set()
    by_id: dict[str, dict] = {}
    for f in findings:
        by_id[f["id"]] = f
        st = f["short_title_es"]
        assert 0 < len(st) <= 60, f"short_title_es too long ({len(st)}): {st}"
        assert f.get("summary_es") and len(f["summary_es"]) >= 80, f"Missing summary_es on {f['id']}"
        assert len(f["printed_decree_pages"]) == len(f["physical_pdf_pages"]) >= 1
        assert [p + 2 for p in f["printed_decree_pages"]] == f["physical_pdf_pages"], f["id"]
        assert isinstance(f.get("corpus_evidence"), list), f"Missing corpus_evidence on {f['id']}"
        assert isinstance(f.get("decree_evidence"), list) and f["decree_evidence"], f"Missing decree_evidence on {f['id']}"
        assert isinstance(f.get("figure"), dict) and f["figure"], f"Missing figure on {f['id']}"
        for qid in f["corpus_evidence"]:
            assert qid in corpus_quote_ids, f"Unknown corpus quote {qid} in {f['id']}"
            used_corpus_quotes.add(qid)
        for qid in f["decree_evidence"]:
            assert qid in decree_quote_ids, f"Unknown decree quote {qid} in {f['id']}"
            used_decree_quotes.add(qid)
        for text_field in (st, f["headline_es"], f["summary_es"]):
            assert VERSIONED_LEAN_NAME not in text_field, f"Disallowed versioned name in {f['id']}"
        for full_thm in f["lean_theorems"]:
            assert full_thm.startswith("Iniciativas.ReformaSGMM_2026_12_10."), full_thm
            short_thm = full_thm.split(".")[-1]
            assert short_thm in declared_theorems, f"Missing theorem {full_thm}"
            seen_theorems.add(short_thm)
    assert seen_theorems == declared_theorems, (seen_theorems, declared_theorems)
    assert used_corpus_quotes == corpus_quote_ids, f"Unused corpus quotes: {corpus_quote_ids - used_corpus_quotes}"
    assert used_decree_quotes == decree_quote_ids, f"Unused decree quotes: {decree_quote_ids - used_decree_quotes}"

    # Cross-check figure numbers against Lean definitions
    fig1 = by_id["lisf_201_frII_dictamen_juridico_borrado"]["figure"]
    assert fig1["deleted_quote"] in corpus_quote_ids and fig1["surviving_reference_quote"] in corpus_quote_ids
    assert fig1["decree_quote"] in decree_quote_ids and fig1["senate_table"]["sil_asunto"] == 5231352
    fig2 = by_id["lpdusf_94_xv_bis_remision_cruzada_erronea"]["figure"]
    assert fig2["sanction_quote"] in decree_quote_ids and fig2["cited_quote"] in decree_quote_ids
    assert (fig2["fine_min_uma"], fig2["fine_max_uma"]) == (1000, 5000)
    fig4 = by_id["urgencias_bucle_sin_tope_y_recorte_condusef"]["figure"]
    assert fig4["deputies"]["cap_hours"] == sum(fig4["deputies"]["steps_hours"]) == 96
    assert fig4["final"]["ordinary_determination_hours"] == 24 and fig4["final"]["exceptional_cap_hours"] is None
    assert fig4["dictamen_business_days"] == {"in_force": 60, "deputies": 15, "final": 30}
    fig5 = by_id["reglas_edad_60_70_80_alcance_y_direccion"]["figure"]
    assert (fig5["product_from_age"], fig5["entry_cap_floor"], fig5["renewal_cap_floor"]) == (60, 70, 80)
    fig6 = by_id["multas_lisf_485_y_lpdusf_94"]["figure"]
    lean_bands = re.findall(r"def lisf485Band([IV]+)\s*:\s*FineBand\s*:=\s*⟨(\d+),\s*(\d+),\s*(\d+),\s*(\d+)⟩", src)
    assert len(lean_bands) == len(fig6["lisf_485_bands"]) == 5
    for (fr, omin, omax, nmin, nmax), row in zip(lean_bands, fig6["lisf_485_bands"]):
        assert (row["fraction"], row["old_min"], row["old_max"], row["new_min"], row["new_max"]) == (
            fr, int(omin), int(omax), int(nmin), int(nmax)
        )
    fig7 = by_id["transitorios_reloj_encadenado_180_mas_180"]["figure"]
    assert [c["day"] for c in fig7["clocks"]] == [1, 180, 181, 361]

    modes = []
    if unit_lookup is not None:
        modes.append("verbatim parquet")
    if pdf_verified:
        modes.append("3 PDF SHA-256")
    mode_note = f" + {' + '.join(modes)}" if modes else " (CI stdlib-only mode)"
    source = "reviews/iniciativas/reforma_sgmm_2026_12_10.json"
    cover("Iniciativas.ReformaSGMM_2026_12_10", "verbatim_hash", len(quotes) + len(decree_quotes), source)
    cover("Iniciativas.ReformaSGMM_2026_12_10", "deterministic_extraction", len(statutes) + len(lean_bands), source)
    print(f"[evidence parity] Reforma SGMM 2026-12-10 v3: 5 laws / 1,772 articles + {len(quotes)} corpus quotes + {len(decree_quotes)} decree quotes + 7 findings with figures + 7 audited Lean theorems{mode_note} verified.")


def check_calendario_2027_parity() -> None:
    import hashlib
    from collections import Counter

    min_entries = 101
    min_notices = 841
    min_cutoff = "2026-12-24"
    iso_re = re.compile(r"^\d{4}-\d{2}-\d{2}$")
    hex64_re = re.compile(r"^[a-f0-9]{64}$")

    cal = json.loads((ROOT / "reviews" / "calendario_reformas_2027.json").read_text(encoding="utf8"))
    assert cal["schema_version"] == 2, cal["schema_version"]
    assert cal["id"] == "calendario_reformas_2027"
    assert iso_re.match(cal["cutoff_date"]), cal["cutoff_date"]
    cutoff = date.fromisoformat(cal["cutoff_date"])
    assert cutoff >= date.fromisoformat(min_cutoff), cal["cutoff_date"]
    assert cal["state_cutoff"] == cal["previous_cutoff"] == "2026-12-14"
    assert cal["cutoff_date"] > cal["previous_cutoff"], cal["cutoff_date"]
    assert cal["base_commit"] == "46852ba75a7f9726650eefe7ed6dc04ad3d8cfa8"
    assert cal["laws_scanned"] == 824
    assert isinstance(cal.get("limitations_es"), list) and len(cal["limitations_es"]) >= 5

    entries = cal["entries"]
    assert len(entries) >= min_entries, len(entries)
    assert len(entries) == cal["totals"]["total_entries"], (len(entries), cal["totals"]["total_entries"])
    ids = [e["id"] for e in entries]
    titles = [e["title_es"] for e in entries]
    assert len(ids) == len(set(ids)), "Duplicate entry IDs in calendario_reformas_2027.json"
    assert len(titles) == len(set(titles)), "Duplicate title_es in calendario_reformas_2027.json"
    assert cal["jurisdictions"] == sorted({e["jurisdiction"] for e in entries}), "jurisdictions mismatch"

    gen_law_ids = {
        re.search(r'id := "([^"]+)"', p.read_text("utf8")).group(1)
        for p in (ROOT / "MxLaw/Gen").glob("L_*.lean")
    }

    # Optional local verification against compiler parquet + pinned DOF HTML/PNG sources
    parquet_path = ROOT.parent / "mx-law-compiler" / "build" / "tables" / "unit_texts.parquet"
    blocks_path = ROOT.parent / "mx-law-compiler" / "build" / "tables" / "unit_blocks.parquet"
    unit_lookup: dict[tuple[str, str], str] | None = None
    if parquet_path.exists() and blocks_path.exists():
        try:
            import polars as pl
            need_laws = list({e["law_id"] for e in entries if "law_id" in e})
            df_u = pl.read_parquet(parquet_path).filter(pl.col("law_id").is_in(need_laws))
            df_b = (
                pl.read_parquet(blocks_path)
                .filter((pl.col("block_type") == "annotation") & pl.col("law_id").is_in(need_laws))
            )
            anns: dict[tuple[str, str], str] = {}
            for r in df_b.iter_rows(named=True):
                k = (r["law_id"], r["unit_id"])
                anns[k] = (anns.get(k, "") + "\n" + (r["annotation_text"] or "")).strip()
            unit_lookup = {
                (r["law_id"], r["unit_id"]): (r["body_text"] or "") + "\n" + anns.get((r["law_id"], r["unit_id"]), "")
                for r in df_u.iter_rows(named=True)
            }
        except ImportError:
            unit_lookup = None

    dof_files = {
        "dof_20260501_lft_jornada_sha256": ROOT.parent / "mx-law-compiler" / "sources" / "labor_jornada_2027" / "raw" / "dof_20260501_lft_jornada.html",
        "dof_20261113_lisr_2027_sha256": ROOT.parent / "mx-law-compiler" / "sources" / "calendario_2027" / "raw" / "dof_20261113_lisr_2027.html",
        "dof_20261113_lfd_2027_sha256": ROOT.parent / "mx-law-compiler" / "sources" / "calendario_2027" / "raw" / "dof_20261113_lfd_2027.html",
        "dof_20201216_lss_pensiones_sha256": ROOT.parent / "mx-law-compiler" / "sources" / "calendario_2027" / "raw" / "dof_20201216_lss_pensiones.html",
    }
    lss_png = ROOT.parent / "mx-law-compiler" / "sources" / "calendario_2027" / "raw" / "dof_20201216_lss_transitorio_segundo_tabla.png"
    dof_norm_texts: list[str] | None = None
    if all(p.exists() for p in dof_files.values()) and lss_png.exists():
        import html as html_lib
        dof_norm_texts = []
        for k, p in dof_files.items():
            raw = p.read_bytes()
            assert hashlib.sha256(raw).hexdigest() == cal["pinned_sources"][k], f"DOF SHA mismatch on {k}"
            dof_norm_texts.append(
                re.sub(r"\s+", " ", html_lib.unescape(re.sub(r"<[^>]+>", " ", raw.decode("utf8", errors="replace")))).strip()
            )
        assert hashlib.sha256(lss_png.read_bytes()).hexdigest() == cal["pinned_sources"]["dof_20201216_lss_transitorio_segundo_tabla_png_sha256"]

    instruments = cal["dof_instruments"]
    texts = {}
    for code, doc in instruments.items():
        assert re.fullmatch(r"\d{7}", code)
        publication = date.fromisoformat(doc["publication_date"])
        assert publication <= cutoff, (code, doc["publication_date"], cal["cutoff_date"])
        assert doc["url"] == f"https://dof.gob.mx/nota_detalle.php?codigo={code}&fecha={publication:%d/%m/%Y}"
        assert doc["text_path"] == f"reviews/dof_2026_12/nota_{code}.txt"
        raw = (ROOT / doc["text_path"]).read_bytes()
        assert hashlib.sha256(raw).hexdigest() == doc["text_sha256"], code
        assert hex64_re.match(doc["html_sha256"]), code
        texts[code] = " ".join(raw.decode().split())
    assert set(texts) == {e["dof_code"] for e in entries if e["source_kind"] == "dof_instrument"}
    assert cal["totals"]["distinct_instruments"] == len(texts)

    state_instruments = cal.get("state_instruments", {})
    state_texts = {}
    for sid, doc in state_instruments.items():
        assert re.fullmatch(r"[a-z0-9_]+", sid), sid
        publication = date.fromisoformat(doc["publication_date"])
        assert publication <= cutoff, (sid, doc["publication_date"], cal["cutoff_date"])
        assert doc["url"].startswith("https://"), sid
        raw = (ROOT / doc["text_path"]).read_bytes()
        assert hashlib.sha256(raw).hexdigest() == doc["text_sha256"], sid
        assert hex64_re.match(doc["pdf_sha256"]), sid
        state_texts[sid] = " ".join(raw.decode("utf8").split())
    assert set(state_texts) == {e["state_instrument_id"] for e in entries if e["source_kind"] == "state_instrument"}

    withdrawn = cal.get("withdrawn_entries", [])
    withdrawn_ids = [w["id"] for w in withdrawn]
    assert len(withdrawn_ids) == len(set(withdrawn_ids)), "Duplicate withdrawn_entries IDs"
    assert not (set(withdrawn_ids) & set(ids)), "Withdrawn entry still present in active entries"
    for w in withdrawn:
        assert w.get("reason_code") in ("repealed", "invalidated_scjn", "duplicate", "superseded"), w["id"]
        assert w.get("reason_es") and iso_re.match(w.get("withdrawn_date", "")), w["id"]

    coverage = json.loads((ROOT / cal["pinned_sources"]["dof_index"]).read_text("utf8"))
    assert coverage["base_commit"] == cal["base_commit"]
    assert coverage["since"] == "2026-11-13"
    assert coverage["through"] == cal["cutoff_date"]
    since_day = date.fromisoformat(coverage["since"])
    through_day = date.fromisoformat(coverage["through"])
    expected_editions = [
        ((since_day + timedelta(days=offset)).isoformat(), edition)
        for offset in range((through_day - since_day).days + 1)
        for edition in ("MAT", "VES", "EXT")
    ]
    assert [(day["date"], day["edition"]) for day in coverage["editions"]] == expected_editions
    assert coverage["editions"][-1]["date"] == coverage["through"] == cal["cutoff_date"]

    notices = coverage["notices"]
    assert len(notices) == len({n["code"] for n in notices}), len(notices)
    assert len(notices) >= min_notices, len(notices)
    assert sum(len(day["codes"]) for day in coverage["editions"]) == len(notices)
    assert {(day["date"], day["edition"], code) for day in coverage["editions"] for code in day["codes"]} == {
        (n["date"], n["edition"], n["code"]) for n in notices
    }
    notice_codes = {n["code"] for n in notices}
    for note in notices:
        code = note["code"]
        assert note["title"] and note["quote"] and note["reason"], code
        assert hex64_re.match(note["html_sha256"]), code
        assert hex64_re.match(note["text_sha256"]), code
        assert note["entries"] == [e["id"] for e in entries if e.get("dof_code") == code], code
        if code in texts:
            assert note["text_sha256"] == instruments[code]["text_sha256"]
            assert note["date"] == instruments[code]["publication_date"]
            assert note["quote"] in texts[code], code

    cutoff_ord = cutoff.toordinal()

    for e in entries:
        assert e["status"] in cal["status_labels_es"], e["id"]
        assert e["materia"] in cal["materia_labels_es"], e["id"]
        if e["level"] == "federal":
            assert re.fullmatch(r"\d{7}", e["dof_code"]) and e["decree_date"]
        if e["source_kind"] == "dof_instrument":
            code = e["dof_code"]
            assert "law_id" not in e and "unit_id" not in e
            assert e["decree_date"] == instruments[code]["publication_date"]
            if e["decree_date"] >= coverage["since"]:
                assert code in notice_codes, e["id"]
            assert e["quote"] in texts[code], e["id"]
            if "anchor_quote" in e:
                assert e["anchor_quote"] in texts[code], e["id"]
                assert hashlib.sha256(e["anchor_quote"].encode()).hexdigest() == e["anchor_quote_sha256"]
        elif e["source_kind"] == "state_instrument":
            sid = e["state_instrument_id"]
            assert "law_id" not in e and "unit_id" not in e
            assert e["decree_date"] == state_instruments[sid]["publication_date"]
            assert e["quote"] in state_texts[sid], e["id"]
        else:
            assert e["source_kind"] in ("corpus_enacted", "dof_pinned_decree")
            assert e["law_id"] in gen_law_ids, e["id"]
            assert " / " not in e["law_title"], e["id"]
        for aid in e.get("affected_law_ids", []):
            assert aid in gen_law_ids, f"Unknown affected_law_id {aid} on {e['id']}"
        assert 0 < len(e["title_es"]) <= 78 and "..." not in e["title_es"], e["title_es"]
        assert e.get("applies_to_es") and isinstance(e["applies_to_es"], str), f"Missing applies_to_es on {e['id']}"
        assert e.get("action_es") is None or (isinstance(e["action_es"], str) and e["action_es"].strip()), f"Bad action_es on {e['id']}"
        assert isinstance(e.get("sequence", 0), int) and e.get("sequence", 0) >= 0, f"Bad sequence on {e['id']}"
        for txt in (e["title_es"], e["summary_es"], e["applies_to_es"], e.get("action_es") or ""):
            assert VERSIONED_LEAN_NAME not in txt and "teorema" not in txt.lower() and "\u2014" not in txt, e["id"]
        digest = hashlib.sha256(e["quote"].encode("utf8")).hexdigest()
        assert e["quote_sha256"] == digest, f"SHA-256 mismatch on {e['id']}"
        if e["ics_eligible"]:
            assert e["effective_date"] and iso_re.match(e["effective_date"]), e["id"]
            assert date.fromisoformat(e["effective_date"]).toordinal() > cutoff_ord, e["id"]
        if e["status"] == "mandato_vencido":
            assert e["ics_eligible"] is False
            dl_ord = date.fromisoformat(e["effective_date"]).toordinal()
            assert cutoff_ord - dl_ord == e["overdue_days_at_cutoff"], e["id"]
        if e["source_kind"] == "corpus_enacted" and unit_lookup is not None:
            combined = unit_lookup.get((e["law_id"], e["unit_id"]))
            assert combined is not None, f"Missing corpus unit {(e['law_id'], e['unit_id'])} for {e['id']}"
            assert (e["quote"] in combined) or (re.sub(r"\s+", " ", e["quote"]) in re.sub(r"\s+", " ", combined)), f"Quote mismatch on {e['id']}"
        elif e["source_kind"] == "dof_pinned_decree" and dof_norm_texts is not None:
            norm_q = re.sub(r"\s+", " ", e["quote"])
            assert any(norm_q in t for t in dof_norm_texts), f"Pinned DOF quote mismatch on {e['id']}"

    t = cal["totals"]
    assert set(t) == {
        "total_entries",
        "distinct_laws",
        "distinct_jurisdictions",
        "ics_eligible_entries",
        "distinct_instruments",
        "by_status",
        "by_level",
        "by_materia",
    }
    assert t["total_entries"] == len(entries)
    assert t["distinct_laws"] == len({e["law_id"] for e in entries if "law_id" in e})
    assert t["distinct_jurisdictions"] == len({e["jurisdiction"] for e in entries})
    assert t["ics_eligible_entries"] == sum(1 for e in entries if e["ics_eligible"])
    assert t["distinct_instruments"] == len(texts)
    assert t["by_status"] == dict(sorted(Counter(e["status"] for e in entries).items()))
    assert t["by_level"] == dict(sorted(Counter(e["level"] for e in entries).items()))
    assert t["by_materia"] == dict(sorted(Counter(e["materia"] for e in entries).items()))

    modes = []
    if unit_lookup is not None:
        modes.append("verbatim parquet")
    if dof_norm_texts is not None:
        modes.append("4 DOF HTML + LSS PNG")
    mode_note = f" + {' + '.join(modes)}" if modes else " (CI stdlib-only mode)"
    print(f"[evidence parity] Calendario reformas 2027 v2: {len(entries)} entries / {t['distinct_laws']} laws / {t['distinct_jurisdictions']} jurisdictions / {t['ics_eligible_entries']} .ics dates / {len(notices)} DOF notices{mode_note} verified.")


def check_dof_december_2026_parity() -> None:
    """MxLaw.Sgmm2026 and MxLaw.ImssBienestar2026 against the pinned DOF texts and their audits."""
    import hashlib

    def sha(text: str) -> str:
        return hashlib.sha256(text.encode("utf8")).hexdigest()

    def lean_pin(src: str, name: str) -> str:
        m = re.search(rf'^def {name} : (?:Nat|String) := "?([^"\n]+)"?$', src, re.M)
        assert m, f"Missing pin {name}"
        return m.group(1)

    def lean_date(src: str, name: str) -> date:
        m = re.search(rf"^def {name} : CalendarDate := ⟨(\d+), (\d+), (\d+)⟩$", src, re.M)
        assert m, f"Missing date {name}"
        return date(*map(int, m.groups()))

    manifest = json.loads((ROOT / "reviews/dof_2026_12/sources_manifest.json").read_text("utf8"))
    pinned = {s["cod_nota"]: s for s in manifest["sources"]}
    root_audit = (ROOT / "Audit.lean").read_text("utf8")
    parquet_path = ROOT.parent / "mx-law-compiler" / "build" / "tables" / "unit_texts.parquet"
    totals = Counter()
    corpus_verbatim = False
    for audit_name, module in (("sgmm_2026_audit", "Sgmm2026"), ("imss_bienestar_2026_audit", "ImssBienestar2026")):
        audit = json.loads((ROOT / f"reviews/{audit_name}.json").read_text("utf8"))
        src = (ROOT / f"MxLaw/{module}.lean").read_text("utf8")
        dof = audit["dof"]
        text = (ROOT / dof["text_file"]).read_text("utf8")
        source = pinned[dof["cod_nota"]]
        assert audit["schema_version"] == 1 and audit["lean_module"] == f"MxLaw.{module}"
        assert sha(text) == dof["text_sha256"] == source["text"]["sha256"] == lean_pin(src, "dofTextSha256"), module
        assert source["text"]["path"] == dof["text_file"] and source["html"]["url"] == dof["url"]
        assert str(dof["cod_nota"]) == lean_pin(src, "dofCodNota") and dof["url"] == lean_pin(src, "dofUrl")
        assert dof["publication_date"] == source["publication_date"] == lean_pin(src, "dofPublicationDate")

        for q in audit["decree_quotes"]:
            assert q["sha256"] == sha(q["quote"]) and q["quote"] in text, f"Decree quote {q['id']} not verbatim"
        for q in audit["corpus_quotes"]:
            assert q["sha256"] == sha(q["quote"]), f"SHA-256 mismatch on {q['id']}"
        if parquet_path.exists():
            try:
                import polars as pl
                bodies = pl.read_parquet(parquet_path)
                corpus_verbatim = True
                for q in audit["corpus_quotes"]:
                    row = bodies.filter((pl.col("law_id") == q["law_id"]) & (pl.col("unit_id") == q["unit_id"]))
                    assert row.height == 1 and q["quote"] in row["body_text"][0], f"Corpus quote {q['id']} not verbatim"
            except ImportError:
                pass

        findings = audit["findings"]
        assert [f["order"] for f in findings] == list(range(1, len(findings) + 1))
        declared = set(re.findall(r"^theorem (\w+)", src, re.M))
        assert set(re.findall(rf"^#print axioms MxLaw\.{module}\.(\w+)$", root_audit, re.M)) == declared
        assert {t for f in findings for t in f["lean_theorems"]} == {f"MxLaw.{module}.{t}" for t in declared}
        for kind in ("decree", "corpus"):
            ids = [q["id"] for q in audit[f"{kind}_quotes"]]
            assert len(ids) == len(set(ids)) and set(ids) == {e for f in findings for e in f[f"{kind}_evidence"]}, kind
        for f in findings:
            assert 0 < len(f["short_title_es"]) <= 60, f["id"]
        sources = [f"reviews/{audit_name}.json", dof["text_file"], "reviews/dof_2026_12/sources_manifest.json"]
        cover(f"MxLaw.{module}", "verbatim_hash", 1 + len(audit["decree_quotes"]) + len(audit["corpus_quotes"]), *sources)
        totals.update(decree=len(audit["decree_quotes"]), corpus=len(audit["corpus_quotes"]), findings=len(findings), theorems=len(declared))

    # SGMM: dates of Transitorios Primero, Segundo and Séptimo recomputed with datetime.
    sgmm = json.loads((ROOT / "reviews/sgmm_2026_audit.json").read_text("utf8"))
    text = (ROOT / sgmm["dof"]["text_file"]).read_text("utf8")
    pub = date.fromisoformat(sgmm["dof"]["publication_date"]).toordinal()
    assert {k: date.fromisoformat(v).toordinal() for k, v in sgmm["dates"].items()} == {
        "general_start": pub + 1, "septimo_start": pub + 180, "cnsf_deadline": pub + 1 + 180}
    # The same dates, the fine bands and the cited inciso, read from the Lean source.
    src = (ROOT / "MxLaw/Sgmm2026.lean").read_text("utf8")
    assert re.search(r"^def publicationDay : Nat := ordinal 2026 12 23$", src, re.M)
    assert re.search(r"^def generalStart : Nat := publicationDay \+ 1$", src, re.M)
    assert re.search(r"^def septimoStart : Nat := publicationDay \+ 180$", src, re.M)
    assert re.search(r"^def cnsfDeadline : Nat := generalStart \+ 180$", src, re.M)
    stated = re.search(r"^theorem transitorios_calendar_dates :(.*?):= by", src, re.M | re.S)[1]
    lean_dates = {n: date(*map(int, ymd)).isoformat() for n, *ymd in re.findall(r"(\w+) = ordinal (\d+) (\d+) (\d+)", stated)}
    assert lean_dates == {"generalStart": sgmm["dates"]["general_start"], "septimoStart": sgmm["dates"]["septimo_start"],
                          "cnsfDeadline": sgmm["dates"]["cnsf_deadline"]}
    for name, opening in (("lpdusf94XvBisBand", "XV Bis. Multa de {:,} a {:,} Unidades"),
                          ("lpdusf94XvTerBand", "XV Ter. Multa de {:,} a {:,} veces"),
                          ("lisf485IVBand", "IV. Multa de {:,} a {:,} veces")):
        band = re.search(rf"^def {name} : UmaBand := ⟨(\d+), (\d+)⟩$", src, re.M)
        assert band and text.count(opening.format(*map(int, band.groups()))) == 1, name
    assert f"el inciso {lean_pin(src, 'xvBisCitedInciso')}) fracción VI del artículo 200" in text
    incisos = re.findall(r'\("([a-z])", \.\w+\)', re.search(r"^def art200FrVI .*?\]$", src, re.M | re.S)[0])
    assert incisos == list("abcdefg")
    # Incisos a) to g) are printed between the opening of LISF Art. 200 fr. VI and its fr. VII.
    lines = text.splitlines()
    start = next(i for i, l in enumerate(lines) if l.startswith("VI. Las Instituciones de Seguros autorizadas para operar"))
    end = next(i for i, l in enumerate(lines) if i > start and l.startswith("VII. En el caso de las Instituciones"))
    assert [m[1] for l in lines[start:end] if (m := re.match(r"([a-z])\) ", l))] == list("abcdefg")
    # LISF Art. 201: fr. I closes with "..." and fr. II runs from inciso b) straight to "III. ...".
    k_line = next(i for i, l in enumerate(lines) if l.startswith("k) En su caso, los componentes asociados"))
    assert lines[k_line + 1] == "..." and lines[k_line + 2].startswith("II. Para los efectos")
    assert lines[k_line + 3].startswith("a) ") and lines[k_line + 4].startswith("b) ") and lines[k_line + 5] == "III. ..."
    assert "dictamen jurídico" not in text

    cover("MxLaw.Sgmm2026", "deterministic_extraction", len(lean_dates) + 3 + len(incisos))

    # IMSS-Bienestar: dates, list of states, board seats and terms of Art. 57 read from the pinned text.
    imss = json.loads((ROOT / "reviews/imss_bienestar_2026_audit.json").read_text("utf8"))
    src = (ROOT / "MxLaw/ImssBienestar2026.lean").read_text("utf8")
    text = (ROOT / imss["dof"]["text_file"]).read_text("utf8")
    start_general, start_financing = lean_date(src, "generalStart"), lean_date(src, "financingStart")
    assert start_general.toordinal() == date.fromisoformat(imss["dof"]["publication_date"]).toordinal() + 1
    assert imss["dates"] == {
        "general_start": start_general.isoformat(), "financing_start": start_financing.isoformat(),
        "exit_lower_bound": start_general.replace(year=start_general.year + 10).isoformat(),
        "first_december_31_under_financing_rules": date(start_financing.year, 12, 31).isoformat()}
    art7 = text[text.index("Artículo 7. IMSS-BIENESTAR brindará"):text.index("XXV. Las demás entidades")].splitlines()[1:]
    printed_states = [re.sub(r"^[IVX]+\. |(;|, y)$", "", l) for l in art7]
    assert printed_states == imss["states_named_in_art_7"]
    lean_states = re.findall(r'"([^"]+)"', re.search(r"def statesNamedInArt7 : List String :=\n(.*?)\]", src, re.S)[1])
    short = {"Michoacán de Ocampo": "Michoacán", "Veracruz de Ignacio de la Llave": "Veracruz"}
    assert [short.get(s, s) for s in printed_states] == lean_states and len(lean_states) == 24
    art12 = text[text.index("Artículo 12. La Junta"):text.index("Las personas integrantes de la Junta de Gobierno tendrán derecho a voz y voto.")]
    assert len(re.findall(r"^[IVX]+\. ", art12, re.M)) + 1 == 8 == src.count("-- fr. ", src.index("inductive BoardSeat"), src.index("def boardSeats")) + 1
    words = {60: "sesenta", 10: "diez", 90: "noventa", 20: "veinte"}
    fr57 = {q["id"]: q["quote"] for q in imss["decree_quotes"] if q["id"].startswith("ley_57_")}
    for name, qid in (("maxAnswer", "ley_57_ii"), ("maxSendFile", "ley_57_iii"), ("boardAnalysis", "ley_57_iv"), ("maxDraftOpinion", "ley_57_v")):
        assert f"{words[int(lean_pin(src, name))]} días hábiles" in fr57[qid], name
    assert lean_pin(src, "minTransitionYears") == "10" and "diez años calendario" in fr57["ley_57_viii"]
    cover("MxLaw.ImssBienestar2026", "deterministic_extraction", 2 + len(lean_states) + 8 + 5)
    mode = "verbatim parquet" if corpus_verbatim else "hash only, CI stdlib-only mode"
    print(f"[evidence parity] DOF December 2026 (notas 5808800 and 5808618): 2 pinned texts + {totals['decree']} verbatim decree quotes + {totals['corpus']} earlier-text quotes ({mode}) + {totals['findings']} findings + {totals['theorems']} audited Lean theorems verified.")


def check_apologia_delito_33_parity() -> None:
    """MxLaw.ApologiaDelito33 against the pinned text of each article: flags and penalties are derived again."""
    import csv
    import hashlib

    def sha(text: str) -> str:
        return hashlib.sha256(text.encode("utf8")).hexdigest()

    audit = json.loads((ROOT / "reviews/apologia_delito_33_audit.json").read_text("utf8"))
    src = (ROOT / "MxLaw/ApologiaDelito33.lean").read_text("utf8")
    assert audit["schema_version"] == 1 and audit["lean_module"] == "MxLaw.ApologiaDelito33"
    codes = audit["codes"]
    with (ROOT / "data/laws.csv").open(encoding="utf8", newline="") as fh:
        laws = {r["law_id"]: r for r in csv.DictReader(fh)}

    # Rows of the Lean table, as {field: literal}.
    table = re.search(r"^def rule : Jurisdiction → Rule\n(.*?)\n\n", src, re.M | re.S)[1]
    lean = {}
    for ctor, fields in re.findall(r"\| \.(\w+) =>\s*\{(.*?)\}", table, re.S):
        lean[ctor] = dict(re.findall(r'(\w+) := ("[^"]*"|some "[^"]*"|\.\w+(?: (?:\d+|\(\w+ \d+\)))*|true)', fields))
    assert len(codes) == len(lean) == 33 and {c["lean_constructor"] for c in codes} == set(lean)

    words = {"uno": 1, "un": 1, "dos": 2, "tres": 3, "cuatro": 4, "cinco": 5, "seis": 6, "diez": 10, "quince": 15,
             "veinticuatro": 24, "ciento cuarenta y cuatro": 144, "ciento ochenta": 180}
    units = {"día": 1, "días": 1, "mes": 30, "meses": 30, "año": 360, "años": 360}
    number = "|".join(sorted(words, key=len, reverse=True)) + r"|\d+"
    phrase_re = re.compile(rf"(?:de|prisión de) ({number})(?: (días?|mes(?:es)?|años?))? a ({number})(?: (días?|mes(?:es)?|años?))?(?: |$)")

    def value(word: str) -> int:
        return int(word) if word.isdigit() else words[word]

    def lean_days(term: str) -> int:
        unit, count = term.strip("()").split()
        return int(count) * {"days": 1, "months": 30, "years": 360}[unit]

    def lean_penalty(literal: str) -> tuple:
        name, _, args = literal[1:].partition(" ")
        nums = re.findall(r"\(\w+ \d+\)|\d+", args)
        return (name, *(lean_days(x) if x.startswith("(") else int(x) for x in nums))

    def text_penalty(phrase: str) -> tuple:
        low = phrase.lower().replace("prision", "prisión")
        if "tercio" in low:
            return ("thirdOfPraisedCrime",)
        m = phrase_re.search(low)
        assert m, phrase
        lo, lo_unit, hi, hi_unit = m.groups()
        if "jornadas" in low:
            return ("communityWork", value(lo), value(hi))
        name = "semiLiberty" if "semilibertad" in low else "prison"
        return (name, value(lo) * units[lo_unit or hi_unit], value(hi) * units[hi_unit])

    apologia = re.compile(r"\b(?:haga|hace) (?:la )?apolog[ií]a|apología del delito quien", re.I)
    vicio = re.compile(r"\bvicio\b|conductas viciosas", re.I)
    for c in codes:
        row, name = lean[c["lean_constructor"]], c["jurisdiction"]
        assert row["lawId"] == f'"{c["law_id"]}"' and row["edition"] == f'"{c["edition"]}"', name
        assert laws[c["law_id"]]["edition_published_at"] == c["edition"], name
        kind = {"standalone_apologia": ".standaloneApologia", "public_incitement_only": ".publicIncitementOnly"}.get(c["kind"])
        assert row.get("kind") == kind, name
        if kind is None:
            assert set(row) == {"lawId", "edition"} and "text" not in c, name
            continue
        text = c["text"]
        assert sha(text) == c["sha256"] and row["article"] == f'some "{c["unit_id"].removeprefix("article:")}"', name
        derived = {
            "definesApologia": "Se entiende por apología" in text,
            "requiresDirectIncitement": "sólo será delictiva" in text and "constituye una incitación directa" in text,
            "hasCulturalSafeHarbor": bool(re.search(r"No se configurará el delito cuando .*\bcultural\b", text)),
            "punishesUndefinedVicio": bool(vicio.search(text)),
            "vicioStruckByScjn": audit["scjn_ruling"]["law_id"] == c["law_id"],
            "coversPrivateSpeech": "de manera pública o privada incite" in text,
            "onlyAtPublicShows": "en el contexto de espectáculos abiertos al público" in text,
            "publicidadOnlyOnProvocar": bool(re.search(r"\b(?:provo(?:que|ca)|motive|induzca) p[uú]blicamente", text, re.I)),
            # Nayarit prints the condition in a second sentence, so it does not limit the penalty.
            "onlyIfCrimeNotCommitted": bool(re.search(r"no se (?:ejecut|haya ejecutado)", text, re.I)) and c["law_id"] != "nayarit-codigo-penal",
        }
        assert (kind == ".standaloneApologia") == bool(apologia.search(text)), name
        for field, expected in derived.items():
            assert (row.get(field) == "true") == expected, f"{name}: {field}"
        assert c["penalty_phrase"] in text and lean_penalty(row["penalty"]) == text_penalty(c["penalty_phrase"]), name
    by = {c["law_id"]: c for c in codes}
    assert "multa de diez a cincuenta días. Si el delito no se ejecutare en caso contrario, se aplicará" in by["nayarit-codigo-penal"]["text"]
    assert "si la violencia, el delito, la apología de éste o algún vicio no se ejecutare" in by["chiapas-codigo-penal"]["text"]
    assert "cualquier otro medio u objeto haga alusión o promoción de grupos delictivos" in by["michoacan-codigo-penal"]["text"]
    assert "en forma directa o indirecta, incite" in by["baja-california-sur-codigo-penal"]["text"]

    quotes = {q["id"]: q for q in audit["corpus_quotes"]}
    for q in [*quotes.values(), audit["treaty_quote"]]:
        assert q["sha256"] == sha(q["quote"]), q["id"]
    bis = quotes["morelos_246_bis"]["quote"]
    assert "a través de interpretaciones musicales" in bis and "una pena de seis meses a un año de prisión" in bis
    assert "finalidad informativa, periodística, crítica o de denuncia social" in bis and "cultural" not in bis and "artístic" not in bis
    assert "de veinte a cuarenta años de prisión" in quotes["morelos_106"]["quote"]
    assert "DEROGADO" in quotes["yucatan_217"]["quote"] and "provoque algún delito" in quotes["cpeum_6"]["quote"]
    assert "que constituyan incitaciones a la violencia" in audit["treaty_quote"]["quote"]
    ruling = audit["scjn_ruling"]
    assert ruling["sha256"] == sha(ruling["official_note"]) and ruling["case"].removeprefix("AI ") in ruling["official_note"]
    assert ruling["struck_words"] in by["jalisco-codigo-penal"]["text"]

    t = audit["totals"]
    kinds = Counter(c["kind"] for c in codes)
    assert (t["codes"], t["standalone_apologia"], t["public_incitement_only"], t["neither"]) == (
        33, kinds["standalone_apologia"], kinds["public_incitement_only"], kinds["neither"]) == (33, 23, 3, 7)
    printed = sum(1 for r in lean.values() if "punishesUndefinedVicio" in r)
    guards = ("definesApologia", "requiresDirectIncitement", "hasCulturalSafeHarbor")
    exposed = {k for k, r in lean.items() if r.get("kind") == ".standaloneApologia" and not any(g in r for g in guards)}
    listed = re.findall(r"\.(\w+)", re.search(r"def exposedCodes : List Jurisdiction :=\n(.*?)\]", src, re.S)[1])
    assert t["vicio_printed"] == printed == 18 and t["vicio_after_ai_48_2026"] == printed - 1
    assert t["exposed_codes"] == len(listed) == 21 and set(listed) == exposed

    declared = set(re.findall(r"^theorem (\w+)", src, re.M))
    audited = set(re.findall(r"^#print axioms MxLaw\.ApologiaDelito33\.(\w+)$", (ROOT / "Audit.lean").read_text("utf8"), re.M))
    findings = audit["findings"]
    assert audited == declared and {x for f in findings for x in f["lean_theorems"]} == {f"MxLaw.ApologiaDelito33.{x}" for x in declared}
    assert [f["order"] for f in findings] == list(range(1, len(findings) + 1))
    assert all(0 < len(f["short_title_es"]) <= 60 for f in findings)

    mode = "hash only, CI stdlib-only mode"
    parquet_path = ROOT.parent / "mx-law-compiler" / "build" / "tables" / "unit_texts.parquet"
    if parquet_path.exists():
        try:
            import polars as pl
            bodies = pl.read_parquet(parquet_path).filter(pl.col("law_id").is_in([*by, "cpeum"]))
            pinned = [(c["law_id"], c["unit_id"], c["text"]) for c in codes if "text" in c]
            pinned += [(q["law_id"], q["unit_id"], q["quote"]) for q in quotes.values()]
            for law_id, unit_id, quote in pinned:
                row = bodies.filter((pl.col("law_id") == law_id) & (pl.col("unit_id") == unit_id))
                assert row.height == 1 and quote in row["body_text"][0], f"{law_id} {unit_id} not verbatim"
            # No article outside the pinned ones mentions apología.
            hits = bodies.filter(pl.col("unit_id").str.starts_with("article:") & pl.col("body_text").str.contains("(?i)apolog[ií]a"))
            assert set(hits.select("law_id", "unit_id").rows()) <= {(a, b) for a, b, _ in pinned}
            mode = "verbatim parquet"
        except ImportError:
            pass
    source = "reviews/apologia_delito_33_audit.json"
    texts = [c for c in codes if "text" in c]
    cover("MxLaw.ApologiaDelito33", "verbatim_hash", len(texts) + len(quotes) + 2, source)
    # Nine flags, the kind and the penalty of each article.
    cover("MxLaw.ApologiaDelito33", "deterministic_extraction", len(texts) * 11, source)
    print(f"[evidence parity] Apología del delito: 33 penal codes, {sum('text' in c for c in codes)} pinned articles with flags and penalties derived from the text, {len(quotes) + 1} further quotes ({mode}), {len(findings)} findings, {len(declared)} audited Lean theorems verified.")


def check_kernel_parity() -> None:
    """Instances of the kernels and workweek tables against the quotations pinned for them."""
    path = "reviews/kernel_2027_evidence.json"
    evidence = json.loads((ROOT / path).read_text("utf8"))
    apologia_path = "reviews/apologia_delito_33_audit.json"
    apologia = json.loads((ROOT / apologia_path).read_text("utf8"))
    with (ROOT / "data/laws.csv").open(encoding="utf8", newline="") as fh:
        editions = {r["law_id"]: r["edition_published_at"] for r in csv.DictReader(fh)}
    groups = [evidence["reform_notes"], evidence["corpus_quotes"], evidence["dof_quotes"]]
    for q in [q for group in groups for q in group]:
        assert q["sha256"] == hashlib.sha256(q["quote"].encode("utf8")).hexdigest(), q["id"]
        assert "law_id" not in q or editions[q["law_id"]] == q["edition"], q["id"]
    quote = {q["id"]: q["quote"] for group in groups for q in group}
    note = {q["id"]: q["date"].replace("-", "") for q in evidence["reform_notes"]}
    months = "ENERO FEBRERO MARZO ABRIL MAYO JUNIO JULIO AGOSTO SEPTIEMBRE OCTUBRE NOVIEMBRE DICIEMBRE".split()
    for q in evidence["reform_notes"]:
        day, month, year = re.search(r"P\.O\. (\d+) DE (\w+) DE (\d{4})", q["quote"]).groups()
        assert q["date"] == f"{year}-{months.index(month) + 1:02d}-{int(day):02d}", q["id"]

    # Jalisco Art. 142: the clauses joined are the printed article, and the dates are those of the note.
    src = (ROOT / "MxLaw/Kernel/BitemporalMx.lean").read_text("utf8")
    vicio = re.search(r'^def vicioClause : String := "([^"]+)"$', src, re.M)[1]
    block = re.search(r"^def art142Printed : List Clause :=\n(.*?) \]$", src, re.M | re.S)[1]
    clauses = [vicio if ref else text for text, ref in re.findall(r'⟨"\w+", (?:"([^"]*)"|(vicioClause))⟩', block)]
    jalisco = next(c for c in apologia["codes"] if c["law_id"] == "jalisco-codigo-penal")
    ruling = apologia["scjn_ruling"]
    assert len(clauses) == 3 and "".join(clauses) == jalisco["text"]
    assert vicio.strip() == ruling["struck_words"]
    dates = {name: value for name, value in re.findall(r"^def (\w+) : Nat := (\d{8})$", src, re.M)}
    assert dates == {
        "decreePublished": note["jalisco_142_reform"],
        "decreeInForce": ruling["effects_from"].replace("-", ""),
        "rulingIssued": ruling["ruling_date"].replace("-", ""),
    }
    day, month, year = re.search(r"EFECTOS RETROACTIVOS AL (\d+) DE (\w+) DE (\d{4})", ruling["official_note"]).groups()
    assert dates["decreeInForce"] == f"{year}{months.index(month) + 1:02d}{int(day):02d}"
    decree = re.search(r"DECRETO NÚMERO (\S+?),", ruling["official_note"])[1]
    assert f'"Decreto {decree}"' in src and f'"SCJN {ruling["case"]}"' in src
    assert "salvo en materia penal" in quote["cpeum_105_retroactivity"]
    cover("MxLaw.Kernel.BitemporalMx", "verbatim_hash", 3, path, apologia_path)
    cover("MxLaw.Kernel.BitemporalMx", "deterministic_extraction", len(clauses) + len(dates) + 2)

    # Morelos: dates of the two articles.
    src = (ROOT / "MxLaw/Kernel/DefeasibleMx.lean").read_text("utf8")
    assert re.search(r"^  \| _ => some (\d+)$", src, re.M)[1] == note["morelos_246_reform"]
    assert set(re.findall(r'id := "246-bis(?:-exemption)?", authority := \.codigoEstatal, enacted := some (\d+)', src)) == {
        note["morelos_246_bis_addition"]}
    cover("MxLaw.Kernel.DefeasibleMx", "verbatim_hash", 2, path)
    cover("MxLaw.Kernel.DefeasibleMx", "deterministic_extraction", 2)

    # Workweek: tables and limits of MxLaw.Jornada2027, in half-hours.
    src = (ROOT / "MxLaw/Jornada2027.lean").read_text("utf8")
    words = {"cuatro": 4, "siete": 7, "ocho": 8, "doce": 12}

    def table(name: str) -> dict[str, int]:
        body = re.search(rf"^def {name} : TransitionYear → HalfHours\n((?:  \|.*\n)+)", src, re.M)[1]
        return {y: int(n) for y, n in re.findall(r"\.y(\d{4}) => (\d+)", body)}

    def printed(text: str) -> dict[str, int]:
        return {y: 2 * int(h) for y, h in re.findall(r"\b(20\d\d) (\d{1,2})\b", text)}

    def limit(name: str) -> int:
        return int(re.search(rf"^def {name} : (?:HalfHours|Nat) := (\d+)", src, re.M)[1])

    assert table("segundoWeeklyOrdinary") == printed(quote["lft_transitorio_segundo_table"]) == printed(quote["cpeum_transitorio_tercero_table"])
    assert table("cuartoWeeklyOvertime") == printed(quote["lft_transitorio_cuarto_table"])
    for name, qid in (("cpeumOvertimeCeiling", "cpeum_123_xi_overtime_limit"), ("art66LiteralWeekly", "lft_66_overtime_limit")):
        found = re.search(r"no excederá de (\w+) horas en una semana.*hasta (\w+) horas diarias, en un máximo de (\w+) días", quote[qid])
        weekly, daily, days = (words[w] for w in found.groups())
        assert limit(name) == 2 * weekly and limit("art66DailyCap") == 2 * daily and limit("art66MaxDays") == days, name
    assert limit("art68WeeklyBand") == 2 * words[re.search(r"mayor de (\w+) horas a la semana", quote["lft_68_triple_band"])[1]]
    assert limit("art68DailyCeiling") == 2 * words[re.search(r"mayor a (\w+) horas diarias", quote["lft_68_daily_ceiling"])[1]]
    day, night, mixed = re.search(r"de (\w+) horas la diurna, (\w+) la nocturna y (\w+) horas y media la mixta", quote["lft_61_daily_length"]).groups()
    daily = {k: int(n) for k, n in re.findall(r"^  \| \.(diurna|nocturna|mixta)\s+=> (\d+)", src, re.M)}
    assert daily == {"diurna": 2 * words[day], "nocturna": 2 * words[night], "mixta": 2 * words[mixed] + 1}
    cover("MxLaw.Jornada2027", "verbatim_hash", len(evidence["dof_quotes"]), path)
    cover("MxLaw.Jornada2027", "deterministic_extraction", 5 + 5 + 6 + 3, path)

    mode = "hash only, CI stdlib-only mode"
    parquet = ROOT.parent / "mx-law-compiler" / "build" / "tables" / "unit_blocks.parquet"
    if parquet.exists():
        try:
            import polars as pl
            blocks = pl.read_parquet(parquet).filter(pl.col("block_type") == "annotation")
            for q in evidence["reform_notes"]:
                rows = blocks.filter((pl.col("law_id") == q["law_id"]) & (pl.col("unit_id") == q["unit_id"]))
                assert q["quote"] in rows["annotation_text"].to_list(), q["id"]
            mode = "reform notes verbatim in parquet"
        except ImportError:
            pass
    print(f"[evidence parity] Kernels and workweek: {len(quote)} quotations ({mode}), Jalisco Art. 142 rebuilt from its clauses, dates and tables read from the texts.")


def check_parameter_parity() -> None:
    """2026 amounts in Lean against the values recorded for each official document."""
    path = "reviews/liquidacion_laboral/sources_manifest.json"
    values = {s["id"]: s.get("verified_values", {}) for s in json.loads((ROOT / path).read_text("utf8"))["external_sources"]}
    uma, wages, wages_2027 = values["dof_uma_2026"], values["conasami_smg_2026"], values["conasami_smg_2027"]

    def cents(text: str) -> int:
        whole, fraction = text.split(".")
        return int(whole) * 100 + int(fraction)

    params = (ROOT / "MxLaw/Params.lean").read_text("utf8")
    lean = {k: int(v) for k, v in re.findall(r"^abbrev (\w+) : Centavos := (\d+)$", params, re.M)}
    assert lean == {
        "umaDaily2026": uma["uma_daily_centavos"], "umaAnnual2026": cents(uma["uma_annual_mxn"]),
        "smgGeneral2026": wages["smg_general_daily_centavos"], "smgZlfn2026": wages["smg_zlfn_daily_centavos"]}
    assert cents(uma["uma_daily_mxn"]) == lean["umaDaily2026"] and cents(wages["smg_general_daily_mxn"]) == lean["smgGeneral2026"]
    cover("MxLaw.Params", "deterministic_extraction", len(lean), path)

    tariff = [(b["limite_inferior"], b["limite_superior"], b["cuota_fija"], b["tasa_bps"])
              for b in values["dof_anexo8_rmf_2026_art96"]["tarifa_mensual_art96_centavos_bps"]]
    isr = (ROOT / "MxLaw/IsrTarifas.lean").read_text("utf8")
    severance = (ROOT / "Cases/LiquidacionLaboral.lean").read_text("utf8")
    number = lambda text: None if text == "none" else int(text.removeprefix("some "))
    rows_isr = re.findall(r"\{ lower := (\d+),\s+upper := (none|some \d+),\s+fixedFee := (\d+),\s+rateBps := (\d+) \}", isr)
    rows_sev = re.findall(r"\{ limiteInferior := (\d+),\s+limiteSuperior := (none|some \d+),\s+cuotaFija := (\d+),\s+tasaBps := (\d+)\s*\}", severance)
    for rows in (rows_isr, rows_sev):
        assert [tuple(map(number, row)) for row in rows] == tariff and len(rows) == 11
    # The subsidy is 15.02% of the monthly UMA, rounded to the centavo. Its income limit has no pinned text.
    subsidy = int(re.search(r"^def flatSubsidy2026 : Centavos := (\d+)$", isr, re.M)[1])
    assert subsidy == (cents(uma["uma_monthly_mxn"]) * 1502 + 5000) // 10000
    cover("MxLaw.IsrTarifas", "deterministic_extraction", 11 * 4 + 1, path)
    lean_2027 = {k: int(v) for k, v in re.findall(r"^abbrev (smg\w+2027) : Centavos := (\d+)$", severance, re.M)}
    assert lean_2027 == {"smgGeneral2027": wages_2027["smg_general_daily_centavos"], "smgZlfn2027": wages_2027["smg_zlfn_daily_centavos"]}
    cover("Cases.LiquidacionLaboral", "deterministic_extraction", 11 * 4 + len(lean_2027), path)
    print(f"[evidence parity] 2026 amounts: {len(lean)} indices, the 11-bracket tariff in two modules, the subsidy and {len(lean_2027)} wages of 2027 match the recorded values.")


def check_navidad_parity() -> None:
    """Cases.NavidadMexicana against the pinned text of each article: lists of days, deadlines, fines and amounts."""
    from fractions import Fraction

    source, module = "reviews/navidad_mexicana_2026_audit.json", "Cases.NavidadMexicana"
    audit = json.loads((ROOT / source).read_text("utf8"))
    src = (ROOT / "Cases/NavidadMexicana.lean").read_text("utf8")
    assert audit["schema_version"] == 1 and audit["lean_module"] == module
    sha = lambda text: hashlib.sha256(text.encode("utf8")).hexdigest()

    # 1. Texts, quotes, editions and articles in force.
    text = {}
    with (ROOT / "data/laws.csv").open(encoding="utf8", newline="") as fh:
        editions = {r["law_id"]: r["edition_published_at"] for r in csv.DictReader(fh)}
    for a in audit["articles"]:
        assert a["sha256"] == sha(a["text"]) and a["edition"] == editions[a["law_id"]], a["compiler_urn"]
        assert a["compiler_urn"].endswith("!art" + a["unit_id"].removeprefix("article:")), a["compiler_urn"]
        text[a["law_id"], a["unit_id"].removeprefix("article:")] = a["text"]
    mentions = audit["scans"]["units_with_navidad"]
    december = audit["scans"]["federal_units_with_december_25"]
    wanted = set(text) | {(m["law_id"], m["unit_id"].removeprefix("article:")) for m in mentions + december}
    with (ROOT / "data/units.csv").open(encoding="utf8", newline="") as fh:
        in_force = {(r["law_id"], r["unit_id"].removeprefix("article:")) for r in csv.DictReader(fh) if r["is_repealed"] == "false"}
    assert wanted <= in_force, wanted - in_force
    for q in audit["quotes"]:
        assert q["sha256"] == sha(q["quote"]) and q["quote"] in text[q["law_id"], q["unit_id"].removeprefix("article:")], q["id"]
    cover(module, "verbatim_hash", len(audit["articles"]) + len(audit["quotes"]), source)

    table = re.search(r"^def fuentes .*?:=\n(.*?)\n\n", src, re.M | re.S)[1]
    cited = {(name, edition): re.findall(r'"([^"]+)"', arts)
             for name, edition, arts in re.findall(r'\(Gen\.L_(\w+)\.law,\s*"([\d-]+)",\s*\[(.*?)\]\)', table, re.S)}
    pinned = defaultdict(list)
    for a in audit["articles"]:
        pinned[a["law_id"].replace("-", "_"), a["edition"]].append(a["unit_id"].removeprefix("article:"))
    assert cited == pinned

    # 2. The six lists of days, read from the text.
    months = "enero febrero marzo abril mayo junio julio agosto septiembre octubre noviembre diciembre".split()
    words = {"uno": 1, "cinco": 5, "doce": 12, "catorce": 14, "dieciséis": 16, "veinte": 20, "veintiuno": 21, "veinticinco": 25}
    which = {"primer": 1, "tercer": 3}
    day = r"(?:\d{1,2}(?:o\.)?|" + "|".join(sorted(words, key=len, reverse=True)) + ")"
    month = "|".join(months)
    value = lambda token: words[token] if token in words else int(token.removesuffix("o."))

    def days_of(passage: str) -> tuple:
        passage = re.sub(rf"en conmemoración del {day} de (?:{month})", "", passage.lower())
        mondays = [(months.index(m) + 1, which[w]) for w, m in re.findall(rf"(\w+) lunes de ({month})", passage)]
        six = re.search(rf"({day}) de ({month}) de cada (?:6|seis) años", passage)
        if six:
            passage = passage.replace(six[0], "")
        fixed = [(months.index(m) + 1, value(d)) for a, b, m in re.findall(rf"\b({day})(?: y ({day}))? de ({month})", passage) for d in (a, b) if d]
        return fixed, mondays, (months.index(six[2]) + 1, value(six[1])) if six else None

    pairs = lambda literal: [tuple(map(int, x)) for x in re.findall(r"\((\d+), (\d+)\)", literal or "")]
    lean_lists = {}
    for ctor, fields in re.findall(r"^  \| \.(\w+) => \{ (fijos.*?) \}$", src, re.M):
        part = dict(re.findall(r"(\w+) := (\[.*?\]|some \(\d+, \d+\))", fields))
        lean_lists[ctor] = (pairs(part["fijos"]), pairs(part.get("lunes")), next(iter(pairs(part.get("sexenal"))), None))
    chemicals = "ley-federal-para-el-control-de-sustancias-quimicas-susceptibles-de-desvio-para-l"
    passages = {
        "lft74": text["reforma-laboral", "74"], "cff12": text["cff", "12"].split("\n")[0], "amparo19": text["lamp", "19"],
        "lfpa28": text["lfpa", "28"].split("\n")[1], "lfcsq54": text[chemicals, "54"].split("\n")[0], "lopjf229": text["lopjf", "229"]}
    assert lean_lists == {k: days_of(v) for k, v in passages.items()}
    assert {k for k, v in lean_lists.items() if (12, 25) in v[0]} == set(passages) - {"lopjf229"}
    # Every federal unit with the date is a modelled list, except the rest days of the Federal Police.
    listed = {("reforma-laboral", "74"), ("cff", "12"), ("lamp", "19"), ("lfpa", "28"), (chemicals, "54"), ("reglamento-ley-policia-federal", "158")}
    assert {(u["law_id"], u["unit_id"].removeprefix("article:")) for u in december} == listed
    assert audit["scans"]["federal_units_with_december_24_without_year"] == []

    # 3. Pay, deadlines and fines, read from the text.
    numbers = {"dos": 2, "cuatro": 4, "diez": 10, "doce": 12, "quince": 15, "veinte": 20, "cuarenta": 40, "cien": 100, "quinientos": 500,
               "tres mil": 3000, "cinco mil": 5000}
    number = lambda token: numbers[token] if token in numbers else int(token)
    quote = {q["id"]: q["quote"] for q in audit["quotes"]}
    grab = lambda pattern, key: tuple(number(x) for x in re.search(pattern, quote[key]).groups())
    assert "un salario doble por el servicio prestado" in quote["lft_75_salario_doble"] and "4 + (if enLista .lft74 f then 8 else 0)" in src
    assert "veinticinco por ciento" in quote["lft_71_prima_dominical"] and "(if diaSemana f = 6 then 1 else 0)" in src
    assert "un cien por ciento más" in quote["lft_66_horas_extra"] and "8 * cuartosDeSalario f + 8 * extra" in src
    (shift,), (extra,) = grab(r"mayor a (\w+) horas", "lft_68_doce_horas"), grab(r"hasta (\w+) horas", "lft_66_cuatro_horas")
    assert shift == 8 + extra and f"8 + extra ≤ {shift}" in src
    before, days = grab(r"antes del día (\w+) de diciembre, equivalente a (\w+) días", "lft_87_aguinaldo")
    assert f"diasMinimos := {days}, exhibiciones := [⟨100, ⟨y, 12, {before - 1}⟩⟩]" in src and f"aguinaldoMinimo (salario : Nat) : Nat := {days} * salario" in src
    half, first, rest, second, state_days = grab(r"un (\d+) % antes del (\d+) de diciembre y el otro (\d+) % a más tardar el (\d+) de enero, .* a (\d+) días", "lftse_42_bis")
    assert f"diasMinimos := {state_days}, exhibiciones := [⟨{half}, ⟨y, 12, {first - 1}⟩⟩, ⟨{rest}, ⟨y + 1, 1, {second}⟩⟩]" in src
    bank_days, bank_before = grab(r"a (\w+) días .* antes del día (\d+) de diciembre", "banca_14_monto")
    assert f"diasMinimos := {bank_days}, exhibiciones := [⟨100, ⟨y, 12, {bank_before - 1}⟩⟩]" in src
    ranges = {
        "multaArt1002": grab(r"de (\d+) a (\d+) veces", "lft_1002_multa"),
        "multaVentaPirotecnia": grab(r"multa de (\w+) a (\w+) veces", "lfafe_87_pena"),
        "multaTala": grab(r"multa de (\w+) a (\w+ mil) veces", "cpf_418_pena"),
        "multaTalaConLucro": grab(r"multa de (\w+) a (\w+ mil) veces", "cpf_418_lucro")}
    for name, (low, high) in ranges.items():
        assert f"def {name} : RangoUma := {{ min := {low}, max := {high} }}" in src, name
    named = re.findall(r'"([^"]+)"', re.search(r"def articulosEnArt994 .*?\[(.*?)\]", src)[1])
    fine = text["reforma-laboral", "994"]
    mentioned = re.findall(r"\b\d+(?: [A-Z]\b)?", " ".join(re.findall(r"artículos? (\d+(?: [A-Z]\b)?(?:(?:, | y )\d+)*)", fine)))
    assert list(dict.fromkeys(mentioned)) == named and "87" not in named
    (kilograms,) = grab(r"hasta (\w+) kilogramos", "rlfafe_88")
    assert f"limitePirotecniaGramos : Nat := {kilograms * 1000}" in src
    assert [(m["law_id"], m["unit_id"].removeprefix("article:"), m["trees"]) for m in mentions] == [
        (a, b, c == "true") for a, b, c in re.findall(r'⟨"([^"]+)", "([^"]+)", (true|false)⟩', src)]
    for m in mentions:
        assert re.search(r"navidad|navideña", m["line"], re.I) and m["trees"] == ("árboles de navidad" in m["line"].lower())

    # 4. Amounts, calculated here from the recorded parameters and not read from Lean.
    recorded = {s["id"]: s.get("verified_values", {}) for s in json.loads(
        (ROOT / "reviews/liquidacion_laboral/sources_manifest.json").read_text("utf8"))["external_sources"]}
    uma = Fraction(recorded["dof_uma_2026"]["uma_daily_mxn"])
    general, border = (Fraction(recorded["conasami_smg_2026"][k]) for k in ("smg_general_daily_mxn", "smg_zlfn_daily_mxn"))
    general_2027, border_2027 = (Fraction(recorded["conasami_smg_2027"][k]) for k in ("smg_general_daily_mxn", "smg_zlfn_daily_mxn"))
    bracket = next(b for b in recorded["dof_anexo8_rmf_2026_art96"]["tarifa_mensual_art96_centavos_bps"]
                   if b["limite_inferior"] <= 30 * (general + 1) * 100 <= b["limite_superior"])
    rate, cap = Fraction(bracket["tasa_bps"], 10000), 30 * uma
    net = lambda wage: 15 * wage - (0 if wage == general else rate * (15 * wage - cap))
    recovered = next(w for w in (general + Fraction(c, 100) for c in range(1, 5000)) if net(w) >= net(general))
    calculated = {
        "nochebuena_smg": general, "navidad_smg": 3 * general, "nochebuena_zlfn": border, "navidad_zlfn": 3 * border,
        "navidad_domingo_smg": general * Fraction(13, 4), "navidad_mas_dos_horas_smg": 3 * general + 2 * 2 * general / 8,
        "multa_1002_min": 50 * uma, "multa_1002_max": 5000 * uma, "multa_1002_min_10": 500 * uma, "tope_30_uma": cap,
        "aguinaldo_smg": 15 * general, "aguinaldo_zlfn": 15 * border, "excedente_smg": 15 * general - cap, "excedente_zlfn": 15 * border - cap,
        "gravado_smg_mas_un_peso": 15 * (general + 1) - cap, "retencion_smg_mas_un_peso": rate * (15 * (general + 1) - cap),
        "perdida_neta_un_peso": net(general) - net(general + 1), "salario_recupera_neto": recovered,
        "pirotecnia_min": 2 * uma, "pirotecnia_max": 100 * uma, "tala_min": 100 * uma, "tala_max": 3000 * uma}
    calculated_2027 = {
        "aguinaldo_smg": 15 * general_2027, "aguinaldo_zlfn": 15 * border_2027, "excedente_smg": 15 * general_2027 - cap,
        "excedente_zlfn": 15 * border_2027 - cap, "uma_necesaria": general_2027 / 2}
    for expected, amounts in ((calculated, audit["amounts_2026_mxn"]), (calculated_2027, audit["amounts_january_2027_mxn"])):
        assert expected.keys() == amounts.keys()
        for key, amount in expected.items():
            assert Fraction(amounts[key]) == Fraction(round(amount * 100), 100), (key, amount)
            shown = f"${Fraction(amounts[key]).__float__():,.2f}"
            # Two results of 2027 are stated only as numbers in the theorem.
            assert shown in src or str(round(amount * 100)) in src, (key, shown)
    assert [y for y in range(2026, 2039) if date(y, 12, 25).weekday() == 6] == [2033]
    assert [date(2026, 12, d).weekday() for d in (24, 25, 28)] == [3, 4, 0]
    # Articles and editions; six lists; 3 pay rules, 2 hour limits, 3 bonus rules, 4 fines, Art. 994, kilograms; mentions; amounts.
    cover(module, "deterministic_extraction", len(audit["articles"]) + 6 + 14 + len(mentions) + len(calculated) + len(calculated_2027),
          source, "reviews/liquidacion_laboral/sources_manifest.json", "data/units.csv")

    # 5. The manifest of the case lists the theorems of the module.
    manifest = json.loads((ROOT / "reviews/cases/navidad_mexicana_2026.json").read_text("utf8"))["lean_verification"]
    names = theorems(ROOT / "Cases/NavidadMexicana.lean")
    assert manifest["theorems"] == names and manifest["theorems_count"] == len(names) == 18

    # 6. Against the corpus, where it is available.
    mode = "hash only, CI stdlib-only mode"
    tables = ROOT.parent / "mx-law-compiler" / "build" / "tables"
    if (tables / "unit_texts.parquet").exists():
        try:
            import polars as pl
            bodies = {(r[0], r[1]): r[2] for r in pl.read_parquet(tables / "unit_texts.parquet").select("law_id", "unit_id", "body_text").iter_rows()}
            for a in audit["articles"]:
                assert bodies[a["law_id"], a["unit_id"]] == a["text"], a["compiler_urn"]
            hits = {k for k, body in bodies.items() if re.search(r"\bnavid(?:ad|eñ)", body, re.I)}
            assert hits == {(m["law_id"], m["unit_id"]) for m in mentions}
            mode = "verbatim parquet"
        except ImportError:
            pass
    print(f"[evidence parity] Navidad: {len(audit['articles'])} pinned articles and {len(audit['quotes'])} quotes ({mode}), 6 lists of days, "
          f"{len(ranges)} fines, {len(calculated) + len(calculated_2027)} amounts and {len(names)} theorems verified.")


def check_rmf_2027() -> None:
    """Check verbatim lines, rendered Radar units and both citation projections."""
    path = "reviews/cases/rmf_2027_audit.json"
    case = json.loads((ROOT / path).read_text("utf8"))
    module = "Cases.Rmf2027Audit"
    lean = ROOT / "Cases/Rmf2027Audit.lean"
    manifest = case["lean_verification"]
    names = theorems(lean)
    assert manifest["module"] == module and names == manifest["theorems"]
    assert len(names) == manifest["theorems_count"]
    audit = (ROOT / manifest["audit_file"]).read_text("utf8")
    assert f"import {module}\n" in audit
    assert re.findall(r"^#print axioms (Cases\.Rmf2027Audit\.\w+)$", audit, re.M) == names
    basis = case["theorem_basis"]
    assert {module + "." + n for n in basis} == set(names)
    findings = case["findings"]
    assert [f["rank"] for f in findings] == list(range(1, len(findings) + 1))
    assert {n for f in findings for n in f["theorems"]} == set(basis) - {"coexistence"}
    assert len(findings) == 15
    for f in findings:
        documentary = f["rank"] in (7, 8, 11)
        expected = ("sha256_textual_comparison" if documentary else
                    "structural_citation_check" if f["rank"] in (14, 15) else
                    "substantive_lean_theorem")
        assert f["verification_type"] == expected and bool(f["theorems"]) != documentary
        assert f["context"] and f["excerpts"]
        for n in f["theorems"]:
            assert set(f["context"] + f["excerpts"]) <= set(basis[n]), n

    def digest(s: str) -> str:
        return hashlib.sha256(s.encode("utf8")).hexdigest()

    with (ROOT / "data/laws.csv").open(encoding="utf8") as fh:
        editions = {r["law_id"]: r["edition_published_at"] for r in csv.DictReader(fh)}
    sources = case["sources"]
    lines = {}
    for key, source in sources.items():
        if key in ("rmf", "lif", "reform"):
            assert source["path"] == f"reviews/dof_2026_12/nota_{source['dof_code']}.txt"
            raw = (ROOT / source["path"]).read_bytes()
            assert hashlib.sha256(raw).hexdigest() == source["text_sha256"], key
            lines[key] = raw.decode("utf8").splitlines()
        else:
            assert source["edition"] == editions[source["law_id"]], key
            body = source["marked_text"]
            assert digest(body) == source["marked_text_sha256"], key
            lines[key] = body.splitlines()

    # The decree is an external extraction. Independently compare its three
    # quotations with the rendered article and Radar's transition record.
    reform = sources["lisr_113-e"]
    assert reform["reform_event"]["effective_date"] == "2027-01-01"
    quotes = {q["id"]: q for q in case["quotes"]}
    assert len(quotes) == len(case["quotes"])
    cited = {k for f in findings for k in f["context"] + f["excerpts"]}
    assert set(quotes) == cited | set(basis["coexistence"])
    assert sources["reform"]["dof_code"] == "5803758"
    assert {q["line"] for q in quotes.values() if q["source"] == "reform"} == {162, 183, 680}
    for key, q in quotes.items():
        value = q["text"]
        assert value and digest(value) == q["sha256"], key
        text = lines[q["source"]]
        first, last = q["line"], q["end_line"]
        assert 1 <= first <= last <= len(text)
        assert value in "\n".join(text[first - 1:last]), key
        if q["source"] == "reform":
            assert first == last and value == text[first - 1], key
            if q["line"] == 680:
                assert value == "Único. " + reform["reform_event"]["quote"]
            else:
                assert value.removeprefix("Artículo 113-E. ") in lines["lisr_113-e"], key
    pinned = [sources[k]["path"] for k in ("rmf", "lif", "reform")]
    cover(module, "verbatim_hash", len(quotes), path, *pinned, "data/laws.csv")

    with (ROOT / "data/units.csv").open(encoding="utf8") as fh:
        units = {(r["law_id"], r["article_key"]): r["is_repealed"] == "true"
                 for r in csv.DictReader(fh) if r["law_id"] in {"lisr", "cff"} and r["unit_kind"] == "article"}
    src = lean.read_text("utf8")
    def quote(key: str) -> str:
        q = quotes[key]
        assert key.startswith(q["source"].replace("-", "_") + "_")
        return q["text"]

    def declaration(kind: str, name: str) -> str:
        return re.search(rf"^{kind} {name}\b.*?(?=\n\S|\Z)", src, re.M | re.S)[0].rstrip()

    # Match the parameters at their use sites, excluding unrelated declarations.
    words = {"seis": 6, "un millón": 1_000_000}
    rule37 = quote("rmf_7046_7048")
    months = words[re.search(r"los (\w+) meses anteriores", rule37)[1]]
    count = int(re.search(r"hasta en (\d+) parcialidades", rule37)[1])
    window = declaration("def", "rule37")
    assert f"p.month - due ≤ {months})" in window
    assert window.endswith(f"count ≤ {count}")
    limit = re.search(r"\$([\d',]+)\.00", quote("rmf_3006_3008"))[1]
    pesos = int(re.sub(r"\D", "", limit))
    assert f"priorPesos ≤ {pesos})" in declaration("def", "uploadRelief")
    plan = quote("rmf_9621_9623")
    installments = words[re.search(r"hasta en (\w+) parcialidades", plan)[1]]
    assert f"n ≤ {installments} then" in declaration("def", "rule929")
    days = re.search(r"(\d+) días naturales siguientes a la fecha en que se ponga", quote("lif_1078_1082"))[1]
    assert f"∧ {days} < monthLen m)" in declaration("theorem", "rmf_9_2_9_first_deadline")
    cap_day = re.search(r"(\d+) de noviembre de 2027", plan)[1]
    assert f"m + n < 11 ∨ (m + n = 11 ∧ day ≤ {cap_day})" in declaration("def", "byNovember")
    cover(module, "deterministic_extraction", 6, path)

    table = quote("rmf_2664_2678")
    rows = re.findall(r"^De (\d+) a (\d+)\n(\d+)$", table, re.M)
    above, last_days = re.search(r"^Más de (\d+)\n(\d+)$", table, re.M).groups()
    assert len(rows) == 4 and above == rows[-1][1]
    lower = 1
    branches = "if n = 0 then 0 else "
    for low, high, allowance in rows:
        assert int(low) == lower
        lower = int(high) + 1
        branches += f"if n ≤ {high} then {allowance} else "
    assert " ".join(declaration("def", "payrollDays").split()).endswith(":= " + branches + last_days)
    cover(module, "deterministic_extraction", len(rows) + 1, path)

    cap = words[re.search(r"excedan de (.+?) de pesos", quote("lif_852"))[1]]
    assert "no excedan de un millón de pesos" in quote("lisr_113_e_20_21")
    assert declaration("def", "agroCap") == f"def agroCap := {cap:_}"
    rate = re.search(r"retención del (\d+)\.(\d{2})%", quote("rmf_6990"))
    assert f"tasa del {rate[1]}.{rate[2]}%" in quote("lisr_113_j_1")
    bps = 100 * int(rate[1]) + int(rate[2])
    assert declaration("def", "withholding").endswith(f" * {bps}, 10_000)")
    cover(module, "deterministic_extraction", 2, path)

    donor = re.search(r"artículos ([\d, y]+) de la Ley", lines["rmf"][17698 - 1])[1]
    numbers = [int(x) for x in re.findall(r"\d+", donor)]
    repealed = [x for x in numbers if units["lisr", str(x)]]
    assert f"def donorRefs := {numbers}" in src and f"def repealedDonorRefs := {repealed}" in src
    footer = lines["rmf"][5736 - 1].split(", RMF ")[0]
    assert footer.startswith("LISR 27, ")
    keys = [x.lower().replace(" ", "-") for x in footer.split(", ")[1:]]
    assert "def disputed := " + json.dumps(keys) in src
    projected = [(law, k) for law in ("cff", "lisr") for k in keys
                 if (law, k) in units and not units[law, k]]
    assert ("lisr", "27") in units
    assert projected + [("lisr", "27")] == re.findall(r'\(\.(cff|lisr), "([^"]+)"\)', src)
    assert all(("lisr", k) not in units for k in keys)
    cover(module, "deterministic_extraction", 4, path, "data/units.csv")
    print(f"[evidence parity] RMF 2027: {len(quotes)} quotes, {len(findings)} comparisons, {len(names)} theorems.")


def check_corpus_anchors() -> None:
    """Laws that a module imports from the corpus, and the editions it states for them."""
    with (ROOT / "data/laws.csv").open(encoding="utf8", newline="") as fh:
        editions = {"L_" + re.sub(r"[^A-Za-z0-9]", "_", r["law_id"]): r["edition_published_at"] for r in csv.DictReader(fh)}
    laws = stated = 0
    for module, path in hand_written_modules(ROOT).items():
        src = path.read_text("utf8")
        imported = re.findall(r"^import MxLaw\.Gen\.(L_\w+)$", src, re.M)
        claims = re.findall(r'MxLaw\.Gen\.(L_\w+)\.law\.edition = "([^"]*)"', src)
        for name in imported:
            assert name in editions and (ROOT / f"MxLaw/Gen/{name}.lean").exists(), (module, name)
        for name, edition in claims:
            assert editions[name] == edition, (module, name, edition)
        if imported:
            cover(module, "deterministic_extraction", len(imported) + len(claims), "data/laws.csv")
        laws += len(imported)
        stated += len(claims)
    print(f"[evidence parity] Corpus anchors: {laws} imports of pinned laws and {stated} stated editions match data/laws.csv.")


# Older review files that do not state the commit of the corpus they used. The list can only shrink:
# a new file without base_commit is an error.
WITHOUT_BASE_COMMIT = {
    "reviews/cases/jornada_laboral_2027.json", "reviews/cases/ley_agraria_pueblos_afromexicanos.json",
    "reviews/cases/liquidacion_laboral.json", "reviews/dof_2026_12/sources_manifest.json",
    "reviews/duplicate_keys_audit.json", "reviews/iniciativas/ley_general_ia_2026_12_10.json",
    "reviews/iniciativas/ley_general_ia_2026_12_10_eu_comparison.json",
    "reviews/iniciativas/ley_general_ia_2026_12_10_stress_test.json",
    "reviews/iniciativas/reforma_sgmm_2026_12_10.json", "reviews/liquidacion_laboral/sources_manifest.json",
    "reviews/official_verifications.json", "reviews/relative_range_verifications.json",
    "reviews/salario_minimo_260_leyes.json", "reviews/zombie_laws_audit.json",
}
COVERAGE_PATH = ROOT / "reviews/evidence_coverage.json"


def coverage_manifest() -> dict:
    data_base = json.loads((ROOT / "data/provenance.json").read_text("utf8"))["base_commit"]
    modules = hand_written_modules(ROOT)
    assert set(COVERAGE) <= set(modules), set(COVERAGE) - set(modules)
    bundles = []
    for path in sorted((ROOT / "reviews").rglob("*.json")):
        name = str(path.relative_to(ROOT))
        if path == COVERAGE_PATH:
            continue
        content = json.loads(path.read_text("utf8"))
        base = content.get("base_commit")
        assert (base is None) == (name in WITHOUT_BASE_COMMIT), f"{name}: base_commit {base}"
        assert base is None or re.fullmatch(r"[0-9a-f]{40}", base), f"{name}: {base}"
        bundles.append({"path": name, "sha256": hashlib.sha256(path.read_bytes()).hexdigest(), "base_commit": base})
    base_of = {b["path"]: b["base_commit"] for b in bundles} | {"data/laws.csv": data_base, "data/units.csv": data_base}
    rows = []
    for module, path in modules.items():
        counts = {tier: COVERAGE[module][tier] for tier in TIERS if COVERAGE[module][tier]}
        files = sorted(EVIDENCE[module])
        assert not (counts and module in WITHOUT_RULES), module
        rows.append({
            "lean_module": module,
            "explicit_theorems": len(theorems(path)),
            "assurance_tier": "not_applicable" if module in WITHOUT_RULES else next(iter(counts), "human_classification"),
            "check_count": sum(counts.values()),
            "checks_by_tier": counts,
            "evidence": [{"path": f, "base_commit": base_of.get(f)} for f in files],
        })
    by_tier = Counter(r["assurance_tier"] for r in rows)
    return {
        "schema_version": 1,
        "description": "What ties each hand-written Lean module to its sources. Written by tools/check_evidence_parity.py --write-coverage and compared with a new computation in CI. The tier describes the evidence, not the quality of the legal reading.",
        "tiers": TIERS | {"not_applicable": "The module states no rule of any instrument."},
        "corpus_base_commit": data_base,
        "totals": {
            "modules": len(rows), "explicit_theorems": sum(r["explicit_theorems"] for r in rows),
            "checks": sum(r["check_count"] for r in rows), "modules_by_tier": {t: by_tier[t] for t in [*TIERS, "not_applicable"]},
            "evidence_files": len(bundles), "evidence_files_without_base_commit": len(WITHOUT_BASE_COMMIT)},
        "modules": rows,
        "evidence_files": bundles,
    }


parser = argparse.ArgumentParser(description="Evidence-to-Lean parity checks.")
parser.add_argument("--write-coverage", action="store_true", help="write reviews/evidence_coverage.json")
options = parser.parse_args()

check_scjn_parity()
check_reglamentos_parity()
check_scorecard_invariants()
check_carbon_tax_parity()
check_carbon_optimization_parity()
check_sgmm_reform_parity()
check_calendario_2027_parity()
check_dof_december_2026_parity()
check_apologia_delito_33_parity()
check_kernel_parity()
check_parameter_parity()
check_navidad_parity()
check_rmf_2027()
check_corpus_anchors()

manifest = coverage_manifest()
rendered = json.dumps(manifest, ensure_ascii=False, indent=1) + "\n"
if options.write_coverage:
    COVERAGE_PATH.write_text(rendered, "utf8")
if not COVERAGE_PATH.exists() or COVERAGE_PATH.read_text("utf8") != rendered:
    raise SystemExit("reviews/evidence_coverage.json is missing or out of date: run tools/check_evidence_parity.py --write-coverage and review the diff")
t = manifest["totals"]
print(f"[evidence coverage] {t['modules']} modules, {t['checks']} checks, by tier: " + ", ".join(f"{k} {v}" for k, v in t["modules_by_tier"].items()) + ".")
print("Evidence-to-Lean parity passed cleanly.")
