from __future__ import annotations

import os
import sys
import tempfile
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.room_tiles import export, kinds, packed, produce  # noqa: E402
from bake.shared import game_file  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from bake.tiles import pack  # noqa: E402

STEP = 0.5 / pack.QUANTUM + 1e-6
CODE = "c" * 64
DATA = "data/world/bake.json=" + "d" * 16


def ground_emit(cell, key, points, frame="world", storey=0):
    n = len(points)
    row = {"key": key, "vertex": np.asarray(points, np.float32).tobytes(), "normal": np.tile([0.0, 1.0, 0.0], (n, 1)).astype(np.float32).tobytes(),
           "index": np.arange(n - n % 3, dtype=np.int32).tobytes()}
    record = game_file.encode({"batches": [{"part": "ground", "record": {"room": 1}}]}, native=True)
    return game_file.encode({"frame": frame, "storey": storey, "cell": list(cell), "batches": [row], "record": record}, native=True)


def trees_emit(count):
    rows = [{"kind": "full|own|tree_oak", "own": count, "extra": 0, "position": [[float(k), 0.0, 1.0] for k in range(count)],
             "yaw": [0.5] * count, "scale": [1.0] * count, "rise": [1.0] * count, "colour": [[0.5, 0.5, 0.5]] * count,
             "class": [1] * count, "rank": [k for k in range(count)], "start": [0.0] * count}]
    return game_file.encode({"record": game_file.encode({"models": {}, "marks": {}}, native=True), "rows": rows}, native=True)


def room(id_, cell, points, stamp, key="ground|land", storey=0, trees=0, asks=()):
    families = {"ground": {"stamp": stamp, "emit": ground_emit(cell, key, points, storey=storey)}}
    if trees:
        families["trees.full"] = {"stamp": stamp + "t", "emit": trees_emit(trees)}
    return {"id": id_, "frame": "world", "storey": storey, "cell": list(cell), "asks": list(asks), "overlay": b"\x01" * 8, "families": families}


class RoomTilesStore(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.mkdtemp()
        self.store = Store(os.path.join(self.folder, "pieces.sqlite"))
        self.addCleanup(self.store.close)
        rng = np.random.default_rng(3)
        self.points = {r: rng.uniform(-8.5, 8.5, (9, 3)) for r in ("10", "11", "12", "13")}
        self.rooms = [room("10", (0, 0), self.points["10"], "a10", trees=3, asks=[[1, False, "north", "10", ""]]),
                      room("11", (7, -1), self.points["11"], "a11", key="ground|rock"),
                      room("12", (8, 0), self.points["12"], "a12"),
                      room("13", (0, 0), self.points["13"], "a13", storey=1)]
        self.said = []

    def produce(self, rooms):
        seen = set()
        produce.put_chunk(self.store, rooms, CODE, seen, DATA)
        produce.sweep(self.store, seen)
        with self.store.tx() as tx:
            tx.put(kinds.FILE, "code", {"src/x.gd": "ab" * 32}, produce.STEP)
            tx.put(kinds.FILE, "dial", "cd" * 32, produce.STEP)

    def bake(self, rooms):
        self.produce(rooms)
        redone = packed.run(self.store, say=self.said.append)
        written = export.run(self.store, self.folder, say=self.said.append)
        return redone, written, pack.read_rooms_file(os.path.join(self.folder, kinds.OUT))

    def test_pieces_to_tiles_to_file_read_back(self):
        _, written, made = self.bake(self.rooms)
        self.assertTrue(written)
        self.assertEqual(sorted(r[0] for r in made.rooms), [10, 11, 12, 13])
        self.assertEqual(len(made.tiles), 4)
        self.assertEqual(made.stamps["dial"], "cd" * 32)
        for row in made.rooms:
            tile = pack.read_tile(made.tile(row[1]), variant=True)
            materials = tile[pack.KEYS][0]
            records, batches = tile[pack.GEOMETRY]
            mine = [b for b in batches if b["room"] == row[2]]
            self.assertEqual(len(mine), 1)
            self.assertTrue(np.allclose(mine[0]["points"], self.points[str(row[0])], atol=STEP))
            self.assertIn(materials[mine[0]["material"]], ("ground|land", "ground|rock"))
            slots = game_file.decode(records[row[2]])
            self.assertEqual(game_file.decode(slots[0])["batches"][0]["part"], "ground")
        ten = made.room(10)
        self.assertEqual(ten[3], kinds.FAMILY_BITS["ground"] | kinds.FAMILY_BITS["trees.full"])
        self.assertEqual(made.asks[ten[4]:ten[4] + ten[5]], [(1, False, "north", 10, pack.NO_ROOM_ID)])
        self.assertEqual(len(pack.read_tile(made.tile(ten[1]), variant=True)[pack.PLACEMENTS][0]["position"]), 3)

    def test_a_tile_s_keys_are_its_own(self):
        _, _, made = self.bake(self.rooms)
        twelve = made.room(12)
        self.assertEqual(pack.read_tile(made.tile(twelve[1]), variant=True)[pack.KEYS][0], ["ground|land"])

    def test_nothing_changed_wakes_nothing(self):
        self.bake(self.rooms)
        redone, written, _ = self.bake(self.rooms)
        self.assertEqual(redone, 0)
        self.assertFalse(written)

    def test_a_one_room_edit_redoes_its_tile_alone(self):
        self.bake(self.rooms)
        moved = dict(self.rooms[2], families={"ground": {"stamp": "b12", "emit": ground_emit((8, 0), "ground|land", self.points["12"] + 1.0)}})
        redone, written, made = self.bake(self.rooms[:2] + [moved] + self.rooms[3:])
        self.assertEqual(redone, 1)
        self.assertTrue(written)
        twelve = made.room(12)
        batches = pack.read_tile(made.tile(twelve[1]), variant=True)[pack.GEOMETRY][1]
        self.assertTrue(np.allclose(batches[0]["points"], self.points["12"] + 1.0, atol=STEP))

    def test_a_room_moved_to_another_tile_redoes_both(self):
        self.bake(self.rooms)
        moved = room("12", (0, 0), self.points["12"], "m12")
        redone, _, made = self.bake(self.rooms[:2] + [moved] + self.rooms[3:])
        self.assertEqual(redone, 2)
        self.assertEqual(len(made.tiles), 3)

    def test_a_room_gone_is_gone_from_the_file(self):
        self.bake(self.rooms)
        _, _, made = self.bake(self.rooms[:3])
        self.assertIsNone(made.room(13))
        self.assertEqual(len(made.tiles), 3)

    def test_resume_after_a_kill_produces_only_what_is_missing(self):
        produce.put_chunk(self.store, self.rooms[:2], CODE, set(), DATA)
        kept = produce.kept_stamps(self.store, CODE, DATA)
        self.assertEqual(kept, {"10|ground": "a10", "10|trees.full": "a10t", "11|ground": "a11"})
        self.assertEqual(produce.kept_stamps(self.store, "other code", DATA), {})
        self.assertEqual(produce.kept_stamps(self.store, CODE, "data/vocab/x.json=" + "0" * 16), {})

    def test_the_stamps_reach_godot_as_variant_bytes(self):
        self.produce(self.rooms)
        held = game_file.decode(game_file.encode(produce.kept_stamps(self.store, CODE, DATA)))
        self.assertEqual(held["13|ground"], "a13")


if __name__ == "__main__":
    unittest.main()
