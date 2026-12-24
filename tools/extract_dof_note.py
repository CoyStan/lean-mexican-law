#!/usr/bin/env python3
"""Extract the normalized text of a DOF note from a saved `nota_detalle.php` page.

The DOF page wraps the note in `<div id='DivDetalleNota'>`. This script keeps that block, turns the
end of each paragraph, row or heading into a line break, removes the remaining tags, decodes HTML
entities and collapses blanks. The result is the text pinned by SHA-256 in
`reviews/dof_2026_12/sources_manifest.json`.

Usage (offline, standard library only):
    python3 tools/extract_dof_note.py saved_page.html nota_5808800.txt
"""

from __future__ import annotations

import html
import re
import sys
from pathlib import Path


def extract_note_text(page: str) -> str:
    start = page.index(">", page.index("id='DivDetalleNota'")) + 1
    body = page[start:]
    depth = 1
    for m in re.finditer(r"<(/?)div\b[^>]*>", body, re.I):
        depth += -1 if m[1] else 1
        if depth == 0:
            body = body[: m.start()]
            break
    else:
        raise SystemExit("Unbalanced DivDetalleNota block")
    body = re.sub(r"<(style|script|head)\b.*?</\1>", "", body, flags=re.S | re.I)
    body = re.sub(r"\s+", " ", body)
    body = re.sub(r"</(p|div|tr|table|h\d)>|<br\s*/?>", "\n", body, flags=re.I)
    text = html.unescape(re.sub(r"<[^>]+>", "", body)).replace("\xa0", " ")
    lines = (re.sub(r"\s+", " ", line).strip() for line in text.split("\n"))
    return "\n".join(line for line in lines if line) + "\n"


source, target = (Path(a) for a in sys.argv[1:])
target.write_text(extract_note_text(source.read_text("utf8")), "utf8")
