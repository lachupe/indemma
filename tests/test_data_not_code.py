"""Data is never code (MAPEDIT.1330's 72-minute rebake, cause 1): a code key holds code, a step's tables are its data key beside it
(bake/shared/manifest.py step_data(), code_ran.Kept), and the overlay layers are per-room data, read into each room's input pieces
(bake/inputs/ingest.py), never a step's key. Ratchets at 0: no data/ path in a code key's files, no overlay layer in a step's tables.

    python3 -m unittest tests.test_data_not_code
"""
import importlib
import os
import re
import sys
import tempfile
import unittest
import uuid
from unittest import mock

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, ROOT)

from bake.room_tiles import kinds  # noqa: E402
from bake.shared import code_ran, found_layer, manifest, map_seed, overlay_defaults  # noqa: E402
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

    def test_release_folder_keys_hold_no_data_as_code_and_no_per_room_tables(self):
        from bake import step_folders
        for tag in step_folders.order():
            with self.subTest(tag):
                self.assertEqual([name for name in step_folders.static_sums(tag) if name.startswith("data/")], [])
                self.assertFalse(any(manifest.per_room_data(name) for name in step_folders.static_data(tag)))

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
        old = "|".join(state.split("|")[:2])
        with self.store.tx() as tx:
            kept = code_ran.Kept(tx, "fixture_step", old, "static", {"data/vocab/words.json": "a" * 64})
        self.assertFalse(kept.current)
        self.assertFalse(kept.fresh())


