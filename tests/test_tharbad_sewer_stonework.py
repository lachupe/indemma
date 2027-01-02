from __future__ import annotations

import math
import unittest

import numpy as np

from bake.layout_py.overlay_check import patch_error
from tests.test_tharbad_sewer_ends import FLOOR_GAP, heights, normals, placed, read, seen

ROUND, NOOK, BRACKETS, MICA = "mume:6202441", "mume:13559797", "mume:8041985", "mume:3525512"
BODY, HEAD = 1.4, 1.95
VAULT_EDGE, VAULT_CAP, VAULT_LIFT, VAULT_COURSES, VAULT_SINK = 3.93, 9.08, 2.4, 12, 0.03
WAYS = {"north": (0.0, 1.0), "east": (1.0, 0.0), "south": (0.0, -1.0), "west": (-1.0, 0.0)}


def fan(turns, rises) -> np.ndarray:
    return np.array([(math.sin(t) * math.cos(r), math.cos(t) * math.cos(r), math.sin(r)) for t in np.radians(turns) for r in np.radians(rises)])


def kit_vault(across: np.ndarray, rise: float) -> np.ndarray:
    total = min(rise, VAULT_CAP - VAULT_EDGE)
    lift = min(total, VAULT_LIFT)
    joints = np.linspace(-8.0, 8.0, VAULT_COURSES + 1)
    return np.interp(across, joints, VAULT_EDGE + lift + (total - lift) * np.cos(np.abs(joints) / 8.0 * math.pi / 2).clip(0.0) ** 0.55) - VAULT_SINK


