"""Transformer `edges` on the piece store (bake/edges/transform_edges.py, FEAT.516, ADR 0257; per change FEAT.517 C): the Python per-room run
(bake/edges/per_room.py) driven by bake/inputs/transform.py, on a made-up map (tests/test_room_facts.py's) with the layout step's pieces put
beside it. A cold run puts the table and exports it, equal to the run of the same inputs outside the store; an edit of one room decides
again only the records that read it, and the incremental export equals the cold one; a new code key runs the whole map; a failed
check puts nothing, moves no cursor and writes no file; an unchanged input runs nothing. The step's code key holds the Python graph
and the data files it reads, no Godot. And principle 1 (ratchet 0): edges.json.gz is written by the step's export and the coarse
marks' writer (bake/coarse_plan/coarse_bodies.py) only; the old rooms mode, tools/edges_merge.py, the door re-bake and the Godot producer stay
deleted.

    python3 -m unittest tests.test_transform_edges
"""
import ast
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
import test_room_facts as fixture  # noqa: E402
from bake.edges import step as edges
from bake.edges import transform_edges
from bake.edges import edge_pieces
from bake.inputs import transform
from bake.shared import keyed_table, manifest  # noqa: E402
from bake.edges import checks, per_room  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_rules.room_facts.layout import Layout  # noqa: E402
from bake.room_rules.room_facts.overlay import Overlay  # noqa: E402
from bake.room_rules.room_facts.people import People  # noqa: E402
from bake.shared.store import Store, Tx  # noqa: E402

QUIET = lambda *a, **k: None    # noqa: E731
MORIA = {"mume:%d" % n for n in range(101, 107)}


def setUpModule():
    small = mock.patch.object(per_room.plots, "every_look_worn")
    small.start()
    unittest.addModuleCleanup(small.stop)


def inputs(folder, rooms=None):
    os.makedirs(folder, exist_ok=True)
    map_path, project = os.path.join(folder, "map"), os.path.join(folder, "project")
    fixture.write_map(map_path, rooms or fixture.BASE)
    fixture.write_project(project)
    return map_path, project


def run(store_path, given):
    map_path, project = given
    transform_edges.RUN.update(map=map_path)
    store = Store(store_path)
    try:
        fixture.put_layout(store, map_path)
        counts = transform.run(transform_edges, store, map_path, os.path.join(project, "data/world/readings"), project, say=QUIET)
        seq = int(store.db.execute("SELECT value FROM meta WHERE name='seq'").fetchone()[0])
    finally:
        store.close()
    return counts, seq


def table_text(store_path, given):
    return edge_pieces.text(edge_pieces.load_table(store_file=store_path))


def read(path):
    with open(path, "rb") as handle:
        return handle.read()


def outside(given):
    map_path, project = given
    catalogue = Catalogue.read(map_path)
    views = fixture.layout_views(catalogue)
    views.pop("meta")
    step = edges.Step(catalogue, Overlay.load(catalogue, project), People({}), Layout({catalogue.ids[k]: v for k, v in views.items()}, True, False, {}))
    step.prepare()
    return edge_pieces.text(per_room.table(step))


def journal(store_path, seq):
    store = Store(store_path)
    try:
        return {(kind, key) for kind, key in store.db.execute("SELECT kind, key FROM journal WHERE seq=? AND by='edges'", (seq,))}
    finally:
        store.close()


def held(store_path, kind):
    store = Store(store_path)
    try:
        return Tx(store.db, 0).keys(kind)
    finally:
        store.close()


class Watched:
    def __init__(self):
        self.runs = []
        self.real = per_room.run

    def __call__(self, step, before=None, changed=per_room.ALL):
        made = self.real(step, before, changed)
        self.runs.append((before is None or changed == per_room.ALL, made))
        return made


def renamed(rid, words):
    rooms = {k: list(v) for k, v in fixture.BASE.items()}
    rooms[rid][7] = words
    return rooms


