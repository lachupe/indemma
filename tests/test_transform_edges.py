"""Transformer `edges` on the piece store (bake/transform_edges.py, FEAT.516, ADR 0257; per change FEAT.517 C), on a made-up map of five
rooms in a row and a fake producer standing for bake/steps/bake_edges.gd (no Godot): it answers the whole map or `--only` rooms from one
complete made-up table (every side of every room one record), as the real producer does. A map edit wakes its room, the rooms on the
cells around it, its exits' targets and sources and the rooms sharing a record; the incremental export == the cold export == the table,
byte for byte; the journal lists exactly the pieces whose value changed. An unchanged input skips the producer; a room's view that moved
outside the decided rooms wakes a second run; a face left in no record (FaceHole), an emit the pieces do not give back (NotTheEmit), an
id with no room key and a producer exit 1 or 75 stop the step: nothing put, no cursor moved, no file written. And principle 1
(ratchet 0): edges.json.gz is written by the step's export and the coarse marks' writer (bake/coarse_bodies.py) only; the old rooms mode
(EdgeTable.patch(), touched_faces(), bake_edges.gd --rooms) and tools/edges_merge.py stay deleted; and the door re-bake stays retired
(the user, 2026-12-05: "Retire it"): no door patch path (door_rebake, DoorRebake, edge_patch, lay_patch, lay_refit, side_refit, a
door_patch file) comes back. A door edit takes effect at the next bake.

    python3 -m unittest tests.test_transform_edges
"""
import ast
import copy
import glob
import json
import os
import re
import shutil
import sys
import tempfile
import unittest
from unittest import mock

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT, HERE]
import test_edge_pieces as made  # noqa: E402
from test_transform_rules import write_inputs  # noqa: E402
from bake import edge_pieces, transform_edges  # noqa: E402
from bake.store import Store, Tx  # noqa: E402

QUIET = lambda *a, **k: None    # noqa: E731
DIRS = ("west", "north", "east", "south", "up", "down")


def rooms_map(names=None):
    """Rooms 1-5 in a row at x = 1..5 (1-4 served: mume:101-104, 5 not: mm:5); 1 and 2 joined by an exit east/west."""
    names = names or {}
    exits = {1: {"east": [2]}, 2: {"west": [1]}}
    return {i: ["10%d" % i if i < 5 else "", names.get(i, "Room %d" % i), "Bree", "FIELD", (i, 0, 0), exits.get(i, {})] for i in range(1, 6)}


def full_table(edit=None):
    """The whole table of rooms_map(): every side of every room in one record, in the rank order ([0, a, dir_a]), a door on 1 east and
    2 west; `edit(table)` changes it."""
    edges = [made.edge(1, "east", 2, "west", kind="opening")]
    for i in range(2, 5):
        edges.append(made.edge(i, "east", i + 1, "west", kind="closed"))
    edges += [made.edge(1, "west", kind="closed"), made.edge(5, "east", kind="closed")]
    for i in range(1, 6):
        edges += [made.edge(i, "north", kind="closed"), made.edge(i, "south", kind="closed")]
    table = {"schema": 1, "rooms": 5, "edges": edges, "doors": {"1:east": {"leaf": "plank"}, "2:west": {"leaf": "plank"}},
             "exit_doors": {"1:east": {"secret": True, "seamless": False, "delayed": False, "label": ""}}, "unplaced": [], "kit_table": {"cut_rock": {"wall": "res://x.glb"}}, "frames": {"space:hall": {"rooms": {"1": [0.5, 1.5]}}},
             "world": {"4": [62.5, -67.5, 1.0, 1.0, 0, 1.0]}, "models": {"3": "res://hut.glb"}, "models_inside": ["3"],
             "houses": [{"rooms": ["3"], "model": "res://hut.glb", "front": {"room": "3", "dir": "east", "to": "", "door": False}}],
             "sides": {"schema": 2, "rows": {edges[0]["key"]: made.row(edges[0])}},
             "land_if": {edges[1]["key"]: {"questions": ["sea|2|2|3,0"], "if": [{"answers": {"sea|2|2|3,0": True},
                                                                                  "record": dict(edges[1], kind="opening"), "row": {}}],
                                                       "base": []}}}
    if edit:
        edit(table)
    table["edges"].sort(key=lambda r: (int(r["a"]), DIRS.index(r["dir_a"])))
    return made.recount(table)


