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
if [ -f AuditCases.lean ]; then
  out_cases=$("$LAKE" env lean AuditCases.lean)
  echo "$out_cases"
  extra_cases=$(echo "$out_cases" | tr '\n' ' ' | grep -oE '\[[^]]*\]' | tr -d '[] ' | tr ',' '\n' | sort -u | grep -vE '^(propext|Classical\.choice|Quot\.sound|)$' || true)
  if [ -n "$extra_cases" ]; then
    echo "Unexpected axioms detected in AuditCases.lean: $extra_cases" >&2
    exit 1
  fi
fi
echo "[2/2] Axiom audit passed: all audited theorems depend only on Lean's standard axioms."
