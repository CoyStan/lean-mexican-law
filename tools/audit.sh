#!/usr/bin/env bash
# Trust-minimization audit for lean-mexican-law:
#   1. Rejects sorry, native_decide, custom axioms, @[extern, or implemented_by in MxLaw/*.lean.
#   2. Runs `lake env lean Audit.lean` and fails if any theorem rests on anything beyond
#      Lean's three standard axioms (propext, Classical.choice, Quot.sound).
set -euo pipefail
cd "$(dirname "$0")/.."

LAKE="${LAKE:-lake}"

python3 - <<'PY'
import re
from pathlib import Path

bad = []
for p in (
    sorted(Path("MxLaw").glob("*.lean"))
    + sorted(Path("Iniciativas").glob("*.lean"))
    + sorted(Path("Cases").glob("*.lean"))
    + [Path("Audit.lean"), Path("AuditIniciativas.lean"), Path("AuditCases.lean")]
):
    if not p.exists():
        continue
    # Strip backtick-quoted inline doc identifiers so prose mentions like `native_decide` don't false-trigger.
    code = re.sub(r"`[^`\n]*`", "", p.read_text("utf8"))
    code = re.sub(r"/-.*?-/", "", code, flags=re.S)
    code = re.sub(r"--[^\n]*", "", code)
    if re.search(r"\bsorry\b|\bnative_decide\b|^\s*axiom\s|@\[extern|\bimplemented_by\b", code, re.M):
        bad.append(str(p))
if bad:
    raise SystemExit(f"Forbidden construct found in: {bad}")
print("[1/2] Static scan clean: zero sorry, native_decide, custom axiom, @[extern, implemented_by.")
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
echo "[2/2] Axiom audit passed: all audited theorems depend only on Lean's standard axioms."
