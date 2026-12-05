"""The door patch as the difference of two edge tables (bake/edge_patch.py, FEAT.516, ADR 0257 D8), on the made-up tables of
tests/test_edge_pieces.py: for each scripted edit the patch names every face of every changed, new or removed edge and door, and nothing
else; its doors are the new table's doors of those faces; its edges every new edge touching one of them; the land bake's marks on the
kept file (the coarse marks, and the gem fronts' marks, laid on NEW by their owner, bake/gem_fronts.py: FABLE-REVIEW-S2 F1) change
nothing, while a real edit of a gem way keeps its gem mark in the patch; `base` is the sha256 of the kept file; the CLI writes it. And the pair in tests/fixtures/door_patch_pair.json, which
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
from bake import edge_patch, edge_pieces, gem_fronts  # noqa: E402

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

    def gem_table(self):
        """The made-up table with a way into a gem-fronted space (edge 1:east|2:west, its portal into space:hall, a doorway piece) and
        the fronts of a made-up gem row of room 1 for that space."""
        table = made.base_table()
        way = table["edges"][1]
        way["portal"] = {"space": "space:hall", "piece": "door", "look": "door"}
        way["doorway"] = {"piece": "gate", "file": "res://gate.glb", "family": "dungeonkit", "kit": "stone"}
        return table, {"space:hall": ("gem:hall-front", {"1"})}

    def test_the_land_bakes_gem_marks_are_no_difference(self):
        table, fronts = self.gem_table()
        kept = copy.deepcopy(table)                     # the kept file: marked by the owners, as coarse_bodies.extras() marks it
        self.assertEqual(gem_fronts.apply(kept["edges"], fronts), {"gem:hall-front": 1})
        kept["edges"][2]["coarse"] = "forest:3"
        got = edge_patch.patch(kept, table, [], "", fronts)
        self.assertEqual((got["faces"], got["doors"], got["edges"]), ([], {}, {}))
        unmarked = edge_patch.patch(kept, table, [], "")       # the bug class: NEW compared unmarked names the gem way
        self.assertEqual(unmarked["faces"], ["1:east", "2:west"])

    def test_an_edit_of_a_gem_way_keeps_its_gem_mark(self):
        table, fronts = self.gem_table()
        kept = copy.deepcopy(table)
        gem_fronts.apply(kept["edges"], fronts)
        table["doors"]["1:east"]["size"] = 0.6
        got = edge_patch.patch(kept, table, ["1"], "", fronts)
        self.assertEqual(got["faces"], ["1:east"])
        record = got["edges"]["1:east|2:west"]
        self.assertEqual((record["portal"]["gem"], record["portal"]["piece"], record["doorway"]["piece"]), ("gem:hall-front", "", ""))

    def test_cli_writes_the_patch_with_the_kept_files_stamp(self):
        with tempfile.TemporaryDirectory() as folder:
            base_file, emit, out = (os.path.join(folder, n) for n in ("edges.json.gz", "emit.json.gz", "patch.json"))
            with open(base_file, "wb") as handle:
                handle.write(edge_pieces.gz(edge_pieces.text(made.base_table())))
            with open(emit, "wb") as handle:
                handle.write(edge_pieces.gz(edge_pieces.text(made.edited("door_gone"))))
            map_file = os.path.join(folder, "map.xml")
            with open(map_file, "w", encoding="utf-8") as handle:
                handle.write('<map><room id="1" server_id="101" name="a"><coord x="0" y="0" z="0"/></room></map>\n')
            self.assertEqual(edge_patch.main([base_file, emit, out, "--rooms=2", "--map=" + map_file]), 0)
            with open(out, encoding="utf-8") as handle:
                got = json.load(handle)
            with open(base_file, "rb") as handle:
                self.assertEqual(got["base"], hashlib.sha256(handle.read()).hexdigest())
            self.assertEqual((got["rooms"], got["faces"]), (["2"], ["2:west"]))
            self.assertEqual(edge_patch.main([os.path.join(folder, "none.gz"), emit, out, "--map=" + map_file]), 2)

    def test_the_godot_smokes_pair_is_this_definition(self):
        with open(PAIR, encoding="utf-8") as handle:
            pair = json.load(handle)
        self.assertEqual(edge_patch.patch(pair["base"], pair["new"], pair["patch"]["rooms"], pair["patch"]["base"]), pair["patch"])


if __name__ == "__main__":
    unittest.main()
