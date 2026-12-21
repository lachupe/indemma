"""The landform field's rules (FEAT.226, the user's rule 1: the land's shape follows passability), on made-up rooms compiled by
bake/surface/land_compile.py and read by bake/land/landform_field.py: a hill beside the plain with no exit stands a face over it; an exit
between them stays walkable once the solve's clamps run; two rooms of one hilltop stand at one height; inside a hill no step is
over STEP_MAX; two hills never chase each other up. Rules, not map state.

    python3 -m unittest tests.test_landform_field
"""
# reads: world
import gzip
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
from bake.surface import land_compile  # noqa: E402
from bake.surface import land_sides  # noqa: E402
from bake.surface.land_world import Room  # noqa: E402
from bake.land import landform_field as lf  # noqa: E402
from bake.planes import abrupt_face  # noqa: E402
from bake.shared import solver  # noqa: E402

OPP = {"n": "s", "s": "n", "e": "w", "w": "e"}


def world(cells, ways):
    """{id: Room} from cells {id: (name, x, y, terrain)} and two-way exits [(a, letter, b)]."""
    exs = {i: {} for i in cells}
    for a, letter, b in ways:
        exs[a].setdefault(letter, []).append(b)
        exs[b].setdefault(OPP[letter], []).append(a)
    return {i: Room(i, "k%d" % i, name, "Downs", 0, {d: tuple(sorted(t)) for d, t in exs[i].items()}, None, None, None, terrain, x, y)
            for i, (name, x, y, terrain) in cells.items()}


def land_of(rooms):
    doc = land_compile.compile_world(rooms)
    return lf.from_docs(doc, {"rooms": land_sides.room_rows(rooms, doc)})


def lifted(rooms, height):
    land = land_of(rooms)
    lifts = lf.hill_lifts(height, land)
    return land, {i: height[i] + lifts.get(i, 0.0) for i in height}


