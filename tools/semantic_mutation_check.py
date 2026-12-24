#!/usr/bin/env python3
"""Semantic mutation testing: wrong law must be noticed.

Each mutation changes one threshold, cap, rounding rule, date or exception in a copy of the repository
and rebuilds it. The result is one of four:

- killed_by_proof: the changed definition is valid Lean and some theorem no longer holds.
- killed_by_benchmark: every proof holds and a case of benchmarks/worked_cases.json gives another value.
- survived: nothing noticed. This is a hole in the theorems and in the cases.
- invalid_mutant: the change is not valid Lean, or it does not apply. It says nothing about the tests.

A mutant killed by a proof has no binary, so it is unknown whether the benchmark would also notice it.
The list is chosen by hand. A kill rate of 100% speaks of these mutations and not of all possible errors.

Usage:
  python3 tools/semantic_mutation_check.py            all mutations; writes benchmarks/mutation_report.json
  python3 tools/semantic_mutation_check.py --smoke    the few marked for CI; writes nothing
  python3 tools/semantic_mutation_check.py --only ID [ID ...]
"""
import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from lean_source import declarations, hand_written_modules, strip_lean_comments_and_strings

REPORT = ROOT / "benchmarks" / "mutation_report.json"
OUTCOMES = ["killed_by_proof", "killed_by_benchmark", "survived", "invalid_mutant"]
ISR, WEEK, SEVERANCE = "MxLaw/IsrTarifas.lean", "MxLaw/Jornada2027.lean", "Cases/LiquidacionLaboral.lean"
APOLOGIA, INSURANCE = "MxLaw/ApologiaDelito33.lean", "MxLaw/Sgmm2026.lean"

