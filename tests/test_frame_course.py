# tier: fast
# guards: bake/side_pieces/frame_course.py, bake/side_pieces/side_frames.py, bake/shared/crossing_words.py
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.shared import crossing_words  # noqa: E402
from bake.side_pieces import frame_course as course  # noqa: E402
from bake.side_pieces import frame_land as fl  # noqa: E402
from bake.side_pieces import side_frames  # noqa: E402

CELL = 16.0


def row(x, y, storey=0, floor=0.0, terrain="FIELD", water="", opens=""):
    return [x - 0.5, y - 0.5, 1.0, 1.0, storey, floor, 1.0, "----", "open", terrain, water, opens]


def stream(x, y, storey=0, opens=""):
    return row(x, y, storey, terrain="WATER", water="river", opens=opens)


def axes(land):
    high, wide = land.height.shape
    return land.west + (np.arange(wide) + 0.5) / fl.PER - 0.5, land.north + 0.5 - (np.arange(high) + 0.5) / fl.PER


def mask(land, r, inset=0.0):
    px, py = axes(land)
    held = np.zeros(land.height.shape, bool)
    held[np.ix_((py >= r[1] + inset) & (py <= r[1] + r[3] - inset), (px >= r[0] + inset) & (px <= r[0] + r[2] - inset))] = True
    return held


def middle(land, r):
    return mask(land, r, 0.5 - 1.0 / fl.PER)


def level(land, rid):
    return next(body["level"] for body in land.bodies if rid in body["rooms"])


def garden(name="A Small Stream", **more):
    rows = {"1": stream(0, 2), "2": stream(0, 1), "3": row(0, 0, terrain="CITY"), "4": stream(0, -1)}
    rows.update({str(10 + n): row(x, y) for n, (x, y) in enumerate((x, y) for x in (-1, 1) for y in (-1, 0, 1, 2))})
    facts = {rid: {"name": name, "text": ""} for rid in ("1", "2", "4")}
    facts["3"] = {"name": "A White Bridge", "text": "", "bridge": True}
    facts.update(more)
    return rows, facts


class Course(unittest.TestCase):
    def setUp(self):
        self.rows, self.facts = garden()
        self.land = fl.make(self.rows, self.facts)

    def test_a_stream_is_narrower_than_its_room_and_runs_through_its_middle(self):
        for rid in ("1", "2", "4"):
            here = mask(self.land, self.rows[rid])
            wide = (self.land.water[here] > 0).mean() * CELL
            self.assertTrue(4.0 < wide < 10.0, (rid, wide))
            self.assertTrue(np.all(self.land.water[middle(self.land, self.rows[rid])] > 0), rid)

    def test_the_water_lies_under_the_floor_beside_it_and_falls_downstream(self):
        heights = [level(self.land, rid) for rid in ("1", "2", "4")]
        self.assertLessEqual(heights[0], -0.4)
        self.assertTrue((heights[0] >= heights[1] >= heights[2] and heights[0] > heights[2]) or (heights[0] <= heights[1] <= heights[2] and heights[0] < heights[2]))

    def test_a_bed_lies_under_all_water_and_no_bank_stands_over_the_rooms(self):
        wet = self.land.water > 0
        levels = np.zeros(self.land.height.shape)
        for body in self.land.bodies:
            levels[self.land.water == body["id"]] = body["level"]
        self.assertTrue(np.all(self.land.height[wet] < levels[wet]))
        for rid in ("1", "2", "4"):
            self.assertLessEqual(float(self.land.height[mask(self.land, self.rows[rid])].max()), 0.02)

    def test_a_flush_bridge_across_the_stream_has_it_under_its_deck(self):
        here = mask(self.land, self.rows["3"])
        self.assertTrue(np.all(self.land.water[middle(self.land, self.rows["3"])] > 0))
        self.assertLess(float((self.land.water[here] > 0).mean()), 0.8)
        self.assertEqual(len({body["course"] for body in self.land.bodies}), 1)

    def test_the_ground_under_a_flush_bridge_is_the_streams_own_bank(self):
        here = mask(self.land, self.rows["3"])
        banks = mask(self.land, self.rows["2"]) | mask(self.land, self.rows["4"])
        self.assertEqual(set(np.unique(self.land.kind[here])), {fl.OPEN, fl.WATER})
        self.assertTrue(np.array_equal(self.land.kind[here] == fl.WATER, self.land.water[here] > 0))
        self.assertEqual(set(np.unique(self.land.cover[here])), set(np.unique(self.land.cover[banks])))
        dry = here & (self.land.water == 0)
        self.assertLess(float(self.land.height[dry].max()), 0.0)
        self.assertGreater(float(self.land.height[dry].max()), -0.1)

    def test_the_rooms_beside_keep_their_floor(self):
        for rid in map(str, range(10, 18)):
            here = mask(self.land, self.rows[rid])
            self.assertTrue(np.all(self.land.water[here] == 0), rid)
            self.assertTrue(np.allclose(self.land.height[here], 0.0, atol=0.05), rid)

    def test_a_bank_reaches_the_floor_beside_it_before_its_edge(self):
        for east in range(0, 12, 2):
            rows = {rid: [room[0] + east, *room[1:]] for rid, room in self.rows.items()}
            land = fl.make(rows, self.facts)
            floor = np.zeros(land.height.shape, bool)
            for rid in map(str, range(10, 18)):
                floor |= mask(land, rows[rid])
            bank = (land.kind == fl.OPEN) & (land.water == 0) & ~floor
            for axis, step in ((0, 1), (0, -1), (1, 1), (1, -1)):
                edge = bank & np.roll(floor, step, axis)
                self.assertTrue(edge.any())
                self.assertGreater(float(land.height[edge].min()), -0.05, (east, axis, step))

    def test_the_bakes_own_check_finds_no_fault(self):
        self.assertFalse({key: found for key, found in fl.water_faults(self.land, self.rows).items() if found})


