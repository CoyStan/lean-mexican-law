# Joins AI reviewer verdicts to the current fault list, by reference, and writes one review CSV per
# fault kind. A verdict is kept only if its evidence quote occurs in the context the reviewer saw,
# so a reviewer cannot cite text that is not there. The `status` column of faults/ stays `unverified`.
# Rows with no verdict (new since the review) say `not_reviewed`.
# Usage: python3 tools/merge_ai_review.py   (standard library only; deterministic)
import csv
import json
import re
from pathlib import Path

root = Path(__file__).resolve().parent.parent
kinds = {
    "unresolved": {"parser_error", "cites_other_law", "cites_other_unit", "possible_drafting_error", "unclear"},
    "repealed_targets": {"parser_error", "cites_other_law", "historical_or_repealed_context", "stale_reference", "unclear"},
}


def squash(text):
    return re.sub(r"\s+", " ", re.sub(r"[\[\]…\"“”«»]", " ", text)).strip().lower()


def match_key(row):
    return "|".join([row["law_id"], row["unit_id"], row["span_start"], row["target_law_id"], row["cited_key"]])


summary = {}
for kind, categories in kinds.items():
    verdict_path = root / "reviews" / f"ai_verdicts_{kind}.jsonl"
    if not verdict_path.exists():
        continue
    verdicts = {}
    for line in verdict_path.read_text("utf8").splitlines():
        v = json.loads(line)
        # The same number cited twice in one span («101 Bis 4 y 101 Bis 12» before key extension)
        # shares a key; such duplicates must agree, and the first is kept.
        if v["match_key"] in verdicts:
            assert verdicts[v["match_key"]]["category"] == v["category"], v["match_key"]
            continue
        verdicts[v["match_key"]] = v
    with (root / "faults" / f"{kind}.csv").open(encoding="utf8", newline="") as handle:
        faults = list(csv.DictReader(handle))
    rows, counts = [], {}
    for fault in faults:
        v = verdicts.get(match_key(fault))
        problem = None
        if v is None:
            problem = "not_reviewed"
        elif v["category"] not in categories:
            problem = f"bad category {v['category']!r}"
        elif v["confidence"] not in {"high", "medium", "low"}:
            problem = f"bad confidence {v['confidence']!r}"
        elif not v.get("evidence") or squash(v["evidence"]) not in squash(v["context"]):
            problem = "evidence not found in context"
        ok = problem is None
        rows.append({
            "ref_key": fault["ref_key"], "law_id": fault["law_id"], "unit_id": fault["unit_id"],
            "target_law_id": fault["target_law_id"], "cited_key": fault["cited_key"], "matched_text": fault["matched_text"],
            "status": fault["status"],
            "ai_review_category": v["category"] if ok else "",
            "ai_review_cited_instrument": (v.get("cited_instrument") or "") if ok else "",
            "ai_review_evidence": v["evidence"] if ok else "",
            "ai_review_reason": v["reason"] if ok else "",
            "ai_review_confidence": v["confidence"] if ok else "",
            "ai_review_rejected": problem or "",
            "ai_review_model": v["model"] if v else "", "ai_review_date": v["date"] if v else "",
            "ai_review_prompt": v["prompt"] if v else "",
        })
        label = rows[-1]["ai_review_category"] or rows[-1]["ai_review_rejected"]
        counts[label] = counts.get(label, 0) + 1
    with (root / "reviews" / f"ai_review_{kind}.csv").open("w", encoding="utf8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=list(rows[0]), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)
    summary[kind] = {"rows": len(rows), "by_category": dict(sorted(counts.items()))}
print(json.dumps(summary, ensure_ascii=False))
