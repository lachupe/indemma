"""side_scree: a ridge's or escarpment's side the land does not close keeps its scree only at the foot of a real rise; on level land its own
named kind (side_compose's fine_open), on a drop its course at the room's rim (decided by Fable, 2026-11-22; MAPEDIT.624, 677, 690, 703, 751).

    python3 -m unittest tests.test_side_scree
"""
import random
import unittest

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_pieces as sp
from bake.side_pieces import side_scree as scree
from tests.test_side_pieces import border, flat_ground, land


def side(ground):
    rooms, edges = border("FIELD", "", 1)
    world = pw.make_world(rooms)
    world["plates"] = {}
    composed = sc.compose(world, edges)
    key = edges[0]["key"]      # g0's north side, on y = 8
    return sp.geo_of(world, edges[0], composed["sides"][key], composed["runs"])


class Shape(unittest.TestCase):
    def test_level_rise_and_dip(self):
        self.assertEqual(scree.shape(side(flat_ground()), flat_ground()), "level")
        rise = land(lambda X, Y: 10.0 + np.clip(Y - 8.0, 0.0, None))         # the land climbs north of the line
        self.assertEqual(scree.shape(side(rise), rise), "rise")
        dip = land(lambda X, Y: 10.0 - np.clip(Y - 8.0, 0.0, None))          # it falls away north of the line
        self.assertEqual(scree.shape(side(dip), dip), "dip")

    def test_a_course_on_a_drop_stands_at_the_rim(self):
        dip = land(lambda X, Y: 10.0 - 2.0 * np.clip(Y - 8.5, 0.0, None))
        g = side(dip)
        ps = [sp.make(g, random.Random(1), "scree", "core", u, 0.9, v) for u, v in ((3.0, g.hi), (8.0, g.lo), (12.0, 0.0))]
        for p in scree.to_rim(g, ps, dip):
            here = float(dip.at(np.array([p.x]), np.array([p.y]))[0])
            self.assertGreaterEqual(here, 10.0 - scree.RIM - 1e-6)


class Compose(unittest.TestCase):
    def test_a_ridge_side_keeps_the_closure_its_words_name_for_level_land(self):
        rooms = {"g%d" % x: {"x": x, "y": 0, "z": 0, "terrain": "FIELD", "region": "r", "floor": 10.0,
                             "text": "To the north a stone wall makes further travel impossible."} for x in range(4)}
        edges = [dict(sc_closed(r, "north"), coarse="ridge:x") for r in rooms] + [sc_closed(r, "south") for r in rooms]
        world = pw.make_world(rooms)
        world["plates"] = {}
        result = sc.compose(world, edges)
        rec = result["sides"]["g1:north|"]
        self.assertIn(rec["fine"], sc.FOOT_KINDS["ridge"])
        self.assertEqual(rec.get("fine_open"), "drystone_wall")
        plain = sc.compose(world, [dict(e, coarse="ridge:x") if e["dir_a"] == "north" else e for e in
                                   [sc_closed(r, s) for r in rooms for s in ("north", "south")]])
        self.assertTrue(all("fine_open" not in r or r["fine_open"] == "drystone_wall" for r in plain["sides"].values()))

    def test_a_level_ridge_side_lays_its_own_kind_and_a_rise_keeps_the_scree(self):
        rooms = {"g%d" % x: {"x": x, "y": 0, "z": 0, "terrain": "FIELD", "region": "r", "floor": 10.0, "text": ""} for x in range(4)}
        edges = [dict(sc_closed(r, "north"), coarse="ridge:x") for r in rooms] + [sc_closed(r, "south") for r in rooms]
        world = pw.make_world(rooms)
        world["plates"] = {}
        composed = sc.compose(world, edges)
        doc = {"sides": {k: (dict(r, fine="scree", fine_open="drystone_wall") if "coarse" in r else r) for k, r in composed["sides"].items()},
               "runs": composed["runs"]}
        for ground, want in ((flat_ground(), "drystone_wall"), (land(lambda X, Y: 10.0 + 0.8 * np.clip(Y - 8.0, 0.0, None)), "scree")):
            result = sp.run(world, edges, doc, ground)
            kinds = {p.kind for k, ps in result["pieces"].items() if k.endswith("north|") for p in ps if p.role in ("core", "hero")}
            self.assertIn(want, kinds, want)


def sc_closed(rid, side_):
    return {"a": rid, "b": "", "dir_a": side_, "dir_b": "", "kind": "closed", "key": "%s:%s|" % (rid, side_), "closure_a": {"kind": "none"}}


if __name__ == "__main__":
    unittest.main()