class Kinds(unittest.TestCase):
    def test_a_pool_is_one_level_round_water_with_a_dry_rim(self):
        rows, facts = {"1": stream(0, 0), "2": row(1, 0), "3": row(-1, 0)}, {"1": {"name": "A Still Pool", "text": "A dark pool."}}
        land = fl.make(rows, facts)
        here = mask(land, rows["1"])
        corners = here & ~mask(land, [-0.5, -0.4, 1.0, 0.8]) & ~mask(land, [-0.4, -0.5, 0.8, 1.0])
        self.assertTrue(np.all(land.water[middle(land, rows["1"])] > 0))
        self.assertFalse(np.any(land.water[corners] > 0))
        self.assertNotIn("current", next(body for body in land.bodies if "1" in body["rooms"]))

    def test_a_pond_of_several_rooms_is_one_still_water_with_a_natural_shore(self):
        rows = {str(n): row(x, y, terrain="WATER", water="lake") for n, (x, y) in enumerate(((0, 0), (1, 0), (0, 1)))}
        rows.update({"8": row(-1, 0), "9": row(2, 0)})
        land = fl.make(rows, {rid: {"name": "A Pond", "text": "A small pond."} for rid in "012"})
        bodies = [body for body in land.bodies if set(body["rooms"]) & set("012")]
        self.assertEqual({body["kind"] for body in bodies}, {"lake"})
        self.assertFalse([body for body in bodies if "current" in body])
        self.assertEqual(len({level(land, rid) for rid in "012"}), 1)
        for rid in "012":
            own = land.water[mask(land, rows[rid])] > 0
            self.assertTrue(np.all(land.water[middle(land, rows[rid])] > 0), rid)
            self.assertFalse(np.all(own), "room %s is a full square of water" % rid)
        self.assertTrue(np.all(land.water[mask(land, [0.25, -0.1, 0.5, 0.2])] > 0), "the pond's rooms are parted")
        self.assertFalse({key: found for key, found in fl.water_faults(land, rows).items() if found})

    def test_a_flooded_hall_keeps_water_from_wall_to_wall(self):
        rows = {"1": row(0, 0, terrain="WATER", water="lake"), "2": row(1, 0)}
        for name, text, full in (("The Catacombs", "Pillars rise from the water.", True), ("Deep Water", "This chamber is flooded.", True),
                                 ("A Pond", "The pond lies beside a hall.", False)):
            land = fl.make(rows, {"1": {"name": name, "text": text}})
            self.assertEqual(bool(np.all(land.water[mask(land, rows["1"])] > 0)), full, name)

    def test_a_bridge_whose_words_cross_a_stream_has_one(self):
        for text, wet in (("The bridge crosses a small stream.", True), ("The bridge spans a deep chasm.", False)):
            rows = {"1": row(-1, 0), "2": row(0, 0, terrain="CITY"), "3": row(1, 0), "4": row(0, 0, -1), "5": row(3, 3, -1)}
            del rows["4"]
            facts = {"2": {"name": "A Wooden Bridge", "text": text, "bridge": True}}
            land = fl.make(rows, facts)
            self.assertEqual(bool(np.all(land.water[middle(land, rows["2"])] > 0)), wet, text)

    def test_a_course_with_no_length_has_no_heading(self):
        for points in ([], [[4.0, 2.0]], [[4.0, 2.0], [4.0, 2.0]]):
            self.assertIsNone(course.heading(points), points)
        self.assertEqual(course.heading([[4.0, 2.0], [4.0, 0.0]]), [0.0, 1.0])

    def test_a_bridge_with_land_falling_away_at_both_sides_is_laid(self):
        facts = {"2": {"name": "A Wooden Bridge", "text": "The bridge crosses a small stream.", "bridge": True}}
        for fall in (-0.5, -1.0, -2.0, -4.0):
            rows = {"1": row(-1, 0), "2": row(0, 0, terrain="CITY"), "3": row(1, 0), "4": row(0, -1, floor=fall), "5": row(0, 1, floor=fall)}
            land = fl.make(rows, facts)
            self.assertFalse({key: found for key, found in fl.water_faults(land, rows).items() if found}, fall)

    def test_a_bridges_stream_runs_into_the_river_in_reach_on_its_level(self):
        rows = {"1": row(-1, 0), "2": row(0, 0, terrain="CITY"), "3": row(1, 0)}
        rows.update({str(4 + n): stream(x, -2) for n, x in enumerate((-2, -1, 0, 1, 2))})
        facts = {rid: {"name": "The River Bruinen", "text": "A wide river."} for rid in map(str, range(4, 9))}
        facts["2"] = {"name": "A Wooden Bridge", "text": "Below the bridge water flows in small rapids.", "bridge": True}
        land = fl.make(rows, facts)
        under = int(land.water[middle(land, rows["2"])].max())
        body = next(body for body in land.bodies if body["id"] == under)
        self.assertEqual(body["level"], level(land, "6"))
        self.assertGreater(body["current"][1], 0.7)
        self.assertFalse({key: found for key, found in fl.water_faults(land, rows).items() if found})

    def test_the_fall_of_a_long_stream_is_shared_among_its_rooms(self):
        rows = {str(n): stream(n, 0) for n in range(10)}
        land = fl.make(rows, {rid: {"name": "A Stream", "text": ""} for rid in rows})
        heights = [level(land, str(n)) for n in range(10)]
        self.assertAlmostEqual(max(heights) - min(heights), course.FALL_MOST, places=2)
        self.assertLess(max(abs(np.diff(heights))), course.FALL_STEP)

    def test_only_a_stream_told_of_in_a_gorge_has_banks_over_its_floor(self):
        rows = {"1": row(-1, 0), "2": stream(0, 0), "3": row(1, 0)}
        tops = []
        for text in ("A small stream.", "A stream in a deep gorge between sheer cliffs."):
            land = fl.make(rows, {"2": {"name": "A Stream", "text": text}})
            tops.append(float(land.height[mask(land, [-0.5, 0.5, 1.0, 1.0])].max()))
        self.assertLess(tops[0], 0.05)
        self.assertGreater(tops[1], 1.0)

    def test_a_bridge_over_an_outer_river_has_it_under_the_deck(self):
        for floor, sunk in ((0.0, -course.BELOW), (3.0, 0.0)):
            rows = {"1": row(-1, 0, floor=floor), "2": row(0, 0, floor=floor, terrain="CITY"), "3": row(1, 0, floor=floor),
                    "4": stream(0, 1, opens="s"), "5": stream(0, -1, opens="s")}
            facts = {"2": {"name": "A Bridge", "text": "", "bridge": True}, "4": {"name": "The River", "text": ""}, "5": {"name": "The River", "text": ""}}
            land = fl.make(rows, facts)
            here = middle(land, rows["2"])
            self.assertTrue(np.all(land.water[here] > 0), floor)
            self.assertAlmostEqual(level(land, "4"), sunk)
            self.assertLess(float(land.height[here].max()), sunk)

    def test_a_streams_bank_wears_the_ground_beside_it(self):
        covers = []
        for terrain in ("FIELD", "MOUNTAINS"):
            rows = {"1": row(-1, 0, terrain=terrain), "2": stream(0, 0), "3": row(1, 0, terrain=terrain)}
            land = fl.make(rows, {"2": {"name": "A Stream", "text": ""}})
            covers.append(set(np.unique(land.cover[mask(land, rows["2"])])))
            self.assertEqual(covers[-1], set(np.unique(land.cover[mask(land, rows["1"], 0.2)])))
        self.assertNotEqual(*covers)

    def test_a_water_room_in_a_bridges_shadow_is_the_courses_bed(self):
        rows, facts = garden()
        rows["5"] = stream(0, 0, -1)
        facts["5"] = {"name": "In the Shadow of a Bridge", "text": "The stream trickles."}
        land = fl.make(rows, facts)
        self.assertEqual([body["storey"] for body in land.bodies if "5" in body["rooms"]], [0])
        self.assertGreater(level(land, "5"), -2.0)
        self.assertTrue(np.all(land.water[middle(land, rows["3"])] > 0))
        self.assertGreater(float(land.height[mask(land, rows["3"])].min()), -3.0)

    def test_waters_side_by_side_without_a_way_between_them_do_not_run_together(self):
        rows = {"1": stream(0, 1), "2": stream(1, 1), "3": stream(1, 0), "4": stream(0, 0), "5": row(3, 0)}
        facts = {rid: {"name": "A Small River", "text": ""} for rid in "1234"}
        seam = [-0.4, 0.4, 0.8, 0.2]
        open_, parted = fl.make(rows, facts), fl.make(rows, facts, parted=(("1", "4"),))
        self.assertTrue(np.any(open_.water[mask(open_, seam)] > 0))
        self.assertFalse(np.any(parted.water[mask(parted, seam)] > 0))

    def test_only_closed_sides_without_an_exit_part_two_waters(self):
        rooms = {"1": stream(0, 0), "2": stream(1, 0), "3": row(2, 0)}
        edges = [{"a": "2", "b": "1", "kind": "closed", "kind_by": "no exit"}, {"a": "2", "b": "3", "kind": "closed", "kind_by": "no exit"}]
        self.assertEqual(fl.parted_waters({"frames": {"f": {"rooms": rooms}}, "edges": edges}), {"f": (("1", "2"),)})


