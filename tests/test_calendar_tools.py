"""Calendar parity check and incremental DOF index tests."""
from collections import Counter
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from datetime import date, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MONTHS_ES = (
    "",
    "enero",
    "febrero",
    "marzo",
    "abril",
    "mayo",
    "junio",
    "julio",
    "agosto",
    "septiembre",
    "octubre",
    "noviembre",
    "diciembre",
)


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def sha256_text(text: str) -> str:
    return sha256_bytes(text.encode("utf8"))


def recount_totals(cal: dict) -> dict:
    entries = cal["entries"]
    return {
        "total_entries": len(entries),
        "distinct_laws": len({e["law_id"] for e in entries if "law_id" in e}),
        "distinct_jurisdictions": len({e["jurisdiction"] for e in entries}),
        "ics_eligible_entries": sum(1 for e in entries if e["ics_eligible"]),
        "by_status": dict(sorted(Counter(e["status"] for e in entries).items())),
        "by_level": dict(sorted(Counter(e["level"] for e in entries).items())),
        "by_materia": dict(sorted(Counter(e["materia"] for e in entries).items())),
        "distinct_instruments": len(cal["dof_instruments"]),
    }


class CalendarioParityTests(unittest.TestCase):
    """Verify check_calendario_2027_parity accepts valid updates and rejects defects."""

    @classmethod
    def setUpClass(cls):
        cls._tmp = tempfile.TemporaryDirectory()
        cls.copy = Path(cls._tmp.name) / "repo"
        shutil.copytree(
            ROOT,
            cls.copy,
            ignore=shutil.ignore_patterns(".git", ".lake", "__pycache__", "site", "docs"),
        )
        cls.cal_path = cls.copy / "reviews" / "calendario_reformas_2027.json"
        cls.idx_path = cls.copy / "reviews" / "calendario_dof_2026_12.json"
        cls.orig_cal = cls.cal_path.read_text("utf8")
        cls.orig_idx = cls.idx_path.read_text("utf8")

    @classmethod
    def tearDownClass(cls):
        cls._tmp.cleanup()

    def setUp(self):
        self.cal_path.write_text(self.orig_cal, "utf8")
        self.idx_path.write_text(self.orig_idx, "utf8")
        self.cov_path = self.copy / "reviews" / "evidence_coverage.json"
        if not hasattr(self, "_orig_cov"):
            CalendarioParityTests._orig_cov = self.cov_path.read_text("utf8")
        self.cov_path.write_text(self._orig_cov, "utf8")
        extra_note = self.copy / "reviews" / "dof_2026_12" / "nota_5899999.txt"
        if extra_note.exists():
            extra_note.unlink()

    def run_parity(self, *extra_args):
        return subprocess.run(
            [sys.executable, "tools/check_evidence_parity.py", *extra_args],
            cwd=self.copy,
            capture_output=True,
            text=True,
        )

    def test_current_data_passes(self):
        run = self.run_parity()
        self.assertEqual(run.returncode, 0, run.stderr)
        self.assertIn("Calendario reformas 2027 v2:", run.stdout)

    def test_changed_quote_fails_digest_and_verbatim(self):
        # 1. Corpus entry with altered quote fails SHA-256 digest check.
        cal = json.loads(self.orig_cal)
        corpus_entry = next(e for e in cal["entries"] if e["source_kind"] == "corpus_enacted")
        corpus_entry["quote"] = corpus_entry["quote"] + " (alterado)"
        self.cal_path.write_text(json.dumps(cal, ensure_ascii=False, indent=2) + "\n", "utf8")
        run = self.run_parity()
        self.assertNotEqual(run.returncode, 0)
        self.assertIn("SHA-256 mismatch", run.stderr)

        # 2. DOF instrument entry with altered quote AND recomputed quote_sha256 still fails verbatim check.
        cal = json.loads(self.orig_cal)
        dof_entry = next(e for e in cal["entries"] if e["source_kind"] == "dof_instrument")
        dof_entry["quote"] = dof_entry["quote"] + " (alterado)"
        dof_entry["quote_sha256"] = sha256_text(dof_entry["quote"])
        self.cal_path.write_text(json.dumps(cal, ensure_ascii=False, indent=2) + "\n", "utf8")
        run = self.run_parity()
        self.assertNotEqual(run.returncode, 0)
        self.assertIn(dof_entry["id"], run.stderr)

    def test_removed_entry_fails(self):
        # Removing an entry without updating totals fails.
        cal = json.loads(self.orig_cal)
        removed = cal["entries"].pop()
        self.cal_path.write_text(json.dumps(cal, ensure_ascii=False, indent=2) + "\n", "utf8")
        run = self.run_parity()
        self.assertNotEqual(run.returncode, 0)

        # Removing an entry even after recomputing totals and syncing the index still fails the >= 102 floor.
        idx = json.loads(self.orig_idx)
        for note in idx["notices"]:
            if removed["id"] in note["entries"]:
                note["entries"].remove(removed["id"])
        if removed["source_kind"] == "dof_instrument":
            code = removed["dof_code"]
            if not any(e.get("dof_code") == code for e in cal["entries"] if e["source_kind"] == "dof_instrument"):
                cal["dof_instruments"].pop(code, None)
        cal["jurisdictions"] = sorted({e["jurisdiction"] for e in cal["entries"]})
        cal["totals"] = recount_totals(cal)
        self.cal_path.write_text(json.dumps(cal, ensure_ascii=False, indent=2) + "\n", "utf8")
        self.idx_path.write_text(json.dumps(idx, ensure_ascii=False, indent=2) + "\n", "utf8")
        run = self.run_parity()
        self.assertNotEqual(run.returncode, 0)

    def test_wrong_total_fails(self):
        for field in ("total_entries", "ics_eligible_entries", "distinct_instruments"):
            with self.subTest(field=field):
                cal = json.loads(self.orig_cal)
                cal["totals"][field] += 1
                self.cal_path.write_text(json.dumps(cal, ensure_ascii=False, indent=2) + "\n", "utf8")
                run = self.run_parity()
                self.assertNotEqual(run.returncode, 0)

    def test_cutoff_mismatch_with_index_fails(self):
        cal = json.loads(self.orig_cal)
        cal["cutoff_date"] = (date.fromisoformat(cal["cutoff_date"]) + timedelta(days=1)).isoformat()
        for e in cal["entries"]:
            if e["status"] == "mandato_vencido":
                e["overdue_days_at_cutoff"] += 1
        self.cal_path.write_text(json.dumps(cal, ensure_ascii=False, indent=2) + "\n", "utf8")
        run = self.run_parity()
        self.assertNotEqual(run.returncode, 0)

    def test_valid_forward_update_passes(self):
        cal = json.loads(self.orig_cal)
        idx = json.loads(self.orig_idx)
        orig_entry_count = len(cal["entries"])
        orig_notice_count = len(idx["notices"])
        base_cutoff = date.fromisoformat(cal["cutoff_date"])
        day1 = base_cutoff + timedelta(days=1)
        day2 = base_cutoff + timedelta(days=2)
        day1_iso = day1.isoformat()
        new_cutoff = day2.isoformat()
        new_cutoff_ord = day2.toordinal()
        eff_day = max(date(2027, 2, 1), day2 + timedelta(days=30))
        eff_iso = eff_day.isoformat()

        # Advance calendar cutoff, overdue counters, and ics_eligible flags.
        cal["cutoff_date"] = new_cutoff
        for e in cal["entries"]:
            if e["status"] == "mandato_vencido":
                dl_ord = date.fromisoformat(e["effective_date"]).toordinal()
                e["overdue_days_at_cutoff"] = new_cutoff_ord - dl_ord
            if e["ics_eligible"] and date.fromisoformat(e["effective_date"]).toordinal() <= new_cutoff_ord:
                e["ics_eligible"] = False

        # Add a synthetic valid DOF instrument on day1 (base_cutoff + 1 day).
        code = "5899999"
        quote = (
            f"El presente Acuerdo entrará en vigor el {eff_day.day} de "
            f"{MONTHS_ES[eff_day.month]} de {eff_day.year}."
        )
        note_text = f"ACUERDO de prueba para 2027.\nPRIMERO. {quote}\n"
        note_path = self.copy / "reviews" / "dof_2026_12" / f"nota_{code}.txt"
        note_path.write_text(note_text, "utf8")
        text_sha = sha256_bytes(note_path.read_bytes())
        html_sha = sha256_text("<html>prueba</html>")
        url = f"https://dof.gob.mx/nota_detalle.php?codigo={code}&fecha={day1:%d/%m/%Y}"

        cal["dof_instruments"][code] = {
            "title": "Acuerdo de prueba para 2027.",
            "publication_date": day1_iso,
            "url": url,
            "text_path": f"reviews/dof_2026_12/nota_{code}.txt",
            "text_sha256": text_sha,
            "html_sha256": html_sha,
        }
        cal["entries"].append({
            "id": "fed_acuerdo_prueba_2027",
            "status": "proxima_2027",
            "level": "federal",
            "jurisdiction": "Federal",
            "materia": "administrativo",
            "decree_date": day1_iso,
            "effective_date": eff_iso,
            "date_precision": "exact_date",
            "ics_eligible": True,
            "title_es": "Acuerdo de prueba: inicio en febrero de 2027",
            "summary_es": f"El acuerdo fija el {eff_day.day} de {MONTHS_ES[eff_day.month]} de {eff_day.year} como fecha de entrada en vigor.",
            "applies_to_es": "Sujetos obligados por el acuerdo de prueba.",
            "action_es": None,
            "sequence": 0,
            "source_kind": "dof_instrument",
            "source_ref": f"DOF {day1_iso} (Transitorio Primero)",
            "quote": quote,
            "quote_sha256": sha256_text(quote),
            "dof_code": code,
        })
        cal["jurisdictions"] = sorted({e["jurisdiction"] for e in cal["entries"]})
        cal["totals"] = recount_totals(cal)

        idx["through"] = new_cutoff
        for d, mat_codes in ((day1, [code]), (day2, [])):
            d_iso = d.isoformat()
            for ed in ("MAT", "VES", "EXT"):
                idx["editions"].append({
                    "date": d_iso,
                    "edition": ed,
                    "url": f"https://dof.gob.mx/index.php?year={d:%Y}&month={d:%m}&day={d:%d}&edicion={ed}",
                    "codes": mat_codes if ed == "MAT" else [],
                })
        idx["notices"].append({
            "date": day1_iso,
            "edition": "MAT",
            "code": code,
            "title": "Acuerdo de prueba para 2027.",
            "url": url,
            "html_sha256": html_sha,
            "text_sha256": text_sha,
            "entries": ["fed_acuerdo_prueba_2027"],
            "reason": "Calendario. Acuerdo de prueba: inicio en febrero de 2027",
            "quote": quote,
            "dates_for_review": [eff_iso],
            "clauses": [f"PRIMERO. {quote}"],
        })

        self.cal_path.write_text(json.dumps(cal, ensure_ascii=False, indent=2) + "\n", "utf8")
        self.idx_path.write_text(json.dumps(idx, ensure_ascii=False, indent=2) + "\n", "utf8")
        run_write = self.run_parity("--write-coverage")
        self.assertEqual(run_write.returncode, 0, run_write.stderr)
        run = self.run_parity()
        self.assertEqual(run.returncode, 0, run.stderr)
        self.assertIn(f"{orig_entry_count + 1} entries", run.stdout)
        self.assertIn(f"{orig_notice_count + 1} DOF notices", run.stdout)

    def test_missing_email_fields_or_bad_state_quote_fails(self):
        # 1. Missing applies_to_es fails.
        cal = json.loads(self.orig_cal)
        cal["entries"][0]["applies_to_es"] = ""
        self.cal_path.write_text(json.dumps(cal, ensure_ascii=False, indent=2) + "\n", "utf8")
        run = self.run_parity()
        self.assertNotEqual(run.returncode, 0)
        self.assertIn("applies_to_es", run.stderr)

        # 2. State instrument with altered quote fails verbatim check.
        cal = json.loads(self.orig_cal)
        st_entry = next(e for e in cal["entries"] if e["source_kind"] == "state_instrument")
        st_entry["quote"] = st_entry["quote"] + " (alterado)"
        st_entry["quote_sha256"] = sha256_text(st_entry["quote"])
        self.cal_path.write_text(json.dumps(cal, ensure_ascii=False, indent=2) + "\n", "utf8")
        run = self.run_parity()
        self.assertNotEqual(run.returncode, 0)
        self.assertIn(st_entry["id"], run.stderr)

    def test_audit_file_covers_all_original_and_active_entries(self):
        cal = json.loads(self.orig_cal)
        aud = json.loads((self.copy / "reviews" / "calendario_auditoria_2026_12.json").read_text("utf8"))
        orig = [r for r in aud["entries"] if r["origin"] == "original_102"]
        self.assertEqual(len(orig), 102)
        s = aud["summary"]
        self.assertEqual(s["correct"] + s["corrected"] + s["could_not_check"], 102)
        active_ids = {e["id"] for e in cal["entries"]}
        withdrawn_ids = {w["id"] for w in cal["withdrawn_entries"]}
        aud_ids = {r["id"] for r in aud["entries"]}
        audit_date = aud["audit_date"]
        # Every entry in the Dec 27 audit snapshot remains accounted for (either active or withdrawn).
        self.assertTrue(aud_ids <= (active_ids | withdrawn_ids), aud_ids - (active_ids | withdrawn_ids))
        # Every active entry published on or before the audit snapshot date (or without a decree_date) is covered.
        pre_audit_active_ids = {
            e["id"] for e in cal["entries"] if e.get("decree_date") is None or e["decree_date"] <= audit_date
        }
        self.assertTrue(pre_audit_active_ids <= aud_ids, pre_audit_active_ids - aud_ids)
        self.assertFalse(active_ids & withdrawn_ids)


