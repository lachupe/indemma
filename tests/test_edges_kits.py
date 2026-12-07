import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake import wall_kits  # noqa: E402
from bake.edges import kit_face  # noqa: E402
from tests.test_edges_doors import PAIR, way, world  # noqa: E402

KITS = {
    "schema": 1, "roofed": {"hall": "hall_roofed"}, "varied_share": 0.5, "whole_files": "../whole/", "leaves": {}, "look_leaves": {},
    "packs": {"natural": "rockpack", "worked": "hallpack"},
    "way_files": {"gate": "arch", "gate_open": "arch-open", "gate_rock": "arch-rock"},
    "look_gates": {"clear_half": 1.25, "clear_top": 3.0, "depth": 0.5, "models": {}},
    "kits": {
        "hall": {"base": "worked", "files": {"wall": "hall/wall", "gate": "hall/gate"}, "beside_roof": "hall_roofed"},
        "hall_roofed": {"base": "worked", "files": {"wall": "hall_roofed/wall"}},
        "delve": {"base": "natural", "files": {"wall": "delve/wall"}, "outside": "delve_out", "bare_outside": True},
        "delve_out": {"base": "natural", "files": {"wall": "delve_out/wall"}},
    },
}
OPEN_PAIR = {"1": {"east": way(["2"])}, "2": {"west": way(["1"])}}


def face(family="worked", kit="", look="", roofed=False, cause="building", **more):
    return {"cause": cause, "family": family, "hewn": False, "plain": not kit and not look, "built": True, "kit": kit, "roofed": roofed,
            "look": look, "tint": [1.0, 1.0, 1.0], "palette": "", "saturation": -1.0, **more}


def side(kind="closed", b="2", **more):
    made = {"key": "1:east|" + ("2:west" if b else ""), "a": "1", "dir_a": "east", "kind": kind, **more}
    if b:
        made.update(b=b, dir_b="west")
    return made


class MadeUpKits(unittest.TestCase):
    def setUp(self):
        held = mock.patch.object(wall_kits, "table", lambda: KITS)
        held.start()
        self.addCleanup(held.stop)

    def worn(self, record, faces, step=None):
        step = step or world(OPEN_PAIR, PAIR)
        with mock.patch.object(kit_face, "of", lambda held, rid, at, narrowed=False: dict(faces.get(rid, {}))):
            kit_face.annotate(step, record)
        return record


class AFaceWithNoKitOfItsOwn(MadeUpKits):
    def test_takes_the_kit_across_where_both_are_of_one_family(self):
        got = self.worn(side(), {"1": face(), "2": face(kit="hall")})
        self.assertEqual((got["kit_a"]["kit"], got["kit_a"]["kit_by"], got["kit_a"]["plain"]), ("hall", "across", False))
        self.assertNotIn("kit_by", got["kit_b"])

    def test_takes_it_as_the_kit_stands_under_a_roof_where_the_face_is_roofed(self):
        got = self.worn(side(), {"1": face(roofed=True), "2": face(kit="hall")})
        self.assertEqual(got["kit_a"]["kit"], "hall_roofed")

    def test_takes_none_from_another_family(self):
        got = self.worn(side(), {"1": face(family="natural"), "2": face(kit="hall")})
        self.assertEqual(got["kit_a"]["kit"], "")
        self.assertNotIn("kit_by", got["kit_a"])

    def test_keeps_its_own_look(self):
        got = self.worn(side(), {"1": face(look="timber"), "2": face(kit="hall")})
        self.assertEqual((got["kit_a"]["kit"], got["kit_a"]["look"]), ("", "timber"))

    def test_a_face_with_a_kit_never_changes_it(self):
        got = self.worn(side(), {"1": face(family="natural", kit="delve"), "2": face(kit="hall")})
        self.assertEqual((got["kit_a"]["kit"], got["kit_b"]["kit"]), ("delve", "hall"))


class TheKitASideIsDrawnIn(MadeUpKits):
    def test_one_walled_face_gives_the_side_its_kit(self):
        got = self.worn(side(), {"2": face(kit="hall")})
        self.assertEqual(got["side_kit"], "hall")
        self.assertNotIn("kit_a", got)

    def test_a_face_beside_a_roofed_one_is_drawn_in_the_kit_its_row_names_for_that(self):
        got = self.worn(side(), {"1": face(kit="hall"), "2": face(kit="hall_roofed", roofed=True)})
        self.assertEqual(got["kit_a"]["face_kit"], "hall_roofed")
        self.assertEqual(got["kit_b"]["face_kit"], "hall_roofed")
        self.assertEqual(got["side_kit"], "hall_roofed")

    def test_a_face_beside_an_unroofed_one_is_drawn_in_its_own_kit(self):
        got = self.worn(side(), {"1": face(kit="hall"), "2": face(family="natural", kit="delve")})
        self.assertEqual(got["kit_a"]["face_kit"], "hall")

    def test_two_kits_on_one_side_give_the_same_side_kit_from_either_face(self):
        one = self.worn(side(), {"1": face(kit="hall"), "2": face(family="natural", kit="delve")})
        other = self.worn(side(), {"2": face(kit="hall"), "1": face(family="natural", kit="delve")})
        self.assertEqual(one["side_kit"], other["side_kit"])
        self.assertIn(one["side_kit"], ("hall", "delve"))

    def test_a_side_with_no_walled_face_has_no_kit_facts(self):
        got = self.worn(side(), {})
        self.assertEqual(sorted(got), sorted(side()))

    def test_a_way_up_or_down_has_no_kit_facts(self):
        got = self.worn(side(kind="vertical"), {"1": face(kit="hall"), "2": face(kit="hall")})
        self.assertEqual(sorted(got), sorted(side(kind="vertical")))