# id, kind, file, text, replacement, times the text occurs (all of them are replaced), in smoke mode
MUTATIONS = [
    ("isr-subsidy-limit", "threshold", ISR, "def subsidyLimit2026 : Centavos := 1149266", "def subsidyLimit2026 : Centavos := 1149267", 1, True),
    ("isr-subsidy-amount", "amount", ISR, "def flatSubsidy2026 : Centavos := 53565", "def flatSubsidy2026 : Centavos := 53656", 1, False),
    ("isr-round-half-up", "rounding", ISR, "  grossIsrScaled g / 10000\n", "  (grossIsrScaled g + 5000) / 10000\n", 1, False),
    ("isr-rate-digits-swapped", "rate", ISR, "fixedFee := 185684,   rateBps := 2136", "fixedFee := 185684,   rateBps := 2163", 1, False),
    ("isr-top-rate", "rate", ISR, "fixedFee := 13348854, rateBps := 3500", "fixedFee := 13348854, rateBps := 3600", 1, False),
    ("week-ordinary-2028", "threshold", WEEK, "| .y2028 => 88 -- 44 h", "| .y2028 => 92 -- 44 h", 1, False),
    ("week-overtime-2029", "threshold", WEEK, "| .y2029 => 22 -- 11 h", "| .y2029 => 20 -- 11 h", 1, False),
    ("week-mixed-shift", "threshold", WEEK, "| .mixta    => 15 -- 7.5 h", "| .mixta    => 16 -- 7.5 h", 1, True),
    ("week-overtime-days", "cap", WEEK, "def art66MaxDays : Nat := 4", "def art66MaxDays : Nat := 5", 1, False),
    ("week-triple-band", "cap", WEEK, "def art68WeeklyBand : HalfHours := 8", "def art68WeeklyBand : HalfHours := 10", 1, False),
    ("week-constitutional-ceiling", "cap", WEEK, "def cpeumOvertimeCeiling : HalfHours := 24", "def cpeumOvertimeCeiling : HalfHours := 28", 1, False),
    ("severance-fifteen-years-inclusive", "threshold", SEVERANCE, "if aniosCompletos < 15 then 0", "if aniosCompletos ≤ 15 then 0", 2, False),
    ("severance-prima-cap", "cap", SEVERANCE, "salarioDiario (smgZonaCon p z)) (2 * smgZonaCon p z)", "salarioDiario (smgZonaCon p z)) (3 * smgZonaCon p z)", 1, False),
    ("severance-rounding", "rounding", SEVERANCE, "if den = 0 then 0 else (num + den / 2) / den", "if den = 0 then 0 else num / den", 1, False),
    ("severance-six-months-inclusive", "threshold", SEVERANCE, "(meses == 6 && dRem > 0)", "(meses == 6)", 1, False),
    ("severance-month-end-days", "date", SEVERANCE, "(prevDays - min ingreso.day prevDays)", "prevDays - ingreso.day", 1, False),
    ("severance-no-clamping", "date", SEVERANCE, "day := min f.day maxDay }", "day := f.day }", 1, False),
    ("severance-vacation-steps", "threshold", SEVERANCE, "else 22 + 2 * ((anios - 6) / 5)", "else 22 + 2 * ((anios - 5) / 5)", 1, False),
    ("severance-minimum-wage-2027", "amount", SEVERANCE, "abbrev smgGeneral2027 : Centavos := 34812", "abbrev smgGeneral2027 : Centavos := 34182", 1, False),
    ("severance-uma-days-exempt", "cap", SEVERANCE, "min primaVacacional (15 * p.umaDaily)", "min primaVacacional (30 * p.umaDaily)", 1, False),
    ("apologia-morelos-exemption-guard", "exception", APOLOGIA, "if (a.hasCriticalPurpose || a.isJournalism) && !incites a then .exempt", "if a.hasCriticalPurpose || a.isJournalism then .exempt", 1, False),
    ("apologia-jalisco-ruling", "exception", APOLOGIA, "punishesUndefinedVicio := true, vicioStruckByScjn := true,", "punishesUndefinedVicio := true,", 1, False),
    ("apologia-private-speech", "exception", APOLOGIA, "(a.isPublic || r.coversPrivateSpeech)", "a.isPublic", 1, False),
    ("apologia-sinaloa-penalty", "amount", APOLOGIA, "penalty := .prison (months 3) (years 2)", "penalty := .prison (months 3) (years 3)", 1, False),
    ("apologia-yucatan-penalty", "amount", APOLOGIA, "penalty := .prison (years 1) (years 4)", "penalty := .prison (years 1) (years 5)", 1, False),
    ("insurance-septimo-date", "date", INSURANCE, "def septimoStart : Nat := publicationDay + 180", "def septimoStart : Nat := publicationDay + 181", 1, False),
    ("kernel-effective-day", "date", "MxLaw/Kernel/Bitemporal.lean", "decide (a.effectiveOn ≤ q.effectiveOn) && decide", "decide (a.effectiveOn < q.effectiveOn) && decide", 1, False),
    ("kernel-unknown-as-absent", "exception", "MxLaw/Kernel/Bitemporal.lean", "        | .unknown => .undetermined\n", "        | .unknown => .awaitingTrigger\n", 1, False),
    ("kernel-posterior-inverted", "priority", "MxLaw/Kernel/Defeasible.lean", "| some m, some n => decide (n < m)", "| some m, some n => decide (m < n)", 1, False),
    ("kernel-state-over-federal", "priority", "MxLaw/Kernel/Defeasible.lean", "  | .codigoEstatal, .reglamentoEstatal => true\n", "  | .codigoEstatal, .reglamentoEstatal => true\n  | .codigoEstatal, .leyFederal => true\n", 1, False),
    ("calc-dead-zone-flag", "threshold", "MxLaw/Calc/Isr.lean", "gross ≤ breakEvenMinus1)", "gross < breakEvenMinus1)", 1, False),
    ("calc-parameters-after-january", "date", "MxLaw/Calc/Liquidacion.lean", "k ≤ 20270131 then", "k ≤ 20270228 then", 1, True),
    ("calc-parameters-in-january", "date", "MxLaw/Calc/Liquidacion.lean", "if 20260201 ≤ k", "if 20260101 ≤ k", 1, False),
    ("calc-service-before-1970", "date", "MxLaw/Calc/Liquidacion.lean", "fechaKey hire < 19700501", "fechaKey hire < 19700430", 1, False),
    ("calc-january-subsidy", "exception", "MxLaw/Calc/Isr.lean", "if month == some 1 then", "if month == some 0 then", 1, False),
    ("calc-missing-range-hidden", "exception", "MxLaw/Calc/Apologia.lean", "(if rangeMissing then .thirdOfPraisedCrime else p)", "p", 1, False),
]
LAKE_ERROR = re.compile(r"^error: (\S+\.lean):(\d+):\d+: (.*)", re.M)


