"""The hand's silent rooms (bake.json heights.silent, FEAT.122): a listed room takes its height from its neighbours and
pushes on none of them, in the first solve (room_heights()) and in the story's (story_listen()), on made-up strips.

    python3 -m unittest tests/test_silent_rooms.py
"""
# reads: world
import json
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))  # the project, for the package bake
sys.path.insert(0, os.path.dirname(__file__))
from bake import world_bake  # noqa: E402
from bake.land import story  # noqa: E402
from test_world_bake import river_map  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENTRY = {"id": "HQ.1", "rooms": ["306"], "reason": "a test", "author": "a test", "made": "2026-10-27", "undo": "Undo: drop this entry"}


class SilentRooms(unittest.TestCase):
    def settings(self, silent=()):
        with open(os.path.join(ROOT, "data/world/bake.json"), encoding="utf-8") as handle:
            settings = json.load(handle)["heights"]
        settings["silent"] = list(silent)
        return settings

    def loud(self):
        """The strip with the north bank's room at x 5 (306) on a spike of the heightmap 40 high."""
        rooms, prior_of, _ = river_map(lambda x: 30 - 0.5 * x)
        return rooms, prior_of, (lambda x, y: prior_of(x, y) + (40.0 if (x, y) == (5, 2) else 0.0))

    def test_a_silent_room_pushes_on_none_and_stands_with_its_neighbours(self):
        rooms, flat, spiked = self.loud()
        heard, _, _, _ = world_bake.room_heights(rooms, self.settings(), spiked, set(rooms))
        quiet, _, _, _ = world_bake.room_heights(rooms, self.settings([ENTRY]), flat, set(rooms))
        height, _, report, solve = world_bake.room_heights(rooms, self.settings([ENTRY]), spiked, set(rooms))
        # Heard, the spike lifts the rooms round it; silenced, every other room stands exactly as with no spike at all.
        self.assertGreater(heard["305"], quiet["305"] + 0.5)
        self.assertEqual({i: repr(height[i]) for i in rooms if i != "306"}, {i: repr(quiet[i]) for i in rooms if i != "306"})
        # The silent room itself still hears its spike, and stands within a walked step of every room round it.
        self.assertGreater(height["306"], quiet["306"])
        limit = self.settings()["step_max"]
        for j in ("305", "307", "206"):
            self.assertLessEqual(abs(height["306"] - height[j]), limit + 1e-6, j)
        self.assertEqual(solve["silent"], {"306": "HQ.1"})
        row = report["hand_silent"][0]
        self.assertEqual((row["id"], row["placed"][0]["room"], row["placed"][0]["height"]), ("HQ.1", "306", round(height["306"], 2)))

    def test_an_entry_without_its_undo_or_on_the_river_is_not_silenced(self):
        rooms, flat, _ = self.loud()
        plain, _, _, _ = world_bake.room_heights(rooms, self.settings(), flat, set(rooms))
        bare = dict(ENTRY, undo="")
        river = dict(ENTRY, id="HQ.2", rooms=["206", "999"])
        height, _, report, solve = world_bake.room_heights(rooms, self.settings([bare, river]), flat, set(rooms))
        self.assertEqual(report["hand_silent"][0]["skipped"], "no undo")
        self.assertEqual(report["hand_silent"][1]["not_silenced"],
                         {"206": "a room of the river's channel", "999": "not a room of the main body on level 0"})
        self.assertEqual(solve["silent"], {})
        self.assertEqual(height, plain)

    def test_the_story_moves_a_silent_room_with_its_neighbours_and_by_its_ups(self):
        # 1 - S - 2 in a row; the story's solve raised 1 and 2 by 3; S has a way up from 3 (need 4.6 over it).
        neighbours = {"9": [("1", 0.0, 1.0), ("2", 0.0, 1.0), ("3", 0.0, 0.25)]}
        before = {"1": 10.0, "2": 10.0, "3": 9.0}
        moved = {"1": 13.0, "2": 13.0, "3": 9.0}
        height = {"9": 10.0, **before}
        tale = {"land": {"1", "2", "3", "9"}, "needs": {}, "statement_edges": []}
        limits = [("1", "9", 2.4), ("2", "9", 2.4), ("3", "9", 2.4)]
        rows = story.story_listen({"9": "HQ.1"}, tale, height, neighbours, moved, before, limits, {}, set())
        # The springs carry it with 1 and 2 (weights 1, 1, 0.25: (3 + 3 + 0) / 2.25), the step to 3 holds it at 9 + 2.4.
        self.assertAlmostEqual(moved["9"], 11.4)
        self.assertEqual(rows, [{"room": "9", "was": 10.0, "now": 11.4, "short": False}])
        self.assertEqual((moved["1"], moved["2"], moved["3"]), (13.0, 13.0, 9.0), "nothing else moves")
        # A way up from 3 wins over the step's limit.
        tale["needs"] = {("9", "3"): {"need": 4.6}}
        moved = {"1": 13.0, "2": 13.0, "3": 9.0}
        story.story_listen({"9": "HQ.1"}, tale, height, neighbours, moved, before, limits, {}, set())
        self.assertAlmostEqual(moved["9"], 13.6)


if __name__ == "__main__":
    unittest.main()
