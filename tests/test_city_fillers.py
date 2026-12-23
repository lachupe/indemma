import json
import os
import tempfile
import unittest

import numpy as np

from bake.side_pieces import city_fillers as fill
from bake.side_pieces import city_ring
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_pieces as sp
from bake.side_pieces import side_small as sm
from bake.shared import side_key
from bake.shared.grid import CELL_UNITS as CELL

FACE = {"built": True, "cause": "building", "culture": "elven", "face_kit": "elven_house_ruined", "family": "worked", "hewn": False,
        "kit": "elven_house_ruined", "look": "", "pack": "", "palette": "b1ae9b", "plain": False, "roofed": True, "saturation": 0.2, "tint": [1.0, 1.0, 1.0]}
DOOR = {"arch": "wallkits/elven/gate-open", "family": "worked", "file": "wallkits/elven/gate-open", "kit": "elven_house_ruined",
        "opening": {"depth": 1.2, "height": 3.6, "shape": "arch", "width": 1.7}, "piece": "gate_open"}
TABLE = {"frames": {"space:town": {"rooms": {"street": [0.0, 0.0, 1.0, 1.0, 0, 0, 1.0, "bbbb", "open"],
                "house": [-2.0, 0.0, 1.0, 1.0, 0, 0, 1.0, "bbbb", "roofed"], "attic": [-1.0, 0.0, 1.0, 1.0, 1, 0, 1.0, "bbbb", "open"]}}},
         "edges": [{"a": "house", "dir_a": "east", "kit_a": FACE, "key": "house:east|"},
                   {"a": "house", "dir_a": "west", "doorway": DOOR, "key": "house:west|"}]}


def entries(*cells, anchor="street", like="house"):
    folder = tempfile.mkdtemp()
    with open(os.path.join(folder, "fillers_hand.json"), "w", encoding="utf-8") as handle:
        json.dump({"fillers": [{"anchor": anchor, "cells": [list(c) for c in cells], "like": like, "evidence": "test"}]}, handle)
    return folder


class Entries(unittest.TestCase):
    def test_a_cell_under_an_upper_room_takes_a_house_of_the_neighbours_walls(self):
        got = fill.load(entries((-1, 0)), TABLE)
        self.assertEqual([(f["anchor"], f["at"], f["face"]["face_kit"]) for f in got], [("street", (-1, 0), "elven_house_ruined")])

    def test_the_house_takes_the_open_doorway_of_its_kit_toward_the_street_beside_it(self):
        got = fill.load(entries((-1, 0)), TABLE)
        self.assertEqual([(f["door"], f["doorway"]["file"]) for f in got], [("east", "wallkits/elven/gate-open")])
        self.assertEqual([f["door"] for f in fill.load(entries((-1, 1)), TABLE)], [None])

    def test_a_way_climbing_into_the_cell_keeps_its_flight_outside_the_house_and_takes_no_door(self):
        climbed = dict(TABLE, edges=[*TABLE["edges"], {"a": "street", "b": "attic", "kind": "vertical", "dir_a": "up", "dir_b": "down",
                                                       "key": "street:up|attic:down"}])
        got = fill.load(entries((-1, 0)), climbed)[0]
        self.assertEqual((got["inset"]["east"], got["inset"]["west"], got["door"]), (fill.CLIMB_BACK, fill.INSET, None))

    def test_a_cell_with_a_room_an_unknown_anchor_or_a_bare_neighbour_is_refused(self):
        for folder in (entries((-2, 0)), entries((-1, 0), anchor="nobody"), entries((-1, 0), like="street")):
            with self.assertRaises(ValueError):
                fill.load(folder, TABLE)


class House(unittest.TestCase):
    def test_the_house_stands_inside_its_cell_and_is_shown_with_its_anchor(self):
        sk.use({"edges": [], "kit_table": {"elven_house_ruined": {"base": "worked", "files": {"wall": "elven_house_ruined/wall-ruined",
                "wall_detail": "elven_house_ruined/wall-window-empty", "wall_half": "elven_house/wall-half"}, "variants": {},
                "share": 1.0, "own": [1.0, 1.0, 1.0]}}})
        self.addCleanup(sk.use, {"edges": []})
        world = {"rooms": {"street": {"rect": (0.0, 0.0, 1.0, 1.0), "x": 0, "y": 0, "z": 0}}, "fillers": fill.load(entries((-1, 0)), TABLE)}
        ground = sp.Ground(np.full((64, 64), 10.0, np.float32), -4, 4, 8, 8, 8)
        pieces, geos, counts = {}, {}, {"filler_pieces": 0}
        fill.lay(sp, world, ground, {}, counts, pieces, geos)
        self.assertEqual(len(pieces), 4)
        doors = [k for k, ps in pieces.items() if any(p.role == "kit_door" for p in ps)]
        self.assertEqual(doors, [city_ring.ring_key("street", 1, "fill")])
        self.assertEqual({tuple(side_key.rooms_of(k)) for k in pieces}, {("street",)})
        west, south = sp.plan_to_world((-1.0, 0.0))
        for ps in pieces.values():
            self.assertTrue(ps)
            self.assertTrue(all(west < p.x < west + CELL and south < p.y < south + CELL for p in ps))

    def test_a_side_piece_reaching_into_the_house_cell_goes_and_one_outside_stays(self):
        world = {"rooms": {"street": {"rect": (0.0, 0.0, 1.0, 1.0)}}, "fillers": fill.load(entries((-1, 0)), TABLE)}
        ground = sp.Ground(np.full((64, 64), 10.0, np.float32), -4, 4, 8, 8, 8)
        west, south = sp.plan_to_world((-1.0, 0.0))
        flat = sp.Geo("k", (0.0, 0.0), (1.0, 0.0), (0.0, 1.0), -1.0, 1.0, sp.sc.run_course("k", 1, 1.0))
        flat.xy = lambda u, v: (u, v)
        rock = lambda x, y: sp.Piece(flat, "rock", "single", x, y, 1.0, 1.0, 1.0, 0.0, None, 0.0, 0.0, "rock")
        inside = [rock(west + 1.0, south + 8.0), rock(west + CELL + 0.3, south + 8.0), rock(west + 8.0, south + CELL - 0.2)]
        outside = [rock(west + CELL + 1.0, south + 8.0), rock(west + 8.0, south - 1.0)]
        rows = fill.footprints(world, ground)
        self.assertEqual(sm.off_rows(inside + outside, rows, ground), outside)
        g = sp.Geo("k", (west + CELL, south - CELL), (west + CELL, south + 2 * CELL), (1.0, 0.0), -1.0, 1.0, sp.sc.run_course("k", 1, 1.0))
        spans = sm.row_spans(g, rows, ground)
        self.assertAlmostEqual(spans[0][0], CELL, delta=1.0)
        self.assertAlmostEqual(spans[-1][1], 2 * CELL, delta=1.0)


if __name__ == "__main__":
    unittest.main()
