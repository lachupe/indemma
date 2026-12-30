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
from bake.room_rules.room_facts import reads  # noqa: E402
from bake.side_pieces import side_frames  # noqa: E402
from bake.side_pieces import side_kits as sk  # noqa: E402
from bake.side_pieces import side_one_wall as one_wall  # noqa: E402
from bake.side_pieces import side_portals as sp  # noqa: E402
from tests.test_edges_doors import PAIR, world  # noqa: E402
from tests.test_edges_kits import KITS, OPEN_PAIR, face, side, stands  # noqa: E402
from tests.test_side_kits import closed, ground_of, laid, room, stone  # noqa: E402

PAIR_KITS = {
    **KITS,
    "retired": {"families": [], "kept_people": [], "natural": {}, "kits": {}, "looks": {}, "rules": [], "aged": [],
                "natural_face": {"worked": "cut", "rough": "rock", "people": {}, "rough_words": "cave"}},
    "kits": {
        "cut": {"base": "natural", "files": {"wall": "../hallpack/wall", "gate": "../hallpack/arch", "gate_open": "../hallpack/arch-open"}}, "rock": {"base": "natural", "files": {"wall": "../rockpack/wall", "gate": "../rockpack/arch", "gate_open": "../rockpack/arch-open", "gate_rock": "../rockpack/arch-rock"}},
        **KITS["kits"],
        "stone_house": {"base": "worked", "inside": "wood_panel", "files": {"wall": "stone_house/wall", "gate": "stone_house/gate"}},
        "wood_panel": {"base": "worked", "files": {"wall": "wood_panel/wall"}},
        "brick_house": {"base": "worked", "inside": "velvet", "files": {"wall": "brick_house/wall"}},
        "velvet": {"base": "worked", "files": {"wall": "velvet/wall"}},
        "log_house": {"base": "worked", "inside": "wood_panel", "files": {"wall": "log_house/wall"}},
        "mannish": {"base": "worked", "files": {"wall": "mannish/wall"}},
        "wrapper": {"base": "worked", "inside": "hall_roofed", "files": {"wall": "wrapper/wall"}},
        "elven_house": {"base": "worked", "inside": "elven_panel", "files": {"wall": "elven_house/wall-plain"}},
        "elven_panel": {"base": "worked", "files": {"wall": "elven_house/wall"}},
    },
}
BASE_TABLE = wall_kits.table()
LOAD_TABLE = {
    **{key: BASE_TABLE[key] for key in ("schema", "varied_share", "whole_files", "look_gates", "ring_gates", "solid_for_art",
                                        "packs", "wide_open_ways", "way_files")},
    "roofed": {}, "places": {}, "streets": {},
    "leaves": {},
    "look_leaves": {},
    "windows": {},
    "retired": {"families": [], "kept_people": [], "natural": {}, "kits": {}, "looks": {}, "rules": [], "aged": [],
                "natural_face": {"worked": "cut", "rough": "rock", "people": {}, "rough_words": "cave"}},
    "kits": {
        "cut": {"base": "natural", "files": {"wall": "../house_parts/hewn/wall", "wall_half": "../house_parts/hewn/wall-half", "wall_detail": "../house_parts/hewn/wall-seam", "gate": "../house_parts/hewn/gate", "corner": "../house_parts/hewn/corner"}}, "rock": {"base": "natural", "files": {"wall": "../house_parts/dwarven/cave-wall", "wall_half": "../house_parts/dwarven/cave-wall-half", "wall_detail": "../house_parts/dwarven/cave-wall-detail", "gate": "../house_parts/dwarven/gate-cave", "gate_rock": "../house_parts/dwarven/gate-cave-rock", "corner": "../house_parts/dwarven/cave-corner", "spur": "../house_parts/dwarven/cave-detail"}},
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

    def test_a_kit_and_its_inside_partner_are_one_wall_only_as_a_pair(self):
        meshes = ["kit:" + wall_kits.kit_file("stone_house/wall"), "kit:" + wall_kits.kit_file("wood_panel/wall")]
        self.assertNotEqual(one_wall.line_of("stone_house"), one_wall.line_of("wood_panel"))
        self.assertEqual(one_wall.mixed(meshes), one_wall.TWO_KITS)
        self.assertEqual(one_wall.mixed(meshes[::-1]), one_wall.TWO_KITS)
        self.assertEqual(one_wall.failing(meshes, [face(kit="stone_house"), face(kit="wood_panel")]), "")
        self.assertEqual(one_wall.failing(meshes[::-1], [face(kit="wood_panel"), face(kit="stone_house")]), "")

    def test_two_outer_kits_sharing_one_inside_are_two_walls(self):
        meshes = ["kit:" + wall_kits.kit_file("stone_house/wall"), "kit:" + wall_kits.kit_file("log_house/wall")]
        self.assertEqual(one_wall.mixed(meshes), one_wall.TWO_KITS)
        self.assertEqual(one_wall.failing(meshes, [face(kit="stone_house"), face(kit="log_house")]), one_wall.TWO_KITS)

    def test_a_kit_named_as_an_inside_does_not_merge_another_kits_line(self):
        meshes = ["kit:" + wall_kits.kit_file("wrapper/wall"), "kit:" + wall_kits.kit_file("hall/wall")]
        self.assertNotEqual(one_wall.line_of("wrapper"), one_wall.line_of("hall_roofed"))
        self.assertEqual(one_wall.mixed(meshes), one_wall.TWO_KITS)
        self.assertEqual(one_wall.failing(meshes, [face(kit="wrapper"), face(kit="hall")]), one_wall.TWO_KITS)

    def test_an_inside_kits_row_is_a_read_of_every_kit(self):
        with mock.patch.object(wall_kits, "table", return_value=PAIR_KITS):
            reads.begin()
            try:
                wall_kits.is_inside("wood_panel")
            finally:
                found = reads.end()
        self.assertIn(wall_kits.kit_token("stone_house"), found)

    def test_a_pair_that_does_not_list_the_same_pieces_names_the_kit(self):
        kits = {
            "outer": {"base": "worked", "inside": "inner", "files": {"wall": "outer/wall", "wall_half": "outer/half", "wall_detail": "outer/detail"},
                      "variants": {"wall_detail": ["outer/a", "outer/b"]}, "detail_share": 0.2},
            "inner": {"base": "worked", "files": {"wall": "inner/wall", "wall_half": "inner/half", "wall_detail": "inner/detail"},
                      "variants": {"wall_detail": ["inner/c", "inner/d"]}, "detail_share": 0.2},
        }
        table = {"varied_share": 0.5, "windows": {"outer/a": 0.4, "inner/c": 0.4}, "kits": kits}
        with mock.patch.object(wall_kits, "table", return_value=table):
            self.assertEqual(wall_kits.pair_mismatch("outer"), "")
            for field, change in (
                    ("pieces", lambda row: row["files"].pop("wall_half")),
                    ("halves", lambda row: row["files"].__setitem__("wall_half", "")),
                    ("windows", lambda row: row["variants"].__setitem__("wall_detail", ["inner/c"])),
                    ("shares", lambda row: row.__setitem__("detail_share", 0.3)),
                    ("variants", lambda row: row["variants"].__setitem__("wall_detail", ["inner/c"]))):
                with self.subTest(field=field):
                    broken = {**kits, "inner": {**kits["inner"], "files": dict(kits["inner"]["files"]),
                                                "variants": {key: list(value) for key, value in kits["inner"]["variants"].items()}}}
                    change(broken["inner"])
                    with mock.patch.object(wall_kits, "table", return_value={**table, "kits": broken}):
                        problem = wall_kits.pair_mismatch("outer")
                    self.assertIn("outer", problem)
                    self.assertIn("inner", problem)

    def test_a_post_the_pair_shares_with_other_kits_belongs_to_the_pair(self):
        post = "elven/corner"
        shared = {kit: dict(row, files=dict(row["files"], corner=post)) for kit, row in PAIR_KITS["kits"].items() if kit != "wood_panel"}
        with mock.patch.object(wall_kits, "table", return_value=dict(PAIR_KITS, kits=dict(PAIR_KITS["kits"], **shared))):
            meshes = ["kit:" + wall_kits.kit_file(own) for own in ("stone_house/wall", "wood_panel/wall", post)]
            self.assertEqual(one_wall.failing(meshes, [face(kit="stone_house"), face(kit="wood_panel")]), "")
            self.assertEqual(one_wall.failing(meshes + ["kit:" + wall_kits.kit_file("log_house/wall")],
                                              [face(kit="stone_house"), face(kit="wood_panel")]), one_wall.TWO_KITS)

    def test_a_pair_does_not_excuse_a_third_kits_piece(self):
        meshes = ["kit:" + wall_kits.kit_file("stone_house/wall"), "kit:" + wall_kits.kit_file("log_house/wall")]
        self.assertEqual(one_wall.failing(meshes, [face(kit="stone_house"), face(kit="wood_panel")]), one_wall.TWO_KITS)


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

    def pair_face(self, kit="stone_house", **more):
        return face(kit=kit, roofed=True, **stands(walled=True, says=True, first=(1, "1")), **more)

    def across_face(self, kind):
        if kind == "court":
            return face(kit="mannish", roofed=False, **stands(walled=False, first=(2, "2")))
        if kind == "other building":
            return face(kit="mannish", roofed=True, **stands(walled=True, first=(2, "2")))
        return face(kit="mannish", roofed=False, **stands(walled=False, first=(1, "1")))

    def faces_of(self, record):
        return [(record.get("kit_" + k, {}).get("kit"), record.get("kit_" + k, {}).get("look")) for k in ("a", "b")]

    def test_hand_finish_keeps_its_interior_and_uses_its_outside_for_the_street_and_gate(self):
        painted = face(kit="paint", roofed=True, **stands(hand=True, walled=True, says=True))
        with mock.patch.dict(PAIR_KITS["kits"], {"paint": {"outside": "mannish", "base": "worked"}}):
            for inside, street in (("1", "2"), ("2", "1")):
                for covered in (True, False):
                    across = face(kit="mannish", roofed=covered, **stands(walled=False))
                    got = self.worn(side(), {inside: painted, street: across})
                    self.assertEqual(got["owned_by"], {"room": inside, "by": "hand"})
                    self.assertEqual(got["side_kit"], "mannish")
                    self.assertEqual(got["kit_a"]["kit"], "paint" if inside == "1" else "mannish")
                    self.assertEqual(got["kit_b"]["kit"], "paint" if inside == "2" else "mannish")
            for across in (self.across_face("other building"), face(kit="", **stands(rock=True)), self.across_face("court")):
                own = painted if across[kit_face.STANDS].get("walled") or across[kit_face.STANDS].get("rock") else face(kit="paint", **stands(hand=True))
                got = self.worn(side(), {"1": own, "2": across})
                self.assertEqual(got["side_kit"], "paint")

    def test_single_finish_on_a_remaining_stretch_has_an_outer_face_and_post(self):
        inside = face(kit="paint", face_kit="paint", roofed=True)
        layout = {"rooms": {"1": room(0, 0, "CITY"), "2": room(1, 0, "INDOORS")}}
        with mock.patch.dict(PAIR_KITS["kits"], {"paint": {"outside": "mannish", "base": "worked"}}):
            for a, b in (("1", "2"), ("2", "1")):
                pieces = [(a, "east", {"a": a, "dir_a": "east"}), (b, "west", {"b": b, "dir_b": "west"})]
                k = "a" if a == "2" else "b"
                pieces[int(k == "b")][2]["kit_" + k] = inside
                edge = side_frames.rest_edge("rest:1:east|2:west", (1, 0), 0.0, 4.0, pieces)
                got = sk.record(layout, edge)
                self.assertEqual(got["post"], "mannish")
                self.assertEqual(got["faces"][k]["kit"], "paint")
                self.assertEqual(got["faces"]["b" if k == "a" else "a"]["kit"], "mannish")

    def test_a_wall_from_a_pair_room_to_open_air_or_court_shows_the_kit_out_and_the_partner_in(self):
        for kind in ("court", "one building unroofed"):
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
                    self.assertEqual((got["side_kit"], got["outside_kit"]), ("stone_house", "stone_house"))

    def test_a_pair_room_beside_another_roofed_building_keeps_that_buildings_wall(self):
        for pair_side in ("a", "b"):
            with self.subTest(pair_side=pair_side):
                pair = self.pair_face()
                across = self.across_face("other building")
                faces = {"1": pair, "2": across} if pair_side == "a" else {"1": across, "2": pair}
                got = self.worn(side(), faces)
                mine = got["kit_" + pair_side]
                theirs = got["kit_" + ("b" if pair_side == "a" else "a")]
                self.assertEqual((mine["kit"], mine["look"], mine["face_kit"]), ("wood_panel", "", "wood_panel"))
                self.assertEqual((theirs["kit"], theirs["look"]), ("mannish", ""))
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
        step = world(OPEN_PAIR, PAIR, terrain="INDOORS", hand={"1": {"wall_kit": "stone_house", "materials": {"walls": "timber"}}})
        with mock.patch.object(kit_face.wall_packs, "available", return_value=True), \
                mock.patch.object(kit_face.boundary, "boundary", return_value={"kind": "stone"}):
            said = kit_face.room_face(step, "1", 2, False)
        self.assertEqual((said["kit"], said["look"], said[kit_face.STANDS]["own_look"], said[kit_face.STANDS]["own_stated"]),
                         ("stone_house", "timber", "timber", True))
        record = side()
        kit_face.one_wall(record, said, self.pair_face())
        self.assertEqual((said["kit"], said["look"], said.get("inner")), ("stone_house", "timber", True))


    def test_an_unroofed_court_or_gallery_gets_the_outer_wall_whichever_side_it_is(self):
        for court_side in ("a", "b"):
            with self.subTest(court_side=court_side):
                court = face(kit="stone_house", roofed=False, **stands(walled=True, first=(1, "1")))
                hall = self.pair_face()
                faces = {"1": court, "2": hall} if court_side == "a" else {"1": hall, "2": court}
                got = self.worn(side(), faces)
                court_kit = got["kit_" + court_side]
                hall_kit = got["kit_" + ("b" if court_side == "a" else "a")]
                self.assertEqual((court_kit["kit"], court_kit["look"]), ("stone_house", ""))
                self.assertEqual((hall_kit["kit"], hall_kit["look"]), ("wood_panel", ""))
                self.assertEqual((got["side_kit"], got["outside_kit"]), ("stone_house", "stone_house"))

    def test_a_court_with_a_hand_kit_that_is_not_walled_still_shows_the_outer_wall(self):
        court = face(kit="stone_house", roofed=False, **stands(hand=True, walled=False, first=(1, "1")))
        got = self.worn(side(), {"1": court, "2": self.pair_face()})
        self.assertEqual((got["kit_a"]["kit"], got["kit_a"]["look"]), ("stone_house", ""))
        self.assertEqual((got["kit_b"]["kit"], got["kit_b"]["look"]), ("wood_panel", ""))
        self.assertEqual(got["side_kit"], "stone_house")

    def test_two_open_rooms_both_show_the_outer_wall(self):
        first = face(kit="stone_house", roofed=False, **stands(walled=True, first=(1, "1")))
        second = face(kit="stone_house", roofed=False, **stands(walled=True, first=(2, "2")))
        got = self.worn(side(), {"1": first, "2": second})
        self.assertEqual(self.faces_of(got), [("stone_house", ""), ("stone_house", "")])
        self.assertEqual((got["side_kit"], got["outside_kit"]), ("stone_house", "stone_house"))

    def test_a_lone_wall_of_an_open_court_shows_the_outer_wall(self):
        court = face(kit="stone_house", roofed=False, **stands(walled=True, first=(1, "1")))
        got = self.worn(side(b=""), {"1": court})
        self.assertEqual((got["kit_a"]["kit"], got["kit_a"]["look"]), ("stone_house", ""))
        self.assertEqual((got["outside_kit"], got["side_kit"]), ("stone_house", "stone_house"))

    def test_an_elven_court_beside_elven_rooms_shows_the_outer_kit_and_the_partner_inside(self):
        for court_side in ("a", "b"):
            with self.subTest(court_side=court_side):
                court = face(kit="elven_house", roofed=False, **stands(walled=False, first=(1, "1")))
                hall = self.pair_face("elven_house")
                faces = {"1": court, "2": hall} if court_side == "a" else {"1": hall, "2": court}
                got = self.worn(side(), faces)
                court_kit = got["kit_" + court_side]
                hall_kit = got["kit_" + ("b" if court_side == "a" else "a")]
                self.assertEqual((court_kit["kit"], court_kit["look"]), ("elven_house", ""))
                self.assertEqual((hall_kit["kit"], hall_kit["look"]), ("elven_panel", ""))
                self.assertEqual((got["side_kit"], got["outside_kit"]), ("elven_house", "elven_house"))

    def test_a_culture_kit_is_not_the_rooms_own_words_or_hand(self):
        step = world(OPEN_PAIR, PAIR, terrain="INDOORS")
        held = self.pair_face()
        patch = {"masonry": "worked", "materials": {"family": "worked"}, "wall_kit": ""}
        with mock.patch.object(kit_face.room_wear, "own", return_value={"kit": "elven_house", "look": "", "hand": False, "default": False}):
            kit_face.note_own(held, step, "1", patch, "worked", {"kit": "stone_house"})
        self.assertFalse(held[kit_face.STANDS]["own_stated"])
        self.assertIsNone(kit_face.own_wall(held, "stone_house", "wood_panel"))

    def test_a_face_that_is_not_walled_keeps_no_own_wall(self):
        court = face(kit="stone_house", roofed=False, **stands(walled=False, hand=True, says=True, first=(1, "1")))
        self.assertIsNone(kit_face.own_wall(court, "stone_house", "wood_panel"))

    def test_own_words_of_marble_dressed_stone_or_brick_keep_the_outer_kit(self):
        step = world(OPEN_PAIR, PAIR, terrain="INDOORS")
        for walls in ("marble", "dressed_stone", "hewn_rock", "brick"):
            with self.subTest(walls=walls):
                held = self.pair_face()
                patch = {"masonry": "worked", "materials": {"walls": walls, "how": {"walls": "desc"}}, "wall_kit": ""}
                with mock.patch.object(kit_face.room_wear, "own", return_value={"kit": "stone_house", "look": "", "hand": False, "default": False}):
                    kit_face.note_own(held, step, "1", patch, "worked", {"kit": "stone_house"})
                self.assertEqual(kit_face.own_wall(held, "stone_house", "wood_panel"), ("stone_house", ""))

    def test_own_words_of_velvet_get_the_partner_unless_a_hand_says_otherwise(self):
        step = world(OPEN_PAIR, PAIR, terrain="INDOORS")
        held = self.pair_face()
        patch = {"masonry": "worked", "materials": {"walls": "velvet", "how": {"walls": "desc"}}, "wall_kit": ""}
        with mock.patch.object(kit_face.room_wear, "own", return_value={"kit": "stone_house", "look": "", "hand": False, "default": False}):
            kit_face.note_own(held, step, "1", patch, "worked", {"kit": "stone_house"})
        self.assertIsNone(kit_face.own_wall(held, "stone_house", "wood_panel"))

    def test_a_culture_kit_does_not_come_through_own_words(self):
        step = world(OPEN_PAIR, PAIR, terrain="INDOORS")
        for walls, expected in (("wattle", None), ("timber", ("", "timber"))):
            with self.subTest(walls=walls):
                held = self.pair_face()
                patch = {"masonry": "worked", "materials": {"walls": walls, "how": {"walls": "desc"}}, "wall_kit": ""}
                with mock.patch.object(kit_face.room_wear, "own",
                                       return_value={"kit": "elven_house", "look": "timber", "hand": False, "default": True}):
                    kit_face.note_own(held, step, "1", patch, "worked", {"kit": "stone_house"})
                self.assertTrue(held[kit_face.STANDS]["own_stated"])
                self.assertEqual(held[kit_face.STANDS]["own_walls"], walls)
                self.assertIsNone(held[kit_face.STANDS]["own_kit"] or None)
                self.assertEqual(kit_face.own_wall(held, "stone_house", "wood_panel"), expected)

    def test_a_cave_beside_a_pair_house_keeps_its_rock(self):
        for roofed in (True, False):
            with self.subTest(roofed=roofed):
                cave = face(family="natural", kit="", roofed=roofed, cause="cave", **stands(rock=True, walled=True, first=(2, "2")))
                got = self.worn(side(), {"1": self.pair_face(), "2": cave})
                self.assertEqual(got["owned_by"], {"room": "2", "by": "cave"})
                self.assertEqual((got["kit_b"]["kit"], got["kit_b"]["family"], got["kit_b"]["cause"]), ("", "natural", "cave"))
                self.assertTrue(got["kit_b"].get("inner"))
                self.assertEqual(got["kit_a"]["kit"], "wood_panel")
                self.assertEqual(one_wall.failing(self.meshes_of(got), [got["kit_a"], got["kit_b"]]), "")

    def meshes_of(self, got):
        meshes = []
        for key in ("a", "b"):
            found = got.get("kit_" + key) or {}
            kit = str(found.get("kit", ""))
            if kit and wall_kits.has(kit):
                meshes.append("kit:" + wall_kits.kit_file(wall_kits.row(kit)["files"]["wall"]))
            elif found.get("family") == "natural":
                meshes.append("kit:%s/template-wall" % wall_kits.packs()["natural"])
        return meshes

    def test_every_pair_side_through_the_one_wall_check(self):
        cave = lambda roofed, first: face(family="natural", kit="", roofed=roofed, cause="cave", **stands(rock=True, walled=True, first=first))
        mannish = lambda first: face(kit="mannish", roofed=True, **stands(walled=True, first=first))
        brick_house = lambda first: face(kit="brick_house", roofed=True, **stands(walled=True, says=True, first=first))
        brick_court = lambda first: face(kit="brick_house", roofed=False, **stands(walled=True, first=first))
        stone_court = lambda first: face(kit="stone_house", roofed=False, **stands(walled=True, first=first))
        cases = [("cave roofed", self.pair_face(), cave(True, (2, "2"))), ("cave open", self.pair_face(), cave(False, (2, "2"))),
                 ("mannish house", self.pair_face(), mannish((2, "2"))),
                 ("second pair house", self.pair_face("stone_house", first=(1, "1")), brick_house((2, "2"))),
                 ("hall beside brick court", self.pair_face(), brick_court((2, "2"))),
                 ("court beside brick court", stone_court((1, "1")), brick_court((2, "2")))]
        for name, first, second in cases:
            for order in (("1", "2"), ("2", "1")):
                with self.subTest(case=name, order=order):
                    faces = {"1": first, "2": second} if order == ("1", "2") else {"1": second, "2": first}
                    got = self.worn(side(), faces)
                    self.assertEqual(one_wall.failing(self.meshes_of(got), [got["kit_a"], got["kit_b"]]), "")
                    self.assertEqual(sum(bool(f.get("inner")) for f in (got["kit_a"], got["kit_b"])), 1)

    def test_a_roofed_house_beside_a_pairs_open_court_keeps_its_own_wall(self):
        for court_side in ("a", "b"):
            with self.subTest(court_side=court_side):
                court = face(kit="stone_house", roofed=False, **stands(walled=True, first=(1, "1")))
                house = face(kit="mannish", roofed=True, **stands(walled=True, first=(2, "2")))
                faces = {"1": court, "2": house} if court_side == "a" else {"1": house, "2": court}
                got = self.worn(side(), faces)
                court_kit = got["kit_" + court_side]
                house_kit = got["kit_" + ("b" if court_side == "a" else "a")]
                self.assertEqual((court_kit["kit"], court_kit["look"], court_kit.get("inner")), ("stone_house", "", None))
                self.assertEqual((house_kit["kit"], house_kit["look"], house_kit.get("inner")), ("mannish", "", True))
                self.assertEqual((got["outside_kit"], got["side_kit"]), ("stone_house", "stone_house"))
                self.assertEqual(one_wall.failing(self.meshes_of(got), [got["kit_a"], got["kit_b"]]), "")

    def test_a_hands_kit_on_a_street_stays(self):
        for pair_side in ("a", "b"):
            with self.subTest(pair_side=pair_side):
                hall = self.pair_face()
                street = face(kit="mannish", roofed=False, **stands(hand=True, walled=False, first=(2, "2")))
                faces = {"1": hall, "2": street} if pair_side == "a" else {"1": street, "2": hall}
                got = self.worn(side(), faces)
                hall_kit = got["kit_" + pair_side]
                street_kit = got["kit_" + ("b" if pair_side == "a" else "a")]
                self.assertEqual((hall_kit["kit"], hall_kit["look"]), ("wood_panel", ""))
                self.assertEqual((street_kit["kit"], street_kit["look"], street_kit.get("inner")), ("mannish", "", True))
                self.assertEqual(got["owned_by"]["by"], "hand")
                self.assertEqual(one_wall.failing(self.meshes_of(got), [got["kit_a"], got["kit_b"]]), "")

    def test_a_way_or_wall_toward_a_room_without_facts_uses_the_outside_kit_for_the_side(self):
        for pair_side in ("a", "b"):
            for kind in ("closed", "opening"):
                with self.subTest(pair_side=pair_side, kind=kind):
                    faces = {"1": self.pair_face()} if pair_side == "a" else {"2": self.pair_face()}
                    got = self.worn(side(kind), faces)
                    self.assertEqual((got["outside_kit"], got["side_kit"]), ("stone_house", "stone_house"))

    def test_a_pair_edge_with_an_outer_face_writes_outside_kit(self):
        court = face(kit="mannish", roofed=False, **stands(walled=False, first=(2, "2")))
        for pair_side in ("a", "b"):
            faces = {"1": self.pair_face(), "2": court} if pair_side == "a" else {"1": court, "2": self.pair_face()}
            got = self.worn(side(), faces)
            self.assertEqual((got["outside_kit"], got["outside_bare"]), ("stone_house", False))

    def test_two_roofed_houses_of_one_kit_both_show_the_partner(self):
        for order in (("1", "2"), ("2", "1")):
            with self.subTest(order=order):
                first = self.pair_face()
                second = self.pair_face(first=(2, "2"))
                faces = {"1": first, "2": second} if order == ("1", "2") else {"1": second, "2": first}
                got = self.worn(side(), faces)
                self.assertEqual(self.faces_of(got), [("wood_panel", ""), ("wood_panel", "")])
                self.assertNotIn("outside_kit", got)

    def test_two_roofed_houses_of_two_pair_kits_each_show_their_own_partner(self):
        for order in (("1", "2"), ("2", "1")):
            with self.subTest(order=order):
                stone = self.pair_face("stone_house", first=(1, "1"))
                brick = face(kit="brick_house", roofed=True, **stands(walled=True, says=True, first=(2, "2")))
                faces = {"1": stone, "2": brick} if order == ("1", "2") else {"1": brick, "2": stone}
                got = self.worn(side(), faces)
                a, b = got["kit_a"]["kit"], got["kit_b"]["kit"]
                self.assertEqual((a, b), ("wood_panel", "velvet") if order == ("1", "2") else ("velvet", "wood_panel"))
                self.assertNotIn("outside_kit", got)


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

    def test_a_split_way_between_two_roofed_rooms_keeps_the_outer_kit_on_its_far_side(self):
        wood = self.pair_face("wood_panel")
        world = {"rooms": {"h": room(0, 0, "INDOORS"), "i": room(1, 0, "INDOORS")}}
        edge = closed("h", "east", "i", "west", kit_a=wood, kit_b=wood, side_kit="wood_panel", owned_by={"room": "h", "by": "group"})
        edge["kind"] = "opening"
        one = sp.one_face(edge, "a")
        self.assertNotIn("outside_kit", one)
        rec = sk.record(world, one)
        self.assertEqual((rec["faces"]["a"]["kit"], rec["faces"]["b"]["kit"]), ("wood_panel", "stone_house"))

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

BAY_TABLE = {
    **LOAD_TABLE,
    "windows": {"elven_house/wall": 0.4},
    "kits": {
        **{kit: LOAD_TABLE["kits"][kit] for kit in ("cut", "rock")},
        "stone_house": {"base": "worked", "inside": "wood_panel", "front": ["wall_detail"],
                        "files": {"wall": "elven_house/wall-plain", "wall_detail": "elven_house/wall"}},
        "wood_panel": {"base": "worked", "files": {"wall": "elven_house/wall-plain", "wall_detail": "elven_house/wall"}},
    },
}
BAY_EDGE_TABLE = {
    "stone_house": {"base": "worked", "front": ["wall_detail"],
                    "files": {"wall": "elven_house/wall-plain", "wall_detail": "elven_house/wall"},
                    "variants": {}, "share": 1.0, "whole": [], "own": [1.0, 1.0, 1.0]},
    "wood_panel": {"base": "worked", "files": {"wall": "elven_house/wall-plain", "wall_detail": "elven_house/wall"},
                   "variants": {}, "share": 1.0, "whole": [], "own": [1.0, 1.0, 1.0]},
}


class SamePieceBay(unittest.TestCase):
    def setUp(self):
        held = mock.patch.object(wall_kits, "table", return_value=BAY_TABLE)
        held.start()
        self.addCleanup(held.stop)
        sk.use({"edges": [], "kit_table": BAY_EDGE_TABLE})
        self.addCleanup(sk.use, {"edges": []})

    def pair_face(self, kit, roofed, **more):
        return dict(stone("building", kit, roofed=roofed), face_kit=kit, **more)

    def map_of(self, index, outer_extra=None, inner_extra=None):
        h, x = "h%d" % index, "x%d" % index
        rooms = {h: room(0, 0, "INDOORS"), x: room(1, 0, "CITY")}
        inner = self.pair_face("wood_panel", True, **(inner_extra or {}))
        outer = self.pair_face("stone_house", False, **(outer_extra or {}))
        edge = closed(h, "east", x, "west", kit_a=inner, kit_b=outer, side_kit="stone_house", owned_by={"room": h, "by": "building"})
        edges = [edge]
        edges += [closed(h, s, kit_a=inner, outside_kit="stone_house", side_kit="stone_house", owned_by={"room": h, "by": "alone"})
                  for s in ("north", "south", "west")]
        edges += [closed(x, s) for s in ("north", "south", "west")]
        edges += [closed(x, "east", kit_a=outer, side_kit="stone_house", owned_by={"room": x, "by": "alone"})]
        return rooms, edges, "%s:east|%s:west" % (h, x)

    def files_in(self, result, key):
        kit_files = {p.mesh[4:].partition(":")[0] for p in result["pieces"].get(key, []) if p.role == sk.KIT}
        lining_files = {p.mesh[4:].partition(":")[0] for p in result["pieces"].get(key, []) if p.role == sk.LINING}
        return kit_files, lining_files

    def test_the_wall_and_its_lining_choose_the_same_piece_in_a_bay(self):
        for index in range(5):
            with self.subTest(index=index):
                rooms, edges, key = self.map_of(index)
                _, result = laid(rooms, edges, ground_of(lambda X, Y: np.full(X.shape, 10.0)))
                kit_files, lining_files = self.files_in(result, key)
                self.assertEqual(kit_files, {wall_kits.kit_file("elven_house/wall")})
                self.assertEqual(lining_files, {wall_kits.kit_file("elven_house/wall")})

    def test_blind_on_either_face_closes_the_window_in_both(self):
        for blind_side in ("outer", "inner"):
            for index in range(3):
                with self.subTest(side=blind_side, index=index):
                    extra = {"art": True}
                    rooms, edges, key = self.map_of(index, outer_extra=extra if blind_side == "outer" else None,
                                                  inner_extra=extra if blind_side == "inner" else None)
                    _, result = laid(rooms, edges, ground_of(lambda X, Y: np.full(X.shape, 10.0)))
                    kit_files, lining_files = self.files_in(result, key)
                    self.assertEqual(kit_files, {wall_kits.kit_file("elven_house/wall-plain")})
                    self.assertEqual(lining_files, {wall_kits.kit_file("elven_house/wall-plain")})


VARIANT_TABLE = {
    **LOAD_TABLE,
    "kits": {
        **{kit: LOAD_TABLE["kits"][kit] for kit in ("cut", "rock")},
        "stone_house": {"base": "worked", "inside": "wood_panel", "front": ["wall_detail"], "detail_share": 0.25,
                        "files": {"wall": "mannish/wall", "wall_detail": "elven_house/wall"},
                        "variants": {"wall_detail": ["dwarven/wall-niche", "dwarven/wall-band"]}},
        "wood_panel": {"base": "worked", "front": ["wall_detail"], "detail_share": 0.25,
                       "files": {"wall": "elven_house/wall-plain", "wall_detail": "elven_house/wall"},
                       "variants": {"wall_detail": ["mannish/wall-buttress", "mannish/wall-course"]}},
    },
}
VARIANT_EDGE_TABLE = {
    "stone_house": {"base": "worked", "front": ["wall_detail"], "share": 0.5,
                    "files": {"wall": "mannish/wall", "wall_detail": "elven_house/wall"},
                    "variants": {"wall_detail": ["dwarven/wall-niche", "dwarven/wall-band"]}, "whole": [], "own": [1.0, 1.0, 1.0]},
    "wood_panel": {"base": "worked", "front": ["wall_detail"], "share": 0.5,
                   "files": {"wall": "elven_house/wall-plain", "wall_detail": "elven_house/wall"},
                   "variants": {"wall_detail": ["mannish/wall-buttress", "mannish/wall-course"]}, "whole": [], "own": [1.0, 1.0, 1.0]},
}


class PairPieceRows(unittest.TestCase):
    def setUp(self):
        held = mock.patch.object(wall_kits, "table", return_value=VARIANT_TABLE)
        held.start()
        self.addCleanup(held.stop)
        sk.use({"edges": [], "kit_table": VARIANT_EDGE_TABLE})
        self.addCleanup(sk.use, {"edges": []})

    def pair_face(self, kit, roofed):
        return dict(stone("building", kit, roofed=roofed), face_kit=kit)

    def map_of(self, index):
        h, x = "h%d" % index, "x%d" % index
        rooms = {h: room(0, 0, "INDOORS"), x: room(1, 0, "CITY")}
        inner, outer = self.pair_face("wood_panel", True), self.pair_face("stone_house", False)
        key = "%s:east|%s:west" % (h, x)
        edges = [closed(h, "east", x, "west", kit_a=inner, kit_b=outer, side_kit="stone_house", owned_by={"room": h, "by": "building"})]
        edges += [closed(h, s, kit_a=inner, outside_kit="stone_house", side_kit="stone_house", owned_by={"room": h, "by": "alone"})
                  for s in ("north", "south", "west")]
        edges += [closed(x, s) for s in ("north", "south", "west")]
        edges += [closed(x, "east", kit_a=outer, side_kit="stone_house", owned_by={"room": x, "by": "alone"})]
        return rooms, edges, key

    def bay_files(self, result, key, role):
        return {round(p.u, 1): p.mesh[4:].partition(":")[0] for p in result["pieces"].get(key, []) if p.role == role}

    def matching_file(self, outer):
        variants = VARIANT_EDGE_TABLE["stone_house"]["variants"]["wall_detail"]
        outer_variants = [wall_kits.kit_file(name) for name in variants]
        inner_variants = [wall_kits.kit_file(name) for name in VARIANT_EDGE_TABLE["wood_panel"]["variants"]["wall_detail"]]
        if outer == wall_kits.kit_file("mannish/wall"):
            return wall_kits.kit_file("elven_house/wall-plain")
        if outer in outer_variants:
            return inner_variants[outer_variants.index(outer)]
        return ""

    def test_a_pair_picks_the_same_variant_and_wall_bay_by_bay(self):
        for index in range(8):
            with self.subTest(index=index):
                rooms, edges, key = self.map_of(index)
                _, result = laid(rooms, edges, ground_of(lambda X, Y: np.full(X.shape, 10.0)))
                kit_files, lining_files = self.bay_files(result, key, sk.KIT), self.bay_files(result, key, sk.LINING)
                self.assertEqual(set(kit_files), set(lining_files))
                for u, outer in kit_files.items():
                    self.assertEqual(lining_files[u], self.matching_file(outer), u)

    def test_a_pair_whose_inside_row_has_no_detail_stops_naming_the_kit(self):
        broken_table = {**VARIANT_TABLE, "kits": {**VARIANT_TABLE["kits"],
                                                  "wood_panel": {"base": "worked", "files": {"wall": "elven_house/wall-plain"}}}}
        broken_edge = {**VARIANT_EDGE_TABLE, "wood_panel": {"base": "worked", "files": {"wall": "elven_house/wall-plain"},
                                                            "variants": {}, "share": 0.5, "whole": [], "own": [1.0, 1.0, 1.0]}}
        rooms, edges, key = self.map_of(0)
        with mock.patch.object(wall_kits, "table", return_value=broken_table):
            sk.use({"edges": [], "kit_table": broken_edge})
            self.addCleanup(sk.use, {"edges": []})
            with self.assertRaises(ValueError) as caught:
                laid(rooms, edges, ground_of(lambda X, Y: np.full(X.shape, 10.0)))
        self.assertIn("wood_panel", str(caught.exception))

    def test_a_cave_and_a_stated_dungeon_beside_a_pair_lay_their_own_module(self):
        for far, pack in (({"family": "natural"}, "cave"), ({"family": "worked", "pack": wall_kits.packs()["worked"]}, "stated")):
            with self.subTest(pack=pack):
                rooms, edges, key = self.map_of(0)
                edges[0] = dict(edges[0], kit_b=dict(self.pair_face("", True), kit="", face_kit="", cause="stone", **far))
                _, result = laid(rooms, edges, ground_of(lambda X, Y: np.full(X.shape, 10.0)))
                self.assertTrue(result["pieces"].get(key))
                self.assertTrue(sk.of_a_pair({"kit": "wood_panel"}) and sk.of_a_pair({"kit": "stone_house"}) and not sk.of_a_pair({"kit": ""}))

    def test_a_bare_outer_face_makes_both_sides_plain(self):
        sk.use({"edges": [], "kit_table": {key: {**value, "share": 1.0} for key, value in VARIANT_EDGE_TABLE.items()}})
        self.addCleanup(sk.use, {"edges": []})
        rooms = {"h": room(0, 0, "INDOORS")}
        inner = self.pair_face("wood_panel", True)
        edges = [closed("h", "east", kit_a=inner, outside_kit="stone_house", outside_bare=True, side_kit="stone_house",
                        owned_by={"room": "h", "by": "alone"})]
        edges += [closed("h", s, kit_a=inner, outside_kit="stone_house", side_kit="stone_house", owned_by={"room": "h", "by": "alone"})
                  for s in ("north", "south", "west")]
        _, result = laid(rooms, edges, ground_of(lambda X, Y: np.full(X.shape, 10.0)))
        key = "h:east|"
        self.assertEqual(set(self.bay_files(result, key, sk.KIT).values()), {wall_kits.kit_file("mannish/wall")})
        self.assertEqual(set(self.bay_files(result, key, sk.LINING).values()), {wall_kits.kit_file("elven_house/wall-plain")})


if __name__ == "__main__":
    unittest.main()
