# tier: fast
"""A table file (bake/shared/keyed_table.py, BAKE.117, BAKE.105) keys a computation by the parts it read: a step that read one row's one
field still holds when another row, another field, another section or a note changes, and moves when that field does, in every record (the
step's tables, bake/shared/code_ran.py; the read recording, bake/shared/reads.py). A read outside the loader stays a whole-file read. No bake
code names a table file but the loader."""
import ast
import hashlib
import json
import os
import pathlib
import re
import shutil
import sys
import tempfile
import unittest
from types import SimpleNamespace
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import bake_inputs, needs, step_folders  # noqa: E402
from bake.cave_shell import rooms as cave_rooms, space  # noqa: E402
from bake.coarse_plan import plan_world  # noqa: E402
from bake.far import far_levels  # noqa: E402
from bake.inputs import hand_layers, regions, room_materials, room_reading, sky  # noqa: E402
from bake.layout_py import overlay_check  # noqa: E402
from bake.props import contents, decide, registry, word_rules  # noqa: E402
from bake.room_rules import model_pool  # noqa: E402
from bake.room_rules.room_facts import presentation, world  # noqa: E402
from bake.room_tiles import produce  # noqa: E402
from bake.sockets import socket_bed  # noqa: E402
from bake.shared import code_ran, hand_layer_files, keyed_table, manifest, mapxml, paths, reads  # noqa: E402
from bake.side_pieces import side_city  # noqa: E402
from bake.side_plan import side_hand  # noqa: E402
from bake.surface import desolation  # noqa: E402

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


PROP_RULES = {
    "schema": 1,
    "limits": {"max_props": 6, "max_same": 2},
    "loadflags_off": [],
    "frozen_contents": {"dropped": "^a rat", "fixed": "^a well", "unfixed": ["lies here"]},
    "unlit_states": ["ruined"],
    "kinds": {"stones": {"_comment": "why", "place": "wall", "max": 2, "footprint": 1.9, "appearances": {"mossy": [{"piece": "rock"}]}},
              "bridge": {"place": "span", "footprint": 4.0}},
    "rules": [{"id": "mural-desc", "props": ["stones"], "description": "mural"}, {"id": "stones-name", "props": ["stones"], "name": "stones"}],
}


RULE_READERS = {
    "the spans": lambda _doc, _folder: world.is_span("stones"),
    "the known kinds": lambda _doc, _folder: overlay_check.known_prop("stones:mossy@north"),
    "the murals overhead": lambda _doc, _folder: presentation.ceiling_only("The ceiling over the hall is painted."),
    "the frozen contents": lambda _doc, _folder: contents.contents_patterns(),
    "the word rules": lambda _doc, folder: word_rules.Rules(folder),
    "the props decided": lambda doc, _folder: decide.Baker({}, {}, {}, {}, doc),
}
RULE_EDITS = {
    "a footprint": (lambda d: d["kinds"]["stones"].__setitem__("footprint", 3.0), ()),
    "a note": (lambda d: d["kinds"]["stones"].__setitem__("_comment", "another"), ()),
    "a look": (lambda d: d["kinds"]["stones"]["appearances"].__setitem__("bare", [{"piece": "slab"}]), ()),
    "a state": (lambda d: d["unlit_states"].append("broken"), ()),
    "a place": (lambda d: d["kinds"]["stones"].__setitem__("place", "span"), ("the spans", "the word rules", "the props decided")),
    "another kind's place": (lambda d: d["kinds"]["bridge"].__setitem__("place", "wall"), ("the word rules", "the props decided")),
    "a count": (lambda d: d["kinds"]["stones"].__setitem__("max", 3), ("the word rules", "the props decided")),
    "a kind more": (lambda d: d["kinds"].__setitem__("well", {"place": "middle"}), ("the word rules", "the props decided")),
    "a kind gone": (lambda d: (d["kinds"].pop("stones"), d.__setitem__("rules", [])),
                    ("the spans", "the known kinds", "the murals overhead", "the word rules", "the props decided")),
    "the murals' words": (lambda d: d["rules"][0].__setitem__("description", "fresco"), ("the murals overhead", "the word rules")),
    "another rule": (lambda d: d["rules"][1].__setitem__("name", "boulders"), ("the word rules",)),
    "the limits": (lambda d: d["limits"].__setitem__("max_props", 7), ("the word rules", "the props decided")),
    "the frozen contents": (lambda d: d["frozen_contents"].__setitem__("fixed", "^a bench"), ("the frozen contents", "the word rules")),
}


