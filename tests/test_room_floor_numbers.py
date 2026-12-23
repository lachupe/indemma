from __future__ import annotations

import os
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake import recipe  # noqa: E402
from bake.room_tiles import kinds, produce  # noqa: E402
from bake.shared.store import Store  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
CODE = "c" * 64
DATA = "data/world/bake.json=" + "d" * 16


def entry(digest, relief=False, asks=(), others=()):
    out = {"digest": digest, "raw": b"\x01\x02", "asks": [list(a) for a in asks]}
    if relief:
        out["relief"] = {"columns": 3, "heights": b"\x00\x00\x80\x3f", "shades": b""}
    return out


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
        held = {**entry("aa", True, [[1, False, "north", "5", ""]]), "others": [entry("bb", asks=[[1, True, "north", "5", ""]])]}
        self.assertEqual(self.put([room("5", held), room("6")]), {"5"})
        row = self.store.reader().get(kinds.NUMBERS, "5")
        self.assertEqual(row["digest"], "aa")
        self.assertEqual(row["relief"]["heights"], "0000803f")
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