class HillRules(unittest.TestCase):
    def test_a_hill_beside_the_plain_with_no_exit_stands_a_face_over_it(self):
        rooms = world({1: ("Top of a Small Hill", 0, 0, "HILLS"), 2: ("A Grassy Plain", 1, 0, "FIELD")}, [])
        land, h = lifted(rooms, {"1": 0.0, "2": 0.0})
        self.assertEqual(lf.edge(land, 1, "e")["edge"], "face")
        self.assertGreaterEqual(h["1"] - h["2"], lf.FACE_LEAST - 1e-9)
        self.assertGreater(lf.FACE_LEAST, lf.STEP_MAX)            # a face reads closed: more than a walked step
        self.assertEqual(lf.faces_short(h, land), [])

    def test_face_pairs_are_the_closed_sides_to_different_land_never_a_walk(self):
        rooms = world({1: ("Top of a Small Hill", 0, 0, "HILLS"), 2: ("A Grassy Plain", 1, 0, "FIELD"),
                       3: ("A Grassy Plain", 0, 1, "FIELD")}, [(1, "n", 3)])
        self.assertEqual(lf.face_pairs(land_of(rooms)), [("1", "2")])     # the plain room 1 walks to is no face

    def test_a_hand_slope_takes_the_cliff_and_leaves_the_hill_its_height(self):
        rooms = world({1: ("Top of a Small Hill", 0, 0, "HILLS"), 2: ("A Grassy Plain", 1, 0, "FIELD"), 3: ("A Grassy Plain", 0, 1, "FIELD")}, [])
        land = land_of(rooms)
        both = {frozenset(("1", "2")), frozenset(("1", "3"))}
        self.assertEqual(set(abrupt_face.hill_faces(land, {})), both)
        for lines in ({"1": {"e": "line"}}, {"2": {"w": "line"}}):
            self.assertEqual(set(abrupt_face.hill_faces(land, lines)), {frozenset(("1", "3"))}, lines)
        self.assertEqual({frozenset(p) for p in lf.face_pairs(land)}, both)

    def test_a_face_stands_on_a_small_hill_whatever_the_heightmap(self):
        rooms = world({1: ("A Low Hillock", 0, 0, "FIELD"), 2: ("A Grassy Plain", 0, 1, "FIELD")}, [])
        _, h = lifted(rooms, {"1": 3.0, "2": 5.0})              # the heightmap had the plain higher
        self.assertGreaterEqual(h["1"] - h["2"], lf.FACE_LEAST - 1e-9)

    def test_an_exit_between_them_stays_walkable(self):
        rooms = world({1: ("Top of a Small Hill", 0, 0, "HILLS"), 2: ("A Grassy Plain", 1, 0, "FIELD")}, [(1, "e", 2)])
        land, h = lifted(rooms, {"1": 0.0, "2": 0.0})
        self.assertEqual(lf.edge(land, 1, "e")["edge"], "walk")
        self.assertLessEqual(abs(h["1"] - h["2"]), lf.STEP_MAX)

    def test_a_one_way_walk_never_lifts_the_closed_end_even_after_a_move(self):
        for direction in ("w", "n"):
            rooms = world({1: ("Small Hill", 0, 0, "HILLS"), 2: ("Grassy Plain", 1, 0, "FIELD")}, [])
            rooms[2] = rooms[2]._replace(exs={direction: (1,)})
            land, h = lifted(rooms, {"1": 0.0, "2": 0.0})
            self.assertEqual(lf.edge(land, 2, direction)["edge"], "walk")
            self.assertEqual(lf.face_pairs(land), [])
            self.assertEqual(h["1"], 0.0)

    def test_a_named_blocker_on_either_side_survives_the_land_reading(self):
        for rid, side, letter in ((1, "east", "e"), (2, "west", "w")):
            for blocker in ("thorns", "fence", "ditch", "water"):
                with self.subTest(rid=rid, blocker=blocker):
                    rooms = world({1: ("Small Hill", 0, 0, "HILLS"), 2: ("Grassy Plain", 1, 0, "FIELD")}, [])
                    reading = {"features": [["blocked", side, blocker, "stated", "The way is blocked."]]}
                    rooms[rid] = rooms[rid]._replace(reading=reading, land={"sides": {letter: ["slope_up", "hill", "low", 0.7, "rise"]}})
                    land, h = lifted(rooms, {"1": 0.0, "2": 0.0})
                    self.assertEqual(lf.edge(land, 1, "e")["hill_exclusion"], blocker)
                    self.assertEqual(lf.face_pairs(land), [])
                    self.assertEqual(h["1"], 0.0)

    def test_local_sides_can_veto_a_face_but_views_and_guesses_cannot(self):
        rooms = world({1: ("Small Hill", 0, 0, "HILLS"), 2: ("Grassy Plain", 1, 0, "FIELD")}, [])
        for kind, way, where, keep in (("gentle_slope", "toward", "here", False), ("built", "blocked", "here", False),
                                       ("wooded", "toward", "here", True), ("water", "blocked", "far", True)):
            rooms[2] = rooms[2]._replace(sides=[{"side": "west", "kind": kind, "way": way, "where": where}])
            self.assertEqual(bool(lf.face_pairs(land_of(rooms))), keep)
        for blocker, basis, quote in (("thorns", "guess", ""), ("fence", "stated", "A distant fence."),
                                      ("cliff", "stated", "A sheer cliff."), ("bank", "stated", "A steep bank.")):
            rooms[1] = rooms[1]._replace(reading={"features": [["blocked", "east", blocker, basis, quote]]})
            self.assertEqual(lf.face_pairs(land_of(rooms)), [("1", "2")])

    def test_a_walked_summit_rises_without_becoming_a_cliff(self):
        rooms = world({1: ("Top of a Small Hill", 0, 0, "HILLS"), 2: ("A Grassy Plain", 1, 0, "FIELD")}, [(1, "e", 2)])
        before = {"1": 28.8, "2": 29.2}
        land, h = lifted(rooms, before)
        self.assertAlmostEqual(h["1"] - h["2"], lf.SUMMIT_MIN)
        self.assertEqual(lf.face_pairs(land), [])
        self.assertEqual(lf.hill_lifts(h, land, solved=before), {})
        self.assertTrue(lf.summit_results(h, lf.summit_rims(land, set(h)), before, ())["1"]["met"])

    def test_only_the_touching_flank_sets_the_target(self):
        rooms = world({1: ("Hilltop", 0, 0, "HILLS"), 2: ("Hill Path", 1, 0, "HILLS"),
                       3: ("Plain", 2, 0, "FIELD"), 4: ("Distant Plain", -5, 0, "FIELD")},
                      [(1, "e", 2), (2, "e", 3), (1, "w", 4)])
        land, h = lifted(rooms, {"1": 0.0, "2": 1.0, "3": 50.0, "4": 60.0})
        self.assertEqual(lf.summit_rims(land, set(h)), {"1": {"2"}})
        self.assertAlmostEqual(h["1"], 1.0 + lf.SUMMIT_MIN)

    def test_the_summit_follows_a_flank_that_itself_rises(self):
        rooms = world({1: ("Hilltop", 0, 0, "HILLS"), 2: ("Hill Path", 1, 0, "HILLS"),
                       3: ("Plain", 2, 0, "FIELD")}, [(1, "e", 2)])
        _, h = lifted(rooms, {"1": 0.0, "2": 0.0, "3": 0.0})
        self.assertGreaterEqual(h["2"], lf.FACE_LEAST)
        self.assertAlmostEqual(h["1"], h["2"] + lf.SUMMIT_MIN)

    def test_summit_limits_and_missing_ground(self):
        land = lf.Land([{"members": ["1"], "summits": ["1"], "ridge": []}],
                       {"1": {"summit_sides": {"2": "below"}}})
        before = {"1": 0.0, "2": 50.0}
        rims = lf.summit_rims(land, set(before))
        lifts = lf.hill_lifts(before, land)
        self.assertEqual(lifts["1"], lf.FACE_LIFT_MOST)
        h = {i: v + lifts.get(i, 0.0) for i, v in before.items()}
        self.assertEqual(lf.summit_results(h, rims, before, ())["1"]["why"], "capped")
        self.assertEqual(lf.hill_lifts(before, land, skip={"1"}), {})
        self.assertEqual(lf.summit_results(before, rims, before, {"1"})["1"]["why"], "held")
        cut = lf.summit_rims(land, {"1"})
        self.assertEqual(lf.summit_results(before, cut, before, ())["1"]["why"], "no surrounding room in solve")

    def test_the_path_climbs_from_one_summit_room_to_the_next(self):
        rooms = world({1: ("High Basin", 0, 0, "MOUNTAINS"), 2: ("Rocky Peak", 1, 0, "MOUNTAINS")}, [(1, "e", 2)])
        for i in rooms:
            reading = {"verdicts": {"indoors": [False, "stated"]}}
            if i == 1:
                reading["rises"] = [["east", "+", "stated", "a path climbs east from the basin"]]
            rooms[i] = rooms[i]._replace(land={"form": ["hilltop", 0.7, "on the summit"]}, reading=reading)
        land, h = lifted(rooms, {"1": 10.0, "2": 10.0})
        self.assertEqual(lf.summit_rims(land, set(h)), {"1": set(), "2": {"1"}})
        self.assertAlmostEqual(h["2"] - h["1"], lf.SUMMIT_MIN)

    def test_only_standing_independent_tops_pass_their_original_ceiling_to_the_story(self):
        rims = {"a": {"b", "c"}, "b": {"c"}, "d": {"c"}, "e": {"c"}, "f": {"c"}, "g": {"h"}}
        land = lf.Land([], {i: {"summit_sides": {j: "below" for j in rim}} for i, rim in rims.items()})
        land.rows["d"]["summit_sides"]["g"] = "level"
        results = {i: {"met": i != "e"} for i in rims}
        standing = lf.standing_summits(land, rims, results, dict.fromkeys(rims, 3.0), {"f"})
        self.assertEqual(standing, {"a": (["b", "c"], 3.0 + lf.FACE_LIFT_MOST)})

    def test_readback_rechecks_the_highest_neighbour_after_floor_changes(self):
        land = lf.Land([{"members": ["1"], "summits": ["1"]}],
                       {"1": {"summit_sides": {"2": "below", "3": "below"}}})
        initial = {"1": 10.0, "2": 9.5, "3": 9.0}
        solved = lf.summit_results(initial, lf.summit_rims(land, set(initial)), initial, ())
        rooms = {i: {"core": [1, 2, 1, 2], "floor": v} for i, v in initial.items()}
        rooms["1"]["summit_solve"] = solved["1"]
        self.assertTrue(lf.summit_floors(land, rooms)["1"]["met"])
        rooms["3"]["floor"] = 9.5041
        row = lf.summit_floors(land, rooms)["1"]
        self.assertEqual((row["why"], row["across"], row["short_by"]), ("short after solve", "3", 0.0041))
        self.assertTrue(row["solve"]["met"])
        rooms["1"]["summit_solve"] = {"met": False, "why": "capped", "across": "2"}
        self.assertEqual(lf.summit_floors(land, rooms)["1"]["why"], "different limiting room")
        del rooms["1"]["summit_solve"]
        self.assertEqual(lf.summit_floors(land, rooms)["1"]["why"], "no solve record")

    def test_perches_report_parent_floors_without_lifting_them_as_land(self):
        from unittest.mock import Mock
        from bake.verification.checks import verify_summit_floors
        land = lf.from_docs({"hill": [{"members": [i], "summits": [i]} for i in [1, 2, 3, 4]],
                             "perch": {"1": {"parent": 5, "kind": "deck"}, "2": {"parent": 5, "kind": "crown"}}}, {})
        rooms = {i: {"core": [1, 2, 1, 2], "floor": v} for i, v in (("1", 8.25), ("2", 7.0), ("3", 4.0), ("5", 7.0))}
        expect = Mock()
        verify_summit_floors(land, {"rooms": rooms}, expect)
        data = expect.note.call_args.kwargs
        self.assertEqual(data["outside"], ["4"])
        self.assertEqual(data["reasons"], {"down exit only": 1, "tree crown": 1, "no surrounding ground": 1})
        self.assertEqual(data["unmet"]["1"]["floor_gap"], 1.25)
        self.assertEqual(data["unmet"]["2"]["parent"], "5")
        self.assertEqual(data["met"], 0)

    def test_the_way_out_climbs_where_a_face_lifts_the_hill(self):
        # The hill faces the plain west (no exit) and walks east: the clamp holds the hill, the room east climbs to it.
        rooms = world({1: ("A Grassy Plain", -1, 0, "FIELD"), 2: ("Top of a Small Hill", 0, 0, "HILLS"),
                       3: ("A Grassy Plain", 1, 0, "FIELD")}, [(2, "e", 3)])
        land, h = lifted(rooms, {"1": 0.0, "2": 0.0, "3": 0.0})
        solver.clamp_steps(h, [("2", "3", lf.STEP_MAX, True, False)])
        self.assertLessEqual(abs(h["2"] - h["3"]), lf.STEP_MAX + 1e-9)
        self.assertGreaterEqual(h["2"] - h["1"], lf.FACE_LEAST - 1e-9)

    def test_a_hill_along_a_long_slope_keeps_its_slope(self):
        # Five hillside rooms walk down a slope the solve made 10 a step, a face at the top: the slope stays a slope, no member rises
        # more than the face asked, no step gets steeper (the 2026-11-11 preview: raising every member to a step under its
        # neighbour levelled such bodies into 50 m plateaus).
        cells = {i: ("A Steep Hillside", i, 0, "HILLS") for i in range(1, 6)}
        cells[6] = ("A Grassy Plain", 0, 0, "FIELD")
        rooms = world(cells, [(i, "e", i + 1) for i in range(1, 5)])
        height = {str(i): 50.0 - 10.0 * i for i in range(1, 6)}
        height["6"] = 40.0
        land, h = lifted(rooms, height)
        self.assertGreaterEqual(h["1"] - h["6"], lf.FACE_LEAST - 1e-9)
        self.assertLessEqual(max(h[i] - height[i] for i in h), lf.FACE_LEAST + 1e-9)
        self.assertGreater(h["4"] - h["5"], lf.STEP_MAX)
        for i in range(1, 5):
            self.assertLessEqual(h[str(i)] - h[str(i + 1)], max(lf.STEP_MAX, height[str(i)] - height[str(i + 1)]) + 1e-9)

    def test_a_face_lifts_at_most_two_storeys(self):
        # The terrain map put the plain far over the hill: the hill rises FACE_LIFT_MOST, the face is counted, no tower.
        rooms = world({1: ("A Low Hillock", 0, 0, "HILLS"), 2: ("A Grassy Plain", 0, 1, "FIELD")}, [])
        land, h = lifted(rooms, {"1": 0.0, "2": 40.0})
        self.assertAlmostEqual(h["1"], lf.FACE_LIFT_MOST)
        self.assertEqual(lf.faces_beyond({"1": 0.0, "2": 40.0}, land), [("1", "2", round(40.0 + lf.FACE_LEAST, 2))])

    def test_two_rooms_of_one_hilltop_have_no_step(self):
        rooms = world({1: ("A Windy Hilltop", 0, 0, "HILLS"), 2: ("A Windy Hilltop", 1, 0, "HILLS"),
                       3: ("A Grassy Plain", 0, -1, "FIELD")}, [(1, "e", 2)])
        land, h = lifted(rooms, {"1": 0.0, "2": 1.5, "3": 0.0})
        self.assertEqual(len(land.hills), 1)
        self.assertAlmostEqual(h["1"], h["2"])
        self.assertGreaterEqual(h["1"] - h["3"], lf.FACE_LEAST - 1e-9)

    def test_a_level_summit_walk_can_be_one_way_in_either_direction(self):
        rooms = world({1: ("Windy Hilltop", 0, 0, "HILLS"), 2: ("Windy Hilltop", 1, 0, "HILLS")}, [(1, "e", 2)])
        rooms[2] = rooms[2]._replace(exs={})
        for high, low in (("1", "2"), ("2", "1")):
            _, h = lifted(rooms, {high: 1.0, low: 0.0})
            self.assertEqual(h[high], h[low])

    def test_smooth_inside_one_hill(self):
        # A ridge of three: the west end faces the plain, the others follow within a step, never a face inside the hill.
        rooms = world({1: ("A Grassy Plain", -1, 0, "FIELD"), 2: ("Ridge Path", 0, 0, "HILLS"), 3: ("Ridge Path", 1, 0, "HILLS"),
                       4: ("Ridge Path", 2, 0, "HILLS")}, [(2, "e", 3), (3, "e", 4)])
        land, h = lifted(rooms, {i: 0.0 for i in ("1", "2", "3", "4")})
        for a, b in (("2", "3"), ("3", "4")):
            self.assertLessEqual(abs(h[a] - h[b]), lf.STEP_MAX + 1e-9)
        self.assertGreaterEqual(h["2"] - h["1"], lf.FACE_LEAST - 1e-9)

    def test_a_face_whose_foot_climbed_is_lifted_again_within_two_storeys_in_all(self):
        # The clamps raised the plain across (it walks up to the hill elsewhere): lifted again over the land as it now stands, but
        # never more than FACE_LIFT_MOST over the solve before any lift.
        rooms = world({1: ("Top of a Small Hill", 0, 0, "HILLS"), 2: ("A Grassy Plain", 1, 0, "FIELD")}, [])
        land = land_of(rooms)
        solved = {"1": 0.0, "2": 0.0}
        now = {"1": lf.FACE_LEAST, "2": 2.0}                   # after the first lift, the foot pulled up 2
        more = lf.hill_lifts(now, land, solved=solved)
        self.assertAlmostEqual(now["1"] + more["1"] - now["2"], lf.FACE_LEAST)
        now = {"1": lf.FACE_LEAST, "2": 9.0}                   # pulled far up: the hill stops two storeys over the solve
        more = lf.hill_lifts(now, land, solved=solved)
        self.assertAlmostEqual(now["1"] + more["1"], solved["1"] + lf.FACE_LIFT_MOST)

    def test_a_face_stands_after_the_clamps_pull_its_foot_up(self):
        # 2 (plain) walks to 3, a member of the same hill: the clamps (lifted rooms held) pull 2 to within a step of 3; the hill is
        # lifted again until 1 stands a face over 2, and the walk 2-3 stays within its step.
        rooms = world({1: ("Top of a Small Hill", 0, 0, "HILLS"), 2: ("A Grassy Plain", 0, 1, "FIELD"),
                       3: ("Top of a Small Hill", 1, 1, "HILLS")}, [(1, "e", 3), (2, "e", 3)])
        land = land_of(rooms)
        self.assertIn(("1", "2"), lf.face_pairs(land))
        height, held = {"1": 0.0, "2": 0.0, "3": 0.0}, set()

        def clamp(more):
            held.update(more)
            solver.clamp_steps(height, [(a, b, lf.STEP_MAX, a in held, b in held) for a, b in (("1", "3"), ("2", "3"))], passes=50)
        lf.stand_faces(height, land, set(height), (), clamp)
        self.assertEqual(lf.faces_short(height, land), [])
        self.assertLessEqual(abs(height["3"] - height["2"]), lf.STEP_MAX + 1e-6)
        self.assertEqual(lf.face_rows([("1", "2")], height), [("1", "2", lf.FACE_LEAST, lf.FACE_WEIGHT)])
        self.assertEqual(lf.face_rows([("1", "2")], {"1": 0.0, "2": 0.0}), [])      # a short face is not pulled in the story

    def test_lifts_only_raise_hill_rooms(self):
        rooms = world({1: ("Top of a Small Hill", 0, 0, "HILLS"), 2: ("A Grassy Plain", 1, 0, "FIELD")}, [])
        land = land_of(rooms)
        lifts = lf.hill_lifts({"1": 0.0, "2": 0.0}, land)
        self.assertEqual(set(lifts), {"1"})
        self.assertTrue(all(v > 0 for v in lifts.values()))
        self.assertEqual(lf.hill_lifts({"1": 0.0, "2": 0.0}, land, skip={"1"}), {})

    def test_joined_summits_do_not_bypass_the_lift_cap(self):
        land = lf.Land([{"members": ["1", "2"], "summits": ["1", "2"], "ridge": []}],
                       {"1": {"summit_sides": {"2": "level"}, "edges": {"e": {"edge": "walk", "to": [2]}}},
                        "2": {"summit_sides": {"1": "level", "3": "below"}, "edges": {"w": {"edge": "walk", "to": [1]}, "n": {"edge": "smooth", "nb": 3}}}})
        h = {"1": 0.0, "2": 1.0, "3": lf.FACE_LIFT_MOST + 1.0}
        lifts = lf.hill_lifts(h, land)
        self.assertAlmostEqual(lifts["1"], lf.FACE_LIFT_MOST)
        self.assertAlmostEqual(lifts["2"], lf.FACE_LIFT_MOST)

    def test_two_hills_never_chase_each_other(self):
        land = lf.Land([{"members": ["1"], "summits": ["1"], "ridge": []}, {"members": ["2"], "summits": ["2"], "ridge": []}],
                       {"1": {"edges": {"e": {"edge": "face", "nb": 2}}}, "2": {"edges": {"w": {"edge": "face", "nb": 1}}}})
        self.assertEqual(lf.hill_lifts({"1": 0.0, "2": 0.0}, land), {})

    def test_side_forms_and_membership(self):
        rooms = world({1: ("Top of the Hill", 0, 0, "HILLS"), 2: ("Hill Path", 1, 0, "HILLS")}, [(1, "e", 2)])
        land = land_of(rooms)
        self.assertEqual(lf.hill_rooms(land), {"1", "2"})
        self.assertEqual(set(lf.side_forms(land).values()) <= {"crown", "flank"}, True)

    def test_an_absent_compile_is_an_error(self):
        with tempfile.TemporaryDirectory() as folder:
            with self.assertRaises(FileNotFoundError):
                lf.load(folder)
            with open(os.path.join(folder, lf.GROUPS), "w", encoding="utf-8") as handle:
                json.dump({"hill": []}, handle)
            with self.assertRaises(FileNotFoundError):
                lf.load(folder)
            with gzip.open(os.path.join(folder, lf.ROOMS), "wt", encoding="utf-8") as handle:
                json.dump({"rooms": {}}, handle)
            self.assertEqual(lf.load(folder).hills, [])

    def test_the_side_stage_declares_the_land_objects_it_reads(self):
        from bake import recipe
        self.assertLessEqual({lf.GROUPS, lf.ROOMS}, set(recipe.SIDE_READS))


