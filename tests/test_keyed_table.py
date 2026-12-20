# tier: fast
"""A keyed table (bake/shared/keyed_table.py; data/props/imported_pieces.json, PERF.146) keys a computation by the parts it read: a step that
read one piece's one field still holds when another piece or another field changes, and moves when that field does, in every record
(the step's tables, bake/shared/code_ran.py; the read recording, bake/shared/reads.py). A read outside the loader stays a whole-file
read. No bake code names the table's file but the loader."""
import ast
import hashlib
import json
import os
import shutil
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import bake_inputs, needs, step_folders  # noqa: E402
from bake.far import far_levels  # noqa: E402
from bake.room_rules import model_pool  # noqa: E402
from bake.room_tiles import produce  # noqa: E402
from bake.sockets import socket_bed  # noqa: E402
from bake.shared import code_ran, keyed_table, manifest, paths, reads  # noqa: E402

PIECES = {
    "tower_a": {"path": "res://a.glb", "width": 4.0, "height": 9.0, "entrance": {"looks": ["tower_elven"], "storeys": 2}},
    "tower_b": {"path": "res://b.glb", "width": 5.0, "height": 8.0, "entrance": {"looks": ["tower_elven"]}},
    "hut": {"path": "res://c.glb", "width": 3.0, "height": 3.0, "gem": {"size": [2, 2]}},
}


class Folder(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.folder, True)
        self.path = os.path.join(self.folder, os.path.basename(keyed_table.PIECES))
        self.write(PIECES)

    def write(self, pieces, **dump):
        with open(self.path, "w", encoding="utf-8") as handle:
            json.dump({"_comment": "a test", "pieces": pieces}, handle, **dump)

    def changed(self, edit):
        doc = json.loads(json.dumps(PIECES))
        edit(doc)
        self.write(doc)

    def recorded(self, read):
        """(the step's tables, the read recording's fingerprint) of `read` run as a step."""
        with code_ran.step("keyed table test", root=self.folder) as run:
            rec = reads.start()
            try:
                read(keyed_table.load(self.path))
            finally:
                reads.stop(rec)
            tables = run.tables()
        return tables, rec.fingerprint()

    def holds(self, recorded):
        tables, seen = recorded
        return code_ran.tables_now(tables, root=self.folder) == tables and reads.unchanged(seen)