class PropRules(Folder):
    """The Python readers of data/props/rules.json: who wakes for an edit of it."""

    def setUp(self):
        super().setUp()
        self.path = os.path.join(self.folder, keyed_table.RULES)
        os.makedirs(os.path.dirname(self.path))
        os.makedirs(os.path.join(self.folder, os.path.dirname(word_rules.OBJECTS)))
        shutil.copy(os.path.join(ROOT, word_rules.OBJECTS), os.path.join(self.folder, word_rules.OBJECTS))
        self.put(PROP_RULES)
        for owner, name, value in ((world, "prop_rules", lambda: keyed_table.load(self.path)), (presentation, "prop_rules", lambda: keyed_table.load(self.path)),
                                   (registry, "RULES", self.path)):
            patch = mock.patch.object(owner, name, value)
            patch.start()
            self.addCleanup(patch.stop)
        self.addCleanup(contents.contents_patterns.cache_clear)

    loaded = Sections.loaded
    put = Sections.put

    def test_an_edit_wakes_the_readers_of_that_part_alone(self):
        contents.contents_patterns.cache_clear()
        held = {name: self.recorded(lambda doc, read=read: read(doc, self.folder)) for name, read in RULE_READERS.items()}
        for name, (tables, _seen) in held.items():
            self.assertTrue(any(keyed_table.RULES + "#" in part for part in tables), name)
            self.assertNotIn(keyed_table.RULES, tables, name)
        for what, (edit, woken) in RULE_EDITS.items():
            doc = json.loads(json.dumps(PROP_RULES))
            edit(doc)
            self.put(doc)
            with self.subTest(what):
                self.assertEqual({name for name, (tables, _seen) in held.items() if code_ran.tables_now(tables, root=self.folder) != tables}, set(woken))

    def test_the_loop_over_the_rooms_reads_no_part(self):
        doc, book = self.loaded(), word_rules.Rules(self.folder)
        baker = decide.Baker({}, {}, {}, {}, doc)
        with code_ran.step("keyed table test", root=self.folder) as run:
            self.assertEqual((book.kinds["stones"].place, book.kinds["bridge"].max), ("wall", None))
            self.assertEqual(baker.landmark_side({"prop": "stones:mossy"}), ("stones", ""))
            self.assertEqual(run.tables(), {})
        self.assertFalse(hasattr(book.kinds["stones"], "footprint"))


OPENERS = ("open", "read_json", "read_text", "read_bytes")
PATH_MAKERS = ("path_of", "join", "abspath", "realpath", "str", "Path")
FUNCTIONS = (ast.FunctionDef, ast.AsyncFunctionDef)


def bake_trees():
    """{repo path: syntax tree} of the bake's Python but the loader."""
    out = {}
    for base, _dirs, files in os.walk(os.path.join(ROOT, "bake")):
        for name in sorted(files):
            rel = os.path.relpath(os.path.join(base, name), ROOT).replace(os.sep, "/")
            if name.endswith(".py") and rel != "bake/shared/keyed_table.py":
                with open(os.path.join(base, name), encoding="utf-8") as handle:
                    out[rel] = ast.parse(handle.read(), rel)
    return out


def is_path(node, held):
    """Whether an expression is a table file's path: a name of `held`, or a path made of one."""
    if isinstance(node, ast.Call):
        return is_path(node.func, PATH_MAKERS) and any(is_path(part, held) for part in node.args)
    return (node.id if isinstance(node, ast.Name) else node.attr if isinstance(node, ast.Attribute) else "") in held


def bound(nodes, held):
    """`held` after the assignments of `nodes`: a name given a table file's path joins it, one given another value leaves it."""
    held = set(held)
    for node in nodes:
        if isinstance(node, ast.Assign):
            names = {target.id for target in node.targets if isinstance(target, ast.Name)}
            held = held | names if is_path(node.value, held) else held - names
    return held


