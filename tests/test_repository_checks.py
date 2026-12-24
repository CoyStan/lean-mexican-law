"""The auditor finds what it must find, and the lists that other checks rely on are current."""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import semantic_mutation_check as mutation
from lean_source import declarations, hand_written_modules

LAKE = os.environ.get("LAKE", "lake")


class EnvironmentAudit(unittest.TestCase):
    """`audit-env` on small modules written for the test, with one defect each."""

    def audit(self, source):
        with tempfile.TemporaryDirectory() as tmp:
            Path(tmp, "Probe.lean").write_text(source, "utf8")
            binary = ROOT / ".lake" / "build" / "bin" / "audit-env"
            self.assertTrue(binary.is_file(), "run: lake build audit-env")
            subprocess.run([LAKE, "env", "lean", "-R", tmp, "-o", f"{tmp}/Probe.olean", f"{tmp}/Probe.lean"], cwd=ROOT, check=True, capture_output=True)
            run = subprocess.run([LAKE, "env", "sh", "-c", 'LEAN_PATH="$1:$LEAN_PATH" exec "$2" Probe', "sh", tmp, str(binary)],
                                 cwd=ROOT, capture_output=True, text=True)
            return run.returncode, json.loads(run.stdout)

    def test_clean_module(self):
        code, report = self.audit("theorem fine (n : Nat) : n + 0 = n := rfl\n")
        self.assertEqual((code, report["violations"]), (0, []))
        self.assertIn("fine", [t["name"] for t in report["theorems"]])

    def test_private_theorem_on_a_new_axiom(self):
        code, report = self.audit("axiom extra : 1 = 2\nprivate theorem hidden : 1 = 2 := extra\n")
        self.assertEqual(code, 1)
        self.assertEqual({v["name"] for v in report["violations"]}, {"extra", "hidden"})

    def test_unfinished_proof(self):
        code, report = self.audit("theorem open_ : 1 + 1 = 2 := sorry\n")
        self.assertEqual(code, 1)
        self.assertEqual(report["violations"][0]["axioms"], ["sorryAx"])

    def test_definition_that_hides_an_axiom(self):
        code, _ = self.audit("theorem fine : True := trivial\ndef value : Nat := (sorry : Nat)\n")
        self.assertEqual(code, 1)

    def test_module_without_theorems(self):
        code, _ = self.audit("def one : Nat := 1\n")
        self.assertEqual(code, 1)


class EvidenceCoverage(unittest.TestCase):
    def test_every_module_is_in_the_manifest(self):
        manifest = json.loads((ROOT / "reviews" / "evidence_coverage.json").read_text("utf8"))
        self.assertEqual({m["lean_module"] for m in manifest["modules"]}, set(hand_written_modules(ROOT)))
        for module in manifest["modules"]:
            self.assertIn(module["assurance_tier"], manifest["tiers"])
            self.assertEqual(module["check_count"] > 0, module["assurance_tier"] not in ("human_classification", "not_applicable"))

    def test_an_old_manifest_is_rejected(self):
        with tempfile.TemporaryDirectory() as tmp:
            copy = Path(tmp) / "repo"
            shutil.copytree(ROOT, copy, ignore=shutil.ignore_patterns(".git", ".lake", "__pycache__", "site", "docs"))
            path = copy / "reviews" / "evidence_coverage.json"
            path.write_text(path.read_text("utf8").replace('"check_count": 45', '"check_count": 46', 1), "utf8")
            run = subprocess.run([sys.executable, "tools/check_evidence_parity.py"], cwd=copy, capture_output=True, text=True)
        self.assertNotEqual(run.returncode, 0)
        self.assertIn("out of date", run.stderr)


class Mutations(unittest.TestCase):
    def test_list_applies_to_the_sources(self):
        mutation.check_list()

    def test_errors_belong_to_the_right_declaration(self):
        source = "def a := 1\n\n/-- About b. -/\ntheorem b : a = 1 :=\n  rfl\n"
        self.assertEqual([mutation.enclosing(source, n) for n in (1, 3, 5)], [("def", "a"), ("theorem", "b"), ("theorem", "b")])

    def test_report_covers_the_list(self):
        report = json.loads(mutation.REPORT.read_text("utf8"))
        self.assertEqual([m["id"] for m in report["mutations"]], [m[0] for m in mutation.MUTATIONS])
        self.assertEqual((report["totals"]["survived"], report["totals"]["invalid_mutant"]), (0, 0))


class LeanSource(unittest.TestCase):
    def test_declarations(self):
        source = '''/- theorem no : -/
namespace A.B
@[simp] private theorem one : True := trivial -- theorem no
section
theorem two : "theorem no" = "theorem no" := rfl
end
end A.B
def three := 1
'''
        self.assertEqual(declarations(source), [("theorem", "A.B.one", 3), ("theorem", "A.B.two", 5), ("def", "three", 8)])


if __name__ == "__main__":
    unittest.main()
