from __future__ import annotations

import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import recipe  # noqa: E402
from bake.inputs import bake_facts_step  # noqa: E402
from bake.layout_py import storey_rule  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_rules.room_facts.layout import Layout  # noqa: E402
from bake.room_rules.room_facts.overlay import Overlay  # noqa: E402
from bake.room_rules.room_facts.people import People  # noqa: E402
from bake.room_rules.room_facts.world import World  # noqa: E402
from bake.shared import manifest, plate_rim  # noqa: E402
from bake.ways import plate_fit  # noqa: E402


def _room(rid, name, terrain="FIELD", coord=(0, 0, 0), exits=None, desc="", loadflags=()):
    fields = {"terrain": [terrain], "description": [desc]}
    if loadflags:
        fields["loadflag"] = list(loadflags)
    ex = {}
    for d, to in (exits or {}).items():
        if isinstance(to, dict):
            ex[d] = to
        else:
            ex[d] = {"outgoing": list(to), "door_name": "", "flags": ["EXIT"], "door_flags": [], "fields": {}, "attributes": {"dir": d}}
    return {"room_id": rid, "server_id": rid, "name": name, "fields": fields, "exits": ex, "coord": coord, "key": "mume:" + rid}


class Step4NoGodot(unittest.TestCase):
    def test_step_4_starts_no_godot_and_declares_piece_reads(self):
        code = recipe.RELEASE_STEPS["4"]
        self.assertEqual(code.godot, ())
        self.assertNotIn(recipe.GODOT_RUN, code.files)
        self.assertEqual(manifest.step_row("bake_facts").godot, ())
        for kind in ("people", "layout_room", "layout_space", "room_fact", "props_room"):
            self.assertIn(("store", kind), code.reads)
        self.assertEqual(code.writes, (("store", "settle_input"), ("store", "census_storyoff")))
        self.assertNotIn("settle", manifest.GODOT_CODE)
        self.assertNotIn("census", manifest.GODOT_CODE)

    def test_small_plate_reach_exceeds_hole_margin(self):
        reach = plate_fit.small_plate_reach()
        self.assertGreater(reach, plate_rim.HOLE_MARGIN)
        self.assertLess(reach, 5.0)


class StoreyRuleUnit(unittest.TestCase):
    def test_unreasoned_storey_drops_and_squeezes_into_occupied_cell(self):
        rooms = {
            "1": _room("1", "Trail", coord=(0, 0, 0), exits={"west": ["3"]}),
            "2": _room("2", "High Trail", coord=(0, 0, 1), exits={"east": ["4"]}),
            "3": _room("3", "West", coord=(-1, 0, 0), exits={"east": ["1"]}),
            "4": _room("4", "East", coord=(1, 0, 0), exits={"west": ["2"]}),
        }
        world = set(rooms)
        z = {rid: r["coord"][2] for rid, r in rooms.items()}
        rect = {rid: [r["coord"][0] - 0.5, r["coord"][1] - 0.5, 1.0, 1.0] for rid, r in rooms.items()}
        out = storey_rule.decide(storey_rule.Frame(rooms, world, z, rect), storey_rule.Given())
        self.assertEqual([d["room"] for d in out["dropped"]], ["2"])
        self.assertEqual(len(out["squeezed"]), 2)
        by_room = {row["room"]: row for row in out["squeezed"]}
        self.assertEqual(by_room["2"]["side"], "east")
        self.assertEqual(by_room["1"]["side"], "west")
        self.assertEqual(out["occupied"], [])

    def test_stacked_vertical_pair_stays_on_its_storey_and_holds_group(self):
        rooms = {
            "10": _room("10", "Ground", coord=(5, 5, 0), exits={"up": ["11"]}),
            "11": _room("11", "Canopy", coord=(5, 5, 1), exits={"down": ["10"], "east": ["12"]}),
            "12": _room("12", "Branch", coord=(6, 5, 1), exits={"west": ["11"]}),
        }
        world = set(rooms)
        z = {rid: r["coord"][2] for rid, r in rooms.items()}
        rect = {rid: [r["coord"][0] - 0.5, r["coord"][1] - 0.5, 1.0, 1.0] for rid, r in rooms.items()}
        out = storey_rule.decide(storey_rule.Frame(rooms, world, z, rect), storey_rule.Given())
        self.assertEqual(out["storeys"]["11"]["reason"], "stacked:10")
        self.assertEqual(out["storeys"]["12"]["reason"], "group:11")
        self.assertEqual(out["dropped"], [])


