"""Rules of the props pieces' readers and of the transitional Godot bridge (bake/props/godot_bridge.py): a missing store, missing pieces or
missing data is an error, never an empty result; every consumer's freshness holds the props pieces; the bridge file is written only under
a step's own tmp/ and only the step runner calls it.

    python3 -m unittest tests.test_props_bridge
"""
import importlib
import os
import re
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from unittest import mock  # noqa: E402

from bake import recipe, step_folders  # noqa: E402
from bake.props import amounts, contents, godot_bridge, kinds, pieces  # noqa: E402
from bake.shared.store import NoStore, Store  # noqa: E402

PROPS = kinds.ROOM


def consumers():
    return [tag for tag, code in recipe.RELEASE_STEPS.items() if ("store", PROPS) in code.reads]


class MissingIsAnError(unittest.TestCase):
    def test_no_store(self):
        with tempfile.TemporaryDirectory() as folder:
            with self.assertRaises(NoStore):
                pieces.load(os.path.join(folder, "none.sqlite"))

    def test_a_store_without_props_pieces(self):
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "pieces.sqlite")
            Store(path).close()
            with self.assertRaises(pieces.NoProps):
                pieces.load(path)

    def test_the_reread_file(self):
        with tempfile.TemporaryDirectory() as folder:
            with self.assertRaises(FileNotFoundError):
                amounts.load_rr7(os.path.join(folder, "none.jsonl.gz"))

    def test_the_contents_data(self):
        with tempfile.TemporaryDirectory() as folder:
            was = contents.rr.ROOT
            contents.rr.ROOT = folder
            try:
                with self.assertRaises(FileNotFoundError):
                    contents.load_contents()
            finally:
                contents.rr.ROOT = was


class EveryConsumerWakesOnProps(unittest.TestCase):
    def test_there_are_consumers(self):
        self.assertTrue({"3", "3r", "3l", "6e", "6w", "8s", "8", "8t"} <= set(consumers()), consumers())

    def test_a_transformer_that_reads_the_pieces_lists_them_in_its_inputs(self):
        for tag in consumers():
            entry = recipe.RELEASE_STEPS[tag].entry
            if not entry or not entry.startswith("bake.") or ".transform_" not in entry:
                continue
            module = importlib.import_module(entry)
            if hasattr(module, "INPUTS"):
                self.assertIn(PROPS, module.INPUTS, tag)

    def test_a_props_edit_wakes_the_layout_rooms_step(self):
        from bake.layout_rooms import transform_layout_rooms as layout_rooms
        with tempfile.TemporaryDirectory() as folder:
            store = Store(os.path.join(folder, "pieces.sqlite"))
            with store.tx() as tx:
                tx.put(PROPS, "mume:1", {"baked_props": []}, "props")
                tx.set_step(layout_rooms.NAME, "code")
                seen = tx.step(layout_rooms.NAME)["seen"]
            with store.tx() as tx:
                tx.put(PROPS, "mume:1", {"baked_props": ["well"]}, "props")
                self.assertTrue(tx.changed(layout_rooms.INPUTS, seen))
            store.close()

    def test_a_props_edit_wakes_the_ways_steps(self):
        from bake.layout import baked_layout
        from bake.ways import way_pieces, way_trace
        for stage in (baked_layout.LAND, baked_layout.SEAT):
            with tempfile.TemporaryDirectory() as folder:
                store = Store(os.path.join(folder, "pieces.sqlite"))
                with store.tx() as tx:
                    tx.put(PROPS, "mume:1", {"baked_props": []}, "props")
                    tx.set_step(way_pieces.BY, "code")
                    seen = tx.step(way_pieces.BY)["seen"]
                with store.tx() as tx:
                    tx.put(PROPS, "mume:1", {"baked_props": ["well"]}, "props")
                    self.assertTrue(tx.changed(way_trace.inputs(stage), seen), stage)
                store.close()

    def test_a_props_edit_wakes_the_room_it_is_of(self):
        from bake.layout import baked_layout
        from bake.ways import way_trace

        class Catalogue:
            ids = {"mume:1": "7"}

        found = way_trace.tokens_of({(PROPS, "mume:1")}, Catalogue(), baked_layout.LAND)
        self.assertIn("mume:1", found)
        self.assertIn(way_trace.ROOM + "7", found)

    def test_the_ways_load_no_world_without_props_pieces(self):
        from bake.ways import land_ways

        class Held:
            ids = {}

        with tempfile.TemporaryDirectory() as folder:
            store = Store(os.path.join(folder, "pieces.sqlite"))
            with store.tx() as tx:
                with self.assertRaises(pieces.NoProps):
                    land_ways.world_of(tx, Held())
            store.close()

    def test_a_godot_consumer_holds_the_bridge_code_in_its_static_code_key(self):
        for tag in consumers():
            code = recipe.RELEASE_STEPS[tag]
            if code.godot or recipe.GODOT_RUN in code.files:
                for name in godot_bridge.CODE:
                    self.assertIn(name, code.data, tag)


