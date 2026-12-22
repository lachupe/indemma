"""T2 (FIX.793): no dungeon kit where a face states another kit. A rock kit's face (cut_rock, dwarven_cut, orcish: base natural) on a side laid
worked takes its kit's base piece, the cave kit's; an open way through stone takes its kit's own arch. Rules, no map state."""
from __future__ import annotations

import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.side_pieces import side_kits as sk  # noqa: E402

PLAIN = ["", -1.0, "", [1.0, 1.0, 1.0]]
ROWS = {"t2_rock": {"base": "natural", "files": {"wall": "t2_rock/wall"}},
        "t2_worked": {"base": "worked", "files": {"wall": "t2_worked/wall", "gate": "t2_worked/gate"}}}


class NoDungeonWhereAKitIsStated(unittest.TestCase):
    def setUp(self):
        self.saved = dict(sk.TABLE)
        sk.TABLE.update(ROWS)

    def tearDown(self):
        sk.TABLE.clear()
        sk.TABLE.update(self.saved)

    def test_a_rock_kits_face_on_a_worked_side_is_the_cave_kits_never_the_dungeons(self):
        got = sk.file_of(sk.WALL, {"look": PLAIN, "kit": "t2_rock", "family": "worked"}, "a:north|b:south", "b", 0)
        self.assertTrue(got.startswith(sk.wall_kits.packs()["natural"] + "/"), got)

    def test_a_face_falls_to_the_pack_the_edge_bake_gives_it(self):
        """r8a (finding 8): the pack a face's slot falls to is the face's `pack` (KitFace.face_pack(), written by the edge bake; the way's piece
        falls to the same), else its kit's base pack (the kit's stand-in), else the bake stops."""
        self.assertEqual(sk.own_module(sk.WALL, {"pack": sk.wall_kits.packs()["natural"], "kit": "", "family": "worked"}, "k", "a"), "%s/%s" % (sk.wall_kits.packs()["natural"], sk.WALL))
        self.assertEqual(sk.own_module(sk.WALL, {"pack": sk.wall_kits.packs()["worked"], "kit": "", "family": "worked"}, "k", "a"), "%s/%s" % (sk.wall_kits.packs()["worked"], sk.WALL))
        self.assertEqual(sk.own_module(sk.WALL, {"pack": "", "kit": "t2_worked", "family": "worked"}, "k", "a"), "%s/%s" % (sk.wall_kits.packs()["worked"], sk.WALL))
        self.assertEqual(sk.own_module(sk.WALL, {"pack": "", "kit": "t2_rock", "family": "worked"}, "k", "a"), "%s/%s" % (sk.wall_kits.packs()["natural"], sk.WALL))
        with self.assertRaises(sk.NoKit):
            sk.own_module(sk.WALL, {"pack": "", "kit": "", "family": "worked"}, "k", "a")


class DoorlessReadsTheEdge(unittest.TestCase):
    """r8a (finding 1): doorless() decides nothing: for every case KitFace.doorway() covers (tests/edge_kinds_smoke.gd doorway_owner(): a prop,
    a stone closure, a road through a kit's wall, a mouth, a door, a gap) it returns the edge's annotated doorway as it is."""

    def test_doorless_is_the_edges_doorway(self):
        doorways = ({"piece": "", "file": "", "family": "worked", "kit": "dwarven", "arch": "wallkits/dwarven/gate"},
                    {"piece": "gate", "file": "wallkits/dwarven/gate", "family": "worked", "kit": "dwarven", "arch": "wallkits/dwarven/gate", "of": "gate"},
                    {"piece": "gate_rock", "file": "cavekit/gate-rock", "family": "natural", "kit": "", "arch": "", "of": "gate_rock"},
                    {"piece": "gate", "file": "dungeonkit/gate", "family": "worked", "kit": "", "arch": "dungeonkit/gate", "of": "gate"},
                    {"piece": "", "file": "", "family": "worked", "kit": "", "arch": ""})
        extras = ({}, {"doorway_prop": {"kind": "archway", "dropped": False}}, {"closure_a": {"kind": "stone"}}, {"door": {"family": ""}},
                  {"through": True})
        for kind in sk.WAY_KINDS:
            for way in doorways:
                for extra in extras:
                    e = {"kind": kind, "doorway": dict(way), **extra}
                    self.assertEqual(sk.doorless(e), way, (kind, way, extra))


# The other choosers of a way's piece and of the pack a face falls to are forbidden by shape in docs/contracts/facts.json `wall.wears`
# (tools/facts.py check, tests/test_fact_owners.py): one list, not a second copy here (r8a).


if __name__ == "__main__":
    unittest.main()