class PythonStepData(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        self.root = self.folder.name
        self.pkg = "data_fixture_" + uuid.uuid4().hex
        self.write(self.pkg + "/__init__.py", "")
        self.found = self.write(found_layer.REL, '{"world":"mume","rooms":{},"held":[]}')
        self.table = self.write("data/table.json", '{"rate":1}')
        self.seed = os.path.join(self.root, "data", "map")
        map_seed.write(self.seed, map_seed.Seed([], [map_seed.Room("mume:1", [("id", "1"), ("coord", "0 0 0")])], []))
        self.write(self.pkg + "/loader.py", "from bake.shared import code_ran, found_layer, map_seed, paths\n"
                   "@code_ran.memo()\ndef load(root):\n"
                   "    return (found_layer.load(root + '/' + found_layer.REL), map_seed.read_cached(root + '/data/map'), "
                   "paths.read_json(root + '/data/table.json'))\n")
        sys.path.insert(0, self.root)
        self.addCleanup(sys.path.remove, self.root)
        self.addCleanup(self.forget)
        self.loader = importlib.import_module(self.pkg + ".loader")

    def forget(self):
        for name in list(sys.modules):
            if name == self.pkg or name.startswith(self.pkg + "."):
                del sys.modules[name]

    def write(self, rel, text):
        full = os.path.join(self.root, rel)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, "w") as handle:
            handle.write(text)
        return full

    def run_step(self):
        with code_ran.Run("python step", root=self.root, boundary=True, spooled=False, callers=False) as run:
            self.loader.load(self.root)
        return run

    def test_fill_and_hit_keep_all_data_out_of_python_code_and_room_inputs_out_of_tables(self):
        for _ in range(2):
            run = self.run_step()
            self.assertEqual([name for name in run.code() if name.startswith("data/")], [])
            self.assertIn("data/table.json", run.tables())
            self.assertIn(self.found, run.data_sums())
            for rel in map_seed.files(self.seed):
                self.assertIn(os.path.join(self.seed, rel), run.data_sums())
            self.assertEqual(run.data_sums()[self.found], found_layer.sum_of(self.found))
            self.assertFalse(any(manifest.per_room_data(name, self.root) for name in run.tables()))

    def test_a_found_rewrite_and_one_room_edit_leave_step_keys_unchanged(self):
        before = self.run_step()
        code, tables, data = before.code(), before.tables(), before.data_sums()
        self.write(found_layer.REL, '{"held":["review"],"rooms":{},"world":"mume"}\n')
        self.assertEqual(before.data_sums()[self.found], data[self.found])
        room = os.path.join(self.seed, "rooms", "000.txt")
        with open(room, "a") as handle:
            handle.write("name changed room\n")
        after = self.run_step()
        self.assertEqual(after.code(), code)
        self.assertEqual(after.tables(), tables)
        self.assertNotEqual(after.data_sums()[room], data[room])

    def test_kept_checks_recorded_tables_beside_code(self):
        store = Store(os.path.join(self.root, "pieces.sqlite"))
        self.addCleanup(store.close)
        with mock.patch.object(manifest, "PROJECT", self.root):
            with store.tx() as tx:
                kept = code_ran.Kept(tx, "fixture", None)
                state = kept.settle(tx, self.run_step())
            self.write("data/table.json", '{"rate":2}')
            unchanged = code_ran.unchanged
            tables_now = code_ran.tables_now
            with store.tx() as tx, mock.patch.object(code_ran, "unchanged", side_effect=lambda files: unchanged(files, (ROOT, self.root))), \
                    mock.patch.object(code_ran, "tables_now", side_effect=lambda held: tables_now(held, (ROOT, self.root))):
                changed = code_ran.Kept(tx, "fixture", state)
            self.assertTrue(changed.current)
            self.assertFalse(changed.fresh())
            self.assertIn("data/table.json", changed.tables)
            self.assertFalse(any(manifest.per_room_data(name, self.root) for name in changed.dynamic))

    def test_an_explicit_map_is_per_room_data_whatever_its_location(self):
        selected = self.write("data/another-map/rooms/000.txt", "room")
        source = os.path.join(self.root, "data", "another-map")
        self.assertTrue(manifest.per_room_data(selected, self.root, selected_map=source))
        with mock.patch.dict(os.environ, {"MUME_MAP": source}):
            self.assertEqual(manifest.table_sums(["data/another-map/rooms/000.txt"], self.root), {})

    def test_a_found_view_read_under_another_name_keeps_its_view_semantics(self):
        path = self.write("data/found-copy.json", '{"world":"mume","rooms":{},"held":[]}')
        found_layer.load(path)
        tables = {"data/found-copy.json": found_layer.sum_of(path)}
        self.write("data/found-copy.json", '{"held":["review"],"world":"mume","rooms":{}}')
        with mock.patch.object(found_layer, "VIEWED", set()):
            self.assertEqual(code_ran.tables_now(tables, self.root), tables)

    def test_release_folder_keys_keep_tables_separate_from_code_and_room_inputs(self):
        from bake import recipe, step_folders
        row = recipe.Code(files=("data/table.json",), data=(found_layer.REL, "data/map/"))
        with mock.patch.object(recipe, "RELEASE_STEPS", {"fixture": row}), mock.patch.object(manifest, "PROJECT", self.root):
            self.assertEqual(step_folders.static_sums("fixture"), {})
            tables = step_folders.static_data("fixture")
            self.assertEqual(set(tables), {"data/table.json"})
            held = {"code": {}, "static": {}, "data": tables, "reads": []}
            self.assertEqual(step_folders.ran_moved("fixture", held), "")
            self.write("data/table.json", '{"rate":2}')
            self.assertEqual(step_folders.ran_moved("fixture", held), "its data changed: data/table.json")

    def test_forked_memo_data_reaches_the_parent_data_channel(self):
        self.loader.load(self.root)
        with code_ran.Run("parent", root=self.root, boundary=True, callers=False) as run:
            child = os.fork()
            if child == 0:
                try:
                    self.loader.load(self.root)
                    code_ran.settle()
                except BaseException:
                    os._exit(1)
                os._exit(0)
            _pid, status = os.waitpid(child, 0)
            self.assertEqual(status, 0)
        self.assertIn(self.found, run.data_sums())
        self.assertEqual([name for name in run.code() if name.startswith("data/")], [])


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
                self.assertEqual(produce.kept_stamps(store, "c" * 64, {"data/world/bake.json=" + "d" * 16}), {})
            finally:
                store.close()


if __name__ == "__main__":
    unittest.main()
