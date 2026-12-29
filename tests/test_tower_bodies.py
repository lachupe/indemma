# tier: fast
# guards: tools/house_lab/tower_bodies.py data/house_kit/tower_bodies.json
import json
import unittest

from tools.house_lab import tower_bodies as towers

LEVEL = towers.LEVEL_HEIGHT


def room(rid, name, z, x=0, y=0, **fields):
    return towers.Room(id=str(rid), name=name, cell=(x, y, z), frame="f", **fields)


def laid(*rooms):
    return {(r.frame, *r.cell): r for r in rooms}


def parts(entry):
    return [row["part"] for row in entry.get("placements", [])]


def foot(entry):
    return min(row["origin"][1] - row["size"][1] / 2 for row in entry["placements"])


class TowerRule(unittest.TestCase):
    def test_an_upper_tower_room_stands_on_walls_from_the_ground(self):
        made, refused = towers.plans(laid(room(1, "Castle Yard", 0), room(2, "In the Tower over the Yard", 2, roofed=True)))
        self.assertEqual(refused, {})
        self.assertEqual(sorted(made), ["2"])
        self.assertAlmostEqual(foot(made["2"]), -2 * LEVEL - towers.DEEP, places=2)
        self.assertIn("tower_roof", parts(made["2"]))
        self.assertIn("tower_merlon", parts(made["2"]))
        self.assertIn("tower_slit", parts(made["2"]))
        self.assertNotIn("clear_ceiling", made["2"])

    def test_a_visible_way_is_left_open(self):
        shut = towers.plans(laid(room(2, "A Tower Room", 1, roofed=True)))[0]["2"]
        open_ = towers.plans(laid(room(2, "A Tower Room", 1, roofed=True, ways=frozenset({"north"}))))[0]["2"]
        floor = 0.0

        def across(entry):
            return [row for row in entry["placements"] if row["part"] == "tower_wall" and row["origin"][2] < -towers.HALF / 2
                    and row["origin"][1] - row["size"][1] / 2 < floor + 1.0 < row["origin"][1] + row["size"][1] / 2
                    and abs(row["origin"][0]) - row["size"][0] / 2 < 0.0]

        self.assertTrue(across(shut))
        self.assertEqual(across(open_), [])

    def test_an_open_top_gets_a_parapet_only_when_the_words_say_so(self):
        plain = towers.plans(laid(room(2, "A Tower", 1)))[0]["2"]
        roof = towers.plans(laid(room(2, "The Top of the Tower", 1)))[0]["2"]
        self.assertNotIn("tower_parapet", parts(plain))
        self.assertIn("tower_parapet", parts(roof))
        self.assertNotIn("tower_roof", parts(roof))

    def test_words_that_are_no_tower_make_none(self):
        for name in ("A Path near the Tower", "The Toppled Tower", "A Kitchen"):
            self.assertEqual(towers.plans(laid(room(2, name, 1, roofed=True))), ({}, {}), name)

    def test_what_is_left_out_says_why(self):
        for why, fields in (("tree or platform", {"tree": True}), ("cave or rock", {"cave": True}),
                            ("already has a body", {"bodied": True}), ("Moria or Rivendell", {"area": "Moria"})):
            made, refused = towers.plans(laid(room(2, "A Watchtower", 1, **fields)))
            self.assertEqual((made, list(refused.values())), ({}, [why]))
        made, refused = towers.plans(laid(room(2, "On the Tower Wall", 1, ways=frozenset({"east"}))))
        self.assertEqual((made, list(refused.values())), ({}, ["a wall top"]))

    def test_a_tower_without_a_foot_stands_on_the_house_beside_it(self):
        house = room(1, "A Storeroom", 0, x=1, roofed=True, key="1")
        made, _ = towers.plans(laid(house, room(2, "A Tower Room", 1, roofed=True)))
        rows = made["1"]["annex"]
        self.assertEqual(made["1"]["rooms"], ["1"])
        self.assertTrue(all(row["origin"][0] < 0.0 for row in rows if row["part"] == "tower_wall"))
        self.assertAlmostEqual(min(row["origin"][1] - row["size"][1] / 2 for row in rows), -towers.DEEP, places=2)
        self.assertAlmostEqual(foot(made["2"]), -LEVEL - towers.DEEP, places=2)

    def test_a_footless_tower_reaches_the_ground_from_its_own_storey_too(self):
        house = room(1, "A Storeroom", 0, x=1, roofed=True, key="1")
        above = room(5, "A Chamber", 1, x=1, roofed=True, key="1")
        made, _ = towers.plans(laid(house, above, room(2, "A Tower Chapel", 1, roofed=True)))
        self.assertAlmostEqual(foot(made["2"]), -LEVEL - towers.DEEP, places=2)

    def test_the_walls_go_round_the_floor_the_room_is_drawn_with(self):
        def reach(rect):
            rows = towers.plans(laid(room(2, "A Tower Room", 1, roofed=True, rect=rect)))[0]["2"]["placements"]
            walls = [row for row in rows if row["part"] == "tower_wall"]
            return tuple(round(edge(row["origin"][i] + sign * row["size"][i] / 2 for row in walls), 2)
                         for i in (0, 2) for edge, sign in ((min, -1), (max, 1)))

        self.assertEqual(reach(towers.UNIT), (-towers.OUTER, towers.OUTER) * 2)
        wide = 0.25 * towers.CELL_UNITS
        self.assertEqual(reach((-0.75, -0.75, 0.75, 0.75)), (-towers.OUTER - wide, towers.OUTER + wide) * 2)
        self.assertEqual(towers.drawn((1.0, 2.25), (1.5, 1.5), (1, 2, 0)), (-0.75, -0.5, 0.75, 1.0))

    def test_drawn_floors_that_touch_share_one_outline(self):
        pair = laid(room(2, "A Tower Room", 1, roofed=True, key="2", rect=(-0.5, -0.5, 0.5, 1.5)), room(3, "A Tower Room", 1, x=1, roofed=True, key="2"))
        rows = towers.plans(pair)[0]["2"]["placements"]
        inside = [row for row in rows if row["part"] == "tower_wall" and abs(row["origin"][0] - towers.HALF) < 1.0 and abs(row["origin"][2]) < towers.HALF / 2]
        self.assertEqual(inside, [])

    def test_a_roofed_tower_on_the_ground_is_a_one_storey_body(self):
        made = towers.plans(laid(room(2, "An Old Watchtower", 0, roofed=True)))[0]["2"]
        self.assertIn("tower_roof", parts(made))
        self.assertAlmostEqual(foot(made), -towers.DEEP, places=2)
        broken = towers.plans(laid(room(2, "A Ruined Tower", 0, roofed=True)))[0]["2"]
        self.assertLessEqual({"tower_wall", "tower_broken"}, set(parts(broken)))
        for name, roofed in (("A Ruined Tower", False), ("A Gatehouse", True), ("A Path to the Tower", True)):
            self.assertEqual(towers.plans(laid(room(2, name, 0, roofed=roofed))), ({}, {}), name)

    def test_a_lighthouse_and_a_floor_of_a_tower_are_towers(self):
        for name, text in (("Inside the Lighthouse", ""), ("A Large Foyer", "you have entered the main floor of a small tower.")):
            made = towers.plans(laid(room(2, name, 0, roofed=True, text=text)))[0]
            self.assertEqual(sorted(made), ["2"], name)
        foyer = room(2, "A Large Foyer", 0, roofed=True, text="you can see the upper floor of the houses from here.")
        self.assertEqual(towers.plans(laid(foyer)), ({}, {}))

    def test_a_room_of_no_house_under_a_tower_is_its_ground_storey(self):
        made, _ = towers.plans(laid(room(1, "A Guard Room", 0, roofed=True), room(2, "In the Tower", 1, roofed=True)))
        self.assertEqual(sorted(made), ["1", "2"])
        self.assertAlmostEqual(foot(made["1"]), -towers.DEEP, places=2)

    def test_open_battlements_over_tower_floors_leave_the_floors_their_body(self):
        top = room(3, "The Battlements", 2, ways=frozenset({"east"}))
        made, refused = towers.plans(laid(room(2, "A Tower Room", 1, roofed=True), top))
        self.assertEqual((sorted(made), refused), (["2", "3"], {}))
        made, refused = towers.plans(laid(room(1, "A Yard", 0), top))
        self.assertEqual((made, list(refused.values())), ({}, ["a wall top"]))

    def test_no_rail_on_the_side_the_words_leave_bare(self):
        def west(text):
            made = towers.plans(laid(room(2, "A Guard Tower", 1, text=f"It rests on wooden poles. {text}")))[0]["2"]
            return [row for row in made["placements"] if row["part"] == "tower_rail" and row["origin"][0] < -towers.HALF / 2]

        self.assertTrue(west("There are handrails."))
        self.assertEqual(west("There are waist-high handrails on all sides but the west, where a ladder dangles."), [])

    def test_a_hidden_way_looks_like_no_way_at_all(self):
        shown = {"south": {}, "up": {}}
        held = {**shown, "north": {"flag_words": ["hidden"]}, "down": {"visible": False}}
        self.assertEqual(towers.open_ways(held), towers.open_ways(shown))
        for text in ("It rests on wooden poles.", ""):
            made = [towers.plans(laid(room(2, "A Guard Tower", 1, roofed=True, text=text, ways=towers.open_ways(exits))))[0] for exits in (held, shown)]
            self.assertEqual(made[0], made[1], text)
        fall = {"flag_words": ["fall", "hidden"]}
        self.assertFalse(towers.falls({"exits": {"down": fall}, "text": "You could fall."}))

    def test_the_wall_beside_a_footless_tower_runs_on_past_it(self):
        under = room(1, "Under the Wall", 0, x=1, roofed=True, key="1")
        yard = [room(3, "A Yard", 0, y=1), room(4, "A Yard", 0, x=-1, y=1)]
        made, _ = towers.plans(laid(under, *yard, room(2, "A Tower Room", 1, roofed=True)))
        stubs = [row for row in made["1"]["annex"] if row["part"] == "tower_curtain"]
        self.assertEqual(len(stubs), 1)
        self.assertAlmostEqual(stubs[0]["origin"][2], -towers.MIDDLE, places=2)
        self.assertLess(stubs[0]["origin"][0], -2 * towers.CELL_UNITS + 1.0)

    def test_a_broken_top_is_ragged_and_has_no_cap(self):
        made = towers.plans(laid(room(2, "The Ruined Tower", 1, roofed=True)))[0]["2"]
        self.assertIn("tower_broken", parts(made))
        self.assertFalse(towers.CAPS & set(parts(made)))

    def test_words_of_an_open_top_beat_a_roofed_sky(self):
        made = towers.plans(laid(room(2, "Atop the Tower", 1, roofed=True)))[0]["2"]
        self.assertIn("tower_parapet", parts(made))
        self.assertNotIn("tower_roof", parts(made))

    def test_a_top_the_words_open_to_the_sky_gets_no_room_ceiling(self):
        def open_over(text, roof=""):
            found = []
            for roofed in (True, False):
                at = laid(room(2, "Atop the Tower", 1, roofed=roofed, text=text, roof=roof))
                found.append(towers.unceiled(towers.plans(at)[0], at))
            self.assertEqual(found[0], found[1], text)
            return found[0]

        self.assertEqual(open_over("You are standing on the roof."), ["2"])
        self.assertEqual(open_over("The battlements around you are crumbling."), ["2"])
        self.assertEqual(open_over("The ceiling is low below the battlements."), [])
        self.assertEqual(open_over("The partial roof above lies under old battlements."), [])
        self.assertEqual(open_over("A lantern hangs here."), [])
        for roof in ("half", "holed"):
            self.assertEqual(open_over("Parts of the roof have fallen in.", roof), [], roof)
        self.assertEqual(open_over("Parts of the roof have fallen in.", "whole"), ["2"])

    def test_the_bake_edges_a_top_under_the_sky_so_the_tower_draws_none(self):
        for name, text in (("The Ruined Tower", "The battlements around you are crumbling."), ("Atop the Tower", "Battlements line the edge.")):
            made = towers.plans(laid(room(2, name, 1, roofed=True, text=text)))[0]["2"]
            self.assertFalse({"tower_broken", "tower_parapet", "tower_merlon"} & set(parts(made)), name)
            self.assertIn("tower_wall", parts(made))

    def test_a_tower_on_poles_gets_posts_and_no_walls(self):
        made = towers.plans(laid(room(2, "A Guard Tower", 1, roofed=True, text="It rests on four wooden poles.")))[0]["2"]
        self.assertEqual(parts(made).count("tower_post"), 4)
        self.assertNotIn("tower_wall", parts(made))
        self.assertIn("tower_roof", parts(made))
        self.assertAlmostEqual(foot(made), -LEVEL - towers.DEEP, places=2)

    def test_a_balcony_is_no_tower(self):
        self.assertEqual(towers.plans(laid(room(2, "A Tower Balcony", 1))), ({}, {}))

    def test_the_walls_stop_at_the_building_below(self):
        hall = room(1, "A Great Hall", 0, roofed=True, key="1")
        made, _ = towers.plans(laid(hall, room(2, "A Tower Room", 1, roofed=True)))
        self.assertGreater(foot(made["2"]), -1.0)

    def test_the_foot_goes_down_to_the_bed(self):
        made = towers.plans(laid(room(2, "A Tower Room", 1, roofed=True, bed=-6.0)))[0]["2"]
        self.assertAlmostEqual(foot(made), -LEVEL - 6.0 - towers.SUNK, places=2)

    def test_the_stuff_comes_from_the_kit_then_the_walls_and_the_words(self):
        self.assertEqual(towers.stuff_of([room(2, "A Tower", 1, kit="bree_brick", walls="timber")])[0], "red_brick")
        self.assertEqual(towers.stuff_of([room(2, "A Tower", 1, walls="timber")])[0], "timber")
        self.assertEqual(towers.stuff_of([room(2, "A Tower", 1, text="Walls of black stone.")])[1], towers.HUES["black"])


