import glob
import json
import os
import re
import sys
import unittest
from types import SimpleNamespace
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.rooms import transform_rooms
from bake.room_rules import wall_kits
from bake.room_rules.room_facts import presentation
from bake.shared import hand_layer_files, keyed_table, manifest  # noqa: E402

FLAT_PICTURE = 10.0

RULE_DATA = re.compile(r'"(data/(?:props|vocab)/[A-Za-z0-9_./]+\.json)"')


class TheKitTable(unittest.TestCase):
    def test_a_local_wall_and_house_keep_the_same_rail_as_a_place_conversion(self):
        for town in ("rivendell", "havens"):
            with self.subTest(town=town):
                placed = {"elven_house": town + "_house"}
                rail = town + "_rail"
                self.assertEqual(wall_kits.placed_rail(placed, "elven"), rail)
                for local in (town + "_wall", town + "_house"):
                    self.assertEqual(wall_kits.placed_rail(placed, local), rail)
                    self.assertEqual(wall_kits.placed_rail({}, local), rail)
        self.assertEqual(wall_kits.placed_rail({}, "elven"), "")

    def test_every_kit_says_what_its_walls_are_made_of_and_has_a_wall(self):
        for kit in wall_kits.kits():
            self.assertIn(wall_kits.base(kit), ("natural", "worked"), kit)
            self.assertTrue(wall_kits.has_piece(kit, "wall") or "wall" not in wall_kits.row(kit)["files"], kit)
            if not wall_kits.has_piece(kit, "wall"):
                self.assertNotIn(kit, wall_kits.course_kits())

    def test_no_kit_takes_the_one_tone_from_a_house_part_an_even_kit_wears(self):
        pieces = ("wall", "wall_half", "wall_detail", "corner", "gate")
        for even, held in wall_kits.kits().items():
            if not held.get("even"):
                continue
            paths = {wall_kits.path_of(even, piece) for piece in pieces if wall_kits.has_piece(even, piece)}
            paths = {path for path in paths if path.startswith(wall_kits.ROOT.split("%s")[0] + "house_parts/")}
            for kit, row in wall_kits.kits().items():
                shared = paths.intersection(wall_kits.kit_path(file) for file in row["files"].values())
                self.assertFalse(shared and not row.get("even"), "%s wears %s of %s and is not even" % (kit, sorted(shared), even))

    def test_a_leaf_a_kit_names_hangs_a_file_of_a_size_or_names_a_shared_leaf(self):
        for kit, row in wall_kits.kits().items():
            for entry in [row.get("own_leaf")] + [e for e in row.get("named_leaves", []) if "file" in e or "leaf" in e]:
                if entry is not None:
                    self.assertIsNotNone(wall_kits.leaf_from(entry), "%s: %s" % (kit, entry))

    def test_a_shared_leaf_and_the_leaf_a_wall_look_hangs_is_a_file_of_a_size(self):
        for name, entry in wall_kits.table()["leaves"].items():
            self.assertIsNotNone(wall_kits.leaf_from(entry), name)
        for look in wall_kits.table()["look_leaves"]:
            self.assertIsNotNone(wall_kits.leaf_from(wall_kits.look_row(look)), look)

    def test_every_plain_leaf_entry_has_a_file_size_and_measured_outline(self):
        from bake.edges import doorway_openings, way_opening
        leaves = doorway_openings.leaves()
        self.assertTrue(wall_kits.plain_leaves())
        for entry in wall_kits.plain_leaves():
            own = wall_kits.leaf_from(entry)
            self.assertIsNotNone(own, entry)
            self.assertIn(way_opening.model_name(own), leaves, entry)

    def test_a_finish_is_a_colour_no_brighter_than_the_model_and_only_a_leaf_made_for_a_gate_lists_one(self):
        for kit, row in wall_kits.kits().items():
            for leaf in [row.get("own_leaf") or {}, *row.get("named_leaves", [])]:
                self.assertNotIn("finishes", leaf, kit)
            for leaf in row.get("gate_leaves", {}).values():
                for metal, colour in leaf.get("finishes", {}).items():
                    self.assertTrue(len(colour) == 3 and all(0.0 < part <= 1.0 for part in colour), "%s %s" % (kit, metal))

    def test_a_look_no_row_names_hangs_no_leaf(self):
        self.assertIsNone(wall_kits.leaf_from(wall_kits.look_row("no_such")))

    def test_a_named_leaf_with_no_file_falls_to_the_kits_own_leaf(self):
        for kit, row in wall_kits.kits().items():
            for entry in row.get("named_leaves", []):
                if "file" not in entry and "leaf" not in entry:
                    self.assertEqual(wall_kits.leaf_of(kit, entry["has"][0]), wall_kits.leaf_from(row.get("own_leaf")), kit)

    def test_a_door_with_no_name_hangs_the_kits_own_leaf(self):
        for kit, row in wall_kits.kits().items():
            self.assertEqual(wall_kits.leaf_of(kit), wall_kits.leaf_from(row.get("own_leaf")), kit)

    def test_a_kit_with_a_leaf_of_its_own_hangs_it(self):
        for kit in wall_kits.kits():
            if wall_kits.leaf_of(kit) is not None:
                self.assertTrue(wall_kits.hangs_leaf(kit), kit)

    def test_the_kit_under_a_roof_and_the_kit_beside_one_are_kits(self):
        for kit, roofed in wall_kits.table()["roofed"].items():
            self.assertTrue(wall_kits.has(kit) and wall_kits.has(roofed), kit)
        for kit, row in wall_kits.kits().items():
            for field in ("beside_roof", "outside", "inside"):
                if field in row:
                    self.assertTrue(wall_kits.has(row[field]), "%s.%s" % (kit, field))

    def test_a_kit_and_its_inside_partner_are_of_one_base(self):
        for kit in wall_kits.kits():
            partner = wall_kits.inside_kit(kit)
            if partner:
                self.assertEqual(wall_kits.base(kit), wall_kits.base(partner), "%s.inside" % kit)

    def test_a_kit_and_its_inside_partner_list_the_same_pieces(self):
        for kit in wall_kits.kits():
            self.assertEqual(wall_kits.pair_mismatch(kit), "", kit)

    def test_a_side_between_two_kits_takes_one_of_them_whichever_face_asks(self):
        names = list(wall_kits.kits())
        for a in names[:4]:
            for b in names[:4]:
                self.assertEqual(wall_kits.side_kit(a, False, b, True), wall_kits.side_kit(b, True, a, False))
        self.assertEqual(wall_kits.side_kit(names[0], False, "", False), names[0])

    def test_an_unknown_kit_has_nothing(self):
        self.assertEqual((wall_kits.base("no_such"), wall_kits.has_piece("no_such", "wall"), wall_kits.leaf_of("no_such")), ("", False, None))