class Ends(unittest.TestCase):
    def brook(self, beyond=None, text="A brook flows to the east.", name="A Small Brook"):
        rows = {"1": stream(0, 0), "2": stream(1, 0), "far": row(6, 6)}
        rows.update(beyond or {})
        return rows, fl.make(rows, {"1": {"name": name, "text": ""}, "2": {"name": name, "text": text}})

    def test_a_course_ends_rounded_before_dry_ground(self):
        rows, land = self.brook({"3": row(2, 0)})
        self.assertFalse(np.any(land.water[mask(land, rows["3"])] > 0))
        self.assertTrue(np.all(land.water[middle(land, rows["2"])] > 0))
        px, _ = axes(land)
        edge = land.water[:, np.argmin(np.abs(px - 1.5 + 0.5 / fl.PER))]
        self.assertFalse(np.any(edge > 0))
        self.assertFalse({key: found for key, found in fl.water_faults(land, rows).items() if found})

    def test_a_course_with_open_land_ahead_runs_on(self):
        rows, land = self.brook()
        self.assertTrue(np.any(land.water[mask(land, [1.5, -0.5, 1.0, 1.0])] > 0))

    def test_a_tributary_is_a_stream_whatever_else_its_name_says(self):
        rows, land = self.brook(text="", name="Deep Part of the Tributary")
        wide = (land.water[mask(land, rows["1"])] > 0).mean() * CELL
        self.assertTrue(4.0 < wide < 10.0, wide)