def check_list():
    """Every mutation applies to the present sources. Fast, and run by the unit tests."""
    assert len({m[0] for m in MUTATIONS}) == len(MUTATIONS) >= 12
    for name, _, file, text, replacement, times, _ in MUTATIONS:
        assert text != replacement, name
        found = (ROOT / file).read_text("utf8").count(text)
        assert found == times, f"{name}: the text occurs {found} times in {file}, expected {times}"


def build(copy):
    targets = [*hand_written_modules(copy), "mxlaw-calc"]
    return subprocess.run([os.environ.get("LAKE", "lake"), "build", *targets], cwd=copy, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)


def benchmark(copy):
    return subprocess.run([sys.executable, "tools/run_case_benchmark.py", "--quiet"], cwd=copy, capture_output=True, text=True)


def enclosing(source, line):
    """Declaration that an error at `line` belongs to. Lean reports some errors at the start of the
    documentation comment, which belongs to the declaration that follows."""
    found = declarations(source)
    in_comment = not strip_lean_comments_and_strings(source).split("\n")[line - 1].strip()
    after = [d for d in found if d[2] > line]
    before = [d for d in found if d[2] <= line]
    kind, name, _ = after[0] if in_comment and after else before[-1] if before else ("nothing", "", 0)
    return kind, name


def classify_build_failure(copy, log):
    """A failure inside a theorem is a proof that noticed. Anywhere else the mutant is not valid."""
    errors = LAKE_ERROR.findall(log)
    if not errors:
        return "invalid_mutant", log.strip().splitlines()[-1]
    broken = []
    for file, line, message in errors:
        kind, name = enclosing((copy / file).read_text("utf8"), int(line))
        if kind not in ("theorem", "lemma", "example"):
            return "invalid_mutant", f"{kind} {name}: {message}"
        if name not in broken:
            broken.append(name)
    return "killed_by_proof", broken


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--smoke", action="store_true")
    group.add_argument("--only", nargs="+", metavar="ID")
    options = parser.parse_args()
    check_list()
    chosen = [m for m in MUTATIONS if (m[6] if options.smoke else not options.only or m[0] in options.only)]
    assert chosen and (not options.only or len(chosen) == len(options.only)), "unknown mutation id"

    results = []
    with tempfile.TemporaryDirectory(prefix="mxlaw-mutants-") as tmp:
        copy = Path(tmp) / "repo"
        shutil.copytree(ROOT, copy, ignore=shutil.ignore_patterns(".git", "comparative", "site", "docs", "__pycache__"))
        control = build(copy)
        assert control.returncode == 0, f"the unchanged copy does not build:\n{control.stdout[-3000:]}"
        control = benchmark(copy)
        assert control.returncode == 0, f"the unchanged copy fails the benchmark:\n{control.stdout[-3000:]}"
        for name, kind, file, text, replacement, _, _ in chosen:
            started = time.monotonic()
            path = copy / file
            original = path.read_text("utf8")
            path.write_text(original.replace(text, replacement), "utf8")
            run = build(copy)
            if run.returncode != 0:
                outcome, evidence = classify_build_failure(copy, run.stdout)
            else:
                run = benchmark(copy)
                failed = re.findall(r"^FAIL (\S+)", run.stdout, re.M)
                assert (run.returncode != 0) == bool(failed), run.stdout + run.stderr
                outcome, evidence = ("killed_by_benchmark", failed) if failed else ("survived", [])
            path.write_text(original, "utf8")
            results.append({"id": name, "kind": kind, "file": file, "outcome": outcome, "noticed_by": evidence})
            shown = evidence if isinstance(evidence, str) else ", ".join(evidence[:3]) + (f" and {len(evidence) - 3} more" if len(evidence) > 3 else "")
            print(f"{outcome:20} {name} ({time.monotonic() - started:.0f} s): {shown}", flush=True)

    totals = Counter(r["outcome"] for r in results)
    print(f"[mutation check] {len(results)} mutations: " + ", ".join(f"{totals[o]} {o}" for o in OUTCOMES) + ".")
    if not options.smoke and not options.only:
        document = {
            "schema_version": 1,
            "description": "Last full run of tools/semantic_mutation_check.py. `noticed_by` names the theorems that failed or the cases with another value.",
            "totals": {"mutations": len(results), **{o: totals[o] for o in OUTCOMES}},
            "mutations": results,
        }
        REPORT.write_text(json.dumps(document, ensure_ascii=False, indent=1) + "\n", "utf8")
    raise SystemExit(1 if totals["survived"] or totals["invalid_mutant"] else 0)


if __name__ == "__main__":
    main()
