# runs: godot
# reads: world
"""space_dump.gd --all --overlay over a layer copy of a made-up three-room map: the unchanged layer completes and the layer with
one room moved by a hand line completes and --against names that room."""
import json
import os
import shutil
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

from bake.shared import paths  # noqa: E402
from tests.test_room_facts import write_map  # noqa: E402
from tools.python_test_timeout import run_godot  # noqa: E402

ROOMS = {
    1: ["101", "Road West", "Bree", "ROAD", (0, 0, 0), {"east": [2]}, {}, "A road."],
    2: ["102", "Road Middle", "Bree", "ROAD", (1, 0, 0), {"west": [1], "east": [3]}, {}, "A road."],
    3: ["103", "Road East", "Bree", "ROAD", (2, 0, 0), {"west": [2]}, {}, "A road."],
}


def layer_moving(room, at):
    return {"schema": 4, "world": "mume", "areas": {}, "regions": {}, "spaces": {}, "terrain": {},
            "rooms": {"mm:%d" % room: {"position": {"at": at, "origin": "hand", "evidence": "test"}}}}


class SpaceDumpOverlay(unittest.TestCase):
    def setUp(self):
        engine = paths.machine("GODOT_BIN") or shutil.which("godot") or shutil.which("godot4")
        if not engine or not os.path.isfile(engine):
            self.skipTest("no Godot binary configured")
        self.work = tempfile.mkdtemp(prefix="space_dump_overlay_")
        self.addCleanup(shutil.rmtree, self.work, True)

    def run_dump(self, map_path, arguments):
        command = [os.path.join(ROOT, "tools", "godot_slot.sh"), os.path.join(ROOT, "run.sh"), "--headless",
                   "--script", "tools/space_dump.gd", "--", "--map=" + map_path] + arguments
        return run_godot(command, cwd=ROOT, capture_output=True, text=True)

    def test_all_over_a_layer_copy_completes_and_against_names_the_moved_room(self):
        map_path = os.path.join(self.work, "map")
        write_map(map_path, ROOMS)
        unchanged, edited = (os.path.join(self.work, name) for name in ("layout_hand.json", "layout_hand_moved.json"))
        for path, at in ((unchanged, [1.0, 0.0, 0.0]), (edited, [1.0, 3.0, 0.0])):
            with open(path, "w", encoding="utf-8") as handle:
                json.dump(layer_moving(2, at), handle)
        before, after = (os.path.join(self.work, name) for name in ("before.json", "after.json"))
        first = self.run_dump(map_path, ["--all", "--overlay=" + unchanged, "--out=" + before])
        self.assertEqual(first.returncode, 0, first.stdout + first.stderr)
        compared = self.run_dump(map_path, ["--all", "--overlay=" + edited, "--out=" + after, "--against=" + before])
        said = compared.stdout + compared.stderr
        self.assertEqual(compared.returncode, 1, said)
        self.assertIn("rooms 2:", said)


if __name__ == "__main__":
    unittest.main()
