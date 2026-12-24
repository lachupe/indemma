from __future__ import annotations

import json
import math
import unittest
from pathlib import Path

import numpy as np

from tools.house_lab import homes, part_mesh

ROOT = Path(__file__).resolve().parents[1]
PIECES = json.loads((ROOT / "data" / "house_kit" / "parts.json").read_text(encoding="utf-8"))["pieces"]
MATERIALS = json.loads((ROOT / "data" / "house_kit" / "materials.json").read_text(encoding="utf-8"))["materials"]
GROUND = {"home_foot", "home_foot_corner", "home_wood_stack", "home_paving", "home_trough", "home_hay", "home_rail"}
SILLS = {"barn_door_frame": -0.35, "home_door_frame": -0.4, "home_porch": -0.55, "home_chimney": -1.8}
OUT = {"south": (0, 1), "north": (0, -1), "east": (1, 0), "west": (-1, 0)}
SEEDS = [f"space:house-{at}" for at in range(24)]


def piece_of(row: dict) -> dict:
    spec, = [spec for spec in PIECES.values() if row["part"] in spec.get("takes", [])]
    return spec


def corners_of(row: dict, spec: dict, file: str) -> np.ndarray:
    points = np.vstack([each["vertices"] for each in part_mesh.read(ROOT / "assets" / "house_parts" / f"{file}.glb")])
    want = np.array([size or made for size, made in zip(row["size"], spec["made"], strict=True)])
    points = points * want / np.array(spec["made"])
    roll, yaw = math.radians(row.get("roll", 0.0)), math.radians(row["yaw"])
    x, y = points[:, 0] * math.cos(roll) - points[:, 1] * math.sin(roll), points[:, 0] * math.sin(roll) + points[:, 1] * math.cos(roll)
    return np.stack([x * math.cos(yaw) + points[:, 2] * math.sin(yaw), y, points[:, 2] * math.cos(yaw) - x * math.sin(yaw)], axis=1) + row["origin"]


