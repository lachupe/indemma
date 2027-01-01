from __future__ import annotations

import hashlib
import itertools
import json
import os
import struct
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake import recipe  # noqa: E402
from bake.room_tiles import export, kinds, packed, produce  # noqa: E402
from bake.rooms import room_floors  # noqa: E402
from bake.shared import code_ran, game_file, keyed_table, paths  # noqa: E402
from bake.shared.store import Store, Tx  # noqa: E402
from bake.side_pieces import tile_pieces  # noqa: E402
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


def trees_emit(count, kit="full", saturation=0.20001):
    rows = [{"kind": kit + "|own|tree_oak", "own": count, "extra": 0, "position": [[float(k), 0.0, 1.0] for k in range(count)],
             "yaw": [0.5] * count, "scale": [1.0] * count, "rise": [1.0] * count, "colour": [[0.5, 0.5, 0.5]] * count,
             "class": [1] * count, "rank": [k for k in range(count)], "start": [0.0] * count}]
    tint = game_file.Colour(0.125, 0.25, 0.5, 1.0)
    appearance = game_file.encode(["region", tint, saturation, tint, False, "prefix", "suffix", False, ""], native=True)
    return game_file.encode({"record": game_file.encode({"models": {}, "marks": {}}, native=True), "rows": rows,
                             "appearance": appearance}, native=True)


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
            tx.put(kinds.FILE, "rooms", "ef" * 32, produce.STEP)
            tx.put(kinds.FILE, "dial", "cd" * 32, produce.STEP)

    def bake(self, rooms):
        self.produce(rooms)
        redone = packed.run(self.store, say=self.said.append)
        written = export.run(self.store, self.folder, say=self.said.append)
        return redone, written, pack.read_rooms_file(os.path.join(self.folder, kinds.OUT))

    def test_dressing_table_shares_exact_inputs_and_a_light_only_edit_matches_cold(self):
        def table(result):
            tile = result.tile(result.room(10)[1])
            records, _ = pack.read_tile(tile, variant=True)[pack.GEOMETRY]
            return game_file.decode(records[pack.NO_ROOM])

        self.rooms[1]["cell"] = [1, 0]
        self.rooms[1]["families"] = {"trees.light": {"stamp": "light", "emit": trees_emit(1, "light")}}
        self.rooms[2]["cell"] = [2, 0]
        _, _, original = self.bake(self.rooms)
        indexes, looks = table(original)
        self.assertEqual(list(indexes), [0, 0, -1])
        self.assertEqual(len(looks), 1)
        self.assertIsInstance(looks[0][1], game_file.Colour)
        self.rooms[1]["families"]["trees.light"] = {"stamp": "changed", "emit": trees_emit(1, "light", 0.20002)}
        redone, written, edited = self.bake(self.rooms)
        self.assertEqual(redone, 1)
        self.assertTrue(written)
        indexes, looks = table(edited)
        self.assertEqual(list(indexes), [0, 1, -1])
        self.assertEqual([look[2] for look in looks], [0.20001, 0.20002])
        warm = (Path(self.folder) / kinds.OUT).read_bytes()
        cold = Store(os.path.join(self.folder, "cold.sqlite"))
        self.addCleanup(cold.close)
        with patch.object(self, "store", cold):
            self.bake(self.rooms[::-1])
        self.assertEqual((Path(self.folder) / kinds.OUT).read_bytes(), warm)

    def test_both_dressing_kits_must_agree(self):
        self.rooms[0]["families"]["trees.light"] = {"stamp": "light", "emit": trees_emit(1, "light", 0.7)}
        with self.assertRaisesRegex(ValueError, "room 10"):
            self.bake(self.rooms)

    def test_pieces_to_tiles_to_file_read_back(self):
        _, written, made = self.bake(self.rooms)
        self.assertTrue(written)
        self.assertEqual(sorted(r[0] for r in made.rooms), [10, 11, 12, 13])
        self.assertEqual(len(made.tiles), 4)
        self.assertEqual(made.stamps["rooms.var"], "ef" * 32)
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

    def test_manifest_keeps_first_use_counts_and_room_dependent_work_in_catalogue_order(self):
        order = {"ids": ["20", "2", "3", "7", "8", "9"], "digest": "paired"}
        places = {"20": {"preload": ["lamp", "sign", "lamp"]}, "2": {"preload": None},
                  "3": {"preload": ["sign", "tree"]}, "7": {"preload": []}, "8": {}}
        made = game_file.decode(export.preload_of(order, places))
        self.assertEqual(made, {"order": "paired", "events": [["lamp", 2], ["sign", 2], ["2"], ["tree", 1], ["8"], ["9"]]})

    def test_manifest_tracks_tile_edits_and_missing_rows(self):
        order = {"ids": ["11", "10", "12", "13"], "digest": "paired"}
        with self.store.tx() as tx:
            tx.put(kinds.FILE, "order", order, produce.STEP)

        def events(made):
            end = max(row[4] + row[5] for row in made.tiles)
            raw = made.body[end:]
            self.assertEqual(hashlib.sha256(raw).hexdigest(), made.stamps["prop_preload_v1"])
            return game_file.decode(raw)["events"]

        for name in ("lamp", "sign", "lamp"):
            payload = {"poses": b"", "demand": game_file.Strings([name, name]), "by_room": False}
            self.rooms[1]["families"] = {"props": {"stamp": name, "emit": game_file.encode(payload, native=True)}}
            _, _, made = self.bake(self.rooms)
            self.assertEqual(events(made), [[name, 2]])
        del self.rooms[1]
        _, _, made = self.bake(self.rooms)
        self.assertEqual(events(made), [["11"]])

    def test_props_without_ground_repack_only_the_changed_tile_and_remove_the_last_pose(self):
        def place(x, demand=("lamp",)):
            poses = game_file.encode({"lamp": {"x": x}}, native=True)
            blob = game_file.encode({"poses": poses, "demand": game_file.Strings(demand)}, native=True)
            return {"props": {"stamp": str((x, demand)), "emit": blob}}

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
        pose_slot = kinds.FAMILIES.index("props")
        self.assertEqual(game_file.decode(slots[pose_slot]), {"lamp": {"x": 4}})
        self.assertEqual(slots[pose_slot + 1], game_file.Strings(("lamp",)))
        changed = ("bridge:rope", "house:shire", "bridge:rope")
        self.rooms[1]["families"] = place(4, changed)
        redone, written, result = self.bake(self.rooms)
        self.assertEqual(redone, 1)
        self.assertTrue(written)
        row = result.room(11)
        records, _ = pack.read_tile(result.tile(row[1]), variant=True)[pack.GEOMETRY]
        edited = game_file.decode(records[row[2]])
        self.assertEqual(edited[pose_slot], slots[pose_slot])
        self.assertIsInstance(edited[pose_slot + 1], game_file.Strings)
        self.assertEqual(edited[pose_slot + 1], changed)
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
            (folder / produce.FEET).write_bytes(game_file.encode([], native=True))
            (folder / produce.ORDER).write_bytes(game_file.encode(game_file.Strings(["11", "12"]), native=True))
            (folder / "shard_0.dial").write_text("cd" * 32)
            (folder / produce.FEET).write_bytes(game_file.encode([], native=True))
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

        def proof():
            return produce.proof(produce.world_sums(self.folder), CODE, DATA)

        with patch.object(produce.step_record, "input_sums", return_value=files), \
                patch.object(produce.reads, "file_sha", side_effect=AssertionError):
            before = proof()
            files["rooms.var"] = "edit"
            after = proof()
            self.assertNotEqual(before, after)
            self.assertEqual(before.partition(":")[0], after.partition(":")[0])
            files["layout.var"] = "layout"
            self.assertNotEqual(after.partition(":")[0], proof().partition(":")[0])

    def test_a_changed_floor_name_wakes_that_room_alone(self):
        names = {"11": "planks", "12": "earth"}
        self.assertEqual(room_floors.put(self.store, {"rooms": names})["changed"], 2)
        with self.store.tx() as tx:
            produce.finish(tx, produce.STEP, "key:rooms", tx.seq_now(), True)
        with self.store.tx() as tx:
            self.assertEqual(produce.select(tx, produce.STEP, "key:rooms"), (set(), "no input changed"))
        self.assertEqual(room_floors.put(self.store, {"rooms": names})["changed"], 0)
        with self.store.tx() as tx:
            self.assertEqual(produce.select(tx, produce.STEP, "key:rooms")[0], set())
        self.assertEqual(room_floors.put(self.store, {"rooms": dict(names, **{"12": "gravel"})})["changed"], 1)
        with self.store.tx() as tx:
            self.assertEqual(produce.select(tx, produce.STEP, "key:rooms")[0], {"12"})
            self.assertEqual(tx.all(room_floors.KIND), {"11": "planks", "12": "gravel"})

    def test_a_room_losing_its_floor_name_is_woken_and_the_name_is_removed(self):
        room_floors.put(self.store, {"rooms": {"11": "planks", "12": "earth"}})
        with self.store.tx() as tx:
            produce.finish(tx, produce.STEP, "key:rooms", tx.seq_now(), True)
        self.assertEqual(room_floors.put(self.store, {"rooms": {"11": "planks"}})["removed"], 1)
        with self.store.tx() as tx:
            self.assertEqual(produce.select(tx, produce.STEP, "key:rooms")[0], {"12"})
            self.assertEqual(tx.all(room_floors.KIND), {"11": "planks"})

    def test_the_floor_names_are_a_declared_store_read_and_a_kind_step_5_writes(self):
        self.assertIn(room_floors.KIND, produce.INPUTS)
        self.assertIn(("store", room_floors.KIND), recipe.ROOM_TILES_READS)
        self.assertIn(room_floors.KIND, recipe.HANDED_KINDS)

    def test_a_changed_side_tile_wakes_the_rooms_that_looked_at_it(self):
        with self.store.tx() as tx:
            tx.put_bytes(produce.SIDE_TILE, "|0|0|0", b"old", "side_pieces")
            for id_, tile, family in (("11", "|0|0|0", "props"), ("12", "|0|1|0", "props"), ("13", "|0|0|0", "ground")):
                row = produce.sources(tx, {"key": id_, "id": id_, "reads": [], "tiles": [tile], "families": {family: {}}})
                tx.put(kinds.IN, id_ + "|" + family, row, produce.STEP)
        with self.store.tx() as tx:
            produce.finish(tx, produce.STEP, "key:rooms", tx.seq_now(), True)
        with self.store.tx() as tx:
            tx.put_bytes(produce.SIDE_TILE, "|0|0|0", b"new", "side_pieces")
        with self.store.tx() as tx:
            self.assertEqual(produce.select(tx, produce.STEP, "key:rooms")[0], {"11"})

    def test_a_scoped_run_reads_only_the_tiles_its_rooms_named(self):
        head = json.dumps({"tile": 64.0, "x": 0, "y": 0, "count": 1, "kits": 0, "meshes": ["rock"], "land": None}).encode()
        rec = np.zeros(1, tile_pieces.RECORD)
        rec["role"] = tile_pieces.CLOSES_BIT
        data = tile_pieces.MAGIC + struct.pack("<I", len(head)) + head + rec.tobytes()
        with self.store.tx() as tx:
            for key in ("|0|0|0", "|0|1|0"):
                tx.put_bytes(produce.SIDE_TILE, key, data, "side_pieces")
            tx.put(kinds.IN, "11|ground", {"tiles": ["|0|1|0"]}, produce.STEP)
            tx.put(kinds.IN, "12|ground", {"tiles": ["|0|9|9"]}, produce.STEP)
        with self.store.tx() as tx:
            with patch.object(Tx, "all_bytes", side_effect=AssertionError):
                self.assertEqual(list(produce.courses(tx, {"11"})["tiles"]), ["|0|1|0"])
            self.assertEqual(produce.courses(tx, {"12"})["size"], 64.0)
            self.assertEqual(sorted(produce.courses(tx, {"11", "99"})["tiles"]), ["|0|0|0", "|0|1|0"])
            self.assertEqual(sorted(produce.courses(tx)["tiles"]), ["|0|0|0", "|0|1|0"])

    def test_the_side_tiles_are_a_declared_store_read(self):
        self.assertIn(("store", produce.SIDE_TILE), recipe.ROOM_TILES_READS)

    def test_only_the_pieces_that_close_a_side_are_handed_to_the_placement(self):
        rec = np.zeros(3, tile_pieces.RECORD)
        rec["mesh"], rec["role"] = [0, 1, 0], [tile_pieces.CLOSES_BIT, 0, tile_pieces.CLOSES_BIT]
        rec["x"], rec["y"], rec["w"] = [0, 100, 65535], [65535, 100, 0], [200, 300, 400]
        head = json.dumps({"tile": 64.0, "x": 1, "y": -1, "count": 3, "kits": 0, "meshes": ["rock", "grass"], "land": None}).encode()
        data = tile_pieces.MAGIC + struct.pack("<I", len(head)) + head + rec.tobytes()
        with self.store.tx() as tx:
            self.assertEqual(produce.courses(tx), {})
            tx.put_bytes(produce.SIDE_TILE, "|0|1|-1", data, "side_pieces")
        with self.store.tx() as tx:
            held = produce.courses(tx)
        self.assertEqual((held["size"], list(held["tiles"]["|0|1|-1"])), (64.0, ["rock"]))
        circles = np.frombuffer(held["tiles"]["|0|1|-1"]["rock"], "<f4").reshape(-1, 3)
        self.assertEqual(circles.tolist(), [[64.0, 0.0, 1.0], [128.0, -64.0, 2.0]])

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

    def test_resume_after_a_kill_produces_only_what_is_missing(self):
        produce.put_chunk(self.store, self.rooms[:2], CODE, set(), DATA)
        kept = produce.kept_stamps(self.store, CODE, {DATA})
        self.assertEqual(kept, {"10|ground": "a10", "10|trees.full": "a10t", "11|ground": "a11"})
        self.assertEqual(produce.kept_stamps(self.store, "other code", {DATA}), {})
        self.assertEqual(produce.kept_stamps(self.store, CODE, {"data/vocab/x.json=" + "0" * 16}), {})

    def test_the_stamps_reach_godot_as_variant_bytes(self):
        self.produce(self.rooms)
        held = game_file.decode(game_file.encode(produce.kept_stamps(self.store, CODE, {DATA})))
        self.assertEqual(held["13|ground"], "a13")


