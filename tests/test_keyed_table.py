# tier: fast
"""A table file (bake/shared/keyed_table.py, BAKE.117, BAKE.105) keys a computation by the parts it read: a step that read one row's one
field still holds when another row, another field, another section or a note changes, and moves when that field does, in every record (the
step's tables, bake/shared/code_ran.py; the read recording, bake/shared/reads.py). A read outside the loader stays a whole-file read. No bake
code names a table file but the loader."""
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

    def loaded(self):
        return keyed_table.load(self.path)["pieces"]

    def recorded(self, read):
        """(the step's tables, the read recording's fingerprint) of `read` run as a step."""
        with code_ran.step("keyed table test", root=self.folder) as run:
            rec = reads.start()
            try:
                read(self.loaded())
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
        table = self.loaded()
        for read in (lambda rows: keyed_table.holding(rows, "tower_elven", "entrance", "looks"),
                     lambda rows: keyed_table.column(rows, "gem"),
                     lambda rows: keyed_table.value(rows, "tower_a", "entrance", "storeys", default=1),
                     lambda rows: keyed_table.value(rows, "hut", "entrance", "storeys", default=1),
                     lambda rows: keyed_table.column(rows, keyed_table.EACH, "storeys"),
                     keyed_table.whole):
            self.assertEqual(read(table), read(PIECES))

    def test_a_key_holding_the_selector_marks_names_its_own_row(self):
        odd = "a.b?c:d*e#f,g=h|i/j%k"
        pieces = dict(PIECES, **{odd: {"width": 1.0, "entrance": {"looks": [odd]}}, "a": {"b?c": {"width": 1.0}}})
        self.write(pieces)
        width = self.recorded(lambda table: table[odd]["width"])
        pool = self.recorded(lambda table: keyed_table.holding(table, odd, "entrance", "looks"))
        present = self.recorded(lambda table: odd in table)
        self.assertEqual(sorted(self.loaded()), sorted(pieces))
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
        table = self.loaded()
        self.assertIsNone(table.get(None))
        self.assertIsNone(table["hut"].get(None))
        self.assertIsNone(keyed_table.value(table, None, "width"))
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


KIND = {"place": "wall", "footprint": 1.9, "looks": {"old": {"piece": "a", "so": 1}, "new": {"piece": "b"}}, "_spacing": 1}
RULE = {"id": "mural-desc", "description": "a mural", "_comment": "why"}
DOC = {"_comment": "the file's own", "kinds": {"stone": dict(KIND, _comment="a kind's note"), "bench": {"place": "floor", "footprint": 1.0}},
       "rules": [RULE, {"id": "bench-name", "name": "bench"}], "limits": {"max_props": 6, "_comment": "a value's note"}, "list": [{"_comment": "x", "a": 1}]}
MADE_UP = "data/made_up_rules.json"


