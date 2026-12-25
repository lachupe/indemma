"""bake/surface/road_surfaces.py (FEAT.248): a road room's surface and condition by its reading, its ways' words (data/vocab/road_words.json), a
street's floor, the road along it, its area's sure vote, its terrain; the cells round a road take its surface; unmapped words are counted,
never guessed."""
import collections
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import cover_codecs as cc  # noqa: E402
from bake.surface import road_surfaces as rs  # noqa: E402

WORDS = rs.load_words()


def lc3(surface, condition="unknown", quote="the road"):
    return {"road": {"surface": [surface, condition, 0.9, quote]}}


def path(text, quote=""):
    return {"features": [["ground", "path", text, "stated", quote]]}


class Words(unittest.TestCase):
    def test_the_tickets_kinds_from_their_words(self):
        for text, surface in (("old grassy road", "grassy"), ("wheel-rutted cart track", "rutted"), ("broken old paving", "broken"),
                              ("white stone road", "white_stone"), ("gravel path", "gravel"), ("stony trail", "stony"),
                              ("old cobblestone road", "cobbles"), ("paved road", "paved"), ("packed dirt trail", "dirt"),
                              ("muddy path", "mud"), ("narrow beach", "sand"), ("weed-grown trail", "grassy")):
            self.assertEqual(rs.words_say(text, WORDS)[0], surface, text)

    def test_stones_beside_a_way_are_no_stony_road(self):
        for text in ("stone-bordered path", "track edged with small white stones", "path winding between the boulders", "unpaved trail",
                     "faint path to the ruin"):
            self.assertNotIn(rs.words_say(text, WORDS)[0], ("stony", "paved", "white_stone", "broken"), text)

    def test_conditions(self):
        for text, condition in (("overgrown trail", "overgrown"), ("well-kept road", "kept"), ("worn trail", "worn"),
                                ("crumbling paving", "ruined"), ("a road in a state of neglect", "overgrown")):
            self.assertEqual(rs.words_say(text, WORDS)[1], condition, text)

    def test_every_listed_kind_is_a_codec_kind(self):
        _ignore, surfaces, conditions = WORDS
        self.assertTrue({k for k, _p in surfaces} <= set(cc.ROAD_SURFACES) - {"unknown"})
        self.assertTrue({k for k, _p in conditions} <= set(cc.ROAD_CONDITIONS))


class StreetSurface(unittest.TestCase):
    def test_only_a_plain_flags_street_turns_to_its_peoples_stone(self):
        for people in rs.STREET_PEOPLE:
            self.assertEqual(rs.street_surface("flags", {"culture": people}), people)
        for said in ("cobbles", "broken", "sandstone", "earth"):
            for people in rs.STREET_PEOPLE:
                self.assertEqual(rs.street_surface(said, {"culture": people}), said)

    def test_dark_squared_stones_are_their_own_surface_and_plain_squared_stones_are_setts(self):
        self.assertEqual(rs.words_say("paved road of dark squared stones", WORDS)[0], "dark_setts")
        self.assertEqual(rs.words_say("a road of squared stones", WORDS)[0], "setts")
        self.assertEqual(rs.words_say("dark roads leave the square", WORDS)[0], None)
        self.assertEqual(rs.words_say("Large square stones that have turned grey and dark green", WORDS)[0], "setts")
        found = rs.own_road("ROAD", lc3("paved", "worn", "dark stones cut into squares"), path("paved road of dark squared stones"), None, WORDS)
        self.assertEqual(found, ("dark_setts", "worn", "reading"))

    def test_the_surface_number_fits_its_four_bits_and_none_is_still_zero(self):
        self.assertLessEqual(len(cc.ROAD_SURFACES), cc.ROAD_SURFACE_MASK + 1)
        self.assertEqual(cc.ROAD_SURFACES[0], "unknown")
        self.assertEqual(cc.ROAD_SURFACES.index("dark_setts"), cc.ROAD_SURFACE_MASK)
        self.assertEqual(cc.ROAD_SURFACES.count("dark_setts"), 1)
        s, c = cc.split_road(cc.set_road(cc.pack_region(1, 0, 1.0, 0), cc.ROAD_SURFACES.index("dark_setts"), 3))
        self.assertEqual((int(s), int(c)), (cc.ROAD_SURFACE_MASK, 3))
        self.assertEqual(int(cc.split_road(cc.pack_region(1, 0, 1.0, 0))[0]), 0)

    def test_a_people_without_paving_or_no_people_leaves_flags(self):
        for materials in ({"culture": "mannish"}, {"culture": "numenorean"}, {}, {"culture": ""}):
            self.assertEqual(rs.street_surface("flags", materials), "flags")


