import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.room_rules import wall_kits  # noqa: E402
from bake.edges import doorway_openings, kit_face  # noqa: E402
from tests.test_edges_doors import PAIR, world  # noqa: E402
from tests.test_edges_kits import OPEN_PAIR, face, side  # noqa: E402

KITS = {
    "schema": 1, "roofed": {}, "places": {}, "varied_share": 0.5, "windows": {}, "solid_for_art": [], "whole_files": "../whole/", "leaves": {}, "look_leaves": {}, "wide_open_ways": False,
    "packs": {"natural": "rockpack", "worked": "hallpack"},
    "way_files": {"gate": "arch", "gate_open": "arch-open", "gate_rock": "arch-rock"},
    "look_gates": {"clear_half": 1.25, "clear_top": 3.0, "depth": 0.5, "models": {"planked": "wallkits/planked/gate"}},
    "kits": {
        "hall": {"base": "worked", "files": {"wall": "hall/wall", "gate": "hall/gate"}},
        "bare": {"base": "worked", "files": {"wall": "bare/wall"}},
        "bower": {"base": "worked", "leaf": "none", "files": {"wall": "bower/wall", "gate": "bower/gate", "gate_open": "bower/gate-open"}},
        "lodge": {"base": "worked", "files": {"wall": "lodge/wall", "gate": "lodge/gate", "gate_open": "lodge/gate-open"},
                  "own_leaf": {"file": "lodge/leaf", "size": [1.0, 2.0, 0.25]}},
        "ruin": {"base": "worked", "files": {"wall": "ruin/wall", "gate": "ruin/gate"},
                 "variants": {"gate": ["ruin/gate-a", "ruin/gate-b", "../whole/Fallen_Gate"]}},
        "den": {"base": "natural", "files": {"wall": "den/wall", "gate": "den/gate"}},
        "delved": {"base": "worked", "files": {"wall": "delved/wall", "gate": "delved/gate", "gate_hewn": "delved/gate-wide"},
                   "variants": {"gate": ["delved/gate-b"], "gate_hewn": ["delved/gate-wide-b"]}},
        "grove": {"base": "worked", "files": {"wall": "grove/wall", "gate": "grove/gate", "gate_hewn": "grove/gate-wide", "gate_open": "grove/gate-open"},
                  "own_leaf": {"file": "grove/leaf", "size": [1.0, 2.0, 0.25]}},
        "delve": {"base": "natural", "files": {"wall": "delve/wall"}},
    },
}
OPENINGS = {
    "wallkits/hall/gate": {"width": 2.0, "height": 3.0, "shape": "arch", "depth": 0.5},
    "wallkits/ruin/gate-a": {"width": 1.5, "height": 2.5, "shape": "open", "depth": 0.25},
    "wallkits/ruin/gate-b": {"width": 1.75, "height": 2.5, "shape": "open", "depth": 0.25},
    "whole/Fallen_Gate": {"width": 1.25, "height": 2.0, "shape": "open"},
    "wallkits/planked/gate": {"width": 2.25, "height": 3.25, "shape": "square", "depth": 0.5},
}
PACK_FILES = {("rockpack", "gate"), ("rockpack", "gate_rock"), ("hallpack", "gate")}
DOOR = {"family": "", "look": "", "named": "door", "flags": []}


class MadeUpWays(unittest.TestCase):
    pack_files = PACK_FILES

    def setUp(self):
        for held in (mock.patch.object(wall_kits, "table", lambda: KITS), mock.patch.object(doorway_openings, "table", lambda: OPENINGS),
                     mock.patch.object(kit_face, "pack_has", lambda pack, piece: (pack, piece) in self.pack_files)):
            held.start()
            self.addCleanup(held.stop)

    def way(self, a=None, b=None, kind="opening", **more):
        record = side(kind=kind, **more)
        if a:
            record["kit_a"] = a
        if b:
            record["kit_b"] = b
        kits = [str(held.get("kit", "")) for held in (a or {}, b or {})]
        record.setdefault("side_kit", min([kit for kit in kits if kit], default=""))
        return record

    def stands(self, *args, **more):
        return kit_face.doorway(self.way(*args, **more))


