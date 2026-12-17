"""A deck over water keeps the passage under it, by one rule (settle.passage_floor(), FIX.462): a deck its banks rise to stands level at
it (deck_floor.deck_floor() on the floor stage's reach levels), a held deck reaches it with its arch (settle.arch_verdicts() on the
final land); the verify reads every deck back against water.json (checks.deck_passage_faults()). The client reads heights.json
`fixed[id].arch` (GroundHeight.deck_arch()); src/shared/map/map_layout.gd keeps no copy of the rule.

    python3 -m unittest tests.test_arch_verdicts
"""
# reads: none
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "bake"))
from bake.land.deck_floor import deck_floor, deck_water, rim_decks  # noqa: E402
from bake.land.settle import (ARCH_LEAST, ARCH_SPAN_SHARE, BRIDGE_CLEARANCE, BRIDGE_CLEARANCE_MIN, DECK_SPAN, DECK_UNDERSIDE,  # noqa: E402
                              Settling, arch_rise, arch_verdicts, deck_held, passage_floor)
from bake.verification.checks import deck_passage_faults  # noqa: E402


def room(name, terrain, exits):
    return {"name": name, "terrain": terrain, "exits": [(d, [t], []) for d, t in exits]}


class Verdicts(unittest.TestCase):
    def settling(self, frames=None, spaces=None, afloat=(), over=()):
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

    def test_the_passage_is_the_underside_over_the_water(self):
        for level in (-3.0, 0.0, 19.4):
            self.assertAlmostEqual(passage_floor(level) - DECK_UNDERSIDE - level, BRIDGE_CLEARANCE_MIN)

    def test_the_arch_on_the_final_floors(self):
        heights = {"fixed": {"2": {"floor": 2.0, "kind": "bridge", "river": "3", "held": True},
                             "5": {"floor": 9.0, "kind": "bridge", "river": "6", "held": True},
                             "7": {"floor": 0.5, "kind": "bridge", "river": "8", "held": False},
                             "9": {"floor": 1.0, "kind": "deck"}},
                   "rooms": {"3": {"floor": -3.0}, "6": {"floor": 0.0}, "8": {"floor": 0.0}}}
        water = {"reaches": [{"id": 4, "level": -1.0}], "rooms": {"3": 4}}
        arched = arch_verdicts(heights, water)
        self.assertEqual(arched, {"2": arch_rise(3.0)}, "held: over the reach's level -1, not the bed's -3")
        self.assertGreater(arched["2"], 0.0)
        self.assertEqual(heights["fixed"]["5"]["arch"], 0.0, "clear by more than BRIDGE_CLEARANCE - ARCH_LEAST: level")
        self.assertEqual(heights["fixed"]["7"]["arch"], 0.0, "not held: its banks rise to it, level (deck_floor() gave it the passage)")
        self.assertNotIn("arch", heights["fixed"]["9"], "a deck in its river's own cell spans none")
        heights["fixed"]["2"]["floor"] = -1.0 + BRIDGE_CLEARANCE - ARCH_LEAST / 2
        self.assertEqual(arch_verdicts(heights, water), {}, "short by less than ARCH_LEAST: level")

    def test_a_low_arc_that_the_passage_fits_under(self):
        for tenth in range(-30, 60):
            clear = tenth / 10.0
            rise = arch_rise(clear)
            if rise == 0.0:
                self.assertGreaterEqual(clear, BRIDGE_CLEARANCE - ARCH_LEAST, "only a deck clear enough stays level")
                continue
            self.assertGreaterEqual(clear + rise, passage_floor(0.0) - 1e-6, "the passage under the crown")
            self.assertLessEqual(rise, max(ARCH_SPAN_SHARE * DECK_SPAN, passage_floor(0.0) - clear) + 1e-6, "a low arc")
            self.assertLessEqual(clear + rise, max(BRIDGE_CLEARANCE, passage_floor(0.0)) + 1e-6, "no higher than needed")

    def test_an_unheld_deck_stands_level_at_its_passage(self):
        for tenth in range(-30, 80):
            floor = tenth / 10.0
            for level in (0.0, 1.3, 19.40625):
                now = deck_floor(floor, "", (), None, level)
                with self.subTest(floor=floor, level=level):
                    self.assertGreaterEqual(now, passage_floor(level), "the passage, rounded up to the floor's float16")
                    self.assertGreaterEqual(now, floor, "raises only")
                    if floor >= passage_floor(level) + 1e-3:
                        self.assertEqual(now, floor, "a deck clear of its water keeps its banks' level")
                    else:
                        self.assertLess(now, passage_floor(level) + 0.02, "no higher than the passage")

    def test_which_water_each_deck_stands_over(self):
        fixed = {"2": {"floor": 0.2, "kind": "bridge", "river": "3", "held": False},
                 "5": {"floor": 0.2, "kind": "bridge", "river": "6", "held": True},
                 "7": {"floor": 0.2, "kind": "deck", "over": ["8", "9"]},
                 "10": {"floor": 0.2, "kind": "bridge", "river": "11", "held": False},
                 "12": {"floor": 0.2, "kind": "bridge", "river": "13", "held": False},
                 "14": {"floor": 0.2, "kind": "bridge"}}
        levels = {"3": 0.0, "6": 0.0, "8": 18.5, "9": 19.4, "11": 1.0}
        got = deck_water(fixed, levels, {"13": -2.0, "11": 5.0}, afloat={"10"})
        self.assertEqual(got, {"2": 0.0, "7": 19.4, "12": -2.0},
                         "a river's reach level, else its floor; an own-cell deck's highest water; not a held deck, a vessel or a dry bridge")

    def test_the_floor_stage_raises_low_decks_and_their_ramps_follow(self):
        rooms = {"2": {"name": "Bridge", "desc": "planks", "exits": [("west", ["1"], []), ("east", ["4"], [])]},
                 "7": {"name": "Logs", "desc": "logs over the river", "exits": [("north", ["8"], [])]},
                 "9": {"name": "High", "desc": "", "exits": []}}
        fixed = {"2": {"floor": 0.19, "kind": "bridge", "river": "3", "held": False},
                 "7": {"floor": 21.14, "kind": "deck", "over": ["8"]},
                 "9": {"floor": 8.0, "kind": "bridge", "river": "10", "held": False}}
        water_of = deck_water(fixed, {"3": 0.0, "8": 19.40625, "10": 2.0})
        raised = rim_decks(fixed, rooms, {"1": 0.3, "4": 0.5}, {}, water_of)
        self.assertEqual(set(raised), {"2", "7"})
        for deck, (_was, now) in raised.items():
            self.assertGreaterEqual(now, passage_floor(water_of[deck]))

    def test_the_read_back_catches_every_deck_short_of_its_passage(self):
        heights = {"fixed": {"220": {"floor": 0.61, "kind": "bridge", "river": "1", "held": False, "arch": 0.0},
                             "238": {"floor": 2.2, "kind": "bridge", "river": "1", "held": False, "arch": 0.0},
                             "110": {"floor": -0.07, "kind": "bridge", "river": "1", "held": True, "arch": 2.28},
                             "111": {"floor": -0.07, "kind": "bridge", "river": "1", "held": True, "arch": 1.0},
                             "7619": {"floor": 21.14, "kind": "deck", "over": ["5", "6"]},
                             "7620": {"floor": 21.7, "kind": "deck", "over": ["5", "6"]},
                             "30": {"floor": 0.1, "kind": "bridge", "river": "1", "held": False},
                             "40": {"floor": 0.1, "kind": "bridge", "river": "9", "held": False},
                             "50": {"floor": 0.1, "kind": "bridge"}},
                   "rooms": {"9": {"floor": -3.0}}}
        water = {"reaches": [{"id": 1, "level": 0.0}, {"id": 2, "level": 18.5}, {"id": 3, "level": 19.40625}],
                 "rooms": {"1": 1, "5": 2, "6": 3}, "vessels": ["30"]}
        short = dict(deck_passage_faults(heights, water))
        self.assertEqual(set(short), {"220", "111", "7619"},
                         "an unarched deck on the water, a held one whose arch falls short and an own-cell deck under its higher water")
        self.assertAlmostEqual(short["220"], 0.61 - DECK_UNDERSIDE, 3)

    def test_the_client_keeps_no_copy_of_the_rule(self):
        with open(os.path.join(ROOT, "src", "shared", "map", "map_layout.gd")) as handle:
            layout = handle.read()
        self.assertIsNone(re.search(r"BRIDGE_CLEARANCE|ARCH_LEAST|func arch_of|func deck_held", layout))


if __name__ == "__main__":
    unittest.main()
