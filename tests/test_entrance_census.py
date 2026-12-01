"""The entrance census's reader: clue words, flags and the marks turned into a spec (tools/entrance_census.py).

Synthetic Portals only, a temporary hand layer; never the map.
"""
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import entrance_census as census


def portal(space_id="space:the-ring", key="595 west", front=True, look="model", icon="cave", outside_words="",
           inside_words="", terrain="FIELD", door="", door_flags=(), origin="", evidence=""):
    return {"space": {"id": space_id, "name": "The Ring", "display": "portal", "members": 3, "icon": icon,
                      "origin": origin, "evidence": evidence},
            "key": key, "front": front, "look": look, "by": "front" if front else "plain", "icon": icon, "model": "",
            "piece": "", "at": [0, 0], "size": [1, 1], "facing": 0.0, "storey": 0, "inside": False, "cell": None,
            "evidence": "", "dir": key.split(" ")[1],
            "outside": {"id": key.split(" ")[0], "key": "mume:1", "name": "Mystical Ring", "terrain": terrain,
                        "description": outside_words},
            "into": {"id": "596", "key": "mume:2", "name": "End of a Corridor", "terrain": "INDOORS",
                     "description": inside_words},
            "exit": {"door": door, "flags": ["EXIT", "DOOR"], "door_flags": list(door_flags), "to": ["596"]},
            "back": {}}


class EntranceCensusTest(unittest.TestCase):
    def test_cliff_free_and_hidden(self):
        entry = census.enrich(portal(outside_words="A valley secluded by vertical cliffsides in all directions but north.",
                                     door="stonedoor", door_flags=["HIDDEN"]))
        self.assertIn("cliff", entry["clues"]["outside"])
        self.assertIn("stone door", entry["clues"]["door"])
        self.assertEqual(["hidden-drawn", "cliff-free"], entry["flags"])

    def test_cave_in_a_hillside_is_fine(self):
        entry = census.enrich(portal(outside_words="A steep hillside.", terrain="HILLS"))
        self.assertEqual([], entry["flags"])

    def test_built_for_a_cave(self):
        entry = census.enrich(portal(icon="house", inside_words="A dark tunnel in the rock."))
        self.assertIn("cave-as-built", entry["flags"])

    def test_ids_are_stable(self):
        self.assertEqual(census.entry_id(portal()), census.entry_id(portal(look="none")))
        self.assertNotEqual(census.entry_id(portal()), census.entry_id(portal(key="595 north")))

    def test_marks_to_spec(self):
        front = portal()
        side = portal(key="600 east", front=False, look="door")
        owned = portal(space_id="space:held", key="700 up")
        with tempfile.TemporaryDirectory() as folder:
            dump = os.path.join(folder, "dump.json")
            with open(dump, "w") as handle:
                json.dump({"portals": [front, side, owned]}, handle)
            marks = os.path.join(folder, "marks.txt")
            with open(marks, "w") as handle:
                handle.write("# a comment\n%s icon=hut -- the words say a hut\n%s none\n%s icon=tower\n%s ? a tent?\n" % (
                    census.entry_id(front), census.entry_id(side), census.entry_id(owned), census.entry_id(front)))
            layer = os.path.join(folder, "layer.json")
            with open(layer, "w") as handle:
                json.dump({"spaces": {"space:held": {"icon": "cave", "evidence": "x (tools/place_by_hand.py, other-spec)"}}}, handle)
            out = os.path.join(folder, "spec.json")
            saved, census.LAYER = census.LAYER, layer
            try:
                census.spec(dump, marks, "trial", "a test", out)
            finally:
                census.LAYER = saved
            with open(out) as handle:
                spec = json.load(handle)
        ring = spec["spaces"]["space:the-ring"]
        self.assertEqual("hut", ring["icon"])
        self.assertEqual({"look": "none"}, {k: v for k, v in ring["portals"]["map:600 east"].items() if k != "evidence"})
        self.assertIn("the words say a hut", ring["evidence"])
        self.assertEqual([], spec["queries"])
        self.assertEqual([595, 600], spec["watch"])
        self.assertEqual("space:held", spec["owned"][0]["space"])
        self.assertEqual("a tent?", spec["questions"][0]["question"])


if __name__ == "__main__":
    unittest.main()
