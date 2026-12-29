#!/usr/bin/env python3
# tier: fast
# guards: data/cave_shell_pilot.json src/runtime/rooms/map_room_view.gd
import json
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class CaveRockTop(unittest.TestCase):
    def test_the_client_cuts_the_panel_at_the_baked_top(self):
        with open(os.path.join(ROOT, "data/cave_shell_pilot.json"), encoding="utf-8") as handle:
            top = json.load(handle)["top"]
        with open(os.path.join(ROOT, "src/runtime/rooms/map_room_view.gd"), encoding="utf-8") as handle:
            found = re.findall(r"^const SHELL_ROCK_TOP: float = ([0-9.]+)$", handle.read(), re.M)
        self.assertEqual([float(value) for value in found], [float(top)])


if __name__ == "__main__":
    unittest.main()
