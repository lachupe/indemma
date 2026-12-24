"""The warp of Arda to MUME's cells is fitted to MMapper's own cells, never to where the hand moved a room (FIX.303): a room
moved for the layout moves no named place of the fit, so the land's heights stay where they were away from it. A named place
whose rooms are drawn as a space away from their MMapper cells is fitted at the space's icon, where the place is in the world
(FIX.307)."""
# guards: tools/world_bake.py
import os
import sys
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, ROOT)
from bake.inputs.spaces import apply_positions, mmapper_cells  # noqa: E402
from bake.land.fine import attach_natural  # noqa: E402
from bake.land.warp import ThinPlate, fit_reads, mume_point  # noqa: E402


def room(x, y, z=0):
    return {"name": "Slopes of Caradhras", "terrain": "MOUNTAINS", "x": x, "y": y, "z": z, "area": "the Redhorn Pass"}


class MmapperCells(unittest.TestCase):
    def test_moved_rooms_stand_on_their_mmapper_cells(self):
        rooms = {"119159": room(382, -138), "15235": room(375, -143)}
        apply_positions(rooms, {"119159": (376.0, -143.0, 0.0)})
        cells = mmapper_cells(rooms)
        self.assertEqual((cells["119159"]["x"], cells["119159"]["y"], cells["119159"]["z"]), (382, -138, 0))
        self.assertEqual((rooms["119159"]["x"], rooms["119159"]["y"]), (376.0, -143.0))     # the bake's rooms keep the move
        self.assertIs(cells["15235"], rooms["15235"])

    def test_a_moved_anchor_leaves_the_warp(self):
        """A named place of one room (bake.json `named`, Caradhras is 119159) stays where MMapper has it."""
        rooms = {"119159": room(382, -138), "1": room(300, -100), "2": room(450, -200)}
        spec = {"rooms": [119159]}
        before = mume_point(mmapper_cells(rooms), spec)
        apply_positions(rooms, {"119159": (376.0, -143.0, 0.0)})
        self.assertEqual(mume_point(mmapper_cells(rooms), spec), before)
        self.assertNotEqual(mume_point(rooms, spec), before)

        def warp(cells):
            sources = [mume_point(cells, {"rooms": [i]}) for i in ("119159", "1", "2")] + [(300, -200)]
            return ThinPlate(sources, [(872.0, 939.0), (790.0, 980.0), (950.0, 900.0), (800.0, 900.0)], [0.2] * 4)

        fixed, moved = warp(mmapper_cells(rooms)), warp(rooms)
        original = {"119159": room(382, -138), "1": room(300, -100), "2": room(450, -200)}
        self.assertEqual(fixed(363, -146), warp(original)(363, -146))           # Hollin's cell: the same warp
        self.assertNotEqual(moved(363, -146), fixed(363, -146))

    def test_a_room_stated_dry_leaves_the_warp(self):
        """A room named for a river and stated dry is land to the bake and still the map's water to the fit (FIX.1347): the fit draws its
        river points from the shuffled list of such rooms, so one gone from it moved the land of the whole map."""
        recipe = {"rivers": {"Lhun": "Lhun"}, "river_skip": "nothing", "roads": [], "named": []}
        rooms = {str(i): dict(room(i, 0), name="The River Lhun", terrain="WATER") for i in range(1, 6)}
        rooms["6"] = dict(room(6, 0), name="A Small Island in the River Lhun", terrain="WATER")
        before = fit_reads(mmapper_cells(rooms), recipe)
        self.assertEqual(len(before["curve"]), 6)
        attach_natural(rooms, {"natural": {"6": "FIELD"}, "dry": {"6": "land"}})
        self.assertEqual(rooms["6"]["terrain"], "FIELD")
        self.assertEqual(fit_reads(mmapper_cells(rooms), recipe), before)
        self.assertNotEqual(fit_reads(rooms, recipe), before)
        apply_positions(rooms, {"6": (9.0, 9.0, 0.0)})
        self.assertEqual(fit_reads(mmapper_cells(rooms), recipe), before)
        self.assertEqual(rooms["6"]["terrain"], "FIELD")

    def test_a_named_place_on_a_cell(self):
        """A place no room is (Caradhras' summit, land_hand LH.H1) is named by its cell: no room's move or edit moves it."""
        from bake.land.warp import mume_rooms
        rooms = {"119159": room(382, -138)}
        spec = {"cell": [378.0, -145.5]}
        self.assertEqual(mume_point(rooms, spec), (378.0, -145.5))
        self.assertEqual(mume_rooms(rooms, spec), [])

    def test_a_named_place_follows_its_hand_summit(self):
        """bake.json's Caradhras is {"summit": "LH.H1", "rooms": [119159]}: the horn's (or a hand summit's) cell from land_hand.json while it has it."""
        from bake.land.warp import with_summit_cells
        entry = {"name": "Caradhras", "mume": {"summit": "LH.H1", "rooms": [119159]}, "arda": {"at": [872481, 939177]}, "kind": "area"}
        recipe = {"named": [entry]}
        rooms = {"119159": room(382, -138)}
        moved = with_summit_cells(recipe, [], [{"id": "LH.H1", "at": (379.5, -145.5)}])
        self.assertEqual(mume_point(rooms, moved["named"][0]["mume"]), (379.5, -145.5))
        self.assertNotIn("cell", recipe["named"][0]["mume"])                     # bake.json's own recipe is left as it is
        alone = with_summit_cells(recipe, [])
        self.assertEqual(mume_point(rooms, alone["named"][0]["mume"]), (382.0, -138.0))


