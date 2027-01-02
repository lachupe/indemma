import gzip
import json
import os
import sys
import types
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.cave_shell import panel  # noqa: E402
from bake.edges import door_look, doors  # noqa: E402
from bake.room_rules.room_facts import words  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.shared import paths, vocab  # noqa: E402
from tests.test_edges_doors import door, emitted, world  # noqa: E402

EDGES = os.path.join(ROOT, "data", "world", "edges.json.gz")
STATED = {"kind": "door", "look": "silver and iron alloy", "material": "metal", "said": "stated"}
SAID = "Water pours out of the chamber through\nthe sliding metal\npanel above."


def given(readings=(STATED, {}), texts=("", SAID), secret=True):
    return {"door": {"secret": secret, "called": "silverpanel", "named": "", "names": ["silverpanel", "silverpanel"], "family": "wall", "flags": ["HIDDEN"]},
            "vertical": "down", "in_rock": True, "panel": {"readings": list(readings), "texts": list(texts)}}


class TheRule(unittest.TestCase):
    def leaf(self, **more):
        return door_look.of(given(**more))["leaf"]

    def test_an_alloy_of_silver_and_iron_that_slides_is_one_metal_leaf(self):
        look = door_look.of(given())
        self.assertEqual((look["leaf"], look["material"], look["found_leaf"], look["found_material"]), ("sliding_panel", "silver", "", ""))
        self.assertEqual(look["leaf"], panel.LEAF)

    def test_either_room_may_say_either_part(self):
        self.assertEqual(self.leaf(readings=({}, STATED), texts=(SAID, "")), "sliding_panel")

    def test_each_part_of_the_evidence_is_needed(self):
        for name, more in (("no reading", {"readings": ({}, {})}), ("no sliding words", {"texts": ("A metal panel.", "")}), ("an open door", {"secret": False}),
                           ("iron alone", {"readings": (dict(STATED, look="iron"), {})}), ("wood", {"readings": (dict(STATED, material="wood"), {})}),
                           ("only seen about", {"readings": (dict(STATED, said="context"), {})})):
            self.assertEqual(self.leaf(**more), "trapdoor", name)

    def test_the_words_are_read_as_they_are_written(self):
        for said in ("silver and iron alloy", "alloy of iron and silver", "silver-iron alloy"):
            self.assertTrue(words.rx("door_look.SILVER_IRON").search(said), said)
        for said in ("silver alloy", "iron bars and a silver lock", "iron"):
            self.assertIsNone(words.rx("door_look.SILVER_IRON").search(said), said)


class TheEdgeThatHoldsIt(unittest.TestCase):
    def made(self, terrain):
        step = world({"1": {"down": door(["2"], "silverpanel", ["HIDDEN"])}, "2": {"up": door(["1"], "silverpanel")}}, said={"2": SAID}, terrain=terrain)
        reads = {("1", "down"): STATED, ("2", "up"): {}}
        with mock.patch.object(doors, "door_read", side_effect=lambda _step, rid, way: reads.get((rid, way), {})):
            return next(edge["door"] for edge in emitted(step).values() if edge["passage"] == "vertical")

    def test_two_rooms_under_water_share_one_sliding_panel(self):
        self.assertEqual(self.made({"1": "RAPIDS", "2": "UNDERWATER"})["leaf"], "sliding_panel")

    def test_with_one_side_dry_it_stays_the_plank_lid(self):
        for terrain in ({"1": "CAVERN", "2": "UNDERWATER"}, {"1": "RAPIDS", "2": "CAVERN"}):
            self.assertEqual(self.made(terrain)["leaf"], "trapdoor", terrain)


@unittest.skipUnless(os.path.exists(EDGES), "no shipped edges")
class TheShippedMap(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with gzip.open(EDGES, "rt", encoding="utf-8") as handle:
            cls.edges = [edge for edge in json.load(handle)["edges"] if edge.get("passage") == "vertical" and edge.get("door")]
        cls.catalogue = Catalogue.read(paths.map_path())

    def facts(self, edge, wet):
        """The facts the rule reads of a shipped way up or down; `wet`: its two rooms' own terrain decides, else it counts as under water."""
        field = self.catalogue.field
        water = next(iter(vocab.terrain("water_and_under")))
        floors = types.SimpleNamespace(water_terrain=lambda rid: field(rid, "terrain", "") if wet else water)
        sunk = doors.Doors.sunk_panel(types.SimpleNamespace(step=types.SimpleNamespace(catalogue=self.catalogue, floors=floors)), edge)
        return {"door": dict(edge["door"], named=""), "vertical": edge["dir_a"] if edge.get("exit_a") else edge["dir_b"], "in_rock": False, "panel": sunk}

    def test_the_rule_changes_no_door_but_the_panels_it_finds(self):
        found = []
        for edge in self.edges:
            facts = self.facts(edge, True)
            for rock in (True, False):
                with_rule, without = (door_look.of(dict(facts, in_rock=rock, **more)) for more in ({}, {"panel": {}}))
                self.assertNotEqual(without["leaf"], panel.LEAF, edge["key"])
                if with_rule["leaf"] != panel.LEAF:
                    self.assertEqual(with_rule, without, edge["key"])
            if with_rule["leaf"] == panel.LEAF:
                found.append(edge["key"])
        print("sliding panels of the shipped map: %s" % found)

    def test_the_words_alone_make_no_panel_of_a_way_with_a_dry_side(self):
        for edge in self.edges:
            if not self.facts(edge, True)["panel"]:
                self.assertNotEqual(door_look.of(self.facts(edge, True))["leaf"], panel.LEAF, edge["key"])


if __name__ == "__main__":
    unittest.main()