def openings(trees, held):
    """["file:line"] of the calls in `trees` that open a table file's path (OPENERS): followed from the names `held` through the constants of
    every module, parameter defaults and assignments."""
    before = None
    while before != held:
        before, held = held, held.union(*(bound(tree.body, held) for tree in trees.values()))
    found = []
    for rel, tree in trees.items():
        own = bound(tree.body, held)
        for scope in [node for node in tree.body if not isinstance(node, (*FUNCTIONS, ast.ClassDef))] + [node for node in ast.walk(tree) if isinstance(node, FUNCTIONS)]:
            names = own
            if isinstance(scope, FUNCTIONS):
                given, defaults = scope.args.posonlyargs + scope.args.args, scope.args.defaults
                pairs = [*zip(given[len(given) - len(defaults):], defaults, strict=True), *zip(scope.args.kwonlyargs, scope.args.kw_defaults, strict=True)]
                names = bound(ast.walk(scope), own | {arg.arg for arg, default in pairs if is_path(default, own)})
            found += ["%s:%d" % (rel, node.lineno) for node in ast.walk(scope) if isinstance(node, ast.Call) and is_path(node.func, OPENERS)
                      and any(is_path(part, names) for part in [*node.args[:1], getattr(node.func, "value", None)])]
    return sorted(set(found))


