"""tools/meshy_kit/install.py's two silent-damage traps (docs/tasks/agent-efficiency/PLAN.md, H's notes): the provenance of a
pack keeps the recorded files it cannot see, and imported_pieces.json keeps its own order.

    python3 -m unittest tests.test_meshy_install
"""
import contextlib
import importlib.util
import io
import json
import os
import tempfile
import unittest
from unittest import mock

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
spec = importlib.util.spec_from_file_location("meshy_install", os.path.join(ROOT, "tools", "meshy_kit", "install.py"))
install = importlib.util.module_from_spec(spec)
spec.loader.exec_module(install)


class Traps(unittest.TestCase):
    def test_provenance_keeps_the_files_it_cannot_see(self):
        with tempfile.TemporaryDirectory() as tmp:
            os.makedirs(os.path.join(tmp, "pack"))
            open(os.path.join(tmp, "pack/a.glb"), "w").close()
            old_root, install.ROOT = install.ROOT, tmp
            try:
                recorded = [{"path": "pack/a.glb", "bytes": 1, "sha256": "old"},
                            {"path": "pack/b.glb", "bytes": 2, "sha256": "b"},
                            {"path": "pack/gone.glb", "bytes": 3, "sha256": "c"}]
                seen = [{"path": "pack/a.glb", "bytes": 0, "sha256": "new"}]
                merged = install.merge_files(recorded, seen)
            finally:
                install.ROOT = old_root
        by_path = {f["path"]: f for f in merged}
        self.assertEqual(sorted(by_path), ["pack/a.glb", "pack/b.glb", "pack/gone.glb"])
        self.assertEqual(by_path["pack/a.glb"]["sha256"], "new", "a file seen takes the fresh hash")
        self.assertEqual(by_path["pack/b.glb"]["sha256"], "b", "a file it cannot see keeps its record")

    def test_pieces_keep_the_files_order_and_a_new_one_joins_its_kit(self):
        original = ["zeta_1", "kit_b", "kit_a", "alpha_1"]
        pieces = {"alpha_1": 1, "kit_a": 2, "kit_b": 3, "zeta_1": 4, "kit_c": 5, "kit_d": 6}
        ordered = install.keep_order(pieces, original, "kit_")
        self.assertEqual(list(ordered), ["zeta_1", "kit_b", "kit_a", "kit_c", "kit_d", "alpha_1"])
        self.assertEqual(install.keep_order({"a": 1}, [], "x_").get("a"), 1)


class Rows(unittest.TestCase):
    def test_a_piece_registered_again_keeps_its_detail_levels(self):
        levels = ["res://pack/Oak_LOD1.glb", "res://pack/Oak_LOD2.glb"]
        item = {"name": "Oak", "piece": "oak", "what": "an oak", "target": [{"none": "a test"}], "lod": levels, "tree": True}
        with tempfile.TemporaryDirectory() as tmp:
            pieces, rules, kit = (os.path.join(tmp, name) for name in ("pieces.json", "rules.json", "kit.json"))
            for path, value in ((pieces, {"pieces": {"t_oak": {"lod": levels}}}), (rules, {"kinds": {}}),
                                (kit, {"kit": "t", "piece_prefix": "t_", "dest": "pack", "items": {"1": item}, "assign": {}})):
                with open(path, "w", encoding="utf-8") as file:
                    json.dump(value, file)
            with mock.patch.multiple(install, ROOT=tmp, PIECES_FILE=pieces, RULES_FILE=rules, assign_kinds=mock.DEFAULT,
                                     bounds=lambda _path: (3.0, 5.0, 2.0), triangles=lambda _path: 100), \
                    mock.patch.object(install.bridge_walk, "bridge_pieces", return_value=()), \
                    mock.patch("sys.argv", ["install.py", kit, "--no-blender", "--no-import"]), \
                    contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                install.main()
            with open(pieces, encoding="utf-8") as file:
                row = json.load(file)["pieces"]["t_oak"]
        self.assertEqual((row["lod"], row["height"]), (levels, 5.0))

    def test_a_piece_registered_again_keeps_the_height_it_is_drawn_at_and_its_base(self):
        item = {"name": "Reed", "piece": "reed", "what": "a reed", "target": [{"none": "a test"}]}
        with tempfile.TemporaryDirectory() as tmp:
            pieces, rules, kit = (os.path.join(tmp, name) for name in ("pieces.json", "rules.json", "kit.json"))
            for path, value in ((pieces, {"pieces": {"t_reed": {"drawn": 1.5, "plant": True, "base": 0.3}}}), (rules, {"kinds": {}}),
                                (kit, {"kit": "t", "piece_prefix": "t_", "dest": "pack", "items": {"1": item}, "assign": {}})):
                with open(path, "w", encoding="utf-8") as file:
                    json.dump(value, file)
            with mock.patch.multiple(install, ROOT=tmp, PIECES_FILE=pieces, RULES_FILE=rules, assign_kinds=mock.DEFAULT,
                                     bounds=lambda _path: (3.0, 5.0, 2.0), triangles=lambda _path: 100), \
                    mock.patch.object(install.bridge_walk, "bridge_pieces", return_value=()), \
                    mock.patch("sys.argv", ["install.py", kit, "--no-blender", "--no-import"]), \
                    contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                install.main()
            with open(pieces, encoding="utf-8") as file:
                row = json.load(file)["pieces"]["t_reed"]
        self.assertEqual((row["drawn"], row["plant"], row["base"], row["height"]), (1.5, True, 0.3, 5.0))


