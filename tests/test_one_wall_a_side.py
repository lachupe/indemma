import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.side_pieces import side_one_wall as one_wall  # noqa: E402
from bake.room_rules import wall_kits  # noqa: E402
from bake.side_pieces.ruined_kits import RUINED_KITS  # noqa: E402


def mesh(file, mirrored=False):
    return "kit:" + file + (":m" if mirrored else "")


def kit_piece(kit, piece="wall"):
    return mesh(wall_kits.kit_file(wall_kits.kits()[kit]["files"][piece]))


def pack_piece(family):
    return mesh("%s/template-wall" % wall_kits.packs()[family])


def face(kit="", look=""):
    return {"kit": kit, "look": ["", -1.0, look, [1.0, 1.0, 1.0]]}


def two_bases():
    by_base = {}
    for kit, row in wall_kits.kits().items():
        by_base.setdefault(str(row["base"]), kit)
    return by_base


class TheKitPiecesOfOneSide(unittest.TestCase):
    def test_every_kit_alone_is_one_wall(self):
        for kit, row in wall_kits.kits().items():
            pieces = [mesh(wall_kits.kit_file(own)) for own in row["files"].values()]
            self.assertEqual(one_wall.mixed(pieces), "", kit)

    def test_a_kit_and_the_variants_the_table_gives_it_are_one_wall(self):
        table = wall_kits.table()
        pairs = list(table["roofed"].items()) + list(RUINED_KITS.items())
        pairs += [(kit, row[name]) for kit, row in table["kits"].items() for name in ("beside_roof", "outside") if row.get(name)]
        pairs = [pair for pair in pairs if all(wall_kits.has_piece(kit, "wall") for kit in pair)]
        for one, other in pairs:
            self.assertEqual(one_wall.mixed([kit_piece(one), kit_piece(other)]), "", (one, other))

    def test_two_kits_of_two_lines_are_two_walls(self):
        lines = {}
        for kit in (name for name in wall_kits.kits() if wall_kits.has_piece(name, "wall")):
            lines.setdefault(one_wall.line_of(kit), kit)
        stand_ins = wall_kits.stand_in_walls()
        kits = [kit for kit in lines.values()
                if len(one_wall.by_file()[one_wall.file_of(kit_piece(kit))]) == 1 and one_wall.file_of(kit_piece(kit)) not in stand_ins]
        self.assertGreater(len(kits), 1)
        self.assertEqual(one_wall.mixed([kit_piece(kits[0]), kit_piece(kits[1])]), one_wall.TWO_KITS)

    def test_a_round_door_stands_in_bree_board_and_in_its_worn_form(self):
        """FEAT.943: the door of the worn home 19452 stands in grimy boards, the other homes' doors in Bree's (bake0102, step 7s)."""
        for walls, door in (("finish_grimy_board", "hobbit_round_door_grey"), ("bree_board_blind", "hobbit_round_door_green")):
            pieces = [kit_piece(walls, piece) for piece in ("wall", "wall_half", "wall_detail", "corner")]
            self.assertEqual(one_wall.mixed(pieces + [kit_piece(door, "gate")]), "", (walls, door))

    def test_a_mirrored_copy_is_the_same_piece(self):
        kit = next(name for name in wall_kits.kits() if wall_kits.has_piece(name, "wall"))
        self.assertEqual(one_wall.mixed([kit_piece(kit), kit_piece(kit) + ":m"]), "")

    def test_a_packs_module_stands_in_for_a_kit_of_its_family_only(self):
        for base, kit in two_bases().items():
            for family in wall_kits.packs():
                held = one_wall.by_file()[one_wall.file_of(kit_piece(kit))]
                expected = "" if any(family in one_wall.families()[line] for line in held) else one_wall.OTHER_PACK
                self.assertEqual(one_wall.mixed([kit_piece(kit), pack_piece(family)]), expected, (kit, family))

    def test_the_stand_in_walls_beside_another_kit_count_as_their_familys_pack(self):
        stand_ins = wall_kits.stand_in_walls()
        self.assertEqual(set(stand_ins.values()), {"worked", "natural"})
        kit = next(kit for kit, row in wall_kits.kits().items() if row["base"] == "worked" and not row["files"].keys() & {"spur"}
                   and one_wall.file_of(kit_piece(kit)) not in stand_ins)
        for file, family in stand_ins.items():
            held = one_wall.by_file()[one_wall.file_of(kit_piece(kit))]
            expected = "" if any(family in one_wall.families()[line] for line in held) else one_wall.OTHER_PACK
            self.assertEqual(one_wall.mixed([kit_piece(kit), mesh(file)]), expected, (kit, file))

    def test_the_rock_spur_of_a_look_wall_is_no_second_kit(self):
        for file in wall_kits.stand_in_walls():
            self.assertEqual(one_wall.mixed([mesh("look/earth/wall"), mesh(file)]), "", file)

    def test_two_looks_are_two_walls(self):
        self.assertEqual(one_wall.mixed([mesh("look/timber/wall"), mesh("look/earth/wall")]), one_wall.TWO_LOOKS)

    def test_a_looks_own_gate_model_is_the_looks(self):
        for look, model in wall_kits.look_gates()["models"].items():
            self.assertEqual(one_wall.mixed([mesh("look/%s/wall" % look), mesh(model)]), "", look)

    def test_a_piece_that_is_no_kits_is_not_judged(self):
        self.assertEqual(one_wall.mixed(["rock", "stone", mesh("props/some/Model")]), "")