class OneLoader(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.trees = bake_trees()

    def test_a_viewed_table_wakes_steps_by_their_records_never_as_a_whole_input(self):
        old = {"inputs": {rel: "old" for rel in bake_inputs.VIEWED}}
        new = {"inputs": {rel: "new" for rel in bake_inputs.VIEWED}, "knobs": {}}
        self.assertEqual(needs.differences(old, new), [])
        self.assertTrue(set(bake_inputs.VIEWED) <= set(bake_inputs.INPUTS))

    def test_no_bake_code_names_a_keyed_table_but_the_loader(self):
        """A ratchet at 0: no string in bake/ names a table file as a path but bake/shared/keyed_table.py; every reader takes its name there
        (keyed_table.PIECES, keyed_table.RULES, keyed_table.WALL_ART) and load()."""
        names = {os.path.basename(rel) for rel in bake_inputs.VIEWED}
        offenders = ["%s:%d %r" % (rel, node.lineno, node.value[:60]) for rel, tree in self.trees.items() for node in ast.walk(tree)
                     if isinstance(node, ast.Constant) and isinstance(node.value, str) and not any(c.isspace() for c in node.value)
                     and any(table in node.value for table in names)]
        self.assertEqual(offenders, [])

    def test_no_bake_code_opens_a_table_file_past_the_loader(self):
        """A ratchet at 0: the path of a table file goes to keyed_table.load() alone. A read past it is safe, it counts as the whole file, but
        wakes the step for every edit. A hand layer is also read whole, by the ingest and by steps that declare it: step_folders.check() stops one
        that does not (tests/test_step_folders.py HandLayers)."""
        names = {name for name, value in vars(keyed_table).items() if isinstance(value, str) and value in keyed_table.TABLES}
        self.assertEqual(names, {"PIECES", "RULES", "WALL_ART"})
        self.assertEqual(openings(self.trees, names), [])
        for source in ("def f():\n    return json.load(open(keyed_table.path_of(keyed_table.RULES)))\n",
                       "PATH = keyed_table.path_of(keyed_table.RULES)\n\n\ndef f(path=PATH):\n    with open(path) as handle:\n        pass\n",
                       "def f():\n    path = os.path.join('x', pr.RULES)\n    return read_json(path)\n",
                       "TABLE = pr.RULES\nDATA = pathlib.Path(TABLE).read_text()\n"):
            self.assertEqual(len(openings({"bake/made_up.py": ast.parse(source)}, names)), 1, source)


LAYERS = {
    "regions.json": {
        "terrain": {"FIELD": {"ground_color": "#102030", "note": "n"}},
        "regions": {"r": {"land": {"strata_dip": 1.0}, "biome": "b", "filler": {"kind": "k"}, "note": "n"}},
        "areas": {"A": {"region": "r", "town_edge": "hedge", "land": {"strata_dip": 2.0}, "note": "n"}, "B": {"note": "n"}},
        "rooms": {"k1": {"region": "r", "land": {"rock": "405060"}, "note": "n"}}},
    "readings.json": {"rooms": {"k1": {"side_kinds": {"west": {"kind": "sea_edge", "cliff": True, "quote": "q"}}, "sky": "s"}}},
    "readings_sides.json": {"rooms": {"k1": {"side_kinds": {"west": {"kind": "wall", "quote": "q"}, "east": {"kind": "sea_edge", "cliff": True}}}}},
    "layout_hand.json": {"rooms": {"k1": {"side_kinds": {"east": {"kind": "wall"}}}}, "spaces": {"chasm": {"below": "shown", "note": "n"}, "cellar": {"note": "n"}}},
    "readings_materials.json": {"rooms": {"k1": {"materials": {"state": "ruined", "culture": "elven", "floor": "cobbles", "wall": "brick", "how": {"floor": "stated", "wall": "guess"}},
                                                 "quote": "q"}, "k2": {"quote": "q"}}},
    "readings_ceilings.json": {"rooms": {"k1": {"ceiling_unseen": True, "quote": "q"}, "k2": {"ceiling_rise": 2.5, "quote": "q"}}},
    "places_envelopes.json": {"rooms": {"k1": {"envelope": {"place": "hall", "reach": 4.0}, "ceiling_unseen": True, "quote": "q"}}},
}
LAYER_ANSWERS = {
    "sea cliffs": {("1", "west")},
    "town edges": ({"1": "A"}, {"A": "hedge"}),
    "coarse plan": ({"A": "r"}, {"r": {"kind": "k"}}, {"r": "b"}),
    "materials": {"k1": {"state": "ruined", "culture": "elven", "floor": "cobbles", "how": {"floor": "stated"}}},
    "ceilings": {"k1": {"ceiling_unseen": True}, "k2": {"ceiling_rise": 2.5}},
    "envelopes": {"k1": {"envelope": {"place": "hall", "reach": 4.0}, "ceiling_unseen": True}},
    "shafts": {"chasm"},
    "regions": {"rock": "405060", "strata_dip": 2.0},
}
SIDE = ("rooms", "k1", "side_kinds", "west")
MATERIALS = ("rooms", "k1", "materials")
LAYER_EDITS = (
    ("readings.json", (*SIDE, "kind"), {"sea cliffs"}), ("readings.json", (*SIDE, "cliff"), {"sea cliffs"}), ("readings.json", (*SIDE, "quote"), set()),
    ("readings.json", ("rooms", "k1", "sky"), set()), ("readings_sides.json", (*SIDE, "kind"), {"sea cliffs"}), ("readings_sides.json", (*SIDE, "cliff"), {"sea cliffs"}),
    ("layout_hand.json", (*SIDE[:-1], "east", "kind"), {"sea cliffs"}), ("layout_hand.json", ("spaces", "chasm", "below"), {"shafts"}),
    ("layout_hand.json", ("spaces", "cellar", "below"), {"shafts"}), ("layout_hand.json", ("spaces", "chasm", "note"), set()),
    ("regions.json", ("areas", "A", "town_edge"), {"town edges", "coarse plan"}), ("regions.json", ("areas", "A", "region"), {"coarse plan", "regions"}),
    ("regions.json", ("areas", "B", "region"), {"coarse plan", "regions"}), ("regions.json", ("areas", "A", "land"), {"regions"}),
    ("regions.json", ("regions", "r", "filler"), {"coarse plan"}), ("regions.json", ("regions", "r", "biome"), {"coarse plan"}),
    ("regions.json", ("regions", "r", "land"), {"regions"}), ("regions.json", ("rooms", "k1", "region"), {"regions"}), ("regions.json", ("rooms", "k1", "land"), {"regions"}),
    ("regions.json", ("terrain", "FIELD", "ground_color"), {"regions"}), ("regions.json", ("areas", "A", "note"), set()), ("regions.json", ("regions", "r", "note"), set()),
    *(("readings_materials.json", (*MATERIALS, *fields), {"materials"}) for fields in (("state",), ("culture",), ("floor",), ("how", "floor"))),
    ("readings_materials.json", (*MATERIALS, "wall"), set()), ("readings_materials.json", (*MATERIALS, "how", "wall"), set()), ("readings_materials.json", ("rooms", "k2", "quote"), set()),
    ("readings_ceilings.json", ("rooms", "k1", "ceiling_unseen"), {"ceilings"}), ("readings_ceilings.json", ("rooms", "k1", "ceiling_rise"), {"ceilings"}),
    ("readings_ceilings.json", ("rooms", "k1", "quote"), set()), ("places_envelopes.json", ("rooms", "k1", "envelope"), {"envelopes"}),
    ("places_envelopes.json", ("rooms", "k1", "ceiling_unseen"), {"envelopes"}), ("places_envelopes.json", ("rooms", "k1", "quote"), set()),
)


class LayerReaders(Folder):
    """The readers that take a few fields of a hand layer (FIX.1402, BAKE.105): what each answers, and which of them wakes for an edit."""

    def setUp(self):
        super().setUp()
        self.overlays = os.path.join(self.folder, "data", "overlays")
        os.makedirs(self.overlays)
        for name, doc in LAYERS.items():
            self.put(name, doc)
        room = SimpleNamespace(id="1", x=1, y=0, z=0, terrain="FIELD", name="a room", area="A", desc="", loadflags=())
        for owner, name, value in (
                (mapxml, "rooms_of", lambda *_map: [room]), (room_reading, "load", lambda *_map: {1: {}}), (room_reading, "by_key", lambda _rooms: ({1: "k1"}, {"k1": 1})),
                (sky, "skies_for_map", lambda *_map: sky.Skies({}, {}, {})), (plan_world, "massif_rooms", lambda _overlays: []), (plan_world.desolation, "record", lambda _map: ({}, {})),
                (hand_layers, "read", lambda _layer: {}), (space, "CEILING_LAYER", self.at("readings_ceilings.json")),
                (space, "ENVELOPE_LAYER", self.at("places_envelopes.json")), (hand_layer_files, "path_of", lambda layer: self.at(layer + "_hand.json"))):
            patch = mock.patch.object(owner, name, value)
            patch.start()
            self.addCleanup(patch.stop)
        self.readers = {
            "sea cliffs": lambda: side_hand.sea_cliffs("map", self.overlays), "town edges": lambda: side_city.town_edges("map", self.overlays), "coarse plan": self.coarse_plan,
            "materials": lambda: room_materials.resolve([self.at("readings_materials.json")]), "ceilings": space.read_ceilings, "envelopes": space.read_envelopes,
            "shafts": cave_rooms.open_shafts, "regions": lambda: regions.land_of_room("A", "k1", regions.load(self.at("regions.json")))}
        self.addCleanup(regions.load.cache_clear)

    def at(self, name):
        return os.path.join(self.overlays, name)

    def put(self, name, doc):
        with open(self.at(name), "w", encoding="utf-8") as handle:
            json.dump(doc, handle)

    def coarse_plan(self):
        world = plan_world.load_world("map", {"1": 0.0}, self.overlays, None, set(), {})
        return {"A": world["rooms"]["1"]["region"]}, dict(world["filler"]), world["biomes"]

    def test_a_room_of_water_stated_dry_is_land_to_the_plan(self):
        with mock.patch.object(mapxml, "rooms_of", return_value=[SimpleNamespace(
                id="1", x=1, y=0, z=0, terrain="SHALLOW", name="A Marsh", area="A", desc="", loadflags=())]):
            wet = plan_world.load_world("map", {"1": 0.0}, self.overlays, None, set(), {})
            dry = plan_world.load_world("map", {"1": 0.0}, self.overlays, None, set(), {"1": {"terrain": "FIELD", "ground": "land"}})
        self.assertEqual((wet["rooms"]["1"]["terrain"], wet["marsh"]), ("SHALLOW", {"1"}))
        self.assertEqual((dry["rooms"]["1"]["terrain"], dry["marsh"]), ("FIELD", set()))

    def test_each_reader_answers_from_its_columns(self):
        for name, read in self.readers.items():
            with self.subTest(name):
                self.assertEqual(read(), LAYER_ANSWERS[name])

    def test_an_edit_of_a_field_wakes_its_readers_alone(self):
        held = {}
        for name, read in self.readers.items():
            regions.load.cache_clear()
            with code_ran.step("a layer reader", root=self.folder) as run:
                read()
                held[name] = {part: sha for part, sha in run.tables().items() if part.partition("#")[0] in keyed_table.TABLES}
                self.assertEqual(run.layers(), [], name)
            self.assertTrue(held[name], name)
            self.assertFalse([part for part in held[name] if not keyed_table.is_part(part)], name)
        for layer, path, woken in LAYER_EDITS:
            doc = json.loads(json.dumps(LAYERS[layer]))
            *outer, field = path
            row = doc
            for name in outer:
                row = row[name]
            row[field] = "another"
            self.put(layer, doc)
            with self.subTest(layer=layer, path=path):
                self.assertEqual({name for name, tables in held.items() if code_ran.tables_now(tables, root=self.folder) != tables}, woken)
            self.put(layer, LAYERS[layer])

    def test_a_layer_opened_whole_beside_the_adapter_is_an_opened_layer(self):
        with mock.patch.object(manifest, "per_room_data", lambda path, *_more: os.path.basename(path) == "regions.json"), code_ran.step("a layer reader", root=self.folder) as run:
            side_city.town_edges("map", self.overlays)
            self.assertEqual(run.layers(), [])
            with open(self.at("regions.json"), encoding="utf-8") as handle:
                handle.read()
            self.assertEqual([os.path.basename(name) for name in run.layers()], ["regions.json"])

    def test_the_kept_desolation_record_names_the_materials_no_file(self):
        self.assertNotIn("readings_materials.json", [os.path.basename(path) for path in desolation.input_files("map")])


class GodotParts(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.folder, True)
        self.table = os.path.join(self.folder, keyed_table.PIECES)
        self.part = keyed_table.PIECES + "#pieces/"
        os.makedirs(os.path.dirname(self.table))
        self.written = 0
        self.write(PIECES)
        patch = mock.patch.object(code_ran, "PROJECT", self.folder)
        patch.start()
        self.addCleanup(patch.stop)
        self.parts = os.path.join(self.folder, "parts")

    def write(self, pieces):
        with open(self.table, "w", encoding="utf-8") as handle:
            json.dump({"pieces": pieces}, handle)
        self.written += 1
        os.utime(self.table, ns=(self.written, self.written))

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
        with mock.patch.object(paths, "scratch", return_value=self.folder), mock.patch.object(far_levels.subprocess, "Popen", return_value=mock.Mock(**{"poll.return_value": 0, "wait.return_value": 0})):
            _, failure = far_levels.GodotDraw(None, {}, say=lambda *_: None).run(far_levels.Feed(os.path.join(self.folder, "jobs"), [], None))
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

    def test_no_row_of_a_step_names_a_table_file_whole(self):
        """A file a row names whole wins over the parts a run recorded, so the step would wake for every edit of it."""
        with open(os.path.join(ROOT, "bake", "folders.json"), encoding="utf-8") as handle:
            rows = json.load(handle)["steps"]
        self.assertEqual([(name, rel) for name, row in rows.items() for rel in row.get("data", ()) if rel in keyed_table.TABLES], [])
        self.assertEqual([(name, rel) for name in manifest.STEP_CODE for rel in manifest.step_tables(name) if rel in keyed_table.TABLES], [])

    def test_both_sides_escape_the_same_marks(self):
        """A name Godot writes with a mark left bare would be read as another part."""
        script = pathlib.Path(ROOT, "src/shared/core/table_parts.gd").read_text(encoding="utf-8")
        marks = re.search(r'^const MARKS: String = "(.*)"$', script, re.M).group(1)
        self.assertEqual(set(marks), {chr(code) for code in range(32, 0x250) if keyed_table.escape(chr(code)) != chr(code)})

    def test_only_the_recorder_script_holds_a_table(self):
        """A ratchet at 0: the parsed table is a private constant of its recorder, so no script of the bake's reach reads it past the recorder."""
        texts = {}
        for top in ("src", "bake", "tools", "tests"):
            for path in pathlib.Path(ROOT, top).rglob("*.gd"):
                texts[path.relative_to(ROOT).as_posix()] = path.read_text(encoding="utf-8")
        for rel, script in keyed_table.RECORDERS.items():
            with self.subTest(rel):
                holding = [line for line in texts[script].splitlines() if "res://" + rel in line]
                self.assertEqual(len(holding), 1)
                held = re.fullmatch(r"const (_[A-Z_]+): JSON = preload\(.*\)", holding[0]).group(1)
                self.assertNotIn(held.lstrip("_"), re.findall(r"const (\w+)", texts[script]))
                owner = re.search(r"^class_name (\w+)", texts[script], re.M).group(1)
                past = re.compile(r"\b%s\.(?:_\w+|kinds\(|RULES|HELD|PATH)" % owner)
                self.assertEqual([other for other, text in texts.items() if past.search(text)], [])
                self.assertEqual([other for other in manifest.gd_files(*{s for row in manifest.godot_scripts().values() for s in row})
                                  if other != script and '"res://%s"' % rel in texts.get(other, "")], [])


if __name__ == "__main__":
    unittest.main()
