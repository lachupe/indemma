"""Every river course and summit row of the hand layers has one receipt, read from the heights step's report (bake/land/layer_receipts.py,
FIX.1302), and every other hand layer names how its rows answer.

    python3 -m unittest tests.test_layer_receipts
"""
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.inputs import hand_layers
from bake.inputs import hand_receipts as hr
from bake.land import heights_pieces
from bake.land import layer_receipts as lr
from bake.shared import hand_layer_files
from bake.shared.store import Store


def verdicts(book):
    return {(r["file"], r["row"], r["field"]): r["verdict"] for r in hr.receipts(book)}


class Layers(unittest.TestCase):

    def test_a_drawn_row_is_taken_and_another_is_moved_or_waits(self):
        rows = [{"id": "a"}, {"id": "b"}]
        for layer in lr.DRAWN:
            file = hand_layer_files.LAYERS[layer[0]][0]
            got = verdicts(lr.note_rows(hr.new_book(), layer, rows, {"a"}))
            self.assertEqual(got, {(file, "a", layer[1]): "taken", (file, "b", layer[1]): "moved"})
            self.assertEqual(set(verdicts(lr.note_rows(hr.new_book(), layer, rows, None)).values()), {"waiting"})

    def test_every_row_of_the_files_has_one_receipt_from_the_stores_report(self):
        rows = {layer: [str(row["id"]) for row in hand_layers.read(layer[0]).get(layer[1]) or []] for layer in lr.DRAWN}
        with tempfile.TemporaryDirectory() as folder:
            store = Store(os.path.join(folder, "pieces.sqlite"))
            self.addCleanup(store.close)
            with store.tx() as tx:
                for layer, ids in rows.items():
                    tx.put_bytes(heights_pieces.REPORT, "heights/%s" % lr.DRAWN[layer], json.dumps({layer[1]: ids}).encode(), "test")
                tx.put_bytes(heights_pieces.REPORT, heights_pieces.ORDER, json.dumps(list(lr.DRAWN.values())).encode(), "test")
            got = verdicts(lr.carry(store.reader(), hr.new_book()))
        self.assertEqual(got, {(hand_layer_files.LAYERS[layer[0]][0], ident, layer[1]): "taken" for layer, ids in rows.items() for ident in ids})

    def test_every_layer_answer_names_a_layer_and_a_file_or_a_ticket(self):
        for (layer, section), (kind, by) in hr.LAYER_ANSWERS.items():
            self.assertIn(layer, hand_layer_files.LAYERS, section)
            self.assertIn(kind, hr.ANSWER_KINDS, layer)
            if kind == "receipt":
                self.assertTrue(os.path.isfile(os.path.join(ROOT, by)), by)
        self.assertEqual({key for key, (kind, _by) in hr.LAYER_ANSWERS.items() if kind == "receipt"}, set(lr.DRAWN))


if __name__ == "__main__":
    unittest.main()
