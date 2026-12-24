#!/usr/bin/env python3
"""Runs benchmarks/worked_cases.json against the compiled `mxlaw-calc`.

Every case must run and match. A missing binary, a repeated id, a case without expectations or fewer
cases than `minimum_cases` is an error, so the benchmark cannot pass by running less.

Usage: python3 tools/run_case_benchmark.py [--binary PATH] [--quiet]
Build the binary first: lake build mxlaw-calc
"""
import argparse
import json
import subprocess
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CASES = ROOT / "benchmarks" / "worked_cases.json"
BINARY = ROOT / ".lake" / "build" / "bin" / "mxlaw-calc"
CALCULATORS = {"isr_payroll_2026", "jornada_2027", "liquidacion_laboral", "apologia_33"}
EXIT_CODES = {"ok": 0, "invalid_input": 2, "unsupported": 3}
MISSING = "<missing>"


def at(value, path):
    for key in path.split("."):
        if isinstance(value, list):
            value = value[int(key)] if int(key) < len(value) else MISSING
        elif isinstance(value, dict):
            value = value.get(key, MISSING)
        else:
            return MISSING
    return value


def problems(case, run):
    """Differences between a finished process and what the case expects."""
    expected, found = case["expect"], []
    report = json.loads(run.stdout)
    if report["status"] != expected["status"]:
        return [f"status {report['status']}, expected {expected['status']}: {report['unsupported_inputs']}"]
    if run.returncode != EXIT_CODES[expected["status"]]:
        found.append(f"exit code {run.returncode}")
    for path, value in expected.get("result", {}).items():
        got = at(report["result"], path)
        # True == 1 in Python, so the types are compared too.
        if type(got) is not type(value) or got != value:
            found.append(f"{path}: {got!r}, expected {value!r}")
    codes = {w["code"] for w in report["interpretive_warnings"]}
    found += [f"warning {c} is missing" for c in expected.get("warnings", []) if c not in codes]
    found += [f"warning {c} should not appear" for c in expected.get("no_warnings", []) if c in codes]
    issues = {(i["field"], i["kind"]) for i in report["unsupported_inputs"]}
    if issues != {(i["field"], i["kind"]) for i in expected.get("issues", [])}:
        found.append(f"issues {sorted(issues)}")
    if expected["status"] == "ok":
        if not (report["theorem_ids"] and report["edition_and_basis"]):
            found.append("no theorems or no basis")
    elif report["result"] is not None or report["theorem_ids"]:
        found.append("a rejected input has a result")
    return found


def load_cases():
    document = json.loads(CASES.read_text("utf8"))
    cases = document["cases"]
    ids = [c["id"] for c in cases]
    assert len(ids) == len(set(ids)), "repeated case id"
    assert len(cases) >= document["minimum_cases"] >= 60, len(cases)
    assert {c["calculator"] for c in cases} == CALCULATORS
    for c in cases:
        assert c["facts"] and c["derivation"], c["id"]
        assert c["expect"]["status"] in EXIT_CODES, c["id"]
        assert c["expect"].get("result") if c["expect"]["status"] == "ok" else c["expect"].get("issues"), c["id"]
    return cases


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--binary", type=Path, default=BINARY)
    parser.add_argument("--quiet", action="store_true", help="print only failures and totals")
    options = parser.parse_args()
    if not options.binary.exists():
        raise SystemExit(f"{options.binary} does not exist. Run: lake build mxlaw-calc")
    cases = load_cases()

    def execute(case):
        request = json.dumps({"calculator": case["calculator"], "input": case["input"]}, ensure_ascii=False)
        return problems(case, subprocess.run([options.binary], input=request, capture_output=True, text=True, timeout=60))

    with ThreadPoolExecutor(4) as pool:
        results = list(pool.map(execute, cases))
    failed = 0
    for case, found in zip(cases, results, strict=True):
        failed += bool(found)
        if found or not options.quiet:
            print(f"{'FAIL' if found else 'ok  '} {case['id']}" + "".join(f"\n       {f}" for f in found))
    by_calculator = Counter(c["calculator"] for c in cases)
    print(f"[case benchmark] {len(cases) - failed} of {len(cases)} cases passed, {failed} failed, 0 skipped ("
          + ", ".join(f"{k} {v}" for k, v in sorted(by_calculator.items())) + ").")
    raise SystemExit(1 if failed else 0)


if __name__ == "__main__":
    main()