class ReadingDecides(unittest.TestCase):
    def test_the_reading_cap_is_over_every_flag_lift(self):
        # FEAT.226 item 3: the reading's own heights may move a room further than any terrain flag lifts it (the cap was 2.3 under +6)
        import json
        from bake.land.readings import readings_settings
        with open(os.path.join(ROOT, "data", "world", "bake.json"), encoding="utf-8") as handle:
            heights = json.load(handle)["heights"]
        cap = float(readings_settings(heights)["cap"])
        self.assertTrue(all(cap >= lift for lift in heights.get("terrain_lift", {}).values()))
        self.assertGreaterEqual(cap, lf.FACE_LEAST)


class WalksFirst(unittest.TestCase):
    def test_a_wooded_knoll_rises_over_woods_below_a_higher_ridge(self):
        from bake.land.room_heights import room_heights
        land = lf.Land([{"members": ["1"], "summits": ["1"], "ridge": []}],
                       {"1": {"summit_sides": {"2": "below", "3": "below"}}})
        rooms = {i: {"name": name, "server": "", "terrain": terrain, "x": x, "y": 0, "z": 0,
                     "area": "", "exits": [], "desc": ""}
                 for i, name, terrain, x in (("1", "Knoll", "HILLS", 0), ("2", "Wood", "FOREST", -1),
                                              ("3", "Ridge", "HILLS", 1))}
        rooms["1"]["exits"] = [("west", ["2"], [])]
        rooms["2"]["exits"] = [("east", ["1"], [])]
        settings = {"prior_weight": 0.12, "step_max": lf.STEP_MAX, "rough_step_max": 4.6, "climb_max": 6.9,
                    "terrain_lift": {}, "water_below": 0.6, "water_drop": 8.0}
        edges = [("3", "1", 4.6, "ridge"), ("1", "2", 1.0, "wood")]
        h, _, _, solve = room_heights(rooms, settings, lambda x, y: 8.0 if x == 1 else 0.0, set(rooms),
                                      land=land, statement_edges=edges)
        result = solve["landform"]["1"]["summit_solve"]
        self.assertEqual((result["uphill"], result["across"]), (["3"], "2"))
        self.assertLess(h["1"], h["3"])
        floors = {i: {"core": [1, 2, 1, 2], "floor": v} for i, v in h.items()}
        floors["1"]["summit_solve"] = result
        self.assertTrue(lf.summit_floors(land, floors)["1"]["met"])
        floors["2"]["floor"] = h["1"]
        self.assertFalse(lf.summit_floors(land, floors)["1"]["met"])

    def test_the_room_solve_records_the_vertical_exit_that_holds_a_slope(self):
        from bake.land.room_heights import room_heights
        land = lf.Land([{"members": ["1"], "summits": ["1"], "ridge": []}],
                       {"1": {"summit_sides": {"2": "below"}}})
        rooms = {i: {"name": "Slope", "server": "", "terrain": "MOUNTAINS", "x": int(i), "y": 0, "z": 0,
                     "area": "", "exits": [(direction, [dest], [])], "desc": ""}
                 for i, direction, dest in (("1", "up", "2"), ("2", "down", "1"))}
        settings = {"prior_weight": 0.12, "step_max": lf.STEP_MAX, "rough_step_max": 4.6, "climb_max": 6.9,
                    "terrain_lift": {}, "water_below": 0.6, "water_drop": 8.0}
        _, _, _, solve = room_heights(rooms, settings, lambda x, y: 0.0, set(rooms), land=land)
        top = solve["landform"]["1"]
        self.assertEqual(top["hill_lift"], 0.0)
        self.assertEqual(top["summit_solve"]["held_by"], ["vertical exit"])
        self.assertEqual(top["summit_solve"]["why"], "held")

    def test_a_walk_between_two_lifted_hills_stays_within_its_step(self):
        """Two hills each held at a face's lift, three walks apart, asking more than three steps: the walks win, the face goes short."""
        from bake.land.room_heights import room_heights
        cells = {1: ("Top of a Small Hill", 0, 0, "HILLS"), 2: ("A Grassy Plain", 1, 0, "FIELD"), 3: ("A Grassy Plain", 2, 0, "FIELD"),
                 4: ("Top of a Low Hill", 3, 0, "HILLS"), 5: ("A Grassy Plain", 0, 1, "FIELD"), 6: ("A Grassy Plain", 3, 1, "FIELD")}
        ways = [(1, "e", 2), (2, "e", 3), (3, "e", 4)]
        named = {"n": "north", "e": "east", "s": "south", "w": "west"}
        exits = {str(i): [] for i in cells}
        for a, letter, b in ways:
            exits[str(a)].append((named[letter], [str(b)], []))
            exits[str(b)].append((named[OPP[letter]], [str(a)], []))
        rooms = {str(i): {"name": n, "server": "", "terrain": t, "x": x, "y": y, "z": 0, "area": "", "exits": exits[str(i)], "desc": ""}
                 for i, (n, x, y, t) in cells.items()}
        ground = {(0, 1): 6.0, (3, 0): -8.0, (3, 1): -8.0}
        settings = {"prior_weight": 0.12, "step_max": lf.STEP_MAX, "rough_step_max": 4.6, "climb_max": 6.9, "terrain_lift": {},
                    "water_below": 0.6, "water_drop": 8.0}
        h, _, report, solve = room_heights(rooms, settings, lambda x, y: ground.get((x, y), 0.0), set(rooms), land=land_of(world(cells, ways)))
        for i in ("1", "4"):
            row = solve["landform"][i]["summit_solve"]
            self.assertTrue(row["met"] or row["why"])
            self.assertAlmostEqual(row["got"], h[i] - h[row["across"]], places=3)
        self.assertEqual(report["steps"]["over_limit"], 0)
        for a, _letter, b in ways:
            self.assertLessEqual(abs(h[str(a)] - h[str(b)]), lf.STEP_MAX + 0.01)


if __name__ == "__main__":
    unittest.main()
