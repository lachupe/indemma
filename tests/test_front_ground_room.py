import os
import sys
import types
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.edges import door_sites as ds  # noqa: E402
from bake.planes import building_fronts as bf  # noqa: E402
from bake.planes import footprint_levels  # noqa: E402
from bake.planes import mouth_land as ml  # noqa: E402
from bake.planes import planes_faces as pf  # noqa: E402
from bake.shared import ctx  # noqa: E402
from bake.shared.grid import FINE, east_cells, north_cells  # noqa: E402
from bake.surface import surface_cuts, surface_io  # noqa: E402

BOX = {"west": 0, "east": 11, "south": 0, "north": 11}
SHAPE = (12 * FINE, 12 * FINE)
FOOT = (6, 5)
OWN = 10.0
RECTS = {"1": (4.5, 4.5, 1.0, 1.0), "2": (5.5, 3.5, 1.0, 1.0)}
MIDDLES = {"1": (5.0, 5.0), "2": (6.0, 4.0)}


def portal(room, side, cells, front=False, icon="chapel"):
    return {"room": room, "dir": side, "to": "9", "display": "portal", "icon": icon, "by": "front" if front else "hand", "front": front,
            "cells": [tuple(c) for c in cells]}


def spaces(ground="2", cells=(FOOT,)):
    out = {"front": "1", "footprint": [FOOT], "portals": [portal("1", "east", cells, True), portal("2", "west", [], icon="")]}
    return {"s": dict(out, **({"ground_room": ground} if ground else {}))}


def points():
    jj, ii = np.mgrid[0:SHAPE[0], 0:SHAPE[1]]
    return east_cells(BOX, ii), north_cells(BOX, jj)


