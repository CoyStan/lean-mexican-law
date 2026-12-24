"""tools/generate.py must stop when the origin of its data is not on record."""
import json
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


class FailClosedProvenance(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        (self.root / "tools").mkdir()
        shutil.copy(ROOT / "tools" / "generate.py", self.root / "tools")
        shutil.copytree(ROOT / "data", self.root / "data")
        self.manifest = self.root / "data" / "provenance.json"

    def stops(self, reason):
        run = subprocess.run([sys.executable, "tools/generate.py"], cwd=self.root, capture_output=True, text=True)
        self.assertNotEqual(run.returncode, 0)
        self.assertIn("provenance error", run.stderr)
        self.assertIn(reason, run.stderr)
        self.assertFalse((self.root / "MxLaw").exists(), "nothing may be written")
        self.assertFalse((self.root / "summary.json").exists())

    def edit(self, change):
        content = json.loads(self.manifest.read_text("utf8"))
        change(content)
        self.manifest.write_text(json.dumps(content), "utf8")

    def test_missing_manifest(self):
        self.manifest.unlink()
        self.stops("missing data/provenance.json")

    def test_missing_hash_map(self):
        self.edit(lambda c: c.pop("csv_sha256"))
        self.stops("csv_sha256 must cover exactly")

    def test_one_missing_hash(self):
        self.edit(lambda c: c["csv_sha256"].pop("units.csv"))
        self.stops("csv_sha256 must cover exactly")

    def test_missing_base_commit(self):
        self.edit(lambda c: c.pop("base_commit"))
        self.stops("base_commit")

    def test_missing_bundle_hash(self):
        self.edit(lambda c: c.pop("bundle_sha256"))
        self.stops("bundle_sha256 is missing")

    def test_wrong_bundle_hash(self):
        self.edit(lambda c: c.update(bundle_sha256="0" * 64))
        self.stops("bundle_sha256 mismatch")

    def test_missing_csv(self):
        (self.root / "data" / "laws.csv").unlink()
        self.stops("missing data/laws.csv")

    def test_changed_csv(self):
        with (self.root / "data" / "laws.csv").open("a", encoding="utf8") as handle:
            handle.write("\n")
        self.stops("hash mismatch on laws.csv")


if __name__ == "__main__":
    unittest.main()