class Ended:
    def __init__(self, returncode):
        self.returncode = returncode
        self.polls = iter((None,))

    def poll(self):
        return next(self.polls, self.returncode)


class RoomTilesTables(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.mkdtemp()
        self.store = Store(os.path.join(self.folder, "pieces.sqlite"))
        self.addCleanup(self.store.close)
        self.world = Path(self.folder) / "in"
        self.world.mkdir()
        self.uses = {"10": "oak", "11": "birch", "12": "oak", "13": "lamp"}
        self.models = {name: 1.0 for name in ("oak", "birch", "lamp", "unused")}
        self.heights = dict.fromkeys(self.uses, 0.0)
        self.doors = {("10", "11"): "closed", ("12", "13"): "closed"}
        self.code = "ab" * 32
        self.declared = {"data/vocab/words.json": "1" * 64}
        self.stop_after, self.written = None, 0
        paths.scratch()
        for target, name, value in ((produce.subprocess, "Popen", self.shard), (kinds, "code_stamp", lambda: {"src/x.gd": self.code}),
                                    (produce.manifest, "step_data", lambda _step: dict(self.declared)), (keyed_table, "path_of", self.table_path),
                                    (produce, "POLL_S", 0.0)):
            patcher = patch.object(target, name, value)
            patcher.start()
            self.addCleanup(patcher.stop)
        self.write()

    def table_path(self, rel):
        return os.path.join(self.folder, "tables", rel)

    def put(self, path, text):
        path.write_text(text)
        self.written += 1
        os.utime(path, ns=(self.written, self.written))

    def write(self):
        rows = {name: {"width": width} for name, width in self.models.items()}
        for rel, doc in ((keyed_table.PIECES, {"pieces": rows}), (keyed_table.RULES, {"kinds": {}, "rules": []})):
            path = Path(self.table_path(rel))
            path.parent.mkdir(parents=True, exist_ok=True)
            fresh = path.with_suffix(".new")
            self.put(fresh, json.dumps(doc))
            fresh.replace(path)
        self.put(self.world / "edges.var", repr(sorted(self.doors.items())))
        self.put(self.world / "heights.var", repr(sorted(self.heights.items())))
        self.put(self.world / "overlay.var", repr(sorted(self.uses.items())))

    def gathered(self, rid):
        return repr((self.uses[rid], self.heights[rid], [state for pair, state in sorted(self.doors.items()) if rid in pair]))

    def shard(self, argv, **kwargs):
        args = dict(word.split("=", 1) for word in argv if "=" in word)
        folder = Path(args["--out"])
        stamps = game_file.decode(Path(args["--stamps"]).read_bytes())["stamps"]
        rows, read = [], set()
        for rid in sorted(self.uses)[:self.stop_after]:
            stamp = self.gathered(rid)
            family = {"stamp": stamp}
            if stamps.get(rid + "|ground") != stamp:
                read.add("%s#pieces/%s.width" % (keyed_table.PIECES, self.uses[rid]))
                family["emit"] = repr((stamp, self.models[self.uses[rid]], self.code)).encode()
            rows.append(dict(room(rid, (0, 0), [], ""), families={"ground": family}))
        (folder / "shard_0_000000.emit").write_bytes(game_file.encode(rows, native=True))
        if self.stop_after is not None:
            return Ended(1)
        (folder / produce.ORDER).write_bytes(game_file.encode(game_file.Strings(["11", "12"]), native=True))
        (folder / "shard_0.dial").write_text("cd" * 32)
        (folder / produce.FEET).write_bytes(game_file.encode([], native=True))
        (Path(kwargs["env"][keyed_table.PARTS_ENV]) / (keyed_table.PARTS_FILE + "1.txt")).write_text("\n".join(sorted(read)))
        return Ended(0)

    def run_step(self):
        self.write()
        made = produce.run(str(self.world), "map", 1, self.store, lambda _line: None)
        for rid, model in self.uses.items():
            self.assertEqual(self.store.reader().get_bytes(kinds.GROUND, rid), repr((self.gathered(rid), self.models[model], self.code)).encode())
        return made

    def stop(self, rooms):
        self.write()
        self.stop_after = rooms
        with self.assertRaises(SystemExit):
            produce.run(str(self.world), "map", 1, self.store, lambda _line: None)
        self.stop_after = None

    def test_a_door_makes_its_two_rooms_and_a_height_its_own(self):
        self.assertEqual(self.run_step(), 4)
        self.doors["10", "11"] = "open"
        self.assertEqual(self.run_step(), 2)
        self.heights["12"] = 2.5
        self.assertEqual(self.run_step(), 1)

    def test_unchanged_inputs_make_nothing_after_any_order_of_kept_and_full_runs(self):
        for order in itertools.product(("world", "code", "model", "unused"), repeat=3):
            with self.subTest(order):
                for change in order:
                    if change == "world":
                        self.heights["12"] += 1.0
                    elif change == "code":
                        self.code = "%064x" % (int(self.code, 16) + 1)
                    else:
                        self.models["unused" if change == "unused" else "birch"] += 1.0
                    self.run_step()
                    self.assertEqual(self.run_step(), 0)
                self.put(self.world / "water.bin", repr((order, self.code)))
                self.assertEqual(self.run_step(), 0)

    def test_a_model_changed_after_a_kept_run_reaches_its_rooms(self):
        self.run_step()
        self.heights["12"] = 2.5
        self.assertEqual(self.run_step(), 1)
        self.models["birch"] = 2.0
        self.assertEqual(self.run_step(), 4)
        self.models["unused"] = 2.0
        self.assertEqual(self.run_step(), 0)

    def test_a_changed_declared_table_makes_every_room_once(self):
        self.run_step()
        self.heights["12"] = 2.5
        self.assertEqual(self.run_step(), 1)
        self.declared["data/vocab/words.json"] = "2" * 64
        self.assertEqual(self.run_step(), 4)
        self.assertEqual(self.run_step(), 0)

    def test_a_run_with_nothing_to_do_hands_every_model_part(self):
        self.run_step()
        with patch.object(keyed_table, "hand") as hand:
            self.run_step()
        hand.assert_called_once_with(["%s#pieces/%s.width" % (keyed_table.PIECES, name) for name in ("birch", "lamp", "oak")])

    def test_a_stopped_run_goes_on_and_its_models_stay_watched(self):
        self.stop(2)
        self.assertEqual(self.run_step(), 2)
        self.models["birch"] = 2.0
        self.assertEqual(self.run_step(), 4)
        self.models["unused"] = 2.0
        self.assertEqual(self.run_step(), 0)

    def test_a_model_first_read_by_a_stopped_run_and_then_changed_reaches_its_room(self):
        self.models["willow"] = 1.0
        for stops in (1, 2):
            with self.subTest(stops=stops):
                self.uses["11"] = "birch"
                self.run_step()
                self.uses["11"] = "willow"
                self.heights["11"] += 1.0
                for _ in range(stops):
                    self.stop(2)
                    self.models["willow"] += 1.0
                self.run_step()
                self.assertEqual(self.run_step(), 0)

    def test_a_table_changed_while_the_run_reads_it_makes_the_rooms_again(self):
        shard = self.shard

        def edited(argv, **kwargs):
            ended = shard(argv, **kwargs)
            self.models["oak"] = 3.0
            self.write()
            return ended

        with patch.object(produce.subprocess, "Popen", edited):
            produce.run(str(self.world), "map", 1, self.store, lambda _line: None)
        self.assertEqual(self.run_step(), 4)
        self.assertEqual(self.run_step(), 0)

    def test_a_shard_that_still_waits_for_a_slot_when_the_rooms_are_made_is_ended(self):
        class Waiting:
            code = None

            def poll(self):
                return self.code

            def terminate(self):
                self.code = -15

            @property
            def returncode(self):
                return self.code

        waiting, shard = [], self.shard

        def started(argv, **kwargs):
            if "--shard=0/2" in argv:
                return shard(argv, **kwargs)
            waiting.append(Waiting())
            return waiting[-1]

        said = []
        with patch.object(produce.subprocess, "Popen", started):
            produce.run(str(self.world), "map", 2, self.store, said.append)
        self.assertEqual([run.code for run in waiting], [-15])
        self.assertIn("(1 shards", said[-1])
        self.assertEqual(self.run_step(), 0)

    def recorded_run(self):
        with code_ran.step("room tiles test", root=os.path.join(self.folder, "tables")) as record:
            made = self.run_step()
            return made, record.tables()

    def moved(self, tables):
        return code_ran.tables_now(tables, root=os.path.join(self.folder, "tables")) != tables

    def edit_while_running(self, name, value):
        shard = self.shard

        def edited(argv, **kwargs):
            ended = shard(argv, **kwargs)
            self.models[name] = value
            self.write()
            return ended

        return patch.object(produce.subprocess, "Popen", edited)

    def test_a_part_no_room_read_that_a_room_starts_to_read_and_goes_back_reaches_that_room(self):
        self.run_step()
        self.models["unused"] = 2.0
        self.uses["13"] = "unused"
        self.assertEqual(self.run_step(), 1)
        self.models["unused"] = 1.0
        self.run_step()
        self.assertEqual(self.run_step(), 0)

    def test_a_part_changed_while_a_run_reads_it_and_put_back_makes_those_rooms_again(self):
        with self.edit_while_running("oak", 3.0):
            produce.run(str(self.world), "map", 1, self.store, lambda _line: None)
        self.models["oak"] = 1.0
        self.assertEqual(self.run_step(), 4)
        self.assertEqual(self.run_step(), 0)

    def test_a_part_changed_while_a_run_that_stops_reads_it_and_put_back_makes_those_rooms_again(self):
        self.stop(1)
        with self.edit_while_running("oak", 3.0):
            self.stop_after = 4
            with self.assertRaises(SystemExit):
                produce.run(str(self.world), "map", 1, self.store, lambda _line: None)
            self.stop_after = None
        self.models["oak"] = 1.0
        self.assertEqual(self.run_step(), 4)
        self.assertEqual(self.run_step(), 0)

    def test_a_table_changed_while_the_run_reads_it_wakes_the_step(self):
        with self.edit_while_running("oak", 3.0), code_ran.step("room tiles test", root=os.path.join(self.folder, "tables")) as record:
            produce.run(str(self.world), "map", 1, self.store, lambda _line: None)
            tables = record.tables()
        self.assertTrue(tables)
        self.assertTrue(self.moved(tables))

    def test_a_changed_part_wakes_the_step_after_a_run_that_kept_rooms_and_made_some(self):
        self.run_step()
        self.heights["12"] = 2.5
        made, tables = self.recorded_run()
        self.assertEqual(made, 1)
        self.assertTrue(tables)
        self.assertFalse(self.moved(tables))
        self.models["birch"] = 2.0
        self.write()
        self.assertTrue(self.moved(tables))

    def edit_and_put_back_while_running(self):
        shard = self.shard

        def edited(argv, **kwargs):
            self.models["oak"] = 3.0
            self.write()
            ended = shard(argv, **kwargs)
            self.models["oak"] = 1.0
            self.write()
            return ended

        return patch.object(produce.subprocess, "Popen", edited)

    def test_a_part_edited_read_and_put_back_while_a_finished_run_goes_on_makes_those_rooms_again(self):
        with self.edit_and_put_back_while_running():
            produce.run(str(self.world), "map", 1, self.store, lambda _line: None)
        self.assertEqual(self.run_step(), 4)
        self.assertEqual(self.run_step(), 0)

    def test_a_part_edited_read_and_put_back_while_a_stopped_run_goes_on_makes_those_rooms_again(self):
        self.stop_after = 4
        with self.edit_and_put_back_while_running(), self.assertRaises(SystemExit):
            produce.run(str(self.world), "map", 1, self.store, lambda _line: None)
        self.stop_after = None
        self.assertEqual(self.run_step(), 4)
        self.assertEqual(self.run_step(), 0)


class RoomTilesPackedPool(unittest.TestCase):
    def _put(self, store, rooms):
        seen = set()
        produce.put_chunk(store, rooms, CODE, seen, DATA)
        with store.tx() as tx:
            tx.put(kinds.FILE, "code", {"src/x.gd": "ab" * 32}, produce.STEP)
            tx.put(kinds.FILE, "dial", "cd" * 32, produce.STEP)

    def _run_pack(self, store, workers):
        with patch.dict(os.environ, {"BAKE_PIECE_WORKERS": str(workers)}):
            return packed.run(store, lambda _line: None)

    def _snapshot(self, store, out_dir):
        os.makedirs(out_dir, exist_ok=True)
        export.run(store, out_dir, lambda _line: None)
        r = store.reader()
        return r.all_bytes(kinds.TILE), r.all_bytes(kinds.TILE_OF), Path(out_dir, kinds.OUT).read_bytes()

    def test_one_and_four_workers_pack_identical_bytes_full_and_partial(self):
        from bake.shared import piece_runner
        pts = np.array([[0.0, 0.0, 0.0], [1.0, 0.0, 0.0], [0.0, 0.0, 1.0]], np.float32)
        rooms = [room(str(100 + k), (k * kinds.CELLS, 0), pts + float(k), f"s{k}", trees=2 if k % 2 == 0 else 0)
                 for k in range(12)]
        with tempfile.TemporaryDirectory() as tmp:
            s1 = Store(os.path.join(tmp, "s1.sqlite"))
            s4 = Store(os.path.join(tmp, "s4.sqlite"))
            try:
                self._put(s1, rooms)
                self._put(s4, rooms)
                n1 = self._run_pack(s1, 1)
                since = len(piece_runner.RUNS)
                n4 = self._run_pack(s4, 4)
                self.assertEqual(n1, 12)
                self.assertEqual(n4, 12)
                self.assertTrue(any(w > 1 for name, _c, w, _s, _p in piece_runner.RUNS[since:] if name == packed.STEP))
                self.assertEqual(self._snapshot(s1, os.path.join(tmp, "o1")),
                                 self._snapshot(s4, os.path.join(tmp, "o4")))
                edited = [room(str(100 + k), (k * kinds.CELLS, 0), pts + float(k) + 0.5, f"e{k}", trees=3)
                          for k in (0, 5)]
                self._put(s1, edited)
                self._put(s4, edited)
                self.assertEqual(self._run_pack(s1, 1), 2)
                self.assertEqual(self._run_pack(s4, 4), 2)
                self.assertEqual(self._snapshot(s1, os.path.join(tmp, "o1p")),
                                 self._snapshot(s4, os.path.join(tmp, "o4p")))
            finally:
                s1.close()
                s4.close()


if __name__ == "__main__":
    unittest.main()
