#!/usr/bin/env bash
# Trust-minimization audit for lean-mexican-law:
#   1. Rejects sorry, native_decide, custom axioms, @[extern, or implemented_by across MxLaw/,
#      MxLaw/Gen/, MxLaw.lean, Iniciativas/, Cases/, and comparative/eu_mx_ai_act/.
#   2. Verifies 1:1 parity between data/laws.csv, MxLaw/Gen/L_*.lean, and MxLaw.lean imports.
#   3. Runs `lake env lean Audit.lean` (plus AuditIniciativas.lean, AuditCases.lean and
#      AuditKernel.lean) and fails if any theorem rests on anything beyond Lean's three standard
#      axioms (propext, Classical.choice, Quot.sound).
#   4. Runs tools/check_env_axioms.py, which checks the same for every constant of every
#      hand-written module and compares the theorems found with those written in the source.
set -euo pipefail
cd "$(dirname "$0")/.."

LAKE="${LAKE:-lake}"

python3 - <<'PY'
import csv, re, sys
from pathlib import Path

sys.path.insert(0, "tools")
from lean_source import strip_lean_comments_and_strings

targets = (
    sorted(Path("MxLaw").rglob("*.lean"))
    + [Path("MxLaw.lean")]
    + sorted(Path("Iniciativas").glob("*.lean"))
    + sorted(Path("Cases").glob("*.lean"))
    + sorted(Path("comparative/eu_mx_ai_act").glob("*.lean"))
    + sorted(Path("comparative/eu_mx_ai_act/EuMxAiCompare").glob("*.lean"))
    + sorted(Path("tools").glob("*.lean"))
    + [Path("Audit.lean"), Path("AuditIniciativas.lean"), Path("AuditCases.lean"), Path("AuditKernel.lean")]
)

FORBIDDEN_RE = re.compile(
    r"\bsorry\b|\badmit\b|\bnative_decide\b|\baxiom\b|@\[\s*extern\b|\bimplemented_by\b"
)

bad = []
scanned = 0
for p in targets:
    scanned += 1
    code = strip_lean_comments_and_strings(p.read_text("utf8"))
    if FORBIDDEN_RE.search(code):
        bad.append(str(p))
if bad:
    raise SystemExit(f"Forbidden construct found in: {bad}")
print(f"[1/4] Static scan clean across {scanned} Lean files: zero sorry, admit, native_decide, custom axiom, @[extern, implemented_by.")

# Fail-closed 1:1 parity check between data/laws.csv, MxLaw/Gen/*.lean, and MxLaw.lean imports.
with (Path("data") / "laws.csv").open(encoding="utf8", newline="") as fh:
    expected_mods = {"L_" + re.sub(r"[^A-Za-z0-9]", "_", row["law_id"]) for row in csv.DictReader(fh)}
actual_gen = {p.stem for p in Path("MxLaw/Gen").glob("*.lean")}
if actual_gen != expected_mods:
    missing = sorted(expected_mods - actual_gen)[:5]
    extra = sorted(actual_gen - expected_mods)[:5]
    raise SystemExit(f"MxLaw/Gen mismatch vs data/laws.csv: missing={missing} extra={extra}")
root_imports = set(re.findall(r"^\s*import\s+MxLaw\.Gen\.(L_[A-Za-z0-9_]+)\s*$", Path("MxLaw.lean").read_text("utf8"), re.M))
if root_imports != expected_mods:
    missing = sorted(expected_mods - root_imports)[:5]
    extra = sorted(root_imports - expected_mods)[:5]
    raise SystemExit(f"MxLaw.lean import mismatch vs data/laws.csv: missing={missing} extra={extra}")
print(f"[2/4] Generated module parity verified: {len(expected_mods)} laws match MxLaw/Gen/*.lean and MxLaw.lean.")
PY

# Readable summaries: the axioms of the headline theorems, one per line.
audit_named() {
  local out extra
  out=$("$LAKE" env lean "$1")
  echo "$out"
  extra=$(echo "$out" | tr '\n' ' ' | grep -oE '\[[^]]*\]' | tr -d '[] ' | tr ',' '\n' | sort -u | grep -vE '^(propext|Classical\.choice|Quot\.sound|)$' || true)
  if [ -n "$extra" ]; then
    echo "Unexpected axioms detected in $1: $extra" >&2
    exit 1
  fi
}
for file in Audit.lean AuditIniciativas.lean AuditCases.lean AuditKernel.lean; do
  audit_named "$file"
done

python3 - <<'PY'
import json, re, sys
from pathlib import Path

declared = set()
for p in sorted(Path("Cases").glob("*.lean")):
    text = p.read_text("utf8")
    ns_m = re.search(r"^\s*namespace\s+([A-Za-z0-9_.]+)", text, re.M)
    ns = ns_m.group(1) if ns_m else ""
    for m in re.finditer(r"^\s*theorem\s+([A-Za-z0-9_']+)", text, re.M):
        declared.add(f"{ns}.{m.group(1)}" if ns else m.group(1))

audited = set(re.findall(r"^\s*#print\s+axioms\s+([A-Za-z0-9_.']+)", Path("AuditCases.lean").read_text("utf8"), re.M))
manifest_theorems = set()
for mp in sorted(Path("reviews/cases").glob("*.json")):
    data = json.loads(mp.read_text("utf8"))
    manifest_theorems.update(data["lean_verification"]["theorems"])

if declared != audited:
    raise SystemExit(f"Cases/AuditCases theorem mismatch: declared={sorted(declared)} audited={sorted(audited)}")
if declared != manifest_theorems:
    raise SystemExit(f"Cases/manifest theorem mismatch: declared={sorted(declared)} manifest={sorted(manifest_theorems)}")
print(f"[cases parity] {len(declared)} declared Cases theorems match AuditCases.lean and reviews/cases/*.json.")

sys.path.insert(0, "tools")
from lean_source import hand_written_modules, public_theorems
kernel = {t for m, p in hand_written_modules(Path(".")).items() if m.startswith(("MxLaw.Kernel.", "MxLaw.Calc.")) for t in public_theorems(p)}
listed = set(re.findall(r"^#print axioms (\S+)$", Path("AuditKernel.lean").read_text("utf8"), re.M))
if kernel != listed:
    raise SystemExit(f"Kernel/AuditKernel theorem mismatch: {sorted(kernel ^ listed)}")
print(f"[kernel parity] {len(kernel)} public theorems of MxLaw/Kernel and MxLaw/Calc match AuditKernel.lean.")
PY
echo "[3/4] Named axiom audit passed: all listed theorems depend only on Lean's standard axioms."

# The lists above are a selection. This step covers every declaration of every hand-written module.
python3 tools/check_env_axioms.py
echo "[4/4] Environment-wide axiom audit passed."
