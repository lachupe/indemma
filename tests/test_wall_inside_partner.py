"""A wall kit's inside partner (FEAT.407): outer kit on the open, court, street or another building's side, partner inside; two roofed rooms
of one building both show the partner; the outer face stands and the partner is its thin lining; a room's own wall stays its inner face."""
import os
import sys
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edges import kit_face  # noqa: E402
from bake.room_rules import wall_kits  # noqa: E402
from bake.side_pieces import side_kits as sk  # noqa: E402
from bake.side_pieces import side_one_wall as one_wall  # noqa: E402
from tests.test_edges_doors import PAIR, world  # noqa: E402
from tests.test_edges_kits import KITS, OPEN_PAIR, face, side, stands  # noqa: E402
from tests.test_side_kits import closed, ground_of, laid, room, stone  # noqa: E402

PAIR_KITS = {
    **KITS,
    "kits": {
        **KITS["kits"],
        "stone_house": {"base": "worked", "inside": "wood_panel", "files": {"wall": "stone_house/wall", "gate": "stone_house/gate"}},
        "wood_panel": {"base": "worked", "files": {"wall": "wood_panel/wall"}},
    },
}
BASE_TABLE = wall_kits.table()
LOAD_TABLE = {
    **{key: BASE_TABLE[key] for key in ("schema", "varied_share", "whole_files", "look_gates", "ring_gates", "solid_for_art",
                                        "packs", "wide_open_ways", "way_files")},
    "roofed": {},
    "leaves": {},
    "look_leaves": {},
    "windows": {},
    "kits": {
        "stone_house": {"base": "worked", "inside": "wood_panel", "files": {"wall": "elven_house/wall-plain"}},
        "wood_panel": {"base": "worked", "files": {"wall": "elven_house/wall"}},
    },
}
LOAD_EDGE_TABLE = {
    "stone_house": {"base": "worked", "files": {"wall": "elven_house/wall-plain", "wall_detail": "elven_house/wall-plain"},
                    "variants": {}, "share": 1.0, "whole": [], "own": [1.0, 1.0, 1.0]},
    "wood_panel": {"base": "worked", "files": {"wall": "elven_house/wall", "wall_detail": "elven_house/wall"},
                   "variants": {}, "share": 1.0, "whole": [], "own": [1.0, 1.0, 1.0]},
}


class PairTable(unittest.TestCase):
    def setUp(self):
        held = mock.patch.object(wall_kits, "table", return_value=PAIR_KITS)
        held.start()
        self.addCleanup(held.stop)

    def test_a_kit_names_its_inside_partner(self):
        self.assertEqual((wall_kits.inside_kit("stone_house"), wall_kits.inside_kit("wood_panel"), wall_kits.inside_kit("hall")),
                         ("wood_panel", "", ""))

    def test_the_pair_shares_one_line_of_wall(self):
        meshes = ["kit:" + wall_kits.kit_file("stone_house/wall"), "kit:" + wall_kits.kit_file("wood_panel/wall")]
        self.assertEqual((one_wall.line_of("stone_house"), one_wall.line_of("wood_panel")), (one_wall.line_of("wood_panel"),) * 2)
        self.assertEqual(one_wall.mixed(meshes), "")
        self.assertEqual(one_wall.mixed(meshes[::-1]), "")
        self.assertEqual(one_wall.failing(meshes, [face(kit="stone_house"), face(kit="wood_panel")]), "")


