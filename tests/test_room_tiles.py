from __future__ import annotations

import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake import recipe  # noqa: E402
from bake.room_tiles import export, kinds, packed, produce  # noqa: E402
from bake.shared import game_file, keyed_table  # noqa: E402
from bake.shared.store import Store, Tx  # noqa: E402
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


class RoomTilesRecipe(unittest.TestCase):
    def test_every_family_payload_flows_from_producer_to_packer(self):
        payloads = {kinds.payload("1|" + family)[0] for family in kinds.FAMILIES}
        self.assertEqual(payloads, set(kinds.PAYLOADS))
        for kind in payloads:
            self.assertIn(("store", kind), recipe.RELEASE_STEPS["8t"].writes)
            self.assertIn(("store", kind), recipe.RELEASE_STEPS["8tp"].reads)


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

    def test_a_prop_only_room_queues_its_readers_without_a_world_scan(self):
        fact = {"id": "11", "look": {"props": ["lamp"]}}
        with self.store.tx() as tx:
            tx.put(produce.FACT, "mume:11", fact, "rooms")
            tx.put(kinds.IN, "11|props", {"key": "mume:11", "shape": produce.shape(fact)}, produce.STEP)
            tx.put(kinds.IN, "12|trees.full", {"reads": ["11"]}, produce.STEP)
            tx.put(kinds.IN, "13|props", {"reads": ["14"]}, produce.STEP)
            produce.finish(tx, produce.STEP, "initial:file", tx.seq_now(), True)
        with self.store.tx() as tx:
            tx.put(produce.FACT, "mume:11", dict(fact, look={"props": ["mailbox"]}), "rooms")
        with self.store.tx() as tx, patch.object(Tx, "all", side_effect=AssertionError):
            scope, _ = produce.select(tx, produce.STEP, "initial:edit")
            self.assertEqual(scope, {"11", "12"})

    def test_first_prop_on_an_empty_room_uses_field_history_and_rejects_shape_changes(self):
        fact = {"id": "11", "look": {}}
        with self.store.tx() as tx:
            tx.put(produce.FACT, "mume:11", fact, "rooms", fields=True)
            tx.put(kinds.IN, "12|props", {"reads": ["11"]}, produce.STEP)
            produce.finish(tx, produce.STEP, "initial:file", tx.seq_now(), True)
        with self.store.tx() as tx:
            tx.put(produce.FACT, "mume:11", dict(fact, look={"props": ["lamp"]}), "rooms", fields=True)
        with self.store.tx() as tx, patch.object(Tx, "all", side_effect=AssertionError):
            self.assertEqual(produce.select(tx, produce.STEP, "initial:edit")[0], {"11", "12"})
            tx.put(produce.FACT, "mume:11", dict(fact, terrain="FOREST"), "rooms", fields=True)
            self.assertIsNone(produce.select(tx, produce.STEP, "initial:edit")[0])

    def test_props_without_ground_repack_only_the_changed_tile_and_remove_the_last_pose(self):
        def place(x):
            return {"props": {"stamp": str(x), "emit": game_file.encode({"lamp": {"x": x}}, native=True)}}

        self.rooms[1]["families"] = place(2)
        _, _, original = self.bake(self.rooms)
        self.assertEqual(original.room(11)[3], kinds.FAMILY_BITS["props"])
        self.assertEqual(self.bake(self.rooms)[0], 0)
        self.rooms[1]["families"] = place(4)
        redone, written, result = self.bake(self.rooms)
        self.assertEqual(redone, 1)
        self.assertTrue(written)
        row = result.room(11)
        records, batches = pack.read_tile(result.tile(row[1]), variant=True)[pack.GEOMETRY]
        self.assertFalse(batches)
        slots = game_file.decode(records[row[2]])
        self.assertEqual(game_file.decode(slots[kinds.FAMILIES.index("props")]), {"lamp": {"x": 4}})
        self.assertEqual(self.bake(self.rooms)[0], 0)
        del self.rooms[1]
        redone, written, result = self.bake(self.rooms)
        self.assertEqual(redone, 1)
        self.assertTrue(written)
        self.assertNotIn(11, [room[0] for room in result.rooms])
        self.assertIsNone(self.store.reader().get_bytes(kinds.PROPS, "11"))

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

    def test_warm_move_undo_and_remove_use_only_the_two_tiles(self):
        self.bake(self.rooms)
        original = (Path(self.folder) / kinds.OUT).read_bytes()
        moved = room("12", (0, 0), self.points["12"], "m12")
        for changed in [moved, self.rooms[2]]:
            produce.put_chunk(self.store, [changed], CODE, set(), DATA)
            read = Tx.get_bytes
            visits = set()

            def trace(tx, kind, key):
                if kind in (kinds.IN, *kinds.PAYLOADS, kinds.TILE_OF):
                    visits.add(key.split("|")[0])
                return read(tx, kind, key)

            with patch.object(Tx, "get_bytes", trace), patch.object(Tx, "all_bytes", side_effect=AssertionError), \
                    patch.object(Tx, "keys", side_effect=AssertionError):
                self.assertEqual(packed.run(self.store, self.said.append), 2)
                self.assertEqual(visits, {"10", "12"})
                visits.clear()
                self.assertEqual(packed.run(self.store, self.said.append), 0)
                self.assertFalse(visits)
            self.assertTrue(export.run(self.store, self.folder, self.said.append))
            with patch.object(Tx, "hashes", side_effect=AssertionError), patch.object(export, "contents", side_effect=AssertionError):
                self.assertFalse(export.run(self.store, self.folder, self.said.append))
        self.assertEqual((Path(self.folder) / kinds.OUT).read_bytes(), original)
        self.bake(self.rooms[:2] + self.rooms[3:])
        self.assertEqual(self.store.reader().readers(kinds.TILE_OF, ["world|0|1,0"]), set())

    def test_stop_after_packing_rolls_back_index_and_cursor_then_replays(self):
        self.bake(self.rooms)
        moved = room("12", (0, 0), self.points["12"], "m12")
        produce.put_chunk(self.store, [moved], CODE, set(), DATA)
        read = self.store.reader()
        before = read.step(packed.STEP)
        refresh = Tx.refresh_index

        def stop(tx, *args, **kwargs):
            refresh(tx, *args, **kwargs)
            raise InterruptedError

        with patch.object(Tx, "refresh_index", stop), self.assertRaises(InterruptedError):
            packed.run(self.store, self.said.append)
        self.assertEqual(read.step(packed.STEP), before)
        self.assertEqual(read.readers(kinds.TILE_OF, ["world|0|0,0"]), {"10"})
        self.assertEqual(packed.run(self.store, self.said.append), 2)
        self.assertEqual(read.readers(kinds.TILE_OF, ["world|0|0,0"]), {"10", "12"})
        export.run(self.store, self.folder, self.said.append)
        result = (Path(self.folder) / kinds.OUT).read_bytes()
        with tempfile.TemporaryDirectory() as folder:
            fresh = Store(os.path.join(folder, "pieces.sqlite"))
            self.addCleanup(fresh.close)
            with patch.object(self, "store", fresh), patch.object(self, "folder", folder):
                self.bake(self.rooms[:2] + [moved] + self.rooms[3:])
                self.assertEqual((Path(folder) / kinds.OUT).read_bytes(), result)

    def test_bookkeeping_is_not_a_tile_or_export_input(self):
        self.bake(self.rooms)
        row = dict(self.rooms[2], families={"ground": {"stamp": "different"}})
        produce.put_chunk(self.store, [row], CODE, set(), DATA)
        self.assertEqual(packed.run(self.store, self.said.append), 0)
        self.assertFalse(export.run(self.store, self.folder, self.said.append))
        row["overlay"] = b"x" * 8
        produce.put_chunk(self.store, [row], CODE, set(), DATA)
        self.assertEqual(packed.run(self.store, self.said.append), 0)
        self.assertTrue(export.run(self.store, self.folder, self.said.append))
        output = Path(self.folder) / kinds.OUT
        saved = output.read_bytes()
        output.write_bytes(b"partial")
        self.assertTrue(export.run(self.store, self.folder, self.said.append))
        self.assertEqual(output.read_bytes(), saved)

    def test_pre_edit_then_look_edit_undo_interruption_and_recalculate(self):
        class Shard:
            returncode = 0

            def poll(self):
                return self.returncode

        scopes = []
        stamps = []
        world = Path(self.folder) / "in"
        world.mkdir()
        facts = world / "rooms.var"
        sample = {row["id"]: dict(row, key="mume:" + row["id"], reads=[row["id"]]) for row in self.rooms}
        sample["11"]["reads"].append("12")

        def room_fact(tx, rid, lamp):
            tx.put(produce.FACT, "mume:" + rid, {"id": rid, "look": {"lamp": lamp}}, "rooms")

        def shard(argv, **kwargs):
            args = dict(word.split("=", 1) for word in argv if "=" in word)
            folder = Path(args["--out"])
            request = game_file.decode(Path(args["--stamps"]).read_bytes())
            scopes.append(request["rooms"])
            stamps.append(request["stamps"])
            rows = [sample[key] for key in (request["rooms"] if request["rooms"] is not None else sorted(sample))]
            (folder / "shard_0_000000.emit").write_bytes(game_file.encode(rows, native=True))
            (folder / "shard_0.dial").write_text("cd" * 32)
            (Path(kwargs["env"][keyed_table.PARTS_ENV]) / (keyed_table.PARTS_FILE + "1.txt")).write_text("")
            return Shard()

        def run():
            return produce.run(str(world), "map", 1, self.store, self.said.append)

        def edit(lamp):
            with self.store.tx() as tx:
                room_fact(tx, "12", lamp)
            facts.write_bytes(b"edited" if lamp else b"before")
            sample["12"]["families"] = room("12", (8, 0), self.points["12"] + float(lamp), "b12" if lamp else "a12")["families"]

        with self.store.tx() as tx:
            for rid in sample:
                room_fact(tx, rid, False)
        facts.write_bytes(b"before")
        with patch.object(produce.subprocess, "Popen", shard), patch.object(kinds, "code_stamp", return_value={"src/x.gd": "ab" * 32}), \
                patch.object(produce.manifest, "step_data", return_value={}):
            run()
            self.assertEqual(scopes, [None])
            packed.run(self.store, self.said.append)
            export.run(self.store, self.folder, self.said.append)
            original = (Path(self.folder) / kinds.OUT).read_bytes()
            edit(True)
            cursor = self.store.reader().step(produce.STEP)
            with patch.object(Tx, "refresh_index", side_effect=InterruptedError), self.assertRaises(InterruptedError):
                run()
            self.assertEqual(self.store.reader().step(produce.STEP), cursor)
            self.assertEqual(self.store.reader().get(kinds.IN, "12|ground")["stamp"], "a12")
            with patch.object(Tx, "all", side_effect=AssertionError), patch.object(Tx, "keys", side_effect=AssertionError):
                run()
                self.assertEqual(scopes[-2:], [["11", "12"], ["11", "12"]])
                self.assertEqual(set(stamps[-1]), {"11|ground", "12|ground"})
                self.assertEqual(packed.run(self.store, self.said.append), 1)
                self.assertEqual(run(), 0)
                self.assertEqual(len(scopes), 3)
            export.run(self.store, self.folder, self.said.append)
            self.assertNotEqual((Path(self.folder) / kinds.OUT).read_bytes(), original)
            edit(False)
            run()
            self.assertEqual(packed.run(self.store, self.said.append), 1)
            export.run(self.store, self.folder, self.said.append)
            self.assertEqual((Path(self.folder) / kinds.OUT).read_bytes(), original)
            (world / "overlay.var").write_bytes(b"untracked change")
            run()
            self.assertIsNone(scopes[-1])
            with patch.object(kinds, "forced", return_value=True):
                run()
                self.assertIsNone(scopes[-1])
                self.assertEqual(stamps[-1], {})
                self.assertEqual(packed.run(self.store, self.said.append), 4)
                self.assertTrue(export.run(self.store, self.folder, self.said.append))

    def test_linked_inputs_do_not_read_files_to_rediscover_their_hashes(self):
        files = {"layout.var": "abc", "rooms.var": "room", "data/world/features.json.gz": "data"}
        read = self.store.reader()
        with patch.object(produce.step_record, "input_sums", return_value=files), \
                patch.object(produce.reads, "file_sha", side_effect=AssertionError):
            before = produce.proof(read, self.folder, CODE, DATA)
            with self.store.tx() as tx:
                tx.set_step("rooms", "new path taken while deciding a room")
                tx.put("rooms.code", "ran", {"more": True}, "rooms")
            self.assertEqual(produce.proof(read, self.folder, CODE, DATA), before)
            files["rooms.var"] = "edit"
            after = produce.proof(read, self.folder, CODE, DATA)
            self.assertNotEqual(before, after)
            self.assertEqual(before.partition(":")[0], after.partition(":")[0])
            files["layout.var"] = "layout"
            moved = produce.proof(read, self.folder, CODE, DATA)
            self.assertNotEqual(after.partition(":")[0], moved.partition(":")[0])

    def test_encoded_room_without_a_queued_fact_requires_rebuild(self):
        with self.store.tx() as tx:
            produce.finish(tx, produce.STEP, "initial:file", tx.seq_now(), True)
        with self.store.tx() as tx:
            tx.put_bytes(produce.ROW, "mume:12", b"changed", "rooms")
        with self.store.tx() as tx:
            self.assertIsNone(produce.select(tx, produce.STEP, "initial:edit")[0])

    def test_room_changes_are_conservative_before_advancing_the_cursor(self):
        with self.store.tx() as tx:
            produce.finish(tx, produce.STEP, "initial:file", tx.seq_now(), True)
        with self.store.tx() as tx:
            self.assertIsNone(produce.select(tx, produce.STEP, "initial:unexplained")[0])
            self.assertIsNone(produce.select(tx, produce.STEP, "new:file")[0])
            tx.put(produce.FACT, "new", {"id": "14", "look": {}}, "rooms")
            self.assertIsNone(produce.select(tx, produce.STEP, "initial:file")[0])
        with self.store.tx() as tx:
            tx.remove(produce.FACT, "new", "rooms")
            self.assertIsNone(produce.select(tx, produce.STEP, "initial:file")[0])

    def test_one_portal_reuses_prop_plans_and_does_not_visit_other_frames(self):
        from bake.inputs import input_view
        key = "test:10"
        name = input_view.LAYOUT_ROOM + key
        inputs = {"layout.var": "old", "height.bin": "land", "rooms.var": "old"}
        with patch.object(produce.step_record, "input_sums", return_value=inputs):
            with self.store.tx() as tx:
                tx.put("room", key, {"map_id": 10}, "map")
                tx.put("layout_room", key, {"frame": "p", "realised": False, "fronts_from": [], "cell": [1, 2, 1]}, "layout", fields=True)
                tx.put("frame", "p", {"kind": "portal", "rooms": {"10": [1], "11": [2]}}, "edges")
                tx.put(kinds.IN, "10|ground", {"frame": "p", "key": key}, "test")
                tx.put(kinds.IN, "12|ground", {"reads": ["11"]}, "test")
                tx.put_bytes(kinds.PROPS, "11", b"stored pose", "test")
                produce.finish(tx, produce.STEP, produce.proof(tx, self.folder, CODE, DATA), tx.seq_now(), True)
            with self.store.tx() as tx:
                tx.put("entry", name, {"local": [2, 2, 1]}, "map", fields=True)
                tx.put("rooms.code", "ran", {"more": True}, "rooms")
                tx.put("layout_room", key, {"frame": "p", "realised": False, "fronts_from": [], "cell": [2, 2, 1]}, "layout", fields=True)
                tx.put("frame", "p", {"kind": "portal", "rooms": {"10": [2], "11": [2]}}, "edges")
            inputs["layout.var"] = "new"
            tx = self.store.reader()
            proof = produce.proof(tx, self.folder, CODE, DATA)
            scope, _ = produce.select(tx, produce.STEP, proof)
            self.assertEqual(scope, {"10", "11", "12"})
            plans = produce.saved_plans(tx, scope, tx.step(produce.STEP)["seen"], {"11|props": "a11", "10|props": "a10"})
            self.assertEqual(plans, {"11": b"stored pose"})
            self.assertIsNone(produce.select(tx, produce.STEP, produce.proof(tx, self.folder, "changed", DATA))[0])
            inputs["height.bin"] = "different"
            self.assertIsNone(produce.select(tx, produce.STEP, produce.proof(tx, self.folder, CODE, DATA))[0])
            with self.store.tx() as writer:
                writer.put("baked_room", "13", {"extra": True}, "layout")
            self.assertIsNone(produce.select(tx, produce.STEP, proof)[0])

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