class TheTransformersSkipOnTheBridgeToo(unittest.TestCase):
    def test_a_transformer_of_a_godot_consumer_keys_its_skip_on_the_bridge_code(self):
        from bake.shared import manifest
        named = []
        for tag in consumers():
            code = recipe.RELEASE_STEPS[tag]
            entry = code.entry
            if not (code.godot and entry and entry.startswith("bake.") and ".transform_" in entry):
                continue
            module = importlib.import_module(entry)
            named.append(module.NAME)
            self.assertTrue(set(godot_bridge.CODE) <= set(manifest.step_row(module.NAME).data), "%s (%s)" % (module.NAME, tag))
        self.assertTrue(named)


class ARunWithoutTheStoreFails(unittest.TestCase):
    def test_a_godot_step_that_reads_props_ends_as_a_failure_with_its_log(self):
        from bake.shared import manifest, paths
        with tempfile.TemporaryDirectory() as tmp:
            project = os.path.join(tmp, "project")
            work = os.path.join(tmp, "work")
            os.makedirs(project)
            os.makedirs(work)
            steps = {"a": recipe.Code(writes=("one.txt",), files=(recipe.GODOT_RUN,), entry="bake.demo", reads=(("store", PROPS),))}
            with mock.patch.object(recipe, "RELEASE_STEPS", steps), \
                    mock.patch.object(manifest, "PROJECT", project), \
                    mock.patch.dict(os.environ, {paths.STORE_ENV: os.path.join(tmp, "none.sqlite"), "MUME_CACHE": os.path.join(tmp, "cache")}), \
                    mock.patch.object(step_folders, "step_sums", return_value={"a.sh": "1"}), \
                    mock.patch.object(step_folders.shutil, "which", return_value="/bin/true"):
                code = step_folders.run("a", work, ["./run.sh"])
            self.assertEqual(code, 1)
            with open(os.path.join(work, "a", step_folders.LOG)) as handle:
                self.assertIn("no piece store", handle.read())
            self.assertFalse(os.path.exists(os.path.join(work, "a", step_folders.DONE)))


class TheBridge(unittest.TestCase):
    def test_it_writes_under_a_steps_tmp(self):
        with tempfile.TemporaryDirectory() as folder:
            work = os.path.join(folder, "work")
            os.makedirs(os.path.join(work, "3l", "tmp"))
            path = godot_bridge.write({"mume:1": {"baked_props": []}}, work, "3l")
            self.assertTrue(path.startswith(os.path.join(os.path.realpath(work), "3l", "tmp") + os.sep))
            self.assertTrue(os.path.isfile(path))

    def test_it_refuses_a_tag_that_is_no_step(self):
        with tempfile.TemporaryDirectory() as folder:
            with self.assertRaises(godot_bridge.OutsideTheStep):
                godot_bridge.write({}, folder, "nostep")

    def test_it_refuses_a_work_folder_under_data(self):
        from bake.shared import paths
        with self.assertRaises(godot_bridge.OutsideTheStep):
            godot_bridge.write({}, os.path.join(paths.ROOT, "data", "work"), "3l")

    def test_it_refuses_a_work_folder_inside_another_step(self):
        with tempfile.TemporaryDirectory() as folder:
            outer = os.path.join(folder, "work", "3r")
            os.makedirs(os.path.join(outer, "out"))
            with self.assertRaises(godot_bridge.OutsideTheStep):
                godot_bridge.write({}, os.path.join(outer, "out", "work"), "3l")

    def test_it_follows_no_symlink(self):
        for linked in ("3l", os.path.join("3l", "tmp"), os.path.join("3l", "tmp", godot_bridge.FOLDER),
                       os.path.join("3l", "tmp", godot_bridge.FOLDER, godot_bridge.FILE)):
            with self.subTest(linked), tempfile.TemporaryDirectory() as folder:
                work, elsewhere = os.path.join(folder, "work"), os.path.join(folder, "elsewhere")
                os.makedirs(elsewhere)
                os.makedirs(os.path.dirname(os.path.join(work, linked)), exist_ok=True)
                os.symlink(elsewhere, os.path.join(work, linked))
                with self.assertRaises(godot_bridge.OutsideTheStep):
                    godot_bridge.write({}, work, "3l")
                self.assertEqual(os.listdir(elsewhere), [])

    def test_only_the_step_runner_and_the_recipe_use_it(self):
        found = []
        for base in ("bake", "tools", "tests"):
            for here, _dirs, files in os.walk(os.path.join(ROOT, base)):
                for name in files:
                    path = os.path.join(here, name)
                    if name.endswith((".py", ".sh")) and re.search(r"godot_bridge", open(path, encoding="utf-8").read()):
                        found.append(os.path.relpath(path, ROOT))
        self.assertEqual(sorted(found), ["bake/props/godot_bridge.py", "bake/recipe.py", "bake/step_folders.py", "tests/test_props_bridge.py"])


if __name__ == "__main__":
    unittest.main()