class Producer:
    """The fake producer: transform_edges.prepare() answering from `table`, the whole map or the records, doors and side rows of the
    --only rooms; `views` {id: hash}; `drop` a record key it leaves out. Records every call's rooms."""

    def __init__(self, folder, table, views=None, drop=None, status=0, ids=None, stairs=None):
        self.folder, self.table, self.views, self.drop, self.status, self.calls = folder, table, views or {}, drop, status, []
        self.ids = ids or [str(i) for i in range(1, 6)]
        self.stairs = stairs or {}

    def __call__(self, map_path, project, options, rooms=None, say=print):
        if self.status:
            raise transform_edges.ProducerFailed(self.status)
        self.calls.append(rooms)
        t = copy.deepcopy(self.table)
        if rooms is not None:
            only = set(rooms)
            t["edges"] = [r for r in t["edges"] if (r["a"] in only or r.get("b") in only) and r["key"] != self.drop]
            t["doors"] = {f: v for f, v in t["doors"].items() if f.rsplit(":", 1)[0] in only}
            t["exit_doors"] = {f: v for f, v in t["exit_doors"].items() if f.rsplit(":", 1)[0] in only}
            keys = {r["key"] for r in t["edges"]}
            t["sides"]["rows"] = {k: v for k, v in t["sides"]["rows"].items() if k in keys}
            t["land_if"] = {k: v for k, v in t["land_if"].items() if k in keys}
            made.recount(t)
        ids = self.ids
        view = {"rooms": ids, "sorted": ids, "done": sorted(rooms or []), "views": {i: self.views.get(i, "v") for i in ids},
                "ranks": {r["key"]: [0, r["a"], DIRS.index(r["dir_a"])] for r in t["edges"]},
                "front_stairs": {"schema": 1, "rooms": copy.deepcopy(self.stairs)}}
        n = len(self.calls)
        emit, view_file = os.path.join(self.folder, "emit%d.gz" % n), os.path.join(self.folder, "view%d.json" % n)
        with open(emit, "wb") as handle:
            handle.write(edge_pieces.gz(edge_pieces.text(t)))
        with open(view_file, "w") as handle:
            json.dump(view, handle)
        return emit, view_file


def run(store_path, inputs, producer, out):
    """One edges run with the fake producer; returns the export's bytes and the seq of the run."""
    store = Store(store_path)
    try:
        with mock.patch.object(transform_edges, "prepare", producer):
            transform_edges.run_step(store, inputs[0], out, readings=inputs[1], project=inputs[2], say=QUIET)
        seq = int(store.db.execute("SELECT value FROM meta WHERE name='seq'").fetchone()[0])
    finally:
        store.close()
    with open(out, "rb") as handle:
        return handle.read(), seq


def journal(store_path, seq):
    store = Store(store_path)
    try:
        return {(k, key) for k, key in store.db.execute("SELECT kind, key FROM journal WHERE seq=? AND by='edges'", (seq,))}
    finally:
        store.close()


def door_three(t):
    t["doors"]["3:north"] = {"leaf": "boulder"}
    for r in t["edges"]:
        if r["key"] == "3:east|4:west":
            r["kind_by"] = "the words of room 3"


