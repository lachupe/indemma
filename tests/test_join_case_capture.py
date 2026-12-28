"""The planes stage's join case (tools/planes_faces_stage.py join_args(), write_join_case(); knob MUME_BAKE_JOIN_CASE): what the join
is given has one definition, every argument of join_tiles() the stage gives is in the case, and a run that asks for no case writes
nothing. run_in() needs a baked world, so the two functions and the knob's reader are driven directly, on made-up values."""
import inspect
import os
import pickle
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

from bake.planes import planes_faces_stage as stage  # noqa: E402
from bake.planes import planes_join  # noqa: E402
from bake.shared import manifest, reads  # noqa: E402
from bake.shared.world_io import WorldFolder  # noqa: E402

KNOB = "MUME_BAKE_JOIN_CASE"
GIVEN_APART = ("pf", "sb", "world")


def made_up_args(keep=None):
    return stage.join_args({"7"}, {"7": "A ford"}, {"7": {"terrain": "shallow"}}, 3, [{"room": "7", "side": "n"}], {"specs": [], "waded": ["7"]},
                           [("7", "8")], "maps/none.xml", [{"rows": [1, 2]}], {"7": "hobbit"}, keep, spaces={"s": {"rooms": ["7"]}})


def held_world(root):
    path = os.path.join(root, "world")
    os.makedirs(os.path.join(path, "a_folder"))
    with open(os.path.join(path, "world.json"), "w") as handle:
        handle.write('{"box": 1}')
    with open(os.path.join(path, "going.bin"), "wb") as handle:
        handle.write(b"old")
    folder = WorldFolder(path, held=True)
    folder.write_bytes("water.json", b'{"reaches": []}')
    folder.write_bytes("world.json", b'{"box": 2}')
    folder.remove("going.bin")
    return folder


def files_under(path):
    return sorted(os.path.join(os.path.relpath(top, path), name) for top, _dirs, names in os.walk(path) for name in names) if os.path.exists(path) else []


class OneDefinition(unittest.TestCase):
    def test_the_stage_gives_every_argument_of_the_join_and_no_other(self):
        parameters = inspect.signature(planes_join.join_tiles).parameters
        self.assertEqual(set(made_up_args()), set(parameters) - set(GIVEN_APART))
        self.assertEqual(list(parameters)[:len(GIVEN_APART)], list(GIVEN_APART))

    def test_the_join_receives_the_values_the_stage_holds(self):
        store = object()
        with mock.patch.object(planes_join, "join_tiles", autospec=True) as join:
            planes_join.join_tiles("pf", "sb", "folder", **made_up_args({"store": store}))
        bound = inspect.signature(planes_join.join_tiles).bind(*join.call_args.args, **join.call_args.kwargs).arguments
        self.assertEqual(bound, {"pf": "pf", "sb": "sb", "world": "folder", "waded": {"7"}, "descs": {"7": "A ford"},
                                 "rooms_seen": {"7": {"terrain": "shallow"}}, "reaches_before": 3, "door_list": [{"room": "7", "side": "n"}],
                                 "inputs": {"specs": [], "waded": ["7"]}, "falls": [("7", "8")], "map_path": "maps/none.xml",
                                 "held_faces": [{"rows": [1, 2]}], "people": {"7": "hobbit"}, "levels": None, "spaces": {"s": {"rooms": ["7"]}}, "store": store})

    def test_no_keep_is_no_store(self):
        args = made_up_args()
        self.assertEqual([args[name] for name in stage.JOIN_RUN_ARGS], [None])


