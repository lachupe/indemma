from __future__ import annotations

import itertools
import math
import unittest
from pathlib import Path
from unittest import mock

import numpy as np

from bake.shared import outer_crowns
from tools.house_lab import checks, door_view, home_site, outer_homes
from tools.house_lab import whole_plan as w


def example(pattern: str, outside: bool):
    form = next(f for f in w.forms().values() if w.choice(f, "wall_pattern") == pattern)
    depth = 2.3 if pattern == "squared" else 2.2
    body = w.Body(2.9, 2.9, depth, depth) if outside else w.Body(5.2, 5.2, 5.2, 5.2)
    door = w.Way("north", 0.0, 1.1, 2.1) if outside else w.Way("north", 0.0, 1.5, 2.7)
    glass = w.OUTSIDE_WINDOW if outside else w.INSIDE_WINDOW
    return w.laid("pasture", form, body, door.side, [door], [], 2.55 if outside else 3.4, glass, entered=False)


def cuts(rows: list, x: float, z: float):
    return [cut for row in rows if row["shape"] == "hull" and (cut := checks.hull_section(dict(row, local={"origin": row["origin"]}), x, z))]


def standing(space: str, room: str, settled=door_view.cleared) -> list:
    home = outer_crowns.kit_plans(str(Path(__file__).resolve().parents[1]))[space]
    with mock.patch.object(door_view, "cleared", settled):
        return w.outside(home, [w.Seen(room, (1.0, 1.0))], {})["placements"]


def reach(rows: list, axis: int) -> tuple[float, float]:
    points = np.concatenate([face for row in rows if row["part"] == "roof_plane" for face in door_view.faces_of(row)])
    return round(float(points[:, axis].min()), 3), round(float(points[:, axis].max()), 3)


