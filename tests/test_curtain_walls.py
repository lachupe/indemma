"""A gem's curtain walls from a wall kit (bake/sockets/curtain_walls.py): rules any footprint satisfies. Made-up pieces, no map.

    python3 -m unittest tests.test_curtain_walls
"""
import math
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.sockets import curtain_walls as cw  # noqa: E402
from bake.inputs import curtain_spec  # noqa: E402
from bake.inputs import hand_layers  # noqa: E402

RECORDS = {"urgent_town_wall_stone_module": {"width": 4.0, "depth": 1.0, "height": 6.0},
           "urgent_town_wall_corner_tower": {"width": 8.0, "depth": 8.0, "height": 9.0},
           "icons_old_castle_gatehouse": {"width": 10.0, "depth": 8.0, "height": 9.0},
           "castle_wall_stair_grey": {"width": 10.0, "depth": 4.0, "height": 9.0},
           "desolation_models_ruin_wall_mannish_run": {"width": 4.0, "depth": 1.0, "height": 4.2},
           "p1_wall_ashlar_straight": {"width": 4.0, "depth": 1.2, "height": 4.5},
           "p1_wall_ashlar_corner": {"width": 4.0, "depth": 4.0, "height": 4.5},
           "p1_tower_intact": {"width": 5.0, "depth": 5.0, "height": 14.0},
           "p1_gate_arch": {"width": 7.0, "depth": 2.0, "height": 6.5},
           "opening_door_leaf_studded_gate": {"width": 1.8, "depth": 0.3, "height": 3.2},
           "desolation_models_ruin_wall_numenorean_run": {"width": 4.0, "depth": 1.0, "height": 4.2},
           "mapedit_models_numenorean_wall_ruined_run": {"width": 4.0, "depth": 1.0, "height": 2.3}}
GEM = {"size": [40.0, 60.0], "doors": [{"bearing": 90.0, "at": 2.0, "width": 4.0}]}


def lay(spec, gem=GEM, ident="gem.t"):
    return cw.parts({"id": ident, "curtain": spec}, gem, RECORDS)


def walls(parts, piece="urgent_town_wall_stone_module"):
    return [p for p in parts if p["piece"] == piece]


