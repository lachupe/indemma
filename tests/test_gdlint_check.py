"""gdlint against its baseline (tools/gdlint_check.py): the gate fails only on findings the baseline does not allow.

  - a count at or below the baseline passes; one above it, or a rule or script the baseline lacks, fails;
  - a script the parser refuses counts as parse-error, allowed only where the baseline names it;
  - prune only lowers counts, never raises one or adds a script;
  - without gdlint the check warns and passes.

A fake gdlint (a small script named by $GDLINT) prints findings, so no gdtoolkit is needed.

    python3 -m unittest tests.test_gdlint_check
"""
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import gdlint_check  # noqa: E402

FAKE = """#!/usr/bin/env python3
import sys
for path in sys.argv[1:]:
    if path.endswith("broken.gd"):
        print(path + ":")
        print("Unexpected token Token('LSQB', '[') at line 1, column 1.")
        continue
    for line in open(path, encoding="utf-8").read().splitlines():
        if line.startswith("#lint "):
            rule = line.split()[1]
            print(f"{path}:1: Error: something about {rule} ({rule})")
sys.exit(1)
"""


class GdlintCheckTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        tmp = Path(self.tmp.name)
        self.fake = tmp / "gdlint"
        self.fake.write_text(FAKE, encoding="utf-8")
        self.fake.chmod(0o755)
        self.saved = (gdlint_check.ROOT, gdlint_check.BASELINE)
        gdlint_check.ROOT = tmp
        gdlint_check.BASELINE = tmp / "baseline.json"
        (tmp / "a.gd").write_text("#lint unused-argument\n#lint unused-argument\n", encoding="utf-8")
        (tmp / "broken.gd").write_text("x[\n", encoding="utf-8")

    def tearDown(self):
        gdlint_check.ROOT, gdlint_check.BASELINE = self.saved
        self.tmp.cleanup()

    def test_counts_and_parse_errors(self):
        counts = gdlint_check.lint(str(self.fake), ["a.gd", "broken.gd"])
        self.assertEqual(counts, {"a.gd": {"unused-argument": 2}, "broken.gd": {gdlint_check.PARSE_ERROR: 1}})

    def run_check(self, baseline):
        gdlint_check.write_baseline(baseline, "test")
        env = dict(os.environ, GDLINT=str(self.fake))
        script = (f"import sys; sys.path.insert(0, {str(ROOT / 'tools')!r}); import gdlint_check as g; from pathlib import Path; "
                  f"g.ROOT = Path({self.tmp.name!r}); g.BASELINE = g.ROOT / 'baseline.json'; "
                  "sys.argv = ['x', 'check', 'a.gd', 'broken.gd']; sys.exit(g.main())")
        return subprocess.run([sys.executable, "-c", script], env=env, capture_output=True, text=True)

    def test_baseline_allows_and_new_fails(self):
        allowed = {"a.gd": {"unused-argument": 2}, "broken.gd": {gdlint_check.PARSE_ERROR: 1}}
        self.assertEqual(self.run_check(allowed).returncode, 0)
        fewer = {"a.gd": {"unused-argument": 1}, "broken.gd": {gdlint_check.PARSE_ERROR: 1}}
        done = self.run_check(fewer)
        self.assertEqual(done.returncode, 1, done.stdout)
        self.assertIn("a.gd: unused-argument 2 (baseline 1)", done.stdout)
        self.assertEqual(self.run_check({"a.gd": {"unused-argument": 2}}).returncode, 1)

    def test_size_findings_only_warn(self):
        (Path(self.tmp.name) / "a.gd").write_text("#lint max-file-lines\n#lint max-line-length\n", encoding="utf-8")
        done = self.run_check({"broken.gd": {gdlint_check.PARSE_ERROR: 1}})
        self.assertEqual(done.returncode, 0, done.stdout)
        self.assertIn("WARN: a.gd: max-file-lines", done.stdout)

    def test_missing_gdlint_warns(self):
        env = dict(os.environ, GDLINT="", PATH="/nonexistent", MUME_STORAGE=self.tmp.name)
        done = subprocess.run([sys.executable, str(ROOT / "tools" / "gdlint_check.py"), "check", "x.gd"], env=env,
                              capture_output=True, text=True)
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertIn("not installed", done.stdout)

    def test_prune_only_lowers(self):
        old = {"a.gd": {"unused-argument": 5, "max-line-length": 1}, "b.gd": {"unused-argument": 1}}
        now = {"a.gd": {"unused-argument": 2, "constant-name": 3}, "c.gd": {"unused-argument": 4}}
        self.assertEqual(gdlint_check.prune(old, now), {"a.gd": {"unused-argument": 2}})


if __name__ == "__main__":
    unittest.main()