class Lips(unittest.TestCase):
    LEVEL = -0.5

    def field(self, foot):
        px, py = (np.arange(64) + 0.5) / fl.PER, 4.0 - (np.arange(64) + 0.5) / fl.PER
        shape = (64, 64)
        water, height = np.zeros(shape, np.uint8), np.zeros(shape)
        height[:, 32:] = -10.0
        if foot:
            water[:, 48:] = 1
        kind = np.where(water > 0, fl.WATER, fl.OPEN)
        return course.Field([], np.full(shape, -1), px, py, kind, water, height, fl.OPEN, fl.WATER)

    def test_water_at_a_lip_falls_to_the_lower_water_in_reach(self):
        points, body = course.plunge(self.field(True), [{"id": 1, "level": -9.0}], np.array([3.9, 2.0]), self.LEVEL)
        self.assertEqual(body, 1)
        self.assertGreater(points[-1][0], 6.0)

    def test_there_is_no_fall_without_lower_water(self):
        self.assertIsNone(course.plunge(self.field(False), [], np.array([3.9, 2.0]), self.LEVEL))
        self.assertIsNone(course.plunge(self.field(True), [{"id": 1, "level": self.LEVEL - 0.2}], np.array([3.9, 2.0]), self.LEVEL))

    def test_water_that_cannot_fall_stops_before_the_lip(self):
        points = np.stack([np.linspace(0.0, 2.0, 40), np.zeros(40)], 1)
        kept = course.short_of(points)
        self.assertGreaterEqual((points[-1][0] - kept[-1][0]) * CELL, course.TIP)
        self.assertEqual(len(course.short_of(points[-2:])), 1)


