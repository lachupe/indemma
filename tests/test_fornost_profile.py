# reads: world
"""The eight town houses of Fornost the profile is made for, built together from their crowns. Only those in whole_forms.json stand in the game: the others are fixtures."""
from __future__ import annotations

import itertools
import json
import unittest
from collections.abc import Mapping
from pathlib import Path
from types import MappingProxyType
from typing import NamedTuple
from unittest import mock

from bake.shared.grid import LEVEL_HEIGHT
from tools.house_lab import checks, fornost_profile, kept_storeys, laid_town, shared_place, whole_houses, whole_plan, whole_record

ROOT = Path(__file__).resolve().parents[1]
SHOP = {"is": "shop", "ours": "a fixture"}
SIDES = {"west": (0, -1), "east": (0, 1), "north": (2, -1), "south": (2, 1)}
LINE, CELL, NEAR, SKIN = 8.0, 16.0, 0.002, 0.004
BAND = (4.15, 4.6)


class Site(NamedTuple):
    key: str
    front: str
    beside: dict[str, list[str]]
    windows: int
    storeys: int
    below: tuple[str, ...] = ()
    free: Mapping[str, tuple[float, float]] = MappingProxyType({})


SITES = {
    "3860": Site("mume:14977637", "east", {"south": ["mume:10578887"], "west": ["mume:14735592"]}, 2, 2),
    "3882": Site("mume:5248595", "south", {"west": ["mume:14619252"], "north": ["116183", "116184"]}, 3, 2),
    "3887": Site("mume:541645", "south", {"north": ["mume:13131583", "mume:15795058"], "east": ["mume:14772997"]}, 2, 2),
    "3888": Site("mume:14772997", "south", {"north": ["mume:2536506"], "west": ["mume:541645"]}, 6, 3, free={"north": (0.0, LINE)}),
    "3924": Site("mume:6778153", "east", {"west": ["mume:12586685"], "north": ["mume:9046332"]}, 6, 3),
    "3925": Site("mume:9046332", "east", {"west": ["mume:10342579"], "south": ["mume:6778153"], "north": ["mume:3695638"]}, 1, 2, free={"north": (-LINE, 0.0)}),
    "3883": Site("mume:14619252", "south", {"east": ["mume:5248595"], "west": ["mume:3509168"], "north": ["mume:11020068"]}, 1, 2, free={"north": (-LINE, 0.0)}),
    "3905": Site("mume:12000361", "north", {"east": ["mume:7731901"]}, 3, 2, below=("south", "west")),
}
PAIRS = (("3883", "3882", (CELL, 0.0), "south"), ("3887", "3888", (CELL, 0.0), "south"), ("3925", "3924", (0.0, CELL), "east"))


def way(front: str) -> whole_plan.Way:
    at, sign = SIDES[front]
    return whole_plan.Way(front, 0.0, 2.4, 2.55, (LINE * sign if at == 0 else 0.0, LINE * sign if at == 2 else 0.0, 2.4, 2.55), False, False)


def opening(site: Site, side: str, along: float, up: float) -> bool:
    """Whether a place on a wall lies in its doorway, or in the window of its ground storey, which its pane closes."""
    return (side == site.front and abs(along) < 1.2 and up < 2.55) or (side in site.below and abs(along) < 0.8 and 1.2 < up < 3.0)


def upright(rows: list[dict], shift: tuple[float, float] = (0.0, 0.0)) -> list[tuple[str, tuple[float, ...]]]:
    """Every box that stands square, with its extents."""
    x, z = shift
    found = []
    for row in rows:
        if row["shape"] == "box" and row["yaw"] % 90 == 0 and not row.get("roll") and not row.get("pitch"):
            box = checks.extents(row)
            found.append((row["key"], (box[0] + x, box[1], box[2] + z, box[3] + x, box[4], box[5] + z)))
    return found