class PairFaces(unittest.TestCase):
    def setUp(self):
        held = mock.patch.object(wall_kits, "table", return_value=PAIR_KITS)
        held.start()
        self.addCleanup(held.stop)

    def worn(self, record, faces, step=None):
        step = step or world(OPEN_PAIR, PAIR)
        with mock.patch.object(kit_face, "stated", lambda held, rid, at, narrowed=False, walled_arch=False: dict(faces.get(rid, {}))):
            kit_face.annotate(step, record)
        return record

    def pair_face(self, **more):
        return face(kit="stone_house", roofed=True, **stands(walled=True, says=True, first=(1, "1")), **more)

    def across_face(self, kind):
        if kind == "court":
            return face(kit="mannish", roofed=False, **stands(walled=False, first=(2, "2")))
        if kind == "other building":
            return face(kit="mannish", roofed=True, **stands(walled=True, first=(2, "2")))
        return face(kit="mannish", roofed=False, **stands(walled=False, first=(1, "1")))

    def faces_of(self, record):
        return [(record.get("kit_" + k, {}).get("kit"), record.get("kit_" + k, {}).get("look")) for k in ("a", "b")]

    def test_a_wall_from_a_pair_room_to_open_air_or_outside_shows_the_kit_out_and_the_partner_in(self):
        for kind in ("court", "other building", "one building unroofed"):
            for pair_side in ("a", "b"):
                with self.subTest(kind=kind, pair_side=pair_side):
                    pair = self.pair_face()
                    across = self.across_face(kind)
                    faces = {"1": pair, "2": across} if pair_side == "a" else {"1": across, "2": pair}
                    got = self.worn(side(), faces)
                    mine = got["kit_" + pair_side]
                    theirs = got["kit_" + ("b" if pair_side == "a" else "a")]
                    self.assertEqual((mine["kit"], mine["look"], mine["face_kit"], mine.get("inner")), ("wood_panel", "", "wood_panel", None))
                    self.assertEqual((theirs["kit"], theirs["look"], theirs["face_kit"]), ("stone_house", "", "stone_house"))
                    self.assertEqual(theirs["of"], "1" if pair_side == "a" else "2")
                    self.assertEqual(got["side_kit"], "stone_house")
                    self.assertNotIn("outside_kit", got)

    def test_a_lone_wall_shows_the_kit_outside_and_the_partner_in_the_room(self):
        got = self.worn(side(b=""), {"1": self.pair_face()})
        self.assertEqual((got["kit_a"]["kit"], got["kit_a"]["look"], got["kit_a"]["face_kit"]), ("wood_panel", "", "wood_panel"))
        self.assertEqual((got["outside_kit"], got["outside_bare"], got["side_kit"]), ("stone_house", False, "stone_house"))
        self.assertEqual(got["owned_by"], {"room": "1", "by": "alone"})

    def test_two_roofed_rooms_of_one_building_show_the_partner_on_both_faces(self):
        faces = {"1": self.pair_face(), "2": self.pair_face()}
        got = self.worn(side(), faces)
        self.assertEqual(self.faces_of(got), [("wood_panel", ""), ("wood_panel", "")])
        self.assertEqual((got["kit_a"]["face_kit"], got["kit_b"]["face_kit"], got["side_kit"]),
                         ("wood_panel", "wood_panel", "wood_panel"))
        self.assertNotIn("outside_kit", got)
        self.assertEqual(got["owned_by"], {"room": "1", "by": "group"})

    def test_a_room_whose_own_wall_states_another_finish_keeps_it_on_its_inner_face(self):
        for kind in ("inside", "outside"):
            with self.subTest(kind=kind):
                other = self.pair_face() if kind == "inside" else self.across_face("court")
                owns = face(kit="stone_house", look="timber", roofed=True,
                            **stands(walled=True, says=True, first=(1, "1") if kind == "inside" else (2, "2")))
                faces = {"1": owns, "2": other}
                got = self.worn(side(), faces)
                self.assertEqual((got["kit_a"]["look"], got["kit_a"].get("inner")), ("timber", True))
                self.assertEqual((got["kit_b"]["kit"], got["kit_b"]["look"]),
                                 ("wood_panel", "") if kind == "inside" else ("stone_house", ""))

    def test_another_rooms_own_words_or_hand_on_its_inner_face_stay_that_wall(self):
        for kind, stated in (("words", face(look="timber", roofed=True, **stands(walled=True, says=True, first=(2, "2")))),
                             ("hand", face(kit="hall", roofed=True, **stands(walled=True, hand=True, first=(2, "2"))))):
            with self.subTest(kind=kind):
                got = self.worn(side(), {"1": self.pair_face(), "2": stated})
                self.assertEqual((got["kit_a"]["kit"], got["kit_a"]["look"]), ("wood_panel", ""))
                self.assertEqual((got["kit_b"]["kit"], got["kit_b"]["look"], got["kit_b"].get("inner")),
                                 ("" if kind == "words" else "hall", "timber" if kind == "words" else "", True))

    def test_a_room_stating_or_handing_another_wall_keeps_it_against_its_building_pair(self):
        step = world(OPEN_PAIR, PAIR, hand={"1": {"wall_kit": "stone_house", "materials": {"walls": "timber"}}})
        with mock.patch.object(kit_face, "available", return_value=True), \
                mock.patch.object(kit_face.boundary, "boundary", return_value={"kind": "stone"}):
            said = kit_face.room_face(step, "1", 2, False)
        self.assertEqual((said["kit"], said["look"], said[kit_face.STANDS]["own_look"], said[kit_face.STANDS]["own_stated"]),
                         ("stone_house", "timber", "timber", True))
        record = side()
        kit_face.one_wall(record, said, self.pair_face())
        self.assertEqual((said["kit"], said["look"], said.get("inner")), ("stone_house", "timber", True))


