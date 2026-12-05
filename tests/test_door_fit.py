"""FIX.922 (MAPEDIT.1358): a door's leaf fits the opening its side cuts (tools/door_fit.py). Made rows hold the rule; the shipped rows stay under
tests/door_fit_ratchet.json (only falls)."""
import glob
import gzip
import json
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from tools import door_fit  # noqa: E402
from tools import doorway_openings  # noqa: E402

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


class ModelSeat(unittest.TestCase):
    """Slice 5, A1 (Fable, 2026-12-05): a way whose seat a model holds is drawn by that model; WayObject draws no leaf there (the contract:
    set_walls() gives the row the model's drawer), and the report names it "model-drawn"."""

    def test_a_way_whose_seat_a_model_holds_has_no_way_object_leaf(self):
        from bake import way_records
        key = "1:west|2:east"
        row = {"key": key, "drawer": "way_object", "by": {"drawer": "WayObject"}, "kind": "door",
               "leaf": {"kind": "field_gate", "hinge": "a", "size": [1.2, 2.2]},
               "faces": {"a": {"room": "1", "window": {"width": 1.2, "height": 2.2}}, "b": {"room": "2", "window": {"width": 1.2, "height": 2.2}}}}
        doc = {"sides": {"rows": {key: row}}}
        way_records.set_walls(doc, {key: {"faces": {"a": {"wall": "model:space:hut", "depth": 0.6}, "b": {"wall": "none", "depth": 0.0}},
                                          "hinge": "a"}})
        self.assertEqual(row["drawer"], "model:space:hut")
        self.assertFalse(door_fit.leaf_row(row), "WayObject draws no leaf in a model's way")
        self.assertEqual(door_fit.misfits({key: row}, {}), {})
        self.assertEqual(door_fit.report({key: row}, {}), {key: door_fit.MODEL_DRAWN})

    def test_a_seat_in_a_wall_keeps_way_object(self):
        from bake import way_records
        key = "1:west|2:east"
        row = {"key": key, "drawer": "way_object", "kind": "door", "leaf": {"kind": "plank", "hinge": "a", "size": [1.2, 2.2]},
               "faces": {"a": {"room": "1"}, "b": {"room": "2"}}}
        way_records.set_walls({"sides": {"rows": {key: row}}}, {key: {"faces": {"a": {"wall": "kit", "depth": 0.6},
                                                                                "b": {"wall": "model:space:hut", "depth": 0.6}}, "hinge": "a"}})
        self.assertEqual(row["drawer"], "way_object")


class NoLeafInNothing(unittest.TestCase):
    """Slice 5, B (Fable, 2026-12-05: "no leaf in nothing; the line's owner lays the seat course")."""

    class P:
        def __init__(self, h):
            self.h = h

    def test_a_course_rings_gate_cuts_the_gap_as_tall_as_its_course(self):
        from bake import city_ring
        self.assertEqual(city_ring.course_cut([self.P(1.1), self.P(1.6)], 2.6), {"width": 2.6, "height": 1.6, "shape": "open"})
        self.assertIsNone(city_ring.course_cut([], 2.6), "nothing stood: no seat, no opening (the way stays unowned, never a leaf in nothing)")

    def test_a_doors_way_is_never_the_interfaces(self):
        from unittest import mock
        from bake import side_city
        edges = [{"key": "1:east|2:west", "exit_a": True, "door": {"leaf": "thicket"}}, {"key": "3:east|4:west", "exit_a": True}]
        with mock.patch.object(side_city, "near_keys", return_value={"1:east|2:west", "3:east|4:west"}), \
                mock.patch.object(side_city, "city_keys", return_value=set()):
            self.assertEqual(side_city.interface_keys({"rooms": {}}, edges), {"3:east|4:west"})


