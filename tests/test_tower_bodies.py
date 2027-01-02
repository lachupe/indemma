# tier: fast
# guards: tools/house_lab/tower_bodies.py data/house_kit/tower_bodies.json src/runtime/houses/tower_ways.gd
import itertools
import json
import re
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


OPEN_TOPS = {
    "759": "the words put the walker on the flat roof on top of the tower",
    "11466": "the words put the walker out on the castle battlements",
    "14351": "the words leave the ruined watchtower open above",
    "66711": "the room is the roof of the tower",
    "117251": "the room is the battlements of a tower",
    "117452": "the room is the roof of a tower",
}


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

    def test_the_side_walls_of_two_towers_side_by_side_meet(self):
        made = towers.plans(laid(room(1, "A Tower Room", 1, roofed=True), room(2, "A Tower Stair", 1, y=1, roofed=True)))[0]
        half = towers.CELL_UNITS / 2

        def reach(entry, towards):
            return max(towards * (row["origin"][2] + towards * row["size"][2] / 2) for row in entry["placements"]
                       if row["part"] == "tower_wall" and abs(row["origin"][0] - towers.MIDDLE) < 0.01)

        self.assertAlmostEqual(reach(made["1"], -1), half, places=2)
        self.assertAlmostEqual(reach(made["2"], 1), half, places=2)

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

    def test_the_client_opens_a_found_way_as_wide_as_the_bake_leaves_a_shown_one(self):
        with open("src/runtime/houses/tower_ways.gd", encoding="utf-8") as source:
            held = dict(re.findall(r"const (WIDE|TALL): float = ([0-9.]+)", source.read()))
        self.assertEqual((float(held["WIDE"]), float(held["TALL"])), (towers.DOOR_WIDE, towers.DOOR_TALL))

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
        def open_over(text, roof="", opened=True):
            found = []
            for roofed in (True, False):
                at = laid(room(2, "Atop the Tower", 1, roofed=roofed, text=text, roof=roof, opened=opened))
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
        self.assertEqual(open_over("You are standing on the roof.", opened=False), [])
        self.assertEqual(open_over("The battlements hide the roof in deep darkness."), [])

    def test_a_hide_roof_stays_the_only_roof(self):
        made = towers.plans(laid(room(2, "A Guard Tower", 1, roofed=True, hide=True)))[0]["2"]
        self.assertIn("tower_wall", parts(made))
        self.assertFalse(set(parts(made)) & {"tower_roof", "tower_parapet", "tower_merlon", "tower_corbel"})

    def test_words_of_a_hide_roof_alone_give_no_body_under_a_canopy(self):
        held = room(2, "A Guard Tower", 1, roofed=True, text="A leather canopy shades the floor.")
        self.assertTrue(towers.bare_without_cover(held, True))
        self.assertEqual(towers.plans(laid(held))[0], {})

    def test_an_open_yard_gets_no_walls(self):
        yard = room(1, "A Palisade Yard", 0, roofed=True)
        yard = towers.replace(yard, yard=towers.open_yard(yard, "dirt"))
        self.assertTrue(yard.yard)
        made = towers.plans(laid(yard, room(2, "A Watch Tower", 1, roofed=True)))[0]
        self.assertNotIn("1", made["2"]["rooms"])
        self.assertIn("tower_post", parts(made["2"]))
        self.assertNotIn("tower_wall", parts(made["2"]))

    def test_timber_has_merlons_and_slits_only_when_the_words_say_so(self):
        def built(text, kit):
            return set(parts(towers.plans(laid(room(2, "A Watch Tower", 1, roofed=True, kit=kit, text=text)))[0]["2"]))

        trim = {"tower_merlon", "tower_corbel", "tower_slit"}
        self.assertFalse(built("Small cracks litter the boards.", "orc_watch") & trim)
        self.assertEqual(built("Arrow slits look out below the battlements.", "orc_watch") & trim, {"tower_merlon", "tower_slit"})
        self.assertEqual(built("Cold air.", "orc_stone") & trim, trim)

    def test_the_rooms_own_kit_comes_before_the_kit_below(self):
        def material(below, above):
            at = laid(room(1, "A Tower Room", 0, roofed=True, kit=below), room(2, "A Tower Room", 1, roofed=True, kit=above))
            return {row["material"] for row in towers.plans(at)[0]["1"]["placements"]}

        self.assertEqual(towers.stuff_of([room(1, "A", 0, kit="orc_stone")], [room(2, "B", 1, kit="orc_watch")])[0], "timber")
        self.assertEqual(towers.stuff_of([room(1, "A", 0, kit="orc_stone")], [room(2, "B", 1, kit="unlisted")])[0], "rock")
        self.assertEqual(material("orc_watch", "orc_stone") - {"paint"}, {"timber"})
        self.assertEqual(material("orc_stone", "orc_watch") - {"paint"}, {"rock"})

    def test_a_room_under_a_roof_plan_gets_no_second_body(self):
        made = towers.plans(laid(room(2, "A Guard Tower", 1, roofed=True, crowned=True)))[0]
        self.assertFalse(made.get("2", {}).get("placements"))

    def test_the_trim_stops_short_of_a_wall_face(self):
        made = towers.plans(laid(room(2, "A Tower Room", 1, roofed=True)))[0]["2"]
        walls = [towers.extent(row) for row in made["placements"] if row["part"] == "tower_wall"]
        for row in made["placements"]:
            if row["part"] not in towers.TRIM:
                continue
            box = towers.extent(row)
            for axis in (0, 2):
                for end in (0, 1):
                    self.assertFalse([w for w in walls if abs(w[axis][end] - box[axis][end]) < 0.002 and towers.meets(box, w, axis)], row["key"])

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

    def test_walls_lent_by_another_room_do_not_dress_an_elven_house(self):
        def dressed(*rooms):
            return {row["material"] for row in towers.plans(laid(*rooms))[0]["1"]["placements"]} - {"paint"}

        lent = {"roofed": True, "kit": "havens_house", "walls": "hewn_rock", "lent": True}
        cellar = room(3, "A Cellar", -1, roofed=True, walls="hewn_rock")
        self.assertEqual(dressed(room(1, "A Small Tower", 0, **lent), cellar), {"even_plaster"})
        self.assertEqual(dressed(room(1, "A Small Tower", 0, **{**lent, "walls": "dressed_stone", "lent": False})), {"ashlar"})
        self.assertEqual(towers.stuff_of([room(1, "A Wooden Tower", 0, text="You stand in a wooden tower.", **lent)])[0], "timber")
        self.assertEqual(dressed(room(1, "A Small Tower", 0, **{**lent, "walls": "dressed_stone"}), room(2, "A Small Tower", 1, **{**lent, "walls": "dressed_stone", "lent": False})), {"ashlar"})

    def test_plaster_has_battlements_only_when_the_words_say_so(self):
        for text, held in (("A quiet room.", False), ("It looks out between the battlements.", True)):
            made = towers.plans(laid(room(1, "A Small Tower", 0, roofed=True, kit="havens_house", text=text)))[0]
            self.assertEqual("tower_merlon" in parts(made["1"]), held, text)

    def test_a_glass_ceiling_is_glass_outside_too_over_a_closed_floor(self):
        made = towers.plans(laid(room(1, "A Small Tower", 0, roofed=True), room(2, "A Small Tower", 1, roofed=True, crowned=True, glazed=True)))[0]
        rows = [row for entry in made.values() for row in entry["placements"]]
        panes = [row for row in rows if row["part"] == "tower_pane"]
        decks = [row for row in rows if row["part"] == "tower_roof"]
        self.assertEqual({row["material"] for row in panes}, {"clear_glass"})
        self.assertEqual(len(decks), 1)
        self.assertLess(towers.extent(decks[0])[1][1], LEVEL)
        self.assertAlmostEqual(min(row["origin"][1] for row in panes) - decks[0]["origin"][1], LEVEL, delta=0.5)

    def test_rooms_inside_a_shell_model_get_no_second_body(self):
        at = laid(room(1, "A Tower", 0, roofed=True, stable="mm:1"), room(2, "A Tower", 1, roofed=True), room(3, "A Tower", 3, roofed=True), room(4, "A Tower", 5, roofed=True))
        held = towers.in_shells(at, {"mm:1": 15.5})
        self.assertEqual(set(towers.shelled(at, {"mm:1": 15.5})), {r.id for r in held.values() if r.bodied})
        self.assertEqual({r.id for r in held.values() if r.bodied}, {"1", "2", "3"})
        self.assertEqual({r.id for r in towers.in_shells(at, {}).values() if r.bodied}, set())

    def spans(self, entry, storey):
        walls = [row for row in entry["placements"] if row["part"] == "tower_wall" and row["origin"][1] - row["size"][1] / 2 < storey * LEVEL + 1 < row["origin"][1] + row["size"][1] / 2]
        return round(max(r["origin"][0] + r["size"][0] / 2 for r in walls) - min(r["origin"][0] - r["size"][0] / 2 for r in walls), 1)

    def test_each_storey_is_as_wide_as_its_own_room(self):
        wide = (-0.5, -0.5, 1.5, 0.5)
        for lower, upper in ((wide, towers.UNIT), (towers.UNIT, wide)):
            made = towers.plans(laid(room(1, "A Watchtower", 0, roofed=True, rect=lower), room(2, "A Tower Room", 1, roofed=True, rect=upper)))[0]
            low, high = ((r[2] - r[0]) * towers.CELL_UNITS + 0.4 for r in (lower, upper))
            self.assertEqual((self.spans(made["1"], 0), self.spans(made["1"], 1)), (round(low, 1), round(high, 1)))

    def test_a_stairwell_two_storeys_high_keeps_its_walls_beside_a_half_deep_upper_floor(self):
        def well(rise, lower):
            at = laid(room(1, "Tower Stairwell", 0, roofed=True, rect=lower, rise=rise), room(2, "The Tower's Second Floor", 1, roofed=True, rect=(-0.5, 0.0, 0.5, 0.5)))
            return towers.plans(at)[0]["1"]

        def south(entry, storey):
            return max(row["origin"][2] + row["size"][2] / 2 for row in entry["placements"]
                       if row["part"] == "tower_wall" and row["size"][0] > row["size"][2] and abs(row["origin"][1] - (storey + 0.5) * LEVEL) < LEVEL / 2)

        half = (-0.5, -0.5, 0.5, 0.0)
        tall, low = well(LEVEL, half), well(0.0, half)
        self.assertAlmostEqual(south(tall, 1), south(tall, 0), places=2)
        self.assertLess(south(low, 1), south(low, 0) - towers.CELL_UNITS / 4)
        self.assertEqual(well(LEVEL, (-0.5, -0.5, 0.0, 0.0)), well(0.0, (-0.5, -0.5, 0.0, 0.0)))

    def test_the_ground_storey_of_a_tall_stairwell_reaches_under_the_half_deep_floor_over_it(self):
        def north(rise, storey):
            at = laid(room(1, "Tower Stairwell", 0, roofed=True, rect=(-0.5, -0.5, 0.5, 0.0), rise=rise),
                      room(2, "The Tower's Second Floor", 1, roofed=True, rect=(-0.5, 0.0, 0.5, 0.5)))
            return sorted({round(row["origin"][2], 2) for row in towers.plans(at)[0]["1"]["placements"]
                           if row["part"] == "tower_wall" and row["size"][0] > row["size"][2]
                           and abs(row["origin"][1] - (storey + 0.5) * LEVEL) < LEVEL / 2})

        ground = north(LEVEL, 0)
        self.assertEqual(len(ground), 2)
        self.assertAlmostEqual(ground[0], min(north(0.0, 1)), places=2)
        self.assertGreater(min(north(0.0, 0)), ground[0] + towers.CELL_UNITS / 4)

    def test_a_stair_to_the_side_opens_the_wall_at_its_head_and_not_at_its_foot(self):
        upper = room(2, "The Tower's Second Floor", 1, roofed=True, ways=frozenset({"south"}), rect=(-0.5, 0.0, 0.5, 0.5))
        foot = room(1, "Tower Stairwell", 0, roofed=True, ways=frozenset({"north"}), rect=(-0.5, -0.5, 0.5, 0.0))
        self.assertEqual(len(towers.doors_of(foot, None, {"north": upper})), 2)
        stair = towers.replace(foot, stairs=frozenset({"north"}))
        self.assertEqual(towers.doors_of(stair, None, {"north": upper}), ())
        self.assertEqual(len(towers.doors_of(stair, None, {"north": towers.replace(upper, cell=(0, 1, 0))})), 1)
        self.assertTrue(towers.doors_of(upper, None, {"south": stair}))

    def test_no_wall_comes_down_across_another_floor(self):
        at = laid(room(1, "Castle Yard", 0), room(3, "A Storeroom", 0, x=1, roofed=True, key="3"),
                  room(2, "In the Tower", 1, roofed=True, rect=(-0.5, -0.5, 1.0, 0.5)))
        made = towers.plans(at)[0]
        self.assertTrue(made["2"]["placements"])
        self.assertEqual(through_floors(made, at), [])

    def test_a_way_to_a_narrower_neighbour_is_opened_where_the_floors_touch(self):
        below = room(1, "A Stairwell", 0, x=1, y=-1, roofed=True, key="1")
        upper = room(2, "A Tower Room", 1, roofed=True, ways=frozenset({"south"}), rect=(-0.5, -0.5, 1.5, 0.5))
        doors = towers.doors_of(upper, beyond={"south": below})
        self.assertEqual(doors, ((0, -0.5, 0.5), (0, -0.5, 1.0)))
        at = laid(below, towers.replace(upper, doors=doors))
        self.assertEqual(shut_exits(towers.plans(at)[0], at), [])

    def test_a_named_room_of_another_house_is_no_tower_storey(self):
        top = room(2, "In the Tower", 1, roofed=True)
        self.assertFalse(towers.joined(room(1, "Bakery", 0, roofed=True), top))
        self.assertTrue(towers.joined(room(1, "Guard Room", 0, roofed=True), top))
        self.assertTrue(towers.joined(room(1, "Bakery", 0, roofed=True, flights=frozenset({"up"})), top))

    def test_a_room_sharing_the_cell_lends_no_way_to_another_house(self):
        tower = room(1, "A Tower Room", 1, roofed=True)
        other = room(2, "A Kitchen", 1, roofed=True, ways=frozenset({"north"}))
        self.assertEqual(towers.merged([other, tower]).ways, frozenset())
        self.assertEqual(towers.merged([towers.replace(other, key="1"), towers.replace(tower, key="1")]).ways, frozenset({"north"}))

    def test_a_wall_the_words_call_missing_stays_broken(self):
        made = towers.plans(laid(room(2, "A Tower Room", 1, roofed=True, text="The north wall is missing.")))[0]["2"]
        north = [row for row in made["placements"] if row["origin"][2] < -towers.HALF / 2 and row["size"][2] < 1.5
                 and row["origin"][1] > 0.0]
        self.assertEqual({row["part"] for row in north} & {"tower_wall", "tower_slit", "tower_merlon"}, set())
        self.assertIn("tower_broken", [row["part"] for row in north])

    def test_words_that_deny_windows_cut_no_slits(self):
        for text in ("There are no windows.", "It has no arrow slits or windows.", "Not a window is in sight."):
            made = towers.plans(laid(room(2, "A Tower Room", 1, roofed=True, text=text)))[0]["2"]
            self.assertNotIn("tower_slit", parts(made), text)

    def test_a_top_with_no_wall_and_no_body_under_it_gets_nothing(self):
        def top(**under):
            return towers.plans(laid(room(1, "A Staircase", 1, roofed=True, **under), room(2, "Tower at the Gate", 2, parapet=True)))[0]
        self.assertNotIn("2", top())
        self.assertIn("2", top(bodied=True))

    def test_a_storey_shared_by_two_entries_of_one_house_is_drawn_once(self):
        at = laid(room(1, "A Watchtower", 0, roofed=True, key="1"), room(2, "A Tower Room", 1, roofed=True, key="1"),
                  room(3, "A Tower Room", 2, roofed=True, key="1"))
        table = towers.plans(at)[0]
        self.assertEqual(sorted(table), ["1", "2", "3"])
        for order in (["1", "2", "3"], ["3", "2", "1"]):
            self.assertEqual(coinciding(as_drawn(order, table, at)), [], order)
        self.assertAlmostEqual(foot(table["3"]), -2 * LEVEL - towers.DEEP)

    def test_a_room_under_a_drawn_roof_plan_gets_no_body_of_its_own(self):
        made = towers.plans(laid(room(1, "A Watchtower", 0, roofed=True), room(2, "A Tower Room", 1, roofed=True, crowned=True)))[0]
        self.assertEqual(sorted(made), ["1"])


