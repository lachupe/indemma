"""A home of the open land takes a size its site has room for: the land's fall, roads, fences, neighbours."""
from __future__ import annotations

import unittest
from dataclasses import replace

from tools.house_lab import home_site, homes, outer_homes

LAND = -3.0
FLAT = home_site.World(lambda x, y: LAND, lambda x, y: home_site.FAR)


def site_at(side: str) -> home_site.Site:
    return home_site.Site("home", (160.0, 320.0), side, LAND)


class HomeSiteTest(unittest.TestCase):
    def setUp(self) -> None:
        self.look = replace(homes.look_of("cottage", "test"), length=8.6, depth=5.6, shift=0.0)

    def world(self, site: home_site.Site, ground=None, route=None, pieces=()) -> home_site.World:
        return home_site.World(lambda x, y: LAND + (ground(*site.local(x, y)) if ground else 0.0),
                               lambda x, y: route(*site.local(x, y)) if route else home_site.FAR,
                               [(mesh, *site.spot(along, out), half) for mesh, along, out, half in pieces])

    def test_the_site_frame_turns_with_the_door(self):
        for side in home_site.OUTWARD:
            site = site_at(side)
            for spot in ((0.0, 0.0), (2.0, -5.0), (-3.0, 1.0)):
                self.assertEqual(site.local(*site.spot(*spot)), spot)
            row = site.row(self.look)
            east, north = home_site.OUTWARD[side]
            self.assertAlmostEqual((row[2] if east else row[3]) * home_site.CELL_UNITS, self.look.depth)
            middle = [(row[i] + row[i + 2] / 2) * home_site.CELL_UNITS for i in (0, 1)]
            self.assertAlmostEqual(middle[0], 160.0 - east * self.look.depth / 2)
            self.assertAlmostEqual(middle[1], 320.0 - north * self.look.depth / 2)

    def test_the_foot_bounds_how_far_the_land_may_fall(self):
        for side in home_site.OUTWARD:
            site = site_at(side)
            for fall, word in ((homes.FOOT_DEEP - 0.3, ""), (homes.FOOT_DEEP, "falls")):
                world = self.world(site, ground=lambda along, out, by=fall: -by if out < -4.0 else 0.0)
                (self.assertIn if word else self.assertEqual)(word, home_site.problem(site, self.look, world))
            bank = self.world(site, ground=lambda along, out: 1.0 if along > 3.0 else 0.0)
            self.assertIn("over the floor", home_site.problem(site, self.look, bank))

    def test_the_roof_leaves_roads_fences_and_neighbours_alone(self):
        for side in home_site.OUTWARD:
            site = site_at(side)
            self.assertEqual(home_site.problem(site, self.look, FLAT), "")
            self.assertEqual(home_site.problem(site, self.look, self.world(site, route=lambda along, out: abs(along) - 1.0)), "", "the way to the door")
            self.assertIn("road", home_site.problem(site, self.look, self.world(site, route=lambda along, out: abs(out + 4.0) - 1.0)))
            under_eave = self.look.length / 2 + home_site.VERGE
            for along, word in ((under_eave, "fence"), (under_eave + 0.6, "")):
                found = home_site.problem(site, self.look, self.world(site, pieces=[("fence", along, -2.0, 0.3)]))
                (self.assertIn if word else self.assertEqual)(word, found)
            self.assertEqual(home_site.problem(site, self.look, self.world(site, pieces=[("tuft", 0.0, -2.0, 0.3)])), "")
            near = replace(FLAT, homes={"near": home_site.row_of(tuple(at / home_site.CELL_UNITS for at in site.spot(0.0, -8.0)), (0.5, 0.5), LAND)})
            self.assertIn("near", home_site.problem(site, self.look, near))

    def test_another_size_is_tried_and_the_porch_left_off_before_the_site_is_refused(self):
        site = site_at("south")
        plain = home_site.chosen(site, "cottage", "", FLAT)
        self.assertEqual(plain, homes.look_of("cottage", "home"))
        self.assertTrue(plain.porch)
        fence = [("fence", 1.0, 1.2, 0.3)]
        self.assertFalse(home_site.chosen(site, "cottage", "", self.world(site, pieces=fence)).porch)
        beside = -plain.shift + plain.length / 2
        tight = self.world(site, pieces=[("block", beside, -2.0, 0.2)])
        other = home_site.chosen(site, "cottage", "", tight)
        self.assertNotEqual((other.length, other.shift), (plain.length, plain.shift))
        self.assertEqual(home_site.problem(site, other, tight), "")
        with self.assertRaisesRegex(ValueError, "road"):
            home_site.chosen(site, "cottage", "", self.world(site, route=lambda along, out: abs(out + 4.0) - 1.0))

    def test_a_further_doorway_stands_on_its_way_and_no_higher_land(self):
        for side in home_site.OUTWARD:
            site = site_at(side)
            end = -self.look.shift + self.look.length / 2
            corner = -self.look.depth + homes.table()["doors"][self.look.door][0] / 2 + 0.37
            for gap, word in ((home_site.PATH_WIDE - 0.1, ""), (home_site.PATH_WIDE + 0.1, "passes")):
                deep = corner - gap
                way = ("right", *site.spot(end + 8.0, deep), *site.spot(end, deep))
                found = home_site.doorway_problem(replace(site, ways=(way,)), self.look, FLAT)
                (self.assertIn if word else self.assertEqual)(word, found)
            through = ("right", *site.spot(end + 8.0, -self.look.depth / 2), *site.spot(end, -self.look.depth / 2))
            for rise, word in ((home_site.DOORSTEP - 0.05, ""), (home_site.DOORSTEP + 0.05, "over the right doorway")):
                bank = self.world(site, ground=lambda along, out, by=rise, at=end: by if along > at - 0.1 else 0.0)
                found = home_site.doorway_problem(replace(site, ways=(through,)), self.look, bank)
                (self.assertIn if word else self.assertEqual)(word, found)

    def test_the_road_a_further_way_turns_on_may_run_under_the_roof(self):
        for side in home_site.OUTWARD:
            site = site_at(side)
            end = -self.look.shift + self.look.length / 2
            turning = replace(site, ways=(("right", *site.spot(0.0, -12.0), *site.spot(end + 8.0, -self.look.depth / 2)),))
            road = self.world(site, route=lambda along, out: abs(out + self.look.depth / 2) - 1.0 if along > 2.3 else home_site.FAR)
            self.assertIn("road", home_site.problem(site, self.look, road))
            self.assertNotIn("road", home_site.problem(turning, self.look, road))

    def test_a_depth_of_our_choice_is_the_depth_the_site_is_tried_with(self):
        site = site_at("south")
        self.assertEqual(home_site.chosen(site, "cabin", "", FLAT, depth=7.2).depth, 7.2)
        bank = self.world(site, ground=lambda along, out: 1.0 if out < -6.0 else 0.0)
        self.assertLess(home_site.chosen(site, "cabin", "", bank).depth, 6.0)
        with self.assertRaisesRegex(ValueError, "over the floor"):
            home_site.chosen(site, "cabin", "", bank, depth=7.2)

    def test_a_chimney_of_our_choice_stands_on_a_gable(self):
        hipped = replace(self.look, ends=("half", "half"), chimney="ridge")
        for side, ends in (("left", ("gable", "half")), ("right", ("half", "gable"))):
            look = outer_homes.overridden(hipped, {"chimney": side}, "home", "south")
            self.assertEqual((look.chimney, look.ends), (side, ends))
        self.assertEqual(outer_homes.overridden(hipped, {}, "home", "south"), hipped)

    def test_windows_ask_the_shared_rule_for_open_air(self):
        for side in home_site.OUTWARD:
            site = site_at(side)
            self.assertEqual(home_site.open_sides(site, self.look, FLAT), ("back", "left", "right"))
            behind = home_site.row_of(tuple(at / home_site.CELL_UNITS for at in site.spot(0.0, -12.5)), (0.8, 0.8), LAND)
            self.assertEqual(home_site.open_sides(site, self.look, replace(FLAT, homes={"near": behind})), ("left", "right"))
            bank = self.world(site, ground=lambda along, out: 5.0 if along > self.look.length / 2 else 0.0)
            self.assertEqual(home_site.open_sides(site, self.look, bank), ("back", "left"))


if __name__ == "__main__":
    unittest.main()
