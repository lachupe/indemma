"""FEAT.419, ADR 0184: the place table (data/ui/message_places.json) holds together with the effect list and the
community timings.

Every effect the client can show (data/ui/affects.json) and every effect of the community table
(data/ui/effect_timings.json) has a class; every class and row names a known place; a class, phase and severity has one
row, and a critical row has an ordinary one beside it to fall back to; the copied table names its source.

    python3 -m unittest tests.test_message_places
"""
import json
import os
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
PHASES = {"got", "continuing", "refreshed", "partly_cured", "lost"}
SEVERITIES = {"any", "critical"}
WOUND_WORDS = {"light", "deep", "serious", "critical", "grievous"}


def data(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
        return json.load(handle)


class MessagePlaces(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.table = data("data/ui/message_places.json")
        cls.shown = data("data/ui/affects.json")["affects"]
        cls.timings = data("data/ui/effect_timings.json")

    def test_every_class_and_row_names_a_known_place(self):
        places, classes = self.table["places"], self.table["classes"]
        self.assertIn("log", places)
        for name, cls in classes.items():
            self.assertIn(cls["state"], places, "class %s" % name)
            self.assertIn(cls.get("side"), {"good", "bad", "lock", "neutral"}, "class %s has a side" % name)
        seen = set()
        for row in self.table["rows"]:
            self.assertIn(row["class"], classes, row)
            self.assertIn(row["phase"], PHASES, row)
            self.assertIn(row["severity"], SEVERITIES, row)
            self.assertIn(row["place"], places, row)
            key = (row["class"], row["phase"], row["severity"])
            self.assertNotIn(key, seen, "one row per class, phase and severity: %s" % (key,))
            seen.add(key)
        for cls, phase, severity in seen:
            if severity == "critical":
                self.assertIn((cls, phase, "any"), seen, "a critical row falls back to an ordinary one")
        for name in classes:
            self.assertTrue(any(c == name for c, _, _ in seen), "class %s has no row" % name)

    def test_every_effect_has_a_class(self):
        effects, classes = self.table["effects"], self.table["classes"]
        for name, look in self.shown.items():
            self.assertIn(name, effects, "affects.json's %s has no row in the place table" % name)
            self.assertNotIn("kind", look, "affects.json's %s: the side is the place table's (one source)" % name)
        joined = {(v.get("community") or k): k for k, v in effects.items()}
        for name in self.timings["effects"]:
            self.assertIn(name.lower(), joined, "the community table's %s has no row in the place table" % name)
        rows = {(r["class"], r["phase"]) for r in self.table["rows"]}
        for name, effect in effects.items():
            self.assertIn(effect["class"], classes, name)
            for phase in effect.get("critical", []):
                self.assertIn((effect["class"], phase), rows, "%s is critical when %s, which its class has no row for" % (name, phase))
            for words in ("word_when", "critical_when"):
                self.assertLessEqual(set(effect.get(words, [])), WOUND_WORDS, name)

    def test_the_copied_table_names_its_source(self):
        source = self.timings["source"]
        for key in ("repo", "commit", "file", "copied", "licence"):
            self.assertTrue(source.get(key), "the copied table's source names its %s" % key)
        for name, effect in list(self.timings["effects"].items()) + list(self.timings["timers"].items()):
            seconds = effect.get("seconds")
            self.assertTrue(seconds is None or (isinstance(seconds, int) and seconds > 0), name)
            self.assertIsInstance(effect.get("starts"), list, name)
            self.assertIsInstance(effect.get("ends"), list, name)


if __name__ == "__main__":
    unittest.main()
