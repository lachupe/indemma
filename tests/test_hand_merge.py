"""tools/hand_merge.py: two branches that each add hand entries merge with both sides kept and their text as written;
the same entry changed differently on both sides refuses."""
import json
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tools"))
import hand_merge  # noqa: E402

BASE = """{
\t"schema": 1,
\t"statements": [
\t\t{
\t\t\t"id": "HS.1",
\t\t\t"rooms": ["1", "2"],
\t\t\t"by_at_least": 2.0
\t\t}
\t]
}
"""


def add(text, entry):
    return text.replace("\n\t]\n", ",\n\t\t" + entry + "\n\t]\n")


class HandMerge(unittest.TestCase):
    def test_both_sides_additions_kept_in_their_own_text(self):
        ours = add(BASE, '{"id": "HS.2", "rooms": ["3", "4"]}')
        theirs = add(BASE, '{"id": "HS.3", "rooms": ["5", "6"]}')
        out = hand_merge.merge_text(BASE, ours, theirs)
        self.assertEqual([s["id"] for s in json.loads(out)["statements"]], ["HS.1", "HS.2", "HS.3"])
        self.assertIn('{"id": "HS.3", "rooms": ["5", "6"]}', out)
        self.assertTrue(out.startswith(ours[:ours.index("HS.2")]))

    def test_one_sided_change_and_removal_taken(self):
        ours = BASE.replace("2.0", "3.0")
        theirs = add(BASE, '{"id": "HS.2", "rooms": ["3", "4"]}')
        out = json.loads(hand_merge.merge_text(BASE, ours, theirs))
        self.assertEqual(out["statements"][0]["by_at_least"], 3.0)
        self.assertEqual(len(out["statements"]), 2)

    def test_same_entry_changed_differently_refuses(self):
        with self.assertRaises(hand_merge.Refused):
            hand_merge.merge_text(BASE, BASE.replace("2.0", "3.0"), BASE.replace("2.0", "4.0"))

    def test_keyed_object_entries_merge(self):
        base = '{\n\t"rooms": {\n\t\t"a": {"x": 1}\n\t}\n}\n'
        ours = base.replace('{"x": 1}', '{"x": 1},\n\t\t"b": {"x": 2}')
        theirs = base.replace('{"x": 1}', '{"x": 1},\n\t\t"c": {"x": 3}')
        self.assertEqual(sorted(json.loads(hand_merge.merge_text(base, ours, theirs))["rooms"]), ["a", "b", "c"])


if __name__ == "__main__":
    unittest.main()
