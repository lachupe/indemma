"""FEAT.419, ADR 0184: the place table (data/ui/message_places.json) holds together with the effect list and the
community timings.

Every effect the client can show (data/ui/affects.json) and every effect of the community table
(data/ui/effect_timings.json) has a class; every class names a known place; the shipped reactions (data/config/system/reactions.txt) name only known
classes, phases and effects, and every class has one; the copied table names its source.

    python3 -m unittest tests.test_message_places
"""
import json
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from tools import reactions  # noqa: E402

PHASES = {"got", "continuing", "refreshed", "partly_cured", "lost"}
ZONES = {"log", "comms", "info", "toast", "change", "banner", "line", "float", "card", "none", "transcript", "combat", "group", "system"}
WOUND_WORDS = {"light", "deep", "serious", "critical", "grievous"}


def data(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
        return json.load(handle)


class MessagePlaces(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.table = data("data/ui/message_places.json")
        cls.shown = data("data/ui/affects.json")["affects"]
        cls.reactions = reactions.shipped()
        cls.timings = data("data/ui/effect_timings.json")

    def test_every_class_and_reaction_names_a_known_place(self):
        places, classes = self.table["places"], self.table["classes"]
        self.assertIn("status", places)
        for name, cls in classes.items():
            self.assertIn(cls["state"], places, "class %s" % name)
            self.assertIn(cls.get("side"), {"good", "bad", "lock", "neutral"}, "class %s has a side" % name)
        names = {re.sub("[^a-z0-9]+", "_", name).strip("_"): row["class"] for name, row in self.table["effects"].items()}
        seen = set()
        for name, row in self.reactions.items():
            self.assertIn(row.get("zone", "none"), ZONES, name)
            parts = name.split(".")
            if parts[0] == "effect":
                self.assertIn(parts[1], classes, name)
                self.assertIn(parts[2], PHASES, name)
                self.assertIn("zone", row, name)
                seen.add(parts[1])
                if len(parts) > 3:
                    self.assertEqual(names.get(parts[3]), parts[1], name)
                    self.assertIn(".".join(parts[:3]), self.reactions, "one effect's line stands beside its class's")
            elif parts[0] == "moment":
                self.assertEqual(names.get(parts[1]), "event", name)
                self.assertIn(parts[2], PHASES | {"record"}, name)
                seen.add("event")
        self.assertEqual(set(classes) - seen, {"reply"}, "every class but the replies has a reaction")

    def test_every_effect_has_a_class(self):
        effects, classes = self.table["effects"], self.table["classes"]
        for name, look in self.shown.items():
            self.assertIn(name, effects, "affects.json's %s has no row in the place table" % name)
            self.assertNotIn("kind", look, "affects.json's %s: the side is the place table's (one source)" % name)
        joined = {(v.get("community") or k): k for k, v in effects.items()}
        for name in self.timings["effects"]:
            self.assertIn(name.lower(), joined, "the community table's %s has no row in the place table" % name)
        for name, effect in effects.items():
            self.assertIn(effect["class"], classes, name)
            for phase in effect.get("critical", []):
                self.assertIn(phase, PHASES, name)
                word = re.sub("[^a-z0-9]+", "_", name).strip("_")
                kind = "moment.%s.%s" % (word, phase) if effect["class"] == "event" else "effect.%s.%s.%s" % (effect["class"], phase, word)
                shown = reactions.answer(self.reactions, kind)
                self.assertNotEqual(shown.get("zone", "none"), "none", "%s is critical and is shown nowhere" % kind)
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
