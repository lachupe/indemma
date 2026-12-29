from __future__ import annotations

import itertools
import json
import math
import os
import unittest

from tools.house_lab import beorn_hall as hall
from tools.house_lab import outer_crowns

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CELL = 16.0
GROUND_AT = (509.0, -65.25)
LAYOUT_ROOMS = {"9705": "mume:714704", "9706": "mume:15896248", "103153": "mm:103153"}
EPS = 1e-3
MOVABLE = ("felled_oak", "lopped_branch", "axe_hack", "hearth", "hearth_stone", "bench", "platform", "bed", "porch_post", "branch_stub", "wood_chip")


def layout_rect(room: str) -> tuple[float, float, float, float]:
    with open(os.path.join(ROOT, "data", "overlays", "layout_hand.json"), encoding="utf-8") as handle:
        row = json.load(handle)["rooms"][LAYOUT_ROOMS[room]]
    at, size = row["local"]["at"], row["size"]["cells"]
    x, z = (at[0] - GROUND_AT[0]) * CELL, -(at[1] - GROUND_AT[1]) * CELL
    return x - size[0] * CELL / 2, x + size[0] * CELL / 2, z - size[1] * CELL / 2, z + size[1] * CELL / 2


def footprint(row: dict) -> tuple[float, float, float, float]:
    spots = hall.corners(row)
    return min(p[0] for p in spots), max(p[0] for p in spots), min(p[2] for p in spots), max(p[2] for p in spots)


def all_rows() -> list[dict]:
    return hall.exterior() + hall.interior()