class ADoorInAKitWall(MadeUpWays):
    def test_stands_in_the_kits_own_gate_with_the_opening_measured_on_it(self):
        got = self.stands(face(kit="hall"), face(kit="hall"), door=DOOR)
        self.assertEqual((got["piece"], got["file"], got["kit"], got["of"]), ("gate", "wallkits/hall/gate", "hall", "gate"))
        self.assertEqual(got["opening"], {"width": 2.0, "height": 3.0, "shape": "arch", "depth": 0.5})
        self.assertEqual(got["drawn"], "wallkits/hall/gate")

    def test_takes_the_gate_of_the_kit_across_where_its_own_face_has_none(self):
        got = self.stands(face(kit="bare"), face(kit="hall"), door=DOOR, side_kit="bare")
        self.assertEqual((got["file"], got["kit"]), ("wallkits/hall/gate", "hall"))

    def test_falls_to_the_pack_its_face_names_where_no_kit_has_a_gate(self):
        got = self.stands(face(walls="dungeon"), door=DOOR)
        self.assertEqual((got["piece"], got["file"], got["kit"]), ("gate", "hallpack/arch", ""))

    def test_has_no_piece_where_neither_kit_look_nor_pack_has_one(self):
        got = self.stands(face(kit="bare"), door=DOOR)
        self.assertEqual(got, {"piece": "", "file": "", "family": "worked", "kit": "", "arch": ""})

    def test_never_takes_the_gate_of_a_kit_of_another_family(self):
        got = self.stands(face(family="natural", cause="cave"), face(kit="hall"), door=DOOR)
        self.assertEqual((got["family"], got["file"]), ("natural", "rockpack/arch"))


class AWayCutInLivingRock(MadeUpWays):
    def file(self, a, b, **more):
        return self.stands(a, b, **more)["file"]

    def test_keeps_the_rocks_width_when_its_wall_is_dressed(self):
        cut = face(kit="delved", hewn=True)
        self.assertEqual(self.file(cut, cut, door=DOOR), "wallkits/delved/gate-wide-b")
        self.assertEqual(self.file(cut, cut, kind="open", narrows=True), "wallkits/delved/gate-wide-b")

    def test_a_built_wall_of_the_same_kit_keeps_its_own_gate(self):
        built = face(kit="delved")
        self.assertEqual(self.file(built, built, door=DOOR), "wallkits/delved/gate-b")
        self.assertEqual(self.file(built, built), "wallkits/delved/gate-b")

    def test_the_room_that_owns_the_wall_says_whether_it_is_cut(self):
        for owner, wanted in (("1", "wallkits/delved/gate-wide-b"), ("2", "wallkits/delved/gate-b")):
            made = self.file(face(kit="delved", hewn=True), face(kit="delved"), door=DOOR, owned_by={"room": owner, "by": "first"})
            self.assertEqual(made, wanted)

    def test_a_kit_with_no_wide_gate_keeps_the_one_it_has(self):
        cut = face(kit="hall", hewn=True)
        self.assertEqual(self.file(cut, cut, door=DOOR), "wallkits/hall/gate")

    def test_a_house_beside_rock_grows_no_wider_than_the_rock(self):
        built = face(kit="delved", across="natural")
        self.assertEqual(self.file(built, face(family="natural", cause="cave"), door=DOOR, owned_by={"room": "1", "by": "first"}), "wallkits/delved/gate-b")

    def test_an_open_arch_keeps_the_rocks_width_too_and_stays_an_open_arch(self):
        cut = face(kit="grove", hewn=True)
        got = self.stands(cut, cut, arch={"kind": "elven_open"})
        self.assertEqual((got["piece"], got["file"], got["of"]), ("gate_open", "wallkits/grove/gate-wide", "gate_hewn"))
        self.assertEqual(self.file(cut, cut, door=DOOR), "wallkits/grove/gate-wide")

    def test_an_open_arch_in_a_built_wall_keeps_its_own(self):
        built = face(kit="grove")
        self.assertEqual(self.file(built, built, arch={"kind": "elven_open"}), "wallkits/grove/gate-open")
        cut = face(kit="grove", hewn=True)
        for owner, wanted in (("1", "wallkits/grove/gate-wide"), ("2", "wallkits/grove/gate-open")):
            made = self.file(cut, built, arch={"kind": "elven_open"}, owned_by={"room": owner, "by": "first"})
            self.assertEqual(made, wanted)

    def test_an_open_arch_with_no_wide_gate_keeps_the_one_it_has(self):
        cut = face(kit="bower", hewn=True)
        self.assertEqual(self.file(cut, cut, arch={"kind": "elven_open"}), "wallkits/bower/gate-open")

    def test_the_setting_widens_open_ways_and_no_door(self):
        built = face(kit="delved")
        with mock.patch.dict(KITS, wide_open_ways=True):
            self.assertEqual(self.file(built, built), "wallkits/delved/gate-wide-b")
            self.assertEqual(self.file(built, built, door=DOOR), "wallkits/delved/gate-b")


