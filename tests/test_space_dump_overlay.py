# runs: godot
# reads: world
"""space_dump.gd --all --overlay over fixed copies of layout_hand.json compares two fixture bakes over the committed data/world
and --against names the room a hand line moved."""
import json
import os
import shutil
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]

from bake.shared import paths  # noqa: E402
from tests import scratch_tree  # noqa: E402
from tools.python_test_timeout import run_godot  # noqa: E402

MAP = os.path.join(ROOT, "data", "map")
HAND = os.path.join(ROOT, "data", "overlays", "layout_hand.json")
COPIES = os.path.join(scratch_tree.SCRATCH, "space_dump_overlay")


class SpaceDumpOverlay(unittest.TestCase):
    def godot(self):
        engine = paths.machine("GODOT_BIN") or shutil.which("godot") or shutil.which("godot4")
        if not engine or not os.path.isfile(engine):
            self.skipTest("no Godot binary configured")
        if not os.path.isdir(MAP):
            self.skipTest("no map at %s" % MAP)

    def run_dump(self, arguments):
        command = [os.path.join(ROOT, "tools", "godot_slot.sh"), os.path.join(ROOT, "run.sh"), "--headless",
                   "--script", "tools/space_dump.gd", "--", "--map=" + MAP] + arguments
        return run_godot(command, cwd=ROOT, capture_output=True, text=True)

    def test_all_over_a_layer_copy_completes_and_against_names_the_moved_room(self):
        self.godot()
        with open(HAND, encoding="utf-8") as handle:
            layer = json.load(handle)
        key, at = next((key, entry["position"]["at"]) for key, entry in sorted(layer.get("rooms", {}).items())
                       if key.startswith("mm:") and isinstance(entry.get("position"), dict)
                       and isinstance(entry["position"].get("at"), list) and len(entry["position"]["at"]) >= 2)
        room_id = key.split(":", 1)[1]
        os.makedirs(COPIES, exist_ok=True)
        unchanged = os.path.join(COPIES, "layout_hand.json")
        edited = os.path.join(COPIES, "layout_hand_moved.json")
        with open(unchanged, "w", encoding="utf-8") as handle:
            json.dump(layer, handle)
        at[0] = float(at[0]) + 1.0
        with open(edited, "w", encoding="utf-8") as handle:
            json.dump(layer, handle)
        before, after = (os.path.join(COPIES, name) for name in ("before.json", "after.json"))
        first = self.run_dump(["--all", "--overlay=" + unchanged, "--out=" + before])
        self.assertEqual(first.returncode, 0, first.stdout + first.stderr)
        compared = self.run_dump(["--all", "--overlay=" + edited, "--out=" + after, "--against=" + before])
        said = compared.stdout + compared.stderr
        self.assertEqual(compared.returncode, 1, said)
        self.assertIn("rooms %s:" % room_id, said)


if __name__ == "__main__":
    unittest.main()
