from __future__ import annotations

import json
import unittest
from pathlib import Path

from bake.edges import kit_face
from bake.room_rules import wall_kits
from bake.room_rules.room_facts import wear
from bake.room_rules.room_facts.people import People
from bake.side_pieces import side_kits
from tests.test_edges_doors import OPEN_PAIR, PAIR, emitted, piece, world
from tests.test_wall_wear import World
from tools.house_lab import edhil_ruins

MARKET = "elven_edhil_ruined"
HALL = "elven_edhil_hall_ruined"
BLIND = "elven_edhil_blind_ruined"
HAND_STATEMENTS = 39


class EdhilRuins(unittest.TestCase):
    def test_the_carved_ruins_keep_their_count(self):
        hand = Path(__file__).resolve().parents[1] / "data" / "overlays" / "layout_hand.json"
        rows = json.loads(hand.read_text(encoding="utf-8"))["rooms"].values()
        named = [kit for row in rows for kit in (row.get("wall_kit"), *(row.get("wall_kits_by_side") or {}).values())
                 if kit in (MARKET, HALL, BLIND)]
        self.assertGreaterEqual(len(named), HAND_STATEMENTS)
        for kit in (MARKET, HALL, BLIND):
            self.assertIn(kit, named)
            for state in ("", "ruined"):
                self.assertEqual(kit, wall_kits.renewed("worked", kit, "", {"state": state}, "elven")[0])
                self.assertEqual(kit, wall_kits.state_form(kit, state))

    def test_breached_and_ordinary_fronts_keep_the_same_clear_height(self):
        for kit, width in ((MARKET, 1.7), (HALL, 2.8)):
            with self.subTest(kit=kit):
                hand = {"2": {"wall_kits_by_side": {"west": kit}}}
                step = world(OPEN_PAIR, PAIR, hand=hand, terrain={"1": "CITY", "2": "INDOORS"})
                for room in OPEN_PAIR:
                    piece(step, room).update(space="space:city", frame="space:city")
                step.people = People({room: ["elven", "test"] for room in OPEN_PAIR})
                edge = emitted(step)["1:east|2:west"]
                self.assertEqual((edge["kit_a"]["face_kit"], edge["kit_b"]["face_kit"]), (kit, kit))
                door = kit_face.doorway(edge)
                self.assertTrue(door["file"].startswith("house_parts/"))
                self.assertEqual((door["opening"]["shape"], door["opening"]["height"], door["opening"]["width"]), ("arch", 3.6, width))

    def test_every_piece_of_the_three_edhil_kits_is_drawn_coursed(self):
        root = Path(__file__).resolve().parents[1]
        drawn = (root / "src" / "runtime" / "world" / "side_kit_draw.gd").read_text(encoding="utf-8")
        listed = drawn.split("static func _bay_detail(")[1].split("\nstatic func ")[0]
        kits = json.loads((root / "data" / "props" / "wall_kits.json").read_text(encoding="utf-8"))["kits"]
        for kit in (MARKET, HALL, BLIND):
            row = kits[kit]
            files = [*row["files"].values(), *(name for names in row.get("variants", {}).values() for name in names)]
            for file in files:
                if "/rivendell/" in file:
                    with self.subTest(kit=kit, file=file):
                        self.assertIn('"%s.glb"' % file.rsplit("/", 1)[1], listed)

    def test_the_gate_stands_flush_with_the_walls_beside_it(self):
        gate = "house_parts/rivendell/ruin-gate"
        for name in ("ruin-wall", "bay-plain"):
            with self.subTest(wall=name):
                wall = "house_parts/rivendell/" + name
                low, high = side_kits.across_box(wall)
                span = (high - low) * side_kits.module_depth(wall)
                scale = side_kits.doorway_fit(gate, span, span)[0]
                self.assertAlmostEqual(0.55 * side_kits.module_depth(wall), edhil_ruins.GATE_FACE * scale, delta=0.02)

    def test_a_ruin_hangs_its_leaf_weathered_and_a_whole_house_does_not(self):
        kits = json.loads(Path("data/props/wall_kits.json").read_text(encoding="utf-8"))["kits"]
        for kit in (MARKET, HALL, BLIND):
            finish = kits[kit]["own_leaf"]["finish"]
            self.assertEqual(len(finish), 3, kit)
            self.assertTrue(all(0.0 < channel < 1.0 for channel in finish), kit)
        self.assertNotIn("finish", kits["rivendell_house"]["own_leaf"])

    def test_solid_faces_keep_windows_out_without_changing_the_other_storey(self):
        hand = {"1": {"wall_kits_by_side": {"north": BLIND, "south": MARKET}}}
        patches = {**hand, "2": {"wall_kit": "cut_rock"}}
        step = World(patches, houses=[("1", "2")], hand=hand)

        def kit(room, side):
            return wear.of(step, room, step.resolve(room), "worked", side=side)["kit"]

        self.assertFalse(wall_kits.windowed(kit("1", "north")))
        self.assertTrue(wall_kits.windowed(kit("1", "south")))
        self.assertEqual(kit("2", "north"), "cut_rock")

    def test_surviving_and_cracked_bays_meet_without_glazed_windows(self):
        for kit in (MARKET, HALL, BLIND):
            row = wall_kits.row(kit)
            pieces = {row["files"][name] for name in ("wall", "wall_detail")}
            pieces.update(row.get("variants", {}).get("wall_detail", ()))
            with self.subTest(kit=kit):
                self.assertEqual({side_kits.bounds(wall_kits.kit_file(part))[:2] for part in pieces}, {(4.0, 4.15)})
                self.assertIn("../house_parts/rivendell/ruin-wall-broken", pieces)
                self.assertIn(wall_kits.row("rivendell_wall")["files"]["wall"], pieces)
                self.assertLessEqual(pieces & wall_kits.windows().keys(), {"../house_parts/rivendell/ruin-wall-window"})
