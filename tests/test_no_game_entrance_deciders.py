"""The game decides no entrance look the bake can (FEAT.217; follow-up 2026-11-10). The dark keep (a dark tower on a wide footprint) and a
cave's door (MUME's DOOR on the cave's way in, not hidden) are decided by the bake (DoorLook.entrance_model_of(), facts from EdgeWays) and
reach the game as the edge's portal `entrance_model`. No src/runtime file may name their old deciders again.

    python3 -m unittest tests.test_no_game_entrance_deciders
"""
import glob
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FORBIDDEN = re.compile(r"(?<![A-Za-z0-9_])(dark_keep\(|cave_door\(|cave_door_exit\(|DARK_KEEP_LEAST|LOOK_ICONS)")


class NoGameEntranceDeciders(unittest.TestCase):
    def test_runtime_names_no_entrance_decider(self):
        found = []
        for path in glob.glob(os.path.join(ROOT, "src", "runtime", "**", "*.gd"), recursive=True):
            with open(path, encoding="utf-8") as handle:
                for number, line in enumerate(handle, 1):
                    if FORBIDDEN.search(line):
                        found.append("%s:%d: %s" % (os.path.relpath(path, ROOT), number, line.strip()))
        self.assertEqual(found, [], "the bake decides the dark keep and the cave's door; read the portal's entrance_model")


if __name__ == "__main__":
    unittest.main()