def core(room):
    x, y = MIDDLES[room]
    i0, j0 = int((x - 0.25 + 0.5) * FINE), int((BOX["north"] + 0.5 - y - 0.25) * FINE)
    return [i0, i0 + FINE // 2, j0, j0 + FINE // 2]


def rooms_doc(ground):
    return {"1": {"floor": OWN, "core": core("1")}, "2": {"floor": ground, "core": core("2")}}


def plates(ground):
    return {room: {"c": list(MIDDLES[room]), "f": floor, "tilt": [0.0, 0.0], "part": [16.0, 16.0]} for room, floor in (("1", OWN), ("2", ground))}


class Chain:
    def __init__(self, ground, stated="2", land=OWN + 1.0):
        self.ways = surface_io.surface_entrances(spaces(stated))
        self.doors = ds.doors_of(self.ways, RECTS)
        self.rooms, self.plates = rooms_doc(ground), plates(ground)
        self.ex, self.ny = points()
        self.fine = np.full(SHAPE, land, np.float32)
        for room, (i0, i1, j0, j1) in ((r, e["core"]) for r, e in self.rooms.items()):
            self.fine[j0:j1, i0:i1] = self.rooms[room]["floor"]
        self.dry = np.zeros(SHAPE, bool)
        self.on_foot = (np.abs(self.ex - FOOT[0]) < 0.5) & (np.abs(self.ny - FOOT[1]) < 0.5)

    def opening(self):
        named = {room: {"id": room, "cx": x, "cy": y, "w": 16.0, "h": 16.0} for room, (x, y) in MIDDLES.items()}
        context = types.SimpleNamespace(entrances=self.ways, portal_sides={(w["room"], w["side"][0]): w for w in self.ways}, gem_sides=set())
        weight, target, records = pf.door_openings(context, named, {r: (e["floor"], 0.0, 0.0) for r, e in self.rooms.items()}, None, set(named),
                                                   self.ex, self.ny, np.full(SHAPE, -1), self.fine)
        self.fine = (self.fine + weight * (target - self.fine)).astype(np.float32)
        return weight, target, records

    def hold(self):
        return ds.hold(self.fine, BOX, self.doors, self.rooms, wet=self.dry)

    def seat(self):
        front = {"key": "1:e|9:x", "room": "1", "side": "e", "piece": "chapel", "hand": {"along": 0.0, "width": 9.0, "depth": 8.0}}
        front.update({k: d[k] for d in self.doors if d["room"] == "1" for k in ("ground_room",) if k in d})
        cores = [(room, e["core"]) for room, e in self.rooms.items()]
        return bf.lay_all([front], self.plates, self.fine, BOX, self.dry, cores, [], np.zeros(SHAPE, bool))[0]

    def faults(self):
        return ds.faults(self.fine, BOX, self.doors[:1], self.rooms, self.dry)


class Which(unittest.TestCase):
    def test_only_a_way_with_cells_on_the_footprint_names_the_ground_room(self):
        self.assertEqual([w.get("ground_room") for w in surface_io.surface_entrances(spaces())], ["2", None])
        self.assertEqual([w.get("ground_room") for w in surface_io.surface_entrances(spaces(cells=[(9, 9)]))], [None, None])
        self.assertTrue(all("ground_room" not in w for w in surface_io.surface_entrances(spaces(ground=None))))
        self.assertEqual([d.get("ground_room") for d in ds.doors_of(surface_io.surface_entrances(spaces()), RECTS)], ["2", None])

    def test_a_ground_room_with_no_floor_leaves_the_rooms(self):
        floors = {"1": OWN, "2": 12.0}
        self.assertEqual(ds.level_of({"room": "1", "ground_room": "2"}, floors.get), 12.0)
        self.assertEqual(ds.level_of({"room": "1", "ground_room": "7"}, floors.get), OWN)
        self.assertEqual(ds.level_of({"room": "1"}, floors.get), OWN)

    def test_the_slope_to_the_line_can_be_walked(self):
        out = np.linspace(-8.0, 8.0, 321)
        for level in (OWN + 2.6, OWN - 2.6):
            rise = ds.approach(OWN, level, out, 8.0)
            self.assertTrue(np.all(rise[out <= -ds.RISE_IN] == OWN))
            self.assertTrue(np.allclose(rise[out >= -ds.PAD_IN], level))
            self.assertLess(float(np.abs(np.diff(rise) / np.diff(out)).max()), 1.0)


class OneLevel(unittest.TestCase):
    def test_the_opening_covers_the_footprint_at_the_ground_rooms_floor(self):
        for ground in (OWN + 2.0, OWN - 2.0):
            chain = Chain(ground)
            weight, target, records = chain.opening()
            self.assertTrue(np.all(weight[chain.on_foot] == 1.0), ground)
            self.assertTrue(np.allclose(target[chain.on_foot], ground + 0.05), ground)
            self.assertEqual(records[0]["floor"], ground)

    def test_a_way_with_no_ground_room_keeps_its_rooms_floor(self):
        chain = Chain(OWN + 2.0, stated=None)
        weight, target, records = chain.opening()
        self.assertTrue(np.allclose(target[weight > 0], OWN + 0.05))
        self.assertEqual(records[0]["floor"], OWN)
        chain.hold()
        row = chain.seat()
        self.assertNotIn("rise", row)
        self.assertEqual(chain.faults(), [])

    def test_every_writer_and_the_space_agree(self):
        for ground in (OWN + 2.6, OWN + 2.0, OWN - 2.0):
            chain = Chain(ground)
            level = footprint_levels.level_of({"by": "cells", "front": "1", "ground_room": "2", "footprint": [FOOT]}, chain.rooms, {}, {}, None, None)[0]
            _weight, _target, records = chain.opening()
            self.assertAlmostEqual(records[0]["floor"], level)
            chain.hold()
            self.assertEqual(chain.faults(), [], ground)
            row = chain.seat()
            self.assertNotIn("unlaid", row)
            self.assertAlmostEqual(OWN + row["rise"], level, places=4)
            self.assertAlmostEqual(bf.written(row)["rise"], row["rise"])
            self.assertEqual(chain.faults(), [], ground)
            body = chain.on_foot & (np.abs(chain.ny - FOOT[1]) * 16.0 < row["width"] / 2.0) & ((chain.ex - 5.5) * 16.0 < row["depth"])
            self.assertTrue(np.allclose(chain.fine[body], level, atol=0.06), ground)

    def test_a_threshold_left_at_the_rooms_floor_is_a_fault(self):
        chain = Chain(OWN + 2.0)
        chain.fine[:] = OWN
        self.assertEqual([f[:2] for f in chain.faults()], [("1", "east")])

    def test_a_deck_room_and_a_ground_room_together(self):
        front = {"room": "1", "side": "e", "ground_room": "2"}
        plate, rise = bf.standing_plate(front, plates(12.0), {"1": 10.5})
        self.assertAlmostEqual(ml.door_floor(plate), 12.0)
        self.assertAlmostEqual(rise, 1.5)
        plate, rise = bf.standing_plate({"room": "1", "side": "e"}, plates(12.0), {"1": 10.5})
        self.assertAlmostEqual(ml.door_floor(plate), 10.5)
        self.assertEqual(rise, 0.0)

    def test_a_portal_doors_niche_is_at_the_same_floor(self):
        held = ctx.fork_context().snapshot()
        self.addCleanup(ctx.fork_context().install, held)
        ctx.fork_context().install({"box": BOX})
        rooms = {"1": {"id": "1", "cx": 5.0, "cy": 5.0, "w": 16.0, "h": 16.0, "f": OWN}, "2": {"id": "2", "f": 12.0}}
        for stated, level in (("2", 12.0), (None, OWN)):
            way = surface_io.surface_entrances(spaces(stated))[0]
            context = types.SimpleNamespace(rooms=rooms, portal_sides={("1", "e"): way})
            self.assertAlmostEqual(surface_cuts.door_area(context, rooms["1"], "e", OWN)["level"], level + 0.05)


if __name__ == "__main__":
    unittest.main()
