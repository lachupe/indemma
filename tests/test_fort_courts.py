import json
import unittest
from itertools import pairwise

from bake.inputs import hand_readers, room_reading
from bake.side_plan import side_hand
from tools.house_lab import fort_courts as f


def bounds(row, axis):
    return tuple(round(row["origin"][axis] + sign * row["size"][axis] / 2, 3) for sign in (-1, 1))


def members(court, key):
    return [p for course in court["courses"] for p in course["placements"] if p["key"].split("/")[0] == key]


class FortCourts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.courts = json.loads(f.OUT.read_text())
        cls.crossings = {room: court for room, court in cls.courts.items() if "cut" in court}
        cls.patches = {patch["id"]: patch for patch in hand_readers.read_ground_patches()}

    def test_drawn_courses_are_the_current_design(self):
        self.assertEqual(self.courts, f.courts())
        materials = json.loads((f.OUT.parent / "materials.json").read_text())["materials"]
        for court in self.courts.values():
            for course in court["courses"]:
                self.assertTrue(course["placements"])
                for p in course["placements"]:
                    self.assertIn(p["material"], materials)
                    self.assertGreater(min(p["size"]), 0)

    def test_no_course_closes_a_way_and_no_other_wall_owns_a_flank(self):
        rooms = room_reading.load(str(f.OUT.parents[1] / "map"))
        held = side_hand.held_sides(str(f.OUT.parents[1] / "overlays"))
        for room, court in self.crossings.items():
            row = rooms[int(room)]
            patch = self.patches[court["ground"]]
            self.assertEqual(row["at"][:2], patch["at"]["cell"])
            self.assertNotIn("d", row["exs"])
            south, = row["exs"]["s"]
            x, y, storey = row["at"]
            self.assertEqual(rooms[south]["at"], [x, y - 1, storey])
            self.assertEqual(rooms[south]["exs"]["n"], [int(room)])
            for side, opposite, offset in (("west", "east", -1), ("east", "west", 1)):
                neighbor, = [str(i) for i, land in rooms.items() if land["at"] == [x + offset, y, storey]]
                self.assertNotIn(side[0], row["exs"])
                self.assertNotIn(opposite[0], rooms[int(neighbor)]["exs"])
                self.assertEqual(held[room, side], held[neighbor, opposite])
                flanks = [p for c in court["courses"] if c.get("side") == side for p in c["placements"] if p["part"] == "curtain"]
                intervals = sorted(bounds(p, 2) for p in flanks)
                self.assertLessEqual(intervals[0][0], -f.EDGE)
                self.assertGreaterEqual(intervals[-1][1], f.EDGE)
                self.assertTrue(all(a[1] >= b[0] for a, b in pairwise(intervals)))

    def test_walk_matches_the_tread_across_the_lined_cut(self):
        for court in self.crossings.values():
            height = f.paving(self.patches[court["ground"]])
            base = height(0, court["seat"][2])
            x, z, width, length = court["cut"]
            planks = sorted(members(court, "tread"), key=lambda p: p["origin"][2])
            self.assertLess(bounds(planks[0], 2)[0], z)
            self.assertGreater(bounds(planks[-1], 2)[1], z + length)
            self.assertTrue(all(0 <= bounds(b, 2)[0] - bounds(a, 2)[1] < 0.02 for a, b in pairwise(planks)))
            for p in planks:
                for px, py, pz in (p["points"][i] for i in (0, 1, 4, 5)):
                    across, y, along = p["origin"]
                    lift = base + y + py - height(px + across, pz + along)
                    self.assertTrue(0 < lift < 0.08, lift)
            depth, = members(court, "depth")
            for axis, a, b in ((0, x, x + width), (2, z, z + length)):
                low, high = bounds(depth, axis)
                self.assertLess(low, a)
                self.assertGreater(high, b)
            for sign in (-1, 1):
                ribs = [p for p in members(court, "bow") if sign * p["origin"][0] > 0]
                self.assertGreater(max(p["origin"][1] for p in ribs), max(ribs[0]["origin"][1], ribs[-1]["origin"][1]) + 0.6)
                self.assertLess(bounds(depth, 1)[1], min(bounds(p, 1)[0] for p in ribs) - 2)
            for key in ("curtain", "foot", "upright", "rail"):
                self.assertTrue(all(min(abs(v) for v in bounds(p, 0)) > 1.28 for p in members(court, key)))
