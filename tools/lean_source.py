"""Reading Lean sources without Lean: comment and string stripping, and the theorems a file declares.

Used by tools/audit.sh, tools/check_env_axioms.py, tools/check_evidence_parity.py and
tools/semantic_mutation_check.py. Standard library only.
"""
import re
from pathlib import Path

DECLARATION = re.compile(
    r"^\s*(?:@\[[^\]]*\]\s*)*(?:(?:private|protected|noncomputable|unsafe|partial)\s+)*"
    r"(theorem|lemma|def|abbrev|structure|inductive|instance|example|class|opaque)\b\s*([^\s:({\[]*)"
)
SCOPE = re.compile(r"^\s*(namespace|section|end)\b\s*([\w.']*)")


def strip_lean_comments_and_strings(src: str) -> str:
    """Single-pass Lean lexer stripping nested `/- ... -/` comments, `--` line comments,
    char literals (`'a'`, `'\"'`, `'\\''`), and string literals while preserving token boundaries."""
    out = []
    i, n = 0, len(src)
    block_depth = 0
    in_str = False
    in_line = False
    while i < n:
        ch = src[i]
        nxt = src[i + 1] if i + 1 < n else ""
        if in_line:
            if ch == "\n":
                in_line = False
                out.append("\n")
            i += 1
        elif block_depth > 0:
            if ch == "/" and nxt == "-":
                block_depth += 1
                i += 2
            elif ch == "-" and nxt == "/":
                block_depth -= 1
                if block_depth == 0:
                    out.append(" ")
                i += 2
            else:
                if ch == "\n":
                    out.append("\n")
                i += 1
        elif in_str:
            if ch == "\\" and i + 1 < n:
                i += 2
            elif ch == '"':
                in_str = False
                out.append('""')
                i += 1
            else:
                if ch == "\n":
                    out.append("\n")
                i += 1
        else:
            if ch == "/" and nxt == "-":
                block_depth = 1
                i += 2
            elif ch == "-" and nxt == "-":
                in_line = True
                i += 2
            elif ch == "'":
                # Lean char literal: `'x'` or `'\x'` (including `'"'` or `'\''`);
                # do not consume identifier prime suffixes like `x'`.
                if i + 2 < n and src[i + 1] != "\\" and src[i + 1] != "\n" and src[i + 2] == "'":
                    out.append("''")
                    i += 3
                elif i + 3 < n and src[i + 1] == "\\" and src[i + 3] == "'":
                    out.append("''")
                    i += 4
                else:
                    out.append(ch)
                    i += 1
            elif ch == '"':
                in_str = True
                i += 1
            else:
                out.append(ch)
                i += 1
    return "".join(out)


def declarations(source: str) -> list[tuple[str, str, int]]:
    """(kind, full name, line) of every declaration, with the namespaces open at that point."""
    out, scopes = [], []
    for number, line in enumerate(strip_lean_comments_and_strings(source).split("\n"), 1):
        if scope := SCOPE.match(line):
            word, name = scope.groups()
            if word == "end":
                scopes.pop()
            else:
                scopes.append(name if word == "namespace" else "")
        elif decl := DECLARATION.match(line):
            kind, name = decl.groups()
            out.append((kind, ".".join([*filter(None, scopes), name]), number))
    assert not scopes, f"unbalanced namespace or section: {scopes}"
    return out


def theorems(path: Path) -> list[str]:
    names = [name for kind, name, _ in declarations(path.read_text("utf8")) if kind in ("theorem", "lemma")]
    assert len(names) == len(set(names)), f"repeated theorem name in {path}"
    return names


def public_theorems(path: Path) -> list[str]:
    source = strip_lean_comments_and_strings(path.read_text("utf8")).split("\n")
    return [name for kind, name, line in declarations(path.read_text("utf8"))
            if kind in ("theorem", "lemma") and not re.search(r"\bprivate\b", source[line - 1])]


def hand_written_modules(root: Path) -> dict[str, Path]:
    """Every Lean module of the main package that is not generated, by module name."""
    files = [p for p in root.glob("MxLaw/**/*.lean") if p.parent.name != "Gen"]
    files += [*root.glob("Iniciativas/**/*.lean"), *root.glob("Cases/**/*.lean")]
    return {".".join(p.relative_to(root).with_suffix("").parts): p for p in sorted(files)}
