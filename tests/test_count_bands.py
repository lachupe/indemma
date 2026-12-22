"""FEAT.358: counting checks warn in a band and fail only past it; rule checks fail on the first item (bake/shared/count_bands.py,
data/count_bands.json). Rules, not today's numbers: the bands on made-up counts, and every check of the release verify declared
either rule or counting (a check that is neither fails here, so a new check has to choose)."""
import ast
import contextlib
import io
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import count_bands as cb  # noqa: E402
from bake.verification import checks  # noqa: E402

VERIFY = [os.path.join(ROOT, "bake", "verification", name) for name in ("checks.py", "place_checks.py")]
USERS = ("tools/land_package.sh", "bake/props/decide.py", "tests/test_props_registry.py", "bake/tools/cave_shell_census.py", "bake/tools/vertical_ways_census.py",
    "bake/tools/place_walls_census.py", "tools/side_closers_census.py", "bake/tools/materials_census.py", "bake/tools/two_surfaces_census.py")


def verify_checks(source):
    """(rule names, counting names, counting prefixes, problems) of every expect()/expect.count() call in the verify's source."""
    rules, counting, prefixes, problems = set(), set(), set(), []
    for node in ast.walk(ast.parse(source)):
        if not isinstance(node, ast.Call):
            continue
        func = node.func
        if isinstance(func, ast.Name) and func.id == "expect":
            name = node.args[2] if len(node.args) > 2 else next((k.value for k in node.keywords if k.arg == "check"), None)
            if isinstance(node.args[0], ast.Constant):
                problems.append("line %d: expect(%r, ...) passes whatever it counts: a counting check goes through expect.count()"
                                % (node.lineno, node.args[0].value))
            if isinstance(name, ast.Constant) and isinstance(name.value, str):
                rules.add(name.value)
            else:
                problems.append("line %d: expect() names no check: declare it in data/verify_bands.json and name it" % node.lineno)
        elif isinstance(func, ast.Attribute) and func.attr == "count" and isinstance(func.value, ast.Name) and func.value.id == "expect":
            name = node.args[0]
            if isinstance(name, ast.Constant) and isinstance(name.value, str):
                counting.add(name.value)
            elif isinstance(name, ast.BinOp) and isinstance(name.left, ast.Constant) and isinstance(name.left.value, str):
                prefixes.add(name.left.value)
            else:
                problems.append("line %d: expect.count() names its row by a literal or a literal prefix" % node.lineno)
    return rules, counting, prefixes, problems


class Bands(unittest.TestCase):
    MOST = {"base": 10, "basis": "limit", "side": "most", "warn": 2, "fail": 5, "why": "x"}
    LEAST = {"base": 1000, "basis": "landed", "side": "least", "warn": "10%", "fail": "50%", "why": "x"}

    def test_most_side_ok_warn_fail(self):
        self.assertEqual([cb.judge(self.MOST, n) for n in (0, 10, 12, 13, 15, 16)], ["ok", "ok", "ok", "warn", "warn", "fail"])

    def test_least_side_in_percent_of_base(self):
        self.assertEqual([cb.judge(self.LEAST, n) for n in (5000, 900, 899, 500, 499)], ["ok", "ok", "warn", "warn", "fail"])

    def test_justified_pits_and_face_censuses_only_report_growth(self):
        for name in ("pits_said", "faces_half", "faces_whole_open"):
            with self.subTest(name=name):
                self.assertEqual(cb.judge(cb.row_of(name), 10**9), "warn")

    def test_no_fail_band_only_warns(self):
        row = dict(self.MOST, warn=0, fail=None)
        self.assertEqual([cb.judge(row, n) for n in (10, 11, 10 ** 6)], ["ok", "warn", "warn"])

    def test_the_line_says_the_band(self):
        verdict, line = cb.check("x", 14, "things: 14", {"counting": {"x": self.MOST}})
        self.assertEqual(verdict, "warn")
        self.assertTrue(line.startswith("warn: things: 14"), line)
        self.assertIn("warn past 12, fail past 15", line)
        self.assertIn("report only", cb.band_text(dict(self.MOST, fail=None)))
        self.assertTrue(cb.check("x", 16, "things", {"counting": {"x": self.MOST}})[1].startswith("FAIL: "))

    def test_a_bad_slack_is_refused(self):
        with self.assertRaises(ValueError):
            cb.slack("ten", 10)

    def test_the_command_line_exits_1_only_past_the_fail_band(self):
        name = next(n for n, r in cb.load()["counting"].items() if r.get("fail") is not None)
        row = cb.row_of(name)
        far = row["base"] * 100 + 1000 if row["side"] == "most" else -1
        with contextlib.redirect_stdout(io.StringIO()) as said:
            self.assertEqual(cb.main(["judge", name, str(row["base"])]), 0)
            self.assertEqual(cb.main(["judge", name, str(far)]), 1)
        lines = said.getvalue().splitlines()
        self.assertTrue(lines[0].startswith("ok: "))
        self.assertTrue(lines[1].startswith("FAIL: "))


class Declared(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.table = checks.verify_bands()
        text = ""
        for path in VERIFY:
            with open(path, encoding="utf-8") as handle:
                text += handle.read().replace("from __future__ import annotations\n", "")
        cls.found = verify_checks(text)

    def test_every_verify_check_is_rule_or_counting(self):
        rules, counting, prefixes, problems = self.found
        self.assertEqual(problems, [])
        self.assertEqual(sorted(rules - set(self.table["rule"])), [], "rule checks not declared in data/verify_bands.json `rule`")
        self.assertEqual(sorted(counting - set(self.table["counting"])), [], "counting checks with no row in `counting`")
        for prefix in prefixes:
            self.assertTrue(any(n.startswith(prefix) for n in self.table["counting"]), prefix)

    def test_no_check_stands_in_both_tables(self):
        shared, own = cb.load(), cb.load(checks.OWN_BANDS)
        self.assertEqual(sorted((set(shared["rule"]) | set(shared["counting"])) & (set(own["rule"]) | set(own["counting"]))), [])

    def test_no_check_is_both(self):
        self.assertEqual(sorted(set(self.table["rule"]) & set(self.table["counting"])), [])

    def test_every_row_is_well_formed(self):
        for name, row in self.table["counting"].items():
            self.assertIn(row.get("side"), ("most", "least"), name)
            self.assertIn(row.get("basis"), ("landed", "limit"), name)
            self.assertTrue(row.get("why"), name)
            for key in ("warn", "fail"):
                cb.slack(row.get(key), row["base"])
            self.assertIsNotNone(row.get("warn"), name)
        for name, why in self.table["rule"].items():
            self.assertTrue(why, name)

    def test_every_row_is_used(self):
        rules, counting, prefixes, _ = self.found
        text = ""
        for rel in USERS:
            with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
                text += handle.read()
        elsewhere = set(re.findall(r"""(?:judge|check|row_of)\W+["']?([a-z_]+)""", text))
        unused = [n for n in self.table["counting"] if n not in counting | elsewhere and not any(n.startswith(p) for p in prefixes)]
        self.assertEqual(unused, [], "counting rows nobody judges")
        self.assertEqual(sorted(set(self.table["rule"]) - rules), [], "rule rows no verify check names")


if __name__ == "__main__":
    unittest.main()