class BakeFactsBuild(unittest.TestCase):
    def test_build_produces_settle_and_census_on_synthetic_map(self):
        rooms = {
            "1": _room("1", "West Bank", "FIELD", (0, 0, 0), {"east": ["2"]}),
            "2": _room("2", "Stone Bridge", "ROAD", (1, 0, 0), {"west": ["1"], "east": ["3"]}),
            "3": _room("3", "East Bank", "FIELD", (2, 0, 0), {"west": ["2"]}),
            "4": _room("4", "Under Bridge", "WATER", (1, 0, -1), {"north": ["5"], "south": ["6"]}, desc="The ocean tide flows here."),
            "5": _room("5", "North River", "WATER", (1, 1, 0), {"south": ["4"]}),
            "6": _room("6", "South River", "WATER", (1, -1, 0), {"north": ["4"]}),
            "7": _room("7", "Cliff Fall", "MOUNTAINS", (3, 0, 0), {}, desc="You fall to your death.", loadflags=("DEATHTRAP",)),
        }
        cat = Catalogue(rooms)
        lrooms = {}
        for rid, r in rooms.items():
            x, y, z = r["coord"]
            cell = [1, 0, 0] if rid == "4" else [x, y, z]
            lrooms[rid] = {
                "frame": "", "space": "", "cell": cell, "centre": [float(cell[0]), float(cell[1])], "size": [1.0, 1.0],
                "realised": False, "fall_cell": rid == "7", "under_bridge": "2" if rid == "4" else "",
                "own_space": {}, "front_way": {}, "parents": [],
            }
        rfacts = {
            rid: {
                "deathtrap": rid == "7",
                "waded": rid == "5",
                "natural_terrain": "HILLS" if rid == "1" else "",
                "waterfront_deck": {"kind": "dock"} if rid == "3" else {},
                "wharf": False,
            }
            for rid in rooms
        }
        ovl = Overlay({"rooms": {"2": {"baked_props": [{"prop": "bridge"}]}}, "areas": {}, "regions": {}, "terrain": {}}, {})
        layout = Layout(lrooms)
        world = World(cat, ovl, People({}), layout)
        settle, census = bake_facts_step.build(cat, ovl, world, lrooms, rfacts, "/x/map", found_spaces={}, storey_given=storey_rule.Given())
        self.assertEqual(settle["map"], "map")
        self.assertEqual(settle["bridges"], ["2"])
        self.assertEqual(settle["under"], [["4", "2", "5", "6"]])
        self.assertEqual(settle["deathtraps"], ["7"])
        self.assertEqual(settle["fall_cells"], ["7"])
        self.assertEqual(settle["death_kinds"], {"fire": 0, "water": 0, "fall": 1, "other": 0})
        self.assertEqual(settle["waded"], ["5"])
        self.assertEqual(settle["sea_rooms"], ["4"])
        self.assertEqual(settle["natural"], {"1": "HILLS"})
        self.assertEqual(settle["deck_fronts"], {"3": "dock"})
        self.assertEqual(settle["way_hole_margin"], plate_rim.HOLE_MARGIN)
        self.assertEqual(len(census["rooms"]), len(rooms))
        self.assertEqual(census["rooms"]["1"]["rect"], [-0.5, -0.5, 1.0, 1.0])


if __name__ == "__main__":
    unittest.main()
