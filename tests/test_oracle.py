"""benchmarks/oracle.py against the expected values and, on many inputs, against compiled Lean."""
import json
import random
import subprocess
import sys
import unittest
from concurrent.futures import ThreadPoolExecutor
from datetime import date, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ROOT / "tools"), str(ROOT / "benchmarks")]
import oracle
from run_case_benchmark import BINARY, at, load_cases

PER_CALCULATOR = 80


def sample(rng):
    """Inputs drawn over the range of each calculator, with month ends and bracket limits."""
    limits = [b["limite_inferior"] for b in oracle.TARIFF]
    for _ in range(PER_CALCULATOR):
        gross = rng.choice([rng.randint(1, 60_000_000), rng.randint(1, 2_000_000), rng.choice(limits) + rng.randint(0, 1)])
        yield "isr_payroll_2026", {"gross_monthly_cents": gross, "subsidy_eligible": rng.random() < 0.7}
        yield "jornada_2027", {
            "year": rng.randint(2026, 2030), "shift": rng.choice(["diurna", "nocturna", "mixta"]),
            "art_58_agreement": rng.random() < 0.5,
            "daily_half_hours": [rng.randint(0, 30) for _ in range(rng.randint(1, 6))]}
        end = date(2026, 2, 1) + timedelta(rng.randint(0, 364))
        hire = max(end - timedelta(rng.randint(0, 14000)), date(1970, 5, 1))
        if rng.random() < 0.3:
            hire = date(rng.randint(1990, 2025), rng.choice([1, 3, 5, 7, 8, 10, 12]), 31)
        kind = rng.choice(["despido_injustificado", "renuncia_voluntaria", "rescision_imputable_al_patron"])
        yield "liquidacion_laboral", {
            "separation": kind, "zone": rng.choice(["general", "frontera_norte"]),
            "daily_salary_cents": rng.randint(20_000, 300_000), "hire_date": hire.isoformat(),
            "separation_date": end.isoformat(), "aguinaldo_days": rng.randint(15, 40),
            "prima_vacacional_bps": rng.choice([2500, 3300, 5000]), "pending_vacation_days": rng.randint(0, 12),
            "twenty_days_per_year": kind != "renuncia_voluntaria" and rng.random() < 0.5}


class Oracle(unittest.TestCase):
    def test_expected_values_come_from_the_statutes(self):
        checked = 0
        for case in load_cases():
            calculate = oracle.ORACLES.get(case["calculator"])
            if calculate is None or case["expect"]["status"] != "ok":
                continue
            values = calculate(**case["input"])
            for path, expected in case["expect"]["result"].items():
                if path in values:
                    self.assertEqual(values[path], expected, f"{case['id']}: {path}")
                    checked += 1
        self.assertGreater(checked, 400)

    def test_lean_and_the_oracle_agree_on_sampled_inputs(self):
        def compare(item):
            calculator, arguments = item
            run = subprocess.run([BINARY], input=json.dumps({"calculator": calculator, "input": arguments}), capture_output=True, text=True)
            report = json.loads(run.stdout)
            if report["status"] != "ok":
                return item, report["unsupported_inputs"]
            values = oracle.ORACLES[calculator](**arguments)
            different = {k: (at(report["result"], k), v) for k, v in values.items() if at(report["result"], k) != v}
            return (item, different) if different else None

        with ThreadPoolExecutor(4) as pool:
            differences = [d for d in pool.map(compare, sample(random.Random(2027))) if d]
        self.assertEqual(differences, [])


if __name__ == "__main__":
    unittest.main()
