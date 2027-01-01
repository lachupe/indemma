import json
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import mesh, rooms, shell_members, space  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from bake.shared.cave_way_size import WAY_NARROW  # noqa: E402
from bake.side_pieces import side_pieces  # noqa: E402
from tests.test_cave_shell import place, room  # noqa: E402

PILOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "cave_shell_pilot.json")
WIDTH, HEIGHT = 8.0, 6.5


def passage(width=WIDTH):
    p = place([room(1, 10, 10, name="Within a Rocky Passage", chamber=False), room(2, 11, 10, chamber=False)])
    told = {"1": {"width": width, "height": HEIGHT}}
    space.passages_of(p.rooms, told)
    return p, told


class Passages(unittest.TestCase):
    def test_a_told_passage_sets_its_rooms_ways_and_ceiling_and_no_other(self):
        p, _told = passage()
        self.assertAlmostEqual(p.rooms["1"].way, WIDTH / 2)
        self.assertEqual(mesh.own_height(p, p.rooms["1"]), HEIGHT)
        self.assertAlmostEqual(p.rooms["2"].way, WAY_NARROW)
        self.assertEqual(p.rooms["2"].passage, 0.0)

    def test_its_hollow_is_no_wider_than_its_ways(self):
        p, _told = passage()
        f = StoreyField(p, 0)
        shape = f.shape(p.rooms["1"])
        self.assertLessEqual(shape[3] * 2, WIDTH + 0.1)
        self.assertGreater(shape[3] * 2, WIDTH - 1.5)

    def test_a_passage_needs_a_cave_room_with_rock_left_round_it(self):
        p, told = passage()
        p.rooms["1"].owner = "built"
        self.assertRaises(ValueError, space.passages_of, p.rooms, told)
        p, told = passage()
        self.assertRaises(ValueError, space.passages_of, p.rooms, {"1": {"width": 16.0, "height": HEIGHT}})

    def test_the_shells_record_carries_its_width_and_only_where_told(self):
        told = {"1": {"frame": "space:a", "way": 4.0, "passage": WIDTH}, "2": {"frame": "space:a", "way": 2.6}}
        self.assertEqual(shell_members.record(told, ["space:a"])["passages"], {"1": WIDTH})
        self.assertNotIn("passages", shell_members.record({"2": told["2"]}, ["space:a"]))

    def test_a_way_with_no_leaf_is_cut_as_wide_as_the_passage(self):
        cut = {"width": 4.0, "height": 4.4, "shape": "open", "depth": 1.2}
        row = {"drawer": "way_object", "leaf": {"kind": "none"}, "faces": {"a": {"room": "9"}, "b": {"room": "1"}}}
        self.assertEqual(side_pieces.passage_cut(row, cut, {"1": WIDTH}), dict(cut, width=WIDTH))
        self.assertEqual(side_pieces.passage_cut(row, cut, {"3": WIDTH}), cut)
        self.assertEqual(side_pieces.passage_cut(dict(row, leaf={"kind": "door"}), cut, {"1": WIDTH}), cut)
        self.assertIsNone(side_pieces.passage_cut(row, None, {"1": WIDTH}))

    def test_no_timber_stands_in_its_ways(self):
        p, _told = passage()
        face = {"room": "1", "dir": "south", "far": "9"}
        p.framed = [("9:north|1:south", {"drawer": "way_object", "frame": {"kind": "portal"}}, "b", face)]
        self.assertEqual(rooms.supports_of(p), {})
        p.rooms["1"].passage = 0.0
        self.assertEqual(rooms.supports_of(p), {"9:north|1:south": ("b", "1")})

    def test_every_told_passage_has_a_reason_and_a_size_a_cave_room_holds(self):
        with open(PILOT) as handle:
            pilot = json.load(handle)
        for rid, told in pilot["passages"].items():
            with self.subTest(room=rid):
                self.assertTrue(told["why"])
                self.assertGreater(told["width"], 2 * WAY_NARROW)
                self.assertGreater(told["height"], 2.0)
                self.assertNotIn(rid, pilot["finish"]["built"])


class OneWayOut(unittest.TestCase):
    def led(self, side="east", owner="built", far=(11, 10), leads="2"):
        rooms_ = {"1": room(1, 10, 10), "2": room(2, *far, owner=owner), "3": room(3, 10, 12, owner="built")}
        return rooms.led_across(rooms_, {"exits": [[side, [leads], {}]]}, rooms_["1"], side)

    def test_it_runs_into_the_built_room_that_lies_right_across(self):
        self.assertEqual(self.led(), "2")

    def test_it_names_the_cave_that_lies_right_across(self):
        self.assertEqual(self.led(owner="natural"), "2")

    def test_it_ends_blind_where_its_room_does_not_lie_right_across(self):
        self.assertIsNone(self.led(side="north"))
        self.assertIsNone(self.led(far=(12, 10)))
        self.assertIsNone(self.led(leads="9"))


if __name__ == "__main__":
    unittest.main()
