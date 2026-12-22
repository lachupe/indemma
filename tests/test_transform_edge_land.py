"""The edges on the land (bake/edge_land/transform_edge_land.py, FEAT.517; the user, 2026-12-05: "Lets try to break it and make the map
reproducible"): the edge step's table, whose records asked the land (`land_if`), answered by a land's answers: a record whose answers
are all "no land" stays, one whose answers match an alternative takes it and its side row, the answered table has no `land_if` and its
counts follow; the answers are pieces of the step's own kind and the change log names only those that moved. The bank and sea answers
are read from a land folder; the face answers are given (faces_of() lays the 6e layout out on stage 1's land in a bake) and asked again
only when the face questions or the land moved.

    python3 -m unittest tests.test_transform_edge_land
"""
import json
import os
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT, HERE]
import test_edge_pieces as made  # noqa: E402
from bake.props import kinds, pieces  # noqa: E402
from test_transform_rules import write_inputs  # noqa: E402
from bake.land_fixture import write_land  # noqa: E402
from bake.edge_land import answered_edges as ae
from bake.edge_land import transform_edge_land as tel
from bake.edges import edge_pieces
from bake.inputs import room_reading
from bake.shared import keys as keys_mod  # noqa: E402
from bake.edge_land.land_cells import NoLand  # noqa: E402
from bake.shared.store import Store  # noqa: E402

SEA = "sea|2|2|3,0"
BANK = "bank|3|2"
FACE = "face|4|2|0"
BOX = (0, 6, -1, 1)
STAGE = "land"
DIRS = ("west", "north", "east", "south", "up", "down")
QUIET = lambda *a, **k: None    # noqa: E731


def rooms_map():
    """Rooms 1-5 in a row at x = 1..5 (1-4 served: mume:101-104, 5 not: mm:5); 1 and 2 joined by an exit east/west."""
    exits = {1: {"east": [2]}, 2: {"west": [1]}}
    return {i: ["10%d" % i if i < 5 else "", "Room %d" % i, "Bree", "FIELD", (i, 0, 0), exits.get(i, {})] for i in range(1, 6)}


def full_table():
    """A whole made-up edge table of rooms_map(): every side of every room in one record."""
    edges = [made.edge(1, "east", 2, "west", kind="opening")]
    for i in range(2, 5):
        edges.append(made.edge(i, "east", i + 1, "west", kind="closed"))
    edges += [made.edge(1, "west", kind="closed"), made.edge(5, "east", kind="closed")]
    for i in range(1, 6):
        edges += [made.edge(i, "north", kind="closed"), made.edge(i, "south", kind="closed")]
    edges.sort(key=lambda r: (int(r["a"]), DIRS.index(r["dir_a"])))
    table = {"schema": 1, "rooms": 5, "edges": edges, "doors": {"1:east": {"leaf": "plank"}, "2:west": {"leaf": "plank"}},
             "exit_doors": {}, "unplaced": [], "kit_table": {}, "frames": {}, "world": {}, "models": {}, "models_inside": [], "houses": [], "plots": [], "shells": {},
             "sides": {"schema": 2, "rows": {edges[0]["key"]: made.row(edges[0])}}, "land_if": {}}
    return made.recount(table)


def put_table(path, map_path, table):
    """The edge step's pieces of `table`, put as that step puts them."""
    keys = {str(i): k for i, k in keys_mod.overlay_keys(room_reading.load(map_path)).items()}
    store = Store(path)
    try:
        with store.tx() as tx:
            for (kind, key), value in edge_pieces.split(table, keys).items():
                tx.put(kind, key, value, "edges")
    finally:
        store.close()


