#!/usr/bin/env bash
# Trust-minimization audit for lean-mexican-law:
#   1. Rejects sorry, native_decide, custom axioms, @[extern, or implemented_by across MxLaw/,
#      MxLaw/Gen/, MxLaw.lean, Iniciativas/, Cases/, and comparative/eu_mx_ai_act/.
#   2. Verifies 1:1 parity between data/laws.csv, MxLaw/Gen/L_*.lean, and MxLaw.lean imports.
#   3. Runs `lake env lean Audit.lean` (plus AuditIniciativas.lean and AuditCases.lean) and fails
#      if any theorem rests on anything beyond Lean's three standard axioms
#      (propext, Classical.choice, Quot.sound).
set -euo pipefail
cd "$(dirname "$0")/.."

LAKE="${LAKE:-lake}"

python3 - <<'PY'
import csv, re
from pathlib import Path

targets = (
    sorted(Path("MxLaw").glob("*.lean"))
    + sorted(Path("MxLaw/Gen").glob("*.lean"))
    + [Path("MxLaw.lean")]
    + sorted(Path("Iniciativas").glob("*.lean"))
    + sorted(Path("Cases").glob("*.lean"))
    + sorted(Path("comparative/eu_mx_ai_act").glob("*.lean"))
    + sorted(Path("comparative/eu_mx_ai_act/EuMxAiCompare").glob("*.lean"))
    + [Path("Audit.lean"), Path("AuditIniciativas.lean"), Path("AuditCases.lean")]
)

bad = []
scanned = 0
for p in targets:
    if not p.exists():
        continue
    scanned += 1
    # Strip backtick-quoted inline doc identifiers and comments before scanning.
    code = re.sub(r"`[^`\n]*`", "", p.read_text("utf8"))
    code = re.sub(r"/-.*?-/", "", code, flags=re.S)
    code = re.sub(r"--[^\n]*", "", code)
    # Strip string literals so statutory text inside generated modules cannot false-trigger.
    code = re.sub(r'"(?:\\.|[^"\\])*"', '""', code)
    if re.search(r"\bsorry\b|\bnative_decide\b|^\s*axiom\s|@\[extern|\bimplemented_by\b", code, re.M):
        bad.append(str(p))
if bad:
    raise SystemExit(f"Forbidden construct found in: {bad}")
print(f"[1/3] Static scan clean across {scanned} Lean files: zero sorry, native_decide, custom axiom, @[extern, implemented_by.")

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
print(f"[2/3] Generated module parity verified: {len(expected_mods)} laws match MxLaw/Gen/*.lean and MxLaw.lean.")
PY

out=$("$LAKE" env lean Audit.lean)
echo "$out"
extra=$(echo "$out" | tr '\n' ' ' | grep -oE '\[[^]]*\]' | tr -d '[] ' | tr ',' '\n' | sort -u | grep -vE '^(propext|Classical\.choice|Quot\.sound|)$' || true)
if [ -n "$extra" ]; then
  echo "Unexpected axioms detected in Audit.lean: $extra" >&2
  exit 1
fi
if [ -f AuditIniciativas.lean ]; then
  out_inic=$("$LAKE" env lean AuditIniciativas.lean)
  echo "$out_inic"
  extra_inic=$(echo "$out_inic" | tr '\n' ' ' | grep -oE '\[[^]]*\]' | tr -d '[] ' | tr ',' '\n' | sort -u | grep -vE '^(propext|Classical\.choice|Quot\.sound|)$' || true)
  if [ -n "$extra_inic" ]; then
    echo "Unexpected axioms detected in AuditIniciativas.lean: $extra_inic" >&2
    exit 1
  fi
fi
if [ ! -f AuditCases.lean ]; then
  echo "Missing AuditCases.lean (fail-closed)." >&2
  exit 1
fi
out_cases=$("$LAKE" env lean AuditCases.lean)
echo "$out_cases"
extra_cases=$(echo "$out_cases" | tr '\n' ' ' | grep -oE '\[[^]]*\]' | tr -d '[] ' | tr ',' '\n' | sort -u | grep -vE '^(propext|Classical\.choice|Quot\.sound|)$' || true)
if [ -n "$extra_cases" ]; then
  echo "Unexpected axioms detected in AuditCases.lean: $extra_cases" >&2
  exit 1
fi
python3 - <<'PY'
import json, re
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
PY
echo "[3/3] Axiom audit passed: all audited theorems depend only on Lean's standard axioms."
