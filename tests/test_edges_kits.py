import os
import sys
import unittest
from typing import ClassVar
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.room_rules import wall_kits, wall_packs  # noqa: E402
from bake.edges import kit_face  # noqa: E402
from bake.shared import outer_crowns  # noqa: E402
from bake.room_rules.room_facts.catalogue import SIDES  # noqa: E402
from tests.test_edges_doors import PAIR, way, world  # noqa: E402

KITS = {
    "schema": 1, "roofed": {"hall": "hall_roofed"}, "places": {}, "streets": {}, "varied_share": 0.5, "windows": {}, "solid_for_art": [], "whole_files": "../whole/", "leaves": {}, "look_leaves": {},
    "packs": {"natural": "rockpack", "worked": "hallpack"},
    "pack_stand_ins": {"natural": "rock", "worked": "hall"},
    "way_files": {"gate": "arch", "gate_open": "arch-open", "gate_rock": "arch-rock"},
    "look_gates": {"clear_half": 1.25, "clear_top": 3.0, "depth": 0.5, "models": {}},
    "retired": {"families": [], "kept_people": [], "natural": {}, "kits": {}, "looks": {}, "rules": [], "aged": [],
                "natural_face": {"worked": "rock", "rough": "rock", "people": {}, "rough_words": "cave"}},
    "kits": {
        "hall": {"base": "worked", "files": {"wall": "hall/wall", "gate": "hall/gate"}, "beside_roof": "hall_roofed"},
        "hall_roofed": {"base": "worked", "files": {"wall": "hall_roofed/wall"}},
        "delve": {"base": "natural", "files": {"wall": "delve/wall"}, "outside": "delve_out", "bare_outside": True},
        "delve_out": {"base": "natural", "files": {"wall": "delve_out/wall"}},
        "rock": {"base": "natural", "files": {"wall": "../rockpack/wall", "gate": "../rockpack/arch", "gate_open": "../rockpack/arch-open", "gate_rock": "../rockpack/arch-rock"}},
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
        with mock.patch.object(kit_face, "stated", lambda held, rid, at, narrowed=False, walled_arch=False: dict(faces.get(rid, {}))):
            kit_face.annotate(step, record)
        return record


def stands(**said):
    return {kit_face.STANDS: said}


class OneWallASide(MadeUpKits):
    def worn_by(self, got):
        return [(got[face]["kit"], got[face]["look"]) for face in ("kit_a", "kit_b")]

    def test_a_wall_with_one_walled_face_is_that_rooms(self):
        got = self.worn(side(), {"2": face(kit="hall")})
        self.assertEqual(got["owned_by"], {"room": "2", "by": "alone"})

    def test_a_hand_owns_the_wall_before_everything(self):
        got = self.worn(side(), {"1": face(kit="hall", **stands(hand=True)), "2": face(family="natural", kit="delve")})
        self.assertEqual((got["owned_by"], self.worn_by(got)), ({"room": "1", "by": "hand"}, [("hall", ""), ("hall", "")]))

    def test_a_cave_owns_the_wall_it_shares_with_a_building(self):
        got = self.worn(side(), {"1": face(kit="hall"), "2": face(family="natural", cause="cave", **stands(rock=True))})
        self.assertEqual((got["owned_by"], self.worn_by(got)), ({"room": "2", "by": "cave"}, [("", ""), ("", "")]))
        self.assertEqual(got["kit_a"]["family"], "natural")

    def test_a_building_owns_the_wall_it_shares_with_a_street(self):
        got = self.worn(side(), {"1": face(kit="hall"), "2": face(look="timber", **stands(walled=True))})
        self.assertEqual((got["owned_by"], self.worn_by(got)), ({"room": "2", "by": "building"}, [("", "timber"), ("", "timber")]))
        self.assertEqual(got["kit_a"]["of"], "2")
        self.assertNotIn("of", got["kit_b"])

    def test_a_buildings_wall_stays_whole_beside_a_place_with_a_parapet(self):
        for low in ({"low": kit_face.PARAPET_LOW}, {"low": kit_face.CREST_LOW, "crest": kit_face.EARTH_CREST}):
            for terrace, house in (("1", "2"), ("2", "1")):
                got = self.worn(side(), {terrace: face(kit="hall", **low), house: face(kit="hall", roofed=True, **stands(walled=True))})
                self.assertEqual((got["owned_by"]["by"], got["owned_by"]["room"]), ("building", house))
                self.assertFalse([name for name in low if name in got["kit_a"] or name in got["kit_b"]])
                street = self.worn(side(), {terrace: face(kit="hall", **low), house: face(kit="delve")})
                self.assertEqual({name: street["kit_a" if terrace == "1" else "kit_b"][name] for name in low}, low)

    def test_the_street_sees_the_outside_of_the_buildings_kit_and_never_its_look(self):
        got = self.worn(side(), {"1": face(), "2": face(family="natural", kit="delve", look="timber", **stands(walled=True))})
        self.assertEqual(self.worn_by(got), [("delve_out", ""), ("delve", "timber")])

    def test_a_room_that_states_its_wear_owns_the_wall_it_shares_with_one_that_states_none(self):
        got = self.worn(side(), {"1": face(), "2": face(kit="hall", **stands(says=True))})
        self.assertEqual((got["owned_by"], self.worn_by(got)), ({"room": "2", "by": "stated"}, [("hall", ""), ("hall", "")]))
        self.assertFalse(got["kit_a"]["plain"])

    def test_two_buildings_party_wall_is_the_first_buildings(self):
        faces = {"1": face(look="timber", **stands(walled=True, first=(7, "7"))), "2": face(kit="hall", **stands(walled=True, first=(3, "3")))}
        got = self.worn(side(), faces)
        self.assertEqual((got["owned_by"], self.worn_by(got)), ({"room": "2", "by": "first"}, [("hall", ""), ("hall", "")]))

    def test_a_building_that_states_its_wear_keeps_its_inner_surface_on_a_wall_another_owns(self):
        faces = {"1": face(look="timber", **stands(walled=True, says=True, first=(7, "7"))),
                 "2": face(kit="hall", **stands(walled=True, says=True, first=(3, "3")))}
        got = self.worn(side(), faces)
        self.assertEqual((got["owned_by"], self.worn_by(got)), ({"room": "2", "by": "first"}, [("", "timber"), ("hall", "")]))
        self.assertTrue(got["kit_a"]["inner"])
        self.assertNotIn("inner", got["kit_b"])

    def test_a_building_keeps_its_inner_surface_against_a_cave(self):
        faces = {"1": face(kit="hall", **stands(walled=True, says=True)), "2": face(family="natural", cause="cave", **stands(rock=True, walled=True))}
        got = self.worn(side(), faces)
        self.assertEqual((got["owned_by"]["by"], got["kit_a"]["kit"], got["kit_a"]["inner"]), ("cave", "hall", True))

    def test_a_plain_group_finish_does_not_erase_a_tunnels_own_wall_evidence(self):
        step = world({**OPEN_PAIR, "3": {}}, PAIR, terrain="INDOORS", said={"1": "Cold earthen walls."})
        patches = {"1": {"masonry": "natural", "materials": {"walls": "earth", "how": {"walls": "desc"}}},
                   "2": {"masonry": "worked"}, "3": {"masonry": "natural"}}
        with mock.patch.object(step, "resolve", side_effect=patches.get), mock.patch.object(wall_packs, "available", return_value=True), \
                mock.patch.object(kit_face.room_wear, "chosen", return_value="3"), \
                mock.patch.object(kit_face.boundary, "boundary", return_value={"kind": "stone"}):
            tunnel = kit_face.room_face(step, "1", 2, False)
        well = face(kit="hall", **stands(walled=True, says=True))
        record = side()
        kit_face.one_wall(record, tunnel, well)
        self.assertEqual((tunnel["family"], tunnel["look"]), ("natural", "earth"))
        self.assertEqual(record["owned_by"], {"room": "1", "by": "first"})
        self.assertEqual((well["inner"], well["kit"]), (True, "hall"))

    def railed_side(self, words, places, beside=(), hand=None, terrain="CITY", at="east"):
        got = self.room_face(words, places, beside, hand, terrain, at)
        return got.get("low"), got.get("crest")

    def room_face(self, words, places, beside=(), hand=None, terrain="CITY", at="east"):
        table = dict(KITS, places=places, kits=dict(KITS["kits"], white={"base": "worked", "files": {}, "rail": "vines"}))
        patch = dict({"masonry": "worked", "wall_kit": "hall"}, **({"side_kinds": hand} if hand else {}))
        step = world({"1": {}, "2": {}}, beside, terrain=terrain, said={"1": words})
        with mock.patch.object(wall_kits, "table", return_value=table), mock.patch.object(step, "resolve", return_value=patch), \
                mock.patch.object(wall_packs, "available", return_value=True), \
                mock.patch.object(kit_face.boundary, "boundary", return_value={"kind": "stone"}):
            return kit_face.room_face(step, "1", SIDES.index(at), False)

    def test_an_open_side_wears_the_rail_of_its_places_kit(self):
        here = {"": {"hall_roofed": "white"}}
        self.assertEqual(self.railed_side("A balcony over the falls.", here), (kit_face.RAIL_LOW, "vines"))
        for said, places, beside in (("A quiet court.", here, ()), ("A balcony over the falls.", {}, ()), ("A balcony over the falls.", {"": {}}, ()),
                                     ("An iron railing runs round the balcony.", here, ()), ("A balcony over the falls.", here, PAIR)):
            with self.subTest(said=said, places=places, beside=beside):
                self.assertEqual(self.railed_side(said, places, beside), (None, None))

    def test_a_hands_railing_stands_on_its_own_side_whatever_the_words_or_the_roof_say(self):
        hand = {"east": {"kind": "railing", "make": "ivy"}}
        for said, terrain in (("An iron railing runs round the balcony.", "CITY"), ("A quiet hall.", "INDOORS")):
            with self.subTest(said=said, terrain=terrain):
                self.assertEqual(self.railed_side(said, {}, hand=hand, terrain=terrain), (kit_face.RAIL_LOW, "ivy"))
                self.assertEqual(self.railed_side(said, {}, hand=hand, terrain=terrain, at="west"), (None, None))
        self.assertEqual(self.railed_side("A balcony over the falls.", {"": {"hall_roofed": "white"}}, hand=hand), (kit_face.RAIL_LOW, "ivy"))

    def test_a_hands_railing_is_kept_beside_the_faces_crest_for_the_rest_of_the_side(self):
        hand = {"east": {"kind": "railing", "make": "ivy"}}
        self.assertEqual(self.room_face("A quiet court.", {}, hand=hand)[kit_face.HAND_RAIL], {"low": kit_face.RAIL_LOW, "crest": "ivy"})
        self.assertNotIn(kit_face.HAND_RAIL, self.room_face("A balcony over the falls.", {"": {"hall_roofed": "white"}}))

    def test_a_hands_low_parapet_is_the_low_wall_on_its_own_side_only(self):
        hand = {"east": {"kind": "parapet", "height": "low"}}
        self.assertEqual(self.railed_side("A quiet street.", {}, hand=hand), (kit_face.PARAPET_LOW, None))
        self.assertEqual(self.railed_side("A quiet street.", {}, hand=hand, at="west"), (None, None))
        self.assertEqual(self.railed_side("A quiet street.", {}, hand={"east": {"kind": "parapet"}}), (None, None))

    def test_a_roofed_face_reads_another_owners_kit_as_its_own_place_wears_it(self):
        for places, wanted in (({"hall_roofed": "white"}, "white"), ({}, "hall_roofed")):
            mine = face(roofed=True, **stands(places=places))
            kit_face.read_owner(mine, face(kit="hall"), False)
            self.assertEqual(mine["kit"], wanted)

    def side_by_a_cave(self, hall, cave, hall_terrain="INDOORS"):
        step = world(OPEN_PAIR, PAIR, terrain=hall_terrain)
        patches = {"1": hall, "2": cave}
        with mock.patch.object(step, "resolve", side_effect=patches.get), mock.patch.object(wall_packs, "available", return_value=True), \
                mock.patch.object(step.layout, "frame_of", return_value="space:under"), \
                mock.patch.object(kit_face.p, "in_rock", side_effect=lambda held, rid: rid == "2"), \
                mock.patch.object(kit_face.boundary, "boundary", return_value={"kind": "stone"}):
            return kit_face.room_face(step, "1", SIDES.index("east"), False)

    def test_a_built_room_beside_a_cave_is_built_as_its_own_words_say(self):
        for own, across in (("worked", "natural"), ("natural", "worked")):
            with self.subTest(own=own, across=across):
                got = self.side_by_a_cave({"masonry": own}, {"masonry": across})
                self.assertEqual((got["family"], got["cause"]), (own, "cave"))

    def test_a_hand_gives_one_way_its_doorway_whoever_owns_the_wall(self):
        faces = {"1": face(kit="hall"), "2": face(family="natural", cause="cave", **stands(rock=True))}
        ruled = self.worn(side("open"), faces)
        self.assertEqual(ruled["owned_by"], {"room": "2", "by": "cave"})
        self.assertNotEqual((ruled.get("doorway") or {}).get("kit"), "hall")
        for hand in ({"1": {"doorway_kits": {"east": "hall"}}}, {"2": {"doorway_kits": {"west": "hall"}}}):
            with self.subTest(hand=hand):
                got = self.worn(side("open"), faces, world(OPEN_PAIR, PAIR, hand=hand))
                self.assertEqual((got["doorway"]["piece"], got["doorway"]["kit"], got["doorway"]["file"]), ("gate", "hall", wall_kits.kit_file("hall/gate")))
                self.assertEqual(got["owned_by"], ruled["owned_by"])
        other = self.worn(side("open"), faces, world(OPEN_PAIR, PAIR, hand={"1": {"doorway_kits": {"west": "hall"}}}))
        self.assertEqual(other["doorway"], ruled["doorway"])
        with self.assertRaises(ValueError):
            self.worn(side("open"), faces, world(OPEN_PAIR, PAIR, hand={"1": {"doorway_kits": {"east": "no such kit"}}}))

    def test_a_way_towards_rock_is_never_narrower_than_the_rocks_own(self):
        rock, hall = "rockpack/arch", wall_kits.kit_file("hall/gate")
        for narrow, wide, laid in ((1.5, 2.7, rock), (2.7, 2.7, hall), (3.0, 2.7, hall)):
            with self.subTest(hall=narrow, rock=wide), mock.patch.object(wall_packs, "has", return_value=True), \
                    mock.patch.object(kit_face.doorway_openings, "of", side_effect={hall: {"width": narrow}, rock: {"width": wide}}.get):
                got = self.worn(side("open", doorway_prop={"kind": "archway"}), {"1": face(kit="hall", cause="cave", **stands(across="natural", walled=True))})
                self.assertEqual(got["doorway"]["file"], laid)
                self.assertEqual((got["kit_a"]["family"], got["kit_a"]["kit"]), ("worked", "hall"))

    def test_open_ground_beside_a_cave_meets_the_caves_own_rock(self):
        got = self.side_by_a_cave({"masonry": "worked"}, {"masonry": "natural"}, hall_terrain="FIELD")
        self.assertEqual((got["family"], got["cause"]), ("natural", "cave"))

    def test_an_explicit_uncut_inside_keeps_rock_on_a_worked_shared_wall(self):
        for walls, source, description, keep in (("earth", "desc", "Cold earthen walls.", True),
                                                  ("living_rock", "stated", "Bare rock.", True),
                                                  ("earth", "building", "A passage.", False),
                                                  ("earth", "desc", "A carved passage.", False),
                                                  ("rough_stone", "desc", "A passage.", False)):
            with self.subTest(walls=walls, source=source, description=description):
                patch = {"masonry": "natural", "materials": {"walls": walls, "how": {"walls": source}}}
                uncut = kit_face.uncut_inside(patch, description)
                faces = {"1": face(family="natural", **stands(walled=True, uncut=uncut)),
                         "2": face(kit="hall", **stands(walled=True, says=True))}
                got = self.worn(side(), faces)
                self.assertEqual(got["owned_by"], {"room": "2", "by": "stated"})
                self.assertEqual(got["kit_a"]["family"], "natural" if keep else "worked")
                self.assertEqual(got["kit_a"].get("inner", False), keep)
                self.assertEqual(got["kit_b"]["kit"], "hall")

    def test_the_posts_and_the_arch_on_the_line_are_the_owners_not_the_inner_surfaces(self):
        faces = {"1": face(family="natural", kit="delve", **stands(walled=True, says=True, first=(7, "7"))),
                 "2": face(kit="hall", **stands(walled=True, says=True, first=(3, "3")))}
        got = self.worn(side(kind="opening"), faces)
        self.assertEqual((got["owned_by"]["room"], got["side_kit"]), ("2", "hall"))
        self.assertEqual((got["doorway"]["family"], got["doorway"]["kit"]), ("worked", "hall"))

    def test_a_room_that_is_no_building_has_no_inner_surface(self):
        faces = {"1": face(kit="hall", **stands(says=True)), "2": face(look="timber", **stands(walled=True, says=True))}
        got = self.worn(side(), faces)
        self.assertNotIn("inner", got["kit_a"])
        self.assertEqual(self.worn_by(got), [("", "timber"), ("", "timber")])

    def test_two_faces_of_one_wear_have_nothing_to_decide(self):
        got = self.worn(side(), {"1": face(kit="hall"), "2": face(kit="hall")})
        self.assertEqual(got["owned_by"]["by"], "group")

    def test_each_face_keeps_its_own_roof_under_the_owners_kit(self):
        got = self.worn(side(), {"1": face(roofed=True), "2": face(kit="hall", **stands(says=True))})
        self.assertEqual(self.worn_by(got), [("hall_roofed", ""), ("hall", "")])

    def test_the_owners_tint_and_palette_are_the_walls(self):
        got = self.worn(side(), {"1": face(), "2": face(kit="hall", tint=[0.5, 0.5, 0.5], palette="grey", **stands(says=True))})
        self.assertEqual((got["kit_a"]["tint"], got["kit_a"]["palette"]), ([0.5, 0.5, 0.5], "grey"))

    def test_what_a_room_stands_on_is_never_written(self):
        got = self.worn(side(), {"1": face(**stands(walled=True)), "2": face(kit="hall", **stands(says=True))})
        self.assertNotIn(kit_face.STANDS, got["kit_a"])
        self.assertNotIn(kit_face.STANDS, got["kit_b"])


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
        got = self.worn(side(), {"1": face(kit="hall"), "2": face(kit="hall")})
        self.assertEqual(got["kit_a"]["face_kit"], "hall")

    def test_a_sides_kit_is_its_one_owners_from_either_face(self):
        one = self.worn(side(), {"1": face(kit="hall"), "2": face(family="natural", kit="delve")})
        other = self.worn(side(), {"2": face(kit="hall"), "1": face(family="natural", kit="delve")})
        self.assertEqual((one["side_kit"], one["owned_by"]["room"]), ("hall", "1"))
        self.assertEqual((other["side_kit"], other["owned_by"]["room"]), ("delve", "1"))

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

    def test_a_wall_with_a_roofed_room_behind_it_is_backed_by_that_rooms_kit_and_never_the_streets_face(self):
        for behind, want in ((face(kit="hall", roofed=True), "hall"), (face(kit="hall"), "delve_out"), (face(roofed=True), "delve_out")):
            got = self.worn(side(b=""), {"1": face(family="natural", kit="delve"), "2": behind})
            self.assertEqual((got["outside_kit"], got["outside_bare"]), (want, True))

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
        with mock.patch.object(kit_face, "stated", lambda held, rid, at, narrowed=False, walled_arch=False: asked.append((rid, narrowed)) or {}):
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


class AStreetsWallByWhatStandsBehindIt(MadeUpKits):
    STREETS: ClassVar[dict] = {"kits": {"hall": {"house": "hall_house", "wall": "hall_wall"}}, "houses": ["2"]}

    def street_face(self, behind, streets=None, town_side=True):
        kits = dict(KITS["kits"], hall_house={"base": "worked", "files": {}}, hall_wall={"base": "worked", "files": {}})
        table = dict(KITS, kits=kits, streets={"": self.STREETS if streets is None else streets})
        step = world({"1": {}, "2": {}}, PAIR, terrain="CITY", said={"1": "A quiet street."})
        patch = {"masonry": "worked", "wall_kit": "hall"}
        with mock.patch.object(wall_kits, "table", return_value=table), mock.patch.object(step, "resolve", return_value=patch), \
                mock.patch.object(wall_packs, "available", return_value=True), \
                mock.patch.object(kit_face.boundary, "boundary", return_value={"kind": "stone", "town_side": town_side}), \
                mock.patch.object(kit_face.p, "walled_building", side_effect=lambda held, rid: rid in behind):
            return kit_face.room_face(step, "1", SIDES.index("east"), False)

    def test_a_kit_stated_on_a_court_side_builds_that_wall_without_a_house_behind_it(self):
        step = world({"1": {}}, terrain="CITY")
        patch = {"masonry": "worked", "wall_kits_by_side": {"north": "hall"}}
        with mock.patch.object(step, "resolve", return_value=patch), mock.patch.object(wall_packs, "available", return_value=True), \
                mock.patch.object(kit_face.boundary, "boundary", return_value={"kind": "stone"}), \
                mock.patch.object(step.layout, "frame_of", return_value="space:court") as frame:
            north = kit_face.room_face(step, "1", SIDES.index("north"), False)
            self.assertEqual((north["cause"], north["built"], north["kit"]), ("building", True, "hall"))
            self.assertEqual(kit_face.room_face(step, "1", SIDES.index("west"), False)["cause"], "stone")
            frame.return_value = kit_face.WORLD
            self.assertEqual(kit_face.room_face(step, "1", SIDES.index("north"), False)["cause"], "stone")

    def test_a_house_the_row_names_gives_its_street_wall_the_house_kit(self):
        self.assertEqual(self.street_face(("2",))["kit"], "hall_house")

    def test_a_house_the_row_does_not_name_or_the_towns_wall_alone_gives_the_plain_wall_kit(self):
        self.assertEqual(self.street_face(("2",), dict(self.STREETS, houses=["9"]))["kit"], "hall_wall")
        self.assertEqual(self.street_face(())["kit"], "hall_wall")
        self.assertTrue(self.street_face(())["town"])

    def test_a_town_without_a_row_keeps_the_peoples_kit(self):
        self.assertEqual(self.street_face(("2",), {})["kit"], "hall")


class AWayAnOuterCrownFrames(MadeUpKits):
    CROWN: ClassVar[dict] = {"space:crowned": {"opening": {"width": 2.75, "height": 3.4, "shape": "square", "depth": 0.5}}}

    def worn_way(self, space, table):
        record = side(kind="drawn", portal={"space": space, "face": "a"})
        with mock.patch.object(outer_crowns, "crowned", return_value=table):
            return self.worn(record, {"1": face(kit="timber"), "2": face(kit="timber")})

    def test_the_crowns_own_wall_frames_the_way_so_no_gate_piece_is_laid_and_the_opening_is_plain(self):
        got = self.worn_way("space:crowned", self.CROWN)["doorway"]
        self.assertEqual((got["piece"], got["file"], got["arch"]), ("", "", ""))
        self.assertEqual(got["opening"], self.CROWN["space:crowned"]["opening"])

    def test_a_way_into_another_space_keeps_its_gate(self):
        got = self.worn_way("space:other", self.CROWN)
        self.assertNotEqual(got["doorway"].get("opening"), self.CROWN["space:crowned"]["opening"])

    def test_a_crown_with_no_opening_frames_nothing(self):
        got = self.worn_way("space:crowned", {"space:crowned": {}})
        self.assertNotEqual(got["doorway"].get("opening"), self.CROWN["space:crowned"]["opening"])


if __name__ == "__main__":
    unittest.main()
