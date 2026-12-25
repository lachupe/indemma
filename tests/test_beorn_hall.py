from __future__ import annotations

import json
import os
import unittest

from tools.house_lab import beorn_hall as hall

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CELL = 16.0
GROUND_AT = (509.0, -65.25)
LAYOUT_ROOMS = {"9705": "mume:714704", "9706": "mume:15896248", "103153": "mm:103153"}
EPS = 1e-3
MOVABLE = ("felled_oak", "lopped_branch", "axe_hack", "hearth", "hearth_stone", "bench", "platform", "bed", "porch_post", "branch_stub")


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
            self.assertNotIn(row["part"], ("door", "door_leaf", "window", "shutter", "chimney", "sign", "gate_arch", "portal", "door_frame"), row["key"])
            self.assertNotIn(row["material"], ("iron", "wrought_iron", "brass", "glass", "home_stone", "rubble"), row["key"])
        self.assertEqual(hall.plan()["leaf_kind"], "none")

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

    def test_the_stored_row_is_what_the_rule_makes(self) -> None:
        with open(os.path.join(ROOT, "data", "house_kit", "outer_crowns.json"), encoding="utf-8") as handle:
            stored = json.load(handle)["spaces"][hall.SPACE]
        self.assertEqual(stored, json.loads(json.dumps(hall.plan())))


if __name__ == "__main__":
    unittest.main()