class Curtain(unittest.TestCase):
    def test_no_curtain_no_parts(self):
        self.assertEqual(cw.parts({"id": "gem.t"}, GEM, RECORDS), [])
        self.assertEqual(lay({"kit": "no-such-kit"}), [], "a faulty curtain lays nothing")

    def test_every_wall_stands_on_its_edge_facing_out(self):
        parts = lay({"kit": "grey-castle", "height": 6})
        self.assertTrue(walls(parts))
        for p in walls(parts):
            x, y = p["at"]
            side = {0.0: "north", 90.0: "west", 180.0: "south", 270.0: "east"}[p["turn"]]
            edge = {"north": 30 - 0.5, "south": -(30 - 0.5), "east": 20 - 0.5, "west": -(20 - 0.5)}[side]
            self.assertAlmostEqual(y if side in ("north", "south") else x, edge, places=3, msg=p)
            self.assertLessEqual(abs(x), 20 + 1e-6)
            self.assertLessEqual(abs(y), 30 + 1e-6)

    def test_the_runs_close_the_walls_but_for_the_gate(self):
        parts = lay({"kit": "grey-castle", "height": 6, "gate": False})
        north = sorted(p["at"][0] for p in walls(parts) if p["turn"] == 0.0)
        covered = [(x - 2.0, x + 2.0) for x in north]
        for x in [k * 0.5 - 20 for k in range(81)]:
            in_gap = -1.0 - 1e-6 <= x - 2.0 <= 1.0 + cw.GATE_MARGIN + 1e-6 or abs(x - 2.0) <= 2.0 + cw.GATE_MARGIN
            if not in_gap:
                self.assertTrue(any(a - 1e-6 <= x <= b + 1e-6 for a, b in covered), "a hole in the north wall at %s" % x)
        self.assertFalse(any(abs(x - 2.0) < 2.0 for x in north), "a wall in the gate")

    def test_the_gate_piece_stands_in_the_door_flush_with_the_wall(self):
        parts = lay({"kit": "grey-castle", "height": 6, "gate_scale": 1.0})
        gate = [p for p in parts if p["piece"] == "icons_old_castle_gatehouse"]
        self.assertEqual(len(gate), 1)
        self.assertEqual(gate[0]["at"], [2.0, 26.0])
        self.assertEqual(gate[0]["turn"], 0.0)
        north = [p["at"][0] for p in walls(parts) if p["turn"] == 0.0]
        self.assertFalse(any(abs(x - 2.0) < 5.0 + 2.0 - 1e-6 for x in north), "a wall inside the gatehouse")

    def test_a_tower_takes_its_corner_and_the_runs_stop_at_it(self):
        parts = lay({"kit": "grey-castle", "height": 6, "towers": ["nw"]})
        tower = [p for p in parts if p["piece"] == "urgent_town_wall_corner_tower"]
        self.assertEqual(len(tower), 1)
        x, y = tower[0]["at"]
        self.assertLess(x, 0)
        self.assertGreater(y, 0)
        r = 8.0 * (6 / 6) / 2.0 * (9 * (6 / 6) / 9)
        for p in walls(parts):
            self.assertGreater(math.hypot(p["at"][0] - x, p["at"][1] - y), r * 0.5, "a wall run inside the tower")

    def test_an_open_stretch_stays_open(self):
        parts = lay({"kit": "grey-castle", "height": 6, "open": [["east", -30, 0]]})
        east = [p["at"][1] for p in walls(parts) if p["turn"] == 270.0]
        self.assertTrue(east)
        self.assertTrue(all(y > 0 for y in east), east)

    def test_a_stair_wall_takes_its_place_in_the_run_its_steps_inward(self):
        parts = lay({"kit": "grey-castle", "height": 6, "stairs": [["west", 5.0]]})
        stair = [p for p in parts if p["piece"] == "castle_wall_stair_grey"]
        self.assertEqual(len(stair), 1)
        self.assertEqual(stair[0]["turn"], 270.0, "the west wall faces west, its stair's steps east")
        k = 6 / 9.0
        self.assertAlmostEqual(stair[0]["at"][0], -(20 - 4.0 * k / 2.0), places=3)
        west = [p["at"][1] for p in walls(parts) if p["turn"] == 90.0]
        self.assertFalse(any(abs(y - 5.0) < 10.0 * k / 2.0 + 2.0 - 0.01 for y in west), "a wall inside the stair wall")

    def test_a_kit_with_a_corner_piece_puts_one_in_each_free_corner(self):
        parts = lay({"kit": "numenorean-ashlar", "height": 4.5, "gate": False})
        self.assertEqual(len([p for p in parts if p["piece"] == "p1_wall_ashlar_corner"]), 4)

    def test_a_corner_piece_turns_its_elbow_into_its_corner(self):
        # the p1 corner's elbow is south-west at turn 0: each L's arms run along its two sides (Fornost's back corners stood inward)
        corners = {tuple(p["at"]): p["turn"] for p in lay({"kit": "numenorean-ashlar", "height": 4.5, "gate": False})
                   if p["piece"] == "p1_wall_ashlar_corner"}
        turns = {(x > 0, y > 0): t for (x, y), t in corners.items()}
        self.assertEqual(turns, {(False, False): 0.0, (True, False): 90.0, (True, True): 180.0, (False, True): 270.0})

    def test_a_bare_corner_takes_no_piece_and_the_runs_reach_it(self):
        # the Old Castle of Fornost: its gate wall is a building part across the whole front, its tower in a back corner (ADR 0155)
        parts = lay({"kit": "numenorean-ashlar", "height": 4.5, "gate": False, "bare": ["ne", "nw"]})
        corners = [p for p in parts if p["piece"] == "p1_wall_ashlar_corner"]
        self.assertEqual(sorted((p["at"][0] > 0, p["at"][1] > 0) for p in corners), [(False, False), (True, False)], "only the south corners")
        north = [p for p in walls(parts, "p1_wall_ashlar_straight") if p["turn"] == 0.0]
        self.assertAlmostEqual(min(p["at"][0] for p in north) - 2.0, -20.0, places=3, msg="the north run reaches the bare north-west corner")
        self.assertTrue(cw.fault({"kit": "numenorean-ashlar", "bare": ["ne"], "towers": ["ne"]}), "a corner is bare or a tower, not both")
        self.assertTrue(cw.fault({"kit": "numenorean-ashlar", "bare": ["n"]}))

    def test_a_row_with_no_piece_is_walled_round_its_size_with_a_gate_at_its_exit(self):
        # Fornost: a place made only of parts, its gate on the exit to 3373, south in the world, the front turned to it
        row = {"id": "gem.t", "size": [15.0, 15.0], "turn": 180, "exits": [{"key": "3373 north", "side": "S", "main": True}],
               "curtain": {"kit": "numenorean-ashlar", "height": 4.5}}
        self.assertEqual(cw.pieceless_gem(row), {"size": [15.0, 15.0], "doors": [{"bearing": 90.0, "at": 0.0}]})
        gate = [p for p in cw.parts(row, None, RECORDS) if p["piece"] == "p1_gate_arch"]
        self.assertEqual(len(gate), 1)
        self.assertEqual((gate[0]["at"], gate[0]["turn"]), ([0.0, 6.5], 0.0), "the gate in the front (north) wall's middle")
        self.assertEqual([p for p in cw.parts(row, None, RECORDS) if p["piece"] == "opening_door_leaf_studded_gate"], [], "no leaf named: none")
        leaves = sorted((p["at"][0], p["turn"], p["scale"]) for p in cw.parts(dict(row, exits=[dict(row["exits"][0], leaf="double")]), None, RECORDS)
                        if p["piece"] == "opening_door_leaf_studded_gate")
        self.assertEqual(leaves, [(-1.35, 180.0, 1.5), (1.35, 0.0, 1.5)], "a double gate: two halves in the arch, the west one turned about")
        self.assertEqual(cw.parts(dict(row, turn="auto"), None, RECORDS), [], "no doors to solve a turn by: no walls")
        self.assertEqual(cw.parts(dict(row, piece="x"), None, RECORDS), [], "a row whose piece has no gem block is not walled")

    def ring(self, **more):
        spec = dict(kit="grey-castle", height=6, broken=1, ring=dict(
            outline=[[-20, 20], [0, 20], [0, 30], [20, 30], [20, -20], [-20, -20]], towers=[[3, "north"]], closed=[[0, 22, 8, 30]]))
        way = dict(path=[[30, 0], [19, 0], [0, 0], [0, -19], [0, -30]], width=6.0,
                   openings=[dict(vertex=1, side="east", crown=3, portal="1"), dict(vertex=3, side="south", crown=3)])
        return dict(dict(id="gem.port", size=[40, 40], curtain=spec, waterway=way, parts=[dict(piece="gatehouse", at=[-10, 18], turn=0, scale=0.5)]), **more)

    def box(self, part, records):
        rec = records[part["piece"]]
        w, d = rec["width"] * part["scale"] / 2, rec.get("depth", 1.0) * part["scale"] / 2
        if part["turn"] % 180:
            w, d = d, w
        x, y = part["at"]
        return x - w, y - d, x + w, y + d

    def test_a_ring_closes_on_its_gates_openings_towers_and_buildings(self):
        records = dict(RECORDS, gatehouse=dict(width=20.0, depth=8.0, height=10.0, wall_width=12.0))
        row = self.ring()
        parts = cw.parts(row, None, records)
        self.assertTrue(all(p["quay"] for p in parts))
        boxes = [self.box(p, records) for p in parts] + [(0, 22, 8, 30), (-13, 16, -7, 20)]
        openings = cw.ring_openings(row, records)
        self.assertEqual([o["wall"]["half"] for o in openings], [3.0, 3.0])
        gaps = []
        for side, line, lo, hi, _a, _b in cw.ring_edges(row["curtain"]["ring"]["outline"]):
            across = (line - 0.5) * (1 if side in ("north", "east") else -1)
            for along in [lo + 0.25 + 0.5 * i for i in range(int((hi - lo) * 2))]:
                x, y = (along, across) if side in ("north", "south") else (across, along)
                if not any(w - 0.01 <= x <= e + 0.01 and s - 0.01 <= y <= n + 0.01 for w, s, e, n in boxes):
                    gaps.append((side, along))
        for side, along in gaps:
            self.assertTrue(side in ("east", "south") and abs(along) < 4.0, (side, along))
        self.assertEqual({side for side, _along in gaps}, {"east", "south"})
        for p in walls(parts):
            w, s, e, n = self.box(p, records)
            self.assertFalse(e > 15 and s < 3.99 and n > -3.99, p)
            self.assertFalse(s < -15 and w < 3.99 and e > -3.99, p)

    def test_a_ring_refuses_an_opening_in_no_wall_and_a_wall_shorter_than_its_piece(self):
        records = dict(RECORDS, gatehouse=dict(width=20.0, depth=8.0, height=10.0, wall_width=12.0))
        row = self.ring()
        row["waterway"]["openings"][0]["side"] = "west"
        with self.assertRaisesRegex(ValueError, "no wall"):
            cw.parts(row, None, records)
        row = self.ring()
        row["parts"].append(dict(piece="gatehouse", at=[7.5, -18], turn=180, scale=0.4))
        with self.assertRaisesRegex(ValueError, "less than a wall piece"):
            cw.parts(row, None, records)

    def test_a_gatehouses_wall_width_is_its_measured_body(self):
        from bake.sockets import gem_layout
        from tools import model_doors
        for name, record in gem_layout.pieces().items():
            if not record.get("wall_width"):
                continue
            path = os.path.join(ROOT, record["path"].replace("res://", ""))
            points = model_doors.nodes_tris(path)[1].reshape(-1, 3)
            low, high = points[:, 1].min(), points[:, 1].max()
            share = (points[:, 1] - low) / (high - low)
            body = points[(share > 0.5) & (share < 0.8), 0] * record["height"] / (high - low)
            self.assertAlmostEqual(record["wall_width"], float(body.max() - body.min()), delta=1.0, msg=name)

    def test_broken_walls_are_the_same_every_bake(self):
        spec = {"kit": "numenorean-ashlar", "height": 4.5, "broken": 0.5}
        self.assertEqual(lay(spec), lay(spec))
        pieces = {p["piece"] for p in lay(spec)}
        self.assertTrue(pieces & {"desolation_models_ruin_wall_numenorean_run", "mapedit_models_numenorean_wall_ruined_run"})
        self.assertIn("p1_wall_ashlar_straight", pieces)

    def test_the_row_is_checked(self):
        for bad in ({"kit": "x"}, {"kit": "grey-castle", "height": 0}, {"kit": "grey-castle", "towers": ["n"]},
                    {"kit": "grey-castle", "open": [["up", 0, 1]]}, {"kit": "grey-castle", "open": [["north", 2, 1]]},
                    {"kit": "grey-castle", "stairs": [["up", 1]]}, {"kit": "grey-castle", "broken": 2}, {"kit": "grey-castle", "gate": 1}, []):
            self.assertTrue(cw.fault(bad), bad)
        self.assertEqual(cw.fault({"kit": "grey-castle", "height": 9, "towers": ["nw"], "open": [["west", -10, 5]], "broken": 0.2}), "")
        self.assertIn("curtain kit", hand_layers.hints_fault({"curtain": {"kit": "x"}}))

    def test_every_kit_names_installed_pieces(self):
        from bake.sockets import gem_layout
        records = gem_layout.pieces()
        for name, kit in curtain_spec.WALL_KITS.items():
            for role in ("wall", "tower", "gate", "corner", "stair", "leaf"):
                if kit.get(role):
                    self.assertIn(kit[role], records, "%s %s" % (name, role))
            for piece in kit["ruined"] + kit.get("buildings", []):
                self.assertIn(piece, records, name)


if __name__ == "__main__":
    unittest.main()