def as_drawn(anchors, table, at):
    shown, drawn = set(), []
    by_id = {r.id: r for r in at.values()}
    for anchor in anchors:
        host, entry = by_id[anchor], table[anchor]
        ax, ay = towers.middle_of(host)
        move = (ax * towers.CELL_UNITS, host.cell[2] * LEVEL, -ay * towers.CELL_UNITS)
        rows = [row for row in entry.get("placements", []) if row.get("of") not in shown]
        shown |= {row["of"] for row in entry.get("placements", []) if "of" in row}
        for row in rows + entry.get("annex", []):
            drawn.append((anchor, row["part"], tuple((c + m - s / 2, c + m + s / 2) for c, m, s in zip(row["origin"], move, row["size"], strict=True))))
    return drawn


def coinciding(drawn):
    found = []
    for (a, part, box), (b, other, over) in itertools.combinations(drawn, 2):
        shared = [min(p[1], q[1]) - max(p[0], q[0]) for p, q in zip(box, over, strict=True)]
        long = 0 if box[0][1] - box[0][0] > box[2][1] - box[2][0] else 2
        if part == other and min(shared) > 0.01 and shared[long] > towers.THICK + 0.05:
            found.append((a, b, part))
    return found


UNIT_CELL = towers.CELL_UNITS
STANDING = ("tower_wall", "tower_broken", "tower_curtain", "tower_parapet", "tower_corbel")


