"""Every room field a hand line may carry names how it is answered (FIX.1294, child 1 of FIX.832).

A room field the overlay schema allows (bake/layout_py/overlay_check.py FIELDS) with no answer is a hand line a bake can read without
saying what it made of it: the class FIX.832 removes. bake/inputs/hand_receipts.py ROOM_FIELD_ANSWERS names each field's answer:
`receipt` (the stage that notes it in the book), `held` (the check that measures it), `words` (it applies nothing) or `open` (the
ticket that will answer it). A rule, not map state: the table equals the schema, every answer names an existing stage, check or a
ticket, and the open fields only fall (tests/hand_field_answers_ratchet.json).
"""
import json
import os
import re
import sys
import unittest

from bake.inputs import hand_receipts as hr
from bake.layout_py import overlay_check

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RATCHET = os.path.join(ROOT, "tests", "hand_field_answers_ratchet.json")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import ticket_ids  # noqa: E402

TICKET = re.compile(rf"^{ticket_ids.ID}$")


class HandFieldAnswers(unittest.TestCase):

    def test_the_hold_smoke_reads_every_receipt_field(self):
        with open(os.path.join(ROOT, "tests", "hand_edits_hold_smoke.gd"), encoding="utf-8") as handle:
            text = handle.read()
        block = re.search(r"const RECEIPT_FIELDS: Array\[String\] = \[(.*?)\]", text, re.S).group(1)
        self.assertEqual(sorted(re.findall(r'"(\w+)"', block)), hr.receipt_fields())

    def test_every_schema_field_has_one_answer(self):
        self.assertEqual(sorted(set(overlay_check.FIELDS) - set(hr.ROOM_FIELD_ANSWERS)), [], "room fields with no answer")
        self.assertEqual(sorted(set(hr.ROOM_FIELD_ANSWERS) - set(overlay_check.FIELDS)), [], "answers of fields the schema has not")

    def test_every_answer_names_its_stage_check_or_ticket(self):
        for field, (kind, by) in sorted(hr.ROOM_FIELD_ANSWERS.items()):
            self.assertIn(kind, hr.ANSWER_KINDS, field)
            if kind in ("receipt", "held"):
                self.assertTrue(os.path.isfile(os.path.join(ROOT, by)), "%s: %s names no file" % (field, by))
            elif kind == "open":
                self.assertRegex(by, TICKET, field)
            else:
                self.assertTrue(by, "%s: a words answer says why" % field)

    def test_the_way_export_calls_every_receipt_module(self):
        with open(os.path.join(ROOT, "bake", "ways", "way_export.py"), encoding="utf-8") as handle:
            called = set(re.findall(r"\b(\w+_receipts)\.carry\(", handle.read()))
        answers = list(hr.ROOM_FIELD_ANSWERS.values()) + list(hr.LAYER_ANSWERS.values())
        named = {os.path.basename(by)[:-3] for kind, by in answers if kind == "receipt" and by.endswith("_receipts.py")}
        self.assertEqual(sorted(named - called), [], "modules the tables name and the export never calls")

    def test_open_fields_only_fall(self):
        with open(RATCHET, encoding="utf-8") as handle:
            ceiling = json.load(handle)["open_fields_max"]
        open_fields = sorted(f for f, (kind, _by) in hr.ROOM_FIELD_ANSWERS.items() if kind == "open")
        self.assertLessEqual(len(open_fields), ceiling, "open hand room fields rose: %s" % open_fields)

    def test_receipt_rows_are_the_room_lines_carrying_the_field(self):
        layers = {"layout_hand.json": {"rooms": {"mume:a": {"elevation": 1.5, "note": "x"}, "mume:b": {"elevation": None},
                                                 "mume:c": "not a line"}},
                  "readings.json": {"rooms": {"mume:d": {"elevation": 0}}}}
        self.assertEqual(hr.room_field_rows(layers, "elevation"), {("layout_hand.json", "mume:a"), ("readings.json", "mume:d")})
        self.assertEqual(hr.room_field_rows(layers, "sky"), set())


if __name__ == "__main__":
    unittest.main()
