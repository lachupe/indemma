import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.layout import land_layout  # noqa: E402
from bake.ways import deck_ends, ground_placed, ground_plan, placed_ways  # noqa: E402


class MadeLand:
    plates, fixed, water_rooms = {}, {}, {}
    water_levels = [float("nan")]

    def __init__(self, height):
        self.height = height

    def at(self, x, z):
        return self.height(x, z)

    def at_many(self, xs, zs):
        return [self.height(x, z) for x, z in zip(xs, zs)]


class Catalogue:
    def __init__(self, exits, names, descriptions, terrains):
        self.rooms = {}
        for rid, out in exits.items():
            self.rooms[rid] = {
                "exits": {d: {"flags": ["EXIT"], "outgoing": list(to)} for d, to in out.items()},
                "name": names.get(rid, rid),
                "fields": {
                    "description": [descriptions.get(rid, "")],
                    "terrain": [terrains.get(rid, "FIELD")],
                },
            }

    def exits_of(self, rid):
        return self.rooms[rid]["exits"]

    def entry_targets(self, entry):
        return list(entry.get("outgoing", ()))

    def targets(self, rid, direction):
        entry = self.rooms[rid]["exits"].get(direction, {})
        return [t for t in entry.get("outgoing", ()) if t in self.rooms] if "EXIT" in entry.get("flags", ()) else []

    def name(self, rid):
        return self.rooms[rid]["name"]

    def field(self, rid, key, fallback=""):
        return str(self.rooms[rid]["fields"].get(key, [fallback])[0])

    def deathtrap(self, rid):
        return False

    def undrawn(self, rid):
        return False


class Overlay:
    def rooms(self):
        return {}


def bridge_scene(deck_height, ground_height, under_description="You can climb up to the bridge.", bridge_description=""):
    rooms = {
        "deck": {"cell": (0, 0, 0)},
        "river": {"cell": (0, 0, 0), "under": ["deck", "west_bank", "east_bank"]},
        "west_bank": {"cell": (-1, 0, 0)},
        "east_bank": {"cell": (1, 0, 0)},
    }
    positions, by_frame, pieces = {}, {}, {}
    for rid, spec in rooms.items():
        x, y, z = spec["cell"]
        positions[rid] = (x, y, z)
        piece = {}
        if "under" in spec:
            piece["layout/land/under"] = list(spec["under"])
        pieces[rid] = piece
        by_frame.setdefault((x, y, z), []).append(rid)
    grounds = {
        "deck": {"h": False, "f": deck_height, "bf": deck_height},
        "river": {"h": True, "f": ground_height, "bf": ground_height},
        "west_bank": {"h": True, "f": deck_height, "bf": deck_height},
        "east_bank": {"h": True, "f": deck_height, "bf": deck_height},
    }
    fields = {"land": {}, "_world_cells": by_frame, "frames": {"cells": {}, "spaces": {}}}
    land = MadeLand(lambda x, z: ground_height)
    land.fixed = {"deck": True}
    laid = land_layout.LandLayout(pieces, grounds, fields, land, positions)
    exits = {
        "deck": {"west": ["west_bank"], "east": ["east_bank"], "down": ["river"]},
        "river": {"up": ["deck"]},
        "west_bank": {"east": ["deck"]},
        "east_bank": {"west": ["deck"]},
    }
    names = {"deck": "Low Bridge", "river": "Under the Bridge", "west_bank": "West Bank", "east_bank": "East Bank"}
    descriptions = {"deck": bridge_description, "river": under_description, "west_bank": "", "east_bank": ""}
    terrains = {"deck": "ROAD", "river": "FIELD", "west_bank": "FIELD", "east_bank": "FIELD"}
    w = type("W", (), {})()
    w.catalogue = Catalogue(exits, names, descriptions, terrains)
    w.overlay = Overlay()
    w.resolve = lambda rid: {}
    w.room_props = lambda rid: ()
    w.up_a_tree = lambda rid: False
    w.sky = type("Sky", (), {"indoor": staticmethod(lambda rid: False)})()
    w.layout = None
    ways = placed_ways.Ways(w, land, laid, {}, ground_placed.Ground())
    ways.depths = lambda rid: [0.3, 0.3, 0.3, 0.3]
    return ways


class ClimbToBridgeNoStairs(unittest.TestCase):
    def test_climb_up_to_bridge_with_no_drop_beside_deck_is_not_turned_into_bank_stairs(self):
        ways = bridge_scene(deck_height=2.0, ground_height=1.6, under_description="You can climb up to the bridge.")
        self.assertEqual(deck_ends.deck_ladder(ways.laid, ways.w, "deck", "river", 0), {})
        planned = ground_plan.plan(ways, "river", "deck", beside=0, deck="ladder", deck_room="deck")
        self.assertEqual(planned, {})
        with mock.patch.object(placed_ways.stand, "inside_stand", side_effect=lambda w, who, d, p, s: p), \
                mock.patch.object(placed_ways.stand, "feature_way", return_value=False), \
                mock.patch.object(placed_ways.way_lean, "face_sides", return_value=[False, False, False, False]):
            placed = ways.placed_ways("river")
            deck_placed = ways.placed_ways("deck")
        up = placed["up"]
        self.assertEqual(up["way"], "climb")
        self.assertEqual(up["branch"], "free")
        self.assertEqual(up["support"], {"kind": "none"})
        self.assertNotIn("ground_way", up)
        self.assertFalse(up.get("beside_deck", False))
        down = deck_placed["down"]
        self.assertEqual(down["way"], "climb")
        self.assertNotIn("ground_way", down)
        self.assertFalse(down.get("beside_deck", False))

    def test_climb_up_to_bridge_with_genuine_drop_keeps_deck_ladder(self):
        ways = bridge_scene(deck_height=4.0, ground_height=0.5, under_description="You can climb up to the bridge.")
        placed = ways.placed_ways("river")
        up = placed["up"]
        self.assertEqual(up["branch"], "deck ladder")
        self.assertEqual(up["support"]["kind"], "deck")
        self.assertTrue(up["beside_deck"])
        self.assertIn("deck_ladder", up["ground_way"])
        self.assertNotEqual(up["way"], "stairs")

    def test_named_stairs_up_to_bridge_keep_bank_flight(self):
        ways = bridge_scene(deck_height=4.0, ground_height=0.5, under_description="Stone stairs lead up to the bridge.")
        placed = ways.placed_ways("river")
        up = placed["up"]
        self.assertEqual(up["way"], "stairs")
        self.assertTrue(up["beside_deck"])
        self.assertTrue(up["ground_way"].get("deck_flight", False))


if __name__ == "__main__":
    unittest.main()