class BeornHallTest(unittest.TestCase):
    def test_rooms_match_the_layout(self) -> None:
        want = {"9705": (-8.0, 8.0, -12.0, -2.0), "9706": (-8.0, 8.0, -2.0, 8.0), "103153": (-12.0, 12.0, 8.0, 12.0)}
        for room, rect in want.items():
            for got, expected in zip(layout_rect(room), rect, strict=True):
                self.assertAlmostEqual(got, expected, places=3, msg=room)

    def test_wings_are_four_wide_and_twenty_long(self) -> None:
        self.assertEqual(hall.WING_OUT - hall.WING_IN, 4.0)
        self.assertEqual(hall.HALL_SOUTH + 12.0, 20.0)

    def test_everything_stands_inside_the_ground(self) -> None:
        for row in all_rows():
            x0, x1, z0, z1 = footprint(row)
            self.assertGreaterEqual(x0, -12.0 - EPS, row["key"])
            self.assertLessEqual(x1, 12.0 + EPS, row["key"])
            self.assertGreaterEqual(z0, -12.0 - EPS, row["key"])
            self.assertLessEqual(z1, 12.0 + EPS, row["key"])

    def test_nothing_stands_on_a_way_or_a_room_middle(self) -> None:
        for row in all_rows():
            key = row["key"]
            if not (row["part"] in MOVABLE or key.startswith(("pillar", "porch/post", "courtyard"))):
                continue
            x0, x1, _z0, _z1 = footprint(row)
            self.assertFalse(x0 < hall.KEEP_CLEAR - EPS and x1 > -hall.KEEP_CLEAR + EPS, key)

    def test_the_wings_are_closed_scenery(self) -> None:
        for row in hall.exterior():
            if row["part"] == "door_leaf":
                self.assertIn(row["key"].split("/")[1], hall.BAYS)
                self.assertEqual(row["way"], hall.BAYS[row["key"].split("/")[1]]["way"])
            else:
                self.assertNotIn(row["part"], ("door", "window", "shutter", "chimney", "sign", "gate_arch", "portal", "door_frame"), row["key"])
            self.assertNotIn(row["material"], ("iron", "wrought_iron", "brass", "glass", "home_stone", "rubble"), row["key"])
        self.assertEqual(hall.plan()["leaf_kind"], "kit")
        self.assertEqual(sum(row["part"] == "door_leaf" for row in hall.exterior()), len(hall.BAYS))

    def test_no_archway_and_no_stone_ceiling(self) -> None:
        for row in all_rows():
            self.assertNotIn("arch", row["part"])
            self.assertNotIn(row["material"], ("tile", "white_tile", "ashlar", "cut_stone"))

    def test_the_hearth_keeps_the_middle_clear(self) -> None:
        (cx, _cz), (w, _d) = hall.HEARTH["centre"], hall.HEARTH["size"]
        self.assertGreaterEqual(abs(cx) - w / 2, hall.KEEP_CLEAR - EPS)

    def test_smoke_opening_lies_over_the_hearth(self) -> None:
        (cx, _cz), (w, _d) = hall.HEARTH["centre"], hall.HEARTH["size"]
        self.assertLessEqual(hall.LOUVRE_X[0], cx - w / 2 + 0.5)
        self.assertGreaterEqual(hall.LOUVRE_X[1], cx + w / 2 - 0.5)

    def test_levels_of_detail_are_named(self) -> None:
        details = {row.get("detail", hall.WHOLE) for row in all_rows()}
        self.assertEqual(details, {hall.NEAR, hall.MIDDLE, hall.WHOLE})

    def test_every_part_and_material_is_the_kits(self) -> None:
        with open(os.path.join(ROOT, "data", "house_kit", "materials.json"), encoding="utf-8") as handle:
            materials = json.load(handle)["materials"]
        with open(os.path.join(ROOT, "data", "house_kit", "parts.json"), encoding="utf-8") as handle:
            pieces = json.load(handle)["pieces"]
        for row in all_rows():
            self.assertIn(row["material"], materials, row["key"])
            if row["shape"] == "anchor":
                self.assertIn(row["part"], pieces, row["key"])

    def test_the_logs_are_uneven_and_not_the_glossy_orange(self) -> None:
        walls = [row for row in hall.exterior() if row["key"].startswith("wall/") and row["part"] == hall.LOG]
        self.assertEqual({row["material"] for row in walls}, {"home_timber"})
        self.assertGreater(len({row["size"][1] for row in walls}), 20)
        self.assertGreater(max(row["size"][1] for row in walls) - min(row["size"][1] for row in walls), 0.08)
        self.assertGreater(len({row["yaw"] for row in walls}), 20)
        self.assertEqual([row for row in all_rows() if row["part"] == "log_knot"], [])
        for row in all_rows():
            self.assertNotEqual(row["material"], "home_log", row["key"])

    def test_the_roof_is_many_narrow_boards_in_courses(self) -> None:
        boards = [row for row in hall.exterior() if row["part"] == "roof_board"]
        self.assertGreater(len(boards), 500)
        for row in boards:
            self.assertLessEqual(min(row["size"][0], row["size"][2]), 0.4, row["key"])
        lowest = {row["size"][2] for row in boards if row["key"].startswith("roof/hall-north") and row["key"].endswith("/0")}
        self.assertGreater(len(lowest), 10)

    def test_the_lantern_stands_on_the_ridge(self) -> None:
        rows = {row["key"]: row for row in hall.exterior()}
        for i in range(2):
            for j in range(2):
                post = rows[f"louvre/post/{i}/{j}"]
                self.assertLess(post["origin"][1] - post["size"][0] / 2, hall.RIDGE_HALL - 0.5)
                self.assertGreater(post["origin"][1] + post["size"][0] / 2, hall.RIDGE_HALL + 0.5)
                self.assertGreaterEqual(post["size"][1], 0.28)
        roof = rows["louvre/roof"]
        post_top = max(rows[f"louvre/post/{i}/{j}"]["origin"][1] + 1.0 for i in range(2) for j in range(2))
        self.assertLess(roof["origin"][1] - roof["size"][1] / 2 - post_top, 0.2)
        self.assertEqual([k for k in rows if k.startswith("roof/hall-north/slab")], ["roof/hall-north/slab"])

    def test_the_felled_oak_has_bark_a_wedge_stubs_and_chips(self) -> None:
        keys = [row["key"] for row in hall.exterior()]
        self.assertEqual(len([k for k in keys if k.startswith("courtyard/trunk/stub/")]), 5)
        self.assertIn("courtyard/trunk/wedge", keys)
        self.assertGreaterEqual(len([k for k in keys if k.startswith("courtyard/chip/")]), 10)
        trunk = [row for row in hall.exterior() if row["part"] == "felled_oak"]
        self.assertEqual(len(trunk), 1)
        row = trunk[0]
        self.assertEqual((row["shape"], row["material"]), ("hull", "oak_bark"))
        self.assertEqual(len(row["face_uv"]), len(row["faces"]))
        for face, marks in zip(row["faces"], row["face_uv"], strict=True):
            self.assertEqual(len(marks), len(face))
            self.assertTrue(all(0 <= value <= 1 for pair in marks for value in pair))
        left, right, *wrap = row["face_uv"]
        self.assertLess(max(u for u, _ in left), min(u for u, _ in right))
        self.assertLess(max(v for strip in wrap for _, v in strip), min(v for _, v in left + right))
        for strip, after in itertools.pairwise(wrap):
            self.assertEqual(strip[1:3], [after[0], after[3]])
        self.assertGreater(wrap[-1][1][1] - wrap[0][0][1], 0.65)
        self.assertGreater(wrap[0][3][0] - wrap[0][0][0], 0.95)
        self.assertGreaterEqual(row["size"][1], 1.2)
        self.assertLessEqual(row["size"][1], 1.3)
        self.assertGreaterEqual(row["size"][2], 1.2)
        self.assertLessEqual(row["size"][2], 1.3)
        self.assertNotIn("detail", row)

    def test_bark_reaches_the_branches_and_the_stubs_join_the_trunk(self) -> None:
        pieces = [p for p in hall.exterior() if p["key"].startswith(("courtyard/branch/", "courtyard/trunk/stub/"))]
        self.assertEqual(len(pieces), 8)
        radius = hall.TRUNK["radius"]
        for piece in pieces:
            self.assertEqual(piece["material"], "oak_bark")
            self.assertEqual(len(piece["face_uv"]), len(piece["faces"]))
            if piece["part"] == "branch_stub":
                _, y, z = piece["origin"]
                _, dy, dz = hall.turned((piece["size"][0] / 2, 0, 0), 0, piece["yaw"], piece["roll"])
                depths = [math.hypot(y - radius + sign * dy, z - hall.TRUNK["z"] + sign * dz) for sign in (-1, 1)]
                self.assertLess(min(depths), radius - 0.1)
                self.assertGreater(max(depths), radius + 0.1)
            else:
                points = hall.corners(piece)
                self.assertAlmostEqual(min(y for _, y, _ in points), 0.0, delta=0.001)
                self.assertGreater(min(z for _, _, z in points), hall.TRUNK["z"] + radius)

    def test_the_game_row_holds_no_second_interior(self) -> None:
        with open(os.path.join(ROOT, "data", "house_kit", "outer_crowns.json"), encoding="utf-8") as handle:
            stored = json.load(handle)["spaces"][hall.SPACE]
        inside = {row["key"].split("/")[0] for row in hall.interior()}
        self.assertFalse(inside & {row["key"].split("/")[0] for row in stored["placements"]})
        self.assertFalse(inside & {row["key"].split("/")[0] for row in stored["shut"]})
        self.assertEqual(hall.lab_plan()["placements"][: len(stored["placements"])], stored["placements"])

    def test_the_boards_lie_on_top_of_every_roof_slab(self) -> None:
        rows = {row["key"]: row for row in hall.exterior()}
        for key, across in (("hall-north", 2), ("hall-south", 2), ("wing-west/outer", 0), ("wing-west/inner", 0), ("wing-east/outer", 0), ("wing-east/inner", 0)):
            slab = rows[f"roof/{key}/slab" if across == 2 else f"roof/{key}"]
            corners = [[slab["origin"][k] + point[k] for k in range(3)] for point in slab["points"]]
            foot, ridge, over = corners[0], corners[1], corners[2]
            slope = math.atan2(ridge[1] - foot[1], ridge[across] - foot[across])
            away = (-math.sin(slope), math.cos(slope)) if math.cos(slope) > 0 else (math.sin(slope), -math.cos(slope))
            thick = (over[across] - foot[across]) * away[0] + (over[1] - foot[1]) * away[1]
            self.assertAlmostEqual(hall.SLAB, thick, places=3, msg=key)
            strip = rows[f"roof/{key}/board/strip/0" if across == 2 else f"roof/{key}-board/strip/0"]["origin"]
            proud = (strip[across] - foot[across]) * away[0] + (strip[1] - foot[1]) * away[1]
            self.assertAlmostEqual(hall.SLAB + 0.012, proud, places=3, msg=key)

    def test_the_stored_row_is_what_the_rule_makes(self) -> None:
        with open(os.path.join(ROOT, "data", "house_kit", "outer_crowns.json"), encoding="utf-8") as handle:
            stored = json.load(handle)["spaces"][hall.SPACE]
        self.assertEqual(stored, json.loads(json.dumps(hall.plan())))


