import os
import struct
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import recipe  # noqa: E402
from bake.shared import godot_read  # noqa: E402
from bake.verification import checks, world_rules  # noqa: E402
from bake.wall_facts import produce  # noqa: E402


def side(opening=False, door=False, entry=None):
    return {"segmented": False, "opening": opening, "door": door, "entry": entry or {}}


def long_side(rooms, **told):
    part = dict(side(**told), rooms=rooms)
    return {"segmented": True, "pieces": [part, dict(side(opening=True, door=True), rooms=["9"])]}


def edge(secret_a, secret_b, hidden=None):
    runs = {"*": {"hidden": hidden or {"opening": False, "door": False}}}
    return {"a": "1", "b": "2", "dir_a": "east", "dir_b": "west", "discovery": {"secret_a": secret_a, "secret_b": secret_b}, "runs_a": runs, "runs_b": runs}


def facts(first=None, second=None):
    sides = [side(), first or side(), second or side()]
    return {"columns": {"ids": [1, 2], "side_at": [0, 0, 1, 0, 2, 0, 0, 0], "sides": sides}}


class Secrets(unittest.TestCase):
    def faults(self, way, **made):
        return world_rules.wall_facts_secret_faults([way], facts(**made))

    def test_a_shut_wall_tells_nothing(self):
        self.assertEqual(self.faults(edge(True, True)), [])

    def test_a_way_hidden_from_both_rooms_stands_shut(self):
        self.assertEqual(self.faults(edge(True, True), first=side(opening=True)), ["1:east"])
        self.assertEqual(self.faults(edge(True, True), second=side(door=True)), ["2:west"])

    def test_a_hidden_face_names_no_exit(self):
        self.assertEqual(self.faults(edge(True, False), first=side(entry={"door_name": "slab"})), ["1:east"])
        self.assertEqual(self.faults(edge(True, False), second=side(entry={"door_name": "slab"})), [])

    def test_a_doorway_seen_from_the_other_room_may_be_cut(self):
        self.assertEqual(self.faults(edge(True, False), first=side(opening=True, door=True)), [])

    def test_the_edge_s_own_answer_for_the_unfound_way_holds(self):
        self.assertEqual(self.faults(edge(True, True, {"opening": True, "door": False}), first=side(opening=True)), [])
        self.assertEqual(self.faults(edge(True, True, {"opening": True, "door": False}), first=side(opening=True, door=True)), ["1:east"])

    def test_a_long_side_is_judged_where_the_way_s_room_stands(self):
        self.assertEqual(self.faults(edge(True, True), first=long_side(["2"])), [])
        self.assertEqual(self.faults(edge(True, True), first=long_side(["2"], opening=True)), ["1:east"])

    def test_an_undrawn_room_is_left_out(self):
        made = facts(first=side(opening=True))
        made["columns"]["side_at"][:4] = [-1] * 4
        self.assertEqual(world_rules.wall_facts_secret_faults([edge(True, True)], made), [])

    def test_the_release_is_judged_by_it(self):
        self.assertIn("wall_facts", checks.STAGES[checks.RELEASE].checks)
        self.assertIn(("8r", produce.OUT), recipe.RELEASE_FILES)


class Step(unittest.TestCase):
    def test_godot_reads_the_step_s_own_input(self):
        ran = {}

        def call(command, env=None, stdout=None, **_more):
            ran.update(command=command, env=env)
            stdout.write("wall facts: 2 rooms\nsome engine line\n")
            stdout.flush()
            with open(command[-1].partition("=")[2], "wb") as handle:
                handle.write(b"x")
            return 0

        with self.folders() as (world, out), mock.patch.object(produce.subprocess, "call", call), \
                mock.patch.object(produce.keyed_table, "godot_parts", lambda *_a: []), mock.patch.object(produce.keyed_table, "hand") as handed:
            said = []
            produce.run(world, "data/map", out, said.append)
        self.assertEqual(ran["env"]["MUME_WORLD_FINE"], os.path.realpath(world))
        self.assertIn("--headless", ran["command"])
        self.assertEqual(said, ["wall facts: 2 rooms"])
        handed.assert_called_once()

    def test_a_red_godot_stops_the_step(self):
        with self.folders() as (world, out), mock.patch.object(produce.subprocess, "call", lambda *_a, stdout=None, **_m: stdout.write("room 7 asks more\n") and 1), \
                self.assertRaisesRegex(SystemExit, "room 7 asks more"):
            produce.run(world, "data/map", out)

    def test_no_file_stops_the_step(self):
        with self.folders() as (world, out), mock.patch.object(produce.subprocess, "call", lambda *_a, **_m: 0), self.assertRaises(SystemExit):
            produce.run(world, "data/map", out)

    def folders(self):
        import contextlib
        import tempfile

        @contextlib.contextmanager
        def made():
            with tempfile.TemporaryDirectory() as folder:
                world, out = os.path.join(folder, "in"), os.path.join(folder, "out")
                os.makedirs(world)
                os.makedirs(out)
                yield world, out
        return made()


class Vectors(unittest.TestCase):
    def test_packed_vectors_are_read(self):
        self.assertEqual(godot_read.decode(struct.pack("<II", 36, 2) + struct.pack("<6f", 1, 2, 3, 4, 5, 6)), [[1, 2, 3], [4, 5, 6]])
        self.assertEqual(godot_read.decode(struct.pack("<II", 35, 1) + struct.pack("<2f", 1, 2)), [[1, 2]])


if __name__ == "__main__":
    unittest.main()
