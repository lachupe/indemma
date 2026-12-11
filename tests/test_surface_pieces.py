"""The release surface's parts as pieces of the store (FEAT.517 B1, bake/shared/surface_pieces.py): the tiles, the borders' relief per room, the
crags' and the blades' row bands. A part is read back only where the hash of what it reads is its piece's, so a surface made on a primed
store is the bytes of one made on an empty store, and an edit computes again only the parts whose inputs it moved.

    python3 -m unittest tests.test_surface_pieces
"""
import os
import sys
import tempfile
import unittest

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake.surface import surface_bake as sb
from bake.shared import surface_pieces  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from bake.surface.surface_tile import decode_tile, encode_tile  # noqa: E402

BOX = {"west": 0, "east": 95, "south": 0, "north": 11}


def room(i, x, y, f, terrain="HILLS"):
    return {"id": i, "x": x, "y": y, "terrain": terrain, "f": f, "exits": [], "sides": "FFFF", "name": "A Rocky Hill"}


def rooms(edit=None):
    out = [room(str(x), x, 4 + (x // 3) % 3, 10.0 + 0.2 * x + 2.0 * ((x // 3) % 2), "MOUNTAINS" if x % 9 == 0 else "HILLS") for x in range(4, 92, 3)]
    for a, b in list(zip(out[:4], out[1:5])) + list(zip(out[-5:-1], out[-4:])):     # two FLOW networks, one at each end
        a["exits"].append(("east", [b["id"]], ["FLOW"]))
    if edit is not None:
        out[edit]["f"] += 1.5
    return out


RIVERS = [{"id": "T.1", "points": [(5.0, 1.0), (9.0, 1.0), (13.0, 1.0)], "width": 0.5},
          {"id": "T.2", "points": [(80.0, 1.0), (85.0, 1.0), (90.0, 1.0)], "width": 0.5}]


def surface(store, folder, rooms_):
    """before_notch() on a made-up map with its pieces in `store`: (h's bytes, {kind: {key: bytes}} the store holds after it)."""
    keep = {"dir": folder, "from": None, "bake": None, "touched": None, "store": store}
    state = sb.before_notch(sb.synthetic(BOX, rooms_, land=10.0, rivers=[dict(r) for r in RIVERS]), "release", 1, lambda m: None, None, None, keep)
    with store.tx() as tx:
        held = {kind: tx.all_bytes(kind) for kind in (surface_pieces.TILE, surface_pieces.BORDER, surface_pieces.CRAG, surface_pieces.BLADE,
                                                      surface_pieces.RIVER, surface_pieces.DRAIN)}
    return state["h"].tobytes(), held


class SurfacePieces(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)

    def store(self, name):
        s = Store(os.path.join(self.dir.name, name + ".sqlite"))
        self.addCleanup(s.close)
        return s

    def test_a_tile_round_trips(self):
        h = np.arange(12, dtype=np.float32).reshape(3, 4)
        ch, cv, held = np.eye(3, 3, dtype=bool), np.ones((2, 4), bool), np.arange(4, dtype=np.uint8).reshape(2, 2)
        data = surface_pieces.wrap("a" * 64, encode_tile((8, 11, 16, 20), h, ch, cv, held))
        self.assertIsNone(surface_pieces.unwrap(data, "b" * 64), "another inputs hash: no result")
        win, *arrays = decode_tile(surface_pieces.unwrap(data, "a" * 64))
        self.assertEqual(win, (8, 11, 16, 20))
        for a, b in zip(arrays, (h, ch, cv, held)):
            self.assertEqual(a.tobytes(), b.tobytes())

    def test_an_edit_on_a_primed_store_is_the_cold_surface(self):
        primed = self.store("primed")
        h0, p0 = surface(primed, self.dir.name, rooms())
        self.assertTrue(all(p0[kind] for kind in (surface_pieces.TILE, surface_pieces.BORDER, surface_pieces.BLADE, surface_pieces.RIVER,
                                                  surface_pieces.DRAIN)), "every kind is put")
        self.assertEqual(surface(primed, self.dir.name, rooms()), (h0, p0), "the same inputs: the same bytes, the same pieces")
        h1, p1 = surface(primed, self.dir.name, rooms(edit=0))
        cold_h, cold_p = surface(self.store("cold"), self.dir.name, rooms(edit=0))
        self.assertEqual(h1, cold_h, "incremental == cold, bytes")
        self.assertEqual(p1, cold_p, "every piece the same bytes")
        moved = {kind: sum(1 for k in p1[kind] if p1[kind][k] != p0[kind].get(k)) for kind in p1}
        self.assertLess(moved[surface_pieces.BORDER], len(p1[surface_pieces.BORDER]), "an edit at the west end moves only the rooms near it")
        self.assertLess(moved[surface_pieces.TILE], len(p1[surface_pieces.TILE]))
        self.assertLess(moved[surface_pieces.DRAIN], len(p1[surface_pieces.DRAIN]), "the east network keeps its piece")

    def test_the_pieces_leave_nothing_on_the_context(self):
        # the run's pieces (kept bytes, digests, held cores) stay off the fork context: its snapshot (the surface's resume, the constraints
        # cache) and the next build are the same with a store or without one
        from bake.shared import ctx
        sb.before_notch(sb.synthetic(BOX, rooms(), land=10.0, rivers=[dict(r) for r in RIVERS]), "release", 1, lambda m: None, None, None, None)
        plain = set(vars(ctx.fork_context()))
        surface(self.store("names"), self.dir.name, rooms())
        self.assertEqual(set(vars(ctx.fork_context())), plain)


if __name__ == "__main__":
    unittest.main()
