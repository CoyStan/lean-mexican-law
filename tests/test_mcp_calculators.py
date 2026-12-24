"""The eval_* tools of tools/mcp_server.py, end to end: JSON-RPC over stdio, Python, compiled Lean."""
import json
import sqlite3
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import mcp_server
from run_case_benchmark import at, load_cases

REGISTRY_TOOLS = [
    "resolve_urn", "list_subarticles", "citations_to", "search_faults", "verify_text_hash",
    "check_reform_impact", "find_relocated_nodes",
]
EVAL_TOOLS = ["eval_isr_payroll_2026", "eval_jornada_2027", "eval_liquidacion_laboral", "eval_apologia_33"]


def session(requests, *arguments):
    lines = "".join(json.dumps({"jsonrpc": "2.0", "id": i, **r}) + "\n" for i, r in enumerate(requests))
    run = subprocess.run([sys.executable, "tools/mcp_server.py", *arguments], cwd=ROOT, input=lines, capture_output=True, text=True, timeout=120)
    assert run.returncode == 0, run.stderr
    return [json.loads(line) for line in run.stdout.splitlines()]


def call(name, arguments):
    return {"method": "tools/call", "params": {"name": name, "arguments": arguments}}


def content(response):
    return json.loads(response["result"]["content"][0]["text"])


class CalculatorTools(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        assert mcp_server.DEFAULT_CALC.is_file(), "run: lake build mxlaw-calc"

    def test_worked_cases_over_stdio(self):
        """Every worked case gives through MCP the values that the benchmark expects."""
        cases = load_cases()
        responses = session([call(f"eval_{c['calculator']}", c["input"]) for c in cases], "--calc-only")
        self.assertEqual(len(responses), len(cases))
        for case, response in zip(cases, responses, strict=True):
            with self.subTest(case["id"]):
                report = content(response)
                self.assertEqual(report["status"], case["expect"]["status"])
                self.assertEqual(response["result"]["isError"], report["status"] == "invalid_input")
                for path, value in case["expect"].get("result", {}).items():
                    self.assertEqual(at(report["result"], path), value, path)

    def test_report_is_the_output_of_lean(self):
        arguments = {"gross_monthly_cents": 1149267}
        direct = subprocess.run([mcp_server.DEFAULT_CALC], capture_output=True, text=True, check=True,
                                input=json.dumps({"calculator": "isr_payroll_2026", "input": arguments}))
        [response] = session([call("eval_isr_payroll_2026", arguments)], "--calc-only")
        self.assertEqual(content(response), json.loads(direct.stdout))

    def test_calc_only_lists_four_tools(self):
        listed, refused = session([{"method": "tools/list"}, call("resolve_urn", {})], "--calc-only")
        self.assertEqual([t["name"] for t in listed["result"]["tools"]], EVAL_TOOLS)
        self.assertEqual(refused["error"]["code"], -32601)

    def test_missing_binary_is_a_clear_error(self):
        [response] = session([call("eval_jornada_2027", {"year": 2027, "weekly_half_hours": 96})],
                             "--calc-only", "--calc-bin", "/nonexistent/mxlaw-calc")
        self.assertTrue(response["result"]["isError"])
        report = content(response)
        self.assertEqual(report["status"], "calculator_unavailable")
        self.assertIsNone(report["result"])
        self.assertIn("lake build mxlaw-calc", report["message"])

    def test_broken_binary_is_a_clear_error(self):
        report, is_error = mcp_server.run_calculator(Path("/bin/false"), "eval_apologia_33", {})
        self.assertTrue(is_error)
        self.assertEqual(report["status"], "calculator_unavailable")

    def test_schemas_match_the_fields_that_lean_accepts(self):
        for tool in mcp_server.CALC_TOOLS:
            with self.subTest(tool["name"]):
                report, _ = mcp_server.run_calculator(mcp_server.DEFAULT_CALC, tool["name"], {"unknown_field": 1})
                [reason] = [i["reason"] for i in report["unsupported_inputs"] if i["field"] == "unknown_field"]
                accepted = reason.split("known fields: ")[1].split(", ")
                self.assertEqual(set(accepted), set(tool["inputSchema"]["properties"]))
                required = {i["field"] for i in report["unsupported_inputs"] if i["reason"].startswith("required")}
                # jornada_2027 asks for one of two fields, which the schema explains in the description.
                self.assertEqual(required - {"weekly_half_hours"}, set(tool["inputSchema"]["required"]))

    def test_registry_tools_are_still_there(self):
        """With a registry the server lists the seven old tools first, unchanged, and then the new ones.

        The file has only the `meta` table that the server reads at start. No law is made up."""
        self.assertEqual([t["name"] for t in mcp_server.TOOLS], REGISTRY_TOOLS)
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "registry.sqlite"
            con = sqlite3.connect(path)
            con.execute("CREATE TABLE meta (key TEXT, value TEXT)")
            con.commit()
            con.close()
            listed, evaluated = session([{"method": "tools/list"}, call("eval_isr_payroll_2026", {"gross_monthly_cents": 100})], "--db", str(path))
        self.assertEqual([t["name"] for t in listed["result"]["tools"]], REGISTRY_TOOLS + EVAL_TOOLS)
        self.assertEqual(content(evaluated)["status"], "ok")


if __name__ == "__main__":
    unittest.main()
