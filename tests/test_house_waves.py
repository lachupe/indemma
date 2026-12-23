"""The rollout's rule for free-standing buildings (FEAT.271), on made-up buildings: its separate place, its model type, its seat.

    python3 -m unittest tests.test_house_waves
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

from bake.land import house_solve  # noqa: E402
import gem_spec  # noqa: E402
import house_models  # noqa: E402
import house_spaces  # noqa: E402
import house_waves as w  # noqa: E402

RECT = (0.0, 0.0, 1.0, 1.0)


def row(**more):
    r = {"names": ["A House"], "kind": "house", "rooms": ["1"]}
    r.update(more)
    return r


class Place(unittest.TestCase):
    def test_an_instance_by_default_even_for_several_rooms(self):
        self.assertEqual(w.place_of(["1", "2"], {"1": (0, 0, 0), "2": (1, 0, 0)}, {})[0], "instance")

    def test_rooms_sharing_a_cell_are_a_miniature_up_to_three(self):
        cells = {str(i): (0, 0, 0) for i in range(3)}
        self.assertEqual(w.place_of(list(cells), cells, {})[0], "miniature")
        cells["3"] = (0, 0, 0)
        self.assertTrue(w.place_of(list(cells), cells, {})[2])

    def test_a_space_of_exactly_these_rooms_keeps_its_id(self):
        self.assertEqual(w.place_of(["1"], {"1": (0, 0, 0)}, {"1": ("space:x", ["1"])})[:2], ("instance", "space:x"))

    def test_a_space_of_only_some_of_its_rooms_is_refused(self):
        self.assertTrue(w.place_of(["1", "2"], {"1": (0, 0, 0), "2": (1, 0, 0)}, {"2": ("space:x", ["2"])})[2])

    def test_a_larger_place_is_refused(self):
        self.assertTrue(w.place_of(["1"], {"1": (0, 0, 0)}, {"1": ("space:x", ["1", "9"])})[2])


class Standing(unittest.TestCase):
    ROOMS = {"1": {"exits": [("north", ["2"], []), ("south", ["3"], [])]}, "2": {"exits": [("south", ["1"], [])]}, "3": {"exits": [("north", ["1"], [])]}}

    def test_the_census_takes_the_bake_s_fit(self):
        from bake.room_rules.side_records import door_models
        cabin = w.model_path("Small_Cabin")
        front = {"room": "1", "dir": "north", "to": "2", "door": False}
        ways = [("1", "north", "2"), ("1", "south", "3")]
        self.assertEqual(w.standing(cabin, ("2", "south"), ["1"], self.ROOMS), door_models.fit(cabin, front, ways, "1", door_models.family(cabin)))

    def test_a_model_stands_only_with_a_doorway_on_every_exit_side(self):
        from bake.room_rules import model_doors
        cabin = w.model_path("Small_Cabin")
        one_way = {"1": {"exits": self.ROOMS["1"]["exits"][:1]}}
        self.assertEqual(w.standing(cabin, ("2", "south"), ["1"], one_way)["model"], cabin)
        through = w.standing(cabin, ("2", "south"), ["1"], self.ROOMS)
        offered = model_doors.doorways(through["model"]) if through["model"] else {}
        self.assertTrue(not through["model"] or {"front", "back"} <= set(offered), through)

    def test_a_type_is_named_by_its_file(self):
        self.assertEqual(w.type_named(w.model_path("Small_Cabin")), "Small_Cabin")
        self.assertEqual(w.type_named("res://assets/props/none/Nothing.glb"), "")


class Type(unittest.TestCase):
    def test_what_has_no_name_says_why(self):
        self.assertEqual(w.type_of(row(names=[""]), "", "")[0], "")
        self.assertTrue(w.type_of(row(names=[""]), "", "")[1])

    def test_a_temple_a_crypt_and_a_tower_stand_as_models(self):
        # the user, 2026-11-25: the temples and the crypt get models, not exceptions; a tower takes the bake's tower front
        for kind in ("temple", "crypt", "tower", "dugout"):
            picked = w.type_of(row(kind=kind), "", "")[0]
            self.assertTrue(picked, kind)
            if picked != w.TOWER:
                path = w.model_path(picked)
                self.assertTrue(os.path.exists(os.path.join(ROOT, path.removeprefix("res://"))), "%s: %s is not installed" % (kind, path))
            self.assertGreater(w.type_size(picked, kind)[0], 0.0)

    def test_a_crypt_stands_at_a_huts_share(self):
        self.assertAlmostEqual(w.type_size("Dark_Chapel", "crypt")[0], house_spaces.SHARE["hut"] * w.CELL)
        self.assertGreaterEqual(w.door_of("Dark_Chapel", "crypt", w.doors()), gem_spec.OPENING_MIN["door"])

    def test_every_type_picked_has_a_measured_door_of_at_least_a_door(self):
        words = ("A Barn", "A Shed", "An Old Mill", "The Boat House", "A Tent", "A Hut", "A Farm", "A Cottage", "A House")
        for name in words:
            for culture, state in (("", ""), ("dunland", ""), ("", "ruined")):
                picked = w.type_of(row(names=[name]), culture, state)[0]
                self.assertGreaterEqual(float(house_models.MODELS[picked]["door"]["width"]), gem_spec.OPENING_MIN["door"], picked)


class Dwellings(unittest.TestCase):
    """FEAT.271 step 1 (i): a dwelling the words name (a hollow tree, a hive, a tent, an inn of a town's terrain) is a building with a kind and an
    installed model, drawn where it stands; land that is no dwelling stays none."""

    def census(self):
        return w.load_census()

    def model(self, name, desc="", culture=""):
        c = self.census()
        r = {"names": [name], "kind": c.kind_of([name], [desc]), "rooms": ["1"]}
        return r["kind"], w.in_place_model(r, culture, "", False)

    def test_a_dwelling_named_by_its_words_gets_a_kind_and_an_installed_model(self):
        for name, desc, kind in (("Inside an Oak", "", "tree home"), ("Hideout inside a Tree", "", "tree home"), ("Inside the Belly of an Old Tree", "", "tree home"),
                                 ("An Abandoned Ent-home", "", "tree home"), ("Inside a Fallen Tree", "", "tree home"), ("Inside the Hive", "", "hive"),
                                 ("Grocer's Tent", "", "tent"), ("Rough Barracks", "Lines of beds fill this long flat tent, one of the biggest in the fort.", "tent"),
                                 ("The Floating Log", "You stand in a small inn.", "inn or shop")):
            got_kind, path = self.model(name, desc)
            self.assertEqual(got_kind, kind, name)
            self.assertTrue(path.startswith("res://"), name)
            self.assertTrue(os.path.exists(os.path.join(ROOT, path.removeprefix("res://"))), "%s: %s is not installed" % (name, path))

    def test_a_dead_or_fallen_tree_takes_its_own_piece(self):
        self.assertEqual(self.model("Inside a Fallen Tree")[1], w.piece_path("lcplants_fallen_trunk_c"))
        self.assertEqual(self.model("Inside a Decaying Tree")[1], w.piece_path("single_tree_hollow_old"))
        self.assertEqual(self.model("Within an Old Oak")[1], w.piece_path("mapedits_b_tree_trunk_giant_chamber"))

    def test_a_hollow_trunk_and_a_dugout_are_dwellings_by_their_words(self):
        c = self.census()
        trunk = "Inside the hollow, rotten trunk of this giant, fallen tree the wood has become spongy and wet."
        self.assertEqual(c.kind_of(["Huge, Rotten Trunk"], [trunk]), "tree home")
        self.assertTrue(c.names_itself("Huge, Rotten Trunk", trunk))
        self.assertEqual(c.kind_of(["Dugout Room in the Brambles"], [""]), "dugout")
        self.assertFalse(c.names_itself("Misty Woodland", "You stand within a hollow between the hills, an old oak above."))

    def test_words_that_say_a_room_is_a_building_and_words_that_do_not(self):
        c = self.census()
        for name, desc in (("Tailor's Shop", ""), ("Troll's Hideout", "As you enter this small house, you notice how dirty it is."),
                           ("The Golden Perch", "This is the famous Golden Perch Inn, where all hobbits long to go."), ("Inside an Oak", "")):
            self.assertTrue(c.names_itself(name, desc), name)
        for name, desc in (("Utterly Dark Forest", "Despite the utter darkness of this part of the forest, the undergrowth is quite developed."),
                           ("Bushy Fields behind a Shack", ""), ("East of the Decaying Hut", ""), ("Within the Trees", ""),
                           ("A Huge Tree", "A gigantic tree, at least a hundred feet high is standing here.")):
            self.assertFalse(c.names_itself(name, desc), name)

    def test_a_tower_named_beside_a_tent_is_still_a_tower(self):
        self.assertEqual(self.census().kind_of(["North Tower", "A Tent"], []), "tower")

    def test_an_answer_stays_when_the_world_is_baked_with_it(self):
        import json
        import tempfile
        answered = {"rooms": ["5"], "status": "in place", "model": "res://x.glb", "drawn": "kit walls"}
        with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as handle:
            json.dump({"rows": [answered, {"rooms": ["9"], "status": "in place", "model": "res://y.glb"}]}, handle)
        try:
            got = w.kept_answers([{"rooms": ["5"], "status": "refused", "drawn": "model"}, {"rooms": ["7"], "status": "in place", "drawn": "kit walls"}], handle.name)
        finally:
            os.unlink(handle.name)
        self.assertEqual([r["rooms"][0] for r in got], ["5", "7", "9"])
        self.assertEqual(got[0], answered)


class ShireWave(unittest.TestCase):
    def test_a_house_in_hobbit_country_is_a_low_hobbit_building(self):
        self.assertTrue(w.type_of(row(names=["A Large Smial"]), "hobbit", "", shire=True)[0].startswith("Hobbit_"))
        self.assertEqual(w.type_of(row(names=["Pawn Shop"]), "", "", shire=True)[0], "Hobbit_Stone_Cottage")
        self.assertIn(w.type_of(row(names=["A Home"]), "", "", shire=True)[0], w.HOBBIT_HOMES)
        self.assertEqual(w.type_of(row(names=["A Barn"]), "", "", shire=True)[0], "Barn")

    def test_a_course_goes_on_as_itself_to_an_openings_corner(self):
        from bake.side_pieces import side_small as small
        built = ("fence", "drystone_wall", "building_back")
        self.assertEqual(small.join_kind("fence", "building_back", built), "fence")
        self.assertEqual(small.join_kind("fence", "shore", built), "shore")
        self.assertEqual(small.join_kind("bramble", "drystone_wall", built), "drystone_wall")

    def test_a_built_run_takes_no_other_built_kind_unless_words_name_it(self):
        from bake.side_pieces import side_small as small
        built = ("fence", "drystone_wall")
        total = {"fence": 3.0, "drystone_wall": 1.0, "bramble": 1.0}
        self.assertEqual(set(small.course_pool("fence", total, [{"fence": "words"}], built)), {"fence", "bramble"})
        self.assertIn("drystone_wall", small.course_pool("fence", total, [{"drystone_wall": "words"}], built))
        self.assertEqual(small.course_pool("bramble", total, [{}], built), total)

    def test_a_room_with_no_area_takes_the_nearest_named_one(self):
        rooms = {"1": {"area": "", "exits": [("east", ["2"], [])]}, "2": {"area": "", "exits": [("east", ["3"], []), ("west", ["1"], [])]},
                 "3": {"area": "the Shire", "exits": []}, "4": {"area": "", "exits": []}}
        self.assertEqual(w.nearest_area("1", rooms), "the Shire")
        self.assertEqual(w.nearest_area("4", rooms), "")


class Seat(unittest.TestCase):
    def seat(self, land, door=1.2):
        return w.seat(land, RECT, "north", 0.0, 8.0, 6.0, door)[0]

    def test_flat_land_keeps_the_default(self):
        got = self.seat(lambda _a, _b: 0.5)
        self.assertEqual((got["how"], got["along"], got["scale"]), ("as it stands", 0.0, 1.0))
        self.assertNotIn("inside", got)                 # no seat inside the doorstep room (ADR 0163)

    def test_a_flatter_place_along_the_side_comes_before_a_smaller_model(self):
        got = self.seat(lambda a, _b: -9.0 if a < 0.2 else 0.0)
        self.assertEqual((got["how"], got["scale"]), ("slid along the side", 1.0))

    def test_a_door_that_would_shrink_under_a_door_is_not_shrunk(self):
        low = lambda a, b: -9.0 if b > 1.0 and (a < 0.15 or a > 0.85) else 0.0        # only a narrower model holds
        self.assertLess(self.seat(low, 1.4)["scale"], 1.0)
        got = self.seat(low, gem_spec.OPENING_MIN["door"])
        self.assertTrue(got is None or got["scale"] == 1.0)

    def test_land_too_low_everywhere_has_no_seat(self):
        self.assertIsNone(self.seat(lambda _a, _b: -9.0))

    def test_a_cut_bank_stands_only_within_its_height(self):
        self.assertIn("cut bank", self.seat(lambda _a, _b: w.BANK_MOST - 0.5)["how"])
        self.assertIsNone(self.seat(lambda _a, _b: w.BANK_MOST + 0.5))


class Cellar(unittest.TestCase):
    def rooms(self):
        return {"1": {"x": 5, "y": 5, "z": 0, "exits": [("north", ["9"], []), ("down", ["2"], [])]}, "2": {"x": 5, "y": 4, "z": 0, "exits": [("up", ["1"], [])]}}

    def held(self, line):
        rooms = self.rooms()
        spaces = {"space:h": {"rooms": {"1", "2"}}}
        kept, _spaces, _out = house_solve.held(spaces, {"1", "2"}, set(), {"spaces": {"space:h": dict(line, house_model=True)}}, rooms)
        self.assertEqual(kept, {"1", "2"})
        return rooms["2"]

    def test_a_marked_house_keeps_its_cellar_under_it(self):
        got = self.held({"house_under": True})
        self.assertEqual((got["x"], got["y"], got["z"]), (5, 5, -1))

    def test_an_unmarked_house_keeps_its_cellar_where_it_was(self):
        got = self.held({})
        self.assertEqual((got["x"], got["y"], got["z"]), (5, 4, 0))

    def test_the_rule_of_the_found_layer_marks_it(self):
        found = {"mume:7": {"found": {"move": {"how": "under its way up"}}}}
        self.assertTrue(w.moved_under(found, {"server": "7"}))
        self.assertFalse(w.moved_under(found, {"server": "8"}))


class Moving(unittest.TestCase):
    def held(self, **space):
        rooms = {"1": {"x": 5, "y": 5, "z": 0, "exits": [("west", ["9"], [])]}, "9": {"x": 14, "y": 8, "z": 0, "mmapper": (4, 5, 0), "exits": [("east", ["1"], [])]}}
        spaces = {"space:h": dict({"rooms": {"1"}, "front": "9", "footprint": [(15, 8)]}, **space)}
        for _ in range(2):
            house_solve.held(spaces, {"1"}, set(), {"spaces": {"space:h": {"house_model": True}}}, rooms)
        return rooms

    def test_the_rooms_of_a_house_go_where_its_moved_front_went(self):
        room = self.held()["1"]
        self.assertEqual((room["x"], room["y"], room["z"], room["mmapper"]), (15, 8, 0, (5, 5, 0)))

    def test_a_front_moved_to_the_house_leaves_the_house_where_it_stands(self):
        room = self.held(footprint=[(5, 5)])["1"]
        self.assertEqual((room["x"], room["y"], room["z"]), (5, 5, 0))
        self.assertNotIn("mmapper", room)


class Joining(unittest.TestCase):
    """A building takes its own cellar or loft of any terrain; one whose every way leads into one place is that place's; one in a place the hand
    rejected stays as it is."""
    ROOMS = {"1": {"exits": [("south", ["9"], []), ("down", ["2"], [])]}, "2": {"exits": [("up", ["1"], [])]},
             "3": {"exits": [("down", ["1"], []), ("east", ["9"], [])]}, "9": {"exits": [("north", ["1"], [])]},
             "5": {"exits": [("east", ["6"], [])]}, "6": {"exits": [("west", ["5"], []), ("up", ["7"], [])]}, "7": {"exits": [("down", ["6"], [])]}}

    def test_a_cellar_reached_only_from_the_house_is_its_room(self):
        self.assertEqual(w.cellars(["1"], self.ROOMS), ["1", "2"])

    def test_a_room_with_a_way_out_of_its_own_is_no_cellar(self):
        self.assertEqual(w.cellars(["9"], self.ROOMS), ["9"])

    def test_a_building_entered_only_from_a_place_joins_it(self):
        spaces = {"6": ("space:farm", ["6", "7"]), "7": ("space:farm", ["6", "7"])}
        self.assertEqual(w.joins(["5"], self.ROOMS, spaces), "space:farm")
        self.assertEqual(w.joins(["1"], self.ROOMS, spaces), "")

    def test_a_room_of_a_rejected_place_stays_as_it_is(self):
        hand = {"spaces": {"space:village": {"state": "rejected", "members": ["mume:1"]}, "space:other": {"members": ["mume:5"]}}}
        ids = {"mume:1": "1", "mume:5": "5"}
        self.assertEqual(w.held_as_it_is(["1", "2"], hand, ids), "space:village")
        self.assertEqual(w.held_as_it_is(["5"], hand, ids), "")


class Socket(unittest.TestCase):
    """Every open-world house model stands on a level pad (the user, 2026-11-25: "if a house sits on a socket, the walls should not drift around and
    down the hill"): the bake lays its footprint at the door's floor (bake/planes/building_fronts.py lay()), or, the last resort, stands it inside its room against
    the wall on a levelled strip (ADR 0163), or says why; never a footprint that follows the slope."""

    def test_a_seated_models_footprint_is_level_within_the_walk_limit(self):
        import numpy as np
        from bake.planes import building_fronts as bf
        from bake.side_pieces import walk_step
        from tests import test_building_fronts as fronts
        for piece in ("house", "hut", "chapel", "tower"):
            for grade in (-0.3, -0.1, 0.05, 0.1, 0.3):
                hill = lambda ex, ny, g=grade: np.where(ex > 5.5, 15.0 + g * (ex - 5.5) * w.CELL, 15.0)
                _b, new, row, _laid, out, along = fronts.lay("e", hill, piece=piece)
                if "unlaid" not in row and not row.get("inside"):
                    box = (out >= 0.0) & (out <= row["depth"]) & (np.abs(along - row.get("along", 0.0)) <= row["width"] / 2.0)
                elif "unlaid" not in row:
                    box = (out <= -row["back"]) & (out >= -row["back"] - row["depth"]) & (np.abs(along - row.get("along", 0.0)) <= row["width"] / 2.0)
                else:
                    self.assertTrue(row["unlaid"].strip(), (piece, grade))         # nothing laid: it says why, the census lists it
                    continue
                self.assertTrue(box.any(), (piece, grade, row))
                ground = new[box]
                self.assertLessEqual(float(ground.max() - ground.min()), walk_step.WALK_STEP, (piece, grade, row))
                self.assertLessEqual(float(np.abs(ground - 15.0).max()), walk_step.WALK_STEP, (piece, grade, row))

    def test_a_proposed_seat_moves_the_land_no_more_than_the_bake_lays(self):
        for grade in (0.02, 0.1, 0.2):
            got, _best = w.seat(lambda a, b, g=grade: g * b * w.CELL, RECT, "north", 0.0, 8.0, 6.0, 1.2)
            if got is not None:
                self.assertLessEqual(got["fill"], w.FILL_MOST)
                self.assertLessEqual(got["cut"], w.BANK_MOST)

    def test_a_building_drawn_where_it_stands_on_unlevel_land_says_so(self):
        r = {"status": "in place", "pad_move": 2.0, "why": "a hand placed its room"}
        w.unlevel(r)
        self.assertIn("not level", r["why"])
        flat = {"status": "in place", "pad_move": 0.1, "why": "x"}
        w.unlevel(flat)
        self.assertEqual(flat["why"], "x")


class Spec(unittest.TestCase):
    ROW = {"front": "5 north", "rooms": ["1", "2"], "name": "A House", "type": "Barn", "wave": 1, "display": "instance", "space": "space:house-1", "size": [0.4, 0.7],
           "seat": {"how": "smaller", "at": [1.0, 2.0]}}

    def test_a_line_states_the_place_and_the_seat_and_nothing_of_the_exits(self):
        _id, line = house_spaces.wave_line(self.ROW)
        self.assertLessEqual(set(line), {"display", "house_model", "front", "icon", "portals", "evidence", "name", "rooms", "house_under", "house_apart"})
        self.assertEqual(line["portals"]["map:5 north"], {"at": [1.0, 2.0], "size": [0.4, 0.7], "claim": True})

    def test_a_line_names_no_model_the_chooser_does(self):
        # FIX.797 step 3a: the way-in's model is DoorLook.entrance_model()'s look, picked by the bake; a wave line never names one
        for row in (self.ROW, dict(self.ROW, model="res://assets/props/meshy-houses/Barn.glb"), dict(self.ROW, icon="tower")):
            self.assertNotIn("model", house_spaces.wave_line(row)[1])

    def test_a_line_s_size_is_the_layout_s_claim_only(self):
        # FIX.797 slice 2: a rule's size is the layout's claim on the land (`claim`), never the drawn box: bake/planes/building_size.py sizes the
        # model by its plot, storeys and door. Without the claim the layout laid whole cells and pushed the neighbours (w7: 118427 W)
        for front in ("5 north", "5 east"):
            portal = house_spaces.wave_line(dict(self.ROW, front=front))[1]["portals"]["map:" + front]
            self.assertIs(portal.get("claim"), True)
            self.assertIn("size", portal)

    def test_a_building_of_several_rooms_takes_its_best_way_in(self):
        rooms = {"1": {"terrain": "INDOORS", "exits": []}, "2": {"terrain": "INDOORS", "exits": []},
                 "7": {"terrain": "FIELD", "exits": [("south", ["1"], [])]}, "8": {"terrain": "ROAD", "exits": [("north", ["2"], [])]},
                 "9": {"terrain": "WATER", "exits": [("east", ["1"], [])]}}
        self.assertEqual(house_spaces.main_way_of(["1", "2"], rooms, {"7": 0.0, "8": 9.0}), ("8", "north"))


class LandRooms(unittest.TestCase):
    """A house's rooms go the held way (bake/land/house_solve.py held()) only where they were rooms of the land on their map cells: the trial of
    2026-11-24 moved 2,046 floors by holding 64 rooms of the rules' miniatures and 10 cellars and attics the layout stood over a field."""
    ROOMS = {"1": {"exits": [("up", ["9"], [])]}, "2": {"exits": [("down", ["3"], [])]}, "3": {"exits": [("east", ["9"], []), ("up", ["2"], [])]},
             "9": {"exits": [("down", ["1"], []), ("west", ["3"], [])]}}

    def test_a_cellar_the_layout_stands_under_a_room_of_the_land_stays(self):
        self.assertIn("storey -1", w.stacked_on_land(["1"], self.ROOMS, {"1": [4, 5, -1]}))

    def test_a_room_stood_over_a_room_of_its_own_house_goes(self):
        self.assertEqual(w.stacked_on_land(["2", "3"], self.ROOMS, {"2": [3, 3, 1]}), "")

    def test_a_room_on_its_map_cell_goes(self):
        self.assertEqual(w.stacked_on_land(["3"], self.ROOMS, {}), "")

    def test_a_place_the_rules_made_stays_out_of_the_solve(self):
        _id, line = house_spaces.wave_line(dict(Spec.ROW, space="space:a-barn", apart=True))
        self.assertTrue(line["house_apart"])
        kept, solve_spaces, out = house_solve.held({"space:a-barn": {"rooms": {"1"}}}, {"1"}, set(), {"spaces": {"space:a-barn": line}})
        self.assertEqual((kept, set(solve_spaces), out), (set(), {"space:a-barn"}, {"1"}))

    def test_a_building_of_land_rooms_is_held_in_the_solve(self):
        _id, line = house_spaces.wave_line(Spec.ROW)
        self.assertNotIn("house_apart", line)
        kept, solve_spaces, out = house_solve.held({"space:house-1": {"rooms": {"1", "2"}}}, {"1", "2"}, set(), {"spaces": {"space:house-1": line}})
        self.assertEqual((kept, solve_spaces, out), ({"1", "2"}, {}, set()))


class Outside(unittest.TestCase):
    """The land outside a house does not move when the house leaves (FEAT.271 step 3; the trial s1125t moved 250 floors): a room that was a node of
    the land's solve stays one until the join, one that never was stays out, and a building that could only become a place by moving them stays
    where it stands, with the reason."""
    ROOMS = {"1": {"exits": [("west", ["9"], ["DOOR"]), ("up", ["2"], [])]}, "2": {"exits": [("down", ["1"], []), ("east", ["3"], [])]},
             "3": {"exits": [("west", ["2"], [])]}, "9": {"exits": [("east", ["1"], ["DOOR"]), ("west", ["8"], [])]}, "8": {"exits": [("east", ["9"], [])]}}

    def test_a_room_the_found_layer_adds_to_a_house_stays_out_of_the_solve(self):
        line = {"house_model": True, "rooms": ["map:1"]}         # the hand names the barn; the rules' loft 2, 3 came into its space
        kept, solve_spaces, out = house_solve.held({"space:house-1": {"rooms": {"1", "2", "3"}}}, {"1", "2", "3"}, set(), {"spaces": {"space:house-1": line}})
        self.assertEqual(kept, {"1"})
        self.assertEqual(out, {"2", "3"})
        self.assertEqual(solve_spaces["space:house-1"]["rooms"], {"2", "3"}, "the loft stays a place for the story, as it was")

    def test_a_joined_building_is_the_lands_until_the_join(self):
        line = {"add": ["mume:5"], "house_join": ["mume:5"]}
        kept, solve_spaces, out = house_solve.held({"space:farm": {"rooms": {"5", "6"}}}, {"5", "6"}, set(), {"spaces": {"space:farm": line}}, ids={"mume:5": "5"})
        self.assertEqual((kept, out, solve_spaces["space:farm"]["rooms"]), ({"5"}, {"6"}, {"6"}))
        plain = house_solve.held({"space:farm": {"rooms": {"5", "6"}}}, {"5", "6"}, set(), {"spaces": {"space:farm": {"add": ["mume:5"]}}}, ids={"mume:5": "5"})
        self.assertEqual(plain[0], set(), "a hand's own `add` is the place's at once")

    def test_a_room_of_another_place_is_no_cellar(self):
        self.assertEqual(w.cellars(["3"], dict(self.ROOMS, **{"4": {"exits": [("down", ["3"], [])]}, "3": {"exits": [("up", ["4"], [])]}}),
                                   {"4": ("space:loft", ["4"])}), ["3"])
        rooms = {"3": {"exits": [("up", ["4"], [])]}, "4": {"exits": [("down", ["3"], [])]}}
        self.assertEqual(w.cellars(["3"], rooms, {"3": ("space:hut", ["3", "4"]), "4": ("space:hut", ["3", "4"])}), ["3", "4"], "its own place's cellar is")

    def test_a_miniature_drawn_on_the_land_stays_where_it_stands(self):
        self.assertIn("on the land", w.drawn_on_land(["7", "6"], {"6": [1.0, 2.0, 0.4, 0.4, 0]}))
        self.assertEqual(w.drawn_on_land(["7"], {"6": [1.0, 2.0, 0.4, 0.4, 0]}), "")

    def test_a_doorstep_in_one_place_with_the_building_stays(self):
        place = ("space:bramble-tunnel", ["9", "1"])
        self.assertIn("doorstep 9", w.doorstep_taken(["1"], ("9", "east"), self.ROOMS, {"9": place, "1": place}))
        forest = ("space:the-old-forest", ["9", "1", "8"])
        self.assertEqual(w.doorstep_taken(["1"], ("9", "east"), self.ROOMS, {r: forest for r in ("9", "1", "8")}), "", "a larger place: not the doorstep's")
        self.assertEqual(w.doorstep_taken(["1"], ("9", "east"), self.ROOMS, {}), "")


class AlreadyAModel(unittest.TestCase):
    """A laid seat or a portal look "model" says a place is drawn as a building, not that a model was chosen (Way Station of Tower Hills, MAPEDIT.229)."""
    HAND = {"space:chosen": {"model": "res://assets/props/meshy-icons/Way_Station_Gamma.glb"},
            "space:by-portal": {"portals": {"1 north": {"model": "res://x.glb"}}},
            "space:plain": {"icon": "house", "portals": {"1 north": {"look": "model"}}}}

    def row(self, space, drawn="stood model"):
        return {"rooms": ["1"], "where": "instance", "faults": set(), "space": space, "drawn": drawn}

    def test_a_hand_model_key_names_a_model(self):
        self.assertTrue(w.names_a_model("space:chosen", self.HAND))
        self.assertTrue(w.names_a_model("space:by-portal", self.HAND))

    def test_a_look_word_or_no_line_names_none(self):
        self.assertFalse(w.names_a_model("space:plain", self.HAND))
        self.assertFalse(w.names_a_model("space:none", self.HAND))

    def test_a_stood_front_without_a_chosen_model_is_wave_three(self):
        self.assertEqual(w.wave_of(self.row("space:plain"), self.HAND), 3)

    def test_a_chosen_model_or_a_gem_is_still_skipped(self):
        self.assertIsNone(w.wave_of(self.row("space:chosen"), self.HAND))
        self.assertIsNone(w.wave_of(self.row("space:plain", "gem"), self.HAND))

    def test_without_the_hand_layer_the_old_answer_stands(self):
        self.assertIsNone(w.wave_of(self.row("space:plain")))


if __name__ == "__main__":
    unittest.main()
