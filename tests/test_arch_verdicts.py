"""BAKE.5's first verdict: a bridge's arch is worked out once by the bake on the final land (bake/land/settle.py deck_held(),
arch_verdicts()) and the client reads heights.json `fixed[id].arch` (GroundHeight.deck_arch()); src/shared/map/map_layout.gd keeps
no copy of the rule (no BRIDGE_CLEARANCE, no arch_of()/deck_held()). The arch is a low one, capped by its span, and the passage under
it stays open: under an arched deck over a river the crown's underside clears the water's surface by BRIDGE_CLEARANCE_MIN at least,
and no land stands in the river under it.

    python3 -m unittest tests.test_arch_verdicts
"""
# reads: world
import json
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "bake"))
from bake.land.settle import (ARCH_LEAST, ARCH_SPAN_SHARE, BRIDGE_CLEARANCE, BRIDGE_CLEARANCE_MIN, DECK_SPAN, DECK_UNDERSIDE,  # noqa: E402
                         Settling, arch_rise, arch_verdicts, deck_held)

WORLD = os.path.join(ROOT, "data", "world")


def room(name, terrain, exits):
    return {"name": name, "terrain": terrain, "exits": [(d, [t], []) for d, t in exits]}


class Verdicts(unittest.TestCase):
    def settling(self, frames=None, spaces=None, afloat=(), over=()):
        # A bridge 2 over river 3 between road 1 (west) and a room 4 (east) that stands in a space of its own.
        rooms = {"1": room("Road", "ROAD", [("east", "2")]), "2": room("Bridge", "ROAD", [("west", "1"), ("east", "4")]),
                 "3": room("River", "WATER", []), "4": room("Hall", "INDOORS", [("west", "2")])}
        cell = {"1": (0, 0, 0), "2": (1, 0, 0), "3": (1, -1, 0), "4": (2, 0, 0)}
        facts = {"surface_ids": ["1", "2", "3"], "under": [["3", "2", "", ""]], "bridges": ["2"], "afloat": list(afloat),
                 "over_by_hand": list(over), "frames": frames if frames is not None else {"4": "space:hall"},
                 "spaces": spaces if spaces is not None else {"space:hall": {"floor": "cells", "front_room": "1"}}}
        return Settling(rooms, cell, facts, lambda x, y: 0.0)

    def test_held_by_a_bank_in_a_space_of_its_own(self):
        st = self.settling()
        self.assertTrue(deck_held(st, {"1": 0.0, "2": 0.0, "3": 0.0}, "2", "3"))

    def test_not_held_where_the_space_stands_on_the_bridge_or_it_floats(self):
        anchored = self.settling(spaces={"space:hall": {"floor": "room", "front_room": "2"}})
        self.assertFalse(deck_held(anchored, {"1": 0.0, "2": 0.0, "3": 0.0}, "2", "3"))
        self.assertFalse(deck_held(self.settling(afloat=["2"]), {"1": 0.0, "2": 0.0, "3": 0.0}, "2", "3"))
        on_land = self.settling(frames={}, spaces={})
        self.assertFalse(deck_held(on_land, {"1": 0.0, "2": 0.0, "3": 0.0, "4": 0.0}, "2", "3"))

    def test_the_arch_on_the_final_floors(self):
        heights = {"fixed": {"2": {"floor": 2.0, "kind": "bridge", "river": "3", "held": True},
                             "5": {"floor": 9.0, "kind": "bridge", "river": "6", "held": True},
                             "7": {"floor": 0.5, "kind": "bridge", "river": "8", "held": False},
                             "10": {"floor": 3.0, "kind": "bridge", "river": "11", "held": False},
                             "9": {"floor": 1.0, "kind": "deck"}},
                   "rooms": {"3": {"floor": -3.0}, "6": {"floor": 0.0}, "8": {"floor": 0.0}, "11": {"floor": 0.0}}}
        water = {"reaches": [{"id": 4, "level": -1.0}], "rooms": {"3": 4}}
        arched = arch_verdicts(heights, water)
        # 2 clears its river's surface (the reach's level -1, not the bed's -3) by 3: it rises toward BRIDGE_CLEARANCE
        self.assertEqual(arched, {"2": arch_rise(3.0), "7": arch_rise(0.5, False)})
        self.assertGreater(arched["2"], 0.0)
        self.assertEqual(heights["fixed"]["5"]["arch"], 0.0, "clear by more than BRIDGE_CLEARANCE - ARCH_LEAST: level")
        self.assertAlmostEqual(heights["fixed"]["7"]["arch"], BRIDGE_CLEARANCE_MIN + DECK_UNDERSIDE - 0.5, 4,
                         "not held and lying on the water: it rises only to the passage under it")
        self.assertEqual(heights["fixed"]["10"]["arch"], 0.0, "not held and clear of the water: its banks' level")
        self.assertNotIn("arch", heights["fixed"]["9"], "a deck in its river's own cell spans none")
        heights["fixed"]["2"]["floor"] = -1.0 + BRIDGE_CLEARANCE - ARCH_LEAST / 2
        self.assertEqual(arch_verdicts(heights, water), {"7": arch_rise(0.5, False)}, "short by less than ARCH_LEAST: level")

    def test_a_low_arc_that_the_passage_fits_under(self):
        # The rule for any deck: never higher than a low arc of its span unless the passage needs it, never so low the crown's
        # underside meets the water, and no higher than it needs toward BRIDGE_CLEARANCE.
        for tenth in range(-30, 60):
            clear = tenth / 10.0
            rise = arch_rise(clear)
            if rise == 0.0:
                self.assertGreaterEqual(clear, BRIDGE_CLEARANCE - ARCH_LEAST, "only a deck clear enough stays level")
                continue
            self.assertGreaterEqual(clear + rise - DECK_UNDERSIDE, BRIDGE_CLEARANCE_MIN - 1e-6, "the passage under the crown")
            self.assertLessEqual(rise, max(ARCH_SPAN_SHARE * DECK_SPAN, BRIDGE_CLEARANCE_MIN + DECK_UNDERSIDE - clear) + 1e-6, "a low arc")
            self.assertLessEqual(clear + rise, max(BRIDGE_CLEARANCE, BRIDGE_CLEARANCE_MIN + DECK_UNDERSIDE) + 1e-6, "no higher than needed")

    def test_every_deck_over_water_leaves_the_passage_open(self):
        # Held or not, a deck over a river either clears the water's surface under its crown by BRIDGE_CLEARANCE_MIN or rises to it;
        # one the banks rise to rises no further than that.
        for held in (True, False):
            for tenth in range(-30, 80):
                clear = tenth / 10.0
                heights = {"fixed": {"2": {"floor": clear, "kind": "bridge", "river": "3", "held": held}}, "rooms": {"3": {"floor": 0.0}}}
                arch_verdicts(heights, {})
                rise = heights["fixed"]["2"]["arch"]
                with self.subTest(held=held, clear=clear):
                    self.assertGreaterEqual(clear + rise - DECK_UNDERSIDE, BRIDGE_CLEARANCE_MIN - ARCH_LEAST)
                    if not held:
                        self.assertLessEqual(clear + rise - DECK_UNDERSIDE, max(BRIDGE_CLEARANCE_MIN, clear - DECK_UNDERSIDE) + 1e-6)

    def test_the_shipped_arches_leave_the_passage_open(self):
        # On the shipped world: under every arched deck over a river, the crown's underside clears the water's surface, and the river
        # room's floor is no land above that surface.
        heights_path, water_path = os.path.join(WORLD, "heights.json"), os.path.join(WORLD, "water.json")
        if not (os.path.exists(heights_path) and os.path.exists(water_path)):
            self.skipTest("no shipped world")
        with open(heights_path) as handle:
            heights = json.load(handle)
        with open(water_path) as handle:
            water = json.load(handle)
        levels = {r["id"]: r["level"] for r in water.get("reaches") or []}
        for bridge, entry in (heights.get("fixed") or {}).items():
            river = entry.get("river")
            if not river or not entry.get("arch"):
                continue
            floor = (heights["rooms"].get(river) or {}).get("floor")
            surface = levels.get((water.get("rooms") or {}).get(river), floor)
            if surface is None:
                continue
            with self.subTest(bridge=bridge, river=river):
                self.assertGreaterEqual(entry["floor"] + entry["arch"] - DECK_UNDERSIDE - surface, BRIDGE_CLEARANCE_MIN - 1e-3)
                if floor is not None:
                    self.assertLessEqual(floor, surface + 1e-3, "no land in the river under the arch")

    def test_the_client_keeps_no_copy_of_the_rule(self):
        with open(os.path.join(ROOT, "src", "shared", "map", "map_layout.gd")) as handle:
            layout = handle.read()
        self.assertIsNone(re.search(r"BRIDGE_CLEARANCE|ARCH_LEAST|func arch_of|func deck_held", layout))
        with open(os.path.join(ROOT, "src", "shared", "map", "height", "ground_height.gd")) as handle:
            self.assertIn('get("arch", 0.0)', handle.read())


if __name__ == "__main__":
    unittest.main()
