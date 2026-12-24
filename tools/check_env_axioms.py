#!/usr/bin/env python3
"""Axioms of every declaration of the hand-written modules, with no list to keep up to date.

The modules come from the files on disk, so a new file cannot be left out. `lake exe audit-env`
(tools/AuditEnv.lean) checks every constant of those modules against propext, Classical.choice and
Quot.sound. This script then compares the theorems found in the compiled environment with the
`theorem` declarations of the sources. A theorem written in a file and absent from the environment
is an error.

Usage: python3 tools/check_env_axioms.py [--comparative]
`--comparative` audits comparative/eu_mx_ai_act, which is another Lake package.
"""
import argparse
import json
import os
import subprocess
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from lean_source import hand_written_modules, theorems

parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
parser.add_argument("--comparative", action="store_true")
options = parser.parse_args()
lake = os.environ.get("LAKE", "lake")

if options.comparative:
    package = ROOT / "comparative" / "eu_mx_ai_act"
    files = [package / "EuMxAiCompare.lean", *package.glob("EuMxAiCompare/**/*.lean")]
    modules = {".".join(p.relative_to(package).with_suffix("").parts): p for p in sorted(files)}
    command = [lake, "env", "lean", "--run", str(ROOT / "tools" / "AuditEnv.lean")]
else:
    package = ROOT
    modules = hand_written_modules(ROOT)
    subprocess.run([lake, "build", *modules], cwd=package, check=True, stdout=subprocess.DEVNULL)
    command = [lake, "exe", "audit-env"]
assert modules, "no modules found"

run = subprocess.run([*command, *modules], cwd=package, stdout=subprocess.PIPE, text=True)
report = json.loads(run.stdout)
if report["violations"]:
    for v in report["violations"]:
        print(f"{v['module']}: {v['name']} depends on {v['axioms']}", file=sys.stderr)
    raise SystemExit(f"{len(report['violations'])} declarations depend on axioms that are not allowed")
assert run.returncode == 0, run.returncode
assert report["modules"] == len(modules), (report["modules"], len(modules))
assert set(report["allowed_axioms"]) == {"propext", "Classical.choice", "Quot.sound"}

compiled = {}
for t in report["theorems"]:
    compiled.setdefault(t["module"], {})[t["name"]] = t["axioms"]
written = {(m, name) for m, path in modules.items() for name in theorems(path)}
missing = sorted((m, name) for m, name in written if name not in compiled.get(m, {}))
if missing:
    raise SystemExit(f"theorems in the source that the environment does not have: {missing}")

by_track = Counter(m.split(".")[0] for m, _ in written)
no_axioms = sum(1 for m, name in written if not compiled[m][name])
print(
    f"[environment audit] {len(written)} of {len(written)} explicit theorems in {len(modules)} modules "
    f"({', '.join(f'{k} {v}' for k, v in sorted(by_track.items()))}), {no_axioms} without axioms; "
    f"{report['theorem_constants']} theorem constants and {report['other_constants']} other constants, "
    f"all within propext, Classical.choice and Quot.sound."
)
