"""The timber and fieldstone front of the hill home: its leaf swings free, its stones stay under the turf, its look is real materials."""
from __future__ import annotations

import json
import math
import unittest
from pathlib import Path

import numpy as np

from tools.house_lab import hobbit_front, hobbit_parts, hobbit_plans, part_mesh

ROOT = Path(__file__).resolve().parents[1]
HOUSE, OLD = "modest-hole-timber", "modest-hole"
TABLE = json.loads(hobbit_parts.TABLE.read_text(encoding="utf-8"))
SPEC = TABLE["houses"][HOUSE]
ROWS = ROOT / "tools" / "house_lab" / "hobbit_rows.json"


def surfaces(part: str) -> dict[str, dict]:
    return {each["surface"]: each for each in part_mesh.read(hobbit_parts.FOLDER / f"{HOUSE}-{part}.glb")}


def triangles(part: str) -> int:
    return sum(len(each["triangles"]) for each in surfaces(part).values())


def plan(house: str) -> dict:
    return json.loads((hobbit_plans.OUT / f"{house}.json").read_text(encoding="utf-8"))


class HillFront(unittest.TestCase):
    def front(self, level: str) -> hobbit_front.Front:
        return hobbit_front.Front(TABLE, SPEC, level)

    def test_one_row_chooses_the_front_and_both_hang_on_the_same_way(self) -> None:
        homes = [row for row in json.loads(ROWS.read_text(encoding="utf-8"))["houses"].values() if row["plan"] in (HOUSE, OLD)]
        self.assertEqual(len(homes), 1)
        one, two = plan(HOUSE), plan(OLD)
        for key in ("low", "faces", "doorways", "leaf_kind"):
            self.assertEqual(one[key], two[key], key)
        (new,), (old,) = ([row for row in each["placements"] if row["part"] == "door_leaf"] for each in (one, two))
        for key in ("origin", "pivot", "axis", "size"):
            self.assertEqual(new[key], old[key], key)

    def test_the_leaf_swings_out_free_of_its_ring_and_its_threshold(self) -> None:
        (_, cy, half), points = self.front("near").door, np.concatenate([each["vertices"] for each in surfaces("leaf").values()])
        held = hobbit_front.RING[3:7]
        depths, reaches = np.array([z for _, z in held]), np.array([r for r, _ in held])
        order = np.argsort(depths)
        middle = SPEC["bank"]["front"][0][2] + TABLE["openings"]["door-round"]["high"] / 2
        for turn in np.radians(np.arange(0.0, 81.0, 4.0)):
            x = half + (points[:, 0] - half) * math.cos(turn) + points[:, 2] * math.sin(turn)
            z = -(points[:, 0] - half) * math.sin(turn) + points[:, 2] * math.cos(turn)
            y = points[:, 1] + middle
            inside = (z > -0.76) & (z < 0.235)
            room = np.interp(z[inside], depths[order], reaches[order]) * math.cos(math.pi / 54) - np.hypot(x[inside], y[inside] - cy)
            self.assertGreater(room.min(), 0.0, round(math.degrees(turn)))
            self.assertGreater(y.min(), self.front("near").sill + 0.003)

    def test_no_stone_or_timber_comes_through_the_turf(self) -> None:
        for level in hobbit_parts.LEVELS:
            front = self.front(level)
            height = front.bank.lie()
            for solid in [*front.stones(), *front.blockwork(), *front.timbers(), *front.pads()]:
                points = np.array(solid.points)
                behind = points[points[:, 2] < -0.3]
                if len(behind):
                    over = behind[:, 1] - height(behind[:, [0, 2]])
                    self.assertLess(over.max(), 0.0, (level, behind[over.argmax()].round(2).tolist()))
                reach = np.array([front.bank.top(x) for x in points[:, 0]])
                self.assertLess((points[:, 1] - reach).max(), 0.12, level)

    def test_every_stone_is_a_shape_of_its_own(self) -> None:
        stones = self.front("near").stones()
        self.assertGreater(len(stones), 60)
        for stone in stones:
            points = np.array(stone.points)
            self.assertLess(np.ptp(points[:, 0]), 0.95)
        cheek = [np.array(stone.points) for stone in stones if abs(np.mean(np.array(stone.points)[:, 0])) > 2.7]
        self.assertGreater(len(cheek), 15)

    def test_the_door_and_the_window_are_free_of_stones(self) -> None:
        for level in ("near", "middle"):
            front = self.front(level)
            for stone in front.stones():
                points = np.array(stone.points)
                for (cx, cy, _), reach in ((front.door, 1.2), *((window, 0.6) for window in front.windows)):
                    self.assertGreater(np.hypot(points[:, 0] - cx, points[:, 1] - cy).min(), reach, level)

    def test_the_grain_runs_along_every_timber(self) -> None:
        shader = (ROOT / "src" / "runtime" / "houses" / "shaders" / "house_relief.gdshaderinc").read_text(encoding="utf-8")
        self.assertIn("vec2 grain_uv = (pitch ? courses : UV.yx) / scale_m;", shader)
        front = self.front("near")
        for solid in [*front.timbers(), *front.doorway(), *front.light(0)]:
            rows, order = solid.rows()
            corners = rows[order]
            run = np.array([solid.grain[solid.known[tuple(p)]][0] for p in rows[:, :3].round(4).tolist()])[order]
            way = np.array([solid.grain[solid.known[tuple(p)]][3:] for p in corners[:, 0, :3].round(4).tolist()])
            flat = corners[..., 3:6].mean(1)
            capped = np.abs(np.einsum("nij,nj->ni", way, flat)).max(1) < 0.6
            self.assertGreater((~capped).sum(), 3)
            np.testing.assert_allclose(corners[~capped][..., 10], run[~capped], atol=1e-6)
            long = np.linalg.norm(corners[:, 1:, :3] - corners[:, :1, :3], axis=2).max(1)
            self.assertLess((np.ptp(corners[~capped][..., 10], axis=1) / long[~capped]).max(), 1.25)

    def test_the_stones_wear_a_row_without_strata_of_their_own(self) -> None:
        materials = json.loads((ROOT / "data" / "house_kit" / "materials.json").read_text(encoding="utf-8"))["materials"]
        row = materials[TABLE["looks"][SPEC["look"]]["frame"][0]]
        self.assertNotEqual(row["layer"], "Rock022")
        self.assertNotIn("own_grain", row)

    def test_a_stone_keeps_its_tone_from_level_to_level(self) -> None:
        near, middle = ([np.array(stone.tones).max(0) for stone in self.front(level).stones()] for level in ("near", "middle"))
        self.assertEqual(len(near), len(middle))
        np.testing.assert_allclose(near, middle, atol=0.08)

    def test_the_chimney_is_a_short_stack_on_a_shoulder_of_the_turf(self) -> None:
        ((x, z, low, high),) = SPEC["flue"]
        for level in hobbit_parts.LEVELS:
            front = self.front(level)
            height = front.bank.lie()
            points = np.concatenate([np.array(solid.points) for solid in front.chimney(x, z, low, high)])
            around = points[points[:, 1] < high - 0.05][:, [0, 2]]
            turf = height(around)
            self.assertGreater(turf.min(), low + 0.05, level)
            self.assertLess(np.ptp(turf), 0.3, level)
            self.assertTrue(0.9 < high - turf.mean() < 1.3, level)
            self.assertLess(points[:, 1].max() - high, 0.5)
        hill = {key: value for key, value in SPEC["bank"]["hill"].items() if key != "shoulder"}
        plain = hobbit_parts.Bank(TABLE, {**SPEC["bank"], "hill": hill}, "near").lie()
        front = np.array([[at, -0.3] for at in np.linspace(-2.0, 0.4, 9)])
        np.testing.assert_allclose(height(front), plain(front), atol=1e-6)

    def test_its_look_is_scans_and_real_metal(self) -> None:
        materials = json.loads((ROOT / "data" / "house_kit" / "materials.json").read_text(encoding="utf-8"))["materials"]
        look = TABLE["looks"][SPEC["look"]]
        for name in (look["wall"][0], look["frame"][0], look["timber"][0], SPEC["leaf"][0]):
            self.assertIn("layer", materials[name])
        self.assertEqual(set(surfaces("leaf")), {"body", "trim", "accent"})
        self.assertEqual(set(surfaces("walls-near")), {"body", "trim", "accent"})

    def test_each_level_is_lighter_than_the_one_before(self) -> None:
        near, middle, far = (triangles(f"walls-{level}") + triangles(f"roof-{level}") for level in hobbit_parts.LEVELS)
        self.assertLess(near, 16000)
        self.assertLess(middle, near / 3)
        self.assertLess(far, middle / 2)

    def test_one_light_and_no_fire(self) -> None:
        self.assertEqual(sum(row["part"] == "window_pane" for row in plan(HOUSE)["placements"]), 1)
        self.assertEqual(SPEC["chimneys"], [])
        self.assertEqual(len(SPEC["flue"]), 1)


if __name__ == "__main__":
    unittest.main()