class ADressedRoomInRock(unittest.TestCase):
    def test_is_still_cut_in_rock_and_a_built_one_is_not(self):
        self.assertTrue(kit_face.cut_in_rock({"masonry": "worked", "dressed": True}))
        self.assertTrue(kit_face.cut_in_rock({"masonry": "natural", "hewn": True}))
        self.assertFalse(kit_face.cut_in_rock({"masonry": "worked"}))


class ADoorThatIsTheWallItself(MadeUpWays):
    def piece(self, **door):
        return self.stands(face(kit="hall"), face(kit="hall"), kind="drawn", door={**DOOR, **door})["piece"]

    def test_a_door_made_of_wall_furniture_or_cloth_stands_in_no_gate(self):
        for made in ("wall", "furniture", "cloth"):
            self.assertEqual(self.piece(family=made), "", made)

    def test_a_door_that_only_looks_of_cloth_stands_in_none(self):
        self.assertEqual(self.piece(look="cloth"), "")

    def test_a_door_that_looks_barred_stands_in_its_gate(self):
        self.assertEqual(self.piece(look="barred"), "gate")

    def test_a_rock_door_named_as_a_wall_stands_in_none_and_one_named_a_door_in_its_gate(self):
        self.assertEqual(self.piece(family="rock", named="wall"), "")
        self.assertEqual(self.piece(family="rock", named="door"), "gate")

    def test_a_door_no_seam_shows_stands_in_none(self):
        self.assertEqual(self.piece(flags=list(kit_face.p.SEAMLESS_DOOR)), "")
        self.assertEqual(self.piece(flags=list(kit_face.p.SEAMLESS_DOOR)[:1]), "gate")


class AWayWithADoorwayProp(MadeUpWays):
    def test_a_standing_archway_prop_takes_the_kits_gate(self):
        got = self.stands(face(kit="hall"), face(kit="hall"), doorway_prop={"kind": "archway", "dropped": False})
        self.assertEqual((got["piece"], got["file"], got["arch"]), ("gate", "wallkits/hall/gate", "wallkits/hall/gate"))

    def test_a_client_arch_leaves_the_gap_for_room_arches(self):
        for extra in ({"doorway_prop": {"kind": "portcullis", "dropped": False}},
                      {"doorway_prop": {"kind": "archway", "dropped": False}, "arch": {"kind": "ruin", "bars": False}},
                      {"doorway_prop": {"kind": "archway", "dropped": False}, "arch": {"kind": "timber", "bars": False}},
                      {"doorway_prop": {"kind": "archway", "dropped": False}, "arch": {"kind": "kit", "bars": True}}):
            got = self.stands(face(kit="hall"), face(kit="hall"), **extra)
            self.assertEqual((got["piece"], got["file"], got["arch"]), ("", "", "wallkits/hall/gate"))

    def test_a_dropped_prop_leaves_the_kit_its_gate(self):
        got = self.stands(face(kit="hall"), face(kit="hall"), doorway_prop={"name": "arch", "dropped": True})
        self.assertEqual(got["piece"], "gate")

    def test_a_door_keeps_its_gate_beside_a_prop(self):
        got = self.stands(face(kit="hall"), face(kit="hall"), door=DOOR, doorway_prop={"name": "arch"})
        self.assertEqual(got["piece"], "gate")