class Cut(unittest.TestCase):
    """Slice 2: a way with no doorway piece: its opening is the cut the side stage made (side_pieces.cut_of()), written into the row once
    (way_records.set_walls()); the window and the leaf follow it. No entrance row: no cut, the folk's door stays."""

    class P:
        def __init__(self, h, role="core"):
            self.h, self.role = h, role

    ROW = {"key": "1:east|2:west", "faces": {"a": {"room": "1", "dir": "east", "window": {"width": 1.2, "height": 2.2}},
                                             "b": {"room": "2", "dir": "west", "window": {"width": 1.2, "height": 2.2}}},
           "leaf": {"kind": "thicket", "size": [1.2, 2.2]}, "drawer": "way_object"}

    def test_a_frame_that_sets_a_height_is_the_cut(self):
        from bake import side_pieces as sp
        ent = {self.ROW["key"]: [0.0, 1.2, "gate", "", {"frame": "posts_lintel", "opening": [1.2, 2.4]}]}
        self.assertEqual(sp.cut_of(self.ROW, ent, {}, 0.6), {"width": 1.2, "height": 2.4, "shape": "square", "depth": 0.6})

    def test_a_gap_with_no_top_is_as_tall_as_what_stands_beside_it(self):
        from bake import side_pieces as sp
        ent = {self.ROW["key"]: [0.0, 4.0, "doorway", "", {"frame": "none"}]}
        pieces = {self.ROW["key"]: [self.P(4.15), self.P(3.9), self.P(9.0, role=sorted(sp.CLOSING_OFF)[0])]}
        self.assertEqual(sp.cut_of(self.ROW, ent, pieces, 0.6), {"width": 4.0, "height": 4.15, "shape": "open", "depth": 0.6})

    def test_no_entrance_row_no_cut(self):
        from bake import side_pieces as sp
        self.assertIsNone(sp.cut_of(self.ROW, {}, {}, 0.6))
        self.assertIsNone(sp.cut_of(self.ROW, {self.ROW["key"]: [0.0, 1.2, "model", "", {}]}, {}, 0.6))

    def test_a_ring_gate_is_the_cut_of_a_way_the_stage_handed_to_the_ring(self):
        """Slice 5: a town ring's gate (no entrance row of the side stage's) cuts the opening: the gap between its flanks, as tall as the
        flank module, open to the top (city_ring.gate_cut()); the face's own key finds it too (a way split between two frames)."""
        from bake import city_ring, side_pieces as sp
        cut = city_ring.gate_cut({"ruined": False}, city_ring.STONE, 3.4, 1.0)
        self.assertEqual(cut, {"width": 3.4, "height": city_ring.MODULE[city_ring.STONE][2], "shape": "open"})
        self.assertEqual(city_ring.gate_cut({"ruined": True}, city_ring.STONE, 3.4, 1.0)["height"], city_ring.MODULE["ruin"][2])
        self.assertEqual(sp.cut_of(self.ROW, {}, {}, 0.6, {"1:east|": cut}), dict(cut, depth=0.6))
        self.assertEqual(sp.cut_of(self.ROW, {}, {}, 0.6, {self.ROW["key"]: cut}), dict(cut, depth=0.6))
        self.assertIsNone(sp.cut_of(self.ROW, {}, {}, 0.6, {}))

    def test_set_walls_writes_the_cut_once_and_the_leaf_fits_it(self):
        import copy
        from bake import way_records
        doc = {"sides": {"rows": {self.ROW["key"]: copy.deepcopy(self.ROW)}}}
        cut = {"width": 4.0, "height": 4.15, "shape": "open", "depth": 0.6}
        way_records.set_walls(doc, {self.ROW["key"]: {"faces": {"a": {"wall": "kit", "depth": 0.6}}, "hinge": "a", "opening": cut}})
        row = doc["sides"]["rows"][self.ROW["key"]]
        self.assertEqual((row["opening"], row["leaf"]["size"], row["faces"]["b"]["window"]["width"]), (cut, [4.0, 4.15], 4.0))
        self.assertEqual(door_fit.misfit(row, {}), "")
        with self.assertRaises(ValueError):
            way_records.set_walls(doc, {self.ROW["key"]: {"faces": {}, "hinge": None, "opening": dict(cut, shape="round")}})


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
        drawn = [k for k, why in door_fit.report(rows, by_key).items() if why == door_fit.MODEL_DRAWN]
        self.assertLessEqual(len(found), most, "%s; model-drawn (no leaf of WayObject's): %d" % (sorted(found.items())[:10], len(drawn)))



class Table(unittest.TestCase):
    """FIX.922 review F2: data/doorway_openings.json is what the doorway models measure (tools/doorway_openings.py --check, run here): a
    re-exported or refitted gate model (fit_box.py, widen_opening.py) with the table left stale would size every leaf in it wrong."""

    def test_the_table_is_what_the_models_measure(self):
        if not glob.glob(os.path.join(ROOT, "assets", "wallkits", "*", "gate*.glb")):
            self.skipTest("no assets/ here (the store's models are not installed): the table cannot be measured")
        with open(os.path.join(ROOT, doorway_openings.OUT)) as handle:
            kept = json.load(handle)["openings"]
        made = doorway_openings.table(ROOT)
        wrong = {k: (kept.get(k), made.get(k)) for k in sorted(set(kept) | set(made)) if kept.get(k) != made.get(k)}
        self.assertEqual(wrong, {}, "the table differs from the models (table, model): run tools/doorway_openings.py")


if __name__ == "__main__":
    unittest.main()
