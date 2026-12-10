"""The edges on the land (bake/transform_edge_land.py, FEAT.517; the user, 2026-12-05: "Lets try to break it and make the map
reproducible"): the edge step's table, whose records asked the land (`land_if`), answered by a land's answers: a record whose answers
are all "no land" stays, one whose answers match an alternative takes it and its side row, the answered table has no `land_if` and its
counts follow; the answers are pieces of the step's own kind and the change log names only those that moved. No Godot: the answers are
given (bake/steps/edge_land.gd asks them of stage 1's land in a bake).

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
from test_transform_rules import write_inputs  # noqa: E402
from bake import edge_pieces, keys as keys_mod, room_reading, transform_edge_land as tel  # noqa: E402
from bake.store import Store  # noqa: E402

SEA = "sea|2|2|3,0"
BANK = "bank|3|2|4"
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
             "exit_doors": {}, "unplaced": [], "kit_table": {}, "frames": {}, "world": {}, "models": {}, "models_inside": [], "houses": [],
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
        out, changed = tel.answered(t, {SEA: False, BANK: ""})
        self.assertEqual(changed, [])
        self.assertNotIn("land_if", out)
        self.assertEqual(out["edges"], t["edges"])

    def test_an_answer_picks_its_record_and_row(self):
        t = asked_table()
        out, changed = tel.answered(t, {SEA: True, BANK: ""})
        self.assertEqual(changed, ["2:east|3:west"])
        record = next(r for r in out["edges"] if r["key"] == "2:east|3:west")
        self.assertEqual(record["kind"], "opening")
        self.assertIn("2:east|3:west", out["sides"]["rows"])
        self.assertEqual(out["counts"]["opening"], t["counts"]["opening"] + 1)
        self.assertEqual([r["key"] for r in out["edges"]], [r["key"] for r in t["edges"]])

    def test_a_combination_under_base_is_the_tables_record(self):
        out, changed = tel.answered(asked_table(), {SEA: True, BANK: "bar"})
        self.assertEqual(changed, [])

    def test_an_answer_nobody_listed_stops(self):
        with self.assertRaises(tel.UnlistedAnswer):
            tel.answered(asked_table(), {SEA: True, BANK: "a ford"})
        t = asked_table()
        t["land_if"]["2:east|3:west"]["base"].remove({BANK: "bar"})
        with self.assertRaises(tel.UnlistedAnswer):
            tel.answered(t, {SEA: False, BANK: "bar"})

    def test_a_key_the_alternative_does_not_keep_stops(self):
        t = asked_table()
        t["land_if"]["2:east|3:west"]["if"][0]["record"]["key"] = "2:east|"
        with self.assertRaises(tel.NoAlternative):
            tel.answered(t, {SEA: True, BANK: ""})


def given(answers, asked=None):
    def ask(questions, map_path, land, scratch):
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
        os.makedirs(self.land)
        self.write_land(b"stage 1")
        path = os.path.join(self.tmp.name, "s.sqlite")
        put_table(path, self.inputs[0], asked_table())
        self.store = Store(path)
        self.addCleanup(self.store.close)
        self.out = os.path.join(self.tmp.name, "land.json.gz")

    def write_land(self, data):
        with open(os.path.join(self.land, "height_fine.bin"), "wb") as handle:
            handle.write(data)

    def run_step(self, ask):
        return tel.run_step(self.store, self.inputs[0], self.land, self.out, say=QUIET, ask=ask)

    def test_answers_are_pieces_and_only_moved_ones_change(self):
        first = self.run_step(given({SEA: True, BANK: ""}))
        self.assertEqual((first["questions"], first["moved"], first["answered"]), (2, 2, 1))
        with open(self.out, "rb") as handle:
            written = json.loads(edge_pieces.ungz(handle.read()))
        expected, _ = tel.answered(asked_table(), {SEA: True, BANK: ""})
        self.assertEqual(written, json.loads(edge_pieces.text(expected)))
        self.write_land(b"stage 1, a bank cut")
        again = self.run_step(given({SEA: True, BANK: "cut"}))
        self.assertEqual(again["moved"], 1)
        seq = int(self.store.db.execute("SELECT value FROM meta WHERE name='seq'").fetchone()[0])
        self.assertEqual(self.store.db.execute("SELECT kind, key FROM journal WHERE seq=? AND by='edge_land' AND kind=?", (seq, tel.ANSWER)).fetchall(),
                         [("land_answer", BANK)])

    def test_the_same_land_inputs_and_code_ask_no_godot(self):
        asked = []
        first = self.run_step(given({SEA: True, BANK: ""}, asked))
        with open(self.out, "rb") as handle:
            written = handle.read()
        again = self.run_step(given({SEA: False, BANK: "bar"}, asked))
        self.assertEqual(asked, [[BANK, SEA]])
        self.assertEqual((first["read_back"], again["read_back"], again["moved"]), (False, True, 0))
        with open(self.out, "rb") as handle:
            self.assertEqual(handle.read(), written)

    def test_the_runs_records_in_the_land_move_no_key(self):
        other = os.path.join(self.tmp.name, "other_land")
        os.makedirs(other)
        for folder, seconds in ((self.land, 1.5), (other, 9.25)):
            with open(os.path.join(folder, "manifest.json"), "w") as handle:
                json.dump({"made": seconds, "work": folder}, handle)
            with open(os.path.join(folder, "planes_faces.json"), "w") as handle:
                json.dump({"timing": {"solve_seconds": seconds}, "tiles": [{"key": "0,0", "wait_seconds": seconds}]}, handle)
        with open(os.path.join(other, "height_fine.bin"), "wb") as handle:
            handle.write(b"stage 1")
        key = tel.asked_key("code", self.inputs[0], self.land, [SEA])
        self.assertEqual(tel.asked_key("code", self.inputs[0], other, [SEA]), key)
        for name, data in (("heights.json", '{"rooms": {}}'), ("planes_faces.json", '{"tiles": [{"key": "0,1"}]}'),
                           ("height_fine.bin", "stage 1 moved")):
            with open(os.path.join(other, name), "w") as handle:
                handle.write(data)
            self.assertNotEqual(tel.asked_key("code", self.inputs[0], other, [SEA]), key, name)
            key = tel.asked_key("code", self.inputs[0], other, [SEA])

    def test_a_changed_land_file_asks_the_land_again(self):
        asked = []
        self.run_step(given({SEA: True, BANK: ""}, asked))
        self.write_land(b"stage 1 moved")
        again = self.run_step(given({SEA: True, BANK: ""}, asked))
        self.assertEqual((len(asked), again["read_back"]), (2, False))


if __name__ == "__main__":
    unittest.main()
