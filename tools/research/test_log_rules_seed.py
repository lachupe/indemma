#!/usr/bin/env python3
"""Checks tools/research/log_rules_seed.py's output: MMapper's default Log rules (spec 37.2).

Run: python3 tools/research/test_log_rules_seed.py
Needs storage/logs-survey (the survey the rules are made from); skipped without it.
"""

import json
import re
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import log_rules_seed as seed  # noqa: E402

sys.path.insert(0, str(Path(__file__).resolve().parent.parent.parent))
from bake.shared import paths as store_paths  # noqa: E402

SURVEY = Path(store_paths.storage()) / "logs-survey"


@unittest.skipUnless((SURVEY / "situation-rules.json").exists(), "no logs survey here")
class SeedOutputTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        doc, cls.report = seed.build(SURVEY)
        # Through a file, as MMapper reads it.
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "rules.json"
            path.write_text(json.dumps(doc, ensure_ascii=False))
            cls.doc = json.loads(path.read_text())
        cls.rules = cls.doc["rules"]

    def test_version(self):
        self.assertEqual(self.doc["version"], 1)

    def test_fields(self):
        for rule in self.rules:
            self.assertLessEqual(set(rule), seed.RULE_FIELDS, rule)
            self.assertTrue(rule["id"].startswith("d."), rule)
            self.assertIsInstance(rule["priority"], int, rule)
            self.assertTrue(0 <= rule["priority"] <= 10, rule)
            self.assertIn(rule.get("route", "log"), ("log", "screen"), rule)
            self.assertFalse("text" in rule and "regex" in rule, rule)
            self.assertTrue("text" in rule or "regex" in rule or rule.get("tags"), rule)
            for key in ("tags", "notTags"):
                for tag in rule.get(key, []):
                    self.assertIn(tag, seed.KNOWN_TAGS, rule)

    def test_unique_ids(self):
        ids = [rule["id"] for rule in self.rules]
        self.assertEqual(len(ids), len(set(ids)))

    def test_templates_compile(self):
        for rule in self.rules:
            if "text" in rule:
                expression = seed.template_regex(rule["text"])
                self.assertIsNotNone(expression, rule)
                re.compile(expression)
            if "regex" in rule:
                re.compile(rule["regex"])

    def test_when(self):
        for rule in self.rules:
            when = rule.get("when", {})
            unknown = set(when) - seed.WHEN_KNOWN
            for key in unknown:
                # Kept for MMapper to load inactive; only the survey's states.
                self.assertTrue(rule["id"].startswith("d.s."), rule)
            if "race" in when:
                self.assertIsInstance(when["race"], list)
            if "hpBelow" in when:
                self.assertTrue(0 <= when["hpBelow"] <= 1)

    def test_table(self):
        by_id = {rule["id"]: rule for rule in self.rules}
        self.assertEqual(by_id["d.tag.comm.tell"]["priority"], 10)
        self.assertEqual(by_id["d.tag.comm.gtell"]["priority"], 10)
        self.assertEqual(by_id["d.tag.comm.gtell"]["route"], "screen")
        self.assertEqual(by_id["d.tag.comm.narrate"]["priority"], 8)
        self.assertEqual(by_id["d.tag.comm.say"]["priority"], 6)
        self.assertEqual(by_id["d.tag.comm.social"]["priority"], 1)
        self.assertEqual(by_id["d.tag.room"]["priority"], 0)
        self.assertEqual(by_id["d.tag.combat.blow"]["priority"], 0)
        self.assertNotIn("d.tag.combat.you", by_id)
        self.assertEqual(by_id["d.tag.combat"]["priority"], 0)
        self.assertEqual(by_id["d.tag.item"]["priority"], 0)
        self.assertEqual(by_id["d.tag.combat.flee.you"]["priority"], 4)
        self.assertEqual(by_id["d.tag.combat.death.group"]["when"], {"who": "group"})
        for gone in ("d.s.your_hit_tickle", "d.s.kill_confirm", "d.s.parry_dodge", "d.s.xp"):
            self.assertNotIn(gone, by_id)
        self.assertEqual(by_id["d.ok.1"]["text"], "Ok.")
        # Mobs coming, going and fleeing are not for the Log; a groupmate's are (2026-10-11).
        self.assertEqual(by_id["d.tag.move"]["priority"], 0)
        self.assertEqual(by_id["d.tag.combat.flee"]["priority"], 0)
        self.assertEqual(by_id["d.tag.move.group"]["when"], {"who": "group"})
        self.assertEqual(by_id["d.tag.move.group"]["priority"], 2)
        self.assertEqual(by_id["d.tag.combat.flee.group"]["priority"], 2)
        self.assertNotIn("d.s.enemy_arrive", by_id)
        # The player's own listings stay out; another's examined gear is read (FIX.189).
        self.assertEqual(by_id["d.tag.items"]["priority"], 0)
        self.assertNotIn("when", by_id["d.tag.items"])
        for who in ("other", "group"):
            self.assertEqual(by_id["d.tag.items." + who]["when"], {"who": who})
            self.assertEqual(by_id["d.tag.items." + who]["priority"], 2)
        self.assertNotIn("d.tag.items.you", by_id)

    def test_templates_match_their_lines(self):
        expression = re.compile(seed.template_regex("<N> pats you on the head."))
        self.assertTrue(expression.match("Kili pats you on the head."))
        self.assertFalse(expression.match("Kili pats you on the head. Again."))
        starred = re.compile(seed.template_regex(seed.triage_template("*<N>* is dead! R.I.P.")[0]))
        self.assertTrue(starred.match("*an Orc* is dead! R.I.P."))
        self.assertTrue(re.compile(seed.template_regex("You  flee <O>.")).match("You flee\twest."))

    def test_filters(self):
        self.assertIsNone(seed.triage_template("p:<#>mYou can't go into deep water!")[0])
        self.assertIsNone(seed.triage_template("ely hard and shatters it.")[0])
        self.assertIsNone(seed.triage_template("<O> by")[0])
        self.assertEqual(seed.triage_template("You flee <O>.")[0], "You flee <O>.")

    def test_skipped(self):
        skipped = dict(self.report["situation rules skipped"])
        self.assertEqual(sum(1 for why in skipped.values() if why.startswith("modifier")), 6)
        self.assertIn("tell_direct", skipped)
        self.assertIn("enemy_arrive", skipped)


if __name__ == "__main__":
    unittest.main()