class TransformEdges(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.mkdtemp(prefix="transform_edges_")
        cls.given = inputs(os.path.join(cls.tmp, "base"))
        cls.store = os.path.join(cls.tmp, "base.sqlite")
        cls.counts, _ = run(cls.store, cls.given)
        cls.base_text = table_text(cls.store, cls.given)

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(cls.tmp, ignore_errors=True)

    def copied(self, name):
        folder = os.path.join(self.tmp, name)
        os.makedirs(folder)
        path = os.path.join(folder, "s.sqlite")
        shutil.copy(self.store, path)
        return folder, path

    def untouched(self, path):
        store, base = Store(path), Store(self.store)
        try:
            self.assertEqual(Tx(store.db, 0).step("edges"), Tx(base.db, 0).step("edges"))
            mine = "SELECT kind, key, seq FROM journal WHERE by='edges' ORDER BY seq, kind, key"
            self.assertEqual(store.db.execute(mine).fetchall(), base.db.execute(mine).fetchall())
        finally:
            store.close()
            base.close()

    def test_a_cold_run_puts_the_table_matching_the_run_outside_the_store(self):
        self.assertEqual(self.base_text, outside(self.given))
        self.assertIn("mume:101:west|", held(self.store, "edge"))
        self.assertTrue(held(self.store, per_room.READS))

    def test_an_edit_of_one_room_decides_again_only_the_records_that_read_it(self):
        folder, path = self.copied("edit")
        given = inputs(os.path.join(folder, "inputs"), renamed(9, "A cosy shop with a low door."))
        watched = Watched()
        with mock.patch.object(per_room, "run", watched):
            counts, _ = run(path, given)
        cold_store = os.path.join(folder, "cold.sqlite")
        run(cold_store, given)
        self.assertEqual(table_text(path, given), table_text(cold_store, given))
        self.assertEqual(table_text(cold_store, given), outside(given))
        (whole, made), = watched.runs
        self.assertFalse(whole)
        records = {key for kind, key in made.pieces if kind == "edge"}
        self.assertTrue(made.records, "the edit decided no record")
        self.assertLess(len(made.records), len(records))
        self.assertFalse([key for key in made.records if MORIA.intersection(per_room.rooms_of_edge(key))], "a record of Moria, far off, woke")
        self.assertTrue(any("mume:109" in per_room.rooms_of_edge(key) for key in made.records))
        self.assertGreater(len(records), 30)
        self.assertLess(counts["computed"], len(made.pieces))

    def test_a_changed_found_fact_skips_edges_and_equals_the_cold_run(self):
        folder, path = self.copied("fact")
        given = inputs(os.path.join(folder, "inputs"))
        found = os.path.join(given[1], "data/overlays/found.json")
        with open(found, encoding="utf-8") as handle:
            doc = json.load(handle)
        doc["facts"] = {"chamber": ["mume:109"], "masonry": {"mume:109": {"drawer": "shell"}}}
        with open(found, "w", encoding="utf-8") as handle:
            json.dump(doc, handle)
        watched = Watched()
        with mock.patch.object(per_room, "run", watched):
            run(path, given)
        cold_store = os.path.join(folder, "cold.sqlite")
        run(cold_store, given)
        self.assertEqual(watched.runs, [], "an unread found fact woke edges")
        self.assertEqual(table_text(path, given), table_text(cold_store, given))

    def test_a_room_leaving_a_space_updates_only_its_records_and_equals_the_cold_run(self):
        folder = os.path.join(self.tmp, "space_leave")
        os.makedirs(folder)
        given = inputs(os.path.join(folder, "inputs"))
        map_path, project = given
        hand = os.path.join(project, "data/overlays/layout_hand.json")
        with open(hand, encoding="utf-8") as handle:
            doc = json.load(handle)
        doc["spaces"] = {"space:bree-inn": {"rooms": ["mume:108", "mume:109"], "display": "instance"}}
        with open(hand, "w", encoding="utf-8") as handle:
            json.dump(doc, handle)
        path = os.path.join(folder, "s.sqlite")
        catalogue = Catalogue.read(map_path)
        def put_space(store_file, members):
            store = Store(store_file)
            try:
                views = fixture.layout_views(catalogue)
                for key in members:
                    views[key] = dict(views[key], space="space:bree-inn", frame="space:bree-inn")
                with store.tx() as tx:
                    for key, view in views.items():
                        tx.put("layout_room", key, view, "layout_rooms")
                    tx.put("layout_space", "space:bree-inn", {"display": "instance", "members": list(members)}, "layout_rooms")
                    for key in catalogue.keys.values():
                        tx.put("props_room", key, {}, "props")
            finally:
                store.close()
        transform_edges.RUN.update(map=map_path)
        put_space(path, ["mume:108", "mume:109"])
        store = Store(path)
        try:
            transform.run(transform_edges, store, map_path, os.path.join(project, "data/world/readings"), project, say=QUIET)
        finally:
            store.close()
        doc["spaces"]["space:bree-inn"]["rooms"] = ["mume:108"]
        with open(hand, "w", encoding="utf-8") as handle:
            json.dump(doc, handle)
        put_space(path, ["mume:108"])
        watched = Watched()
        store = Store(path)
        try:
            with mock.patch.object(per_room, "run", watched):
                transform.run(transform_edges, store, map_path, os.path.join(project, "data/world/readings"), project, say=QUIET)
        finally:
            store.close()
        cold_store = os.path.join(folder, "cold.sqlite")
        put_space(cold_store, ["mume:108"])
        store = Store(cold_store)
        try:
            transform.run(transform_edges, store, map_path, os.path.join(project, "data/world/readings"), project, say=QUIET)
        finally:
            store.close()
        (whole, made), = watched.runs
        self.assertFalse(whole, "a room leaving a space ran the whole map")
        self.assertFalse([key for key in made.records if MORIA.intersection(per_room.rooms_of_edge(key))], "a record of Moria, far off, woke")
        self.assertEqual(table_text(path, given), table_text(cold_store, given))

    def test_an_instances_hand_mouth_edit_wakes_its_portal_and_equals_the_cold_run(self):
        from bake.edges import hand_entrances
        folder = os.path.join(self.tmp, "hand_mouth")
        os.makedirs(folder)
        given = inputs(os.path.join(folder, "inputs"))
        map_path, project = given
        inst = os.path.join(project, "data/overlays/instances_hand.json")
        def write_inst(entrances):
            with open(inst, "w", encoding="utf-8") as handle:
                json.dump({"schema": 4, "spaces": {"space:bree-cave": {"entrances": entrances}}}, handle)
        def read_sites():
            with open(inst, encoding="utf-8") as handle:
                return json.load(handle).get("spaces") or {}
        catalogue = Catalogue.read(map_path)
        def put_portals(store_file):
            store = Store(store_file)
            try:
                views = fixture.layout_views(catalogue)
                views["mume:109"] = dict(views["mume:109"], space="space:bree-cave", frame="space:bree-cave")
                views["mume:107"] = dict(views["mume:107"], portals=[{"dir": "east", "to": "9", "space": "space:bree-cave", "look": "model"}])
                with store.tx() as tx:
                    for key, view in views.items():
                        tx.put("layout_room", key, view, "layout_rooms")
                    tx.put("layout_space", "space:bree-cave", {"display": "instance", "kind": "cave", "icon": "cave", "members": ["9"]}, "layout_rooms")
                    for key in catalogue.keys.values():
                        tx.put("props_room", key, {}, "props")
            finally:
                store.close()
        transform_edges.RUN.update(map=map_path)
        path = os.path.join(folder, "s.sqlite")
        put_portals(path)
        write_inst([{"room": 7, "side": "e", "mouth": "outcrop"}])
        with mock.patch.object(hand_entrances, "spaces", read_sites):
            store = Store(path)
            try:
                transform.run(transform_edges, store, map_path, os.path.join(project, "data/world/readings"), project, say=QUIET)
            finally:
                store.close()
            before = table_text(path, given)
            write_inst([{"room": 7, "side": "e", "mouth": "fissure"}])
            watched = Watched()
            store = Store(path)
            try:
                with mock.patch.object(per_room, "run", watched):
                    transform.run(transform_edges, store, map_path, os.path.join(project, "data/world/readings"), project, say=QUIET)
            finally:
                store.close()
            cold_store = os.path.join(folder, "cold.sqlite")
            put_portals(cold_store)
            store = Store(cold_store)
            try:
                transform.run(transform_edges, store, map_path, os.path.join(project, "data/world/readings"), project, say=QUIET)
            finally:
                store.close()
            after = table_text(path, given)
            cold = table_text(cold_store, given)
        (whole, made), = watched.runs
        self.assertFalse(whole, "an instances_hand mouth edit ran the whole map")
        self.assertFalse([key for key in made.records if MORIA.intersection(per_room.rooms_of_edge(key))], "a record of Moria, far off, woke")
        self.assertNotEqual(after, before)
        self.assertEqual(after, cold)

    def test_a_new_code_key_runs_the_whole_map(self):
        folder, path = self.copied("code")
        watched = Watched()
        with mock.patch.object(per_room, "run", watched), mock.patch.object(manifest, "static_code", lambda name, *a, **k: "another"):
            run(path, self.given)
        (whole, made), = watched.runs
        self.assertTrue(whole)
        self.assertEqual(table_text(path, self.given), self.base_text)

    def test_an_unchanged_input_runs_nothing_and_keeps_the_table(self):
        folder, path = self.copied("same")
        watched = Watched()
        with mock.patch.object(per_room, "run", watched):
            counts, _ = run(path, self.given)
        self.assertEqual(watched.runs, [])
        self.assertEqual(counts["changed"], 0)
        self.assertEqual(table_text(path, self.given), self.base_text)

    def test_a_failed_check_puts_nothing(self):
        given = inputs(os.path.join(self.tmp, "checks", "inputs"), renamed(9, "A shop again."))
        for name, patch, error in (("problems", mock.patch.object(checks, "found", lambda *a, **k: ["a through-way is closed"]), checks.Problems),
                                   ("hole", mock.patch.object(transform_edges, "faces_checked", mock.Mock(side_effect=transform_edges.FaceHole("x"))),
                                    transform_edges.FaceHole)):
            with self.subTest(check=name):
                folder, path = self.copied(name)
                with patch, self.assertRaises(error):
                    run(path, given)
                self.untouched(path)

    def test_the_kinds_it_put_before_are_removed(self):
        folder, path = self.copied("retired")
        store = Store(path)
        try:
            with store.tx() as tx:
                for kind in transform_edges.RETIRED:
                    tx.put(kind, "mume:101", {"old": True}, transform_edges.NAME)
        finally:
            store.close()
        given = inputs(os.path.join(folder, "inputs"), renamed(9, "Retired kinds."))
        run(path, given)
        for kind in transform_edges.RETIRED:
            self.assertEqual(held(path, kind), [], kind)

    def test_the_report_is_written(self):
        folder, path = self.copied("report")
        report = os.path.join(folder, "report.txt")
        transform_edges.RUN["report"] = report
        try:
            run(path, self.given)
        finally:
            transform_edges.RUN["report"] = None
        self.assertTrue(read(report).startswith(b"edges: "))


class StepKey(unittest.TestCase):
    HELD = ("bake/edges/land_ask.py", "bake/edges/land_if.py", "bake/edges/checks.py", "bake/room_rules/wall_kits.py")
    FOLDERS = ("bake/room_rules/side_records/", "bake/room_rules/room_facts/")
    DATA = ("data/props/wall_kits.json", "data/door_models.json", "data/door_reads.json", "data/doorway_openings.json", "data/props/ways.json",
            "data/vocab/room_words.json", "data/world/rule_settings.json")

    def test_the_key_holds_the_python_graph_and_its_data_and_no_godot(self):
        row = manifest.STEP_CODE[transform_edges.NAME]
        files = {os.path.relpath(f, ROOT).replace(os.sep, "/") for f in manifest.step_files(transform_edges.NAME)}
        for rel in self.HELD:
            self.assertIn(rel, files)
        for folder in self.FOLDERS:
            self.assertTrue(any(f.startswith(folder) for f in files), folder)
        self.assertEqual(row.godot, ())
        for rel in self.DATA:
            self.assertIn(rel, row.data)
        for rel in keyed_table.TABLES:
            self.assertNotIn(rel, row.data, "a table file is keyed by the parts the step's record read, never whole")
        self.assertEqual([rel for rel in row.data if not os.path.isfile(os.path.join(ROOT, rel))], [])


class OneWriter(unittest.TestCase):
    """By the syntax tree (Python) and by the call (GDScript, shell): no open()/gzip.open()/GzipFile() for writing of a path naming
    edges.json.gz outside the two writers; no def of lay_marks outside coarse_bodies and no call but step 7's and step 5's side
    question (in memory: it writes no edge table); write_marked() is called by coarse_bodies and step 7 only; no EdgeTable.patch(), touched_faces()
    or --rooms anywhere; no Godot edge producer."""
    WRITERS = {os.path.join("bake", "coarse_plan", "coarse_bodies.py"), os.path.join("bake", "tools", "fixture_edges.py")}
    MARKS_BY = os.path.join("bake", "edge_land", "answered_sides.py")
    MARKS_IN_MEMORY = os.path.join("bake", "side_pieces", "land_sides.py")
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
                with open(path, encoding="utf-8") as handle:
                    tree = ast.parse(handle.read())
                for node in ast.walk(tree):
                    if isinstance(node, ast.FunctionDef) and node.name == "lay_marks":
                        out.append("%s:%d defines %s" % (rel, node.lineno, node.name))
                    if not isinstance(node, ast.Call):
                        continue
                    name = node.func.attr if isinstance(node.func, ast.Attribute) else getattr(node.func, "id", "")
                    if name == "lay_marks" and rel not in (self.MARKS_BY, self.MARKS_IN_MEMORY):
                        out.append("%s:%d calls %s" % (rel, node.lineno, name))
                    if name == "write_marked" and rel != self.MARKS_BY:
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

    def test_the_godot_producer_stays_deleted(self):
        self.assertFalse(os.path.exists(os.path.join(ROOT, "bake", "steps", "bake_edges.gd")))
        self.assertFalse(hasattr(transform_edges, "producer"))
        self.assertFalse(hasattr(transform_edges, "write"))

    def test_store_only_run_writes_no_file_and_loads_exact_table(self):
        with tempfile.TemporaryDirectory(prefix="edges_store_only_") as tmp:
            given = inputs(os.path.join(tmp, "in"))
            store_path = os.path.join(tmp, "pieces.sqlite")
            before = set(os.listdir(tmp))
            run(store_path, given)
            self.assertEqual(set(os.listdir(tmp)) - before, {"pieces.sqlite"})
            loaded = edge_pieces.load_table(store_file=store_path)
            self.assertEqual(edge_pieces.text(loaded), outside(given))
            self.assertEqual(edge_pieces.load_houses(store_file=store_path), loaded["houses"])

    def test_load_table_and_houses_raise_when_step_3_has_not_run(self):
        with tempfile.TemporaryDirectory(prefix="edges_empty_store_") as tmp:
            inputs(os.path.join(tmp, "in"))
            store_path = os.path.join(tmp, "empty.sqlite")
            store = Store(store_path)
            store.close()
            with self.assertRaises(LookupError):
                edge_pieces.load_table(store_file=store_path)
            with self.assertRaises(LookupError):
                edge_pieces.load_houses(store_file=store_path)

    def test_world_bake_reads_edges_from_store_and_refuses_when_missing(self):
        from types import SimpleNamespace
        sys.path.insert(0, os.path.join(ROOT, "tools"))
        from bake import world_bake
        with tempfile.TemporaryDirectory(prefix="wb_edges_") as tmp:
            given = inputs(os.path.join(tmp, "in"))
            store_path = os.path.join(tmp, "pieces.sqlite")
            Store(store_path).close()
            args = SimpleNamespace(map=given[0])
            ctx = SimpleNamespace(args=args)
            with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": store_path}):
                with self.assertRaises(LookupError):
                    world_bake.edges_table_of(ctx)
                with self.assertRaises(LookupError):
                    world_bake.edges_houses_of(ctx)
            run(store_path, given)
            ctx2 = SimpleNamespace(args=args)
            with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": store_path}):
                table = world_bake.edges_table_of(ctx2)
                self.assertEqual(edge_pieces.text(table), outside(given))
                self.assertIs(world_bake.edges_table_of(ctx2), table)
                self.assertEqual(world_bake.edges_houses_of(ctx2)["houses"], table["houses"])
                ctx3 = SimpleNamespace(args=args)
                self.assertEqual(world_bake.edges_houses_of(ctx3), {"houses": table["houses"]})


if __name__ == "__main__":
    unittest.main()