def boxes(table, at, part_names):
    by_id = {r.id: r for r in at.values()}
    for anchor, entry in table.items():
        host = by_id[anchor]
        ax, ay = towers.middle_of(host)
        for row in entry.get("placements", []) + entry.get("annex", []):
            if row["part"] not in part_names:
                continue
            x, y, z = row["origin"]
            yield (anchor, row["part"], host.frame,
                   (ax + x / UNIT_CELL, ay - z / UNIT_CELL), (row["size"][0] / UNIT_CELL, row["size"][2] / UNIT_CELL),
                   (host.cell[2] + (y - row["size"][1] / 2) / LEVEL, host.cell[2] + (y + row["size"][1] / 2) / LEVEL),
                   0 if abs(row["size"][2] - towers.THICK) < 0.002 else 1)


def through_floors(table, at):
    floors = towers.floors_of(at)
    found = []
    for anchor, part, frame, centre, size, (low, high), along in boxes(table, at, STANDING):
        across = 1 - along
        for level in range(int(low // 1), int(high // 1) + 1):
            if not low < level + 1.0 / LEVEL < high:
                continue
            for floor in floors.get((frame, level), []):
                shared = min(centre[along] + size[along] / 2, floor[along + 2]) - max(centre[along] - size[along] / 2, floor[along])
                if floor[across] + towers.INTO < centre[across] < floor[across + 2] - towers.INTO and shared > 0.3 / UNIT_CELL:
                    found.append((anchor, part, level))
    return sorted(set(found))


def shut_exits(table, at):
    walls = [box for box in boxes(table, at, ("tower_wall", "tower_broken", "tower_curtain"))]
    found = []
    for held in at.values():
        for along, line, pos in held.doors or ():
            level = held.cell[2] + 1.0 / LEVEL
            for anchor, part, frame, centre, size, (low, high), runs in walls:
                if (frame == held.frame and runs == along and low < level < high
                        and abs(centre[1 - along] - line) < size[1 - along] / 2
                        and min(centre[along] + size[along] / 2, pos + 2.0 / UNIT_CELL) - max(centre[along] - size[along] / 2, pos - 2.0 / UNIT_CELL) > 0.01 / UNIT_CELL):
                    found.append((anchor, part, held.id, towers.SIDES[along], round(line, 3), round(pos, 3)))
    return sorted(set(found))


class TowerTable(unittest.TestCase):
    def setUp(self):
        self.table = json.loads(towers.TABLE_PATH.read_text(encoding="utf-8"))["crowns"]

    def test_the_client_cuts_through_every_wall_piece_and_never_through_a_floor(self):
        with open("src/runtime/houses/tower_ways.gd", encoding="utf-8") as source:
            thickest = float(re.search(r"const THICKEST: float = ([0-9.]+)", source.read()).group(1))
        for anchor, entry in self.table.items():
            for row in entry.get("placements", []) + entry.get("annex", []):
                flat = row["part"] in ("tower_deck", "tower_roof", "tower_pane")
                self.assertEqual(min(row["size"][0], row["size"][2]) > thickest, flat, f"{anchor} {row['key']} {row['part']}")

    def test_no_room_of_a_shell_model_has_a_body_in_the_table(self):
        shelled = {key.partition(":")[2] for key in towers.shells()}
        self.assertTrue(shelled)
        self.assertEqual(shelled & {rid for entry in self.table.values() for rid in entry["rooms"]}, set())

    def test_a_half_fallen_roof_keeps_its_ceiling(self):
        self.assertNotIn("116457", json.loads(towers.TABLE_PATH.read_text(encoding="utf-8"))["unceiled"])

    def test_every_storey_is_boxes_inside_the_small_structure_cap(self):
        for anchor, entry in self.table.items():
            rows = entry.get("placements", []) + entry.get("annex", [])
            self.assertTrue(rows, anchor)
            self.assertLessEqual(towers.triangles(rows), 6000, anchor)
            for row in rows:
                self.assertEqual((row["shape"], row["part"].startswith("tower_"), min(row["size"]) > 0.0), ("box", True, True), anchor)

    def test_no_two_boxes_of_one_body_share_a_face_that_shows(self):
        def shows(boxes, a, b, axis, end):
            others = [i for i in range(3) if i != axis]
            spans = [(max(a[i][0], b[i][0]), min(a[i][1], b[i][1])) for i in others]
            if any(high - low <= 0.002 for low, high in spans):
                return False
            for u in (0.02, 0.5, 0.98):
                for v in (0.02, 0.5, 0.98):
                    point = [a[axis][end] + (0.005 if end else -0.005)] * 3
                    for i, (low, high), share in zip(others, spans, (u, v), strict=True):
                        point[i] = low + (high - low) * share
                    if not any(all(box[i][0] <= point[i] <= box[i][1] for i in range(3)) for box in boxes):
                        return True
            return False

        for anchor, entry in self.table.items():
            for key in ("placements", "annex"):
                boxes = [towers.extent(row) for row in entry.get(key, [])]
                for n, a in enumerate(boxes):
                    for b in boxes[n + 1:]:
                        for axis in range(3):
                            for end in (0, 1):
                                if abs(a[axis][end] - b[axis][end]) < 0.002:
                                    self.assertFalse(shows(boxes, a, b, axis, end), (anchor, "xyz"[axis], a, b))

    def test_no_window_piece_floats_without_a_wall_behind_it(self):
        for anchor, entry in self.table.items():
            for rows in (entry.get("placements", []), entry.get("annex", [])):
                walls = [towers.extent(row) for row in rows if row["part"] == "tower_wall"]
                for row in rows:
                    if row["part"] not in ("tower_slit", "tower_lintel"):
                        continue
                    box = towers.extent(row)
                    behind = [wall for wall in walls if all(min(box[i][1], wall[i][1]) - max(box[i][0], wall[i][0]) > -0.05 for i in range(3))]
                    self.assertTrue(behind, f"{anchor} {row['key']}")

    def test_every_ground_storey_wall_reaches_its_floor(self):
        for anchor, entry in self.table.items():
            for rows, floor in ((entry.get("placements", []), -entry["storey"] * LEVEL), (entry.get("annex", []), 0.0)):
                for row in rows:
                    low, high = towers.extent(row)[1]
                    if row["part"] != "tower_wall" or min(high, floor + LEVEL - 0.5) <= max(low, floor + 0.5):
                        continue
                    self.assertTrue(low <= floor + 0.002 or abs(low - floor - towers.DOOR_TALL) < 0.002, f"{anchor} {row['key']}")

    def test_a_body_carries_room_numbers_and_boxes_and_no_words(self):
        boxes = {"key", "part", "shape", "role", "layer", "origin", "size", "yaw", "pitch", "material", "colour"}
        for anchor, entry in self.table.items():
            self.assertLessEqual(set(entry), {"rooms", "storey", "family", "placements", "annex"}, anchor)
            self.assertTrue(all(rid.isdigit() for rid in [anchor, *entry["rooms"]]), anchor)
            for row in entry.get("placements", []) + entry.get("annex", []):
                self.assertEqual(set(row) - {"of"}, boxes, anchor)
                self.assertRegex(row["key"], r"^tower/\d+$")
                self.assertRegex(row.get("of", "0,0,0"), r"^-?\d+,-?\d+,(\d+|top)$")

    def test_only_the_cap_comes_off_with_the_roof(self):
        for anchor, entry in self.table.items():
            self.assertEqual(entry["family"], "castle", anchor)
            for row in entry.get("placements", []) + entry.get("annex", []):
                self.assertEqual(row["layer"], "roof" if row["part"] in towers.CAPS else "wall", anchor)


@unittest.skipUnless((towers.ROOT / "data" / "world" / "rooms.json.gz").exists(), "no baked world")
class TowerTown(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.at = towers.laid_rooms(towers.ROOT / "data" / "world")
        cls.table = json.loads(towers.TABLE_PATH.read_text(encoding="utf-8"))["crowns"]

    def test_the_table_is_what_the_rule_makes_today(self):
        made = towers.plans(self.at)[0]
        self.assertEqual(towers.TABLE_PATH.read_text(encoding="utf-8"), towers.text_of(made, towers.unceiled(made, self.at), towers.shelled(self.at, towers.shells())))

    def test_no_body_wall_crosses_a_floor(self):
        self.assertEqual(through_floors(self.table, self.at), [])

    def test_no_house_draws_two_boxes_in_one_place(self):
        by_id = {r.id: r for r in self.at.values()}
        houses = {}
        for anchor in sorted(self.table, key=int):
            houses.setdefault((by_id[anchor].frame, by_id[anchor].key or anchor), []).append(anchor)
        for house, anchors in houses.items():
            for order in (anchors, anchors[::-1]):
                self.assertEqual(coinciding(as_drawn(order, self.table, self.at)), [], (house, order))

    def test_no_way_out_is_behind_a_body_wall(self):
        self.assertEqual(shut_exits(self.table, self.at), [])

    def test_a_named_open_top_loses_its_ceiling_once_its_open_row_is_written(self):
        unceiled = json.loads(towers.TABLE_PATH.read_text(encoding="utf-8"))["unceiled"]
        opened = {held.id for held in self.at.values() if held.opened}
        for rid, reason in OPEN_TOPS.items():
            with self.subTest(room=rid, reason=reason):
                if rid not in opened:
                    self.skipTest(f"{rid} waits for its open row in the readings: {reason}")
                self.assertIn(rid, unceiled)


if __name__ == "__main__":
    unittest.main()
