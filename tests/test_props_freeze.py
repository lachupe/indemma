"""tools/props_freeze.py (ADR 0210 step 3): a drawn hand line becomes one exact line per copy in the exact line's fields, a
line drawn nowhere goes to the curator list, and the ids follow MapOverlay.listed_items()."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tools"))
import props_freeze as pf  # noqa: E402


class PropsFreezeTest(unittest.TestCase):
    def test_ids_count_each_prop(self):
        self.assertEqual(pf.hand_ids(["bed", {"prop": "bed"}, {"prop": "shelf:trollish"}]),
                         ["hand:bed#0", "hand:bed#1", "hand:shelf:trollish#0"])

    def test_wall_and_floor_copies(self):
        readings = {"rooms": {"mume:1": {"hand": [{"prop": "torch", "n": 2, "evidence": "words"}, {"prop": "bed", "evidence": "e"}]}}}
        dump = {"schema": 2, "rooms": {"mume:1": [
            {"id": "hand:torch#0", "drawn": [
                {"pieces": ["torch_a"], "at": [2.0, 7.0], "up": 1.5, "bearing": 180.0, "height": 0.6,
                 "wall": {"side": "north", "along": 0.625, "off": 1.0}},
                {"pieces": ["torch_a"], "at": [7.2, 0.0], "up": 1.5, "bearing": 270.0, "height": 0.6,
                 "wall": {"side": "east", "along": 0.5, "off": 0.8}},
                {"pieces": ["torch_a"], "at": [0.0, 3.0], "up": 1.5, "bearing": 180.0, "height": 0.6,
                 "wall": {"side": "north", "along": 0.5, "off": 5.0}}]},
            {"id": "hand:bed#0", "drawn": [], "why_not": "no free place in the room"}]}}
        out = pf.freeze(dump, readings)["mume:1"]
        self.assertEqual(out["lines"], 2)
        self.assertEqual(len(out["exact"]), 3)
        self.assertEqual(out["exact"][2]["anchor"], "floor")      # 5 m in from its side line: on the floor
        first = out["exact"][0]
        self.assertEqual((first["anchor"], first["side"], first["facing"], first["tint"]), ("wall", "north", 0.0, "none"))
        self.assertTrue(first["evidence"].endswith("was: words"))
        self.assertNotIn("n", first)
        self.assertEqual(first["pieces"], ["torch_a"])
        self.assertEqual(out["curator"][0]["why_not"], "no free place in the room")

    def test_floor_line_keeps_bearing(self):
        line, note = pf.exact_lines({"prop": "table", "tint": "#aa0000"},
                                    {"drawn": [{"pieces": ["t"], "at": [1.0, -2.0], "up": 0.0, "bearing": 90.0, "height": 0.8, "wall": {"side": "east", "along": 0.4, "off": 7.0}}]})
        self.assertIsNone(note)
        self.assertEqual((line[0]["anchor"], line[0]["at"], line[0]["facing"], line[0]["tint"]), ("floor", [1.0, -2.0], 90.0, "#aa0000"))


if __name__ == "__main__":
    unittest.main()
