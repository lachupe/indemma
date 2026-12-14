"""Data is never code (MAPEDIT.1330's 72-minute rebake, cause 1): a code key holds code, a step's tables are its data key beside it
(bake/shared/manifest.py step_data(), code_ran.Kept), and the overlay layers are per-room data, read into each room's input pieces
(bake/inputs/ingest.py), never a step's key. Ratchets at 0: no data/ path in a code key's files, no overlay layer in a step's tables.

    python3 -m unittest tests.test_data_not_code
"""
import os
import re
import sys
import unittest
from unittest import mock

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, ROOT)

from bake.room_tiles import kinds  # noqa: E402
from bake.shared import code_ran, manifest, overlay_defaults  # noqa: E402
from bake.shared.store import Store  # noqa: E402

LAYERS = set(overlay_defaults.DEFAULTS)
GODOT_STEPS = sorted(name for name, row in manifest.STEP_CODE.items() if row.godot)
KEPT_STEPS = ("layout_rooms", "edge_land", "far_levels", "room_tiles")
ONE_ROOM = overlay_defaults.HAND


def gd_consts(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
        return dict(re.findall(r'^const (\w+): String = "([^"]+)"', handle.read(), re.M))


class Ratchets(unittest.TestCase):
    def test_no_code_key_holds_a_data_file(self):
        for step in GODOT_STEPS:
            with self.subTest(step):
                files = manifest.godot_file_sums(manifest.step_row(step).godot)
                self.assertEqual([rel for rel in files if rel.startswith(manifest.DATA_FOLDER)], [])
        self.assertEqual([rel for rel in kinds.code_stamp() if rel.startswith(manifest.DATA_FOLDER)], [])

    def test_no_step_keys_an_overlay_layer(self):
        for table in (manifest.STEP_CODE, manifest.TOOL_CODE):
            for name, row in table.items():
                with self.subTest(name):
                    self.assertEqual(sorted(LAYERS & set(row.data)), [])
                    self.assertEqual(sorted(LAYERS & set(manifest.step_tables(name))), [])

    def test_the_layers_are_the_games_layers(self):
        """overlay_defaults.DEFAULTS is MapOverlay.DEFAULTS, in order: the per-room data the game merges is the data the bake ingests."""
        own = gd_consts("src/shared/map/map_overlay.gd")
        schema = gd_consts("src/shared/map/overlay_schema.gd")
        with open(os.path.join(ROOT, "src/shared/map/map_overlay.gd"), encoding="utf-8") as handle:
            listed = re.search(r"const DEFAULTS: Array\[String\] = \[(.*?)\]", handle.read(), re.S).group(1)
        names = [item.strip() for item in listed.split(",") if item.strip()]
        game = [item.strip('"') if item.startswith('"') else schema[item.split(".", 1)[1]] if "." in item else own[item] for item in names]
        self.assertEqual([rel[len("res://"):] for rel in game], list(overlay_defaults.DEFAULTS))

    def test_every_section_of_a_layer_is_ingested(self):
        from bake.inputs import ingest
        self.assertEqual(sorted(LAYERS - set(ingest.LAYERS)), [])


class OneRoomEdit(unittest.TestCase):
    """An edit of one room in layout_hand.json leaves 8f's and 8t's code keys and 3l's and 6e's code part (Kept.static) unchanged."""

    def keys(self):
        return ({step: manifest.static_code(step) for step in KEPT_STEPS}, {step: manifest.step_data(step) for step in KEPT_STEPS},
                kinds.code_key(kinds.code_stamp()))

    def test_one_room_edit_keeps_every_code_key(self):
        before = self.keys()
        sha = manifest.code_sha

        def edited(path):
            return "edited" if os.path.realpath(path) == os.path.realpath(os.path.join(manifest.PROJECT, ONE_ROOM)) else sha(path)
        with mock.patch.object(manifest, "code_sha", side_effect=edited):
            after = self.keys()
        self.assertEqual(after, before)


class KeptData(unittest.TestCase):
    def setUp(self):
        import tempfile
        self.folder = tempfile.TemporaryDirectory()
        self.store = Store(os.path.join(self.folder.name, "pieces.sqlite"))

    def tearDown(self):
        self.store.close()
        self.folder.cleanup()

    def settled(self, data):
        with self.store.tx() as tx, code_ran.step("fixture_step") as run:
            kept = code_ran.Kept(tx, "fixture_step", None, "static", data)
            return kept.settle(tx, run)

    def test_a_table_edit_runs_the_step_with_its_code_current(self):
        state = self.settled({"data/vocab/words.json": "a" * 64})
        with self.store.tx() as tx:
            same = code_ran.Kept(tx, "fixture_step", state, "static", {"data/vocab/words.json": "a" * 64})
            moved = code_ran.Kept(tx, "fixture_step", state, "static", {"data/vocab/words.json": "b" * 64})
            other_code = code_ran.Kept(tx, "fixture_step", state, "another", {"data/vocab/words.json": "a" * 64})
        self.assertTrue(same.fresh())
        self.assertTrue(moved.current)
        self.assertFalse(moved.fresh())
        self.assertEqual(moved.why, "data: data/vocab/words.json")
        self.assertFalse(other_code.current)
        self.assertEqual(other_code.why, "the Godot reach")

    def test_a_state_kept_before_the_data_key_is_not_fresh(self):
        """A `<set>|<static>` state (kept before the data key) of a step with tables runs the step once: its tables count as changed."""
        state = self.settled({"data/vocab/words.json": "a" * 64})
        old = state.rpartition("|")[0]
        with self.store.tx() as tx:
            kept = code_ran.Kept(tx, "fixture_step", old, "static", {"data/vocab/words.json": "a" * 64})
        self.assertTrue(kept.current)
        self.assertFalse(kept.fresh())
        self.assertEqual(kept.why, "data: data/vocab/words.json")


class RoomTilesMigration(unittest.TestCase):
    def test_a_family_kept_without_a_data_key_is_produced_again(self):
        """A room_tiles IN record put before the data key (no "data") is no kept stamp: 8t produces that family again."""
        import tempfile
        from bake.room_tiles import produce
        with tempfile.TemporaryDirectory() as folder:
            store = Store(os.path.join(folder, "pieces.sqlite"))
            try:
                with store.tx() as tx:
                    tx.put(kinds.IN, "10|ground", {"stamp": "a10", "code": "c" * 64}, produce.STEP)
                    tx.put_bytes(kinds.GROUND, "10", b"made", produce.STEP)
                self.assertEqual(produce.kept_stamps(store, "c" * 64, "data/world/bake.json=" + "d" * 16), {})
            finally:
                store.close()


if __name__ == "__main__":
    unittest.main()