def twice(rows: list[tuple[str, tuple[float, ...]]]) -> list[tuple[str, str]]:
    """Two boxes that show one and the same piece of surface to the same side, where nothing stands before it."""
    found = []
    for (one, a), (other, b) in itertools.combinations(rows, 2):
        for at in range(3):
            across = [n for n in range(3) if n != at]
            if any(min(a[n + 3], b[n + 3]) - max(a[n], b[n]) <= NEAR for n in across):
                continue
            for face, out in ((at, -SKIN), (at + 3, SKIN)):
                if abs(a[face] - b[face]) > NEAR:
                    continue
                spot = [(max(a[n], b[n]) + min(a[n + 3], b[n + 3])) / 2 for n in range(3)]
                spot[at] = a[face] + out
                if not any(all(box[n] < spot[n] < box[n + 3] for n in range(3)) for _, box in rows):
                    found.append((one, other))
    return found


def reach_of(rows: list[tuple[str, tuple[float, ...]]], side: str) -> tuple[float, float] | None:
    """From where to where the band of a side runs in one line without a gap, at the height of the crown's; None where it breaks."""
    at, sign = SIDES[side]
    runs = sorted((round(box[2 - at], 3), round(box[5 - at], 3)) for key, box in rows if key.endswith((f"{side}/storey-course", f"/storey_course-{side}"))
                  and abs(max(box[at] * sign, box[at + 3] * sign) - 7.99) < NEAR and abs(box[1] - BAND[0]) < NEAR and abs(box[4] - BAND[1]) < NEAR)
    joined = all(abs(one[1] - other[0]) < NEAR for one, other in itertools.pairwise(runs))
    # Where two bands meet in a corner the one along x takes it, and the other ends against its back.
    low, high = runs[0][0], runs[-1][1]
    return (-LINE if abs(low + 7.7) < NEAR else low, high + 0.3 if abs(high % CELL - 7.7) < NEAR else high) if joined else None