def asked_table():
    """full_table() whose 2:east|3:west asked the sea and a bank: an opening under the sea, a closed bank under a cut."""
    t = full_table()
    record = next(r for r in t["edges"] if r["key"] == "2:east|3:west")
    t["land_if"] = {record["key"]: {"questions": [BANK, SEA], "if": [
        {"answers": {SEA: True}, "record": dict(record, kind="opening"), "row": made.row(dict(record, kind="opening"))},
        {"answers": {BANK: "cut"}, "record": dict(record, kind_by="the river's cut bank"), "row": {}}],
        "base": [{BANK: "bar"}, {BANK: "cut", SEA: True}, {BANK: "bar", SEA: True}]}}
    return t


class Answered(unittest.TestCase):
    def test_no_land_answers_keep_the_table(self):
        t = asked_table()
        out, changed = ae.answered(t, {SEA: False, BANK: ""})
        self.assertEqual(changed, [])
        self.assertNotIn("land_if", out)
        self.assertEqual(out["edges"], t["edges"])

    def test_an_answer_picks_its_record_and_row(self):
        t = asked_table()
        out, changed = ae.answered(t, {SEA: True, BANK: ""})
        self.assertEqual(changed, ["2:east|3:west"])
        record = next(r for r in out["edges"] if r["key"] == "2:east|3:west")
        self.assertEqual(record["kind"], "opening")
        self.assertIn("2:east|3:west", out["sides"]["rows"])
        self.assertEqual(out["counts"]["opening"], t["counts"]["opening"] + 1)
        self.assertEqual([r["key"] for r in out["edges"]], [r["key"] for r in t["edges"]])

    def test_a_combination_under_base_is_the_tables_record(self):
        out, changed = ae.answered(asked_table(), {SEA: True, BANK: "bar"})
        self.assertEqual(changed, [])

    def test_an_answer_nobody_listed_stops(self):
        with self.assertRaises(ae.UnlistedAnswer):
            ae.answered(asked_table(), {SEA: True, BANK: "a ford"})
        t = asked_table()
        t["land_if"]["2:east|3:west"]["base"].remove({BANK: "bar"})
        with self.assertRaises(ae.UnlistedAnswer):
            ae.answered(t, {SEA: False, BANK: "bar"})

    def test_a_key_the_alternative_does_not_keep_stops(self):
        t = asked_table()
        t["land_if"]["2:east|3:west"]["if"][0]["record"]["key"] = "2:east|"
        with self.assertRaises(ae.NoAlternative):
            ae.answered(t, {SEA: True, BANK: ""})


def faced_table():
    """asked_table() whose 4:east|5:west asked for a rock face: closed under no land, a rock under the face."""
    t = asked_table()
    record = next(r for r in t["edges"] if r["key"] == "4:east|5:west")
    t["land_if"][record["key"]] = {"questions": [FACE], "if": [
        {"answers": {FACE: True}, "record": dict(record, kind_by="a rock face"), "row": {}}], "base": []}
    return t


def given(answers, asked=None):
    def ask(questions, map_path, land, props):
        if asked is not None:
            asked.append(sorted(questions))
        return dict(answers)
    return ask