class HomesTest(unittest.TestCase):
    def test_one_seed_makes_one_home_and_many_seeds_make_several(self):
        for kind in homes.table()["types"]:
            found = {json.dumps(homes.plan(kind, seed, "south")["placements"]).replace(seed.rpartition(":")[2], "") for seed in SEEDS}
            self.assertGreaterEqual(len(found), 3, kind)
            self.assertEqual(homes.plan(kind, SEEDS[0], "south"), homes.plan(kind, SEEDS[0], "south"))

    def test_every_row_finds_its_part_and_material(self):
        for kind in homes.table()["types"]:
            for seed in SEEDS:
                keys = set()
                for row in homes.plan(kind, seed, "west")["placements"]:
                    self.assertNotIn(row["key"], keys)
                    keys.add(row["key"])
                    self.assertIn(row["material"], MATERIALS)
                    if row["shape"] != "anchor":
                        continue
                    low, high = piece_of(row)["size"]
                    want = [size or made for size, made in zip(row["size"], piece_of(row)["made"], strict=True)]
                    self.assertTrue(all(a <= b <= c for a, b, c in zip(low, want, high, strict=True)), (kind, seed, row["part"], want))

    def test_the_door_and_its_leaf_face_the_way(self):
        for kind in homes.table()["types"]:
            for side, (x, z) in OUT.items():
                doc = homes.plan(kind, SEEDS[0], side)
                leaf, = [row for row in doc["placements"] if row["part"] == "door_leaf"]
                self.assertGreater(doc["door_foot"][0] * x + doc["door_foot"][2] * z, 1.5)
                self.assertAlmostEqual(leaf["origin"][1], leaf["size"][1] / 2)
                self.assertEqual([round(math.sin(math.radians(leaf["yaw"]))), round(math.cos(math.radians(leaf["yaw"])))], [x, z])

    def test_a_closed_side_has_no_window(self):
        for kind in homes.table()["types"]:
            for seed in SEEDS:
                rows = homes.plan(kind, seed, "south", "", ())["placements"]
                for row in rows:
                    if row["part"] == "home_window":
                        self.assertEqual(row["yaw"], 0.0, (kind, seed))

    def test_the_open_leaf_stays_clear_of_the_hall_behind_it(self):
        for kind in homes.table()["types"]:
            for side, (east, south) in OUT.items():
                doc = homes.plan(kind, "test", side)
                flat = lambda row, east=east, south=south: (row["origin"][0] * south - row["origin"][2] * east, -(row["origin"][0] * east + row["origin"][2] * south))
                leaf, = [row for row in doc["placements"] if row["part"] == "door_leaf"]
                (middle, face), wide = flat(leaf), leaf["size"][0]
                panels = [(hand, wide / 2) for hand in (-1, 1)] if wide > homes.table()["one_leaf"] else [(hand, wide) for hand in (-1, 1)]
                hall = [row for row in doc["placements"] if row["part"] == "home_dark" and not row["key"].endswith(("roof", "floor"))]
                self.assertEqual(len(hall), 3)
                for hand, reach in panels:
                    for turn in range(0, 91, 5):
                        for part in np.linspace(0.0, reach, 8):
                            for thick in (-0.045, 0.045):
                                x = middle + hand * (wide / 2 - part * math.cos(math.radians(turn)) - thick * math.sin(math.radians(turn)))
                                z = face + part * math.sin(math.radians(turn)) + thick * math.cos(math.radians(turn))
                                for row in hall:
                                    at = flat(row)
                                    inside = abs(x - at[0]) < row["size"][0] / 2 and abs(z - at[1]) < row["size"][2] / 2
                                    self.assertFalse(inside, (kind, side, row["key"], turn))

    def test_two_wings_make_one_house_with_one_roof_and_two_doors(self):
        for kind, spec in homes.table()["joined"].items():
            for side, (east, south) in OUT.items():
                for other, (far, down) in OUT.items():
                    if (east, south) in ((far, down), (-far, -down)):
                        continue
                    doc = homes.laid_wings(kind, homes.wings_of(kind, SEEDS[0], (side, other)), SEEDS[0])
                    rows = doc["placements"]
                    self.assertEqual(len({row["key"] for row in rows}), len(rows))
                    leaves = {row["key"]: row for row in rows if row["part"] == "door_leaf"}
                    self.assertEqual({door["leaf"] for door in doc["doors"]}, set(leaves))
                    for door, way in zip(doc["doors"], (side, other), strict=True):
                        leaf, (x, z) = leaves[door["leaf"]], OUT[way]
                        self.assertEqual(door["side"], way)
                        self.assertEqual([round(math.sin(math.radians(leaf["yaw"]))), round(math.cos(math.radians(leaf["yaw"])))], [x, z])
                        self.assertAlmostEqual(leaf["origin"][0], door["foot"][0], places=3)
                        self.assertAlmostEqual(leaf["origin"][2], door["foot"][2], places=3)
                    self.assertEqual((doc["door_side"], doc["door_foot"], doc["inset"]), (side, doc["doors"][0]["foot"], spec["inset"]))
                    corner, = [row for row in rows if row["part"].startswith("home_thatch_corner")]
                    self.assertEqual(len([row for row in rows if row["part"].startswith(("home_thatch_gable", "home_thatch_half"))]), 2)
                    self.assertEqual(corner["origin"][0::2], [0.0, 0.0])
                    a, b = doc["body"]
                    shared = [min(a[i + 2], b[i + 2]) - max(a[i], b[i]) for i in (0, 1)]
                    self.assertEqual(shared, [homes.table()["types"][spec["main"]]["depth"][0]] * 2)
                    for box, door in zip(doc["body"], doc["doors"], strict=True):
                        (x, _, z), (dx, dz) = door["foot"], OUT[door["side"]]
                        other_box = b if box is a else a
                        self.assertFalse(other_box[0] < x + dx * 0.5 < other_box[2] and other_box[1] < z + dz * 0.5 < other_box[3])
                    for row in rows:
                        if row["shape"] == "anchor":
                            low, high = piece_of(row)["size"]
                            want = [size or made for size, made in zip(row["size"], piece_of(row)["made"], strict=True)]
                            self.assertTrue(all(p <= q <= r for p, q, r in zip(low, want, high, strict=True)), (row["part"], want))

    def test_the_joined_roof_covers_the_corner_and_meets_the_runs(self):
        kind = "way station"
        doc = homes.laid_wings(kind, homes.wings_of(kind, SEEDS[0], ("south", "east")), SEEDS[0])
        corner, = [row for row in doc["placements"] if row["part"] == "home_thatch_corner_wide"]
        points = corners_of(corner, piece_of(corner), piece_of(corner)["files"][0])
        for east, south in ((1, 0), (0, 1)):
            end = max(points[:, 0] * east + points[:, 2] * south)
            runs = [row for row in doc["placements"] if row["part"].startswith("home_thatch_run") and abs(row["origin"][0] * south + row["origin"][2] * east) < 0.01]
            start = min(row["origin"][0] * east + row["origin"][2] * south - row["size"][0] / 2 for row in runs)
            self.assertLess(start - 0.02, end)
            self.assertLess(end, start + 0.2)

    def test_only_the_foot_reaches_below_the_floor_and_it_goes_deep(self):
        for kind in homes.table()["types"]:
            for seed in SEEDS[:6]:
                deep = {}
                for row in homes.plan(kind, seed, "south")["placements"]:
                    if row["shape"] != "anchor":
                        continue
                    spec = piece_of(row)
                    low = min(float(corners_of(row, spec, file)[:, 1].min()) for file in spec["files"])
                    deep[row["part"]] = min(low, deep.get(row["part"], low))
                self.assertLessEqual(deep["home_foot"], -1.2)
                for part, low in deep.items():
                    if part not in GROUND:
                        self.assertGreaterEqual(low, SILLS.get(part, 0.0), (kind, seed, part))


if __name__ == "__main__":
    unittest.main()
