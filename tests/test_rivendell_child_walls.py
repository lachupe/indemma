from __future__ import annotations

import sys
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT)]

from bake.edges import kit_face  # noqa: E402
from bake.room_rules import wall_kits  # noqa: E402
from bake.room_rules.room_facts import wear  # noqa: E402
from tests.test_edges_doors import PAIR, world  # noqa: E402
from tests.test_edges_kits import OPEN_PAIR, face, side, stands  # noqa: E402
from tests.test_wall_wear import World  # noqa: E402


class RivendellChildWallsTest(unittest.TestCase):
    def test_hand_wall_kit_rivendell_kits_win_over_legacy_elven(self):
        w = World({"1": {"wall_kit": "rivendell_house"}, "2": {"wall_kit": "rivendell_wall"}}, terrains={"1": "INDOORS", "2": "CITY"})
        self.assertEqual(wear.of(w, "1", w.resolve("1"), "worked")["kit"], "rivendell_house")
        self.assertEqual(wear.of(w, "2", w.resolve("2"), "worked")["kit"], "rivendell_wall")

    def test_house_side_keeps_the_buildings_wood_inside_its_windowed_shell(self):
        patch = {"wall_kits_by_side": {"east": "rivendell_house"}, "materials": {"walls": "timber", "how": {"walls": "building"}}}
        w = World({"1": patch}, hand={"1": patch})
        worn = wear.of(w, "1", patch, "worked", side="east")
        room = face(kit=worn["kit"], look=worn["look"], roofed=True, **stands(hand=worn["hand"], walled=True))
        kit_face.note_own(room, w, "1", patch, "worked", worn, "east")
        edge = side(b="")
        kit_face.one_wall(edge, room, {})
        self.assertTrue(room["inner"])
        self.assertEqual(room["look"], "timber")
        self.assertTrue(wall_kits.path_of(edge["outside_kit"], "wall_detail").endswith("/house_parts/rivendell/bay-window.glb"))
        self.assertFalse(wear.of(w, "1", patch, "worked", side="west")["hand"])

    def test_blind_path_front_owns_the_gate_and_keeps_the_home_lining(self):
        patch = {"wall_kits_by_side": {"east": "rivendell_wall"}}
        w = World({"1": patch}, terrains={"1": "ROAD"}, skies={"1": "open"}, hand={"1": patch})
        worn = wear.of(w, "1", patch, "worked", side="east")
        path = face(kit=worn["kit"], look=worn["look"], cause="stone", **stands(hand=worn["hand"], walled=False))
        home = face(look="timber", roofed=True, **stands(walled=True, says=True))
        edge = side("opening", door={"named": "door"}, portal={"piece": "door"})
        with mock.patch.object(kit_face, "stated", side_effect=[path, home]):
            kit_face.annotate(world(OPEN_PAIR, PAIR), edge)
        self.assertEqual(edge["owned_by"]["room"], "1")
        self.assertEqual(edge["doorway"]["drawn"], "house_parts/rivendell/gate")
        self.assertGreater(edge["doorway"]["opening"]["width"], 0)
        self.assertFalse(wall_kits.windowed(edge["kit_a"]["face_kit"]))
        self.assertEqual(edge["kit_a"]["look"], "")
        self.assertTrue(edge["kit_b"]["inner"])
        self.assertEqual(edge["kit_b"]["face_kit"], wall_kits.table()["retired"]["looks"]["timber"][""])


if __name__ == "__main__":
    unittest.main()
