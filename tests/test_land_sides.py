import ast
import inspect
import json
import os
import subprocess
import sys
import tempfile
import unittest
from types import SimpleNamespace
from unittest import mock

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT, HERE]
import test_transform_edge_land as made  # noqa: E402

from bake import world_bake  # noqa: E402
from bake.land import side_ground  # noqa: E402
from bake.shared import beside as beside_step  # noqa: E402
from bake.shared import code_ran, pool_size  # noqa: E402
from bake.shared.store import ENV as STORE_ENV  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from bake.side_pieces import land_sides, side_land  # noqa: E402

GROUND = side_ground.ground_of({"1": 2.0, "2": 3.0}, {"1": "crown"}, set(), set(), {})
SIDES = {
    "1:east|2:west": {"entrance": {"at": [30.0, 0.0, 1.5], "state": "secret", "width": 4.0}, "secret": True, "pieces": [1, 2]},
    "2:east|3:west": {"frame": "plate", "pieces": [3]},
    "3:east|4:west": {"entrance": {"at": [90.0, 0.0, 1.5]}, "frame": "field", "secret": False},
    "4:east|5:west": {"reason": "kit_client"},
    "5:east|6:west": {"pieces": []},
}


def edges():
    return [{"key": key, "a": str(n), "b": str(n + 1), "dir_a": "east", "dir_b": "west", "kind": "opening", "cells": [[n, 0, 0], [n + 1, 0, 0]]}
            for n, key in enumerate(SIDES, 1)]


class Read(dict):
    def __init__(self, record, seen):
        super().__init__(record)
        self.seen = seen

    def get(self, name, default=None):
        self.seen.add(name)
        return super().get(name, default)

    def __getitem__(self, name):
        self.seen.add(name)
        return super().__getitem__(name)

    def __contains__(self, name):
        self.seen.add(name)
        return super().__contains__(name)


class Taken(unittest.TestCase):
    def test_a_side_the_land_takes_nothing_of_has_no_row(self):
        self.assertEqual(side_land.taken_of(SIDES), {
            "1:east|2:west": {"entrance": {"at": [30.0, 0.0, 1.5], "state": "secret"}, "secret": True},
            "2:east|3:west": {"frame": "plate"},
            "3:east|4:west": {"entrance": {"at": [90.0, 0.0, 1.5], "state": None}},
        })

    def test_the_walked_ways_are_the_same_by_the_plan_and_by_what_is_taken(self):
        self.assertEqual(side_land.walked_ways(edges(), SIDES, {}), side_land.walked_ways(edges(), side_land.taken_of(SIDES), {}))

    def test_the_walked_ways_read_no_other_field_of_a_side(self):
        seen, inner = set(), set()
        sides = {key: Read(dict(record, **({"entrance": Read(record["entrance"], inner)} if "entrance" in record else {})), seen) for key, record in SIDES.items()}
        side_land.walked_ways(edges(), sides, {})
        self.assertLessEqual(seen, {"secret", "frame", "entrance"})
        self.assertLessEqual(inner, {"at", "state"})
        self.assertIn("entrance", seen)


