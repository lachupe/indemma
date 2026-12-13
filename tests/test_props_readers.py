"""Rules of the props pieces' readers: a missing store, missing pieces or missing data is an error, never an empty result; every
consumer's freshness holds the props pieces.

    python3 -m unittest tests.test_props_readers
"""
import importlib
import os
import re
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import recipe  # noqa: E402
from bake.props import amounts, contents, kinds, pieces  # noqa: E402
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
        self.assertTrue({"3", "3r", "3l", "6e", "6w", "8s", "8"} <= set(consumers()), consumers())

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


if __name__ == "__main__":
    unittest.main()