class Step(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.inputs = write_inputs(os.path.join(self.tmp.name, "inputs"), rooms_map(), {}, {})
        self.land = os.path.join(self.tmp.name, "land")
        self.path = os.path.join(self.tmp.name, "s.sqlite")
        self.write_land()

    def write_land(self, banks=None, height=1.0):
        from bake.shared import godot_variant, land_surface_pieces
        store = Store(self.path)
        try:
            write_land(self.land, BOX, heights={(4, 0): height}, water={(3, 0): 255}, banks=banks, store=store, stage=STAGE)
        finally:
            store.close()
        godot_variant.twin_all(self.land, skip=("side_banks.json",))
        files = [name for name in sorted(os.listdir(self.land)) if name.endswith((".bin", ".var"))]
        land_surface_pieces.put_folder(self.path, STAGE, self.land, files=files)

    def put(self, table, props=True, people=True, stairs=True):
        from bake.layout_rooms import transform_layout_rooms
        from bake.people import transform_people
        put_table(self.path, self.inputs[0], table)
        if props:
            self.put_props({"mume:1": {"baked_props": []}})
        store = Store(self.path)
        try:
            with store.tx() as tx:
                if people:
                    tx.set_step(transform_people.NAME, "code")
                if stairs:
                    tx.set_step(transform_layout_rooms.NAME, "code")
        finally:
            store.close()
        self.store = Store(self.path)
        self.addCleanup(self.store.close)

    def put_props(self, rooms):
        store = Store(self.path)
        try:
            with store.tx() as tx:
                for key, entry in rooms.items():
                    tx.put(kinds.ROOM, key, entry, "props")
        finally:
            store.close()

    def run_step(self, ask=None, stage=STAGE):
        return tel.run_step(self.store, self.inputs[0], stage, say=QUIET, ask=ask or given({}))

    def test_a_land_without_its_pieces_is_refused(self):
        self.put(asked_table())
        with self.assertRaises(LookupError):
            self.run_step(stage="unbaked")

    def test_the_pieces_are_the_answers_not_the_files_of_the_folder(self):
        self.put(asked_table())
        os.remove(os.path.join(self.land, "land_cells.bin"))
        os.remove(os.path.join(self.land, "side_banks.json"))
        self.assertEqual(self.run_step()["answered"], 1)

    def test_a_wrong_map_land_is_refused_without_face_questions(self):
        from bake.layout_py import world_surface
        from bake.shared import godot_variant, land_surface_pieces
        self.put(asked_table())
        path = os.path.join(self.land, "world.json")
        meta = json.load(open(path))
        meta["anchors"] = [{"room": "999", "name": "Other Map", "x": 99, "y": 99}]
        json.dump(meta, open(path, "w"))
        godot_variant.twin_all(self.land, skip=("side_banks.json",))
        files = [name for name in sorted(os.listdir(self.land)) if name.endswith((".bin", ".var"))]
        land_surface_pieces.put_folder(self.path, STAGE, self.land, files=files)
        with self.assertRaises(world_surface.NoLand):
            self.run_step()

    def test_answers_are_read_from_the_land_and_only_moved_ones_change(self):
        self.put(asked_table())
        first = self.run_step()
        self.assertEqual((first["questions"], first["moved"], first["answered"]), (2, 2, 1))
        loaded = ae.load_answered(self.inputs[0], store_file=self.path)
        expected, _ = ae.answered(asked_table(), {SEA: True, BANK: ""})
        self.assertEqual(json.loads(edge_pieces.text(loaded)), json.loads(edge_pieces.text(expected)))
        self.write_land(banks={"3": {"e": "cut"}})
        again = self.run_step()
        self.assertEqual(again["moved"], 1)
        seq = int(self.store.db.execute("SELECT value FROM meta WHERE name='seq'").fetchone()[0])
        self.assertEqual(self.store.db.execute("SELECT kind, key FROM journal WHERE seq=? AND by='edge_land' AND kind=?", (seq, tel.ANSWER)).fetchall(),
                         [("land_answer", BANK)])

    def test_no_face_question_asks_no_godot(self):
        self.put(asked_table())
        asked = []
        self.run_step(given({}, asked))
        self.assertEqual(asked, [])

    def test_the_same_land_inputs_and_code_ask_no_godot_again(self):
        self.put(faced_table())
        asked = []
        first = self.run_step(given({FACE: True}, asked))
        before = edge_pieces.text(ae.load_answered(self.inputs[0], store_file=self.path))
        again = self.run_step(given({FACE: False}, asked))
        self.assertEqual(asked, [[FACE]])
        self.assertEqual((first["read_back"], again["read_back"], again["moved"], again["answered"]), (False, True, 0, 2))
        self.assertEqual(edge_pieces.text(ae.load_answered(self.inputs[0], store_file=self.path)), before)

    def test_land_uses_the_questions_without_joining_or_reloading_all_the_edges(self):
        from unittest import mock
        from bake.shared.store import Tx
        self.put(faced_table())
        with mock.patch.object(edge_pieces, "join", side_effect=AssertionError("full table")):
            self.run_step(given({FACE: True}))
            with mock.patch.object(Tx, "all", autospec=True, side_effect=Tx.all) as calls:
                self.assertTrue(self.run_step()["read_back"])
            calls.assert_not_called()

    def test_a_changed_land_asks_the_faces_again(self):
        self.put(faced_table())
        asked = []
        self.run_step(given({FACE: True}, asked))
        self.write_land(height=2.0)
        again = self.run_step(given({FACE: True}, asked))
        self.assertEqual((len(asked), again["read_back"]), (2, False))

    def test_a_face_recheck_with_identical_answers_sends_nothing_to_geometry(self):
        self.put(faced_table())
        self.run_step(given({FACE: True}))
        before = self.store.reader().seq_now()
        self.put_props({"mume:1": {"baked_props": ["well"]}})
        self.assertFalse(self.run_step(given({FACE: True}))["read_back"])
        self.assertEqual(self.store.reader().changed((tel.ANSWER, tel.ASKED), before), [])
        self.assertTrue(self.store.reader().changed((tel.FACE_INPUTS,), before))

    def test_a_props_edit_asks_the_faces_again(self):
        self.put(faced_table())
        asked = []
        self.run_step(given({FACE: True}, asked))
        self.put_props({"mume:1": {"baked_props": ["well"]}})
        again = self.run_step(given({FACE: True}, asked))
        self.assertEqual((len(asked), again["read_back"]), (2, False))

    def test_a_props_edit_is_an_input_of_the_step(self):
        self.assertIn(kinds.ROOM, tel.inputs(STAGE))

    def test_a_store_without_props_pieces_is_refused(self):
        self.put(faced_table(), props=False)
        with self.assertRaises(pieces.NoProps):
            self.run_step()

    def test_a_store_without_people_step_is_refused(self):
        from bake.people import people_pieces
        self.put(faced_table(), people=False)
        with self.assertRaises(people_pieces.NoPeople):
            self.run_step()

    def test_a_store_without_stairs_step_is_refused(self):
        from bake.layout_rooms import stair_pieces
        self.put(faced_table(), stairs=False)
        with self.assertRaises(stair_pieces.NoStairs):
            self.run_step()

    def key(self):
        return tel.faces_key(self.store.reader(), STAGE, self.inputs[0], True)

    def test_the_props_move_the_key(self):
        self.put(faced_table())
        key = self.key()
        self.put_props({"mume:1": {"baked_props": ["well"]}})
        self.assertNotEqual(key, self.key())

    def test_a_changed_land_piece_moves_the_faces_key(self):
        self.put(faced_table())
        key = self.key()
        self.write_land()
        self.assertEqual(key, self.key())
        self.write_land(height=2.0)
        self.assertNotEqual(key, self.key())

    def test_a_local_move_rechecks_only_the_changed_alternative(self):
        from unittest import mock
        from bake.shared.store import Tx
        from bake.inputs.input_view import LAYOUT_ROOM
        self.put(faced_table())
        view = {"frame": "town", "realised": False}
        with self.store.tx() as tx:
            tx.put("layout_room", "mume:4", view, "layout_rooms")
        self.run_step(given({FACE: True}))
        edge, entry = next((k, v) for k, v in self.store.reader().all(edge_pieces.LAND).items() if FACE in v["questions"])
        with self.store.tx() as tx:
            tx.put("entry", LAYOUT_ROOM + "mume:4", {"local": {"at": [2, 0, 0]}}, "ingest", fields=True)
            tx.put("layout_room", "mume:4", dict(view, cell=[2, 0, 0]), "layout_rooms")
            tx.put(edge_pieces.LAND, edge, dict(entry, base=[{FACE: True}], **{"if": []}), "edges")
        with mock.patch.object(Tx, "all", side_effect=AssertionError("full table")), \
                mock.patch.object(Tx, "all_bytes", side_effect=AssertionError("full land")), \
                mock.patch.object(room_reading, "load", side_effect=AssertionError("whole map")):
            again = self.run_step()
            self.assertEqual((again["visited"], again["answered"], again["moved"]), (1, 1, 0))
            self.assertEqual(self.run_step()["visited"], 0)
        with self.store.tx() as tx:
            tx.put("layout_room", "mume:4", dict(view, frame=""), "layout_rooms")
        self.assertFalse(self.run_step(given({FACE: False}))["read_back"])

    def test_load_answered_and_export_match_and_raise_before_run(self):
        import gzip
        self.put(faced_table())
        with self.assertRaises(LookupError):
            ae.load_answered(self.inputs[0], store_file=self.path)
        self.run_step(given({FACE: True}))
        loaded = ae.load_answered(self.inputs[0], store_file=self.path)
        out = os.path.join(self.tmp.name, "exported.json.gz")
        ae.export(self.inputs[0], out, store_file=self.path)
        with gzip.open(out, "rb") as handle:
            written = handle.read()
        self.assertEqual(edge_pieces.text(loaded), written)

    def test_cli_refuses_land_and_out_file_overrides(self):
        with self.assertRaises(SystemExit):
            tel.main(["--map=" + self.inputs[0], "--stage=" + STAGE, "--land=" + self.land])
        with self.assertRaises(SystemExit):
            tel.main(["--map=" + self.inputs[0], "--stage=" + STAGE, "--out=" + os.path.join(self.tmp.name, "ignored.json.gz")])

    def test_world_bake_stage_two_reads_answered_store_pieces(self):
        from types import SimpleNamespace
        from unittest import mock
        sys.path.insert(0, os.path.join(ROOT, "tools"))
        from bake import world_bake
        self.put(faced_table())
        args = SimpleNamespace(map=self.inputs[0], ledges=True, tile_pieces="world")
        with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": self.path}):
            with self.assertRaises(LookupError):
                world_bake.edges_table_of(SimpleNamespace(args=args))
        self.run_step(given({FACE: True}))
        ctx = SimpleNamespace(args=args)
        with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": self.path}):
            table = world_bake.edges_table_of(ctx)
            self.assertIs(world_bake.edges_houses_of(ctx), table)
            digest = world_bake.edges_digest_of(args)
        self.assertIn(tel.ANSWER, digest)
        self.assertIn(tel.ASKED, digest)
        self.assertNotIn("land_if", table)

    def test_changed_face_rule_reanswers_and_records_rule(self):
        from unittest import mock
        from bake.shared import code_ran, manifest
        self.put(faced_table())
        self.run_step(given({FACE: True}))
        store = Store(self.path)
        try:
            with store.tx() as tx:
                old = code_ran.keep(tx, tel.NAME, {"bake/layout_py/map_presentation.py": "old rule bytes"})
                tx.set_step(tel.NAME, old + "|" + manifest.static_code(tel.NAME))
        finally:
            store.close()
        asked = []

        def fake_ask(questions, map_path, land, props):
            asked.append(list(questions))
            code_ran.saw({os.path.join(ROOT, "bake/layout_py/map_presentation.py")})
            return {FACE: False}

        with mock.patch.object(code_ran, "step", side_effect=lambda name: code_ran.Run(name, spooled=False, boundary=True)):
            result = self.run_step(fake_ask)
            self.assertFalse(result["read_back"])
            self.assertEqual(asked, [[FACE]])
            second = self.run_step(fake_ask)
            self.assertTrue(second["read_back"])
            self.assertEqual(len(asked), 1)
        store = Store(self.path)
        try:
            self.assertIs(store.reader().get(tel.ANSWER, FACE), False)
            new_code = store.reader().step(tel.NAME)["code"].partition("|")[0]
            self.assertIn("bake/layout_py/map_presentation.py", code_ran.load(store.reader(), tel.NAME, new_code))
        finally:
            store.close()


if __name__ == "__main__":
    unittest.main()
