"""tools/assets.py (FEAT.440 step 3, ADR 0197): the one asset lifecycle over the existing records: find, add, retire, the
release report, which installed items go into the release. Rules on scratch trees only.

    python3 -m unittest tests.test_assets_tool
"""
# guards: tools/assets.py tools/release_set.py
import json
import os
import shutil
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import assets  # noqa: E402
import release_set as rs  # noqa: E402

LIB = {"props": ("assets/props", {"kit/Rock.glb": 1000, "kit/Rock.glb.import": 10, "kit/Tree.glb": 2000,
                                  "README.md": 5}),
       "emaceart": ("assets/emaceart", {"House.fbx": 300})}


class Scratch(unittest.TestCase):
    def setUp(self):
        self.root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.root)

    def write(self, rel, data):
        full = os.path.join(self.root, rel)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, "w") as f:
            f.write(data if isinstance(data, str) else json.dumps(data))


class AddAndRetire(Scratch):
    def test_add_checks_a_library_file_out_and_retire_takes_it_back(self):
        rs.write(self.root, "props", "assets/props", ["kit/Rock.glb"])
        changed = assets.change_set(self.root, LIB, ["res://assets/props/kit/Tree.glb"], add=True)
        self.assertEqual(changed, {"props": ["kit/Tree.glb"]})
        self.assertEqual(rs.listed(self.root, "props"), {"kit/Rock.glb", "kit/Tree.glb"})
        assets.change_set(self.root, LIB, ["assets/props/kit/Rock.glb"], add=False)
        self.assertEqual(rs.listed(self.root, "props"), {"kit/Tree.glb"})

    def test_add_to_a_pack_without_a_list_is_refused_not_cut_to_one_file(self):
        """FEAT.440 review finding 9: a pack without a list ships whole; the first add must not make it that one file."""
        with self.assertRaises(ValueError) as stop:
            assets.change_set(self.root, LIB, ["assets/props/kit/Tree.glb"], add=True)
        self.assertIn("no release list", str(stop.exception))
        self.assertIsNone(rs.listed(self.root, "props"))

    def test_a_file_outside_the_library_or_every_pack_is_refused(self):
        with self.assertRaises(ValueError):
            assets.change_set(self.root, LIB, ["assets/props/kit/Missing.glb"], add=True)
        with self.assertRaises(ValueError):
            assets.change_set(self.root, LIB, ["src/main.gd"], add=True)


class Report(Scratch):
    def test_the_release_report_counts_the_set_and_names_closed_files(self):
        rs.write(self.root, "props", "assets/props", ["kit/Rock.glb"])
        rs.write(self.root, "emaceart", "assets/emaceart", ["House.fbx"])
        self.write("data/asset-provenance.json", {"packs": [
            {"id": "e", "imported": "assets/emaceart", "license": "EmacEArt Asset License", "redistribution_allowed": False},
            {"id": "k", "imported": "assets/props/kit", "license": "CC0-1.0"}]})
        rep = assets.release_report(self.root, LIB)
        self.assertEqual(rep["packs"]["props"]["files"], 3)          # Rock, its .import, the pack's README
        self.assertEqual(rep["packs"]["props"]["library_files"], 4)
        self.assertEqual(rep["closed"], ["assets/emaceart/House.fbx"])
        self.assertEqual(rep["licences"]["CC0-1.0"], 1010)


class Find(Scratch):
    def test_find_reports_files_things_requests_and_keep_jobs(self):
        rs.write(self.root, "props", "assets/props", ["kit/Rock.glb"])
        self.write(assets.PIECES, {"pieces": {"kit_rock": {"path": "res://assets/props/kit/Rock.glb", "what": "a mossy rock"}}})
        self.write("data/things/prop/mossy-rock.json", {"id": "prop:mossy-rock", "status": "installed", "models": [{}]})
        self.write(assets.REQUESTS, "| Thing id | For |\n| `prop:mossy-rock` | the Old Forest | FEAT.1 | P2 | installed | x |\n")
        keep = os.path.join(self.root, "keep-meshy")
        os.makedirs(os.path.join(keep, "mossy-rock-2026"))
        found = assets.find(self.root, ["Rock"], LIB, keep)
        self.assertTrue(any("Rock.glb" in f and "released" in f for f in found["files"]))
        self.assertEqual(len(found["things"]), 1)
        self.assertEqual(len(found["requests"]), 1)
        self.assertEqual(found["keep"], [os.path.join(keep, "mossy-rock-2026")])
        self.assertTrue(any("Tree.glb" in f for f in assets.find(self.root, ["tree"], LIB, keep)["files"]))