class TheHandsKits(unittest.TestCase):
    def test_every_kit_a_hand_names_for_a_room_is_a_row_of_the_table(self):
        with open(hand_layer_files.path_of("layout"), encoding="utf-8") as handle:
            named = {row["wall_kit"] for row in json.load(handle)["rooms"].values() if "wall_kit" in row}
        self.assertTrue(named)
        self.assertEqual(named - set(wall_kits.kits()), set())

    def test_no_room_of_an_orc_kit_is_roofed_in_stone(self):
        with open(hand_layer_files.path_of("layout"), encoding="utf-8") as handle:
            hand = json.load(handle)["rooms"]
        with open(os.path.join(hand_layer_files.OVERLAYS, "readings_materials.json"), encoding="utf-8") as handle:
            read = json.load(handle)["rooms"]
        roofs = {rid: (row.get("materials") or read.get(rid, {}).get("materials") or {}).get("roof")
                 for rid, row in hand.items() if row.get("wall_kit", "").startswith("orc_")}
        self.assertTrue(roofs)
        self.assertEqual(sorted(rid for rid, roof in roofs.items() if roof == "stone"), [])

    def test_a_room_a_hand_gives_a_wall_kit_is_a_walled_building_under_any_sky(self):
        rooms = {"1": {"wall_kit": "orc_logs"}, "2": {"note": "none"}}
        world = SimpleNamespace(overlay=SimpleNamespace(data={"rooms": rooms}))
        with mock.patch.multiple(presentation, is_indoor=lambda w, rid: False, roofless_building=lambda w, rid: False):
            self.assertEqual([presentation.walled_building(world, rid) for rid in ("1", "2", "3")], [True, False, False])


class TheKitsSurface(unittest.TestCase):
    def test_a_kit_whose_wall_picture_has_no_grain_is_drawn_in_a_stone(self):
        from PIL import Image, ImageStat

        read = 0
        for kit in wall_kits.kits():
            wall = wall_kits.row(kit)["files"].get("wall")
            if not wall:
                continue
            base = os.path.normpath(os.path.join(ROOT, "assets", "wallkits", wall))
            for picture in glob.glob(base + "_Image_*.jpg") + glob.glob(base + "_Image_*.png"):
                read += 1
                spread = ImageStat.Stat(Image.open(picture).convert("L")).stddev[0]
                if spread < FLAT_PICTURE:
                    self.assertTrue(wall_kits.row(kit).get("stone"), "%s: %s is flat (%.1f)" % (kit, picture, spread))
        if not read:
            self.skipTest("no wall kit pictures in this checkout")

class TheRoomsStepsKey(unittest.TestCase):
    def test_every_rule_data_file_its_code_names_is_in_its_key(self):
        named = set()
        row = manifest.STEP_CODE[transform_rooms.NAME]
        for path in manifest.code_files(*row.python, stop=row.stop):
            with open(path, encoding="utf-8") as handle:
                named.update(RULE_DATA.findall(handle.read()))
        self.assertIn("data/props/wall_kits.json", named)
        self.assertFalse(sorted(named - set(row.data) - set(keyed_table.TABLES)),
                         "a rule data file read outside the step's key (a keyed table is keyed by the parts the step's record read)")


if __name__ == "__main__":
    unittest.main()
