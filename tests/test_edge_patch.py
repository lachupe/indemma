"""The door patch as the difference of two edge tables (bake/edge_patch.py, FEAT.516, ADR 0257 D8), on the made-up tables of
tests/test_edge_pieces.py: for each scripted edit the patch names every face of every changed, new or removed edge and door, and nothing
else; its doors are the new table's doors of those faces; its edges every new edge touching one of them; the kept file's coarse marks
change nothing; `base` is the sha256 of the kept file; the CLI writes it. And the pair in tests/fixtures/door_patch_pair.json, which
tests/door_rebake_smoke.gd lays over its base in Godot, is what patch() makes of it (one definition, both sides).

    python3 -m unittest tests.test_edge_patch
"""
import copy
import hashlib
import json
import os
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT, HERE]
import test_edge_pieces as made  # noqa: E402
from bake import edge_patch, edge_pieces  # noqa: E402

PAIR = os.path.join(HERE, "fixtures", "door_patch_pair.json")

# edit -> the faces it must name
FACES = {
    "value": {"2:north", "3:south"},
    "removed": {"3:east"},
    "inserted": {"4:south", "5:north"},
    "rekeyed": {"5:west", "1:east", "4:west"},
    "door_gone": {"2:west"},
    "frame_added": set(), "frame_renamed": set(), "into_world": set(), "out_of_world": set(), "model_added": set(),
}


def faces_of(record):
    return set(edge_patch.faces_of(record))


class EdgePatchTest(unittest.TestCase):
    def test_every_edit_names_exactly_its_faces(self):
        base = made.base_table()
        for name, want in FACES.items():
            with self.subTest(edit=name):
                new = made.edited(name)
                got = edge_patch.patch(base, new, ["1"], "abc")
                self.assertEqual(set(got["faces"]), want)
                self.assertEqual(got["faces"], sorted(got["faces"]))
                self.assertEqual(got["doors"], {f: new["doors"][f] for f in want if f in new["doors"]})
                self.assertEqual(got["edges"], {r["key"]: r for r in new["edges"] if faces_of(r) & want})
                self.assertEqual((got["schema"], got["base"], got["rooms"]), (1, "abc", ["1"]))

    def test_equal_tables_and_coarse_marks_make_an_empty_patch(self):
        base = made.base_table()
        marked = copy.deepcopy(base)
        marked["edges"][2]["coarse"] = "forest:3"
        marked["edges"][3]["coarse_why"] = "handed"
        got = edge_patch.patch(marked, base)
        self.assertEqual((got["faces"], got["doors"], got["edges"]), ([], {}, {}))

    def test_cli_writes_the_patch_with_the_kept_files_stamp(self):
        with tempfile.TemporaryDirectory() as folder:
            base_file, emit, out = (os.path.join(folder, n) for n in ("edges.json.gz", "emit.json.gz", "patch.json"))
            with open(base_file, "wb") as handle:
                handle.write(edge_pieces.gz(edge_pieces.text(made.base_table())))
            with open(emit, "wb") as handle:
                handle.write(edge_pieces.gz(edge_pieces.text(made.edited("door_gone"))))
            self.assertEqual(edge_patch.main([base_file, emit, out, "--rooms=2"]), 0)
            with open(out, encoding="utf-8") as handle:
                got = json.load(handle)
            with open(base_file, "rb") as handle:
                self.assertEqual(got["base"], hashlib.sha256(handle.read()).hexdigest())
            self.assertEqual((got["rooms"], got["faces"]), (["2"], ["2:west"]))
            self.assertEqual(edge_patch.main([os.path.join(folder, "none.gz"), emit, out]), 2)

    def test_the_godot_smokes_pair_is_this_definition(self):
        with open(PAIR, encoding="utf-8") as handle:
            pair = json.load(handle)
        self.assertEqual(edge_patch.patch(pair["base"], pair["new"], pair["patch"]["rooms"], pair["patch"]["base"]), pair["patch"])


if __name__ == "__main__":
    unittest.main()
