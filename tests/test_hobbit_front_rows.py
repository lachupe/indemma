"""The six patterns a hill home's front can take, all made from the same parts by the rows of its `hewn` table."""
from __future__ import annotations

import copy
import json
import math
import unittest

import numpy as np

from tools.house_lab import hobbit_front, hobbit_parts

TABLE = json.loads(hobbit_parts.TABLE.read_text(encoding="utf-8"))
TABLE["openings"] |= {"window-broad": {"kind": "circle", "half": 0.58, "high": 1.16}}
FIRST = TABLE["houses"]["modest-hole-timber"]
NEAR, MIDDLE, FAR = hobbit_parts.LEVELS
MOST = 19000


def stones(cheek: float, foot: float, **more: object) -> dict:
    return {"cheek": cheek, "foot": foot, "rise": [cheek - 0.5, 0.7], "far_cheeks": [-cheek, cheek], "far_feet": [], **more}


def home(bank: dict, hewn: dict, flue: list, **hill: object) -> dict:
    made = copy.deepcopy(FIRST)
    made["bank"] |= bank
    made["bank"]["hill"] |= {"shoulder": [[x, z, low + 0.2, 1.0] for x, z, low, _ in flue], **hill}
    made["hewn"], made["flue"] = hewn, flue
    return made


def mirrored() -> dict:
    hewn = FIRST["hewn"]
    other = {"posts": [[-x, -lean] for x, lean in reversed(hewn["posts"])], "beam": hewn["beam"], "braces": [[[-x, y] for x, y in brace] for brace in hewn["braces"]],
             "heads": [[-x, drop] for x, drop in hewn["heads"]], "stones": stones(2.1, 0.6)}
    return home({"front": [["door-round", 1.0, 0.14], ["window-round", -1.45, 0.85]]}, other, [[-1.4, -2.6, 2.9, 4.2]], aside=-0.84)


HOMES = {
    "first": FIRST,
    "mirrored": mirrored(),
    "door in the middle": home({"half": 2.6, "bend": 1.5, "level_to": 1.9, "front": [["window-small", -1.96, 0.98], ["door-round", 0.0, 0.14], ["window-small", 1.96, 0.98]]},
                               {"posts": [[-2.75, 0.0], [2.75, 0.0]], "beam": [0.25, 0.235], "braces": [], "heads": [], "stones": stones(2.55, 0.34)}, [[0.1, -3.0, 2.75, 4.05]], aside=0.0),
    "two broad windows": home({"half": 3.15, "top": 3.0, "level_to": 2.16, "front": [["door-round", -1.55, 0.14], ["window-broad", 0.62, 0.86], ["window-broad", 2.25, 0.86]]},
                              {"posts": [[-3.2, 0.0], [3.2, 0.0]], "beam": [0.3, 0.25], "carved": [-2.1, -0.5, 0.5, 2.1], "braces": [], "heads": [[0.0, 0.3]], "pads": 1.25, "stones": stones(2.95, 0.34)},
                              [[1.7, -2.8, 3.2, 4.5], [-2.0, -3.2, 3.1, 4.25]], wide=5.6, crown=3.5, aside=0.4),
    "worn": home({"level_to": 2.0}, {"posts": [[-2.5, 0.0], [2.46, -0.2]], "beam": [0.27, 0.235], "braces": [], "heads": [[-2.5, 0.24]], "pot": False, "shutters": [[0, -1, 9.0]], "weeds": [[-3.0, 0.3], [1.3, 0.3]],
                                     "stones": stones(1.95, 0.78, bare=[[0.55, 2.05, 0.42]])}, FIRST["flue"]),
    "boards": home({"half": 2.6, "bend": 1.5, "level_to": 2.0, "front": [["door-round", 0.0, 0.14], ["window-round", -2.0, 0.86], ["window-round", 2.0, 0.86]]},
                   {"posts": [[-2.8, 0.0], [2.8, 0.0]], "beam": [0.27, 0.235], "braces": [], "heads": [], "boards": [[-2.65, -0.9, 0.32], [0.9, 2.65, 0.32]], "stones": stones(2.75, 0.3)},
                   [[-1.7, -2.8, 2.8, 4.1]], aside=0.3),
}


def faces(solids: list) -> int:
    return sum(len(solid.faces) for solid in solids)


def points(solids: list) -> np.ndarray:
    return np.concatenate([np.array(solid.points) for solid in solids])


