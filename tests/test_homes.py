from __future__ import annotations

import json
import math
import unittest
from dataclasses import replace
from pathlib import Path

import numpy as np

from tools.house_lab import homes, outer_homes, part_mesh

ROOT = Path(__file__).resolve().parents[1]
PIECES = json.loads((ROOT / "data" / "house_kit" / "parts.json").read_text(encoding="utf-8"))["pieces"]
MATERIALS = json.loads((ROOT / "data" / "house_kit" / "materials.json").read_text(encoding="utf-8"))["materials"]
GROUND = {"home_foot", "home_foot_corner", "home_wood_stack", "home_fallen_boards"}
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

    def test_elven_crest_follows_the_ridge_and_clears_the_stack(self):
        for kind in ("hut", "cabin", "farmhouse"):
            for seed in SEEDS:
                look = replace(homes.look_of(kind, seed), chimney="ridge")
                plain = homes.laid(look, seed, "south")
                self.assertNotIn("elven", plain["look"])
                self.assertFalse(any(row["part"] == "crest_bud" for row in plain["placements"]))
                made = homes.laid(replace(look, elven=True), seed, "south")
                self.assertEqual(plain["door_foot"], made["door_foot"])
                self.assertEqual(made, homes.laid(homes.Look.from_saved(made["look"]), seed, "south"))
                stack, = [row for row in made["placements"] if row["part"] == "home_chimney"]
                crest = [row for row in made["placements"] if row["part"] == "crest_bud"]
                self.assertTrue(crest)
                for row in crest:
                    low, high = piece_of(row)["size"]
                    for a, b, c in zip(low, row["size"], high, strict=True):
                        self.assertLessEqual(a, b)
                        self.assertLessEqual(b, c)
                    x, y, z = row["origin"]
                    self.assertEqual(z, 0)
                    self.assertLessEqual(abs(x) + row["size"][0] / 2, look.length / 2)
                    self.assertGreater(abs(x - stack["origin"][0]) - row["size"][0] / 2, 0.6)
                    top = homes.eaves_of(look, seed).plate + look.depth * homes.PITCH / 2 + 0.45 * homes.Build(look, seed).scale
                    self.assertLess(y - row["size"][1] / 2, top)
                    self.assertGreater(y, top)

    def test_log_hall_has_carved_arch_instead_of_farm_hatch(self):
        look = replace(homes.look_of("barn", "hall"), wall="log", depth=5.6, elven=True)
        for side in homes.COMPASS:
            made = homes.laid(look, "hall", side)
            parts = [row["part"] for row in made["placements"]]
            self.assertNotIn("home_hatch", parts)
            self.assertEqual(parts.count("gable_arch"), 1)
            self.assertEqual(parts.count("door_leaf"), 1)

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

    def test_open_gables_get_a_gable_window_and_doors_clear_the_thatch_eave(self):
        for kind in ("hut", "cabin"):
            spec = homes.table()["types"][kind]
            self.assertGreaterEqual(spec["high"], homes.table()["doors"]["home"][1] + 0.35, kind)
        doc = homes.laid(homes.Look("cabin", 7.8, 4.8, 2.5, "long", "home", 0.0, "log", "", "6e5644", "5f7358", "", ("gable", "gable"), False, False, "ridge", "", ("back", "left", "right")), "space:test", "south")
        gable_windows = [row for row in doc["placements"] if row["key"].endswith(("gable_window/xn", "gable_window/xp"))]
        self.assertEqual(len(gable_windows), 2)
        self.assertTrue(any(row["key"].endswith("/door-hood") for row in doc["placements"]))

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

    def test_described_rough_home_windows_follow_rooms_and_cut_all_wall_layers(self):
        rooms = {
            "entry": {"text": "Old house . The wooden home has seen its best times. A fireplace stands on the western wall connected to the chimney.",
                      "exits": {"north": {"target": "kitchen"}, "up": {"target": "bedroom"}}},
            "kitchen": {"text": "Kitchen . Two small windows open onto a view of the front yard.", "exits": {"south": {"target": "entry"}}},
            "bedroom": {"text": "Bedroom . A window on the northern wall provides a view to the yard.", "exits": {"down": {"target": "entry"}}},
        }
        look = replace(homes.look_of("cabin", "test", rooms["entry"]["text"]), length=8.6, depth=4.6, shift=1.0)
        look = outer_homes.rough_room_windows(look, "entry", rooms, "east")
        self.assertEqual(look.window_groups, (homes.WindowGroup("front", 2, 1, 0), homes.WindowGroup("right", 1, 0, 1)))
        self.assertEqual(look.chimney, "back")
        doc = outer_homes.open_home_plan(look, "space:test", True, list(rooms), "east")
        saved = json.loads(json.dumps(doc["look"]))
        restored = homes.Look.from_saved(saved)
        self.assertEqual(restored, look)
        self.assertEqual(homes.laid(restored, saved["seed"], doc["door_side"])["placements"], homes.laid(look, saved["seed"], "east")["placements"])
        rows = doc["placements"]
        self.assertFalse(any(row["part"] == "door_leaf" for row in rows))
        self.assertTrue(all(row["origin"][0] < -look.depth / 2 for row in rows if row["part"] == "chimney"))
        frames = [row for row in rows if "/window/" in row["key"]]
        self.assertEqual(len(frames), 12)
        centers = [np.mean([row["origin"] for row in frames[i:i + 4]], axis=0) for i in range(0, len(frames), 4)]
        self.assertTrue(all(center[2] < doc["door_foot"][2] for center in centers[:2]))
        self.assertGreater(centers[2][1], look.high)
        self.assertLess(centers[2][2], -look.length / 2)
        triangles = []
        for row in rows:
            if row["shape"] != "hull":
                continue
            points = np.array([homes.turned(point, row["yaw"]) for point in row["points"]]) + row["origin"]
            triangles.extend((points[face[0]], points[face[i]], points[face[i + 1]]) for face in row["faces"] for i in range(1, len(face) - 1))
        a, b, c = np.array(triangles).transpose(1, 0, 2)
        u, v = b - a, c - a

        def clear(start, direction):
            q = np.cross(direction, v)
            det = (u * q).sum(axis=1)
            valid = np.abs(det) > 1e-8
            inv = np.divide(1, det, out=np.zeros_like(det), where=valid)
            delta = start - a
            x = (delta * q).sum(axis=1) * inv
            q = np.cross(delta, u)
            y = (q * direction).sum(axis=1) * inv
            t = (v * q).sum(axis=1) * inv
            return not np.any(valid & (x >= 0) & (y >= 0) & (x + y <= 1) & (t > 0) & (t < 1))

        for i, center in enumerate(centers):
            direction = np.array((1, 0, 0) if i < 2 else (0, 0, -1))
            along = np.array((0, 0, 1) if i < 2 else (1, 0, 0))
            for x in (-0.2, 0.0, 0.2):
                for y in (-0.2, 0.0, 0.2):
                    start = center - direction * 0.5 + along * x + np.array((0, y, 0))
                    self.assertTrue(clear(start, direction), (center, x, y))
        for y in (0.6, 1.0, 1.5, 1.9):
            self.assertTrue(clear(np.array(doc["door_foot"]) + np.array((-0.5, y, 0)), np.array((1, 0, 0))))

    def test_words_govern_windows_chimney_mud_patch_and_wear(self):
        hut = homes.plan("hut", "space:test-8558", "west", "has no windows or other exits except from the broken door. very primitive")
        self.assertFalse([r for r in hut["placements"] if r["part"] in ("home_window", "window_pane", "home_chimney")])
        self.assertTrue([r for r in hut["placements"] if r["part"] == "home_broken_door"])
        cab = homes.plan("cabin", "space:test-8527", "west", "no windows here, except a small one on the northern side. floor is rotten")
        panes = [r for r in cab["placements"] if r["part"] == "window_pane"]
        self.assertEqual(len(panes), 1)
        self.assertEqual(panes[0]["yaw"], 180.0)
        pair = homes.plan("cabin", "space:test-109566", "west", "one window each on the northern and southern walls")
        self.assertEqual(sorted(r["yaw"] for r in pair["placements"] if r["part"] == "window_pane"), [0.0, 180.0])
        mud = homes.plan("hut", "space:test-18765", "north", "coarse timbers form the frame. between the timbers lies mud")
        self.assertEqual(mud["look"]["wall"], "mud")
        self.assertTrue([r for r in mud["placements"] if r["material"] == "clay"])
        shack = homes.plan("hut", "space:test-14358", "east", "tiny shack built in a hurry, with pieces of wood in different stages of decay. several holes in the wall. floor is made of dirt")
        self.assertEqual(shack["look"]["wall"], "patch")
        self.assertFalse([r for r in shack["placements"] if r["part"] in ("home_foot", "home_chimney", "home_window", "plinth")])
        self.assertTrue([r for r in shack["placements"] if r["part"] == "board" and r["shape"] == "hull"])
        holed = homes.plan("cabin", "space:test-13880", "west", "holes in the roof and rotted walls of wood")
        self.assertTrue([r for r in holed["placements"] if "rafter" in r["key"] and r["shape"] == "hull"])
        self.assertFalse([r for r in holed["placements"] if r["part"] in ("home_hole", "home_roof_patch")])
        byre = homes.laid(homes.Look("byre", 9.4, 4.4, 3.0, "long", "barn", 0.0, "log", "", "6e5644", "5f7358", "", ("half", "half"), False, False, "", "", ("back", "right")), "space:test-1390", "north")
        self.assertFalse([r for r in byre["placements"] if "brace" in r["key"]])

    def test_ramshackle_barn_door_aligns_with_front_and_door_foot(self):
        barn = homes.laid(homes.look_of("barn", "space:test-barn", "A barn with holes in the roof."), "space:test-barn", "south")
        leaf = next(r for r in barn["placements"] if r["key"].endswith("/door/leaf"))
        step = next(r for r in barn["placements"] if r["part"] == "rubble" and "/door/east/step/" in r["key"])
        foot = barn["door_foot"]
        self.assertEqual(leaf["yaw"], 0.0)
        self.assertAlmostEqual(leaf["origin"][0], foot[0], delta=0.15)
        self.assertAlmostEqual(leaf["origin"][2], foot[2], delta=0.15)
        self.assertAlmostEqual(step["origin"][0], foot[0], delta=0.15)
        self.assertAlmostEqual(step["origin"][2], foot[2] + 0.12, delta=0.15)


if __name__ == "__main__":
    unittest.main()