class AMouth(MadeUpWays):
    def test_a_way_that_narrows_takes_the_packs_rock_gate(self):
        got = self.stands(face(family="natural", cause="cave"), narrows=True)
        self.assertEqual((got["piece"], got["file"], got["of"]), ("gate_rock", "rockpack/arch-rock", "gate_rock"))

    def test_a_side_whose_closure_says_mouth_is_one_too(self):
        got = self.stands(face(family="natural", cause="cave"), closure_b={"kind": "rock", "mouth": True})
        self.assertEqual(got["piece"], "gate_rock")

    def test_a_mouth_comes_before_a_door(self):
        got = self.stands(face(family="natural", cause="cave"), narrows=True, door=DOOR)
        self.assertEqual(got["piece"], "gate_rock")

    def test_a_kit_with_no_rock_gate_gives_its_plain_gate_to_the_mouth(self):
        got = self.stands(face(family="natural", kit="den", cause="cave"), narrows=True)
        self.assertEqual((got["piece"], got["file"], got["of"]), ("gate_rock", "wallkits/den/gate", "gate"))

    def test_a_pack_with_no_rock_gate_gives_the_mouth_its_gate(self):
        self.pack_files = {("hallpack", "gate")}
        got = self.stands(face(walls="dungeon"), narrows=True)
        self.assertEqual((got["piece"], got["file"]), ("gate", "hallpack/arch"))


class AKitWithAnOpenArch(MadeUpWays):
    def test_stands_its_open_arch_only_where_the_arch_is_read_as_open(self):
        got = self.stands(face(kit="bower"), face(kit="bower"), arch={"kind": "elven_open"})
        self.assertEqual((got["piece"], got["file"], got["of"]), ("gate_open", "wallkits/bower/gate-open", "gate_open"))

    def test_stands_nothing_in_a_way_with_no_door_and_no_such_arch(self):
        got = self.stands(face(kit="bower"), face(kit="bower"), arch={"kind": "timber"})
        self.assertEqual((got["piece"], got["file"], got["arch"]), ("", "", "wallkits/bower/gate"))

    def test_a_door_in_a_kit_that_hangs_no_leaf_is_left_to_the_room(self):
        got = self.stands(face(kit="bower"), face(kit="bower"), door=DOOR)
        self.assertEqual((got["piece"], got["file"], got["of"]), ("client", "wallkits/bower/gate", "gate"))

    def test_a_door_in_a_kit_that_hangs_a_leaf_stands_in_its_gate(self):
        got = self.stands(face(kit="lodge"), face(kit="lodge"), door=DOOR)
        self.assertEqual(got["piece"], "gate")