class TransformEdges(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        cls.inputs = write_inputs(os.path.join(cls.tmp.name, "inputs"), rooms_map(), {}, {})
        cls.store = os.path.join(cls.tmp.name, "base.sqlite")
        cls.base_bytes, _ = run(cls.store, cls.inputs, Producer(cls.tmp.name, full_table()), os.path.join(cls.tmp.name, "base.json.gz"))

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def fresh(self, name):
        folder = os.path.join(self.tmp.name, name)
        os.makedirs(folder)
        return folder

    def edited(self, folder, names):
        return write_inputs(os.path.join(folder, "inputs"), rooms_map(names), {}, {})

    def test_cold_is_the_producers_bytes(self):
        self.assertEqual(edge_pieces.ungz(self.base_bytes), edge_pieces.text(full_table()))
        store = Store(self.store)
        try:
            edges = Tx(store.db, 0).keys("edge")
        finally:
            store.close()
        self.assertIn("mm:5:east|", edges)
        self.assertIn("mume:101:east|mume:102:west", edges)

    def test_a_map_edit_wakes_its_rooms_only_and_incremental_equals_cold_equals_the_table(self):
        folder = self.fresh("edit")
        inputs = self.edited(folder, {3: "Room three"})
        table = full_table(door_three)
        copy_store = os.path.join(folder, "incremental.sqlite")
        shutil.copy(self.store, copy_store)
        producer = Producer(folder, table)
        incremental, seq = run(copy_store, inputs, producer, os.path.join(folder, "incremental.json.gz"))
        cold, _ = run(os.path.join(folder, "cold.sqlite"), inputs, Producer(folder, table), os.path.join(folder, "cold.json.gz"))
        self.assertEqual(producer.calls, [["2", "3", "4"]])
        self.assertEqual(edge_pieces.ungz(incremental), edge_pieces.text(table))
        self.assertEqual(incremental, cold)
        self.assertEqual(journal(copy_store, seq), {("edge", "mume:103:east|mume:104:west"), ("door", "mume:103:north")})

    def test_a_record_that_goes_is_removed_and_its_rank_with_it(self):
        folder = self.fresh("gone")
        inputs = self.edited(folder, {2: "Room two"})

        def opened(t):           # 2 east | 3 west becomes two one-face records
            t["edges"] = [r for r in t["edges"] if r["key"] != "2:east|3:west"]
            t["land_if"].pop("2:east|3:west")
            t["edges"] += [made.edge(2, "east", kind="closed"), made.edge(3, "west", kind="closed")]
        table = full_table(opened)
        copy_store = os.path.join(folder, "s.sqlite")
        shutil.copy(self.store, copy_store)
        incremental, seq = run(copy_store, inputs, Producer(folder, table), os.path.join(folder, "out.json.gz"))
        self.assertEqual(edge_pieces.ungz(incremental), edge_pieces.text(table))
        moved = journal(copy_store, seq)
        self.assertIn(("edge", "mume:102:east|mume:103:west"), moved)
        self.assertIn(("edge_rank", "mume:103:west|"), moved)
        self.assertIn(("edge_table", "order"), moved)

    def test_a_removed_room_leaves_with_its_records_and_incremental_equals_cold(self):
        folder = self.fresh("removed")
        rooms = rooms_map()
        del rooms[3]
        inputs = write_inputs(os.path.join(folder, "inputs"), rooms, {}, {})

        def gone(t):
            t["edges"] = [r for r in t["edges"] if "3" not in (str(r["a"]), str(r.get("b", "")))]
            t["edges"] += [made.edge(2, "east", kind="closed"), made.edge(4, "west", kind="closed")]
            t["land_if"] = {k: v for k, v in t["land_if"].items() if k in {r["key"] for r in t["edges"]}}
            t["rooms"] = 4
            t["models"], t["models_inside"], t["houses"] = {}, [], []
        table = full_table(gone)
        copy_store = os.path.join(folder, "s.sqlite")
        shutil.copy(self.store, copy_store)
        ids = ["1", "2", "4", "5"]
        incremental, _ = run(copy_store, inputs, Producer(folder, table, ids=ids), os.path.join(folder, "inc.json.gz"))
        cold, _ = run(os.path.join(folder, "cold.sqlite"), inputs, Producer(folder, table, ids=ids), os.path.join(folder, "cold.json.gz"))
        self.assertEqual(incremental, cold)
        self.assertEqual(edge_pieces.ungz(incremental), edge_pieces.text(table))

    def test_no_input_changed_skips_the_producer(self):
        folder = self.fresh("equal")
        copy_store = os.path.join(folder, "s.sqlite")
        shutil.copy(self.store, copy_store)
        store = Store(copy_store)
        before = store.db.execute("SELECT kind, key, seq FROM piece WHERE by='edges' ORDER BY kind, key").fetchall()
        store.close()
        producer = Producer(folder, full_table())
        again, seq = run(copy_store, self.inputs, producer, os.path.join(folder, "again.json.gz"))
        self.assertEqual(producer.calls, [])
        self.assertEqual(again, self.base_bytes)
        store = Store(copy_store)
        self.assertEqual(store.db.execute("SELECT kind, key, seq FROM piece WHERE by='edges' ORDER BY kind, key").fetchall(), before)
        store.close()

    def test_a_view_moved_outside_the_decided_rooms_wakes_them(self):
        folder = self.fresh("view")
        inputs = self.edited(folder, {1: "Room one"})
        copy_store = os.path.join(folder, "s.sqlite")
        shutil.copy(self.store, copy_store)
        producer = Producer(folder, full_table(), views={"5": "moved"})
        incremental, _ = run(copy_store, inputs, producer, os.path.join(folder, "out.json.gz"))
        self.assertEqual(producer.calls, [["1", "2"], ["1", "2", "4", "5"]])
        self.assertEqual(incremental, self.base_bytes)

    def untouched(self, copy_store, out):
        store, base = Store(copy_store), Store(self.store)
        try:
            self.assertEqual(Tx(store.db, 0).step("edges"), Tx(base.db, 0).step("edges"))
            mine = "SELECT kind, key, seq FROM journal WHERE by='edges' ORDER BY seq, kind, key"
            self.assertEqual(store.db.execute(mine).fetchall(), base.db.execute(mine).fetchall())
        finally:
            store.close()
            base.close()
        self.assertFalse(os.path.exists(out))

    def test_a_face_left_in_no_record_stops_the_step(self):
        folder = self.fresh("hole")
        inputs = self.edited(folder, {3: "Room three"})
        copy_store, out = os.path.join(folder, "s.sqlite"), os.path.join(folder, "out.json.gz")
        shutil.copy(self.store, copy_store)
        with self.assertRaises(transform_edges.FaceHole):
            run(copy_store, inputs, Producer(folder, full_table(), drop="3:north|"), out)
        self.untouched(copy_store, out)

    def test_an_id_with_no_room_key_stops_the_step(self):
        folder = self.fresh("nokey")
        copy_store, out = os.path.join(folder, "s.sqlite"), os.path.join(folder, "out.json.gz")
        shutil.copy(self.store, copy_store)
        inputs = self.edited(folder, {3: "Room three"})
        table = full_table(lambda t: t["edges"].append(made.edge(9, "east", 3, "west", kind="closed")))
        with self.assertRaises(edge_pieces.NoRoomKey):
            run(copy_store, inputs, Producer(folder, table), out)
        self.untouched(copy_store, out)

    def test_an_emit_the_pieces_do_not_give_back_stops_the_step(self):
        """S3: the whole emit checks itself: join(split(emit)) must be its bytes (here: the same table, other spacing)."""
        folder = self.fresh("notemit")
        out, emit, view = (os.path.join(folder, n) for n in ("out.json.gz", "emit.json.gz", "view.json"))
        with open(emit, "wb") as handle:
            handle.write(edge_pieces.gz(json.dumps(full_table()).encode("utf-8")))
        Producer(folder, full_table())(None, None, None)
        shutil.copy(os.path.join(folder, "view1.json"), view)
        store = Store(os.path.join(folder, "s.sqlite"))
        try:
            with mock.patch.object(transform_edges, "prepare", lambda *a, **k: (emit, view)), self.assertRaises(transform_edges.NotTheEmit):
                transform_edges.run_step(store, self.inputs[0], out, readings=self.inputs[1], project=self.inputs[2], say=QUIET)
        finally:
            store.close()
        self.assertFalse(os.path.exists(out))

    def test_a_producer_exit_stops_before_the_store(self):
        for status in (1, 75):
            with self.subTest(exit=status):
                folder = self.fresh("exit%d" % status)
                copy_store, out = os.path.join(folder, "s.sqlite"), os.path.join(folder, "out.json.gz")
                shutil.copy(self.store, copy_store)
                inputs = self.edited(folder, {3: "Room three"})
                with mock.patch.object(transform_edges.subprocess, "call", return_value=status) as call, \
                        mock.patch.object(transform_edges, "scratch", lambda name: os.path.join(folder, name)), \
                        mock.patch.object(transform_edges, "no_land", lambda: os.path.join(folder, "no_land")):
                    code = transform_edges.main(["--map=" + inputs[0], "--out=" + out, "--store=" + copy_store,
                                                 "--readings=" + inputs[1], "--people=P.json"])
                self.assertEqual(code, status)
                cmd = call.call_args[0][0]
                self.assertEqual(cmd[3:8], ["tools/godot_slot.sh", "./run.sh", "--headless", "--script", "bake/steps/bake_edges.gd"])
                self.assertEqual(cmd[:3], ["env", "MUME_WORLD_FINE=" + os.path.join(folder, "no_land"), "INDEMMA_HEIGHTS=off"])
                self.assertIn("--emit=" + os.path.join(folder, "json.gz"), cmd)
                self.assertIn("--people=P.json", cmd)
                self.untouched(copy_store, out)


LAYOUT = "data/overlays/layout_hand.json"


class EachEditKind(unittest.TestCase):
    """Each kind of map edit wakes the rooms it bears on, never the whole map, and incremental == cold; an entry wakes the rooms it names
    at any depth, whatever its section, and the rooms it named at the last run (a room an entry stops naming is woken too); only an entry
    naming no room now and none before wakes the map."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.base("base", {LAYOUT: {"spaces": {"space:hall": {"rooms": ["mume:101"]}}, "world": {"tint": 1}}})

    def base(self, name, layers):
        """The store the edits start from: one cold run on `layers`."""
        folder = os.path.join(self.tmp.name, name)
        os.makedirs(folder)
        self.layers = layers
        self.inputs = write_inputs(os.path.join(folder, "inputs"), rooms_map(), {}, layers)
        self.store = os.path.join(folder, "base.sqlite")
        run(self.store, self.inputs, Producer(folder, full_table()), os.path.join(folder, "base.json.gz"))

    def edit(self, name, rooms=None, layers=None):
        folder = os.path.join(self.tmp.name, name)
        os.makedirs(folder)
        inputs = write_inputs(os.path.join(folder, "inputs"), rooms or rooms_map(), {}, layers or self.layers)
        copy = os.path.join(folder, "s.sqlite")
        shutil.copy(self.store, copy)
        producer = Producer(folder, full_table())
        incremental, _ = run(copy, inputs, producer, os.path.join(folder, "inc.json.gz"))
        cold, _ = run(os.path.join(folder, "cold.sqlite"), inputs, Producer(folder, full_table()), os.path.join(folder, "cold.json.gz"))
        self.assertEqual(incremental, cold, name)
        return producer.calls

    def test_a_moved_room(self):
        rooms = rooms_map()
        rooms[4][4] = (4, 1, 0)
        self.assertEqual(self.edit("moved", rooms=rooms), [["3", "4", "5"]])

    def test_an_exit_added(self):
        rooms = rooms_map()
        rooms[3][5] = {"east": [4]}
        self.assertEqual(self.edit("exit", rooms=rooms), [["2", "3", "4"]])

    def test_an_entry_naming_a_room_in_any_section(self):
        layers = {LAYOUT: {"spaces": {"space:hall": {"rooms": ["mume:101", "mume:103"]}}, "world": {"tint": 1}}}
        self.assertEqual(self.edit("entry", layers=layers), [["1", "2", "3", "4"]])

    def test_an_entry_naming_no_room_wakes_the_map(self):
        layers = {LAYOUT: {"spaces": {"space:hall": {"rooms": ["mume:101"]}}, "world": {"tint": 2}}}
        self.assertEqual(self.edit("world", layers=layers), [None])

    def test_an_entry_that_drops_a_room_wakes_the_dropped_room_too(self):
        self.base("two", {LAYOUT: {"spaces": {"space:hall": {"rooms": ["mume:101", "mume:103"]}}}})
        layers = {LAYOUT: {"spaces": {"space:hall": {"rooms": ["mume:101"]}}}}
        self.assertEqual(self.edit("dropped", layers=layers), [["1", "2", "3", "4"]])

    def test_a_removed_entry_wakes_the_rooms_its_value_named(self):
        self.base("shed", {LAYOUT: {"spaces": {"space:hall": {"rooms": ["mume:101"]}, "space:shed": {"rooms": ["mume:104"]}}}})
        layers = {LAYOUT: {"spaces": {"space:hall": {"rooms": ["mume:101"]}}}}
        self.assertEqual(self.edit("removed", layers=layers), [["3", "4", "5"]])

    def test_an_entry_that_names_no_room_any_more_wakes_the_rooms_it_named(self):
        self.base("shed", {LAYOUT: {"spaces": {"space:hall": {"rooms": ["mume:101"]}, "space:shed": {"rooms": ["mume:104"]}}}})
        layers = {LAYOUT: {"spaces": {"space:hall": {"rooms": ["mume:101"]}, "space:shed": {"rooms": []}}}}
        self.assertEqual(self.edit("emptied", layers=layers), [["3", "4", "5"]])

    def test_the_names_follow_the_entries_held(self):
        self.base("shed", {LAYOUT: {"spaces": {"space:hall": {"rooms": ["mume:101"]}, "space:shed": {"rooms": ["mume:104"]}}}})
        layers = {LAYOUT: {"spaces": {"space:hall": {"rooms": ["mume:102", "mume:101"]}}}}
        folder = os.path.join(self.tmp.name, "names")
        os.makedirs(folder)
        inputs = write_inputs(os.path.join(folder, "inputs"), rooms_map(), {}, layers)
        for name, store in (("incremental", self.store), ("cold", os.path.join(folder, "cold.sqlite"))):
            with self.subTest(run=name):
                run(store, inputs, Producer(folder, full_table()), os.path.join(folder, name + ".json.gz"))
                opened = Store(store)
                try:
                    held = Tx(opened.db, 0).all(transform_edges.NAMED)
                finally:
                    opened.close()
                self.assertEqual(held, {LAYOUT + "#spaces#space:hall": ["mume:101", "mume:102"]})


class OneWriter(unittest.TestCase):
    """By the syntax tree (Python) and by the call (GDScript, shell): no open()/gzip.open()/GzipFile() for writing of a path naming
    edges.json.gz outside the two writers; no def or call of merge/carry_marks outside coarse_bodies; no EdgeTable.patch(),
    touched_faces() or --rooms to bake_edges.gd anywhere."""
    WRITERS = {os.path.join("bake", "transform_edges.py"), os.path.join("bake", "coarse_bodies.py")}
    OPENERS = ("open", "GzipFile")
    DOOR_PATCH = re.compile(r"door_rebake|DoorRebake|edge_patch|door_patch|lay_patch|lay_refit|refit_header|side_refit|PATCH_PATH")
    ROOMS_MODE = re.compile(r"EdgeTable\.(patch|touched_faces)\(|^\s*static func (patch|touched_faces)\(|bake_edges\.gd\b.*--rooms")

    @staticmethod
    def writes(node):
        mode = node.args[1] if len(node.args) >= 2 else next((k.value for k in node.keywords if k.arg == "mode"), None)
        return isinstance(mode, ast.Constant) and any(c in str(mode.value) for c in "wax")

    def test_no_other_writer_of_the_edges_file(self):
        out = []
        for top in ("bake", "tools"):
            for path in sorted(glob.glob(os.path.join(ROOT, top, "**", "*.py"), recursive=True)):
                rel = os.path.relpath(path, ROOT)
                if rel in self.WRITERS:
                    continue
                for node in ast.walk(ast.parse(open(path, encoding="utf-8").read())):
                    if isinstance(node, ast.FunctionDef) and node.name == "carry_marks":
                        out.append("%s:%d defines %s" % (rel, node.lineno, node.name))
                    if not isinstance(node, ast.Call):
                        continue
                    name = node.func.attr if isinstance(node.func, ast.Attribute) else getattr(node.func, "id", "")
                    if name == "carry_marks":
                        out.append("%s:%d calls %s" % (rel, node.lineno, name))
                    named = ast.unparse(node.args[0]) if node.args else ""
                    if name in self.OPENERS and re.search(r"(?<![A-Za-z_])edges\.json", named) and self.writes(node):
                        out.append("%s:%d opens %s for writing" % (rel, node.lineno, named))
        self.assertEqual(out, [])
        self.assertFalse(os.path.exists(os.path.join(ROOT, "tools", "edges_merge.py")))

    def test_the_rooms_mode_stays_deleted(self):
        out = []
        for top in ("bake", "tools", "src", "tests"):
            for path in sorted(glob.glob(os.path.join(ROOT, top, "**", "*"), recursive=True)):
                if not path.endswith((".gd", ".sh", ".py")) or os.path.samefile(path, __file__):
                    continue
                with open(path, encoding="utf-8", errors="replace") as handle:
                    for n, line in enumerate(handle, 1):
                        if (self.ROOMS_MODE.search(line) and not line.lstrip().startswith("#")) or self.DOOR_PATCH.search(line):
                            out.append("%s:%d %s" % (os.path.relpath(path, ROOT), n, line.strip()[:100]))
        self.assertEqual(out, [])


if __name__ == "__main__":
    unittest.main()