KINDS = {"ruins": {}, "table": {}}


def catalogue(**item):
    return {"kit": "k", "items": {"1": {"name": "A", **item}}, "assign": {}}


class Targets(unittest.TestCase):
    """Every catalogued item names where it is used; no model is cut to a budget."""

    def problems(self, cat):
        return install.check_targets(cat, KINDS)[0]

    def test_an_item_without_a_target_stops_the_run_and_is_listed(self):
        found = self.problems(catalogue())
        self.assertEqual(len(found), 1)
        self.assertIn("item 1 (A)", found[0])

    def test_none_needs_its_reason_and_hand_its_rooms(self):
        self.assertTrue(self.problems(catalogue(target=[{"none": ""}])))
        self.assertTrue(self.problems(catalogue(target=[{"hand": "the gate hall"}])))
        self.assertEqual(self.problems(catalogue(target=[{"none": "kept for the Dwarf-road bridges"}])), [])

    def test_a_kind_must_exist_and_be_assigned_the_item(self):
        cat = catalogue(target=["ruins:numenorean"])
        self.assertTrue(self.problems(cat), "a kind the catalogue's assign does not give the item")
        cat["assign"] = {"ruins": {"pieces": [{"item": 1}]}}
        self.assertEqual(self.problems(cat), [])
        self.assertTrue(self.problems(catalogue(target=["nonesuch"])))
        self.assertTrue(self.problems(catalogue(target=[{"kind": "ruins", "state": ["haunted"]}])))

    def test_an_item_the_assign_names_has_its_kind_as_target(self):
        cat = catalogue()
        cat["assign"] = {"table": {"pieces": [{"item": 1}]}}
        self.assertEqual(self.problems(cat), [])

    def test_front_kit_hand_give_a_checklist(self):
        cat = catalogue(target=[{"front": "the inn"}, {"kit": "elven wall"}, {"hand": "gate", "rooms": [12]}])
        problems, todo = install.check_targets(cat, KINDS)
        self.assertEqual(problems, [])
        self.assertEqual(len(todo), 3)

    def test_tags_go_to_the_any_entry(self):
        cat = catalogue(target=[{"kind": "ruins", "culture": ["dwarven"], "state": ["ruined"]}])
        self.assertEqual(install.tagged(cat, 1, "ruins", "p"), {"piece": "p", "culture": ["dwarven"], "state": ["ruined"]})
        self.assertEqual(install.tagged(catalogue(target=["ruins"]), 1, "ruins", "p"), "p")

    def test_a_model_over_a_quarter_over_its_cap_is_refused(self):
        item = {"name": "A"}
        self.assertIsNone(install.cap_problem(5000, item, {}, "x"), "a quarter over the prop cap is accepted")
        self.assertIn("regenerate", install.cap_problem(5001, item, {}, "x"))
        self.assertIsNone(install.cap_problem(10000, {"class": "building"}, {}, "x"))
        self.assertTrue(install.cap_problem(10001, {"class": "building"}, {}, "x"))
        self.assertTrue(install.cap_problem(1, {"class": "castle"}, {}, "x"), "an unknown class")

    def test_a_gem_models_ceiling_is_its_study_target(self):
        for target, ceiling in install.GEM_TARGETS.items():
            item = {"class": "gem", "study_target": target}
            self.assertIsNone(install.cap_problem(ceiling, item, {}, "x"))
            self.assertIn("regenerate", install.cap_problem(ceiling + 1, item, {}, "x"))
        self.assertIsNone(install.cap_problem(ceiling, {}, {"class": "gem", "study_target": target}, "x"), "the catalogue's class and target")
        self.assertIn("study_target", install.cap_problem(1, {"class": "gem"}, {}, "x"), "a gem names its target")


if __name__ == "__main__":
    unittest.main()
