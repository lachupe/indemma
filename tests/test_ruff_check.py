"""ruff against its baseline (tools/ruff_check.py): the gate fails only on findings the baseline does not allow.

  - a count at or below the baseline passes; one above it, or a rule or script the baseline lacks, fails;
  - a script ruff cannot parse counts as syntax-error;
  - long lines (E501) only warn;
  - without ruff the check warns and passes.

A fake ruff (a small script named by $RUFF) prints JSON findings, so no ruff is needed.

    python3 -m unittest tests.test_ruff_check
"""
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import ruff_check  # noqa: E402

FAKE = """#!/usr/bin/env python3
import json, os, sys
hits = []
for path in [a for a in sys.argv[1:] if not a.startswith("-") and a != "check"]:
    for row, line in enumerate(open(path, encoding="utf-8").read().splitlines(), 1):
        if line.startswith("#lint "):
            code = line.split()[1]
            hits.append({"filename": os.path.abspath(path), "code": None if code == "none" else code,
                         "message": "about " + code, "location": {"row": row, "column": 1}})
print(json.dumps(hits))
"""


class RuffCheckTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        tmp = Path(self.tmp.name)
        self.fake = tmp / "ruff"
        self.fake.write_text(FAKE, encoding="utf-8")
        self.fake.chmod(0o755)
        self.saved = (ruff_check.ROOT, ruff_check.BASELINE)
        ruff_check.ROOT = tmp
        ruff_check.BASELINE = tmp / "baseline.json"
        (tmp / "a.py").write_text("#lint F401\n#lint F401\n#lint none\n", encoding="utf-8")

    def tearDown(self):
        ruff_check.ROOT, ruff_check.BASELINE = self.saved
        self.tmp.cleanup()

    def test_counts_and_syntax_errors(self):
        counts = ruff_check.lint(str(self.fake), ["a.py"])
        self.assertEqual(counts, {"a.py": {"F401": 2, ruff_check.SYNTAX_ERROR: 1}})

    def run_check(self, baseline):
        ruff_check.lint_baseline.write(ruff_check.BASELINE, "test", "test", baseline)
        env = dict(os.environ, RUFF=str(self.fake))
        script = (f"import sys; sys.path.insert(0, {str(ROOT / 'tools')!r}); import ruff_check as r; from pathlib import Path; "
                  f"r.ROOT = Path({self.tmp.name!r}); r.BASELINE = r.ROOT / 'baseline.json'; "
                  "sys.argv = ['x', 'check', 'a.py']; sys.exit(r.main())")
        return subprocess.run([sys.executable, "-c", script], env=env, capture_output=True, text=True)

    def test_baseline_allows_and_new_fails(self):
        allowed = {"a.py": {"F401": 2, ruff_check.SYNTAX_ERROR: 1}}
        self.assertEqual(self.run_check(allowed).returncode, 0)
        done = self.run_check({"a.py": {"F401": 1, ruff_check.SYNTAX_ERROR: 1}})
        self.assertEqual(done.returncode, 1, done.stdout)
        self.assertIn("a.py: F401 2 (baseline 1)", done.stdout)
        self.assertIn("a.py:1: about F401", done.stdout)
        self.assertEqual(self.run_check({"a.py": {"F401": 2}}).returncode, 1)

    def test_long_lines_only_warn(self):
        (Path(self.tmp.name) / "a.py").write_text("#lint E501\n", encoding="utf-8")
        done = self.run_check({})
        self.assertEqual(done.returncode, 0, done.stdout)
        self.assertIn("WARN: a.py: E501", done.stdout)

    def test_missing_ruff_warns(self):
        env = dict(os.environ, RUFF="", PATH="/nonexistent", MUME_STORAGE=self.tmp.name)
        done = subprocess.run([sys.executable, str(ROOT / "tools" / "ruff_check.py"), "check", "x.py"], env=env,
                              capture_output=True, text=True)
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertIn("not installed", done.stdout)


if __name__ == "__main__":
    unittest.main()