class PastureHouses(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.lodge = [example("squared", outside) for outside in (True, False)]
        cls.shack = [example("patched", outside) for outside in (True, False)]

    def test_an_overhang_its_record_states_is_kept_and_only_the_wall_rises(self):
        space, room = "space:shepherd-s-home", "110528"
        plain = standing(space, room, lambda lay, lack_of, held: (lay(0.0, 0.0), 0.0, 0.0))
        made = standing(space, room)
        self.assertEqual((door_view.lack(made), door_view.lack(plain) > 0), (0.0, True))
        self.assertEqual([reach(made, axis) for axis in (0, 2)], [reach(plain, axis) for axis in (0, 2)])
        depth = outer_crowns.kit_plans(str(Path(__file__).resolve().parents[1]))[space]["look"]["depth"]
        self.assertAlmostEqual(-reach(made, 2)[0] - depth / 2, w.choice(w.forms()[room], "roof_overhang"), places=3)
        for part in ("blind_glass", "door_leaf"):
            held = [[(row["key"], row["origin"], row["size"]) for row in rows if row["part"] == part] for rows in (plain, made)]
            self.assertTrue(held[0], part)
            self.assertEqual(*held)
        stacks = [[(row["origin"][0], row["origin"][2], row["size"]) for row in rows if row["part"] == "chimney"] for rows in (plain, made)]
        self.assertTrue(stacks[0])
        self.assertEqual(*stacks)

    def test_an_overhang_no_record_states_gives_way_before_the_wall_rises(self):
        space, room = "space:a-farmer-s-hut", "101801"
        self.assertNotIn("roof_overhang", w.forms()[room])
        plain, made = standing(space, room, lambda lay, lack_of, held: (lay(0.0, 0.0), 0.0, 0.0)), standing(space, room)
        self.assertGreater(reach(made, 2)[0], reach(plain, 2)[0])

    def test_survey_follows_the_rise_at_the_outside_face(self):
        outside = {"room": "field", "dir": "south"}
        heights = {"field": {"floor": 8.0}, "house": {"floor": 0.0}}
        for rise in (-0.77, 0.15):
            fronts = {"field:south": {"laid": False, "rise": rise}}
            level = outer_homes.stamp_floor(outside, fronts, heights)
            self.assertAlmostEqual(level, 8.0 + rise)
            site = home_site.Site("test", (0, 0), "north", level)
            world = home_site.World(lambda x, y, offset=rise: 8.0 + offset, lambda x, y: 100)
            home_site.chosen(site, "cabin", "", world, body=(5.8, 4.6))
        with self.assertRaisesRegex(ValueError, "seat"):
            outer_homes.stamp_floor(outside, {"field:north": {"laid": True}}, heights)

    def test_surveyed_footprint_still_has_to_clear_the_road(self):
        site = home_site.Site("test", (0, 0), "north", 0)
        with self.assertRaisesRegex(ValueError, "road"):
            home_site.chosen(site, "hut", "", home_site.World(lambda x, y: 0, lambda x, y: -1), body=(5.8, 4.4))

    def test_fixed_body_checks_obstacles_to_both_drip_edges(self):
        site = home_site.Site("test", (0, 0), "north", 0)
        for out in (0.7, -5.3):
            world = home_site.World(lambda x, y: 0, lambda x, y: 100, [("fence", 2, out, 0.05)])
            with self.assertRaisesRegex(ValueError, "fence"):
                home_site.chosen(site, "cabin", "", world, body=(5.8, 4.6))
            if out > 0:
                home_site.chosen(site, "hut", "", world, body=(5.8, 4.4), drip=0.32)

    def test_north_slope_is_partitioned_once_at_both_valleys(self):
        for house, wall, tall in zip(self.lodge, (2.3, 5.2), (2.55, 3.4), strict=True):
            planes = [p for p in house.roof if p["part"] == "roof_plane"]
            grade = math.tan(math.radians(42))
            thickness = 0.3 / math.cos(math.radians(42))
            peak = tall + 1.0 - thickness
            for i in range(-18, 19):
                x = i * 0.082 + 0.013
                for j in range(32):
                    z = -wall - 0.799 + 0.059 * j
                    found = cuts(planes, x, z)
                    self.assertEqual(len(found), 1, (x, z))
                    want = max(tall + (z + wall) * grade, peak - abs(x) * (peak - tall + 0.8 * grade) / 1.2)
                    self.assertAlmostEqual(found[0][0], want, places=3)
                    self.assertAlmostEqual(found[0][1], want + thickness, places=3)
            for x0 in (-0.48, 0.02, 0.48):
                self.assertAlmostEqual(min(a for a, _ in cuts(house.roof, x0, -wall + 0.0001)), tall, places=3)

    def test_braces_and_soffit_keep_the_leaf_clear(self):
        for house, half, high in zip(self.lodge, (0.55, 0.75), (2.1, 2.7), strict=True):
            braces = [p for p in house.roof if "/brace-" in p["key"]]
            self.assertEqual(len(braces), 2)
            for row in braces:
                self.assertGreater(abs(row["origin"][0]) - row["size"][0] / 2, half)
            tie = next(row for row in house.roof if row["key"].endswith("/tie"))
            self.assertAlmostEqual(tie["origin"][1] - tie["size"][1] / 2, high + 0.24)
            for x in (-half, 0, half):
                self.assertGreater(min(a for a, _ in cuts(house.roof, x, tie["origin"][2])), high)

    def test_every_beam_corner_has_one_through_end(self):
        for house in self.lodge:
            beams = [p for side in ("north", "west") for p in house.ground[side] if p["part"] == "hewn_beam"]
            corner = min(p["origin"][0] for p in beams), min(p["origin"][2] for p in beams)
            sides = []
            for up in sorted({p["origin"][1] for p in beams if p["colour"] == "d49c66"}):
                spans = [p for p in beams if p["origin"][1] == up and all(a < c < b for a, c, b in zip(checks.extents(p)[0:3:2], corner, checks.extents(p)[3:6:2], strict=True))]
                self.assertEqual(len(spans), 1)
                sides.append(spans[0]["key"].split("/")[0])
            self.assertGreater(len(sides), 4)
            self.assertTrue(all(a != b for a, b in itertools.pairwise(sides)))

    def test_a_pair_of_shutters_covers_the_clear_width(self):
        for house in self.lodge:
            rows = house.ground["south"]
            shutters = [p for p in rows if p["part"] == "shutter"]
            self.assertEqual(len(shutters), 2)
            self.assertAlmostEqual(sum(p["size"][0] for p in shutters), w.OUTSIDE_WINDOW.wide)
            self.assertFalse(any(p["part"] == "chimney" for p in house.roof))

    def test_patch_replaces_the_feet_of_the_vertical_boards(self):
        for house in self.shack:
            north = house.ground["north"]
            patches = [checks.extents(p) for p in north if p["part"] == "repair_board"]
            self.assertEqual(len(patches), 2)
            for board in (checks.extents(p) for p in north if p["part"] == "upright_board"):
                for patch in patches:
                    self.assertTrue(any(min(board[i + 3], patch[i + 3]) <= max(board[i], patch[i]) for i in (0, 1)))
            glass = [(side, p["size"][:2]) for side, rows in house.ground.items() for p in rows if p["part"] == "blind_glass"]
            self.assertEqual(glass, [("west", [0.76, 0.91])])
            self.assertEqual(sum(p["part"] == "chimney" for p in house.roof), 1)
        slope = next(row for row in self.shack[0].roof if row["key"].endswith("/short"))
        self.assertAlmostEqual(slope["origin"][2] - slope["size"][2] / 2, -2.52)
        self.assertAlmostEqual(slope["origin"][1] - slope["size"][1] / 2, 2.3, places=3)