class TharbadSewerStonework(unittest.TestCase):
    def setUp(self) -> None:
        self.rooms = read("data/overlays/readings.json")["rooms"]
        self.pieces = read("data/props/imported_pieces.json")["pieces"]

    def lines(self, room: str, *names: str) -> list[dict]:
        found = [line for line in self.rooms[room]["hand"] if not names or line["pieces"][0] in names]
        self.assertTrue(found, names)
        return found

    def drawn(self, room: str, *names: str) -> np.ndarray:
        return np.concatenate([placed(line, self.pieces) for line in self.lines(room, *names)])

    def open_across(self, side: str, faces: np.ndarray) -> float:
        way = np.array((*WAYS[side], 0.0))
        aside = np.array((way[1], -way[0], 0.0))
        both = np.concatenate((faces, faces[:, ::-1]))
        spots = np.arange(-2.0, 2.01, 0.05)
        free = [all(np.isinf(seen(both, way * 5.0 + aside * x + np.array((0.0, 0.0, h)), way[None])[0]) for h in np.arange(0.1, HEAD + 0.01, 0.185)) for x in spots]
        best = run = 0
        for each in free:
            run = run + 1 if each else 0
            best = max(best, run)
        return best * 0.05

    def test_the_lines_are_ones_the_game_reads(self):
        for room in (ROUND, NOOK, BRACKETS, MICA):
            self.assertEqual(patch_error(self.rooms[room]), "")

    def test_the_round_chamber_is_closed_from_every_spot_but_for_its_two_arches(self):
        faces = self.drawn(ROUND, "town_round_wall", "town_round_wall_arched", "town_chamber_ceiling")
        looks = fan(np.arange(0.0, 360.0, 1.5), (-10.0, -4.0, 1.0, 12.0, 27.0, 41.0, 48.0, 60.0, 80.0))
        for eye in ((0.0, 0.0, 1.65), (4.6, 4.4, 1.65), (-4.9, -4.2, 1.65), (3.9, -4.8, 2.6), (-1.5, 2.2, 6.2)):
            eye = np.array(eye)
            far = seen(faces, eye, looks)
            for look in looks[np.isinf(far)]:
                flat = look[:2]
                along, size = eye[:2] @ flat, flat @ flat
                reach = (-along + math.sqrt(along * along - size * (eye[:2] @ eye[:2] - 7.35**2))) / size
                floor = -eye[2] / look[2] if look[2] < 0.0 else np.inf
                if floor <= reach + 0.02:
                    continue
                east, north, high = eye + look * reach
                in_arch = high < 2.65 and ((abs(north) < 1.3 and east > 0.0) or (abs(east) < 1.3 and north < 0.0))
                self.assertTrue(in_arch, (eye, east, north, high))

    def test_wall_and_ceiling_leave_no_slit_at_any_height(self):
        faces = self.drawn(ROUND, "town_round_wall", "town_round_wall_arched", "town_chamber_ceiling")
        turns = np.radians(np.arange(0.3, 360.0, 2.3))
        heights_up = np.concatenate((np.arange(2.7, 6.6, 0.1), np.arange(6.6, 7.0, 0.004)))
        spots = np.array([(7.35 * math.cos(t), 7.35 * math.sin(t), h) for h in heights_up for t in turns])
        for eye in ((0.0, 0.0, 1.65), (4.6, 4.4, 1.65), (-4.9, -4.2, 1.65)):
            self.assertTrue(np.isfinite(seen(faces, np.array(eye), spots - eye)).all(), eye)

    def test_the_ceiling_hangs_under_the_vault_of_the_kit_everywhere(self):
        spots = np.array([(x, y) for x in np.arange(-7.34, 7.35, 0.08) for y in np.arange(-7.34, 7.35, 0.08) if math.hypot(x, y) < 7.34])
        high = heights(self.drawn(ROUND, "town_chamber_ceiling"), spots, (0, 1, 2))
        self.assertTrue(np.isfinite(high).all())
        for across in spots.T:
            self.assertGreater((kit_vault(across, self.rooms[ROUND]["ceiling_rise"]) - high).min(), 0.01)

    def test_the_inner_wall_is_round(self):
        faces = self.drawn(ROUND, "town_round_wall", "town_round_wall_arched")
        for high in (0.4, 3.0, 5.0, 6.7):
            turns = np.arange(0.5, 360.0, 3.0)
            walled = turns[(np.minimum(np.abs(turns - 90.0), np.abs(turns - 180.0)) > 12.0) | (high > 2.65)]
            far = seen(faces, np.array((0.0, 0.0, high)), fan(walled, (0.0,)))
            self.assertTrue(np.isfinite(far).all())
            self.assertLess(np.ptp(far), 0.06)

    def test_the_ceiling_is_flat_at_its_height_with_the_square_opening_free(self):
        faces = self.drawn(ROUND, "town_chamber_ceiling")
        spots = np.array([(x, y) for x in np.arange(-6.2, 6.21, 0.4) for y in np.arange(-6.2, 6.21, 0.4) if math.hypot(x, y) < 6.25])
        high = heights(faces, spots, (0, 1, 2))
        opening = np.abs(spots - (-4.72, 5.05)).max(axis=1)
        self.assertTrue(np.allclose(high[opening > 1.05], 7.6, atol=0.02))
        self.assertTrue((high[opening < 0.95] > 7.75).all())
        self.assertTrue((opening < 0.95).any())

    def test_both_arches_let_a_body_through(self):
        for side in ("south", "east"):
            self.assertGreaterEqual(self.open_across(side, self.drawn(ROUND)), BODY, side)
        self.assertLess(self.open_across("south", self.drawn(ROUND)), self.open_across("east", self.drawn(ROUND)) - 0.5)

    def test_the_low_ceiling_leaves_headroom_in_the_middle_and_none_at_the_edge(self):
        faces = self.drawn(NOOK, "town_low_dome")
        for reach, least, most in ((0.0, 3.1, 3.3), (3.0, 2.8, 3.2), (6.5, 1.8, 2.6), (7.3, 0.4, 1.6)):
            turns = np.radians(np.arange(2.0, 360.0, 7.0))
            high = heights(faces, np.column_stack((np.cos(turns), np.sin(turns))) * reach, (0, 1, 2))
            self.assertGreaterEqual(high[np.isfinite(high)].min(), least, reach)
            self.assertLessEqual(high.min(), most, reach)
        ways = heights(faces, np.array(((1.07, 0.86), (4.75, 3.05), (4.0, 2.4), (5.5, 3.7))), (0, 1, 2))
        self.assertGreater(ways.min(), 2.3)

    def test_the_chest_stands_under_the_low_ceiling_and_off_the_trapdoor(self):
        chest = self.drawn(NOOK, "m1119_dwarven_chest").reshape(-1, 3)
        over = heights(self.drawn(NOOK, "town_low_dome"), chest[:, :2], (0, 1, 2))
        self.assertTrue((over > chest[:, 2] + 0.5).all())
        self.assertGreater(np.linalg.norm(chest[:, :2] - (4.75, 3.05), axis=1).min(), 2.5)
        self.assertIn("chest", self.rooms[NOOK]["suppress"])

    def test_a_ceiling_and_its_walls_are_seen_from_inside_only(self):
        for room, name in ((ROUND, "town_chamber_ceiling"), (NOOK, "town_low_dome"), (MICA, "town_mica_ceiling")):
            self.assertLessEqual(normals(self.drawn(room, name))[:, 2].max(), 1e-6, name)

    def test_the_brackets_hang_in_pairs_clear_of_the_doors_and_over_the_heads(self):
        for room, pairs in ((BRACKETS, 4), (MICA, 2)):
            by_side: dict[str, list[float]] = {}
            for line in self.lines(room, "town_empty_bracket"):
                by_side.setdefault(line["side"], []).append(line["along"])
                spots = placed(line, self.pieces).reshape(-1, 3)
                self.assertGreater(spots[:, 2].min(), 2.0)
                self.assertGreater(np.abs(spots[:, 1 if line["side"] in ("east", "west") else 0]).min(), 1.8)
            self.assertIn("east", by_side)
            for side, along in by_side.items():
                self.assertEqual(len(along), pairs)
                self.assertTrue(np.allclose(sorted(along), sorted(1.0 - a for a in along)), side)
            self.assertEqual(sorted(by_side["east"]), sorted(by_side["west"]))

    def test_nothing_new_burns(self):
        kinds = read("data/props/rules.json")["kinds"]
        for room in (ROUND, NOOK, BRACKETS, MICA):
            for line in self.lines(room):
                self.assertFalse({"light", "lit", "flame"} & set(kinds.get(line["prop"], {})), line["prop"])
                self.assertNotIn(line["prop"], ("torch", "lamp", "lantern", "candle", "brazier", "sconce", "fire"))

    def test_the_drops_hang_sparsely_and_mostly_in_the_east(self):
        east = west = 0
        for line in self.lines(BRACKETS, "town_ceiling_beads", "town_ceiling_beads_few"):
            row = self.pieces[line["pieces"][0]]
            self.assertEqual((line["anchor"], line["drop"]), ("ceiling", 0.0))
            self.assertLess(line["height"], 0.12)
            self.assertLessEqual(max(map(abs, line["at"])) + max(row["width"], row["depth"]), 7.0)
            east, west = east + (line["at"][0] > 0) * row["width"], west + (line["at"][0] < 0) * row["width"]
        self.assertGreater(east, 2.0 * west)
        self.assertGreater(west, 0.0)

    def test_smooth_slabs_lie_on_every_wall_the_floor_and_the_ceiling(self):
        spots = np.array([(x, y) for x in np.arange(-7.2, 7.21, 0.31) for y in np.arange(-7.2, 7.21, 0.31)])
        floor, over = (heights(self.drawn(MICA, name), spots, (0, 1, 2)) for name in ("town_mica_floor", "town_mica_ceiling"))
        self.assertTrue(np.isfinite(floor).all() and np.isfinite(over).all())
        self.assertLess(np.ptp(floor), 0.03)
        self.assertGreater(over.min(), 4.0)
        bands = self.lines(MICA, "town_mica_band")
        self.assertEqual({line["side"] for line in bands}, set(WAYS))
        self.assertGreaterEqual(min(placed(line, self.pieces)[..., 2].min() for line in bands), 2.7)

    def test_no_face_lies_so_near_the_floor_that_it_flickers(self):
        for room in (ROUND, NOOK, MICA):
            faces = self.drawn(room, *{line["pieces"][0] for line in self.lines(room) if line["pieces"][0].startswith("town_")})
            up = normals(faces)
            flat = (up[:, 2] > 0.95 * np.linalg.norm(up, axis=1)) & (np.linalg.norm(up, axis=1) > 1e-8)
            high = faces[flat][..., 2].max(axis=1)
            self.assertFalse(((high > -FLOOR_GAP) & (high < FLOOR_GAP)).any(), room)


if __name__ == "__main__":
    unittest.main()
