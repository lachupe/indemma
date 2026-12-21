"""After the bake, every hand row of the fields slice a answers has its receipt (FIX.832, Fable H2 contract test 2).

The bake's data/world/hand_receipts.json (bake/inputs/hand_receipts.py) against the hand layers: each room line of layout_hand.json
and readings.json carrying a field ROOM_FIELD_ANSWERS calls `receipt` (FIX.1294), each `set_in` statement of heights_hand.json, each face line's side and each hand line's side of
sides_hand.json (field `side_line`, the side stage's answer: bake/side_plan/side_hand.py note_fates()) has exactly one receipt, its verdict one of taken,
moved, waiting, dropped, and every one but `taken` says why. Skipped where the bake has not written the file yet (before the first bake
with FIX.832); a rule, not map state: no count is held.
"""
# reads: world
import json
import os
import unittest

from bake.inputs import hand_layers, hand_receipts
from bake.shared import hand_layer_files

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BAKED = os.path.join(ROOT, "data", "world", hand_receipts.FILE)


class HandReceiptsBaked(unittest.TestCase):

    @classmethod
    def setUpClass(cls):
        if not os.path.exists(BAKED):
            raise unittest.SkipTest("data/world holds no %s yet (the package bake writes it)" % hand_receipts.FILE)
        with open(BAKED, encoding="utf-8") as handle:
            cls.receipts = json.load(handle)["receipts"]
        cls.by_field = {}
        for entry in cls.receipts:
            cls.by_field.setdefault(entry["field"], {})[(entry["file"], entry["row"])] = entry

    def test_every_receipt_is_an_answer_with_its_why(self):
        bad = [e for e in self.receipts if e["verdict"] not in hand_receipts.VERDICTS or (e["verdict"] != "taken" and not e["why"])]
        self.assertEqual(bad, [])

    def test_every_receipt_room_field_line_is_answered(self):
        layers = hand_receipts.room_layers()
        for field in hand_receipts.receipt_fields():
            missing = sorted(hand_receipts.room_field_rows(layers, field) - set(self.by_field.get(field, {})))
            self.assertEqual(missing, [], "%s lines with no receipt" % field)

    def test_every_noted_room_field_is_a_receipt_answer(self):
        noted = {field for field in self.by_field if field in hand_receipts.ROOM_FIELD_ANSWERS}
        self.assertEqual(sorted(noted - set(hand_receipts.receipt_fields())), [], "room fields noted in the book the table does not call receipt")

    def test_every_set_in_statement_is_answered(self):
        path = hand_layer_files.path_of("heights")
        name = os.path.basename(path)
        ids = {(name, str(s.get("id"))) for s in hand_layers.statements(path) if isinstance(s, dict) and s.get("kind") == "set_in"}
        missing = sorted(ids - set(self.by_field.get("set_in", {})))
        self.assertEqual(missing, [], "set_in statements with no receipt")

    def test_every_face_line_side_is_answered(self):
        from bake.side_plan import side_hand
        lines, refused = side_hand.face_lines(hand_layer_files.OVERLAYS)
        rows = {("sides_hand.json", "%s %s %s" % (name, rid, side)) for rid, side, _way, _by, name in lines}
        rows |= {("sides_hand.json", name) for name, _why in refused}
        missing = sorted(rows - set(self.by_field.get("face_line", {})))
        self.assertEqual(missing, [], "face line sides with no receipt")

    def test_every_hand_side_line_is_answered(self):
        from bake.side_plan import side_hand
        if side_hand.FIELD not in self.by_field:
            self.skipTest("the world was baked before the side stage noted its hand lines in the book (FIX.832 slice c; NEEDS BAKE)")
        rows = {(side_hand.FILE, "%s %s %s" % (name, rid, side)) for (rid, side), (_kind, name) in side_hand.hand_sides(hand_layer_files.OVERLAYS).items()}
        got = set(self.by_field[side_hand.FIELD])
        self.assertEqual(sorted(rows - got), [], "hand line sides with no receipt")
        self.assertEqual(sorted(got - rows), [], "receipts of hand line sides no line names")


if __name__ == "__main__":
    unittest.main()