def fits_the_round_part(row: dict) -> bool:
    with open(os.path.join(ROOT, "data", "house_kit", "parts.json"), encoding="utf-8") as handle:
        low, high = json.load(handle)["pieces"][hall.LOG]["size"]
    size = row["size"]
    laid = (max(size[0], size[1]), min(size[0], size[1]), size[2])
    return all(lo - EPS <= v <= hi + EPS for v, lo, hi in zip(laid, low, high, strict=True))


class RoundWallTest(unittest.TestCase):
    def test_every_wall_course_is_the_round_trunk_part(self) -> None:
        rows = hall.exterior()
        courses = [row for row in rows if row["key"].startswith("wall/")]
        self.assertGreater(len(courses), 100)
        for row in courses:
            self.assertEqual((row["shape"], row["part"], row["material"]), ("anchor", hall.LOG, "home_timber"), row["key"])
            self.assertTrue(fits_the_round_part(row), row["key"])
            self.assertIn(row["colour"], hall.BARK, row["key"])

    def test_gable_logs_posts_lintels_and_beams_are_the_round_part_too(self) -> None:
        rows = hall.exterior()
        round_ones = [row for row in rows if row["key"].split("/")[0] in ("gable", "doorbay", "porch") and row["part"] == hall.LOG]
        self.assertGreater(len(round_ones), 30)
        for row in round_ones:
            self.assertTrue(fits_the_round_part(row), row["key"])
        for prefix in ("porch/post/", "porch/rail/", "porch/beam/", "porch/cheek/"):
            self.assertTrue([row for row in rows if row["key"].startswith(prefix)], prefix)
            for row in rows:
                if row["key"].startswith(prefix):
                    self.assertEqual((row["shape"], row["part"]), ("anchor", hall.LOG), row["key"])

    def test_no_flat_box_stands_in_a_wall(self) -> None:
        for row in hall.exterior():
            top = row["key"].split("/")[0]
            if row["shape"] == "anchor" and row["part"] != hall.LOG:
                self.assertNotIn(top, ("wall", "gable", "doorbay"), row["key"])
            if top in ("wall", "gable", "doorbay") and row["part"] != hall.LOG:
                self.assertTrue(row["key"].endswith("/fill") or row["key"].startswith("chink/") or row["part"] in ("door_leaf", "door_panel", "door_bar"), row["key"])

    def test_chinking_and_gable_fills_are_dark_and_sit_behind(self) -> None:
        rows = hall.exterior()
        chinks = [row for row in rows if row["key"].startswith("chink/")]
        fills = [row for row in rows if row["key"].startswith("gable/") and row["key"].endswith("/fill")]
        self.assertGreater(len(chinks), 4)
        self.assertGreater(len(fills), 2)
        for row in chinks:
            self.assertEqual(row["colour"], hall.CHINK, row["key"])
        for row in fills:
            self.assertEqual(row["colour"], hall.GABLE_FILL, row["key"])

    def test_gable_rows_run_to_just_under_the_ridge(self) -> None:
        rows = [row for row in hall.exterior() if row["key"].startswith("gable/") and row["part"] == hall.LOG]
        for name in ("west-north", "west-south", "east-north", "east-south", "hall-west", "hall-east"):
            mine = sorted((row for row in rows if row["key"].startswith(f"gable/{name}/")), key=lambda row: row["origin"][1])
            self.assertGreaterEqual(len({row["origin"][1] for row in mine}), 2 if "-" in name and not name.startswith("hall") else 5, name)
            levels = sorted({row["origin"][1] for row in mine})
            self.assertEqual({round(b - a, 3) for a, b in itertools.pairwise(levels)}, {hall.LOG_STEP}, name)
            self.assertGreater(mine[-1]["origin"][1] + hall.LOG_RADIUS, hall.RIDGE_HALL - 1.0 if name.startswith("hall") else hall.RIDGE_WING - 1.0, name)

    def test_the_middle_roof_tones_stay_close(self) -> None:
        tones = [[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in hall.STRIPS]
        for channel in range(3):
            self.assertLessEqual(max(t[channel] for t in tones) - min(t[channel] for t in tones), 12)

    def test_the_middle_level_has_board_strips_in_several_tones(self) -> None:
        strips = [row for row in hall.exterior() if row["part"] == "roof_strip"]
        self.assertGreater(len(strips), 10)
        self.assertEqual({row["detail"] for row in strips}, {hall.MIDDLE})
        self.assertGreaterEqual(len({row["colour"] for row in strips}), 3)
        self.assertLessEqual({row["colour"] for row in strips}, set(hall.STRIPS))


class DoorBayTest(unittest.TestCase):
    def test_each_bay_is_a_square_opening_of_the_size_the_map_holds(self) -> None:
        self.assertEqual((hall.DOOR_WIDTH, hall.DOOR_HEIGHT), (2.95, 3.5))
        rows = {row["key"]: row for row in hall.exterior()}
        for name in hall.BAYS:
            lintel = rows[f"doorbay/{name}/lintel"]
            self.assertEqual((lintel["pitch"], lintel.get("roll", 0.0)), (0.0, 0.0))
            self.assertAlmostEqual(lintel["origin"][1] - lintel["size"][1] / 2, hall.DOOR_HEIGHT, places=3)
            jambs = [rows[f"doorbay/{name}/jamb/{i}"] for i in range(2)]
            self.assertAlmostEqual(abs(jambs[0]["origin"][0] - jambs[1]["origin"][0]) - jambs[0]["size"][1] / 2 - jambs[1]["size"][1] / 2, hall.DOOR_WIDTH, delta=0.12)
            for jamb in jambs:
                self.assertAlmostEqual(jamb["size"][0], hall.DOOR_HEIGHT, places=3)
        for key in rows:
            self.assertNotIn("arch", key)

    def test_the_wall_logs_leave_the_bay_open(self) -> None:
        for row in hall.exterior():
            parts = row["key"].split("/")
            if parts[0] == "wall" and parts[1] in hall.BAY_WALLS and len(parts) == 4:
                x0, x1, _z0, _z1 = footprint(row)
                self.assertFalse(x0 < hall.DOOR_WIDTH / 2 - EPS and x1 > -hall.DOOR_WIDTH / 2 + EPS, row["key"])

    def test_the_shut_twins_name_hidden_ways_and_fill_the_bay(self) -> None:
        twins = hall.plan()["shut"]
        for name, bay in hall.BAYS.items():
            mine = [twin for twin in twins if twin["key"].startswith(f"doorbay/{name}/shut")]
            self.assertEqual(len(mine), hall.COURSES)
            first = next(twin for twin in mine if twin["key"] == f"doorbay/{name}/shut")
            self.assertEqual(len([twin for twin in mine if "way" in twin]), 1)
            self.assertEqual(first["way"], bay["way"])
            x0, x1, _z0, _z1 = footprint(first)
            self.assertLessEqual(x0, -hall.DOOR_WIDTH / 2)
            self.assertGreaterEqual(x1, hall.DOOR_WIDTH / 2)
            self.assertEqual(sorted(round(twin["origin"][1], 2) for twin in mine), sorted(round(hall.LOG_FIRST + c * hall.LOG_STEP, 2) for c in range(hall.COURSES)))
            self.assertTrue(all(twin["material"] == "home_timber" for twin in mine))

    def test_outer_regeneration_keeps_the_authored_hall(self) -> None:
        self.assertEqual(outer_crowns.authored_crowns()[hall.SPACE], hall.plan())


if __name__ == "__main__":
    unittest.main()
