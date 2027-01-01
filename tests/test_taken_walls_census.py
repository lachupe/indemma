import unittest
from unittest import mock

import numpy as np

from bake.side_pieces.side_pieces_file import RECORD
from bake.tools import taken_walls_census as census
from bake.verification import checks

TILE = 64.0
ROOM = {"built": True}


def table(hall_west, hall="10", roofed=False):
    return {"frames": {"space:t": {"rooms": {"20": [-0.5, -0.5, 6.0, 1.0, 0, 0.0, 1.0, "kkkk"], hall: [hall_west - 0.5, 0.5, 1.0, 1.0, 0, 0.0, 1.0, "kkkk"]}}},
            "edges": [{"key": hall + ":south|", "a": hall, "dir_a": "south", "kind": "closed", "kit_a": dict(ROOM, roofed=roofed)}]}


def laid(roles, held=None):
    rec = np.zeros(96 // 4, RECORD)
    for i in range(len(rec)):
        x = -8.0 + 4.0 * i + 2.0
        tile = int(x // TILE)
        rec[i]["x"], rec[i]["y"] = int((x - tile * TILE) / TILE * 65535), int(8.0 / TILE * 65535)
        rec[i]["w"], rec[i]["h"], rec[i]["edge"] = 408, 415, 0
    cuts = [int(np.floor((-8.0 + 4.0 * i + 2.0) / TILE)) for i in range(len(rec))]
    tiles = [[t, 0, cuts.index(t), cuts.count(t), 0, 0] for t in sorted(set(cuts))]
    head = {"tile": TILE, "tiles": tiles, "frames": ["space:t"], "meshes": ["kit:x"], "roles": roles, "edges": ["20:north|"],
            "entrances": {"20:north|": [0.0, 4.0, "door"]}, "held": {"10:south|": "stretch", "99:south|": "stretch"} if held is None else held}
    return head, rec


class TakenWalls(unittest.TestCase):
    def test_a_hall_far_from_the_door_whose_wall_the_doors_line_laid_is_found(self):
        found = census.taken(table(0.0), *laid(["kit_wall"]))
        self.assertEqual(list(found), [("10:south|", "20:north|")])
        self.assertAlmostEqual(found[("10:south|", "20:north|")], 16.0, places=1)

    def test_a_hall_the_door_hangs_in_is_the_doors(self):
        self.assertEqual(census.taken(table(2.0), *laid(["kit_wall"])), {})

    def test_a_roofed_hall_of_a_higher_key_has_its_own_wall_and_an_open_yard_shares(self):
        self.assertEqual(list(census.taken(table(0.0, "99", True), *laid(["kit_wall"]))), [("99:south|", "20:north|")])
        self.assertEqual(census.taken(table(0.0, "99"), *laid(["kit_wall"])), {})

    def test_a_way_the_bake_gave_its_whole_line_takes_none(self):
        head, rec = laid(["kit_wall"])
        self.assertEqual(census.taken(table(0.0), dict(head, line_owners=["20:north|"]), rec), {})
        self.assertEqual(list(census.taken(table(0.0), dict(head, line_owners=["30:north|"]), rec)), [("10:south|", "20:north|")])

    def test_a_side_that_offered_no_whole_wall_lost_none(self):
        head, rec = laid(["kit_wall"])
        self.assertEqual(census.taken(table(0.0), dict(head, unoffered=["10:south|"]), rec), {})

    def test_a_side_held_for_another_drawer_lost_none(self):
        for why in ("model", "gem", "mouth", "bridge", "twin"):
            self.assertEqual(census.taken(table(0.0), *laid(["kit_wall"], {"10:south|": why})), {})

    def test_a_side_with_a_piece_of_its_own_or_no_kit_facts_lost_none(self):
        head, rec = laid(["kit_wall"])
        rec["edge"][-1] = 1
        self.assertEqual(census.taken(table(0.0), dict(head, edges=["20:north|", "10:south|"]), rec), {})
        plain = table(0.0)
        del plain["edges"][0]["kit_a"]
        self.assertEqual(census.taken(plain, *laid(["kit_wall"])), {})

    def test_the_release_check_names_a_taken_wall_and_a_silent_side(self):
        for held, count in (({}, 1), ({"10:south|": "stretch"}, 1), ({"10:south|": "gem"}, 0)):
            asked = []
            shipped = mock.Mock(edges=lambda: table(0.0), side_pieces=lambda held=held: laid(["kit_wall"], held))
            checks.verify_own_walls(shipped, lambda ok, _told, name, found, asked=asked: asked.append((bool(ok), name, found)))
            self.assertEqual(asked, [(not count, "own_walls", count)])

    def test_the_finish_and_posts_of_a_wall_take_no_stretch(self):
        self.assertEqual(census.taken(table(0.0), *laid(["kit_lining"])), {})
        self.assertEqual(census.taken(table(0.0), *laid(["kit_post"])), {})

    def test_a_closed_kit_side_with_no_piece_needs_a_stated_reason(self):
        self.assertEqual(census.unanswered(table(0.0), *laid(["kit_wall"], {})), ["10:south|"])
        self.assertEqual(census.unanswered(table(0.0), *laid(["kit_wall"], {"10:south|": "stretch"})), [])

    def test_a_side_between_two_storeys_needs_the_wall_of_each_of_its_faces(self):
        both = table(0.0)
        both["edges"][0].update(key="10:south|11:north", b="11", dir_b="north", kit_b=ROOM)
        head, rec = laid(["kit_wall"], {})
        rec["edge"][-2:] = 1, 2
        for keys, silent in ((["10:south|", "11:north|"], []), (["10:south|", "12:north|"], ["10:south|11:north"]), (["12:south|", "11:north|"], ["10:south|11:north"])):
            self.assertEqual(census.unanswered(both, dict(head, edges=["20:north|", *keys]), rec), silent)

    def test_a_copied_wall_left_out_for_the_room_across_needs_that_rooms_wall_over_the_whole_line(self):
        for wide, keys, silent in ((3.0, ["11:north|"], []), (3.0, ["12:north|"], ["10:south|11:north"]), (0.5, ["11:north|"], ["10:south|11:north"])):
            both = table(0.0)
            both["frames"]["space:t"]["rooms"]["11"] = [-0.5, -0.5, wide, 1.0, 0, 0.0, 1.0, "kkkk"]
            own = {"built": True, "family": "worked", "cause": "building"}
            both["edges"][0].update(key="10:south|11:north", b="11", dir_b="north", kit_a=dict(own, of="11"), kit_b=own)
            head, rec = laid(["kit_wall"], {})
            rec["edge"][-1] = 1
            with self.subTest(wide=wide, keys=keys):
                self.assertEqual(census.unanswered(both, dict(head, edges=["20:north|", *keys]), rec), silent)


if __name__ == "__main__":
    unittest.main()