def found_answer():
    """A `found bake-input` answer (found.json's `bake`): a town drawn as an instance (rule displaced) whose MMapper box is 40 cells
    north of its icon, two icon cells; a cave of the rules on its own cell; one instance holding two regions."""
    return {"spaces": {
        "space:town": {"display": "portal", "family": "patch", "footprint": [[100, -50, 0], [101, -50, 0]], "front": "1 north",
                       "origin": "rule", "rule": "displaced", "rooms": ["10", "11"],
                       "portals": [{"at": [100.5, -50], "by": "front", "cells": [[100, -50, 0], [101, -50, 0]], "dir": "north", "front": True,
                                    "icon": "town", "key": "1 north", "look": "model", "room": "1", "to": "10"}]},
        "space:cave": {"display": "portal", "family": "cave", "footprint": [[130, -30, 0]], "front": "3 east", "origin": "rule", "rule": "cave",
                       "rooms": ["30"], "portals": []},
        "space:downs": {"display": "portal", "family": "patch", "footprint": [[60, -60, 0]], "front": "4 east", "origin": "rule",
                        "rule": "displaced", "rooms": ["40", "41"], "portals": []},
        "space:hamlet": {"display": "miniature", "family": "space", "footprint": [], "front": "5 west", "origin": "hand", "rule": "",
                         "rooms": ["50"], "portals": [{"at": [70.719, -20], "by": "front", "cells": [], "dir": "west", "front": True,
                                                       "icon": "house", "key": "5 west", "look": "window", "room": "5", "to": "50"}]}},
        "positions": {}, "rects": {}}


