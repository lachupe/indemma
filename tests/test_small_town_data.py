from __future__ import annotations

import gzip
import json
import os
import unittest

from bake.inputs import hand_layers, ring_course
from bake.side_pieces import city_ring
from bake.sockets import socket_bed, socket_fit
from tools.house_lab import small_blocks, small_rings
from tools.house_lab.small_form import SHADOW, small_form

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KIT = os.path.join(ROOT, "data", "house_kit")
FORNOST = "space:fornost-erain"


def read(name):
    with open(os.path.join(KIT, name), encoding="utf-8") as handle:
        return json.load(handle)


def drawn(form):
    return sorted(json.dumps([form["paints"][face[0]], face[1:]]) for face in form["faces"]), sorted(map(json.dumps, form["panes"]))


def corners(form):
    return [(face[i], face[i + 1], face[i + 2]) for face in form["faces"] for i in range(1, len(face), 3)]


class SmallTownDataTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.bree = read("bree_crowns.json")
        cls.plots = read("small_plots.json")["designs"]
        with gzip.open(os.path.join(ROOT, "data", "world", "edges.json.gz"), "rt", encoding="utf-8") as handle:
            cls.table = json.load(handle)
        cls.rows = cls.table["frames"][FORNOST]["rooms"]

    def test_the_crown_file_names_its_space(self):
        self.assertEqual(self.bree["space"], "space:bree")

    def test_every_bree_crown_has_a_small_form_of_its_own_rows(self):
        for anchor, crown in self.bree["crowns"].items():
            self.assertTrue(crown["small"]["faces"], anchor)
            self.assertEqual(drawn(crown["small"]), drawn(small_form(small_blocks.rows_of(crown), small_blocks.rects_of(crown))),
                             f"{anchor}: older than its rows, run python3 -m tools.house_lab.bree_crowns")

    def test_the_index_of_drawn_designs_is_the_designs_with_faces(self):
        self.assertEqual(read("small_designs.json")["designs"], sorted(name for name, form in self.plots.items() if form["faces"]),
                         "run python3 -m tools.house_lab.small_blocks")

    def test_every_small_house_has_something_dark_behind_its_roof_and_corners(self):
        forms = [crown["small"] for crown in self.bree["crowns"].values()] + list(self.plots.values())
        for form in forms:
            self.assertIn(list(SHADOW), form["paints"])
            self.assertTrue(any(form["paints"][face[0]] == list(SHADOW) for face in form["faces"]))

    def test_every_plot_design_has_a_small_form_of_its_own_rows_in_its_own_file(self):
        designs = small_blocks.plot_designs()
        self.assertEqual(sorted(self.plots), sorted(designs), "run python3 -m tools.house_lab.small_blocks")
        for name, design in designs.items():
            self.assertNotIn("small", design, name)
            self.assertEqual(drawn(self.plots[name]), drawn(small_form(small_blocks.rows_of(design), small_blocks.rects_of(design))),
                             f"{name}: run python3 -m tools.house_lab.small_blocks")

    def test_the_rings_are_what_the_hand_course_and_the_edges_say(self):
        self.assertEqual(small_rings.build(), read("small_rings.json"), "run python3 -m tools.house_lab.small_rings")

    def test_every_ring_gate_stands_on_a_wall_run_and_its_room_in_the_town(self):
        for space, ring in read("small_rings.json")["rings"].items():
            frame = self.table["frames"][space]["rooms"]
            for gate in ring["gates"]:
                self.assertIn(gate["room"], frame, space)
                self.assertEqual(gate["to"] in frame, gate["inside"], space)
                on = any(self.on_segment(gate["at"], a, b) for run in ring["runs"] for a, b in zip(run["points"], run["points"][1:], strict=False))
                self.assertTrue(on, f"{space} {gate['room']}")

    @staticmethod
    def on_segment(point, a, b):
        low = [min(a[i], b[i]) - 0.01 for i in (0, 1)]
        high = [max(a[i], b[i]) + 0.01 for i in (0, 1)]
        return all(low[i] <= point[i] <= high[i] for i in (0, 1))

    def test_a_ring_has_runs_with_points_and_every_run_a_kind_the_kit_knows(self):
        for space, ring in read("small_rings.json")["rings"].items():
            self.assertTrue(ring["runs"], space)
            for run in ring["runs"]:
                self.assertIn(run["kind"], small_rings.KINDS, space)
                self.assertGreaterEqual(len(run["points"]), 2, space)

    def test_no_shipped_ring_has_a_gate_on_a_covered_face(self):
        by_key = {edge["key"]: edge for edge in self.table["edges"]}
        checked = 0
        for space, ring in read("small_rings.json")["rings"].items():
            for gate in ring["gates"]:
                edge = next((each for each in by_key.values() if {end.partition(":")[0] for end in each["key"].split("|")} == {gate["room"], gate["to"]}
                             and each["key"].startswith((gate["room"] + ":", gate["to"] + ":"))), None)
                self.assertIsNotNone(edge, f"{space} {gate['room']}")
                self.assertFalse(small_rings.covered_face(edge, gate["to"]), f"{space}: the gate {gate['room']} to {gate['to']} stands on a covered face")
                self.assertTrue(gate["leaf_paint"], space)
                checked += 1
        self.assertGreater(checked, 0)

    def test_a_way_covered_on_a_face_in_the_town_is_listed_and_a_clear_one_is_not(self):
        frame = {"1": [0, 0, 1, 1], "2": [1, 0, 1, 1], "3": [2, 0, 1, 1]}
        table = [
            {"key": "1:east|2:west", "discovery": {"secret": True, "covered_a": True, "covered_b": False}},
            {"key": "2:east|3:west", "discovery": {"secret": True, "covered_a": False, "covered_b": False}},
            {"key": "3:east|9:west", "discovery": {"secret": True, "covered_a": True, "covered_b": True}},
        ]
        self.assertEqual(small_rings.covered_ways(frame, table), [["1", "2"]])

    def made_up_gate(self, discovery, **more):
        course = ring_course.read(small_rings.OVERLAYS)[FORNOST][0]
        rows = self.rows
        edge = {"key": "116913:east|900001:west", "kind": "drawn", "discovery": discovery, **more}
        held = {("116913", "east"): [edge]}
        return small_rings.gates_of(course, {"116913": rows["116913"]}, held)

    def test_a_hidden_gate_its_outside_face_describes_is_drawn(self):
        gates = self.made_up_gate({"hidden": True, "secret": True, "secret_a": True, "secret_b": True, "covered_a": False, "covered_b": False})
        self.assertEqual([(gate["room"], gate["to"]) for gate in gates], [("116913", "900001")])

    def test_a_gate_covered_on_the_face_seen_from_outside_is_a_closed_wall(self):
        gates = self.made_up_gate({"hidden": True, "secret": True, "secret_a": False, "secret_b": True, "covered_a": False, "covered_b": True})
        self.assertEqual(gates, [])

    def test_a_gate_covered_only_on_its_inner_face_is_drawn(self):
        gates = self.made_up_gate({"hidden": True, "secret": True, "covered_a": True, "covered_b": False})
        self.assertEqual(len(gates), 1)

    def test_a_gate_with_a_shut_door_and_a_leaf_to_draw_carries_its_leaf(self):
        plain = {"hidden": False, "secret": False}
        gates = self.made_up_gate(plain, closure_a={"door": True}, closure_b={"door": True}, door={"leaf": "iron_gate"})
        self.assertEqual([gate["leaf"] for gate in gates], ["iron_gate"])

    def test_a_door_no_leaf_can_be_drawn_for_is_a_closed_wall_with_no_gap(self):
        plain = {"hidden": False, "secret": False}
        self.assertEqual(self.made_up_gate(plain, closure_a={"door": True}, closure_b={"door": False}, door={"leaf": "none"}), [])
        self.assertEqual(self.made_up_gate(plain, closure_a={"door": True}, door={}), [])

    def test_a_way_with_no_door_is_an_open_gap(self):
        gates = self.made_up_gate({"hidden": False, "secret": False}, closure_a={"door": False}, closure_b={"door": False}, door={})
        self.assertEqual([gate["leaf"] for gate in gates], [""])

    def test_a_plain_open_way_is_drawn(self):
        self.assertEqual(len(self.made_up_gate({"hidden": False, "secret": False})), 1)

    def walled_row(self):
        return next(row for row in hand_layers.gems() if row["id"] == "gem.bree")

    def test_the_walled_settlement_row_is_read_and_gets_its_lines_thickness_and_gate(self):
        row = self.walled_row()
        self.assertEqual(hand_layers.gem_fault(row), "")
        self.assertEqual(hand_layers.settlement_fault(dict(row, settlement=True)), "")
        placed = dict(row, centre=[213, -78], half=[7.5, 7.5], turn=0.0, scale=1.0)
        line = socket_fit.hedge_line(placed)
        self.assertEqual(sorted(line["lines"]), ["east", "north", "south", "west"])
        self.assertGreater(line["thick"], 0.0)
        gates = socket_bed.gates_of(dict(row, turn=0.0, size=(15.0, 15.0), scale=1.0), {"117097": {"cx": 212, "cy": -78}, "117063": {"cx": 214, "cy": -78}}, (213, -78), ["117097", "117063"])
        self.assertEqual([(gate["side"], gate["room"]) for gate in gates], [("west", "117097"), ("east", "117063")])

    def test_only_a_course_kind_lays_a_baked_ring_so_a_wall_row_lays_none_and_a_hedge_still_does(self):
        bree = self.walled_row()
        placed = dict(bree, centre=[213, -78], half=[7.5, 7.5], turn=0.0, scale=1.0, laid=True, drawn=True, carrier="1")
        self.assertEqual(city_ring.gem_rings([dict(placed, enclosure=dict(bree["enclosure"], kind="wall"))]), [])
        self.assertEqual(bree["enclosure"]["kind"], "hedge")
        self.assertEqual(city_ring.gem_rings([placed]), [placed])

    def test_a_composed_gem_without_parts_or_kit_is_still_refused_unless_it_is_a_settlement(self):
        row = dict(self.walled_row())
        row.pop("piece", None)
        row.pop("parts", None)
        row.pop("kit", None)
        row["model"] = "composed:bree"
        row["settlement"] = False
        self.assertEqual(hand_layers.gem_fault(row), "a composed gem names its parts or a kit")
        row["settlement"] = True
        self.assertEqual(hand_layers.gem_fault(row), "")

    def test_bree_small_models_match_current_town_inputs(self):
        from pathlib import Path
        from tools.house_lab import bree_small
        out = Path(__file__).resolve().parents[1] / "assets/house_parts/small_towns"
        self.assertEqual(bree_small.check_existing(out, "bree_a", 1.0), 0)
        self.assertEqual(bree_small.check_existing(out, "bree_b", 1.5), 0)


if __name__ == "__main__":
    unittest.main()