class Reserve(Scratch):
    def test_a_reserved_folder_is_released_marked_and_kept_from_retiring(self):
        rs.write(self.root, "props", "assets/props", ["kit/Rock.glb"])
        paths_ = assets.expand(["assets/props/kit"], LIB)
        self.assertEqual(paths_, ["assets/props/kit/Rock.glb", "assets/props/kit/Tree.glb"])
        assets.mark(self.root, LIB, paths_, "the warrens reshaping (FEAT.242)")
        self.assertEqual(rs.listed(self.root, "props"), {"kit/Rock.glb", "kit/Tree.glb"})
        self.assertEqual(rs.reservations(self.root, "props"),
                         {"kit/Rock.glb": "the warrens reshaping (FEAT.242)", "kit/Tree.glb": "the warrens reshaping (FEAT.242)"})
        self.assertEqual(dict(assets.all_reservations(self.root, LIB)),
                         {"the warrens reshaping (FEAT.242)": ["assets/props/kit/Rock.glb", "assets/props/kit/Tree.glb"]})
        assets.change_set(self.root, LIB, ["assets/props/kit/Rock.glb"], add=True)       # a later write keeps the marks
        self.assertIn("kit/Tree.glb", rs.reservations(self.root, "props"))
        assets.mark(self.root, LIB, ["assets/props/kit/Tree.glb"], None)
        self.assertEqual(set(rs.reservations(self.root, "props")), {"kit/Rock.glb"})
        self.assertIn("kit/Tree.glb", rs.listed(self.root, "props"), "unreserving keeps the file released")

    def test_retire_guards_see_a_path_in_any_spelling(self):
        """Finding 8: ./assets//props/kit/Rock.glb, an absolute path and res:// are the reserved file, not a new one."""
        rs.write(self.root, "props", "assets/props", ["kit/Rock.glb"], {"kit/Rock.glb": "FEAT.242"})
        for spelling in ("./assets/props/kit/Rock.glb", "assets//props/kit/Rock.glb", "res://assets/props/kit/Rock.glb",
                         os.path.join(self.root, "assets/props/kit/Rock.glb")):
            with mock.patch.object(assets, "ROOT", self.root), mock.patch.object(assets, "library", return_value=LIB):
                self.assertEqual(assets.main(["retire", spelling]), 1, spelling)
            self.assertEqual(rs.listed(self.root, "props"), {"kit/Rock.glb"}, spelling)

    def test_retire_refuses_a_reserved_file(self):
        rs.write(self.root, "props", "assets/props", ["kit/Rock.glb"], {"kit/Rock.glb": "FEAT.242"})
        with mock.patch.object(assets, "ROOT", self.root), mock.patch.object(assets, "library", return_value=LIB):
            self.assertEqual(assets.main(["retire", "assets/props/kit/Rock.glb"]), 1)
        self.assertEqual(rs.listed(self.root, "props"), {"kit/Rock.glb"})

    def test_a_reserved_unused_file_is_no_retire_candidate(self):
        import asset_census as ac
        rs.write(self.root, "props", "assets/props", ["kit/Rock.glb", "kit/Tree.glb"], {"kit/Tree.glb": "FEAT.242"})
        rows = {"assets/props/kit/Rock.glb": {"pack": "props", "status": "unreferenced"},
                "assets/props/kit/Tree.glb": {"pack": "props", "status": "unreferenced"}}
        fails, _ = ac.release_problems(rows, self.root, [("props", "assets/props", None)], False)
        self.assertEqual([f.split(":")[0] for f in fails], ["assets/props/kit/Rock.glb"])


class Request(Scratch):
    def test_a_request_is_one_row_and_never_two_for_a_thing(self):
        self.write(assets.REQUESTS, "# Requests\n\n| Thing id | For |\n|---|---|\n| `prop:a` | x | FEAT.1 | P2 | requested | | prop |\n\nAfter.\n")
        row = assets.request_row(self.root, "module:troll-arch", "the warrens", "FEAT.242; Caves", "P1", "module")
        text = assets.load_text(os.path.join(self.root, assets.REQUESTS))
        self.assertIn("| `prop:a` |", text.split(row)[0], "the new row comes after the table's last row")
        self.assertTrue(text.split(row)[1].startswith("\n\nAfter."))
        with self.assertRaises(ValueError):
            assets.request_row(self.root, "module:troll-arch", "again", "FEAT.9")


class Install(Scratch):
    def test_items_that_name_a_use_go_to_the_release_and_none_targets_stay_out(self):
        self.write("cat.json", {"piece_prefix": "k_", "items": {
            "1": {"piece": "rock", "target": "boulder"},
            "2": {"piece": "tree", "target": {"none": "kept for the Old Forest"}},
            "3": {"piece": "well"},
            "4": {"piece": "stray"}},
            "assign": {"well": {"pieces": [{"item": 3}]}}})
        self.assertEqual(assets.used_items(os.path.join(self.root, "cat.json")), ["k_rock", "k_well"])


if __name__ == "__main__":
    unittest.main()