class CalendarDofIndexIncrementalTests(unittest.TestCase):
    """Verify tools/calendar_dof_index.py adds only new days and keeps past records byte-identical."""

    def test_incremental_adds_only_new_days_and_preserves_past_bytes(self):
        existing_path = ROOT / "reviews" / "calendario_dof_2026_12.json"
        existing_raw = existing_path.read_text("utf8")
        existing = json.loads(existing_raw)

        existing_through = date.fromisoformat(existing["through"])
        day1 = existing_through + timedelta(days=1)
        day2 = existing_through + timedelta(days=2)
        day1_compact = day1.strftime("%Y%m%d")
        day2_compact = day2.strftime("%Y%m%d")
        day1_dmy = day1.strftime("%d/%m/%Y")
        new_through = day2.isoformat()
        earlier_through = (existing_through - timedelta(days=1)).isoformat()
        review_day = day2 + timedelta(days=20)

        with tempfile.TemporaryDirectory() as tmp:
            tmp_path = Path(tmp)
            cache = tmp_path / "cache"
            cache.mkdir()
            # Provide cached pages ONLY for day1 and day2 (zero files for past days).
            code = "5899998"
            (cache / f"{day1_compact}MAT").write_text(
                f'<html><body><a href="nota_detalle.php?codigo={code}&fecha={day1_dmy}">Acuerdo de prueba 2027</a></body></html>',
                "utf8",
            )
            (cache / f"{day1_compact}VES").write_text("<html><body>Sin publicaciones</body></html>", "utf8")
            (cache / f"{day1_compact}EXT").write_text("<html><body>Sin publicaciones</body></html>", "utf8")
            (cache / f"{day2_compact}MAT").write_text("<html><body>Sin publicaciones</body></html>", "utf8")
            (cache / f"{day2_compact}VES").write_text("<html><body>Sin publicaciones</body></html>", "utf8")
            (cache / f"{day2_compact}EXT").write_text("<html><body>Sin publicaciones</body></html>", "utf8")
            (cache / f"{code}.html").write_text(
                "<html><body><div id='DivDetalleNota'><p>ACUERDO de prueba 2027.</p>"
                f"<p>TRANSITORIOS</p><p>Primero. Entrará en vigor el {review_day.day} de "
                f"{MONTHS_ES[review_day.month]} de {review_day.year}.</p>"
                "</div>En el documento que usted</body></html>",
                "utf8",
            )

            # Put a failing `curl` first on PATH so any attempt to download a past day fails immediately.
            fake_bin = tmp_path / "bin"
            fake_bin.mkdir()
            fake_curl = fake_bin / "curl"
            fake_curl.write_text("#!/bin/sh\necho 'UNEXPECTED NETWORK DOWNLOAD' >&2\nexit 99\n", "utf8")
            fake_curl.chmod(0o755)
            env = dict(os.environ, PATH=f"{fake_bin}:{os.environ.get('PATH', '')}")

            out = tmp_path / "out.json"
            run = subprocess.run(
                [
                    sys.executable,
                    str(ROOT / "tools" / "calendar_dof_index.py"),
                    "--cache", str(cache),
                    "--existing", str(existing_path),
                    "--through", new_through,
                    "--out", str(out),
                    "--delay", "0",
                ],
                cwd=ROOT,
                env=env,
                capture_output=True,
                text=True,
            )
            self.assertEqual(run.returncode, 0, run.stderr)

            updated_raw = out.read_text("utf8")
            updated = json.loads(updated_raw)
            self.assertEqual(updated["since"], existing["since"])
            self.assertEqual(updated["through"], new_through)
            self.assertEqual(len(updated["editions"]), len(existing["editions"]) + 6)
            self.assertEqual(len(updated["notices"]), len(existing["notices"]) + 1)
            self.assertEqual(updated["notices"][-1]["code"], code)
            self.assertEqual(updated["notices"][-1]["dates_for_review"], [review_day.isoformat()])

            # Every past edition and past notice record must be byte-identical to the original JSON.
            old_editions_bytes = json.dumps(existing["editions"], ensure_ascii=False, indent=2).encode("utf8")
            new_past_editions_bytes = json.dumps(
                updated["editions"][: len(existing["editions"])], ensure_ascii=False, indent=2
            ).encode("utf8")
            self.assertEqual(old_editions_bytes, new_past_editions_bytes)

            old_notices_bytes = json.dumps(existing["notices"], ensure_ascii=False, indent=2).encode("utf8")
            new_past_notices_bytes = json.dumps(
                updated["notices"][: len(existing["notices"])], ensure_ascii=False, indent=2
            ).encode("utf8")
            self.assertEqual(old_notices_bytes, new_past_notices_bytes)

            # Re-running with --through equal to existing through produces a byte-identical file with empty cache.
            same_day_out = tmp_path / "same.json"
            empty_cache = tmp_path / "empty_cache"
            run_same = subprocess.run(
                [
                    sys.executable,
                    str(ROOT / "tools" / "calendar_dof_index.py"),
                    "--cache", str(empty_cache),
                    "--existing", str(existing_path),
                    "--through", existing["through"],
                    "--out", str(same_day_out),
                ],
                cwd=ROOT,
                env=env,
                capture_output=True,
                text=True,
            )
            self.assertEqual(run_same.returncode, 0, run_same.stderr)
            self.assertEqual(same_day_out.read_bytes(), existing_path.read_bytes())

            # Earlier --through must fail cleanly.
            run_back = subprocess.run(
                [
                    sys.executable,
                    str(ROOT / "tools" / "calendar_dof_index.py"),
                    "--cache", str(empty_cache),
                    "--existing", str(existing_path),
                    "--through", earlier_through,
                    "--out", str(tmp_path / "back.json"),
                ],
                cwd=ROOT,
                env=env,
                capture_output=True,
                text=True,
            )
            self.assertNotEqual(run_back.returncode, 0)


if __name__ == "__main__":
    unittest.main()
