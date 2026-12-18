# tier: fast
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.planes import footprint_levels as fl  # noqa: E402
from bake.inputs.spaces import land_spaces as spaces_land  # noqa: E402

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
SOUTH = [(0, -1), (1, -1)]


class FootprintLevels(unittest.TestCase):
    def test_the_front_room_meeting_it_openly_gives_its_floor(self):
        w = World().room("1", 0, 0, 10.0).room("2", 1, 0, 11.5).room("3", 2, 1, 30.0)
        self.assertEqual(w.level({"footprint": FOOT, "front": "1"})[:2], (10.0, "front open"))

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

    def test_open_rooms_left_more_than_a_step_off_are_listed_with_their_letters(self):
        w = World().room("1", 0, 0, 10.0).room("2", 1, 0, 20.0).room("9", 5, 5, 18.0)
        spec = {"s": {"by": "cells", "display": "portal", "front": "9", "front_at": None, "footprint": FOOT}}
        out, by, _u = fl.levels(spec, w.rooms, w.blocks, BOX, w.storeys, {}, lambda r, s: 0.0, lambda e, n: 0.0)
        self.assertEqual(fl.left_off(spec, w.rooms, w.blocks, BOX, w.storeys, out, {"s": 1}), {"s": {"1": (-10.0, "F")}})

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

    def decided(self, w, spec, fine=None, held=None, box=BOX):
        out, by, unlevelled = fl.levels(spec, w.rooms, w.blocks, box, w.storeys, {}, lambda r, s: w.ends.get(r, 0.0), lambda e, n: 0.0)
        laid, on_the_land = ({sid: 1 for sid in out}, {}) if fine is None else fl.stamp(fine, box, spec, out, held)
        return out, by, unlevelled, laid, on_the_land, w.storeys

    def test_each_level_is_decided_once_and_no_later_letter_moves_it(self):
        w = World().room("1", 0, 0, 10.0, end=7.0).room("2", 1, 0, 10.5)
        spec = {"s": {"by": "cells", "display": "portal", "front": "1", "front_at": None, "footprint": FOOT}}
        decided = self.decided(w, spec)

        def shut_the_front(rooms):
            rooms["1"]["sides"] = "CFFF"
            return "closed"

        out, settled, report = fl.final(w.rooms, spec, {}, w.blocks, BOX, decided, shut_the_front)
        self.assertEqual(settled, "closed")
        self.assertEqual((report["by"]["s"], out["s"]["level"]), (decided[1]["s"], decided[0]["s"]["level"]))
        self.assertEqual(out["s"]["meets"], ["2"])

    def test_the_stamp_lays_the_level_under_the_footprint_and_leaves_the_held_land(self):
        import numpy as np
        box = BOX
        w = World().room("1", 0, -2, 10.0).room("2", 1, -2, 20.0).room("9", 5, 5, 18.0)
        spec = {"s": {"by": "cells", "display": "portal", "front": "9", "front_at": None, "footprint": SOUTH},
                "m": {"by": "cells", "display": "portal", "front": "", "front_at": None, "footprint": [(2, -1)]}}
        fine = np.full((24, 24), 17.0, np.float32)
        held = np.zeros(fine.shape, bool)
        held[8:16, 0:2] = True
        out, by, _u = fl.levels(spec, w.rooms, w.blocks, box, w.storeys, {"m": 3.0}, lambda r, s: 0.0, lambda e, n: 0.0)
        laid, on_the_land = fl.stamp(fine, box, spec, out, held)
        level = out["s"]["level"]
        self.assertTrue((fine[8:16, 2:16] == level).all())
        self.assertTrue((fine[held] == 17.0).all())
        self.assertTrue((fine[8:16, 16:24] == 17.0).all() and (fine[:8] == 17.0).all() and (fine[16:] == 17.0).all())
        self.assertEqual((by["m"], laid, on_the_land), ("miniature", {"s": 8 * 14}, {"m": 14.0}))

    def test_letters_closed_sides_measures_on_the_stamped_land_leave_no_footprint_off_for_its_level(self):
        import numpy as np
        from bake.side_plan import closed_sides
        box = {"west": 0, "east": 3, "south": 0, "north": 3}

        def room(x, y, floor):
            i0, j0 = x * 8, (box["north"] - y) * 8
            return {"floor": floor, "sides": "SSSS", "core": [i0 + 2, i0 + 6, j0 + 2, j0 + 6], "inset": [2, 2, 2, 2]}
        rooms = {"1": room(1, 2, 0.0), "2": room(3, 2, 10.0)}
        storeys = {"1": 0, "2": 0}
        spec = {"s": {"by": "cells", "display": "portal", "front": "1", "front_at": None, "footprint": [(2, 2)]}}
        fine = np.zeros((32, 32), np.float32)
        fine[:, 24:] = 10.0
        fine[8:16, 16:24] = 4.0
        decided = fl.decide(spec, rooms, {}, fine, None, box, storeys, fl.kept(fine.shape, box, rooms, []))
        blocks = closed_sides.blocks_of(rooms, box)
        self.assertEqual(fl.left_off(spec, rooms, blocks, box, storeys, decided[0], decided[3]), {"s": {"2": (10.0, "S")}})

        def measure_the_stamped_land(rows):
            closed_sides.apply(rows, fine, None, box, {}, set(), None, None, [])

        out, _settled, report = fl.final(rooms, spec, {}, blocks, box, decided, measure_the_stamped_land)
        self.assertEqual(report["left_off"], {})
        self.assertEqual(out["s"]["level"], decided[0]["s"]["level"])
        self.assertEqual(out["s"]["meets"], ["1"])

    def test_no_door_threshold_is_buried_by_the_stamp(self):
        import numpy as np
        from bake.edges import door_sites
        box = {"west": 0, "east": 9, "south": 0, "north": 9}
        rooms = {"r": {"floor": 14.0, "core": [20, 22, 36, 38], "inset": [0, 0, 0, 0]}}
        doors = door_sites.doors_of([{"space": "s", "room": "r", "side": "east", "display": "portal", "icon": "house", "cells": [[3, 4]]}],
                                    {"r": (2.0, 4.5, 1.0, 1.0)})
        spec = {"s": {"footprint": [(3, 4), (4, 4), (3, 5), (4, 5)]}}
        out = {"s": {"level": 17.0}}
        for held, buried in ((np.zeros((80, 80), bool), True), (fl.kept((80, 80), box, rooms, doors), False)):
            fine = np.full((80, 80), 14.0, np.float32)
            laid, _on_the_land = fl.stamp(fine, box, spec, out, held)
            self.assertGreater(laid["s"], 0)
            self.assertEqual(bool(door_sites.faults(fine, box, doors, rooms)), buried)

    def test_left_off_reads_every_laid_footprint(self):
        w = World().room("1", 0, 0, 10.0, end=0.0).room("2", 1, 0, 20.0)
        spec = {"s": {"by": "cells", "display": "portal", "front": "1", "front_at": None, "footprint": FOOT}}
        out, by, _u, laid, _o, _s = self.decided(w, spec)
        self.assertEqual(by["s"], "front open")
        self.assertEqual(fl.left_off(spec, w.rooms, w.blocks, BOX, w.storeys, out, laid), {"s": {"2": (10.0, "F")}})
        self.assertEqual(fl.left_off(spec, w.rooms, w.blocks, BOX, w.storeys, out, {}), {})

    def stamped(self, land, level=10.0):
        import numpy as np
        box = {"west": 0, "east": 2, "south": 0, "north": 2}
        spec = {"s": {"footprint": [(1, 1)]}}
        fine = np.full((24, 24), 10.0, np.float32)
        fine[8:16, 8:16] = land
        laid, on_the_land = fl.stamp(fine, box, spec, {"s": {"level": level}}, np.zeros(fine.shape, bool))
        return fine[8:16, 8:16], laid, on_the_land

    def test_a_roofed_cave_footprint_is_never_stamped(self):
        import numpy as np
        hill = np.full((8, 8), 11.0, np.float32)
        hill[2:6, 2:6] = 10.0 + fl.SEAT_LIMIT + 3.0
        under, laid, on_the_land = self.stamped(hill)
        self.assertEqual((laid, list(on_the_land)), ({}, ["s"]))
        self.assertTrue((under == hill).all())

    def test_a_footprint_more_than_seat_limit_off_the_land_keeps_the_land(self):
        for land in (10.0 + fl.SEAT_LIMIT + 0.5, 10.0 - fl.SEAT_LIMIT - 0.5):
            under, laid, on_the_land = self.stamped(land)
            self.assertEqual((laid, on_the_land), ({}, {"s": round(land - 10.0, 2)}))
            self.assertTrue((under == land).all())

    def test_a_seated_footprint_is_laid_and_left_off_stays_empty_for_it(self):
        import numpy as np
        from bake.side_plan import closed_sides
        box = {"west": 0, "east": 3, "south": 0, "north": 3}
        rooms = {"1": {"floor": 10.0, "sides": "SSSS", "core": [10, 14, 10, 14], "inset": [2, 2, 2, 2]}}
        spec = {"s": {"by": "cells", "display": "portal", "front": "1", "front_at": None, "footprint": [(2, 2)]}}
        fine = np.full((32, 32), 10.0, np.float32)
        fine[8:16, 16:24] = 10.0 + fl.SEAT_LIMIT - 0.5
        decided = fl.decide(spec, rooms, {}, fine, None, box, {"1": 0}, fl.kept(fine.shape, box, rooms, []))
        self.assertEqual(decided[1]["s"], "front open")
        self.assertEqual((decided[3], decided[4]), ({"s": 64}, {}))
        self.assertTrue((fine[8:16, 16:24] == 10.0).all())
        blocks = closed_sides.blocks_of(rooms, box)
        _out, _settled, report = fl.final(rooms, spec, {}, blocks, box, decided, lambda rows: None)
        self.assertEqual(report["left_off"], {})

    def test_a_miniatures_footprint_is_laid_at_its_fronts_floor_where_seated_and_keeps_the_land_where_not(self):
        import numpy as np
        box = {"west": 0, "east": 3, "south": 0, "north": 3}
        rooms = {"1": {"floor": 10.0, "level": 10.0, "sides": "SSSS", "core": [10, 14, 10, 14], "inset": [2, 2, 2, 2]}}
        spec = {"s": {"by": "room", "display": "miniature", "front": "1", "front_at": None, "footprint": [(2, 2)]}}
        for land, seated in ((10.0 + fl.SEAT_LIMIT - 0.5, True), (10.0 + fl.SEAT_LIMIT + 0.5, False)):
            fine = np.full((32, 32), 10.0, np.float32)
            fine[8:16, 16:24] = land
            out, by, _u, laid, on_the_land, _s = fl.decide(spec, rooms, {"s": rooms["1"]["floor"]}, fine, None, box, {"1": 0},
                                                           fl.kept(fine.shape, box, rooms, []))
            self.assertEqual((by["s"], out["s"]["level"]), ("miniature", 10.0))
            self.assertEqual((laid, on_the_land), ({"s": 64}, {}) if seated else ({}, {"s": round(land - 10.0, 2)}))
            self.assertTrue((fine[8:16, 16:24] == (10.0 if seated else land)).all())


    def test_the_stamp_never_lays_over_a_held_gems_bed(self):
        import numpy as np
        from bake.sockets import socket_fit
        box = {"west": 0, "east": 3, "south": 0, "north": 3}
        rooms = {"1": {"floor": 10.0, "sides": "SSSS", "core": [10, 14, 10, 14], "inset": [2, 2, 2, 2]}}
        spec = {"s": {"by": "cells", "display": "portal", "front": "1", "front_at": None, "footprint": [(2, 2)]}}
        gem = {"id": "gem.g", "laid": True, "drawn": True, "rooms": {"5": "away"}, "centre": [2.0, 2.0], "half": [3.0, 3.0],
               "turn": 0.0, "level": 10.0 + fl.SEAT_LIMIT - 0.5}
        for sockets, kept in (([], False), ([gem], True)):
            fine = np.full((32, 32), 10.0, np.float32)
            fine[8:16, 16:24] = gem["level"]
            bed = socket_fit.bed_mask([gem], fine.shape, box["west"], box["north"], fl.FINE)
            self.assertTrue((bed & (fine == gem["level"])).any())
            _out, _by, _u, laid, _o, _s = fl.decide(spec, rooms, {}, fine, None, box, {"1": 0},
                                                    fl.kept(fine.shape, box, rooms, [], sockets))
            self.assertGreater(laid["s"], 0)
            self.assertEqual(bool((fine[bed] == gem["level"]).all()), kept)

    def test_a_land_space_keeps_its_level_and_is_never_stamped(self):
        import numpy as np
        box = {"west": 0, "east": 3, "south": 0, "north": 3}
        rooms = {"1": {"floor": 10.0, "sides": "SSSS", "core": [10, 14, 10, 14], "inset": [2, 2, 2, 2]}}
        spec = {"s": {"by": "room", "display": "miniature", "front": "1", "front_at": None, "footprint": [(2, 2)]}}
        land = 10.0 + fl.SEAT_LIMIT - 0.5
        for spaces, laid_ in (((), {"s": 64}), (("s",), {})):
            fine = np.full((32, 32), 10.0, np.float32)
            fine[8:16, 16:24] = land
            out, _by, _u, laid, on_the_land, _s = fl.decide(spec, rooms, {"s": 10.0}, fine, None, box, {"1": 0},
                                                            fl.kept(fine.shape, box, rooms, []), spaces)
            self.assertEqual((out["s"]["level"], laid, on_the_land), (10.0, laid_, {}))
            self.assertTrue((fine[8:16, 16:24] == (10.0 if laid_ else land)).all())
        self.assertEqual(spaces_land({"land_rooms": {"7": {"space": "s", "lift": 0.0}}}), {"s"})

if __name__ == "__main__":
    unittest.main()
