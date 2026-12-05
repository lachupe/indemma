"""The release surface's tiles as pieces of the store (FEAT.517 B1, bake/surface_tile.py encode_tile(), surface_bake.tile_pieces()):
a tile is read back only where the hash of everything it reads is the piece's, so a bake on a primed store gives the same bytes as a
bake on an empty one, and an edit solves only the tiles whose inputs it moved.

    python3 -m unittest tests.test_surface_tile_pieces
"""
import os
import sys
import tempfile
import unittest

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake import surface_bake as sb  # noqa: E402
from bake.store import Store  # noqa: E402
from bake.surface_tile import decode_tile, encode_tile  # noqa: E402

BOX = {"west": 0, "east": 95, "south": 0, "north": 7}


def room(i, x, y, f):
    return {"id": i, "x": x, "y": y, "terrain": "FIELD", "f": f, "exits": [], "sides": "FFFF", "name": "A Field"}


def rooms(edit=None):
    out = [room(str(x), x, 3, 10.0 + 0.2 * x) for x in range(4, 92, 3)]
    if edit is not None:
        out[edit]["f"] += 1.5
    return out


def solve(store, rooms_):
    """One surface solve of the tiles: (blended h bytes, {key: piece bytes} the store holds after it, tiles solved)."""
    C = sb.build_constraints(sb.synthetic(BOX, rooms_, land=10.0), 1, lambda m: None)
    inputs = {"fine_old": np.full((C.rows, C.columns), 10.0, np.float16)}
    d = sb.tile_pieces(C, store)
    h, _, stats = sb.solve_all(C, inputs, "release", 1, lambda m: None)
    solved = len(C.solved_tiles)
    sb.put_tile_pieces(C, d, lambda m: None)
    with store.tx() as tx:
        pieces = tx.all_bytes(sb.TILE_KIND)
    return h.tobytes(), pieces, solved, len(stats)


class TilePieces(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)

    def store(self, name):
        s = Store(os.path.join(self.dir.name, name + ".sqlite"))
        self.addCleanup(s.close)
        return s

    def test_the_bytes_round_trip(self):
        h = np.arange(12, dtype=np.float32).reshape(3, 4)
        ch, cv = np.eye(3, 3, dtype=bool), np.ones((2, 4), bool)
        data = encode_tile("a" * 64, (8, 11, 16, 20), h, ch, cv)
        got = decode_tile(data)
        self.assertEqual(got[:2], ("a" * 64, (8, 11, 16, 20)))
        for a, b in zip(got[2:], (h, ch, cv)):
            self.assertEqual(a.tobytes(), b.tobytes())
        self.assertEqual(data, encode_tile("a" * 64, (8, 11, 16, 20), h, ch, cv))
        self.assertIsNone(decode_tile(b"other"))

    def test_an_edit_on_a_primed_store_is_the_cold_bake(self):
        primed = self.store("primed")
        h0, _, solved0, tiles = solve(primed, rooms())
        self.assertEqual(solved0, tiles, "a new store solves every tile")
        again = solve(primed, rooms())
        self.assertEqual((again[0], again[2]), (h0, 0), "the same inputs: every tile read back, the same bytes")
        h1, pieces1, solved1, _ = solve(primed, rooms(edit=0))
        cold_h, cold_pieces, _, _ = solve(self.store("cold"), rooms(edit=0))
        self.assertEqual(h1, cold_h, "incremental == cold, bytes")
        self.assertEqual(pieces1, cold_pieces, "every tile piece the same bytes")
        self.assertGreater(solved1, 0)
        self.assertLess(solved1, tiles, "an edit at the west end solves only the tiles whose inputs it moved")


if __name__ == "__main__":
    unittest.main()