class StandCells(unittest.TestCase):
    """FIX.307 (the user, 2026-10-28: "Warp point should sit at the icon. This where the city is in the world.")."""

    def setUp(self):
        from bake.inputs.spaces import spaces_of
        self.rooms = {"1": room(100, -49), "10": room(100, -10), "11": room(102, -12), "3": room(129, -30), "30": room(130, -30),
                      "4": room(61, -60), "40": dict(room(60, -100), area="the Downs"), "41": dict(room(64, -96), area="the Forest"),
                      "5": room(71, -20), "50": room(75, -5), "7": room(200, -200)}
        self.spaces, _positions, _rects = spaces_of(found_answer(), self.rooms)
        self.recipe = {"named": [
            {"name": "Town", "mume": {"rooms": [10]}, "arda": {"at": [1, 1]}, "kind": "point"},
            {"name": "Cave", "mume": {"rooms": [30]}, "arda": {"at": [2, 2]}, "kind": "point"},
            {"name": "Downs", "mume": {"area": "the Downs"}, "arda": {"at": [3, 3]}, "kind": "area"},
            {"name": "Forest", "mume": {"area": "the Forest"}, "arda": {"at": [4, 4]}, "kind": "area"},
            {"name": "Hamlet", "mume": {"rooms": [50]}, "arda": {"at": [5, 5]}, "kind": "point"},
            {"name": "Peak", "mume": {"cell": [120.0, -40.0]}, "arda": {"at": [6, 6]}, "kind": "area"}]}

    def fitted(self, rooms):
        from bake.land.warp import with_stand_cells
        named = with_stand_cells(self.recipe, mmapper_cells(rooms), self.spaces)["named"]
        return {e["name"]: mume_point(mmapper_cells(rooms), e["mume"]) for e in named}

    def test_a_displaced_town_is_fitted_at_its_icon(self):
        at = self.fitted(self.rooms)
        self.assertEqual(mume_point(self.rooms, {"rooms": [10]}), (100.0, -10.0), "its MMapper box is 40 cells off the icon")
        self.assertEqual(at["Town"], (100.5, -50.0), "the middle of the icon's two cells")
        self.assertEqual(at["Hamlet"], (70.719, -20.0), "a hand's space with no footprint: where its front model stands")
        self.assertEqual(at["Cave"], (130.0, -30.0), "a cave of the rules stands on its rooms' cells")
        self.assertEqual(at["Downs"], (60.0, -100.0), "one instance of two named places: both keep their rooms (no fold)")
        self.assertEqual(at["Forest"], (64.0, -96.0))
        self.assertEqual(at["Peak"], (120.0, -40.0))
        self.assertNotIn("cell", self.recipe["named"][0]["mume"], "bake.json's own recipe is left as it is")

    def test_a_hand_move_of_a_world_room_moves_no_anchor(self):
        before = self.fitted(self.rooms)
        apply_positions(self.rooms, {"7": (180.0, -190.0, 0.0), "10": (90.0, -40.0, 0.0)})
        self.assertEqual(self.fitted(self.rooms), before)

    def test_the_report_lists_each_anchor_with_its_distance(self):
        from bake.land.warp import stand_anchors
        rows = {(r["name"], r["space"]): r for r in stand_anchors(self.recipe, mmapper_cells(self.rooms), self.spaces)}
        self.assertEqual(sorted(rows), [("Downs", "space:downs"), ("Forest", "space:downs"), ("Hamlet", "space:hamlet"), ("Town", "space:town")])
        self.assertAlmostEqual(rows[("Town", "space:town")]["distance"], 40.0, places=2)
        self.assertTrue(rows[("Town", "space:town")]["moves"])
        self.assertFalse(rows[("Downs", "space:downs")]["moves"])
        self.assertTrue(rows[("Downs", "space:downs")]["shared"])

    def test_the_warp_takes_arda_to_the_icon(self):
        from bake.land.warp import with_stand_cells
        named = with_stand_cells(self.recipe, mmapper_cells(self.rooms), self.spaces)["named"]
        points = [e for e in named if e["name"] in ("Town", "Hamlet", "Cave", "Peak")]
        sources = [mume_point(mmapper_cells(self.rooms), e["mume"]) for e in points]
        warp = ThinPlate(sources, [(500.0, 900.0), (470.0, 930.0), (530.0, 920.0), (520.0, 910.0)], [0.0] * 4)
        u, v = warp(100.5, -50.0)
        self.assertAlmostEqual(u, 500.0, places=3)
        self.assertAlmostEqual(v, 900.0, places=3)


if __name__ == "__main__":
    unittest.main()
