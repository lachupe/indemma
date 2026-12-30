# tier: fast
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.planes import footprint_levels as fl  # noqa: E402

BOX = {"west": 0, "north": 0}


def block(x, y):
    return (float(x), float(y), 1.0, 1.0, (x, x), (-y, -y))


class World:
    def __init__(self):
        self.rooms, self.blocks, self.storeys, self.ends = {}, {}, {}, {}

    def room(self, rid, x, y, floor, sides="FFFF", end=None):
        self.rooms[rid] = {"floor": floor, "sides": sides}
        self.blocks[rid] = block(x, y)
        self.storeys[rid] = 0
        if end is not None:
            self.ends[rid] = end
        return self

    def level(self, space, miniatures=None, land=0.0):
        spec = {"s": dict({"by": "cells", "display": "portal", "front": "", "front_at": None}, **space)}
        out, by, unlevelled = fl.levels(spec, self.rooms, self.blocks, BOX, self.storeys, miniatures or {},
                                        lambda rid, side: self.ends[rid], lambda east, north: land)
        return (out.get("s") or {}).get("level"), by.get("s"), unlevelled


FOOT = [(0, 1), (1, 1)]


class FootprintLevels(unittest.TestCase):
    def test_the_front_room_meeting_it_openly_gives_its_floor(self):
        w = World().room("1", 0, 0, 10.0).room("2", 1, 0, 11.5).room("3", 2, 1, 30.0)
        self.assertEqual(w.level({"footprint": FOOT, "front": "1"})[:2], (10.0, "front open"))

    def test_a_front_room_standing_on_the_footprint_gives_its_floor_over_the_rooms_beside(self):
        w = World().room("1", 0, 1, 10.0).room("2", 1, 0, 13.0).room("3", 2, 1, 6.0)
        self.assertEqual(w.level({"footprint": FOOT, "front": "1"})[:2], (10.0, "front on it"))

    def test_a_front_room_standing_on_it_a_storey_up_is_not_on_its_ground(self):
        w = World().room("1", 0, 1, 30.0).room("2", 1, 0, 13.0)
        w.storeys["1"] = 1
        self.assertEqual(w.level({"footprint": FOOT, "front": "1"})[:2], (13.0, "open agree"))

    def test_a_hands_ground_room_wins_over_a_front_room_standing_on_it(self):
        w = World().room("1", 0, 1, 10.0).room("2", 1, 0, 13.0)
        self.assertEqual(w.level({"footprint": FOOT, "front": "1", "ground_room": "2"})[:2], (13.0, "ground room by hand"))

    def test_a_hands_ground_room_gives_its_floor_over_the_front_room(self):
        w = World().room("1", 0, 0, 4.8).room("2", 1, 0, 8.4)
        self.assertEqual(w.level({"footprint": FOOT, "front": "1", "ground_room": "2"})[:2], (8.4, "ground room by hand"))

    def test_open_rooms_within_a_step_give_their_median_never_a_face(self):
        w = World().room("1", 0, 0, 10.0).room("2", 1, 0, 11.0).room("3", 2, 1, 12.0).room("4", -1, 1, 40.0, sides="FCFF", end=-28.0)
        self.assertEqual(w.level({"footprint": FOOT, "front": "9"})[:2], (11.0, "open agree"))

    def test_open_rooms_apart_give_the_one_nearest_the_front_floor(self):
        w = World().room("1", 0, 0, 10.0).room("2", 1, 0, 20.0).room("9", 5, 5, 18.0)
        self.assertEqual(w.level({"footprint": FOOT, "front": "9"})[:2], (20.0, "open nearest the front floor"))

    def test_with_no_front_floor_the_open_room_nearest_the_front_portal(self):
        w = World().room("1", 0, 0, 10.0).room("2", 1, 0, 20.0)
        self.assertEqual(w.level({"footprint": FOOT, "front_at": (1.2, 0.4)})[:2], (20.0, "open nearest the front Portal"))

    def test_a_stated_front_rise_puts_the_place_that_far_under_the_outside_floor(self):
        w = World().room("1", 0, 0, 10.0)
        self.assertEqual(w.level({"footprint": FOOT, "front": "1", "rise": 4.6})[:2], (5.4, "front open"))

    def test_shut_all_round_the_far_end_of_the_front_rooms_face_up_or_down(self):
        w = World().room("1", 0, 0, 10.0, sides="CFFF", end=7.0).room("2", 1, 0, 12.0, sides="CFFF", end=2.0)
        self.assertEqual(w.level({"footprint": FOOT, "front": "1"})[:2], (17.0, "face of the front room"))
        w = World().room("1", 0, 0, 10.0, sides="CFFF", end=-6.0)
        self.assertEqual(w.level({"footprint": FOOT, "front": "1"})[:2], (4.0, "face of the front room"))

    def test_shut_faces_agreeing_give_their_median_and_apart_the_one_nearest_the_portal(self):
        w = World().room("1", 0, 0, 10.0, sides="CFFF", end=7.0).room("2", 1, 0, 12.0, sides="CFFF", end=6.0)
        self.assertEqual(w.level({"footprint": FOOT})[:2], (17.5, "faces agree"))
        w = World().room("1", 0, 0, 10.0, sides="CFFF", end=7.0).room("2", 1, 0, 12.0, sides="CFFF", end=-6.0)
        self.assertEqual(w.level({"footprint": FOOT, "front_at": (0.0, 0.4)})[:2], (17.0, "face nearest the front Portal"))

    def test_a_climb_side_is_shut(self):
        w = World().room("1", 0, 0, 10.0, sides="LFFF", end=5.0)
        self.assertEqual(w.level({"footprint": FOOT, "front": "1"})[:2], (15.0, "face of the front room"))

    def test_nothing_beside_gives_the_land_at_the_front_portal_and_a_front_room_away_decides_nothing(self):
        w = World().room("9", 5, 5, 3.0)
        self.assertEqual(w.level({"footprint": FOOT, "front": "9", "front_at": (0.5, 1.0)}, land=8.25)[:2], (8.25, "land at the front Portal"))

    def test_a_front_room_up_a_tree_has_no_ground_and_the_open_room_beside_gives_the_level(self):
        w = World().room("1", 0, 0, 5.0).room("2", 1, 0, 0.5)
        del w.rooms["1"], w.blocks["1"]
        self.assertEqual(w.level({"footprint": FOOT, "front": "1", "front_at": (0.5, 0.5)}, land=0.25)[:2], (0.5, "open agree"))
        del w.rooms["2"], w.blocks["2"]
        self.assertEqual(w.level({"footprint": FOOT, "front": "1", "front_at": (0.5, 0.5)}, land=0.25)[:2], (0.25, "land at the front Portal"))

    def test_a_space_that_is_its_front_room_stands_on_the_deck_of_a_front_up_a_tree(self):
        spec = {"s": {"by": "room", "display": "portal", "front": "1", "front_at": None}}
        fixed = {"1": {"floor": 9.25, "kind": "aloft"}}
        out, _settled, _report = fl.final({}, spec, {}, {}, {}, BOX, {}, None, None, lambda rooms: None, fixed)
        self.assertEqual(out["s"]["level"], 9.25)

    def test_a_footprint_no_rule_reaches_is_listed(self):
        w = World()
        level, _by, unlevelled = w.level({"footprint": FOOT})
        self.assertIsNone(level)
        self.assertEqual(unlevelled, {"s": "nothing beside, no front Portal"})

    def test_a_room_of_another_storey_is_not_beside(self):
        w = World().room("1", 0, 0, 10.0).room("2", 1, 0, 50.0)
        w.storeys["2"] = 1
        self.assertEqual(w.level({"footprint": FOOT, "front": "9"})[:2], (10.0, "open agree"))

    def test_a_space_by_its_front_room_and_a_miniature_keep_their_levels(self):
        w = World().room("1", 4, 4, 6.5)
        self.assertEqual(w.level({"by": "room", "front": "1", "footprint": []})[:2], (6.5, "room"))
        self.assertEqual(w.level({"footprint": FOOT}, miniatures={"s": 3.0})[:2], (3.0, "miniature"))

    def test_a_footprint_entered_off_a_deck_up_a_tree_is_at_the_deck_not_at_the_land_under_it(self):
        w = World().room("1", 0, 0, 1.0)
        spec = {"s": {"by": "cells", "display": "portal", "front": "9", "front_at": (0.0, 0.0), "footprint": FOOT}}
        for kind, level in (("aloft", 9.25), ("bridge", 1.0)):
            out, _by, _u = fl.levels(spec, w.rooms, w.blocks, BOX, w.storeys, {}, lambda r, s: 0.0, lambda e, n: 0.0, {"9": {"floor": 9.25, "kind": kind}})
            self.assertEqual(out["s"]["level"], level)

    def test_open_rooms_left_more_than_a_step_off_are_listed_with_their_letters(self):
        w = World().room("1", 0, 0, 10.0).room("2", 1, 0, 20.0).room("9", 5, 5, 18.0)
        spec = {"s": {"by": "cells", "display": "portal", "front": "9", "front_at": None, "footprint": FOOT}}
        out, by, _u = fl.levels(spec, w.rooms, w.blocks, BOX, w.storeys, {}, lambda r, s: 0.0, lambda e, n: 0.0)
        self.assertEqual(fl.left_off(spec, w.rooms, w.blocks, BOX, w.storeys, out, by), {"s": {"1": (-10.0, "F")}})

    def off(self, w, space, miniatures=None, lifts=None):
        spec = {"s": dict({"by": "cells", "display": "portal", "front": "", "front_at": None}, **space)}
        out, by, _u = fl.levels(spec, w.rooms, w.blocks, BOX, w.storeys, miniatures or {}, lambda r, s: w.ends.get(r, 0.0), lambda e, n: 0.0)
        return fl.left_off(spec, w.rooms, w.blocks, BOX, w.storeys, out, by, lifts)

    def test_a_room_off_the_level_is_listed_whatever_rule_gave_the_level(self):
        w = World().room("1", 0, 0, 10.0).room("2", 1, 0, 20.0).room("3", 2, 1, 20.0, sides="FFFC", end=0.0)
        self.assertEqual(self.off(w, {"footprint": FOOT, "front": "1"}), {"s": {"2": (10.0, "F")}})

    def test_a_room_beside_a_cell_another_room_stands_on_is_not_off_the_footprint(self):
        w = World().room("1", 0, 1, 10.0).room("2", 0, 0, 20.0).room("3", 1, 0, 20.0)
        self.assertEqual(self.off(w, {"footprint": FOOT, "front": "1"}), {"s": {"3": (10.0, "F")}})

    def test_no_miniature_realised_room_or_room_off_its_ground_is_listed(self):
        w = World().room("1", 0, 0, 10.0).room("2", 1, 0, 20.0)
        self.assertEqual(self.off(w, {"footprint": FOOT}, miniatures={"s": 10.0}), {})
        self.assertEqual(self.off(w, {"footprint": FOOT, "front": "1"}, lifts={"2": {"space": "x", "lift": 3.0}}), {})
        w.rooms["2"]["level"] = 20.0
        self.assertEqual(self.off(w, {"footprint": FOOT, "front": "1"}), {})

    def meets(self, w, space, miniatures=None, lifts=None):
        spec = {"s": dict({"by": "cells", "display": "portal", "front": "", "front_at": None}, **space)}
        out, by, _u = fl.levels(spec, w.rooms, w.blocks, BOX, w.storeys, miniatures or {}, lambda r, s: w.ends.get(r, 0.0), lambda e, n: 0.0)
        return fl.meets(spec, w.rooms, w.blocks, BOX, w.storeys, out, by, lifts).get("s")

    def test_a_room_meets_a_footprint_only_open_toward_it_and_within_a_step_of_its_level(self):
        w = World().room("1", 0, 0, 10.0).room("2", 1, 0, 20.0).room("3", 2, 1, 11.5).room("4", -1, 1, 10.5, sides="FCFF", end=0.0)
        w.room("5", 1, 2, 9.0, sides="FFLF", end=0.0)
        self.assertEqual(self.meets(w, {"footprint": FOOT, "front": "1"}), ["1", "3"])

    def test_a_realised_room_and_a_miniatures_footprint_meet_nothing(self):
        w = World().room("1", 0, 0, 10.0).room("2", 1, 0, 10.0)
        w.rooms["2"]["level"] = 10.0
        self.assertEqual(self.meets(w, {"footprint": FOOT, "front": "1"}), ["1"])
        self.assertEqual(self.meets(w, {"footprint": FOOT}, miniatures={"s": 10.0}), [])

    def test_a_room_off_its_ground_never_meets_a_footprint(self):
        w = World().room("1", 0, 0, 10.0).room("2", 1, 0, 10.0)
        self.assertEqual(self.meets(w, {"footprint": FOOT, "front": "1"}, lifts={"2": {"space": "x", "lift": 3.0}}), ["1"])
        self.assertEqual(self.meets(w, {"footprint": FOOT, "front": "1"}, lifts={"2": {"space": "x", "lift": 0.0}}), ["1", "2"])

    def test_every_rule_reads_the_letters_the_last_side_step_leaves(self):
        w = World().room("1", 0, 0, 10.0, end=7.0).room("2", 1, 0, 10.5)
        spec = {"s": {"by": "cells", "display": "portal", "front": "1", "front_at": None, "footprint": FOOT}}

        def shut_the_front(rooms):
            rooms["1"]["sides"] = "CFFF"
            return "closed"

        out, settled, report = fl.final(w.rooms, spec, {}, {}, w.blocks, BOX, w.storeys, lambda r, s: w.ends.get(r, 0.0),
                                        lambda e, n: 0.0, shut_the_front)
        self.assertEqual(settled, "closed")
        self.assertEqual(report["by"]["s"], "open agree")
        self.assertEqual(out["s"], {"level": 10.5, "meets": ["2"]})

    def test_a_front_room_the_last_side_step_shuts_all_round_takes_its_face(self):
        w = World().room("1", 0, 0, 10.0, end=7.0)
        spec = {"s": {"by": "cells", "display": "portal", "front": "1", "front_at": None, "footprint": FOOT}}

        def shut_the_front(rooms):
            rooms["1"]["sides"] = "CFFF"

        out, _settled, report = fl.final(w.rooms, spec, {}, {}, w.blocks, BOX, w.storeys, lambda r, s: w.ends.get(r, 0.0),
                                         lambda e, n: 0.0, shut_the_front)
        self.assertEqual(report["by"]["s"], "face of the front room")
        self.assertEqual(out["s"], {"level": 17.0, "meets": []})


if __name__ == "__main__":
    unittest.main()
