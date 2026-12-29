from pathlib import Path
from unittest import TestCase, mock

from bake.edges import kit_face, step
from bake.room_rules import wall_kits
from bake.room_rules.room_facts import wear
from bake.side_pieces import side_kits as sk

FRAME = "space:the-dwarven-halls-of-the-blue-mountains"
ROOT = Path(__file__).resolve().parents[1]
FOLDER = "house_parts/dwarven/"
FACES = (("worked", "dwarven", "dwarven_hall"), ("worked", "dwarven_ruined", "dwarven_hall_ruined"),
         ("natural", "dwarven_cut", "dwarven_hewn"), ("natural", "", "dwarven_cavern"))


class DwarvenHalls(TestCase):
    def test_frame_keeps_hands_and_other_places_separate(self):
        world = mock.Mock()
        world.layout.frame_of.return_value = FRAME
        for family, old, new in FACES:
            with mock.patch.object(wear, "in_group", return_value={"kit": old, "hand": bool(old), "look": ""}):
                self.assertEqual(wear.of(world, "1", {}, family)["kit"], new)
            self.assertFalse(wear.local_face("space:moria", family, old))
        self.assertFalse(wear.local_face(FRAME, "worked", "elven"))
        with mock.patch.object(wear, "own", return_value={"kit": "dwarven", "look": "timber"}):
            self.assertEqual(wear.of(world, "1", {"wall_kits_by_side": {"east": "dwarven"}}, "worked", side="east")["look"], "timber")

    def test_both_faces_and_joins_have_their_own_stone(self):
        with mock.patch.dict(sk.TABLE, step.kit_table()):
            for family, _, kit in FACES:
                face = {"family": family, "kit": kit, "look": ("", -1, "")}
                for slot in (sk.WALL, sk.HALF, sk.DETAIL):
                    for i in range(12):
                        file = sk.file_of(slot, face, "hall", "a", i)
                        self.assertTrue(file.startswith(FOLDER), file)
                        self.assertGreater(sk.bounds(file)[1], 3.9)
                for key in (("corner", "spur") if family == "natural" else ("corner",)):
                    file = wall_kits.kit_file(sk.TABLE[kit]["files"][key])
                    self.assertTrue(file.startswith(FOLDER), file)
                    self.assertTrue((ROOT / "assets" / (file + ".glb")).is_file(), file)
                for piece in (("gate", "gate_rock") if family == "natural" else ("gate", "gate_hewn")):
                    gate = kit_face.way_piece({"side_kit": kit, "kit_a": face, "kit_b": {}}, family, piece)
                    self.assertTrue(gate["file"].startswith(FOLDER), gate)
                    self.assertEqual(gate["piece"], piece)
