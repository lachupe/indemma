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


WALL = {"kind": "stone", "opening": False, "door": False, "mouth": False}


def side(entry=None, **told):
    return {**WALL, "segmented": False, "entry": entry or {}, **told}


def part(rooms, **told):
    return {**WALL, "rooms": rooms, "way": False, "open": False, "entry": {}, **told}


def long_side(*parts, **told):
    return {"segmented": True, "pieces": list(parts), "summary": parts[0], "opened": any(p["opening"] for p in parts), "with_door": any(p["door"] for p in parts), **told}


def edge(secret_a, secret_b, hidden=None, **more):
    runs = {"*": {"hidden": {**WALL, **(hidden or {})}}}
    return {"a": "1", "b": "2", "dir_a": "east", "dir_b": "west", "exit_a": True, "exit_b": True,
            "discovery": {"secret_a": secret_a, "secret_b": secret_b}, "runs_a": runs, "runs_b": runs, **more}


def seen_from(room):
    return {"a": room, "b": "1", "dir_a": "west", "dir_b": "north", "exit_a": True, "exit_b": True}


def facts(first=None, second=None, other=None):
    sides = [other or side(), first or side(), second or side()]
    return {"columns": {"ids": [1, 2], "side_at": [0, 0, 1, 0, 2, 0, 0, 0], "sides": sides}}


class Secrets(unittest.TestCase):
    def faults(self, way, *more, **made):
        return world_rules.wall_facts_secret_faults([way, *more], facts(**made))

    def test_a_shut_wall_tells_nothing(self):
        self.assertEqual(self.faults(edge(True, True)), [])

    def test_a_way_hidden_from_both_rooms_stands_shut(self):
        self.assertEqual(self.faults(edge(True, True), first=side(opening=True)), ["1:east"])
        self.assertEqual(self.faults(edge(True, True), second=side(door=True)), ["2:west"])
        self.assertEqual(self.faults(edge(True, True), second=side(mouth=True)), ["2:west"])

    def test_a_wall_that_is_gone_tells_the_way(self):
        gone = side(kind="none")
        self.assertEqual(self.faults(edge(True, True), first=gone), ["1:east"])
        self.assertEqual(self.faults(edge(True, True, {"kind": "none"}), first=gone), [])
        self.assertEqual(self.faults(edge(True, True), first=gone, other=gone), [])
        self.assertEqual(self.faults(edge(True, True, portal={"look": "model"}), first=gone), [])

    def test_a_hidden_face_names_no_exit(self):
        self.assertEqual(self.faults(edge(True, False), first=side(entry={"door_name": "slab"})), ["1:east"])
        self.assertEqual(self.faults(edge(True, False), second=side(entry={"door_name": "slab"})), [])
        self.assertEqual(self.faults(edge(True, False), first=long_side(part(["2"], way=True))), ["1:east"])

    def test_a_doorway_seen_from_the_other_room_may_be_cut(self):
        self.assertEqual(self.faults(edge(True, False), first=side(opening=True, door=True)), [])

    def test_the_edge_s_own_answer_for_the_unfound_way_holds(self):
        self.assertEqual(self.faults(edge(True, True, {"opening": True}), first=side(opening=True)), [])
        self.assertEqual(self.faults(edge(True, True, {"opening": True}), first=side(opening=True, door=True)), ["1:east"])

    def test_every_part_of_a_long_side_is_judged(self):
        self.assertEqual(self.faults(edge(True, True), first=long_side(part(["2"]), part([]))), [])
        for told in ({"opening": True}, {"door": True}, {"mouth": True}, {"open": True}, {"kind": "none"}, {"boundary": {"opening": True}}):
            self.assertEqual(self.faults(edge(True, True), first=long_side(part(["2"], **told), part([]))), ["1:east"], told)
            self.assertEqual(self.faults(edge(True, True), first=long_side(part(["2"]), part([], **told))), ["1:east"], told)

    def test_a_part_open_to_a_room_that_shows_its_way_here_tells_nothing(self):
        first = long_side(part(["2"]), part(["9"], opening=True, open=True))
        self.assertEqual(self.faults(edge(True, True), first=first), ["1:east"])
        self.assertEqual(self.faults(edge(True, True), seen_from("9"), first=first), [])

    def test_a_long_side_s_summary_is_that_of_its_parts(self):
        parts = [part(["2"]), part([])]
        for told in ({"opened": True}, {"with_door": True}, {"summary": part(["2"], opening=True)}):
            self.assertEqual(self.faults(edge(True, True), first=long_side(*parts, **told)), ["1:east"], told)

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
