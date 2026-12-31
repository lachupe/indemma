# tier: fast
import os
import sys
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)
from bake.land import hand, water_course  # noqa: E402
from bake.land.bank_levels import bank_levels  # noqa: E402
from bake.planes import room_planes  # noqa: E402
from bake.surface import surface_bake  # noqa: E402

BOX = {"west": 0, "east": 12, "south": 0, "north": 12}


def room(i, x, y, f, terrain="WATER", exits=(), desc=""):
    return {"id": i, "x": x, "y": y, "terrain": terrain, "f": f, "name": "Room " + i, "exits": list(exits), "desc": desc}


def stream(levels, desc="", flags=()):
    rooms = []
    for k, f in enumerate(levels):
        exits = []
        if k:
            exits.append(("west", [str(k)], []))
        if k + 1 < len(levels):
            exits.append(("east", [str(k + 2)], list(flags)))
        rooms.append(room(str(k + 1), 2 + k, 6, f, exits=exits, desc=desc if not k else ""))
    return rooms


def course_of(rooms):
    return water_course.water_course([r["id"] for r in rooms], {r["id"]: r for r in rooms})


class Direction(unittest.TestCase):
    def test_the_words_give_the_way_and_the_single_line_carries_it(self):
        pairs, refused, _ = course_of(stream([30.0, 30.0, 30.0], "The stream flows east."))
        self.assertEqual(pairs, {("1", "2"), ("2", "3")})
        self.assertEqual(refused, [])

    def test_a_flag_wins_over_the_words(self):
        pairs, _, _ = course_of(stream([30.0, 30.0], "The stream flows from east to west.", ["FLOW"]))
        self.assertEqual(pairs, {("1", "2")})

    def test_a_dry_bed_that_runs_somewhere_is_no_water_that_runs(self):
        self.assertEqual(water_course.words("The shallow bed left behind by the waterway runs east.")[1], set())

    def test_a_loop_is_refused(self):
        ring = [room("1", 2, 2, 30.0, exits=[("east", ["2"], [])], desc="The stream flows east."),
                room("2", 3, 2, 30.0, exits=[("north", ["3"], [])], desc="The stream flows north."),
                room("3", 3, 3, 30.0, exits=[("west", ["4"], [])], desc="The stream flows west."),
                room("4", 2, 3, 30.0, exits=[("south", ["1"], [])], desc="The stream flows south.")]
        pairs, _, _ = course_of(ring)
        self.assertLess(len(pairs), 4, pairs)
        down = dict(pairs)
        for start in down:
            seen = start
            for _ in range(5):
                seen = down.get(seen)
                self.assertNotEqual(seen, start, pairs)

    def test_flags_that_close_a_loop_are_refused_and_the_cut_ends(self):
        ring = [room("1", 2, 2, 30.0, exits=[("east", ["2"], ["FLOW"])]),
                room("2", 3, 2, 30.0, exits=[("north", ["3"], ["FLOW"])]),
                room("3", 3, 3, 30.0, exits=[("west", ["1"], ["FLOW"])])]
        pairs, _, _ = course_of(ring)
        self.assertLess(len(pairs), 3, pairs)
        room_planes.cut_course({"1": 24.0, "2": 29.0, "3": 29.0}, {}, pairs, holds=[("1", "2", 0.5)])

    def test_two_inferences_that_meet_are_refused(self):
        rooms = stream([30.0] * 5)
        rooms[0]["desc"] = "The stream flows east."
        rooms[4]["desc"] = "The stream flows west."
        pairs, refused, _ = course_of(rooms)
        self.assertEqual(pairs, {("1", "2"), ("5", "4")})
        self.assertEqual(refused, [["2", "3", "4"]])


def solve(rooms, levels, report=None, hold=()):
    inputs = surface_bake.synthetic(BOX, rooms, land=40.0)
    for r in rooms:
        inputs["map"][r["id"]]["desc"] = r.get("desc", "")
    got = {}
    planes = room_planes.solve(inputs, {}, set(hold), {}, say=lambda m: None, water_levels=levels, result=got)
    if report is not None:
        report.update(got["report"])
    return {i: plane[0] for i, plane in planes.items()}


LEVELS = {"1": 30.0, "2": 24.0, "3": 29.0, "4": 23.0}