class AKitAndALookOnOneSide(unittest.TestCase):
    def setUp(self):
        self.kit = next(name for name in wall_kits.kits() if wall_kits.has_piece(name, "wall"))
        self.pieces = [kit_piece(self.kit), mesh("look/timber/wall")]

    def test_is_named(self):
        self.assertEqual(one_wall.mixed(self.pieces), one_wall.KIT_AND_LOOK)

    def test_fails_where_the_faces_wear_two_things(self):
        other = next(kit for kit in wall_kits.kits() if one_wall.line_of(kit) != one_wall.line_of(self.kit))
        self.assertEqual(one_wall.failing(self.pieces, [face(self.kit, "timber"), face(other)]), one_wall.KIT_AND_LOOK)
        self.assertEqual(one_wall.failing(self.pieces, [face(self.kit, "timber"), face(look="earth")]), one_wall.KIT_AND_LOOK)
        self.assertEqual(one_wall.failing(self.pieces, []), one_wall.KIT_AND_LOOK)

    def test_is_two_buildings_wall_where_a_face_keeps_its_inner_surface(self):
        other = next(kit for kit in wall_kits.kits() if one_wall.line_of(kit) != one_wall.line_of(self.kit))
        self.assertEqual(one_wall.failing(self.pieces, [dict(face(look="timber"), inner=True), face(other)]), "")

    def test_the_rocks_arch_stands_in_a_lone_wall_towards_rock_and_its_walls_do_not(self):
        packs, files = wall_kits.packs(), wall_kits.way_files()
        hall = kit_piece(two_bases()["worked"])
        arch = mesh("%s/%s" % (packs["natural"], files["gate"]))
        beside_rock = dict(face(two_bases()["worked"]), across="natural")
        self.assertEqual(one_wall.failing([hall, arch], [beside_rock]), "")
        self.assertEqual(one_wall.failing([hall, arch], [face(two_bases()["worked"])]), one_wall.OTHER_PACK)
        self.assertEqual(one_wall.failing([hall, arch, pack_piece("natural")], [beside_rock]), one_wall.OTHER_PACK)

    def test_is_one_wall_where_one_wear_states_both(self):
        self.assertEqual(one_wall.failing(self.pieces, [face(self.kit, "timber"), face(self.kit, "timber")]), "")

    def test_is_one_wall_where_the_look_is_inside_and_its_kit_outside(self):
        self.assertEqual(one_wall.failing(self.pieces, [face(self.kit, "timber"), face(self.kit)]), "")


if __name__ == "__main__":
    unittest.main()
