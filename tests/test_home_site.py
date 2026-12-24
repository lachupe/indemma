"""A home of the open land takes a size its site has room for: the land's fall, roads, fences, neighbours."""
from __future__ import annotations

import unittest
from dataclasses import replace

from tools.house_lab import home_site, homes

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

    def test_a_joined_house_leans_on_what_closes_its_back_and_asks_both_wings(self):
        for side, other in (("south", "east"), ("north", "east"), ("west", "south")):
            site = site_at(side)
            wings = homes.wings_of("way station", site.space, (side, other))
            main, second = home_site.wing_sites(site, wings, 5.85)
            (x, z), (over, down) = (homes.foot_of(wing) for wing in wings)
            self.assertAlmostEqual(second.door[0] - main.door[0], over - x)
            self.assertAlmostEqual(second.door[1] - main.door[1], z - down)
            self.assertAlmostEqual(site.local(*main.door)[1], 5.85)
            self.assertEqual([wing.look.kind for wing in home_site.joined(site, "way station", (side, other), "", FLAT)], ["station", "stable"])
            for stand, wing in ((main, wings[0]), (second, wings[1])):
                behind = replace(FLAT, pieces=[("rock", *stand.spot(0.0, -wing.look.depth - 0.4), 0.9)])
                home_site.joined(site, "way station", (side, other), "", behind)
                within = replace(FLAT, pieces=[("rock", *stand.spot(0.0, -1.0), 0.5)])
                with self.assertRaisesRegex(ValueError, f"{stand.side} wing: rock"):
                    home_site.joined(site, "way station", (side, other), "", within)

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
