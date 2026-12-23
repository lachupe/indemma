import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import way_shape as ws  # noqa: E402
from bake.ways import room_slots as rs  # noqa: E402
from bake.ways import well_ways  # noqa: E402

OPEN = [0.3, 0.3, 0.3, 0.3]
SHUT = [False, False, False, False]


def placed(kind, direction, spot):
    out = dict(spot)
    out["way"] = kind
    return out


class Slots(unittest.TestCase):
    def test_every_slot_holds_its_way_inside_the_room(self):
        for kind in ("stairs", "ladder", "trapdoor", "hole", "winding"):
            for direction in ("up", "down"):
                for slot in rs.STEPS:
                    spot = placed(kind, direction, rs.place_in_slot(kind, direction, slot, OPEN, SHUT))
                    room = ws.rect_grow(rs.inner(OPEN), 0.05)
                    self.assertTrue(rs.encloses(room, ws.stairwell_rect(direction, spot)), (kind, direction, slot))

    def test_a_corner_slot_backs_onto_its_first_side_in_its_quarter(self):
        for slot, (back, _beside) in rs.SLOTS.items():
            spot = rs.place_in_slot("stairs", "up", slot, OPEN, SHUT)
            self.assertEqual(spot["facing"], rs.facing_to("up", back), slot)
            for letter, axis, sign in (("n", 1, 1.0), ("s", 1, -1.0), ("e", 0, 1.0), ("w", 0, -1.0)):
                if letter in slot:
                    self.assertGreater(spot["at"][axis] * sign, 0.0, slot)

    def test_a_way_against_a_side_turns_its_back_to_it(self):
        for side in range(4):
            for direction in ("up", "down"):
                spot = placed("ladder", direction, rs.place_against("ladder", direction, side, rs.corner_of(direction, side), False, OPEN))
                back = ws.in_room(direction, spot, (0.0, 0.0, float(ws.size_of(spot)[1]) / 2.0))
                middle = ws.point(spot)
                normal = rs.NORMALS[side]
                toward = (float(back[0]) - float(middle[0])) * float(normal[0]) - (float(back[2]) - float(middle[2])) * float(normal[1])
                self.assertGreater(toward, 0.0, (side, direction))

    def test_a_run_shortens_before_a_deep_wall_but_never_below_the_shortest(self):
        full = rs.place_in_corner("stairs", "up", 1, 0, OPEN)["size"][1]
        deep = rs.place_in_corner("stairs", "up", 1, 0, [0.3, 4.0, 0.3, 0.3])["size"][1]
        deepest = rs.place_in_corner("stairs", "up", 1, 0, [0.3, 7.0, 0.3, 0.3])["size"][1]
        self.assertLess(deep, full)
        self.assertAlmostEqual(deepest, rs.SHORTEST_RUN)

    def test_a_doorway_side_keeps_its_middle_free(self):
        spot = rs.place_against("ladder", "up", 1, 2, True, OPEN)
        self.assertNotAlmostEqual(spot["at"][0], 0.0)

    def test_the_people_spots_stay_free(self):
        self.assertFalse(rs.clear_of_people((ws.F(-1.0), ws.F(-1.0), ws.F(2.0), ws.F(2.0))))
        self.assertTrue(rs.clear_of_people((ws.F(5.0), ws.F(5.0), ws.F(1.0), ws.F(1.0))))
        self.assertFalse(rs.fits((ws.F(5.0), ws.F(5.0), ws.F(1.0), ws.F(1.0)), [0.3, 0.3, 4.0, 0.3]))

    def test_seams_stand_only_on_kit_walls(self):
        kit = ws.number("wall_kit")
        self.assertEqual(rs.seams(OPEN), [])
        self.assertEqual(len(rs.seams([kit, 0.3, kit, 0.3])), 4)

    def test_a_linked_climb_turns_round_and_squares_up(self):
        partner = {"at": [1.0, 2.0], "facing": 91.0, "way": "ladder", "size": [1.4, 1.3]}
        self.assertEqual(rs.linked(partner, "ladder")["facing"], 270.0)
        self.assertEqual(rs.linked(partner, "stairs")["facing"], 90.0)


