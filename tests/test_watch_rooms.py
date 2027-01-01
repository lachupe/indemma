# tier: fast
# guards: tools/house_lab/watch_rooms.py data/house_kit/watch_rooms.json tools/house_lab/tower_bodies.py tools/house_lab/black_chambers.py
import json
import unittest
from unittest.mock import patch

from bake.side_plan import side_hand
from tools.house_lab import tower_bodies as towers
from tools.house_lab import watch_rooms

SIDES = list(towers.SIDES)
SLATE = ["cut_stone", "747a80"]


def profile(faces, at, width, sill, height):
    return {"finish": SLATE, "windows": {"faces": faces, "centres": at, "width": width, "sill": sill, "height": height}}


def stack(profiles):
    rooms = {}
    for level, stable in enumerate(profiles):
        deck = profiles[stable].get("battlements")
        at = ("watch", 0, 0, level)
        rooms[at] = towers.Room(str(level + 1), "Battlements of a Tower" if deck else "Guard Tower", cell=at[1:], frame=at[0], stable=stable,
                                key="" if deck else "1", roofed=not deck, ways=frozenset({"south"} if not level else ()), flights=frozenset({"up", "down"}))
    with patch.object(watch_rooms, "profiles", return_value=profiles):
        return towers.plans(rooms)[0]


def clear(rows, side, at, height):
    dx, dy = towers.STEPS[side]
    axis = 0 if dy else 2
    for row in rows:
        box = towers.extent(row)
        far = max(v * (dx or -dy) for v in box[2 - axis])
        if far < towers.OUTER - towers.THICK - 0.3:
            continue
        if box[1][0] < height < box[1][1] and box[axis][0] < at < box[axis][1]:
            return False
    return True


class WatchRooms(unittest.TestCase):
    def test_splays_are_holes_in_masonry_on_every_copy_of_the_storey(self):
        lower = profile(["north", "east", "west"], [-3.65, 3.65], 0.22, 2.67, 1.18)
        lower["furnishing"] = "sentry"
        upper = profile(SIDES, [0], 1, 0.98, 1.9)
        for plan in stack({"lower": lower, "upper": upper}).values():
            rows = plan["placements"]
            base = -plan["storey"] * towers.LEVEL_HEIGHT
            self.assertTrue(any(row["part"] == "tower_fresco" for row in rows))
            self.assertFalse(any(row["part"] == "tower_slit" for row in rows))
            for side in SIDES:
                for at in (-3.65, 3.65):
                    self.assertEqual(clear(rows, side, at, base + 3.1), side != "south")
                    self.assertFalse(clear(rows, side, at, base + 2.0))
                eye = base + towers.LEVEL_HEIGHT + 1.65
                self.assertTrue(clear(rows, side, 0, eye))
                self.assertFalse(clear(rows, side, 0.58, eye))
                self.assertFalse(clear(rows, side, 0, eye - 1.1))
            self.assertTrue(clear(rows, "south", 0, base + 1.6))

    def test_looking_down_from_open_battlements_keeps_the_chamber_window(self):
        plans = stack({"base": {"finish": SLATE}, "chamber": profile(["south"], [0], 0.32, 1.14, 2.18), "deck": {"finish": SLATE, "battlements": "twisted"}})
        for plan in plans.values():
            rows = plan["placements"]
            height = (1 - plan["storey"]) * towers.LEVEL_HEIGHT + 1.7
            self.assertEqual([side for side in SIDES if clear(rows, side, 0, height)], ["south"])
            if plan["storey"] != 1:
                self.assertTrue(any(row["part"] == "tower_tooth" for row in rows))
                self.assertFalse(any(row["part"] == "tower_roof" for row in rows))

    def test_doors_and_corners_keep_their_clearance(self):
        windows = profile(["east"], [-3.9, 0, 3.9], 1, 1, 2)["windows"]
        self.assertEqual(watch_rooms.openings(windows, "east", (-4, 4), [(-2, 2)]), [])

    def test_authored_closed_sides_are_held_by_their_body(self):
        held = side_hand.held_sides(str(towers.ROOT / "data/overlays"))
        data = json.loads(towers.TABLE_PATH.read_text())["crowns"]
        for plan in data.values():
            if not any(row["part"] == "tower_splay" for row in plan.get("placements", [])):
                continue
            walls = [row for row in plan["placements"] if row["part"] in ("tower_wall", "tower_breast")]
            for room in plan["rooms"]:
                for side in SIDES:
                    if clear(walls, side, 0, 0.6):
                        self.assertNotIn((room, side), held)
                    else:
                        self.assertIn((room, side), held)