class TowerTable(unittest.TestCase):
    def setUp(self):
        self.table = json.loads(towers.TABLE_PATH.read_text(encoding="utf-8"))["crowns"]

    def test_a_half_fallen_roof_keeps_its_ceiling(self):
        self.assertNotIn("116457", json.loads(towers.TABLE_PATH.read_text(encoding="utf-8"))["unceiled"])

    def test_every_storey_is_boxes_inside_the_small_structure_cap(self):
        for anchor, entry in self.table.items():
            rows = entry.get("placements", []) + entry.get("annex", [])
            self.assertTrue(rows, anchor)
            self.assertLessEqual(towers.triangles(rows), 6000, anchor)
            for row in rows:
                self.assertEqual((row["shape"], row["part"].startswith("tower_"), min(row["size"]) > 0.0), ("box", True, True), anchor)

    def test_a_body_carries_room_numbers_and_boxes_and_no_words(self):
        boxes = {"key", "part", "shape", "role", "layer", "origin", "size", "yaw", "pitch", "material", "colour"}
        for anchor, entry in self.table.items():
            self.assertLessEqual(set(entry), {"rooms", "storey", "family", "placements", "annex"}, anchor)
            self.assertTrue(all(rid.isdigit() for rid in [anchor, *entry["rooms"]]), anchor)
            for row in entry.get("placements", []) + entry.get("annex", []):
                self.assertEqual(set(row), boxes, anchor)
                self.assertRegex(row["key"], r"^tower/\d+$")

    def test_only_the_cap_comes_off_with_the_roof(self):
        for anchor, entry in self.table.items():
            self.assertEqual(entry["family"], "castle", anchor)
            for row in entry.get("placements", []) + entry.get("annex", []):
                self.assertEqual(row["layer"], "roof" if row["part"] in towers.CAPS else "wall", anchor)

    @unittest.skipUnless((towers.ROOT / "data" / "world" / "rooms.json.gz").exists(), "no baked world")
    def test_the_table_is_what_the_rule_makes_today(self):
        self.assertEqual(towers.main(["tower_bodies", "--check"]), 0)


if __name__ == "__main__":
    unittest.main()
