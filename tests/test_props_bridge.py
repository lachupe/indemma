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
        self.assertTrue({"3", "3r", "3l", "4", "6e", "6w", "8s", "8", "8t"} <= set(consumers()), consumers())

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


class TheBridge(unittest.TestCase):
    def test_it_writes_under_a_steps_tmp(self):
        with tempfile.TemporaryDirectory() as folder:
            tmp = os.path.join(folder, "work", "3l", "tmp")
            os.makedirs(tmp)
            path = godot_bridge.write({"mume:1": {"baked_props": []}}, tmp)
            self.assertTrue(path.startswith(tmp + os.sep))
            self.assertTrue(os.path.isfile(path))

    def test_it_refuses_any_other_folder(self):
        with tempfile.TemporaryDirectory() as folder:
            for name in ("data", os.path.join("data", "overlays"), "out", os.path.join("work", "3l", "out")):
                with self.assertRaises(godot_bridge.OutsideTheStep, msg=name):
                    godot_bridge.write({}, os.path.join(folder, name))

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
