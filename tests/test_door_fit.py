"""FIX.922 (MAPEDIT.1358): a door's leaf fits the opening its side cuts (bake/door_fit.py). Made rows hold the rule; the shipped rows stay under
tests/door_fit_ratchet.json (only falls)."""
import gzip
import json
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake import door_fit  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def made(kind="kit", size=(2.7, 3.4), shape="arch", model=False, piece=True):
    opening = {"width": 2.7, "height": 3.4, "shape": shape}
    row = {"drawer": "way_object", "leaf": {"kind": kind, "size": list(size), "hinge": "a",
                                            "per_face": {"a": {"model": {"file": "x"}} if model else {}}}}
    edge = {"doorway": {"piece": "gate", "file": "dungeonkit/gate", **({"opening": opening} if piece else {})}} if piece \
        else {"doorway": {"piece": "", "file": ""}}
    return row, edge


class Rule(unittest.TestCase):
    def test_a_leaf_as_large_as_its_opening_fits(self):
        for kind in ("kit", "plank", "pair", "timber_gate", "boulder", "slab"):
            self.assertEqual(door_fit.misfit(*made(kind)), "", kind)

    def test_a_folk_sized_leaf_in_a_wide_arch_does_not(self):
        why = door_fit.misfit(*made("kit", (1.3, 2.5)))
        self.assertIn("width", why)
        self.assertIn("height", why)

    def test_within_the_tolerance_fits(self):
        self.assertEqual(door_fit.misfit(*made("kit", (2.7 + door_fit.TOLERANCE * 0.5, 3.4 - door_fit.TOLERANCE * 0.5))), "")

    def test_the_plain_arched_leaf_does_not_fit_a_square_opening_its_kits_own_and_a_board_do(self):
        self.assertIn("arched", door_fit.misfit(*made("kit", shape="square")))
        self.assertEqual(door_fit.misfit(*made("kit", shape="square", model=True)), "")
        self.assertEqual(door_fit.misfit(*made("plank", shape="square")), "")

    def test_a_way_with_no_opening_on_its_record_is_unowned(self):
        self.assertEqual(door_fit.misfit(*made(piece=False)), "unowned")

    def test_only_drawn_leaves_count(self):
        row, edge = made("kit", (1.0, 1.0))
        rows = {"k": row, "none": dict(row, leaf={"kind": "none"}), "model": dict(row, drawer="model:space:x")}
        self.assertEqual(list(door_fit.misfits(rows, {k: edge for k in rows})), ["k"])


class Ratchet(unittest.TestCase):
    """The shipped rows (data/world): leaves that do not fit their opening stay under tests/door_fit_ratchet.json `most.misfits`."""

    def test_misfit_leaves_stay_under_the_ceiling(self):
        ways, edges = (os.path.join(ROOT, "data", "world", name) for name in ("ways.json.gz", "edges.json.gz"))
        if not (os.path.exists(ways) and os.path.exists(edges)):
            self.skipTest("no world")
        with gzip.open(ways, "rt", encoding="utf-8") as handle:
            rows = (json.load(handle).get("sides") or {}).get("rows") or {}
        with gzip.open(edges, "rt", encoding="utf-8") as handle:
            by_key = {e["key"]: e for e in json.load(handle).get("edges", [])}
        with open(os.path.join(ROOT, "tests", "door_fit_ratchet.json")) as handle:
            most = json.load(handle)["most"]["misfits"]
        found = door_fit.misfits(rows, by_key)
        self.assertLessEqual(len(found), most, sorted(found.items())[:10])


if __name__ == "__main__":
    unittest.main()