class FrontRows(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.table = {**TABLE, "houses": HOMES}
        cls.made = {(name, level): (hobbit_parts.walls_of(cls.table, name, level), hobbit_parts.roof_of(cls.table, name, level)) for name in HOMES for level in hobbit_parts.LEVELS}

    def front(self, name: str, level: str = NEAR) -> hobbit_front.Front:
        return hobbit_front.Front(self.table, HOMES[name], level)

    def test_every_front_is_closed_and_light_enough_at_every_level(self) -> None:
        for name in HOMES:
            counts = []
            for level in hobbit_parts.LEVELS:
                walls, roof = self.made[name, level]
                for solid in [*walls, *roof]:
                    solid.settled()
                counts.append(faces(walls) + faces(roof))
            near, middle, far = counts
            self.assertLess(near, MOST, name)
            self.assertLess(middle, near / 3, name)
            self.assertLess(far, middle / 1.8, name)

    def test_every_front_has_its_rings_and_panes_where_its_row_says(self) -> None:
        for name, spec in HOMES.items():
            front = self.front(name)
            self.assertEqual(len(front.windows), sum(bay[0].startswith("window") for bay in spec["bank"]["front"]), name)
            for number, (cx, cy, half) in enumerate(front.windows):
                ring = points(front.light(number)[:-1])
                self.assertLess(np.hypot(ring[:, 0] - cx, ring[:, 1] - cy).max(), half + 0.15, name)
                np.testing.assert_allclose(ring[:, :2].mean(0), (cx, cy), atol=0.05)
            self.assertEqual(faces(hobbit_parts.glass_of(self.table, name)) > 0, bool(front.windows), name)

    def test_no_wall_stands_in_a_window_or_the_door(self) -> None:
        for name in HOMES:
            front = self.front(name)
            held = [*front.stones(), *front.boards(), *front.shutters()]
            for cx, cy, half in [front.door, *front.windows]:
                for solid in held:
                    spots = np.array(solid.points)
                    self.assertGreater(np.hypot(spots[:, 0] - cx, spots[:, 1] - cy).min(), half + 0.05, name)

    def test_a_window_hole_lies_whole_in_a_wall_whose_courses_stay_level(self) -> None:
        for name, spec in HOMES.items():
            if "level_to" not in spec["bank"]:
                continue
            bank = hobbit_parts.Bank(self.table, spec["bank"], NEAR)
            for bay in spec["bank"]["front"]:
                if bay[0].startswith("window"):
                    shape = self.table["openings"][bay[0]]
                    wide, mark = shape["half"] + hobbit_parts.MARGIN, bay[2] + shape["high"] + hobbit_parts.MARGIN
                    self.assertLessEqual(mark, spec["bank"]["level_to"], name)
                    self.assertGreater(min(bank.top(bay[1] - wide), bank.top(bay[1] + wide)), spec["bank"]["level_to"] + 0.1, name)

    def test_the_mirrored_front_has_its_door_and_stack_on_the_other_side(self) -> None:
        one, two = self.front("first"), self.front("mirrored")
        self.assertEqual(one.door[0], -two.door[0])
        self.assertEqual(one.windows[0][0], -two.windows[0][0])
        self.assertLess(points(two.chimney(*HOMES["mirrored"]["flue"][0]))[:, 0].max(), 0.0)

    def test_a_worn_home_has_lost_its_pot_and_grown_weeds(self) -> None:
        flue = FIRST["flue"][0]
        self.assertEqual({solid.surface for solid in self.front("worn").chimney(*flue)}, {"trim"})
        self.assertEqual({solid.surface for solid in self.front("first").chimney(*flue)}, {"trim", "body"})
        self.assertEqual(len(hobbit_front.weeds(self.table, HOMES["worn"], NEAR)), 2)
        self.assertEqual(hobbit_front.weeds(self.table, HOMES["worn"], MIDDLE), [])
        post = np.array(self.front("worn").timbers()[1].points)
        self.assertLess(post[post[:, 1] > 2.0][:, 0].mean(), post[post[:, 1] < 0.4][:, 0].mean() - 0.12)

    def test_boards_stand_between_the_posts_and_under_the_beam(self) -> None:
        for level in hobbit_parts.LEVELS:
            front = self.front("boards", level)
            spots = points(front.boards())
            self.assertGreater(spots[:, 1].min(), 0.3)
            self.assertLess(np.abs(spots[:, 0]).max(), 2.8)
            self.assertLess((spots[:, 1] - [front.bank.top(x) for x in spots[:, 0]]).max(), -0.1)
            self.assertEqual(self.front("first", level).boards(), [])

    def test_a_bed_is_boarded_earth_with_leaves_in_straight_rows_clear_of_the_step(self) -> None:
        spec = copy.deepcopy(FIRST)
        beds = spec["hewn"]["beds"] = [[0.55, 2.95, 1.35, 2.35], [-4.05, -2.5, 0.75, 1.75]]
        for level in hobbit_parts.LEVELS:
            earth = [solid for solid in hobbit_front.soil(self.table, spec, level) if np.array(solid.points)[:, 1].min() < 0.0]
            for (low, high, near, far), solid in zip(beds, earth, strict=True):
                spots = np.array(solid.points)
                self.assertTrue((spots[:, 0] > low).all() and (spots[:, 0] < high).all() and (spots[:, 2] > near).all() and (spots[:, 2] < far).all(), level)
                solid.settled()
            self.assertEqual(hobbit_front.soil(self.table, FIRST, level), [])
            self.assertEqual(len(hobbit_front.Front(self.table, spec, level).beds()), 0 if level == FAR else 4 * len(beds))
        boards = points(hobbit_front.Front(self.table, spec, NEAR).beds())
        step = points(hobbit_front.Front(self.table, spec, NEAR).step())
        clear = (boards[:, 2] > step[:, 2].max() + 0.05) | (boards[:, 0] < step[:, 0].min() - 0.05)
        self.assertTrue(clear.all())

    def test_the_seed_lays_other_stones_in_the_same_wall(self) -> None:
        other = copy.deepcopy(FIRST)
        other["hewn"]["seed"] = "other"
        one, two = (hobbit_front.Front(self.table, spec, NEAR).seeds() for spec in (FIRST, other))
        self.assertFalse(len(one) == len(two) and np.allclose(one, two))

    def test_the_turf_leaves_headroom_over_every_door(self) -> None:
        for name in HOMES:
            front, spots = self.front(name), points(self.made[name, NEAR][1])
            cx, cy, half = front.door
            before = spots[(np.abs(spots[:, 0] - cx) < 0.6) & (spots[:, 2] > -0.1) & (spots[:, 1] > 1.0)]
            self.assertGreater(before[:, 1].min(), cy + math.sqrt(half ** 2 - 0.6 ** 2) + 0.1, name)


if __name__ == "__main__":
    unittest.main()