class ReadParts(Folder):
    def test_a_step_holds_until_the_field_it_read_changes(self):
        recorded = self.recorded(lambda table: table["tower_a"]["width"])
        self.assertTrue(recorded[0] and recorded[1])
        self.assertFalse({kind for kind, _name, _sum in recorded[1]} & {"f", "s"}, recorded[1])
        self.changed(lambda d: d["tower_b"].__setitem__("width", 6.0))
        self.assertTrue(self.holds(recorded))
        self.changed(lambda d: d["tower_a"].__setitem__("height", 10.0))
        self.assertTrue(self.holds(recorded))
        self.write(PIECES, indent="\t", sort_keys=True)
        self.assertTrue(self.holds(recorded))
        self.changed(lambda d: d["tower_a"].__setitem__("width", 4.5))
        self.assertFalse(self.holds(recorded))

    def test_a_look_added_to_a_piece_moves_that_look_s_pool_alone(self):
        elven = self.recorded(lambda table: model_pool.pieces_of("tower_elven", table, root=ROOT))
        white = self.recorded(lambda table: model_pool.pieces_of("white_tower", table, root=ROOT))
        gems = self.recorded(lambda table: keyed_table.column(table, "gem"))
        self.changed(lambda d: d["tower_b"]["entrance"]["looks"].append("white_tower"))
        self.assertTrue(self.holds(elven))
        self.assertTrue(self.holds(gems))
        self.assertFalse(self.holds(white))

    def test_a_nested_field_is_keyed_alone(self):
        storeys = self.recorded(lambda table: model_pool.piece_storeys("tower_a", table))
        self.changed(lambda d: d["tower_a"]["entrance"]["looks"].append("white_tower"))
        self.assertTrue(self.holds(storeys))
        self.changed(lambda d: d["tower_a"]["entrance"].__setitem__("storeys", 3))
        self.assertFalse(self.holds(storeys))

    def test_the_row_keys_move_with_a_piece_added(self):
        keys = self.recorded(lambda table: sorted(table))
        self.changed(lambda d: d["hut"].__setitem__("width", 1.0))
        self.assertTrue(self.holds(keys))
        self.changed(lambda d: d.__setitem__("well", {"path": "res://w.glb"}))
        self.assertFalse(self.holds(keys))

    def test_the_world_bake_is_keyed_by_the_gem_blocks_it_read_never_the_whole_file(self):
        named = []
        with mock.patch.object(bake_inputs, "input_sums", lambda arguments=None, project=None, *, names=None: named.append(names) or {}):
            step_folders._sources("5", [], self.folder)
        self.assertIn("data/world/bake.json", named[0])
        self.assertFalse(set(named[0]) & set(bake_inputs.VIEWED))
        gems = self.recorded(lambda table: socket_bed.gem_pieces(self.path))
        self.changed(lambda d: d["tower_a"].__setitem__("width", 4.5))
        self.assertTrue(self.holds(gems))
        self.changed(lambda d: d["hut"].__setitem__("width", 1.0))
        self.assertTrue(self.holds(gems))
        self.changed(lambda d: d["hut"]["gem"].__setitem__("size", [3, 2]))
        self.assertFalse(self.holds(gems))

    def test_the_bake_s_record_of_its_inputs_keys_no_step_by_a_whole_table(self):
        project = os.path.join(self.folder, "project")
        held = os.path.join(project, keyed_table.PIECES)
        os.makedirs(os.path.dirname(held))
        shutil.copy(self.path, held)
        sums = []
        recorded = self.recorded(lambda _table: sums.append(bake_inputs.input_sums(project=project, names=list(bake_inputs.VIEWED))))
        with open(held, "rb") as handle:
            self.assertEqual(sums[0][keyed_table.PIECES], hashlib.sha256(handle.read()).hexdigest())
        self.assertFalse({name for _kind, name, _sum in recorded[1]} & {held, self.path})
        doc = json.loads(json.dumps(PIECES))
        doc["hut"]["gem"]["size"] = [3, 3, 3]
        with open(held, "w", encoding="utf-8") as handle:
            json.dump({"pieces": doc}, handle)
        self.assertTrue(self.holds(recorded))
        self.assertNotEqual(bake_inputs.input_sums(project=project, names=list(bake_inputs.VIEWED)), sums[0])

    def test_a_plain_dict_reads_alike(self):
        table = keyed_table.load(self.path)
        for read in (lambda rows: keyed_table.holding(rows, "tower_elven", "entrance", "looks"),
                     lambda rows: keyed_table.column(rows, "gem"),
                     lambda rows: keyed_table.value(rows, "tower_a", "entrance", "storeys", default=1),
                     lambda rows: keyed_table.value(rows, "hut", "entrance", "storeys", default=1)):
            self.assertEqual(read(table), read(PIECES))

    def test_a_key_holding_the_selector_marks_names_its_own_row(self):
        odd = "a.b?c:d*e#f,g=h|i/j%k"
        pieces = dict(PIECES, **{odd: {"width": 1.0, "entrance": {"looks": [odd]}}, "a": {"b?c": {"width": 1.0}}})
        self.write(pieces)
        width = self.recorded(lambda table: table[odd]["width"])
        pool = self.recorded(lambda table: keyed_table.holding(table, odd, "entrance", "looks"))
        present = self.recorded(lambda table: odd in table)
        self.assertEqual(sorted(keyed_table.load(self.path)), sorted(pieces))
        pieces["a"]["b?c"]["width"] = 2.0
        self.write(pieces)
        self.assertTrue(self.holds(width) and self.holds(pool) and self.holds(present))
        pieces[odd]["width"] = 2.0
        self.write(pieces)
        self.assertFalse(self.holds(width))
        self.assertTrue(self.holds(pool))
        pieces[odd]["entrance"]["looks"] = []
        self.write(pieces)
        self.assertFalse(self.holds(pool))
        del pieces[odd]
        self.write(pieces)
        self.assertFalse(self.holds(present))

    def test_a_key_that_is_no_string_is_absent_as_in_a_dict(self):
        table = keyed_table.load(self.path)
        self.assertIsNone(table.get(None))
        self.assertIsNone(table["hut"].get(None))
        self.assertNotIn(3, table)
        with self.assertRaises(KeyError):
            table[None]

    def test_a_read_outside_the_loader_is_a_whole_file_read(self):
        def opened(_table):
            with open(self.path, encoding="utf-8") as handle:
                return json.load(handle)
        recorded = self.recorded(opened)
        self.assertIn(("f", self.path), {(kind, name) for kind, name, _sum in recorded[1]})
        self.changed(lambda d: d["tower_b"].__setitem__("width", 6.0))
        self.assertFalse(self.holds(recorded))

    def test_a_missing_table_is_keyed_by_its_absence(self):
        os.remove(self.path)
        with code_ran.step("keyed table test", root=self.folder) as run:
            rec = reads.start()
            try:
                with self.assertRaises(FileNotFoundError):
                    keyed_table.load(self.path)
            finally:
                reads.stop(rec)
            recorded = run.tables(), rec.fingerprint()
        self.assertTrue(recorded[0])
        self.assertTrue(self.holds(recorded))
        self.write(PIECES)
        self.assertFalse(self.holds(recorded))