class ThePackAFaceFallsTo(MadeUpKits):
    def test_natural_rock_falls_to_the_cave_pack(self):
        got = self.worn(side(), {"1": face(family="natural", cause="cave")})
        self.assertEqual(got["kit_a"]["pack"], "rockpack")

    def test_a_kit_of_natural_rock_falls_to_the_cave_pack_whatever_the_family(self):
        got = self.worn(side(), {"1": face(kit="delve")})
        self.assertEqual(got["kit_a"]["pack"], "rockpack")

    def test_a_stated_dungeon_falls_to_the_dungeon_pack(self):
        got = self.worn(side(), {"1": face(walls="dungeon")})
        self.assertEqual(got["kit_a"]["pack"], "hallpack")

    def test_a_worked_face_with_nothing_stated_falls_to_no_pack(self):
        got = self.worn(side(), {"1": face(kit="hall")})
        self.assertEqual(got["kit_a"]["pack"], "")


class TheOutsideOfAWall(MadeUpKits):
    def test_a_wall_with_no_room_across_names_the_kit_of_its_outside(self):
        got = self.worn(side(b=""), {"1": face(family="natural", kit="delve")})
        self.assertEqual((got["outside_kit"], got["outside_bare"]), ("delve_out", True))

    def test_a_kit_with_no_outside_of_its_own_is_its_own_outside_and_is_not_bare(self):
        got = self.worn(side(b=""), {"1": face(kit="hall")})
        self.assertEqual((got["outside_kit"], got["outside_bare"]), ("hall", False))

    def test_a_roofed_face_with_no_kit_still_has_an_outside(self):
        got = self.worn(side(b=""), {"1": face(roofed=True)})
        self.assertEqual(got["outside_kit"], "")

    def test_an_unroofed_face_with_no_kit_has_none(self):
        self.assertNotIn("outside_kit", self.worn(side(b=""), {"1": face()}))

    def test_a_wall_between_two_rooms_has_no_outside(self):
        got = self.worn(side(), {"1": face(family="natural", kit="delve")})
        self.assertNotIn("outside_kit", got)
        self.assertNotIn("outside_bare", got)


class ARoomTheMapCallsIndoorsUnderTheSky(MadeUpKits):
    def step(self, terrain, walled):
        step = world(OPEN_PAIR, PAIR, terrain={"1": terrain})
        held = mock.patch.object(kit_face.p, "walled_building", lambda w, rid: walled)
        held.start()
        self.addCleanup(held.stop)
        return step

    def test_is_marked_on_the_record_it_leads(self):
        self.assertTrue(self.worn(side(), {}, self.step("INDOORS", False))["outdoors_a"])

    def test_is_not_marked_where_it_is_a_walled_building(self):
        self.assertNotIn("outdoors_a", self.worn(side(), {}, self.step("INDOORS", True)))

    def test_is_not_marked_on_other_terrain(self):
        self.assertNotIn("outdoors_a", self.worn(side(), {}, self.step("CITY", False)))

    def test_only_the_leading_room_marks_it(self):
        step = world(OPEN_PAIR, PAIR, terrain={"2": "INDOORS"})
        with mock.patch.object(kit_face.p, "walled_building", lambda w, rid: False):
            self.assertNotIn("outdoors_a", self.worn(side(), {}, step))


class AWayThatNarrows(MadeUpKits):
    def narrowed(self, kind, terrain):
        step = world(OPEN_PAIR, PAIR, terrain=terrain)
        return kit_face.narrows(step, side(kind=kind))

    def test_a_tunnel_meeting_a_cavern_narrows_from_either_end(self):
        self.assertTrue(self.narrowed("open", {"1": "TUNNEL", "2": "CAVERN"}))
        self.assertTrue(self.narrowed("opening", {"1": "CAVERN", "2": "TUNNEL"}))

    def test_two_of_a_kind_do_not(self):
        self.assertFalse(self.narrowed("open", {"1": "CAVERN", "2": "CAVERN"}))
        self.assertFalse(self.narrowed("open", {"1": "TUNNEL", "2": "TUNNEL"}))

    def test_a_closed_or_drawn_side_does_not(self):
        self.assertFalse(self.narrowed("closed", {"1": "TUNNEL", "2": "CAVERN"}))
        self.assertFalse(self.narrowed("drawn", {"1": "TUNNEL", "2": "CAVERN"}))

    def test_a_narrowing_way_asks_each_face_for_its_wall_even_where_the_side_is_open(self):
        asked = []
        step = world(OPEN_PAIR, PAIR, terrain={"1": "TUNNEL", "2": "CAVERN"})
        with mock.patch.object(kit_face, "of", lambda held, rid, at, narrowed=False: asked.append((rid, narrowed)) or {}):
            kit_face.annotate(step, side(kind="open"))
        self.assertEqual(asked, [("1", True), ("2", True)])


class AnEasedStep(MadeUpKits):
    def eased(self, kind):
        step = world(OPEN_PAIR, PAIR)
        dict.__getitem__(step.layout.rooms, "1")["eased"] = ["2"]
        return self.worn(side(kind=kind), {}, step)

    def test_is_marked_on_a_way(self):
        for kind in ("open", "opening", "drawn"):
            self.assertTrue(self.eased(kind)["eased"], kind)

    def test_is_not_marked_on_a_wall(self):
        for kind in ("closed", "void"):
            self.assertNotIn("eased", self.eased(kind), kind)


if __name__ == "__main__":
    unittest.main()
