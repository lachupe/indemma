"""T2 (FIX.793): no dungeon kit where a face states another kit. A rock kit's face (cut_rock, dwarven_cut, orcish: base natural) on a side laid
worked takes its kit's base piece, the cave kit's; an open way through stone takes its kit's own arch. Rules, no map state."""
from __future__ import annotations

import glob
import os
import re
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
        e = {"doorway": {"kit": "t2_worked", "piece": "", "arch": sk.WALLKITS + "t2_worked/gate"}, "kind": "open", "closure_a": {"kind": "stone"}}
        self.assertEqual(sk.doorless(e)["file"], sk.WALLKITS + "t2_worked/gate")

    def test_a_kit_with_its_own_gate_never_gets_the_dungeon_gate(self):
        """Whatever the edge gives, doorless() names no pack file of its own: only the doorway's `arch` (KitFace.way_piece())."""
        for kind in ("open", "opening", "drawn"):
            for arch in ("", sk.WALLKITS + "t2_worked/gate"):
                e = {"doorway": {"kit": "t2_worked", "piece": "", "family": "worked", "arch": arch}, "kind": kind, "closure_a": {"kind": "stone"}}
                self.assertFalse(sk.doorless(e).get("file", "").startswith(sk.DUNGEON_PACK + "/"), (kind, arch))


HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# A way piece's file made from the side's family's pack (the old default: the dungeon kit's gate wherever a kit's doorway was not the side kit's).
# The one answer is KitFace.way_piece() (src/shared/rooms/kit_face.gd), which the edge bake writes into the edge's `doorway` (its `file`, its `arch`).
PACK_WAY = (re.compile(r'"%s/gate" % PACKS\['), re.compile(r'"%s/%s" % \[str\(CaveRule\.FAMILIES'))
# None left (FIX.793 T2: bake/side_kits.py doorless() reads the doorway's `arch`).
KNOWN: dict = {}


class OneDoorwayResolver(unittest.TestCase):
    def test_no_new_pack_default_for_a_way_piece(self):
        found = {}
        for path in glob.glob(os.path.join(HERE, "bake", "**", "*.py"), recursive=True) + glob.glob(os.path.join(HERE, "src", "**", "*.gd"), recursive=True):
            with open(path, encoding="utf-8") as handle:
                n = sum(1 for line in handle if any(r.search(line) for r in PACK_WAY))
            if n:
                found[os.path.relpath(path, HERE)] = n
        for name, n in found.items():
            self.assertLessEqual(n, KNOWN.get(name, 0), "%s makes a way piece's file from the family's pack: ask KitFace.way_piece() (the edge's doorway)" % name)


if __name__ == "__main__":
    unittest.main()