class OneLoader(unittest.TestCase):
    def test_a_viewed_table_wakes_steps_by_their_records_never_as_a_whole_input(self):
        old = {"inputs": {rel: "old" for rel in bake_inputs.VIEWED}}
        new = {"inputs": {rel: "new" for rel in bake_inputs.VIEWED}, "knobs": {}}
        self.assertEqual(needs.differences(old, new), [])
        self.assertTrue(set(bake_inputs.VIEWED) <= set(bake_inputs.INPUTS))

    def test_no_bake_code_names_a_keyed_table_but_the_loader(self):
        """A ratchet at 0: no string in bake/ names a keyed table's file as a path but bake/shared/keyed_table.py; every reader takes
        keyed_table.PIECES and load()."""
        names = {os.path.basename(rel) for rel in keyed_table.TABLES}
        offenders = []
        for base, _dirs, files in os.walk(os.path.join(ROOT, "bake")):
            for name in sorted(files):
                path = os.path.join(base, name)
                rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
                if not name.endswith(".py") or rel == "bake/shared/keyed_table.py":
                    continue
                with open(path, encoding="utf-8") as handle:
                    tree = ast.parse(handle.read(), path)
                for node in ast.walk(tree):
                    if isinstance(node, ast.Constant) and isinstance(node.value, str) and not any(c.isspace() for c in node.value) \
                            and any(table in node.value for table in names):
                        offenders.append("%s:%d %r" % (rel, node.lineno, node.value[:60]))
        self.assertEqual(offenders, [])


class GodotParts(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.folder, True)
        self.table = os.path.join(self.folder, keyed_table.PIECES)
        os.makedirs(os.path.dirname(self.table))
        self.write(PIECES)
        patch = mock.patch.object(code_ran, "PROJECT", self.folder)
        patch.start()
        self.addCleanup(patch.stop)
        self.parts = os.path.join(self.folder, "parts")

    def write(self, pieces):
        with open(self.table, "w", encoding="utf-8") as handle:
            json.dump({"pieces": pieces}, handle)

    def godot_wrote(self, *names):
        os.makedirs(self.parts, exist_ok=True)
        with open(os.path.join(self.parts, "%s%d.txt" % (keyed_table.PARTS_FILE, len(os.listdir(self.parts)))), "w") as handle:
            handle.write("\n".join(names))

    def test_a_godot_run_that_left_no_parts_file_is_lost_never_read_nothing(self):
        self.godot_wrote(keyed_table.PIECES + "#hut?")
        with self.assertRaises(keyed_table.PartsLost):
            keyed_table.godot_parts(self.parts, 2)
        self.godot_wrote()
        self.assertEqual(keyed_table.godot_parts(self.parts, 2), [keyed_table.PIECES + "#hut?"])
        keyed_table.godot_env(self.parts, {})
        with self.assertRaises(keyed_table.PartsLost):
            keyed_table.godot_parts(self.parts, 1)

    def test_8f_whose_godot_exited_0_without_a_parts_file_fails_its_draw(self):
        with mock.patch.object(paths, "scratch", return_value=self.folder), mock.patch.object(far_levels.subprocess, "call", return_value=0):
            with far_levels.GodotDraw(None, {}, say=lambda *_: None) as draw:
                _, _, failure = draw.run(None, [])
        self.assertIn("table parts", failure)

    def test_the_parts_godot_read_key_the_step_and_only_they_wake_it(self):
        self.godot_wrote(keyed_table.PIECES + "#tower_a.width", keyed_table.PIECES + "#hut?")
        self.godot_wrote(keyed_table.PIECES + "#hut?")
        names = keyed_table.godot_parts(self.parts, 2)
        self.assertEqual(names, [keyed_table.PIECES + "#hut?", keyed_table.PIECES + "#tower_a.width"])
        with code_ran.step("godot parts test", root=self.folder) as run:
            keyed_table.hand(names)
            tables = run.tables()
        self.assertTrue(tables)
        doc = json.loads(json.dumps(PIECES))
        doc["tower_b"]["entrance"]["looks"].append("white_tower")
        self.write(doc)
        self.assertEqual(code_ran.tables_now(tables, root=self.folder), tables)
        doc["tower_a"]["width"] = 4.5
        self.write(doc)
        self.assertNotEqual(code_ran.tables_now(tables, root=self.folder), tables)

    def test_a_part_of_no_keyed_table_is_refused(self):
        self.godot_wrote("data/props/rules.json#x")
        with self.assertRaises(ValueError):
            keyed_table.godot_parts(self.parts, 1)

    def test_8t_data_moves_with_a_part_it_read_alone(self):
        held = [keyed_table.PIECES + "#tower_a.width"]
        before = produce.step_data(held)
        doc = json.loads(json.dumps(PIECES))
        doc["hut"]["width"] = 1.0
        self.write(doc)
        self.assertEqual(produce.step_data(held), before)
        doc["tower_a"]["width"] = 4.5
        self.write(doc)
        self.assertNotEqual(produce.step_data(held), before)

    def test_no_godot_step_declares_a_recorded_table_whole(self):
        for step, scripts in manifest.GODOT_CODE.items():
            self.assertFalse(set(manifest.gd_data(*scripts)) & set(keyed_table.RECORDERS), step)


if __name__ == "__main__":
    unittest.main()
