"""bake/shared/tile_pieces.py: tiles solved again only where an input piece they read changed (FEAT.517, worker B2).

    python3 -m unittest tests.test_tile_pieces
"""
import os
import sys
import tempfile
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import store as store_mod  # noqa: E402
from bake.shared.store import WrongOwner  # noqa: E402
from bake.shared.tile_pieces import TileRecords, digest_of, window_digest  # noqa: E402
from tests.step_codes import codes  # noqa: E402

TILES = ["a", "b", "c"]
RECT = {"a": (0, 9, 0, 9), "b": (10, 19, 0, 9), "c": (20, 29, 0, 9)}


def meets(rects):
    return {t for t, (a0, a1, b0, b1) in RECT.items() for (c0, c1, d0, d1) in rects if a0 <= c1 and c0 <= a1 and b0 <= d1 and d0 <= b1}


class Records(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.store = store_mod.Store(os.path.join(self.tmp.name, "p.sqlite"))
        self.rooms = {"1": {"floor": digest_of(1.0), "_rect": [2, 3, 2, 3]}, "2": {"floor": digest_of(2.0), "_rect": [22, 23, 2, 3]}}
        self.tile_in = {t: {"w.land": digest_of(t)} for t in TILES}

    def tearDown(self):
        self.store.close()
        self.tmp.cleanup()

    def run_once(self, step="s", code="k", base=None, rooms=None, ctx=None, tile_in=None):
        with codes(dict.fromkeys([step] + ([base] if base else []), code)):
            rec = TileRecords(step, base=base, store=self.store)
        rooms = self.rooms if rooms is None else rooms
        dirty = rec.plan(TILES, rooms=rooms, ctx=ctx or {"box": "1"}, tile_in=tile_in or self.tile_in, meets=meets,
                         room_rect=lambda r: [tuple(x["_rect"]) for x in (rooms.get(r), rec.prev["room"].get(r)) if x])
        replayed = {t: rec.replay_bytes(t) for t in TILES if t not in dirty}
        outcomes = {t: (b"out-" + t.encode()) if t in dirty else (None if rec.source == step else replayed[t]) for t in TILES}
        rec.finish(outcomes)
        return dirty, replayed, rec

    def test_cold_then_nothing_then_one_room(self):
        self.assertEqual(self.run_once()[0], set(TILES))
        dirty, replayed, _ = self.run_once()
        self.assertEqual(dirty, set())
        self.assertEqual(replayed["b"], b"out-b")
        moved = dict(self.rooms, **{"1": dict(self.rooms["1"], floor=digest_of(1.5))})
        dirty, _, rec = self.run_once(rooms=moved)
        self.assertEqual(dirty, {"a"})
        self.assertEqual(rec.why["a"], ["room 1"])

    def test_removed_room_uses_its_kept_rectangle(self):
        self.run_once()
        dirty, _, _ = self.run_once(rooms={"1": self.rooms["1"]})
        self.assertEqual(dirty, {"c"})

    def test_ctx_code_window(self):
        self.run_once()
        self.assertEqual(self.run_once(ctx={"box": "2"})[0], set(TILES))
        self.assertEqual(self.run_once(ctx={"box": "2"}, tile_in=dict(self.tile_in, b={"w.land": "x"}))[0], {"b"})
        self.assertEqual(self.run_once(ctx={"box": "2"}, tile_in=dict(self.tile_in, b={"w.land": "x"}), code="k2")[0], set(TILES))

    def test_base_step_stands_for_last_time(self):
        self.run_once(step="planes.land")
        dirty, replayed, _ = self.run_once(step="planes.world", base="planes.land")
        self.assertEqual(dirty, set())
        self.assertEqual(replayed["a"], b"out-a")
        self.assertEqual(self.store.db.execute("SELECT by FROM piece WHERE kind='planes.world.tile' AND key='a'").fetchone()[0], "planes.world")
        self.assertEqual(self.run_once(step="planes.world2", base="planes.land", code="k9")[0], set(TILES))

    def test_live_parts_checked_where_solved(self):
        self.run_once()
        with codes({"s": "k"}):
            rec = TileRecords("s", store=self.store)
        rec.plan(TILES, rooms=self.rooms, ctx={"box": "1"}, tile_in=self.tile_in, meets=meets)
        self.assertTrue(rec.replay_ok("a", {"w.land": digest_of("a")}))
        self.assertFalse(rec.replay_ok("a", {"w.land": "other"}))

    def test_one_owner_a_kind(self):
        self.run_once(step="s")
        with codes({"t": "k"}):
            rec = TileRecords("t", store=self.store)
        with self.assertRaises(WrongOwner):
            rec.d.put("s.tile", "a", b"x")


    def plan(self, rec):
        return rec.plan(TILES, rooms=self.rooms, ctx={"box": "1"}, tile_in=self.tile_in, meets=meets,
                        room_rect=lambda r: [tuple(x["_rect"]) for x in (self.rooms.get(r), rec.prev["room"].get(r)) if x])

    def test_a_stopped_run_keeps_its_solved_tiles(self):
        self.run_once()
        with codes({"s": "k2"}):
            rec = TileRecords("s", store=self.store)
        self.assertEqual(self.plan(rec), set(TILES))
        rec.keep("a", b"new-a")
        rec.close()
        with codes({"s": "k2"}):
            rec = TileRecords("s", store=self.store)
        self.assertEqual(self.plan(rec), {"b", "c"})
        self.assertEqual(rec.replay_bytes("a"), b"new-a")
        rec.keep("b", b"new-b")
        rec.keep("c", b"new-c")
        rec.finish({"a": None, "b": b"new-b", "c": b"new-c"})
        rec.close()
        dirty, replayed, _ = self.run_once(code="k2")
        self.assertEqual(dirty, set())
        self.assertEqual(replayed, {"a": b"new-a", "b": b"new-b", "c": b"new-c"})

    def test_a_hold_of_other_code_makes_the_next_run_solve_every_tile(self):
        self.run_once()
        with codes({"s": "k2"}):
            rec = TileRecords("s", store=self.store)
        self.plan(rec)
        rec.keep("a", b"other-a")
        rec.close()
        self.assertEqual(self.run_once()[0], set(TILES))
        self.assertEqual(self.store.reader().get_bytes("s.tile", "a"), b"out-a")

    def test_a_first_run_stopped_keeps_its_solved_tiles(self):
        with codes({"s": "k"}):
            rec = TileRecords("s", store=self.store)
        self.plan(rec)
        rec.keep("b", b"out-b")
        rec.close()
        with codes({"s": "k"}):
            rec = TileRecords("s", store=self.store)
        self.assertEqual(self.plan(rec), {"a", "c"})
        rec.close()


class Digests(unittest.TestCase):
    def test_exact_and_windowed(self):
        self.assertNotEqual(digest_of(1.0), digest_of(1.0 + 1e-15))
        self.assertEqual(digest_of({"b": 1, "a": [1, 2]}), digest_of({"a": [1, 2], "b": 1}))
        fine = np.zeros((16, 16), np.float16)
        coarse = np.zeros((4, 4), np.float32)
        edited = fine.copy()
        edited[15, 15] = 1
        self.assertEqual(window_digest(fine, (0, 8, 0, 8), fine.shape), window_digest(edited, (0, 8, 0, 8), fine.shape))
        self.assertNotEqual(window_digest(fine, (8, 16, 8, 16), fine.shape), window_digest(edited, (8, 16, 8, 16), fine.shape))
        c2 = coarse.copy()
        c2[3, 3] = 1
        self.assertEqual(window_digest(coarse, (0, 8, 0, 8), fine.shape), window_digest(c2, (0, 8, 0, 8), fine.shape))
        self.assertNotEqual(window_digest(coarse, (8, 16, 8, 16), fine.shape), window_digest(c2, (8, 16, 8, 16), fine.shape))


if __name__ == "__main__":
    unittest.main()
