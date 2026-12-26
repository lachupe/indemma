"""Regression fixtures for the source checks used by architecture_smoke."""
import json
import re
import tempfile
import unittest
from pathlib import Path

from tools.architecture_scan import Source, typing_report

ROOT = Path(__file__).resolve().parents[1]


class TypingRules(unittest.TestCase):
    def settings(self, limit):
        return {"roots": ["res://src"], "rules": {"res://src": 0, "res://tests": 1}, "warnings": ["unsafe_cast"],
                "ceilings": {"directory_rules_excluded": 1, "unsafe_warning_ignores": limit}}

    def test_a_conversion_must_lower_the_ceiling_and_cannot_be_reversed(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            settings = self.settings(0)
            self.assertFalse(typing_report(root, settings)["problems"])
            settings["rules"]["res://src"] = 2
            self.assertTrue(typing_report(root, settings)["problems"])
            settings["ceilings"]["directory_rules_excluded"] = 0
            self.assertFalse(typing_report(root, settings)["problems"])
            settings["rules"]["res://src"] = 0
            self.assertTrue(typing_report(root, settings)["problems"])

    def test_project_exclusions_match_the_ceiling(self):
        project = (ROOT / "project.godot").read_text()
        rules = json.loads(re.search(r"^gdscript/warnings/directory_rules=(\{[^}]*\})", project, re.M)[1])
        ceiling = json.loads((ROOT / "tests/architecture_allowlist.json").read_text())["typing"]["directory_rules_excluded"]
        self.assertEqual(sum(value == 0 for value in rules.values()), ceiling)

    def test_ignores_inside_comments_and_strings_are_not_annotations(self):
        sample = """# @warning_ignore('unsafe_cast')
var doc = '''text
@warning_ignore_start("unsafe_cast")
'''
print('@warning_ignore("unsafe_cast")')
@warning_ignore('integer_division') # "unsafe_cast"
"""
        self.assertEqual(list(Source(sample).suppressions({"unsafe_cast"})), [])

    def test_multiline_and_multiple_ignores_need_real_reasons(self):
        sample = """# known type
@warning_ignore_start(
    "integer_division", # )
    'unsafe_cast'
)
@warning_ignore('integer_division') @warning_ignore("UNSAFE_CAST") var s = '#'
@warning_ignore(
    "unsafe_cast"
) # checked
"""
        self.assertEqual(list(Source(sample).suppressions({"unsafe_cast"})), [(2, True), (6, False), (7, True)])
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "src"
            path.mkdir()
            (path / "example.gd").write_text(sample)
            report = typing_report(Path(folder), self.settings(2))
            self.assertEqual(report["ignores"], 3)
            self.assertEqual(len(report["problems"]), 2)
            self.assertIn("example.gd:6", report["problems"][0])
