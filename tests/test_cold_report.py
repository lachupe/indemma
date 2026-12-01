"""Checks tools/cold_report.py (the table of `tests/run_all.sh --cold`) on a made-up pair of passes.

    python3 -m unittest discover -s tests -p 'test_*.py'
"""
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
import cold_report  # noqa: E402


def run_lines(run, source, spaces_ms, rules_ms, with_map=True):
    """One load's lines as StartupMonitor writes them."""
    lines = []
    if with_map:
        lines.append({"run": run, "stage": "map", "state": "done", "ms": 700})
    lines.append({"run": run, "stage": "spaces", "state": "done", "ms": spaces_ms, "source": source,
                  "extra": {"rules_ms": rules_ms}})
    lines.append({"run": run, "stage": "ground", "state": "done", "ms": 550})
    lines.append({"run": run, "stage": "view", "state": "done", "ms": 160})
    lines.append({"run": run, "stage": "settled", "state": "done", "ms": 6395, "loading_ms": 6129})
    return lines


class ColdReport(unittest.TestCase):
    def setUp(self):
        self.out = tempfile.mkdtemp(prefix="cold-report-test-")

    def tearDown(self):
        for name in os.listdir(self.out):
            os.remove(os.path.join(self.out, name))
        os.rmdir(self.out)

    def write(self, name, lines):
        with open(os.path.join(self.out, name), "w", encoding="utf-8") as handle:
            for line in lines:
                handle.write((line if isinstance(line, str) else json.dumps(line)) + "\n")

    def test_cold_beside_warm(self):
        # The cold process: a synthetic run without a map first, then the load, then a second load from the cache.
        cold = run_lines("s", "cache", 1, 1, with_map=False) + run_lines("a", "run", 2794, 1790.2) \
            + run_lines("a2", "cache", 900, 9)
        warm = run_lines("b", "cache", 1049, 10.1)
        self.write("x_smoke.cold.jsonl", cold + ["not json"])
        self.write("x_smoke.warm.jsonl", cold + warm)
        self.write("cold.txt", ["x_smoke cold 0 12.5 1 0", "x_smoke warm 0 9.0 1 0", "plain_smoke cold 0 3.0 0 0",
                                "plain_smoke warm 0 2.9 0 0"])
        lines, ok = cold_report.report(self.out)
        self.assertTrue(ok)
        text = "\n".join(lines)
        cold_row = next(line for line in lines if line.startswith("x_smoke"))
        self.assertIn("2794 from the rules (rules 1790)", cold_row)
        self.assertIn("6129", cold_row)
        self.assertIn("6395", cold_row)
        warm_row = lines[lines.index(cold_row) + 1]
        self.assertIn("warm", warm_row)
        self.assertIn("1049 cached (rules 10)", warm_row)
        plain = next(line for line in lines if line.startswith("plain_smoke"))
        self.assertIn("3.0", plain)
        self.assertNotIn("NOT COLD", text)

    def test_a_cold_pass_from_the_cache_fails(self):
        self.write("x_smoke.cold.jsonl", run_lines("a", "cache", 1000, 10))
        self.write("x_smoke.warm.jsonl", run_lines("a", "cache", 1000, 10) + run_lines("b", "run", 2800, 1800))
        self.write("cold.txt", ["x_smoke cold 0 12.5 1 0", "x_smoke warm 0 9.0 1 0"])
        lines, ok = cold_report.report(self.out)
        self.assertFalse(ok)
        self.assertTrue(any(line.startswith("NOT COLD: x_smoke") for line in lines))
        self.assertTrue(any(line.startswith("note: x_smoke") for line in lines))

    def test_nothing_recorded(self):
        lines, ok = cold_report.report(self.out)
        self.assertTrue(ok)
        self.assertIn("no pass was recorded", lines[-1])


if __name__ == "__main__":
    unittest.main()
