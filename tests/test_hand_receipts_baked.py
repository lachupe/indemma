"""The rule of the verify's check `hand_receipts` (step 10): every hand line a receipt answers has exactly its receipt (FIX.832, Fable H2 contract
test 2). The bake's hand_receipts.json is kept out of data/world, so only the bake's own folder holds it."""
import os
import sys
import unittest
from typing import ClassVar

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.side_plan import side_hand  # noqa: E402
from bake.verification import world_rules  # noqa: E402


def receipt(field, row, verdict="taken", why="", file="a.json"):
    return {"field": field, "file": file, "row": row, "verdict": verdict, "why": why}


class HandReceiptsBaked(unittest.TestCase):
    ASKED: ClassVar = {"elevation": {("a.json", "1")}, "set_in": {("a.json", "s1")}, side_hand.FIELD: {("a.json", "l 1 n")}}
    HELD: ClassVar = [receipt("elevation", "1"), receipt("set_in", "s1", "moved", "0.5 up"), receipt(side_hand.FIELD, "l 1 n")]

    def faults(self, receipts):
        return world_rules.receipt_faults(receipts, self.ASKED, (side_hand.FIELD,))

    def test_every_line_is_answered(self):
        self.assertEqual(self.faults(self.HELD), [])

    def test_a_line_with_no_receipt(self):
        for i, row in enumerate(("elevation a.json 1", "set_in a.json s1", side_hand.FIELD + " a.json l 1 n")):
            self.assertEqual(self.faults(self.HELD[:i] + self.HELD[i + 1:]), [row + ": no receipt"])

    def test_an_answer_is_a_verdict_and_says_why(self):
        self.assertEqual(self.faults([receipt("elevation", "1", "moved")] + self.HELD[1:]), ["elevation 1: moved with no why"])
        self.assertEqual(self.faults([receipt("elevation", "1", "ignored", "x")] + self.HELD[1:]), ["elevation 1: ignored with no why"])

    def test_a_receipt_of_no_line(self):
        self.assertEqual(self.faults(self.HELD + [receipt(side_hand.FIELD, "l 2 n")]), [side_hand.FIELD + " a.json l 2 n: a receipt of no hand line"])
        self.assertEqual(self.faults(self.HELD + [receipt("note", "1")]), ["note: noted, though the table does not call it a receipt"])


if __name__ == "__main__":
    unittest.main()