class FornostProfile(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.forms = {room: fornost_profile.form(room, site.key, SHOP) for room, site in SITES.items()}
        cls.plans = {}
        with mock.patch.object(whole_plan, "forms", return_value={**whole_plan.forms(), **cls.forms}):
            for room, site in SITES.items():
                cls.plans[room] = whole_plan.inside(room, (1.0, 1.0), [way(site.front)], [], tuple(site.beside), site.free)

    def houses(self):
        for room, site in SITES.items():
            with self.subTest(room=room):
                yield site, self.plans[room]["miniature_ground"], self.plans[room]["placements"], room

    def test_every_form_passes_the_record_and_a_stored_one_is_the_profile_s(self):
        for room, form in self.forms.items():
            with self.subTest(room=room):
                whole_record.checked(room, form)
                if stored := whole_plan.forms().get(room):
                    self.assertEqual(stored, fornost_profile.form(room, stored["key"], stored["kind"]))

    def test_the_stored_bakery_is_what_the_profile_builds(self):
        stored = whole_houses.plan_of(next(row for row in whole_houses.stored() if row["rooms"] == ["3882"]))
        made = json.loads(json.dumps(self.plans["3882"]))
        self.assertEqual(stored["placements"], made["placements"])
        self.assertEqual(stored["miniature_ground"], made["miniature_ground"])

    def test_the_kept_storeys_their_windows_and_their_smoke_are_the_crown_s(self):
        for site, ground, above, room in self.houses():
            crown = [row for row in kept_storeys.crowns()[room]["placements"] if not row.get("ground")]
            self.assertEqual([{**row, "origin": None} for row in above], [{**row, "origin": None} for row in crown])
            for kept, row in zip(above, crown, strict=True):
                self.assertAlmostEqual(kept["origin"][1] - row["origin"][1], LEVEL_HEIGHT, places=4)
            glass = [row["key"].split("/")[0] for row in above if row["part"] == "blind_glass"]
            self.assertEqual(len(glass), site.windows)
            self.assertEqual(1 + len({row["key"].split("/")[0] for row in above if row["part"] == kept_storeys.COURSES and row["role"] == "exterior"}), site.storeys)
            self.assertLess(max(int(name[1:]) for name in glass), site.storeys)
            self.assertEqual(sum(row["part"] == "chimney" for row in above), 1)
            self.assertEqual(sorted(row["key"].split("/")[0] for row in ground if row["part"] == "blind_glass"), sorted(site.below))
            self.assertFalse([row["key"] for row in ground if row["part"] == "chimney"])
            self.assertFalse([name for name in ("board", "shut") if kept_storeys.crowns()[room].get(name)])

    def test_no_surface_is_drawn_twice(self):
        for _, ground, _, room in self.houses():
            keys = [row["key"] for row in ground + self.plans[room]["placements"]]
            self.assertEqual(len(keys), len(set(keys)))
            self.assertEqual(twice(upright(ground)), [])

    def test_the_ground_storey_and_the_one_over_it_share_no_surface(self):
        for _, ground, above, _ in self.houses():
            low, high = upright(ground), upright([row for row in above if not row["key"].startswith("roof/")])
            lower, upper = {key for key, _ in low}, {key for key, _ in high}
            self.assertEqual([pair for pair in twice(low + high) if lower & set(pair) and upper & set(pair)], [])
            self.assertAlmostEqual(max(box[4] for _, box in low), LEVEL_HEIGHT, places=3)
            self.assertAlmostEqual(min(box[1] for _, box in high), LEVEL_HEIGHT, places=3)

    def test_every_wall_is_closed_from_corner_to_corner_under_the_kept_storey(self):
        for site, ground, _, _ in self.houses():
            boxes = [box for _, box in upright(ground)]
            for side, (at, sign) in SIDES.items():
                holes = []
                for step, up in itertools.product(range(-79, 80), range(1, 46)):
                    along, height = step * 0.1 + 0.03 * (step < 0) - 0.03 * (step > 0), up * 0.1 + 0.03
                    if opening(site, side, along, height):
                        continue
                    spot = (sign * (LINE - 0.05), height, along) if at == 0 else (along, height, sign * (LINE - 0.05))
                    if not any(all(box[n] - NEAR <= spot[n] <= box[n + 3] + NEAR for n in range(3)) for box in boxes):
                        holes.append(spot)
                with self.subTest(side=side):
                    self.assertEqual(holes, [])

    def test_each_side_is_closed_by_its_own_pieces_and_the_corners(self):
        for site, _, _, room in self.houses():
            plan = self.plans[room]
            for side, (at, sign) in SIDES.items():
                own = [plan["miniature_ground"][i] for i in plan["frames"][whole_plan.ROOM][side]["rows"]] + [row for row in plan["miniature_ground"] if row["key"].startswith("post/")]
                boxes = [box for _, box in upright(own)]
                holes = [(along, up) for along, up in itertools.product([step * 0.1 + 0.01 for step in range(-79, 79)], [0.13 + step * 0.1 for step in range(45)])
                         if not opening(site, side, along, up)
                         and not any(box[2 - at] - NEAR <= along <= box[5 - at] + NEAR and box[1] - NEAR <= up <= box[4] + NEAR and box[at] - NEAR <= sign * (LINE - 0.05) <= box[at + 3] + NEAR for box in boxes)]
                with self.subTest(side=side):
                    self.assertEqual(holes, [])

    def test_trim_stands_on_the_street_sides_alone(self):
        for site, ground, _, _ in self.houses():
            bands = {row["key"]: checks.extents(row) for row in ground if row["part"] == kept_storeys.BAND}
            street = {side: site.free.get(side, (-LINE, LINE)) for side in SIDES if side not in site.beside or side in site.free}
            self.assertEqual({key.rsplit("-", 1)[1] if key.startswith("post/") else key.split("/")[0] for key in bands}, set(street))
            for side, run in street.items():
                self.assertEqual(reach_of(upright(ground), side), run)
            curbs = [row["key"] for row in ground if "/stoop-curb-" in row["key"]]
            self.assertEqual(len(curbs), 4)
            self.assertTrue(all(key.startswith(site.front + "/") for key in curbs))
            for x, z in itertools.product(("west", "east"), ("north", "south")):
                seen = [row for row in ground if row["part"] == kept_storeys.CORNER and row["origin"][0] * SIDES[x][1] > 7.0 and row["origin"][2] * SIDES[z][1] > 7.0]
                ends = ((x, LINE * SIDES[z][1]), (z, LINE * SIDES[x][1]))
                self.assertEqual(bool(seen), any(side in street and end in street[side] for side, end in ends))
            for side in site.beside:
                at, sign = SIDES[side]
                self.assertFalse([key for key, box in upright(ground) if max(box[at] * sign, box[at + 3] * sign) > LINE + NEAR])

    def test_a_neighbour_who_covers_half_a_side_leaves_the_other_half_in_courses(self):
        for site, _, _, room in self.houses():
            plan = self.plans[room]
            for side, (low, high) in site.free.items():
                at, sign = SIDES[side]
                rows = [plan["miniature_ground"][i] for i in plan["frames"][whole_plan.ROOM][side]["rows"]]
                outer = [(row["part"], checks.extents(row)) for row in rows if row["role"] != "interior" and not row["key"].startswith("post/") and row["part"] != "plinth"]
                self.assertTrue(outer)
                for part, box in outer:
                    inside = low - NEAR <= box[2 - at] and box[5 - at] <= high + NEAR
                    self.assertTrue(inside or box[5 - at] <= low + NEAR or box[2 - at] >= high - NEAR, "no piece runs past where the neighbour begins")
                    self.assertEqual(part in (kept_storeys.COURSES, kept_storeys.BAND), inside)

    def test_a_wall_piece_is_cut_where_the_neighbour_begins(self):
        site = SITES["3888"]
        with mock.patch.object(whole_plan, "forms", return_value={**whole_plan.forms(), **self.forms}):
            plan = whole_plan.inside("3888", (1.0, 1.0), [way(site.front)], [], tuple(site.beside), {"north": (1.5, LINE)})
        north = [(key, box) for key, box in upright(plan["miniature_ground"]) if key.startswith("north/") and box[1] >= 0.0 and box[2] < -7.75]
        self.assertTrue(any(abs(box[0] - 1.5) < NEAR for _, box in north))
        self.assertEqual([key for key, box in north if box[0] < 1.5 - NEAR and box[3] > 1.5 + NEAR], [])
        self.assertEqual(twice(upright(plan["miniature_ground"])), [])

    def test_the_free_half_is_what_the_world_leaves_open(self):
        rooms = laid_town.baked("edges.json.gz")["frames"]["space:fornost-erain"]["rooms"]
        for room, site in SITES.items():
            with self.subTest(room=room):
                runs = {side: shared_place.open_run(rooms, room, side) for side in site.beside}
                self.assertEqual({side: run for side, run in runs.items() if run}, site.free)
                self.assertEqual(set(shared_place.beside(rooms, room)), set(site.beside))

    def test_the_windows_of_the_ground_storey_stay_as_the_crown_has_them(self):
        for site, ground, _, room in self.houses():
            self.assertEqual(set(kept_storeys.windows(room)), set(site.below))
            crown = {row["key"]: row for row in kept_storeys.crowns()[room]["placements"]}
            for side in site.below:
                made = {row["key"]: row for row in ground if row["key"].startswith(f"{side}/6-10/")}
                shown = {key: row for key, row in crown.items() if key.startswith(f"{side}/6-10/") and row["part"] not in ("plinth", "wall")}
                lost = {key.rsplit("/", 1)[1] for key in set(shown) - set(made)}
                self.assertEqual(lost, {"hood", "sill-ledge"}, "both lie inside the frame of the crown's window and were never seen")
                for key, row in made.items():
                    low, high = checks.extents(row), checks.extents(shown[key])
                    self.assertTrue(all(abs(a - b - (LEVEL_HEIGHT if n % 3 == 1 else 0.0)) < NEAR for n, (a, b) in enumerate(zip(low, high, strict=True))), key)
                    if "/reveal-" not in key:
                        self.assertEqual((row["part"], row["material"], row.get("colour")), (shown[key]["part"], shown[key]["material"], shown[key].get("colour")))
                frames = [checks.extents(row) for key, row in crown.items() if key.startswith(f"{side}/6-10/") and row["role"] == "frame"]
                for key in set(shown) - set(made):
                    self.assertEqual(kept_storeys.without(crown[key], frames), [])

    def test_the_street_walls_are_the_courses_of_the_storey_over_them(self):
        bare = fornost_profile.bare_stone()
        for site, ground, above, room in self.houses():
            stone = {(row["material"], row.get("colour", bare)) for row in above if row["part"] == kept_storeys.COURSES}
            street = [row for row in ground if row["key"].split("/")[0] in set(SIDES) - set(site.beside) and row["role"] in ("exterior", "frame") and row["part"] != "plinth" and "/reveal-" not in row["key"]]
            self.assertEqual({row["part"] for row in street}, {kept_storeys.COURSES, "gate"})
            self.assertEqual({(row["material"], row["colour"]) for row in street}, stone)
            self.assertEqual(len(stone), 1, room)

    def test_the_curbs_leave_the_whole_doorway_free_and_touch_its_frame(self):
        for site, ground, _, _ in self.houses():
            at, sign = SIDES[site.front]
            jambs = max(max(box[at] * sign, box[at + 3] * sign) for key, box in upright(ground) if "/jamb-" in key)
            for key, box in upright(ground):
                if "/stoop-curb-" in key:
                    self.assertGreaterEqual(min(abs(box[2 - at]), abs(box[5 - at])), 1.2 + 0.05)
                    self.assertAlmostEqual(min(box[at] * sign, box[at + 3] * sign), jambs, places=3)
            standing = [key for key, box in upright(ground) if box[4] > 0.05 and box[1] < 2.5 and box[2 - at] < 1.19 and box[5 - at] > -1.19 and max(box[at] * sign, box[at + 3] * sign) > 6.0]
            self.assertEqual(standing, [])

    def test_two_neighbours_carry_one_band_along_their_street(self):
        for left, right, shift, street in PAIRS:
            with self.subTest(pair=(left, right)):
                both = upright(self.plans[left]["miniature_ground"]) + [("other/" + key, box) for key, box in upright(self.plans[right]["miniature_ground"], shift)]
                self.assertEqual([pair for pair in twice(both) if pair[0].startswith("other/") != pair[1].startswith("other/")], [])
                self.assertEqual(reach_of(both, street), (-LINE, LINE + CELL))
                for (_, a), (_, b) in itertools.product(upright(self.plans[left]["miniature_ground"]), upright(self.plans[right]["miniature_ground"], shift)):
                    self.assertFalse(all(min(a[n + 3], b[n + 3]) - max(a[n], b[n]) > NEAR for n in range(3)))

    def test_each_house_keeps_to_its_plot(self):
        with mock.patch.object(whole_plan, "forms", return_value={**whole_plan.forms(), **self.forms}):
            for room, site in SITES.items():
                with self.subTest(room=room):
                    row = fornost_profile.shared(site.key, site.beside, "a fixture", "a fixture")
                    self.assertEqual({side["stands"] for side in row["sides"].values()}, {"flush"})
                    building = shared_place.Building(room, row["frame"], row["replaces"], dict.fromkeys(site.beside, "flush"))
                    shared_place.within_plot(building, self.plans[room])

    def test_the_trial_stays_with_the_bakery(self):
        stored = set(SITES) & set(whole_plan.forms())
        self.assertEqual(stored, {"3882"})
        self.assertFalse({"3924", "3925"} & stored, "both wait for the map edit of their street")


if __name__ == "__main__":
    unittest.main()