class OwnRoad(unittest.TestCase):
    def test_the_reading_first_then_the_words(self):
        self.assertEqual(rs.own_road("ROAD", lc3("paved", "ruined"), path("dirt track"), None, WORDS), ("paved", "ruined", "reading"))
        self.assertEqual(rs.own_road("ROAD", lc3("unknown"), path("dirt track"), None, WORDS), ("dirt", None, "words"))
        self.assertEqual(rs.own_road("ROAD", lc3("unknown", quote="the cobbled road"), None, None, WORDS)[::2], ("cobbles", "words"))

    def test_a_stated_stone_floor_paves_a_country_way(self):
        # rule 3b: "The ground in front of the entrance is covered with huge tiles" (a castle gate's ROAD room): its own stone, not a neighbour's earth
        stated = {"floor": "flagstones", "state": "ruined", "how": {"floor": "stated"}}
        self.assertEqual(rs.own_road("ROAD", None, None, None, WORDS, materials=stated), ("flagstones", "ruined", "floor"))
        self.assertEqual(rs.own_road("FOREST", None, None, None, WORDS, materials={"floor": "marble", "how": {"floor": "stated"}})[::2],
                         ("white_stone", "floor"))
        implied = {"floor": "flagstones", "how": {"floor": "implied"}}
        self.assertEqual(rs.own_road("ROAD", None, None, None, WORDS, materials=implied), (None, None, None), "only a stated floor paves")
        self.assertEqual(rs.own_road("ROAD", None, path("dirt track"), None, WORDS, materials=stated)[::2], ("dirt", "words"),
                         "the way's own words come first")

    def test_unmapped_words_are_counted_not_guessed(self):
        census = {}
        self.assertEqual(rs.own_road("FIELD", None, path("a small trail"), None, WORDS, census), (None, None, None))
        self.assertEqual(census["unmapped"], collections.Counter({"a small trail": 1}))

    def test_a_street_takes_its_floors_stone_else_flagstones(self):
        self.assertEqual(rs.own_road("CITY", None, None, "flags", WORDS), ("flagstones", None, "street"))
        self.assertEqual(rs.own_road("CITY", None, None, "cobbles", WORDS), ("setts", None, "street"))
        self.assertEqual(rs.own_road("CITY", None, None, None, WORDS), ("flagstones", None, "street"))

    def test_road_rooms(self):
        self.assertTrue(rs.is_road_room({"terrain": "ROAD"}, None, None))
        self.assertTrue(rs.is_road_room({"terrain": "FIELD", "road_exit": True}, None, None))
        self.assertTrue(rs.is_road_room({"terrain": "FIELD", "name": "An Overgrown Trail"}, None, None))
        self.assertTrue(rs.is_road_room({"terrain": "FOREST", "name": "Woods"}, path("deer trail"), None))
        self.assertFalse(rs.is_road_room({"terrain": "FIELD", "name": "A Meadow"}, None, None))
        self.assertFalse(rs.is_road_room({"terrain": "INDOORS"}, None, None))


class Decide(unittest.TestCase):
    def rooms(self, chain, terrain="ROAD", area="a"):
        ids = list(chain)
        return {r: {"terrain": terrain, "area": area, "exits": [x for x in (ids[i - 1] if i else None, ids[i + 1] if i + 1 < len(ids) else None) if x]}
                for i, r in enumerate(ids)}

    def test_a_silent_room_takes_the_nearest_along_its_road(self):
        rooms = self.rooms("abcde")
        own = {"a": ("paved", "kept", "reading"), "b": (None, None, None), "c": (None, None, None), "d": (None, None, None),
               "e": ("dirt", None, "words")}
        out = rs.decide(rooms, own)
        self.assertEqual(out["b"], ("paved", "kept", "road"))
        self.assertEqual(out["d"][::2], ("dirt", "road"))

    def test_then_a_sure_area_vote_then_the_terrain(self):
        rooms = {r: {"terrain": "ROAD", "area": "a", "exits": []} for r in "abcdx"}
        own = {"a": ("gravel", None, "words"), "b": ("gravel", None, "words"), "c": ("stony", None, "words"), "x": (None, None, None)}
        self.assertEqual(rs.decide(rooms, own)["x"][::2], ("gravel", "area"))
        own = {"a": ("gravel", None, "words"), "x": (None, None, None)}       # one room is no area's vote
        self.assertEqual(rs.decide(rooms, own)["x"], (rs.TERRAIN_DEFAULT["ROAD"], rs.CONDITION_DEFAULT["country"], "terrain"))

    def test_a_street_and_a_country_road_never_lend_to_each_other(self):
        rooms = self.rooms("ab")
        rooms["b"]["terrain"] = "CITY"
        out = rs.decide(rooms, {"a": ("dirt", None, "words"), "b": ("cobbles", None, "street")})
        self.assertEqual(out["b"], ("cobbles", rs.CONDITION_DEFAULT["street"], "street"))


class Cells(unittest.TestCase):
    def test_the_cells_round_a_road_take_its_surface_and_no_further(self):
        roads = {"r": ("paved", "worn", "reading"), "s": ("dirt", "kept", "words")}
        out = rs.cells([("r", (5, 5), -10), ("s", (12, 5), -10)], roads, (20, 20))
        paved = (cc.ROAD_SURFACES.index("paved"), cc.ROAD_CONDITIONS.index("worn"))
        self.assertEqual(out[(5, 5)], paved)
        self.assertEqual(out[(7, 7)], paved)
        self.assertNotIn((5, 5 + rs.SPREAD + 1), out)
        self.assertEqual(out[(12, 5)][0], cc.ROAD_SURFACES.index("dirt"))

    def test_the_cover_texel_keeps_its_road_bits(self):
        roads = {"r": ("cobbles", "ruined", "reading")}
        (s, c), = [v for k, v in rs.cells([("r", (0, 0), -1)], roads, (1, 1)).items()]
        t = cc.set_road(cc.pack_region(cc.B["heath"], cc.B["grass"], 0.7, cc.PATCH_PLAIN), s, c)
        self.assertEqual([int(x) for x in cc.split_road(t)], [cc.ROAD_SURFACES.index("cobbles"), cc.ROAD_CONDITIONS.index("ruined")])
        self.assertEqual(int(cc.split_region(t)[0]), cc.B["heath"])


if __name__ == "__main__":
    unittest.main()
