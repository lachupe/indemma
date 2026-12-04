"""T2 (FIX.793): no dungeon kit where a face states another kit. A rock kit's face (cut_rock, dwarven_cut, orcish: base natural) on a side laid
worked takes its kit's base piece, the cave kit's; an open way through stone takes its kit's own arch. Rules, no map state."""
from __future__ import annotations

import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake import side_kits as sk  # noqa: E402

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
        got = sk.file_of("worked", sk.WALL, {"look": PLAIN, "kit": "t2_rock"}, "a:north|b:south", "b", 0)
        self.assertTrue(got.startswith(sk.CAVE_PACK + "/"), got)

    def test_an_open_way_through_stone_takes_its_kits_own_arch(self):
        e = {"doorway": {"kit": "t2_worked", "piece": ""}, "kind": "open", "closure_a": {"kind": "stone"}}
        self.assertEqual(sk.doorless(e, "worked")["file"], sk.WALLKITS + "t2_worked/gate")


if __name__ == "__main__":
    unittest.main()
