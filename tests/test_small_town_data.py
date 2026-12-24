from __future__ import annotations

import gzip
import json
import os
import unittest

from bake.inputs import hand_layers
from bake.side_pieces import city_ring
from bake.sockets import socket_bed, socket_fit
from tools.house_lab import parts as P
from tools.house_lab import small_blocks, small_rings
from tools.house_lab.small_form import SHADOW, small_form

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KIT = os.path.join(ROOT, "data", "house_kit")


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
        cls.fornost = read("fornost_crowns.json")
        with gzip.open(os.path.join(ROOT, "data", "world", "edges.json.gz"), "rt", encoding="utf-8") as handle:
            cls.table = json.load(handle)
        cls.rows = cls.table["frames"][small_blocks.FORNOST]["rooms"]

    def test_a_crown_file_names_its_space(self):
        self.assertEqual(self.fornost["space"], small_blocks.FORNOST)

    def test_every_fornost_crown_has_a_small_form_of_its_own_rows(self):
        for anchor, crown in self.fornost["crowns"].items():
            self.assertTrue(crown["small"]["faces"], anchor)
            self.assertEqual(drawn(crown["small"]), drawn(small_form(small_blocks.rows_of(crown, float(P.LEVEL)), small_blocks.rects_of(crown, self.rows))),
                             f"{anchor}: older than its rows, run python3 -m tools.house_lab.small_blocks")

    def test_every_small_house_has_something_dark_behind_its_roof_and_corners(self):
        forms = [crown["small"] for crown in self.fornost["crowns"].values()] + [design["small"] for design in small_blocks.plot_designs().values()]
        for form in forms:
            self.assertIn(list(SHADOW), form["paints"])
            self.assertTrue(any(form["paints"][face[0]] == list(SHADOW) for face in form["faces"]))

    def test_the_corner_stones_of_a_stone_house_are_drawn(self):
        quoined = [c for c in self.fornost["crowns"].values() if any(p["part"] == "quoin" for p in c["placements"])]
        self.assertTrue(quoined)
        for crown in quoined:
            reach = max(abs(x) for x, _, _ in corners(crown["small"]))
            self.assertGreater(reach, 7.9)

    def test_every_roofed_part_room_no_house_owns_stands_as_a_block(self):
        owned = {room for crown in self.fornost["crowns"].values() for room in crown["rooms"]} | {room for plot in self.table["plots"] for room in plot["rooms"]}
        expected = small_blocks.massing(self.rows, owned)
        self.assertEqual(read("small_massing.json")["spaces"][small_blocks.FORNOST], expected, "run python3 -m tools.house_lab.small_blocks")
        self.assertTrue(expected)
        for room in expected:
            self.assertLess(min(self.rows[room][2:4]), 1.0)

    def test_a_crown_has_an_offset_for_each_room(self):
        for anchor, crown in self.fornost["crowns"].items():
            self.assertEqual(crown["offsets"], small_blocks.offsets_of(crown["rooms"], self.rows), anchor)
            self.assertEqual(crown["offsets"][0], [0.0, 0.0], anchor)

    def test_a_small_house_stands_on_its_floor_over_its_rooms(self):
        for anchor, crown in self.fornost["crowns"].items():
            seen = corners(crown["small"])
            low = [min(dx * 16 - self.rows[room][2] * 8 for (dx, _), room in zip(crown["offsets"], crown["rooms"], strict=True)),
                   min(-dy * 16 - self.rows[room][3] * 8 for (_, dy), room in zip(crown["offsets"], crown["rooms"], strict=True))]
            high = [max(dx * 16 + self.rows[room][2] * 8 for (dx, _), room in zip(crown["offsets"], crown["rooms"], strict=True)),
                    max(-dy * 16 + self.rows[room][3] * 8 for (_, dy), room in zip(crown["offsets"], crown["rooms"], strict=True))]
            self.assertGreaterEqual(min(x for x, _, _ in seen), low[0] - 1.5, anchor)
            self.assertLessEqual(max(x for x, _, _ in seen), high[0] + 1.5, anchor)
            self.assertGreaterEqual(min(z for _, _, z in seen), low[1] - 1.5, anchor)
            self.assertLessEqual(max(z for _, _, z in seen), high[1] + 1.5, anchor)
            self.assertGreaterEqual(min(y for _, y, _ in seen), -1.0, anchor)

    def test_every_plot_design_has_a_small_form_of_its_own_rows(self):
        for path, design in small_blocks.plot_designs().items():
            self.assertEqual(drawn(design["small"]), drawn(small_form(small_blocks.rows_of(design), small_blocks.rects_of(design))), f"{path.name}: run python3 -m tools.house_lab.small_blocks")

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

    def test_a_walled_settlement_has_a_main_gate_and_towers(self):
        ring = read("small_rings.json")["rings"][small_blocks.FORNOST]
        self.assertTrue(any(gate["to"] == "3373" for gate in ring["gates"]))
        self.assertGreaterEqual(len(ring["towers"]), 2)
        self.assertTrue(all(run["points"] for run in ring["runs"]))

    def test_bree_stands_its_east_stone_and_west_timber_by_the_same_rule(self):
        ring = read("small_rings.json")["rings"]["space:bree"]
        self.assertEqual(sorted(run["kind"] for run in ring["runs"]), ["palisade", "stone"])
        self.assertEqual(sorted(gate["room"] for gate in ring["gates"]), ["117094", "120219"])
        self.assertTrue(all(gate["inside"] for gate in ring["gates"]))

    def walled_row(self):
        return next(row for row in hand_layers.gems() if row["id"] == "gem.fornost-town")

    def test_the_walled_settlement_row_is_read_and_gets_its_lines_thickness_and_gate(self):
        row = self.walled_row()
        self.assertEqual(hand_layers.gem_fault(row), "")
        self.assertEqual(hand_layers.settlement_fault(row), "")
        placed = dict(row, centre=[218, -28], half=[7.5, 7.5], turn=0.0, scale=1.0)
        line = socket_fit.hedge_line(placed)
        self.assertEqual(sorted(line["lines"]), ["east", "north", "south", "west"])
        self.assertGreater(line["thick"], 0.0)
        gates = socket_bed.gates_of(dict(row, turn=0.0, size=(15.0, 15.0), scale=1.0), {"3373": {"cx": 218, "cy": -29.5}}, (218, -28), ["3373"])
        self.assertEqual([(gate["side"], gate["room"]) for gate in gates], [("south", "3373")])

    def test_only_a_course_kind_lays_a_baked_ring_so_the_wall_row_lays_none_and_bree_still_does(self):
        row = self.walled_row()
        placed = dict(row, centre=[218, -28], half=[7.5, 7.5], turn=0.0, scale=1.0, laid=True, drawn=True, carrier="1")
        self.assertEqual(city_ring.gem_rings([placed]), [])
        bree = next(each for each in hand_layers.gems() if each["id"] == "gem.bree")
        self.assertEqual(bree["enclosure"]["kind"], "hedge")
        self.assertEqual(city_ring.gem_rings([dict(placed, enclosure=bree["enclosure"])]), [dict(placed, enclosure=bree["enclosure"])])

    def test_a_composed_gem_without_parts_or_kit_is_still_refused_unless_it_is_a_settlement(self):
        row = dict(self.walled_row())
        row["settlement"] = False
        self.assertEqual(hand_layers.gem_fault(row), "a composed gem names its parts or a kit")


if __name__ == "__main__":
    unittest.main()