class Question(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.path, self.answer = os.path.join(folder.name, "pieces.sqlite"), os.path.join(folder.name, side_land.TAKEN)
        self.map = made.write_inputs(os.path.join(folder.name, "inputs"), made.rooms_map(), {}, {})[0]
        made.put_table(self.path, self.map, made.asked_table())
        self.store = Store(self.path)
        self.addCleanup(self.store.close)

    def ask(self):
        composed = []

        def planned(map_path, table, ground, overlays):
            composed.append((ground, {record["key"]: record.get("coarse") for record in table["edges"]}))
            return {"sides": SIDES}
        with mock.patch.dict(os.environ, {STORE_ENV: self.path}), mock.patch.object(land_sides.gem_fronts, "hand_fronts", return_value={}), \
                mock.patch.object(land_sides.side_compose, "planned", side_effect=planned), \
                mock.patch.object(land_sides.side_compose, "report_text", return_value="the plan\nits rows\nits sides"):
            land_sides.run(self.answer, self.map, say=made.QUIET)
        return composed

    def test_it_composes_on_the_stores_table_ground_and_marks_and_writes_what_the_land_takes(self):
        side_ground.put(self.store, GROUND, {"3:east|4:west": {"coarse": "ridge"}})
        ((ground, marks),) = self.ask()
        self.assertEqual(ground, GROUND)
        self.assertEqual({key: mark for key, mark in marks.items() if mark}, {"3:east|4:west": "ridge"})
        with open(self.answer, encoding="utf-8") as handle:
            self.assertEqual(json.load(handle), {"sides": side_land.taken_of(SIDES)})

    def test_without_the_lands_ground_there_is_no_answer(self):
        with self.assertRaises(LookupError):
            self.ask()
        self.assertFalse(os.path.exists(self.answer))


class BesideTheWriteStage(unittest.TestCase):
    """The question runs while the world's files are written; the planes stage starts its process on the whole answer or not at all."""

    def planes_stage(self, program):
        beside, said = beside_step.Beside(made.QUIET), []
        self.addCleanup(beside.stop)
        with tempfile.TemporaryDirectory() as out:
            answer = os.path.join(out, side_land.TAKEN)
            with mock.patch.object(pool_size, "fits", return_value=True):
                beside.start("land_sides", lambda **more: subprocess.Popen([sys.executable, "-c", program, answer], **more))
            args = SimpleNamespace(out=out, map="map", tile_pieces=True, planes_faces="all")
            ctx = SimpleNamespace(args=args, planes_dump="dump", rooms={}, spaces={}, spaces_source={}, solve={"flows": []}, _edges_table={"edges": []}, beside=beside)

            def planes(*_words):
                with open(answer, encoding="utf-8") as handle:
                    said.append(json.load(handle))
            with mock.patch("bake.planes.sites.write"), mock.patch("bake.rooms.room_floors.write"), mock.patch("bake.cave_shell.rooms.floor_rooms"), \
                    mock.patch("bake.planes.planes_faces_stage.in_a_process", planes), mock.patch("bake.planes.planes_guard.failures", return_value=""), \
                    mock.patch("bake.shared.ctx.fork_context", return_value=SimpleNamespace()), mock.patch.dict(os.environ, {"MUME_PLANES_IN_PROCESS": ""}), \
                    mock.patch.object(world_bake, "relist_rising", return_value=[]), mock.patch.object(world_bake, "land_spaces", return_value=()), \
                    mock.patch.object(world_bake, "log"):
                try:
                    world_bake.planes_stage(ctx)
                    self.assertFalse(os.path.exists(answer), "the answer leaves the folder after the planes")
                except RuntimeError as error:
                    return said, str(error)
        return said, ""

    def test_the_planes_wait_for_the_whole_answer(self):
        program = "import sys, time\nhandle = open(sys.argv[1], 'w')\nhandle.write('{')\nhandle.flush()\ntime.sleep(1)\nhandle.write('\"sides\": 1}')\n"
        self.assertEqual(self.planes_stage(program), ([{"sides": 1}], ""))

    def test_a_question_that_fails_stops_the_step_before_the_planes(self):
        said, why = self.planes_stage("raise SystemExit(2)")
        self.assertEqual(said, [])
        self.assertIn("land_sides, beside the step, failed", why)


class LandsCode(unittest.TestCase):
    PLAN = "bake/side_pieces/side_compose.py"

    def reached(self, function):
        code = function.__code__
        return {code_ran.name_of(path) for path in code_ran.close([code.co_filename], codes=[code])}

    def test_the_stage_the_land_stands_on_and_its_question_are_not_the_side_plans_code(self):
        self.assertIn(self.PLAN, self.reached(world_bake.plan_baseline_sides))
        for stage in (world_bake.fine_field_stage, world_bake.ask_land_sides, world_bake.write_stage, world_bake.planes_stage, world_bake.hand_over, world_bake.bake):
            self.assertNotIn(self.PLAN, self.reached(stage), stage.__name__)

    def test_only_the_release_asks(self):
        chosen = [node for node in ast.walk(ast.parse(inspect.getsource(world_bake.fine_field_stage))) if isinstance(node, ast.IfExp)
                  and isinstance(node.body, ast.Name) and node.body.id == "ask_land_sides"]
        self.assertEqual([ast.unparse(node.test) for node in chosen], ["args.tile_pieces"])

    def test_a_baseline_keeps_the_whole_plan_beside_what_the_land_takes(self):
        with tempfile.TemporaryDirectory() as out:
            def write_plan(map_path, table, ground, overlays, folder):
                with open(os.path.join(folder, "sides.json"), "w", encoding="utf-8") as handle:
                    json.dump({"sides": SIDES}, handle)
                return "the plan\nits rows\nits sides"
            ctx = SimpleNamespace(args=SimpleNamespace(out=out, map="map"), side_ground=GROUND)
            with mock.patch.object(world_bake.side_compose.pw, "read_edges", return_value={"edges": []}), mock.patch.object(world_bake, "log"), \
                    mock.patch.object(world_bake.side_compose, "write_plan", side_effect=write_plan):
                world_bake.plan_baseline_sides(ctx)
            self.assertEqual(sorted(os.listdir(out)), [side_land.TAKEN, "sides.json"])
            with open(os.path.join(out, side_land.TAKEN), encoding="utf-8") as handle:
                self.assertEqual(json.load(handle)["sides"], side_land.taken_of(SIDES))


if __name__ == "__main__":
    unittest.main()