class AWayWithNoDoor(MadeUpWays):
    def test_a_kits_own_gate_stands_in_an_opening_a_drawn_way_and_an_open_one(self):
        for kind in ("opening", "drawn", "open"):
            self.assertEqual(self.stands(face(kit="hall"), face(kit="hall"), kind=kind)["piece"], "gate", kind)

    def test_a_packs_gate_stands_only_in_an_open_way_beside_stone(self):
        worn = face(walls="dungeon")
        self.assertEqual(self.stands(worn, kind="opening")["piece"], "")
        self.assertEqual(self.stands(worn, kind="open")["piece"], "")
        self.assertEqual(self.stands(worn, kind="open", closure_a={"kind": "stone"})["piece"], "gate")
        self.assertEqual(self.stands(worn, kind="opening", closure_a={"kind": "stone"})["piece"], "")

    def test_a_way_with_no_piece_still_names_the_arch_it_could_take(self):
        got = self.stands(face(walls="dungeon"), kind="opening")
        self.assertEqual((got["arch"], got["kit"], got["family"]), ("hallpack/arch", "", "worked"))


class ALooksGate(MadeUpWays):
    def test_a_built_look_is_named_by_its_look_and_has_the_built_gates_opening(self):
        got = self.stands(face(look="wattle"), door=DOOR)
        self.assertEqual((got["piece"], got["file"], got["drawn"]), ("gate", "look/wattle/gate", ""))
        self.assertEqual(got["opening"], {"width": 2.5, "height": 3.0, "shape": "square", "depth": 0.5})

    def test_the_built_gates_width_is_twice_its_clear_half_to_the_centimetre(self):
        uneven = {**KITS, "look_gates": {**KITS["look_gates"], "clear_half": 1.2549}}
        with mock.patch.object(wall_kits, "table", lambda: uneven):
            self.assertEqual(self.stands(face(look="wattle"), door=DOOR)["opening"]["width"], 2.51)

    def test_a_look_whose_gate_is_a_model_has_the_models_opening(self):
        got = self.stands(face(look="planked"), door=DOOR)
        self.assertEqual((got["file"], got["drawn"]), ("look/planked/gate", "wallkits/planked/gate"))
        self.assertEqual(got["opening"], {"width": 2.25, "height": 3.25, "shape": "square", "depth": 0.5})

    def test_a_kits_gate_comes_before_a_looks(self):
        got = self.stands(face(look="wattle"), face(kit="hall"), door=DOOR)
        self.assertEqual(got["file"], "wallkits/hall/gate")

    def test_a_stated_look_comes_before_a_kit_worn_only_as_the_fallback(self):
        got = self.stands(face(look="wattle"), face(kit="hall", fallback=True), door=DOOR)
        self.assertEqual((got["file"], got["kit"]), ("look/wattle/gate", ""))

    def test_a_stated_look_frames_the_door_also_where_the_fallback_kits_room_owns_the_side(self):
        got = self.stands(face(look="wattle", inner=True), face(kit="hall", fallback=True), door=DOOR, owned_by={"room": "2", "by": "cave"})
        self.assertEqual((got["file"], got["kit"]), ("look/wattle/gate", ""))

    def test_the_owners_stated_kit_keeps_its_gate_across_a_look(self):
        got = self.stands(face(look="wattle", inner=True), face(kit="hall"), door=DOOR, owned_by={"room": "2", "by": "cave"})
        self.assertEqual(got["file"], "wallkits/hall/gate")

    def test_a_look_worn_as_the_fallback_gives_way_to_a_kits_gate(self):
        got = self.stands(face(look="wattle", fallback=True), face(kit="hall", fallback=True), door=DOOR)
        self.assertEqual(got["file"], "wallkits/hall/gate")

    def test_the_look_of_a_cave_face_comes_before_a_buildings(self):
        got = self.stands(face(look="wattle"), face(look="planked", cause="cave"), door=DOOR)
        self.assertEqual(got["file"], "look/planked/gate")

    def test_a_look_gives_no_rock_gate_to_a_mouth(self):
        self.pack_files = set()
        got = self.stands(face(look="wattle"), narrows=True)
        self.assertEqual((got["piece"], got["file"]), ("gate", "look/wattle/gate"))