class Wells(unittest.TestCase):
    def test_a_well_beside_its_partner_keeps_the_gap(self):
        anchor = placed("stairs", "down", rs.place_in_slot("stairs", "down", "nw", OPEN, SHUT))
        for spot in well_ways.well_places("stairs", "up", ws.size("stairs"), anchor):
            if spot["joined"] != "beside":
                continue
            mine = ws.stairwell_rect("up", placed("stairs", "up", spot))
            theirs = ws.stairwell_rect("down", anchor)
            self.assertFalse(ws.rect_intersects(mine, theirs))
            self.assertTrue(ws.rect_intersects(ws.rect_grow(mine, well_ways.WELL_GAP + 0.01), theirs))
            self.assertFalse(ws.rect_intersects(ws.rect_grow(mine, well_ways.WELL_GAP - 0.01), theirs))

    def test_a_post_well_shares_its_column(self):
        anchor = {"at": [2.0, 3.0], "facing": 180.0, "way": "ladder"}
        posts = [c for c in well_ways.well_places("ladder", "up", ws.size("ladder"), anchor) if c["joined"] == "post"]
        self.assertEqual(len(posts), 1)
        self.assertEqual(posts[0]["at"], [2.0, 3.0])
        self.assertFalse([c for c in well_ways.well_places("rope", "up", ws.size("rope"), anchor) if c["joined"] == "post"])

    def test_a_hand_way_never_moves_and_a_ground_pair_is_left(self):
        self.assertEqual(well_ways.well_joiner({"placed_by": "hand"}, {"placed_by": "hand"}), "")
        self.assertEqual(well_ways.well_joiner({"placed_by": "hand"}, {"placed_by": "default"}), "down")
        self.assertEqual(well_ways.well_joiner({"placed_by": "default"}, {"placed_by": "linked"}), "up")

    def test_two_ways_on_one_spot_are_parted(self):
        up = placed("stairs", "up", rs.place_in_slot("stairs", "up", "nw", OPEN, SHUT))
        up["placed_by"] = "default"
        down = placed("stairs", "down", rs.place_in_slot("stairs", "down", "nw", OPEN, SHUT))
        down["placed_by"] = "default"
        ways = {"up": up, "down": down}
        well_ways.arrange(ways, {"up": OPEN, "down": OPEN}, SHUT, lambda direction, placed: True)
        parted = not ws.rect_intersects(ws.rect_grow(ws.stairwell_rect("up", ways["up"]), rs.WAY_CLEARANCE), ws.stairwell_rect("down", ways["down"]))
        self.assertTrue(parted or ways["up"].get("well"))
        self.assertTrue(ways["up"].get("well") or ways["up"].get("stepped"))
        if ways["up"].get("well"):
            self.assertFalse(ws.rect_intersects(ws.stairwell_rect("up", ways["up"]), ws.stairwell_rect("down", ways["down"])))

    def test_a_way_that_cannot_join_steps_to_another_slot(self):
        up = placed("stairs", "up", rs.place_in_slot("stairs", "up", "nw", OPEN, SHUT))
        up.update({"placed_by": "default", "beneath": True})
        down = placed("stairs", "down", rs.place_in_slot("stairs", "down", "nw", OPEN, SHUT))
        down["placed_by"] = "default"
        ways = {"up": up, "down": down}
        well_ways.arrange(ways, {"up": OPEN, "down": OPEN}, SHUT, lambda direction, placed: True)
        self.assertIn("stepped", ways["up"])
        self.assertFalse(ws.rect_intersects(ws.stairwell_rect("up", ways["up"]), ws.rect_grow(ws.stairwell_rect("down", ways["down"]), rs.WAY_CLEARANCE)))


if __name__ == "__main__":
    unittest.main()