class Falls(unittest.TestCase):
    def test_a_stream_with_no_flow_exit_falls_all_the_way(self):
        floor = solve(stream(list(LEVELS.values()), "The stream flows east."), LEVELS)
        for up, down in (("1", "2"), ("2", "3"), ("3", "4")):
            self.assertLessEqual(floor[down], floor[up] + 0.05, floor)

    def test_a_stretch_whose_land_climbs_with_the_water_is_left_and_listed(self):
        rooms = stream(list(LEVELS.values()), "The stream flows east.") + [room("9", 4, 7, 29.5, "FIELD")]
        report = {}
        floor = solve(rooms, LEVELS, report=report)
        self.assertAlmostEqual(floor["3"], 29.0, delta=0.05, msg=str(floor))
        self.assertEqual(report["course_left"], [["3"]], report)

    def test_a_stretch_whose_let_down_would_break_a_met_hold_is_left(self):
        levels = {"1": 24.0, "2": 29.0, "3": 29.0}
        cut, left = room_planes.cut_course(levels, {}, {("1", "2"), ("2", "3")}, floors={"9": 30.0}, holds=[("3", "9", -2.4)])
        self.assertEqual((cut, left), ({}, [["2", "3"]]))
        cut, left = room_planes.cut_course(levels, {}, {("1", "2"), ("2", "3")})
        self.assertEqual((sorted(cut), left), (["2", "3"], []))

    def test_a_room_kept_by_hand_below_gets_no_new_rise(self):
        levels = {"1": 24.0, "2": 29.0, "3": 27.0}
        cut, left = room_planes.cut_course(levels, {}, {("1", "2"), ("2", "3")}, keep={"3"})
        self.assertEqual((cut, left), ({}, [["2"]]))

    def test_an_order_of_the_solve_holds_the_water(self):
        rooms = stream([24.0, 29.0], "The stream flows east.") + [room("9", 8, 9, 27.0, "FIELD")]
        rooms[1]["exits"].append(("down", ["9"], []))
        report = {}
        floor = solve(rooms, {"1": 24.0, "2": 29.0}, report=report)
        self.assertAlmostEqual(floor["2"], 29.0, delta=0.05, msg=str(floor))
        self.assertEqual(report["course_left"], [["2"]], report)

    def test_a_rise_into_a_kept_room_grows_no_further(self):
        levels = {"1": 24.0, "2": 26.0, "3": 27.0}
        cut, left = room_planes.cut_course(levels, {}, {("1", "2"), ("2", "3")}, keep={"3"})
        self.assertEqual((cut, left), ({}, [["2"]]))

    def test_a_way_down_between_two_rooms_of_water_is_not_flattened(self):
        rooms = stream([24.0, 29.0], "The stream flows east.") + [room("9", 8, 9, 26.0, "WATER")]
        rooms[1]["exits"].append(("down", ["9"], []))
        floor = solve(rooms, {"1": 24.0, "2": 29.0, "9": 26.0})
        self.assertGreater(floor["2"] - floor["9"], 1.95, floor)

    def test_a_way_down_to_a_room_held_by_hand_is_not_turned_up(self):
        rooms = stream([24.0, 29.0], "The stream flows east.") + [room("9", 8, 9, 26.0, "FIELD")]
        rooms[1]["exits"].append(("down", ["9"], []))
        report = {}
        floor = solve(rooms, {"1": 24.0, "2": 29.0, "9": 26.0}, report=report, hold={"9"})
        self.assertGreater(floor["2"] - floor["9"], 1.95, floor)
        self.assertEqual(report["course_left"], [["2"]], report)

    def test_a_fall_an_order_asks_along_the_course_is_kept(self):
        levels = {"1": 24.0, "2": 29.0, "3": 23.0}
        cut, left = room_planes.cut_course(levels, {}, {("1", "2"), ("2", "3")}, holds=[("2", "3", 0.5)])
        self.assertEqual(left, [])
        self.assertAlmostEqual(cut["2"], 24.0, delta=0.05)
        self.assertNotIn("3", cut)
        cut, _ = room_planes.cut_course(dict(levels, **{"1": 22.0}), {}, {("1", "2"), ("2", "3")}, holds=[("2", "3", 0.5)])
        self.assertAlmostEqual(cut["3"], 21.5, delta=0.05)

    def test_water_taken_down_by_its_bank_leaves_no_drop_on_a_walked_way(self):
        rooms = stream([30.0, 30.0], "The stream flows east.") + [room("9", 3, 7, 25.0, "FIELD")]
        floor = solve(rooms, {"1": 30.0, "2": 30.0})
        self.assertLessEqual(abs(floor["1"] - floor["2"]), room_planes.BANK_STEP, floor)

    def test_a_bank_let_down_runs_on_along_the_course_and_not_up_it(self):
        def reaches():
            return [{"level": 20.0, "rooms": ["1"]}, {"level": 20.5, "rooms": ["2"]}]
        for course, expected in (({("1", "2")}, [19.4, 19.4]), ({("2", "1")}, [19.4, 20.5])):
            out = reaches()
            bank_levels(out, {"1": 0, "2": 1}, [("1", "2")], {"1": 19.5}, course=course)
            self.assertEqual([round(r["level"], 1) for r in out], expected, course)


class OneDirection(unittest.TestCase):
    def test_the_floors_of_step_5_let_water_down_the_way_the_words_give(self):
        rooms = stream([20.0, 20.5], "The stream flows east.") + [room("9", 2, 7, 19.5, "FIELD")]
        specs = [{"id": r["id"], "rect": (r["x"] - 0.5, r["y"] - 0.5, 1.0, 1.0), "f": r["f"]} for r in rooms]
        levels = {}
        hand.water_floors(specs, {r["id"]: r for r in rooms}, {}, {}, set(), {"lakes": []}, [], reach_levels=levels)
        self.assertLess(levels["2"], 19.45, levels)


if __name__ == "__main__":
    unittest.main()
