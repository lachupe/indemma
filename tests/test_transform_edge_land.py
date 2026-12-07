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
import test_transform_edges as te  # noqa: E402
from bake import edge_pieces, transform_edge_land as tel  # noqa: E402
from bake.store import Store  # noqa: E402

SEA = "sea|2|2|3,0"
BANK = "bank|3|2|4"


def asked_table():
    """te.full_table() whose 2:east|3:west asked the sea and a bank: an opening under the sea, a closed bank under a cut."""
    t = te.full_table()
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


class Step(unittest.TestCase):
    def test_answers_are_pieces_and_only_moved_ones_change(self):
        with tempfile.TemporaryDirectory() as tmp:
            inputs = te.write_inputs(os.path.join(tmp, "inputs"), te.rooms_map(), {}, {})
            path = os.path.join(tmp, "s.sqlite")
            te.run(path, inputs, te.Producer(tmp, asked_table()), os.path.join(tmp, "edges.json.gz"))
            store = Store(path)
            try:
                out = os.path.join(tmp, "land.json.gz")
                first = tel.run_step(store, inputs[0], None, out, say=te.QUIET, answers={SEA: True, BANK: ""})
                self.assertEqual((first["questions"], first["moved"], first["answered"]), (2, 2, 1))
                with open(out, "rb") as handle:
                    written = json.loads(edge_pieces.ungz(handle.read()))
                expected, _ = tel.answered(asked_table(), {SEA: True, BANK: ""})
                self.assertEqual(written, json.loads(edge_pieces.text(expected)))
                again = tel.run_step(store, inputs[0], None, out, say=te.QUIET, answers={SEA: True, BANK: "cut"})
                self.assertEqual(again["moved"], 1)
                seq = int(store.db.execute("SELECT value FROM meta WHERE name='seq'").fetchone()[0])
                self.assertEqual(store.db.execute("SELECT kind, key FROM journal WHERE seq=? AND by='edge_land'", (seq,)).fetchall(),
                                 [("land_answer", BANK)])
            finally:
                store.close()


if __name__ == "__main__":
    unittest.main()