class Sections(Folder):
    def setUp(self):
        super().setUp()
        self.path = os.path.join(self.folder, os.path.basename(MADE_UP))
        patch = mock.patch.dict(keyed_table.TABLES, {MADE_UP: {"kinds": keyed_table.ROWS, "rules": keyed_table.LISTED}})
        patch.start()
        self.addCleanup(patch.stop)
        self.put(DOC)

    def loaded(self):
        return keyed_table.load(self.path)

    def put(self, doc):
        with open(self.path, "w", encoding="utf-8") as handle:
            json.dump(doc, handle)

    def edited(self, edit):
        doc = json.loads(json.dumps(DOC))
        edit(doc)
        self.put(doc)

    def names(self, recorded):
        return sorted(name.partition("#")[2] for name in recorded[0])

    def test_each_section_is_read_by_its_own_shape(self):
        doc = self.loaded()
        self.assertEqual(doc["kinds"]["stone"]["place"], "wall")
        self.assertEqual(doc["rules"]["mural-desc"]["description"], "a mural")
        self.assertEqual(list(doc["rules"]), ["mural-desc", "bench-name"])
        self.assertEqual(doc["limits"], {"max_props": 6})
        self.assertEqual(doc.get("frozen", {"none": 1}), {"none": 1})
        self.assertEqual(list(doc), ["kinds", "rules", "limits", "list"])
        self.assertEqual([row["id"] for row in keyed_table.whole(doc["rules"]).values()], ["mural-desc", "bench-name"])

    def test_a_part_names_its_section_first(self):
        def read(doc):
            keyed_table.value(doc["kinds"], "stone", "place")
            keyed_table.column(doc["kinds"], "place")
            keyed_table.column(doc["kinds"], "looks", keyed_table.EACH, "piece")
            keyed_table.value(doc["rules"], "mural-desc", "description")
            keyed_table.whole(doc["rules"])
            list(doc["rules"])
            doc["limits"]
            doc.get("none")
            self.assertNotIn("a.b/c*", doc["kinds"])
            self.assertNotIn("", doc["kinds"])
            keyed_table.value(doc["kinds"], "")
        self.assertEqual(self.names(self.recorded(read)), sorted([
            "kinds/stone.place", "kinds/*.place", "kinds/*.looks.*.piece", "rules/mural-desc.description", "rules", "rules/*", "limits", "none",
            "kinds/a%2Eb%2Fc%2A?", "kinds/%?", "kinds/%"]))

    def test_a_change_moves_the_parts_that_hold_it_alone(self):
        reads_of = {
            "place": lambda doc: keyed_table.column(doc["kinds"], "place"),
            "stone's place": lambda doc: doc["kinds"]["stone"]["place"],
            "stone's footprint": lambda doc: doc["kinds"]["stone"].get("footprint"),
            "the kinds": lambda doc: list(doc["kinds"]),
            "stone whole": lambda doc: dict(doc["kinds"]["stone"]),
            "pieces of the looks": lambda doc: keyed_table.column(doc["kinds"], "looks", keyed_table.EACH, "piece"),
            "the mural's rule": lambda doc: keyed_table.value(doc["rules"], "mural-desc", "description"),
            "the rules": lambda doc: keyed_table.whole(doc["rules"]),
            "the limits": lambda doc: doc["limits"],
            "a section that is not there": lambda doc: doc.get("frozen"),
        }
        edits = {
            "a note in each place": (lambda d: (d.__setitem__("_comment", "new"), d["kinds"]["stone"].__setitem__("_comment", "new"),
                                                d["kinds"]["stone"]["looks"]["old"].__setitem__("_comment_why", "new"), d["limits"].pop("_comment"),
                                                d["rules"][0].__setitem__("_comment", "new"), d["list"][0].__setitem__("_comment", 3)), ()),
            "a footprint": (lambda d: d["kinds"]["stone"].__setitem__("footprint", 3.0), ("stone's footprint", "stone whole")),
            "a place": (lambda d: d["kinds"]["stone"].__setitem__("place", "floor"), ("place", "stone's place", "stone whole")),
            "a kind more": (lambda d: d["kinds"].__setitem__("well", {"footprint": 1.0}), ("the kinds",)),
            "a look's piece": (lambda d: d["kinds"]["stone"]["looks"]["new"].__setitem__("piece", "c"), ("stone whole", "pieces of the looks")),
            "a look's other field": (lambda d: d["kinds"]["stone"]["looks"]["new"].__setitem__("tint", "c"), ("stone whole",)),
            "a data field with an underscore": (lambda d: d["kinds"]["stone"].__setitem__("_spacing", 2), ("stone whole",)),
            "the mural's words": (lambda d: d["rules"][0].__setitem__("description", "a painting"), ("the mural's rule", "the rules")),
            "another rule": (lambda d: d["rules"][1].__setitem__("name", "seat"), ("the rules",)),
            "the rules' order": (lambda d: d["rules"].reverse(), ("the rules",)),
            "a limit": (lambda d: d["limits"].__setitem__("max_props", 7), ("the limits",)),
            "a section more": (lambda d: d.__setitem__("frozen", []), ("a section that is not there",)),
        }
        held = {name: self.recorded(read) for name, read in reads_of.items()}
        self.assertTrue(all(tables and seen for tables, seen in held.values()))
        for what, (edit, moved) in edits.items():
            self.edited(edit)
            with self.subTest(what):
                self.assertEqual({name for name, recorded in held.items() if not self.holds(recorded)}, set(moved))
            self.put(DOC)

    def test_a_reader_that_goes_through_keys_is_keyed_by_their_order(self):
        reads_of = [lambda doc: list(doc["kinds"]), lambda doc: keyed_table.column(doc["kinds"], "place"), lambda doc: list(doc["rules"]),
                    lambda doc: keyed_table.column(doc["rules"], "id"), lambda doc: doc["kinds"]["stone"]["looks"]]
        held = [self.recorded(read) for read in reads_of]
        self.edited(lambda d: (d.__setitem__("kinds", {key: d["kinds"][key] for key in ("bench", "stone")}), d["rules"].reverse(),
                               d["kinds"]["stone"].__setitem__("looks", dict(reversed(d["kinds"]["stone"]["looks"].items())))))
        self.assertEqual([self.holds(recorded) for recorded in held], [False] * len(held))

    def test_nobody_reads_a_note(self):
        doc = self.loaded()
        self.assertNotIn("_comment", json.dumps([dict(row) for row in doc["kinds"].values()] + [keyed_table.whole(doc["rules"]), doc["limits"], doc["list"]]))
        self.assertIsNone(doc["rules"]["mural-desc"].get("_comment"))
        self.assertNotIn("_comment", doc)
        self.assertEqual(doc["kinds"]["stone"]["_spacing"], 1)

    def test_a_field_named_like_a_code_file_is_no_code(self):
        recorded = self.recorded(lambda doc: keyed_table.column(doc["kinds"], "looks", "old", "so"))
        self.assertEqual([name.partition("#")[2] for _kind, name, _sum in recorded[1]], ["kinds/*.looks.old.so"])
        self.edited(lambda d: d["kinds"]["stone"]["looks"]["old"].__setitem__("so", 2))
        self.assertFalse(reads.unchanged(recorded[1]))

    def test_a_section_no_one_declared_is_read_whole_only(self):
        self.assertTrue(keyed_table.is_part(self.path + "#limits"))
        self.assertFalse(keyed_table.is_part(self.path + "#limits/max_props"))
        self.assertIs(type(self.loaded()["limits"]), dict)

    def test_a_name_of_an_older_form_holds_never(self):
        for name in ("stone.place", "*.place", "stone?", "limits/max_props"):
            self.assertEqual(code_ran.tables_now({self.path + "#" + name: "0"}, root=self.folder), {self.path + "#" + name: keyed_table.NO_PART})

    def test_a_broken_file_stops_the_read_and_moves_every_part(self):
        place = self.recorded(lambda doc: doc["kinds"]["stone"]["place"])
        whole = json.dumps(DOC)
        broken = {
            "an id twice": json.dumps(dict(DOC, rules=[RULE, RULE])),
            "a row without an id": json.dumps(dict(DOC, rules=[{"name": "bench"}])),
            "a key twice": whole.replace('"bench": {', '"stone": {'),
            "a list for rows": json.dumps(dict(DOC, kinds=[])),
            "rows for a list": json.dumps(dict(DOC, rules={})),
            "no object": "[]",
            "no JSON": whole[:-1],
        }
        for what, text in broken.items():
            with self.subTest(what):
                with open(self.path, "w", encoding="utf-8") as handle:
                    handle.write(text)
                with self.assertRaises(ValueError) as caught:
                    self.loaded()
                self.assertIn(self.path, str(caught.exception))
                self.assertFalse(self.holds(place))
        with self.assertRaises(LookupError):
            keyed_table.document("data/other.json", whole)

    def test_a_reader_that_falls_back_on_none_is_keyed_by_the_broken_file(self):
        with open(self.path, "w", encoding="utf-8") as handle:
            handle.write("{")
        with code_ran.step("keyed table test", root=self.folder) as run:
            with self.assertRaises(ValueError):
                self.loaded()
            tables = run.tables()
        self.assertEqual(code_ran.tables_now(tables, root=self.folder), tables)
        self.put(DOC)
        self.assertNotEqual(code_ran.tables_now(tables, root=self.folder), tables)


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
        self.part = keyed_table.PIECES + "#pieces/"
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
        self.godot_wrote(self.part + "hut?")
        with self.assertRaises(keyed_table.PartsLost):
            keyed_table.godot_parts(self.parts, 2)
        self.godot_wrote()
        self.assertEqual(keyed_table.godot_parts(self.parts, 2), [self.part + "hut?"])
        keyed_table.godot_env(self.parts, {})
        with self.assertRaises(keyed_table.PartsLost):
            keyed_table.godot_parts(self.parts, 1)

    def test_8f_whose_godot_exited_0_without_a_parts_file_fails_its_draw(self):
        with mock.patch.object(paths, "scratch", return_value=self.folder), mock.patch.object(far_levels.subprocess, "call", return_value=0):
            _, failure = far_levels.GodotDraw(None, {}, say=lambda *_: None).run(os.path.join(self.folder, "jobs"), [])
        self.assertIn("table parts", failure)

    def test_the_parts_godot_read_key_the_step_and_only_they_wake_it(self):
        self.godot_wrote(self.part + "tower_a.width", self.part + "hut?")
        self.godot_wrote(self.part + "hut?")
        names = keyed_table.godot_parts(self.parts, 2)
        self.assertEqual(names, [self.part + "hut?", self.part + "tower_a.width"])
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

    def test_a_name_that_is_no_part_of_a_table_file_is_refused(self):
        for name in ("data/props/side_families.json#x", keyed_table.PIECES, keyed_table.PIECES + "#hut?", keyed_table.PIECES + "#hut.width",
                     keyed_table.PIECES + "#kinds/hut", self.part, self.part + "*?", self.part + "hut:x", self.part + "*:x"):
            with self.subTest(name):
                keyed_table.godot_env(self.parts, {})
                self.godot_wrote(name)
                with self.assertRaises(ValueError):
                    keyed_table.godot_parts(self.parts, 1)

    def test_8t_data_moves_with_a_part_it_read_alone(self):
        held = [self.part + "tower_a.width"]
        before = produce.step_data(held)
        doc = json.loads(json.dumps(PIECES))
        doc["hut"]["width"] = 1.0
        self.write(doc)
        self.assertEqual(produce.step_data(held), before)
        doc["tower_a"]["width"] = 4.5
        self.write(doc)
        self.assertNotEqual(produce.step_data(held), before)

    def test_no_godot_step_declares_a_recorded_table_whole(self):
        for step, scripts in manifest.godot_scripts().items():
            self.assertFalse(set(manifest.gd_data(*scripts)) & set(keyed_table.RECORDERS), step)


if __name__ == "__main__":
    unittest.main()
