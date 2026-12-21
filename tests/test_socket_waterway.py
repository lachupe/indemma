"""The Greyflood through Tharbad, with two known river reaches and an otherwise dry bed."""
import unittest

import numpy as np

from bake.inputs import hand_layers
from bake.sockets import bed_outline, curtain_walls, gem_layout, socket_bed, socket_fit, waterway


class RiverTown(unittest.TestCase):
    def setUp(self):
        path = [[24, 8], [19, 8], [14.15, 8], [-3, 8], [-8, 4], [-8, -14.5], [-8, -19], [-8, -24]]
        self.row = dict(id="river-town", turn=0, cells=[[247, -173], [248, -173]], bed_cells=[[247, -173], [248, -173], [247, -174]],
                        waterway=dict(path=path, gates=[2, 5], inlet="in", outlet="out", portals=["in", "out"],
                                      directions=["west", "east"], width=5.2),
                        parts=[dict(at=pt.copy(), piece=name) for pt in (path[2], path[5]) for name in ("gate", "grille")])
        self.row.update(centre=[247.5, -173.5], level=2.2)
        self.box = dict(west=245, east=250, north=-171, south=-176)
        self.labels = np.zeros((48, 48), int)
        self.labels[19:21, 35:37] = 1
        self.labels[35:37, 19:21] = 2
        self.height = np.full(self.labels.shape, 2.2)
        self.reaches = [{"level": 0.72}, {"level": -0.01}]

    def join(self):
        waterway.join(self.row, self.box, self.height, self.labels, self.reaches,
                      {"in": 0, "out": 1})

    def test_downstream(self):
        self.join()
        route = [(20, i) for i in range(35, 21, -1)] + [(21, 21)] + [(j, 20) for j in range(22, 36)]
        tags = [self.labels[p] for p in route]
        self.assertNotIn(0, tags)
        levels = [self.reaches[t - 1]["level"] for t in tags]
        self.assertEqual(levels, sorted(levels, reverse=True))
        self.assertTrue(np.all(self.height[self.labels > 2] < 0))
        self.assertFalse(self.labels[24:32, 24:32].any())
        for at, level in (([14.15, 8], 0.72), ([-8, -14.5], -0.01)):
            pieces = [p for p in self.row["parts"] if p["at"] == at]
            self.assertEqual(len(pieces), 2)
            for p in pieces:
                self.assertAlmostEqual(2.2 + p["rise"], level - 0.12)

    def test_land_gate_and_water_cut(self):
        point, normal = socket_bed.door_point(self.row, (15.5, 16), self.row["centre"], "south", 8)
        self.assertEqual(point, (248, -173.5))
        self.assertEqual(normal, (0, -1))
        plate = bed_outline.with_notches({}, self.row)
        self.assertGreater(bed_outline.carve(plate, -8, 0, -4, 16), 0)
        self.assertLess(bed_outline.carve(plate, -3, 0, -4, 16), 0)

    def test_refuse_wrong_river(self):
        self.labels[25, 20] = 3
        with self.assertRaisesRegex(ValueError, "unrelated"):
            self.join()

    def test_missing_contact(self):
        self.labels[self.labels == 2] = 0
        with self.assertRaisesRegex(ValueError, "misses"):
            self.join()

    def test_water_gates_centre_in_curtain_openings(self):
        for row in hand_layers.gems():
            way = row.get("waterway")
            if not way:
                continue
            entry, exit_ = way["gates"]
            for point in (way["path"][entry], way.get("outlet_gate", way["path"][exit_])):
                parts = [p for p in row["parts"] if p["at"] == point]
                self.assertEqual(len({p["turn"] for p in parts}), 1)
                side = {270: "east", 90: "west", 0: "north", 180: "south"}[parts[0]["turn"]]
                axis = int(side in ("east", "west"))
                half = way["width"] / 2.0
                for court in row["curtain"]["courts"]:
                    offset = point[axis] - court["centre"][axis]
                    if abs(offset) > court["size"][axis] / 2 + half:
                        continue
                    sign = 1 if side in ("east", "north") else -1
                    edge = court["centre"][1 - axis] + sign * court["size"][1 - axis] / 2
                    if abs(edge - point[1 - axis]) > 1:
                        continue
                    self.assertTrue(any(name == side and left <= offset - half + 1e-6 and right >= offset + half - 1e-6
                                        for name, left, right in court["open"]),
                                    "%s: the %s curtain blocks the channel at %s" % (row["id"], side, point))

    def town(self):
        row = dict(id="waterway-town", centre=[247.5, -173.5],
                   waterway=dict(path=[[24, 24], [16, 24], [8, 0], [0, -24], [0, -30]], gates=[1, 3],
                                 portals=["11846", "11262"], directions=["west", "east"], width=5.2),
                   parts=[dict(at=[16, 24], piece="gate", turn=270), dict(at=[16, 24], piece="grille", turn=270),
                          dict(at=[0, -24], piece="gate", turn=90), dict(at=[0, -24], piece="grille", turn=90)],
                   exits=[dict(key="11214 south", room="11214", direction="south", side="N", at=-8.0),
                          dict(key="11603 north", room="11603", direction="north", side="S", at=8.0)])
        rooms = {
            "11846": {"rect": (248.5, -172.5, 1.0, 1.0), "exits": [("west", ["11591"], ["EXIT"])]},
            "11262": {"rect": (246.5, -175.5, 1.0, 1.0), "exits": [("east", ["11599"], ["EXIT"])]},
            "11214": {"rect": (246.5, -172.5, 1.0, 1.0), "exits": [("south", ["1258012"], ["EXIT"])]},
            "11603": {"rect": (247.5, -174.5, 1.0, 1.0), "exits": [("north", ["1258012"], ["EXIT"])]},
        }
        walks = [{"room": "11214", "direction": "north", "at": [247.0, -172.5], "out": [0.0, 1.0]},
                 {"room": "11603", "direction": "south", "at": [248.0, -173.5], "out": [0.0, -1.0]}]
        return row, rooms, walks

    def test_water_gate_positions_and_orientations_from_resolved_rooms(self):
        row, rooms, _walks = self.town()
        self.assertEqual(waterway.gate_faults(row, rooms), [])

    def test_refuse_misplaced_water_gate_even_when_channel_and_walls_agree(self):
        row, rooms, _walks = self.town()
        row["waterway"]["path"][1] = [14, 24]
        row["parts"][0]["at"] = [14, 24]
        row["parts"][1]["at"] = [14, 24]
        row["curtain"] = {"courts": [{"centre": [1.5, 10.0], "open": [["east", -2.6, 2.6]]}]}
        self.assertIn("edge", waterway.gate_faults(row, rooms)[0][1])

    def test_refuse_wrong_water_gate_orientation(self):
        row, rooms, _walks = self.town()
        for part in row["parts"][:2]:
            part["turn"] = 90
        self.assertIn("face", waterway.gate_faults(row, rooms)[0][1])

    def test_refuse_wrong_or_missing_portal_directions_against_map_exits(self):
        row, rooms, _walks = self.town()
        row["waterway"]["directions"] = ["east", "west"]
        self.assertIn("no east exit", waterway.gate_faults(row, rooms)[0][1])
        row["waterway"]["directions"] = ["west"]
        self.assertIn("two portal directions", waterway.gate_faults(row, rooms)[0][1])

    def test_land_approaches_align_with_actual_exit_faces(self):
        row, rooms, walks = self.town()
        self.assertEqual(waterway.approach_faults(row["exits"], rooms, walks), [])
        walks[0]["at"] = [246.0, -172.5]
        self.assertIn("exit face", waterway.approach_faults(row["exits"], rooms, walks)[0][1])
        walks[0]["at"] = [247.0, -172.5]
        walks[1]["out"] = [0.0, 1.0]
        self.assertIn("faces away", waterway.approach_faults(row["exits"], rooms, walks)[0][1])
        walks[1]["out"] = [0.0, -1.0]
        rooms["11214"]["exits"] = [("north", ["1258012"], ["EXIT"])]
        self.assertIn("not an exit", waterway.approach_faults(row["exits"], rooms, walks)[0][1])

    def test_no_uphill_cut(self):
        self.reaches[1]["level"] = 1.0
        with self.assertRaisesRegex(ValueError, "uphill"):
            self.join()

    def test_no_gate_away_from_channel(self):
        self.row["waterway"]["path"][2] = [14, 6]
        self.assertEqual(hand_layers.hints_fault(self.row), "water gate off channel")

    def test_cut_bed_checks_dry_interior_when_five_probes_miss(self):
        spec = next(r for r in hand_layers.gems() if r["id"] == "gem.tharbad")
        row = dict(id=spec["id"], laid=True, carrier="11214", centre=[247.5, -173.5],
                   half=[15.5, 16], level=2.2, waterway=spec["waterway"], notches=[[247.5, -174.5, 248.5, -173.5]])
        samples = []

        def level(x, y):
            samples.append((x, y))
            return row["level"]

        self.assertFalse(socket_fit.post([row], level, [], []))
        self.assertGreater(len(samples), 5)
        for x, y in samples:
            self.assertTrue(socket_fit.held_part(row, x - 247.5 * 16, y + 173.5 * 16, 15, 15.5))
        bad = socket_fit.post([dict(row)], lambda x, y: 2.4 if (x, y) == samples[-1] else 2.2, [], [])
        self.assertIn("off its level", bad[0][1]["detail"])
        flooded = dict(row, waterway=dict(spec["waterway"], width=100))
        self.assertIn("no point", socket_fit.post([flooded], level, [], [])[0][1]["detail"])

    def test_shipped_tharbad_sentry_over_river(self):
        row = next(r for r in hand_layers.gems() if r["id"] == "gem.tharbad")
        way = row["waterway"]
        half = way["width"] / 2.0
        self.assertEqual(way["path"][way["gates"][0]], [16, 24])
        self.assertEqual(way["outlet_gate"], [0, -24])
        outlet = [(p["piece"], p["turn"]) for p in row["parts"] if p["at"] == way["outlet_gate"]]
        self.assertEqual(outlet, [("opening_door_leaf_iron_grate", 90)], "keep the grille without a freestanding arch")
        self.assertEqual(way["path"][-1], [-8, -24])
        self.assertTrue(all(x + half < 0 for x, y in way["path"] if y < 0))
        under, _ = waterway.nearest(way, np.array([12, 12]), np.array([22, 18]))
        self.assertTrue(np.all(under < half), "the river must turn underneath sentry 93651")
        approach, _ = waterway.nearest(way, np.linspace(-8, 8, 65), 24)
        self.assertGreater(float(approach.min()), half, "keep the west door and walk to the centre dry")

    def test_shipped_tharbad_quays_clear_channel_and_causeway(self):
        row = next(r for r in hand_layers.gems() if r["id"] == "gem.tharbad")
        way = row["waterway"]
        records = gem_layout.pieces()
        generated = curtain_walls.parts(row, None, records)
        self.assertTrue(generated)
        for part in generated + row["parts"]:
            if part["piece"] in {"p1_gate_arch", "opening_door_leaf_iron_grate",
                                 "single_footbridge_stone", "singles_c_wooden_pier"}:
                continue
            rec = records[part["piece"]]
            w, d = np.array([rec["width"], rec["depth"]]) * part["scale"] / 2
            if part.get("turn", 0) % 180:
                w, d = d, w
            x, y = part["at"]
            xs, ys = np.meshgrid(np.linspace(x - w, x + w, 31), np.linspace(y - d, y + d, 31))
            distance, _ = waterway.nearest(way, xs, ys)
            self.assertGreaterEqual(float(distance.min()), way["width"] / 2, part)
            if part.get("quay"):
                self.assertGreaterEqual(y - d, -16.001, "leave the southern outlet unfortified")
                self.assertFalse(x + w > 0.001 and x - w < 16 and y + d > -16 and y - d < -0.001, part)
                self.assertFalse(x - w < 8 and x + w > -8 and y - d < 25 and y + d > 23, part)

    def test_outlet_on_pool_bank_retains_its_own_gate_and_level(self):
        row, rooms, _walks = self.town()
        row["waterway"]["outlet_gate"] = [0, -24]
        row["waterway"]["path"][3] = [-5, -18]
        self.assertEqual(waterway.gate_faults(row, rooms), [])
        row["waterway"]["outlet_gate"] = [-5, -18]
        self.assertIn("edge", waterway.gate_faults(row, rooms)[0][1])
        self.row["waterway"]["outlet_gate"] = [-8, -14.5]
        self.row["waterway"]["path"][5] = [-7, -15]
        self.join()
        pieces = [p for p in self.row["parts"] if p["at"] == [-8, -14.5]]
        self.assertEqual(len(pieces), 2)
        for part in pieces:
            self.assertAlmostEqual(self.row["level"] + part["rise"], self.reaches[1]["level"] - 0.12)
