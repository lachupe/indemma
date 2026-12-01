"""tools/edges_merge.py (FEAT.222, preview_bake.sh --rooms): a rooms-mode edge patch laid into a whole edge table replaces exactly the
patch's faces (records and doors), counts the kinds again, and refuses (exit 3) where a room moved, since then faces outside the patch change.

    python3 -m unittest tests.test_edges_merge
"""
import gzip
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import edges_merge  # noqa: E402


def record(a, dir_a, b, dir_b, kind):
    return {"a": a, "dir_a": dir_a, "b": b, "dir_b": dir_b, "kind": kind, "key": f"{a}:{dir_a}|{b}:{dir_b}" if b else f"{a}:{dir_a}|"}


BASE = {"schema": 1, "rooms": 3, "counts": {"open": 2, "closed": 1},
        "edges": [record("1", "east", "2", "west", "open"), record("2", "east", "3", "west", "open"), record("3", "north", "", "", "closed")],
        "doors": {"2:east": {"leaf": "wood"}, "1:east": {"leaf": "none"}}, "kit_table": {"k": 1}, "frames": {}, "world": {"1": [0.5, 0.5]}}


class EdgesMerge(unittest.TestCase):
    def patch(self, **changed):
        patch = {"faces": ["2:east", "2:west", "1:east", "3:west"], "rooms": ["2"], "doors": {},
                 "edges": {"1:east|2:west": record("1", "east", "2", "west", "closed"),
                           "2:east|3:west": record("2", "east", "3", "west", "open")},
                 "kit_table": {"k": 2}, "frames": {}, "world": {"1": [0.5, 0.5]}}
        patch.update(changed)
        return patch

    def test_the_patch_faces_are_replaced_and_the_rest_kept(self):
        merged = edges_merge.merge(BASE, self.patch())
        self.assertEqual([e["kind"] for e in merged["edges"]], ["closed", "open", "closed"])
        self.assertEqual(merged["counts"], {"closed": 2, "open": 1})
        self.assertEqual(merged["doors"], {}, "a patch face with no door has none")
        self.assertEqual(merged["kit_table"], {"k": 2})
        self.assertEqual(merged["edges"][2], BASE["edges"][2])

    def test_the_shipped_coarse_marks_are_carried_to_closed_records(self):
        base = json.loads(json.dumps(BASE))
        base["edges"][0].update(kind="closed", coarse="ridge:4")
        base["edges"][2].update(coarse="", coarse_why="nothing behind fits")
        merged = edges_merge.merge(base, self.patch())
        self.assertEqual(merged["edges"][0].get("coarse"), "ridge:4", "a closed record re-baked keeps its key's mark")
        self.assertEqual(merged["edges"][2].get("coarse_why"), "nothing behind fits")
        table = {"edges": [record("1", "east", "2", "west", "open"), record("3", "north", "", "", "closed")]}
        self.assertEqual(edges_merge.carry_marks(base["edges"], table["edges"]), 1)
        self.assertNotIn("coarse", table["edges"][0], "an edge no longer closed takes no mark")
        self.assertEqual(table["edges"][1]["coarse_why"], "nothing behind fits")

    def test_a_moved_room_is_refused(self):
        self.assertIsNone(edges_merge.merge(BASE, self.patch(world={"1": [1.5, 0.5]})))

    def test_a_patch_without_the_whole_tables_is_an_error(self):
        patch = self.patch()
        del patch["world"]
        with self.assertRaises(ValueError):
            edges_merge.merge(BASE, patch)

    def test_the_tool_writes_through_no_link(self):
        with tempfile.TemporaryDirectory() as folder:
            folder = Path(folder)
            base = folder / "base.json.gz"
            with gzip.open(base, "wt") as handle:
                json.dump(BASE, handle)
            (folder / "patch.json").write_text(json.dumps(self.patch()))
            out = folder / "out.json.gz"
            out.symlink_to(base)
            done = subprocess.run([sys.executable, str(ROOT / "tools/edges_merge.py"), str(base), str(folder / "patch.json"), str(out)],
                                  capture_output=True, text=True)
            self.assertEqual(done.returncode, 0, done.stderr)
            self.assertFalse(out.is_symlink())
            with gzip.open(base, "rt") as handle:
                self.assertEqual(json.load(handle), BASE, "the base is untouched")
            (folder / "moved.json").write_text(json.dumps(self.patch(world={})))
            done = subprocess.run([sys.executable, str(ROOT / "tools/edges_merge.py"), str(base), str(folder / "moved.json"), str(out)],
                                  capture_output=True, text=True)
            self.assertEqual(done.returncode, 3, done.stdout)


if __name__ == "__main__":
    unittest.main()