class AKitWhoseGateVaries(MadeUpWays):
    def test_one_way_always_stands_in_the_same_variant_and_its_opening_is_that_variants(self):
        seen = set()
        for n in range(40):
            key = "%d:east|%d:west" % (n, n + 1)
            got = self.stands(face(kit="ruin"), face(kit="ruin"), door=DOOR, key=key)
            again = self.stands(face(kit="ruin"), face(kit="ruin"), door=DOOR, key=key)
            self.assertEqual(got, again)
            self.assertEqual((got["piece"], got["of"], got["kit"]), ("gate", "gate", "ruin"))
            self.assertEqual(got["opening"], doorway_openings.of(got["file"]))
            self.assertTrue(got["opening"], got["file"])
            seen.add(got["file"])
        self.assertEqual(seen, {"wallkits/ruin/gate-a", "wallkits/ruin/gate-b", "whole/Fallen_Gate"})

    def test_a_piece_the_kit_does_not_own_never_varies(self):
        got = self.stands(face(kit="ruin"), face(family="natural", cause="cave"), narrows=True, key="3:east|4:west")
        self.assertEqual(got["file"], "rockpack/arch-rock")


class TheFamilyAWayIsBuiltIn(MadeUpWays):
    def test_a_cave_face_decides_before_a_building_and_a_building_before_stone(self):
        cave = face(family="natural", cause="cave")
        house = face(kit="hall", cause="building")
        stone = face(family="natural", cause="stone")
        self.assertEqual(self.stands(house, cave)["family"], "natural")
        self.assertEqual(self.stands(stone, house)["family"], "worked")
        self.assertEqual(self.stands(stone)["family"], "natural")


class WhatARecordIsGiven(MadeUpWays):
    def annotated(self, record, faces):
        with mock.patch.object(kit_face, "stated", lambda held, rid, at, narrowed=False, walled_arch=False: dict(faces.get(rid, {}))):
            kit_face.annotate(world(OPEN_PAIR, PAIR), record)
        return record

    def test_a_closed_side_has_no_doorway_and_still_the_one_a_climb_would_take(self):
        got = self.annotated(side(kind="closed"), {"1": face(family="natural", cause="cave")})
        self.assertNotIn("doorway", got)
        self.assertEqual((got["climb_doorway"]["piece"], got["climb_doorway"]["file"]), ("gate_rock", "rockpack/arch-rock"))

    def test_a_climbs_doorway_ignores_the_door_and_the_prop_of_the_side(self):
        got = self.annotated(side(kind="drawn", door={**DOOR, "family": "wall"}, doorway_prop={"name": "arch"}), {"1": face(kit="hall"), "2": face(kit="hall")})
        self.assertEqual(got["doorway"]["piece"], "")
        self.assertEqual((got["climb_doorway"]["piece"], got["climb_doorway"]["file"]), ("gate", "wallkits/hall/gate"))

    def test_a_climbs_doorway_stands_where_a_client_arch_is_the_doorway_of_the_side(self):
        got = self.annotated(side(kind="drawn", doorway_prop={"kind": "portcullis", "dropped": False}), {"1": face(kit="hall"), "2": face(kit="hall")})
        self.assertEqual(got["doorway"]["piece"], "")
        self.assertEqual(got["climb_doorway"]["piece"], "gate")

    def test_an_unmapped_exit_through_a_wall_is_given_a_doorway_as_an_opening(self):
        got = self.annotated(side(kind="void", b="", exit_a=True), {"1": face(kit="hall")})
        self.assertEqual(got["doorway"]["piece"], "gate")

    def test_a_void_side_with_no_exit_is_given_none(self):
        self.assertNotIn("doorway", self.annotated(side(kind="void", b=""), {"1": face(kit="hall")}))

    def test_a_side_with_no_walled_face_is_given_neither(self):
        got = self.annotated(side(kind="open"), {})
        self.assertNotIn("doorway", got)
        self.assertNotIn("climb_doorway", got)


if __name__ == "__main__":
    unittest.main()