class PairLining(unittest.TestCase):
    def setUp(self):
        held = mock.patch.object(wall_kits, "table", return_value=LOAD_TABLE)
        held.start()
        self.addCleanup(held.stop)
        sk.use({"edges": [], "kit_table": LOAD_EDGE_TABLE})
        self.addCleanup(sk.use, {"edges": []})

    def pair_face(self, kit, roofed=True):
        return dict(stone("building", kit, roofed=roofed), face_kit=kit)

    def pair_map(self, across="east", roofed_across=False):
        rooms = {"h": room(0, 0, "INDOORS"), "x": room(1, 0, "INDOORS" if roofed_across else "CITY")}
        inner, outer = self.pair_face("wood_panel"), self.pair_face("stone_house", roofed=roofed_across)
        if across == "east":
            edge = closed("h", "east", "x", "west", kit_a=inner, kit_b=outer, side_kit="stone_house", owned_by={"room": "h", "by": "building"})
        else:
            edge = closed("x", "east", "h", "west", kit_a=outer, kit_b=inner, side_kit="stone_house", owned_by={"room": "h", "by": "building"})
        edges = [edge]
        edges += [closed("h", s, kit_a=inner, outside_kit="stone_house", side_kit="stone_house", owned_by={"room": "h", "by": "alone"})
                  for s in ("north", "south", "west")]
        edges += [closed("x", s) for s in ("north", "south", "east", "west") if not (across == "east" and s == "west")]
        return rooms, edges

    def files(self, result, key, role):
        return {p.mesh[4:].partition(":")[0] for p in result["pieces"].get(key, []) if p.role == role}

    def test_the_outer_face_stands_and_the_partner_is_the_thin_lining(self):
        for across, roofed_across in (("east", False), ("west", False), ("east", True)):
            with self.subTest(across=across):
                rooms, edges = self.pair_map(across, roofed_across)
                _, result = laid(rooms, edges, ground_of(lambda X, Y: np.full(X.shape, 10.0)))
                key = "h:east|x:west" if across == "east" else "x:east|h:west"
                self.assertEqual(self.files(result, key, sk.KIT), {wall_kits.kit_file("elven_house/wall-plain")})
                self.assertEqual(self.files(result, key, sk.LINING), {wall_kits.kit_file("elven_house/wall")})
                for key in ("h:north|", "h:south|", "h:west|"):
                    self.assertEqual(self.files(result, key, sk.KIT), {wall_kits.kit_file("elven_house/wall-plain")})
                    self.assertEqual(self.files(result, key, sk.LINING), {wall_kits.kit_file("elven_house/wall")})

    def test_between_two_roofed_rooms_of_one_building_both_faces_show_the_partner(self):
        rooms = {"h": room(0, 0, "INDOORS"), "i": room(1, 0, "INDOORS")}
        wood = self.pair_face("wood_panel")
        edges = [closed("h", "east", "i", "west", kit_a=wood, kit_b=wood, side_kit="wood_panel", owned_by={"room": "h", "by": "group"})]
        edges += [closed("h", s, kit_a=wood, outside_kit="stone_house", side_kit="stone_house", owned_by={"room": "h", "by": "alone"})
                  for s in ("north", "south", "west")]
        edges += [closed("i", s, kit_a=wood, outside_kit="stone_house", side_kit="stone_house", owned_by={"room": "i", "by": "alone"})
                  for s in ("north", "south", "east")]
        _, result = laid(rooms, edges, ground_of(lambda X, Y: np.full(X.shape, 10.0)))
        key = "h:east|i:west"
        self.assertEqual(self.files(result, key, sk.KIT), {wall_kits.kit_file("elven_house/wall")})
        self.assertEqual(self.files(result, key, sk.LINING), {wall_kits.kit_file("elven_house/wall")})
        self.assertNotIn("wall-plain", "".join(self.files(result, key, sk.KIT) | self.files(result, key, sk.LINING)))


if __name__ == "__main__":
    unittest.main()
