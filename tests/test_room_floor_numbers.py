from __future__ import annotations

import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake import recipe  # noqa: E402
from bake.room_tiles import kinds, produce  # noqa: E402
from bake.shared.store import Store  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
CODE = "c" * 64
DATA = "data/world/bake.json=" + "d" * 16


def entry(digest, asks=(), others=()):
    return {"digest": digest, "raw": b"\x01\x02", "asks": [list(a) for a in asks]}


def room(id_, numbers=None):
    made = {"id": id_, "frame": "world", "storey": 0, "cell": [0, 0], "asks": [], "overlay": b"\x01" * 8, "families": {}}
    if numbers is not None:
        made["numbers"] = numbers
    return made


class FloorNumbersKind(unittest.TestCase):
    def setUp(self):
        self.store = Store(os.path.join(tempfile.mkdtemp(), "pieces.sqlite"))
        self.addCleanup(self.store.close)

    def put(self, rooms):
        seen, numbers_seen = set(), set()
        produce.put_chunk(self.store, rooms, CODE, seen, DATA, None, numbers_seen)
        return numbers_seen

    def test_a_room_with_numbers_is_written_by_room(self):
        held = {**entry("aa", [[1, False, "north", "5", ""]]), "others": [entry("bb", asks=[[1, True, "north", "5", ""]])]}
        self.assertEqual(self.put([room("5", held), room("6")]), {"5"})
        row = self.store.reader().get(kinds.NUMBERS, "5")
        self.assertEqual(row["digest"], "aa")
        self.assertEqual([other["digest"] for other in row["others"]], ["bb"])
        self.assertIsNone(self.store.reader().get(kinds.NUMBERS, "6"))

    def test_sweep_removes_numbers_of_rooms_no_longer_made(self):
        self.put([room("5", {**entry("aa"), "others": []}), room("6", {**entry("cc"), "others": []})])
        produce.sweep(self.store, set(), None, None, {"5"})
        reader = self.store.reader()
        self.assertIsNotNone(reader.get(kinds.NUMBERS, "5"))
        self.assertIsNone(reader.get(kinds.NUMBERS, "6"))

    def test_sweep_of_a_scope_leaves_other_rooms(self):
        self.put([room("5", {**entry("aa"), "others": []}), room("6", {**entry("cc"), "others": []})])
        produce.sweep(self.store, set(), {"5"}, None, set())
        reader = self.store.reader()
        self.assertIsNone(reader.get(kinds.NUMBERS, "5"))
        self.assertIsNotNone(reader.get(kinds.NUMBERS, "6"))


class FootprintNumbers(unittest.TestCase):
    def setUp(self):
        self.store = Store(os.path.join(tempfile.mkdtemp(), "pieces.sqlite"))
        self.addCleanup(self.store.close)

    def cell(self, id_, digest="aa"):
        return {"id": id_, "frame": "world", "storey": 0, "cell": [3, -4],
                "numbers": {**entry(digest), "asks": [], "others": []}}

    def test_rows_are_written_once_and_rewritten_only_when_they_change(self):
        seen, written = produce.put_feet(self.store, [self.cell("space:a#1,2,0"), self.cell("space:a#2,2,0")], CODE, DATA)
        self.assertEqual((seen, written), ({"space:a#1,2,0", "space:a#2,2,0"}, 2))
        self.assertEqual(self.store.reader().get(kinds.NUMBERS, "space:a#1,2,0")["cell"], [3, -4])
        self.assertEqual(produce.put_feet(self.store, [self.cell("space:a#1,2,0"), self.cell("space:a#2,2,0", "bb")], CODE, DATA)[1], 1)
        self.assertEqual(produce.put_feet(self.store, [self.cell("space:a#1,2,0"), self.cell("space:a#2,2,0", "bb")], CODE, DATA)[1], 0)
        self.assertEqual(produce.put_feet(self.store, [self.cell("space:a#1,2,0")], CODE, "other")[1], 1)

    def test_rows_whose_footprint_is_gone_are_removed_and_room_rows_stay(self):
        produce.put_chunk(self.store, [room("5", {**entry("aa"), "others": []})], CODE, set(), DATA, None, set())
        produce.put_feet(self.store, [self.cell("space:a#1,2,0"), self.cell("space:b#1,2,0")], CODE, DATA)
        produce.put_feet(self.store, [self.cell("space:b#1,2,0")], CODE, DATA)
        reader = self.store.reader()
        self.assertIsNone(reader.get(kinds.NUMBERS, "space:a#1,2,0"))
        self.assertIsNotNone(reader.get(kinds.NUMBERS, "space:b#1,2,0"))
        self.assertIsNotNone(reader.get(kinds.NUMBERS, "5"))
        produce.put_feet(self.store, [], CODE, DATA)
        self.assertIsNone(self.store.reader().get(kinds.NUMBERS, "space:b#1,2,0"))
        self.assertIsNotNone(self.store.reader().get(kinds.NUMBERS, "5"))

    def test_the_global_sweep_keeps_the_footprint_rows_it_was_told_about(self):
        seen, _ = produce.put_feet(self.store, [self.cell("space:a#1,2,0")], CODE, DATA)
        produce.sweep(self.store, set(), None, None, set(seen))
        self.assertIsNotNone(self.store.reader().get(kinds.NUMBERS, "space:a#1,2,0"))

    def test_a_missing_feet_file_stops_the_run(self):
        with self.assertRaises(SystemExit):
            produce.take_feet(self.store, tempfile.mkdtemp(), CODE, DATA)

    def test_layout_or_room_rows_alone_move_the_global_key_and_the_run_is_global(self):
        files = {"layout.var": "a", "room_rows.bin": "b", "rooms.var": "r", "data/world/features.json.gz": "f"}
        read = self.store.reader()
        with patch.object(produce.step_record, "input_sums", return_value=files):
            first = produce.proof(read, "unused", CODE, DATA)
            with self.store.tx() as tx:
                produce.finish(tx, produce.STEP, first, tx.seq_now(), True)
            for name in ("layout.var", "room_rows.bin"):
                moved = dict(files, **{name: "changed"})
                with patch.object(produce.step_record, "input_sums", return_value=moved):
                    key = produce.proof(read, "unused", CODE, DATA)
                self.assertNotEqual(key.partition(":")[0], first.partition(":")[0])
                self.assertEqual(key.partition(":")[2], first.partition(":")[2])
                with self.store.tx() as tx:
                    self.assertEqual(produce.select(tx, produce.STEP, key), (None, "producer, tables or global world input changed"))
            with self.store.tx() as tx:
                self.assertEqual(produce.select(tx, produce.STEP, first), (set(), "no input changed"))


class FloorNumbersRecipe(unittest.TestCase):
    def test_step_8t_writes_the_kind_and_no_step_reads_it_yet(self):
        self.assertIn(("store", kinds.NUMBERS), recipe.RELEASE_STEPS["8t"].writes)
        for tag, step in recipe.RELEASE_STEPS.items():
            self.assertNotIn(("store", kinds.NUMBERS), step.reads, tag)

    def test_the_numbers_script_wakes_8t(self):
        self.assertIn(kinds.NUMBERS_CODE, kinds.code_stamp())

    def test_the_gap_is_listed_in_the_rules_page(self):
        page = (ROOT / "docs/contracts/bake-rules.md").read_text(encoding="utf-8")
        self.assertIn("room_tiles.floor_numbers", page)
        steps = (ROOT / "docs/current/bake-steps.md").read_text(encoding="utf-8")
        self.assertIn("room_tiles.floor_numbers", steps)


if __name__ == "__main__":
    unittest.main()