def ground_beside(rows, rid, storey=0):
    land = fl.make(rows, {r: {"name": "A Small Stream", "text": ""} for r in rows})
    ground = side_frames.flat_ground({rid: {"rect": fl.lattice_rect(rows[rid]), "floor": 0.0, "terrain": rows[rid][9]}}, 0, land, storey)
    return land, lambda x, y: float(ground.at(np.array([x * CELL]), np.array([y * CELL]))[0])


class Brink(unittest.TestCase):
    def test_what_stands_past_a_stream_over_a_storeys_drop_has_the_ground_below(self):
        land, ground = ground_beside({"1": stream(0, 0), "2": stream(1, 0, storey=-1)}, "1")
        self.assertIn("1", land.course_rooms())
        self.assertLess(ground(0.7, 0.4), -fl.LEVEL_HEIGHT / 2.0)
        self.assertGreater(ground(0.4, 0.4), -0.1)

    def test_the_ground_beside_a_stream_does_not_fall_onto_a_lower_rooms_floor(self):
        self.assertGreater(ground_beside({"1": stream(0, 0), "2": row(1, 0, storey=-1)}, "1")[1](0.7, 0.4), -0.1)

    def test_the_floor_reaches_past_a_stream_where_the_land_is_no_storey_down(self):
        self.assertGreater(ground_beside({"1": stream(0, 0), "2": row(1, 0, storey=0)}, "1")[1](0.7, 0.4), -0.1)

    def test_a_room_that_is_no_stream_keeps_its_floor_past_its_side(self):
        self.assertEqual(ground_beside({"1": row(0, 0), "2": stream(1, 0, storey=-1)}, "1")[1](0.7, 0.4), 0.0)


class Words(unittest.TestCase):
    def test_a_name_says_whether_one_stands_on_the_bridge(self):
        for name in ("A Graceful Bridge", "The Great Causeway", "Bridge over the Brook"):
            self.assertTrue(crossing_words.on_a_bridge(name), name)
        for name in ("Under the Bridge", "Path near a Bridge", "The Bridge Inn", "In the Shadow of a Bridge", "A Meadow"):
            self.assertFalse(crossing_words.on_a_bridge(name), name)

    def test_a_name_says_whether_one_stands_below_the_bridge(self):
        for name in ("Under the Bridge", "In the Shadow of a Bridge", "Below the Drawbridge"):
            self.assertTrue(crossing_words.under_a_bridge(name), name)
        for name in ("On the Castle's Drawbridge", "Path near a Bridge", "Below the Falls"):
            self.assertFalse(crossing_words.under_a_bridge(name), name)
        self.assertTrue(crossing_words.on_a_bridge("On the Castle's Drawbridge"))

    def test_only_water_right_below_is_crossed(self):
        for text in ("The bridge crosses the river.", "Water rushes below the planks.", "It hangs across the fast flowing water.", "You can hear water running through below the plank."):
            self.assertTrue(crossing_words.crosses_water(text), text)
        for text in ("The bridge spans a deep ravine with a stream.", "It crosses a gully where water collects in rainstorms.", "A dry river bed lies below.", "Birds sing."):
            self.assertFalse(crossing_words.crosses_water(text), text)


if __name__ == "__main__":
    unittest.main()