class TheKnob(unittest.TestCase):
    def test_it_is_a_run_knob(self):
        self.assertIn(KNOB, manifest.KNOBS)
        self.assertIn(KNOB, manifest.RUN_KNOBS)
        self.assertEqual(manifest.knobs({KNOB: "somewhere", "PF_STEPS": "0"}), {"PF_STEPS": "0"})

    def test_unset_no_case_is_asked(self):
        with mock.patch.dict(os.environ):
            os.environ.pop(KNOB, None)
            self.assertIsNone(stage.join_case_folder())
            os.environ[KNOB] = ""
            self.assertIsNone(stage.join_case_folder())

    def test_set_it_makes_the_new_folder(self):
        with tempfile.TemporaryDirectory() as root, mock.patch.dict(os.environ):
            os.environ[KNOB] = os.path.join(root, "new")
            self.assertEqual(stage.join_case_folder(), os.path.join(root, "new"))
            self.assertEqual(os.listdir(root), ["new"])

    def test_a_folder_that_stands_is_refused(self):
        with tempfile.TemporaryDirectory() as root, mock.patch.dict(os.environ):
            os.environ[KNOB] = root
            with self.assertRaises(ValueError):
                stage.join_case_folder()


def new_case(root):
    with mock.patch.dict(os.environ, {KNOB: os.path.join(root, "case")}):
        return stage.join_case_folder()


class TheCase(unittest.TestCase):
    def test_the_recording_reads_nothing_beside_the_held_folder(self):
        with tempfile.TemporaryDirectory() as root:
            folder = held_world(root)
            with reads.recording() as recorded:
                stage.write_join_case(new_case(root), folder, made_up_args())
            inside = os.path.join(root, "world")
            self.assertEqual([path for _kind, path in recorded.rows() if path.startswith(root) and path != inside and not path.startswith(inside + os.sep)], [])

    def test_the_case_holds_the_folder_as_the_join_finds_it_and_the_arguments(self):
        with tempfile.TemporaryDirectory() as root:
            folder, case = held_world(root), new_case(root)
            args = made_up_args({"store": object()})
            names = stage.write_join_case(case, folder, args)
            self.assertEqual(sorted(names), sorted(os.listdir(case)))
            self.assertEqual(sorted(os.listdir(case)), sorted(["world.json", "water.json", stage.JOIN_ARGS_FILE]))
            for name in ("world.json", "water.json"):
                with open(os.path.join(case, name), "rb") as handle:
                    self.assertEqual(handle.read(), folder.read_bytes(name))
            with open(os.path.join(case, stage.JOIN_ARGS_FILE), "rb") as handle:
                kept = pickle.load(handle)
            given = set(inspect.signature(planes_join.join_tiles).parameters) - set(GIVEN_APART) - set(stage.JOIN_RUN_ARGS)
            self.assertEqual(set(kept), given)
            self.assertEqual(kept, {name: args[name] for name in given})

    def test_the_folder_reads_the_same_after_the_case_is_written(self):
        with tempfile.TemporaryDirectory() as root:
            folder = held_world(root)
            before = {name: folder.read_bytes(name) for name in ("world.json", "water.json")}
            stage.write_join_case(new_case(root), folder, made_up_args())
            self.assertEqual({name: folder.read_bytes(name) for name in before}, before)
            self.assertFalse(folder.exists("going.bin"))
            folder.write_bytes("water.json", b"later")
            with open(os.path.join(root, "case", "water.json"), "rb") as handle:
                self.assertEqual(handle.read(), before["water.json"])

    def test_the_case_is_copies_not_links(self):
        with tempfile.TemporaryDirectory() as root:
            folder, case = held_world(root), new_case(root)
            stage.write_join_case(case, folder, made_up_args())
            for name in ("world.json", "water.json"):
                self.assertFalse(os.path.samefile(os.path.join(case, name), folder.path(name)))

    def test_no_case_asked_nothing_written(self):
        with tempfile.TemporaryDirectory() as root, mock.patch.dict(os.environ):
            os.environ.pop(KNOB, None)
            folder = held_world(root)
            before = files_under(root)
            self.assertIsNone(stage.join_case_folder())
            made_up_args()
            self.assertEqual(files_under(root), before)
            self.assertEqual(folder.read_bytes("world.json"), b'{"box": 2}')


if __name__ == "__main__":
    unittest.main()
