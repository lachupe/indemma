"""A marsh's water from its words (bake/water/marsh.py, FEAT.93): the reading of a SHALLOW room's description and the share of its
points that are water.

    python3 -m unittest tests.test_marsh
"""
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake.water import marsh  # noqa: E402

SOGGY = ("The ground is soft and wet beneath your feet, and with every step you sink to your ankles in the mud. There is no clear "
         "water here though, only the occasional feet-deep mudhole.")


class Readings(unittest.TestCase):
    def test_the_words_give_the_water(self):
        self.assertEqual(marsh.reading({"name": "Soggy Plains", "desc": SOGGY})[:2], (marsh.NONE_WITH_HOLES, "mudholes"),
                         "no clear water, only mudholes: a few holes")
        self.assertEqual(marsh.reading({"name": "A Dry Bog", "desc": "There is no water here at all."})[1], "none")
        self.assertEqual(marsh.reading({"name": "Bog", "desc": "Pools of black water lie between the tussocks."})[1], "pools")
        self.assertEqual(marsh.reading({"name": "Fen", "desc": "You wade knee-deep through the reeds."})[1], "open")
        self.assertEqual(marsh.reading({"name": "Marsh", "desc": "There is little open water here - mostly thick mud."})[1], "little")
        self.assertEqual(marsh.reading({"name": "Marsh", "desc": "The ground is damp, but there is very little standing water."})[1],
                         "little")
        self.assertEqual(marsh.reading({"name": "The Rushock Bog", "desc": "Reeds and rushes all around."})[:2], marsh.DEFAULT[::-1])
        share, name, quote = marsh.reading({"name": "Soggy Plains", "desc": SOGGY})
        self.assertIn("mudhole", quote, "the words it was read from are quoted")

    def test_the_share_is_about_the_water_points(self):
        J, I = np.mgrid[0:200, 0:200].astype(np.float64)
        for share in (0.12, 0.35, 0.8):
            wet = 1.0 - marsh.dry(I + 40.0, J + 90.0, share).mean()
            self.assertAlmostEqual(wet, share, delta=0.12, msg="share %.2f" % share)

    def test_the_share_blends_over_the_rooms_sides(self):
        J, I = np.mgrid[0:8, 0:32].astype(np.float64)
        field = marsh.share_field(I, J, [(0, 16, 0, 8, 0.8), (16, 32, 0, 8, 0.2)])
        row = field[4]
        self.assertGreater(row[8], 0.65, "a room's middle keeps most of its own share")
        self.assertLess(row[24], 0.35)
        self.assertLess(np.abs(np.diff(row)).max(), 0.15, "no step at the rooms' side")
        self.assertTrue(np.isnan(marsh.share_field(I, J, [(0, 2, 0, 2, 0.5)])[7, 31]), "no room reaches")

    def test_the_ground_reaches_past_the_rects_but_not_into_a_stream(self):
        J, I = np.mgrid[0:8, 0:40].astype(np.float64)
        m = marsh.reach(I, J, [(0, 16, 0, 8, 0.3)], [(24, 40, 0, 8)])
        self.assertTrue(m[4, 18], "the gap beside a marsh room is its ground")
        self.assertFalse(m[4, 25], "a stream's rect keeps its water")
        self.assertFalse(m[4, 22], "beyond REACH")

    def test_a_pond_in_a_marsh_is_a_pool_not_a_square(self):
        J, I = np.mgrid[0:16, 0:16].astype(np.float64)
        d = marsh.pond_dry(I, J, (0, 16, 0, 16))
        self.assertFalse(d[7:9, 7:9].any(), "its middle keeps its water")
        self.assertTrue(d[0, 0] and d[15, 15], "its corners are the marsh's ground")
        self.assertTrue(0.2 < d.mean() < 0.6)
        self.assertTrue(marsh.in_marsh((16, 32, 0, 16), [(0, 16, 0, 16, 0.35)]))
        self.assertFalse(marsh.in_marsh((40, 56, 0, 16), [(0, 16, 0, 16, 0.35)]))
        self.assertTrue(marsh.lone_pond((0, 16, 0, 16), [(0, 16, 0, 16), (40, 56, 0, 16)]))
        self.assertFalse(marsh.lone_pond((0, 16, 0, 16), [(0, 16, 0, 16), (16, 32, 0, 16)]), "a lake of two rooms")

    def test_the_ground_lies_at_the_water_on_a_room_s_stand(self):
        J, I = np.mgrid[0:20, 0:20].astype(np.float64)
        lift = marsh.ground_lift(I, J, [(10.0, 10.0)], 2.0)
        self.assertEqual(lift[10, 10], 0.0, "the room's floor is the water's level")
        self.assertEqual(lift[11, 11], 0.0)
        self.assertAlmostEqual(lift[10, 19], marsh.MARSH_GROUND, msg="the wet ground over the water away from it")

    def test_a_reach_is_a_marsh_s_water_by_most_of_its_rooms(self):
        midge = {"terrain": "SHALLOW", "name": "Midgewater Marshes", "marsh": 1.0}
        pool = {"terrain": "WATER", "name": "Muddy Pool"}
        self.assertTrue(marsh.is_marsh([midge] * 13 + [pool]), "Midgewater with its Muddy Pool")
        self.assertFalse(marsh.is_marsh([midge, pool]))
        self.assertFalse(marsh.is_marsh([]))

    def test_the_listing_is_the_marshes_alone(self):
        rooms = {"1": {"terrain": "SHALLOW", "name": "Soggy Plains", "desc": SOGGY, "marsh": 1.0},
                 "2": {"terrain": "FIELD", "name": "A Field", "desc": ""}, "3": {"terrain": "SHALLOW", "name": "A Brook", "marsh": 0.0}}
        self.assertEqual(list(marsh.listing(rooms)), ["1"])
        self.assertEqual(marsh.listing(rooms)["1"]["reading"], "mudholes")


def room(name, desc="", x=0, y=0, terrain="SHALLOW"):
    return {"name": name, "desc": desc, "terrain": terrain, "x": x, "y": y, "z": 0}


def value_of(rooms):
    return marsh.marshiness(rooms)


class Marshiness(unittest.TestCase):
    """The one marsh rule of a SHALLOW room (BAKE.5 M1), on made-up rooms: rules, not the map's counts."""

    def test_words_decide_before_the_water_round(self):
        got = value_of({"1": room("A Marsh"), "2": room("A Stream", x=5), "3": room("The Mudflats", "A stream runs through the marsh.", x=9)})
        self.assertEqual((got["1"], got["2"], got["3"]), (1.0, 0.0, 0.5))

    def test_the_name_is_read_before_the_description(self):
        self.assertEqual(value_of({"1": room("Small Stream", "Reeds line the muddy banks.")})["1"], 0.0)
        self.assertEqual(value_of({"1": room("A Hollow", "Reeds grow in the boggy ground.")})["1"], 1.0)

    def test_a_bank_named_for_its_water_is_read_on_into_the_description(self):
        for name in ("Stream Bank", "Overgrown River Banks", "Small Path to the River", "Brink of the Gladden River", "A Wet Riverbank"):
            self.assertEqual(value_of({"1": room(name, "The ground is soft mud by the river.")})["1"], 0.5, name)
            self.assertEqual(value_of({"1": room(name, "Pebbles lie by the river.")})["1"], 0.0, name)
        for name in ("Small River", "Ford in the River Bruinen", "The Dark Stream", "Riverbed of a Tributary"):
            self.assertEqual(value_of({"1": room(name, "The ground is soft mud by the river.")})["1"], 0.0, name)

    def test_drenched_and_damp_ground_are_wet_ground(self):
        for text in ("This piece of land is drenched with water.", "The damp ground slopes down."):
            self.assertEqual(value_of({"1": room("A Place", text)})["1"], 1.0, text)
            self.assertEqual(value_of({"1": room("Soft Grounds", text + " A river runs to the south.")})["1"], 0.5, text)
        self.assertEqual(value_of({"1": room("A Place", "The damp air hangs here.")})["1"], 0.2)

    def test_only_the_shallows_have_a_value(self):
        self.assertEqual(list(value_of({"1": room("Soggy Plains", terrain="FIELD"), "2": room("A Marsh")})), ["2"])

    def test_a_lone_pond_is_land_with_a_pool(self):
        self.assertEqual(value_of({"1": room("A Pond", "Mud and rushes round it.")})["1"], 0.2)
        self.assertEqual(value_of({"1": room("A Pond", "Mud and rushes round it."), "2": room("Lake", terrain="WATER", x=1)})["1"], 1.0)

    def test_the_shallows_round_a_room_carry_it_to_no_marsh(self):
        rooms = {"1": room("Water", "Flax grows among the weeds.")}
        for n, (x, y) in enumerate(((0, 1), (1, 0), (0, -1)), start=2):
            rooms[str(n)] = room("Water", "Flax grows among the weeds.", x=x, y=y)
        self.assertEqual(set(value_of(rooms).values()), {0.2}, "a room with shallows on three sides and no wet word of its own")

    def test_a_wet_word_the_rule_missed_counts(self):
        for text in ("It is almost a marshland.", "These leech-infested marshlands.", "Mist rises from the wet ground.",
                     "Moss crawls up and down through sinks of water.", "The stagnant surface of the water.", "The marshes go on."):
            self.assertEqual(value_of({"1": room("A Place", text)})["1"], 1.0, text)

    def test_a_roofed_or_built_room_is_no_marsh(self):
        for name in ("Half-flooded Cavern", "Flooded Armoury", "Mouth of a Culvert", "Flooded Pier", "Marshy Cave"):
            self.assertEqual(value_of({"1": room(name, "The ground is boggy and flooded.")})["1"], 0.0, name)
        self.assertEqual(value_of({"1": room("Trees in the Marshes")})["1"], 1.0, "a tree is no building")

    def test_open_water_is_no_marsh(self):
        self.assertEqual(value_of({"1": room("Sandy Shore", "A sandy beach where the water rushes in with each wave.")})["1"], 0.0)
        self.assertEqual(value_of({"1": room("Small Lake", "Frequent flooding turned the vale into a lake.")})["1"], 0.0)
        self.assertEqual(value_of({"1": room("Reedy Mere")})["1"], 0.0)
        self.assertEqual(value_of({"1": room("The Fens", "Moss grows on the floor of the old lake.")})["1"], 1.0, "a marsh on a lake's bed")

    def test_a_marsh_to_a_direction_is_the_neighbour_s(self):
        self.assertEqual(value_of({"1": room("Gully Mouth", "The trail passes between the gully and the marsh to the south.")})["1"], 0.2)
        self.assertEqual(value_of({"1": room("Gully Mouth", "A bog towards the north, scrub here.")})["1"], 0.2)
        self.assertEqual(value_of({"1": room("Humid Fields", "This part of the marshes was once a field.")})["1"], 1.0)
        self.assertEqual(value_of({"1": room("Gully Mouth", "The marsh to the south; reeds grow here.")})["1"], 1.0, "its own word as well")

    def test_a_neighbour_phrase_is_cut_but_the_room_s_own_marsh_is_kept(self):
        own = "A ridge borders this quite flat marsh to the south-east."
        self.assertEqual(value_of({"1": room("A Hollow", own)})["1"], 1.0, "the direction belongs to the ridge")
        self.assertEqual(value_of({"1": room("A Hollow", "A path runs into the marsh to the south-east.")})["1"], 0.2)
        self.assertEqual(value_of({"1": room("A Hollow", "To the north is a marsh. Scrub grows here.")})["1"], 0.2)
        self.assertEqual(value_of({"1": room("A Hollow", "South of here lies a bog. Scrub grows here.")})["1"], 0.2)

    def test_spongy_humid_and_puddles_are_the_room_s_wetness(self):
        for text in ("The ground is spongy.", "The humid soil is thick.", "Puddles hide under the weeds."):
            self.assertEqual(value_of({"1": room("A Place", text)})["1"], 1.0, text)
        self.assertEqual(value_of({"1": room("A Place", "A path joins here a spongy path to the south.")})["1"], 0.2, "a neighbour's")

    def test_a_room_is_a_marsh_s_from_a_half(self):
        self.assertTrue(marsh.is_marshy({"marsh": 0.5}) and marsh.is_marshy({"marsh": 0.8}))
        self.assertFalse(marsh.is_marshy({"marsh": 0.2}) or marsh.is_marshy({}))


class OneMarshRule(unittest.TestCase):
    """BAKE.5 M2, a ratchet at 0: the client keeps no marsh word rule; the bake's marshiness() is the only one (heights.json `marshiness`)."""

    ROOT = os.path.join(os.path.dirname(__file__), "..")

    def test_the_client_has_no_marsh_words(self):
        found = []
        for folder, _, names in os.walk(os.path.join(self.ROOT, "src")):
            for name in names:
                if name.endswith(".gd"):
                    path = os.path.join(folder, name)
                    text = open(path, encoding="utf-8").read()
                    if "MARSH_WORDS" in text:
                        found.append(path + ": MARSH_WORDS")
                    body = text.split("static func marshiness(", 1)
                    if len(body) == 2 and any(w in body[1].split("\nstatic func ", 1)[0] for w in ("WordLists", "RegEx", ".search(")):
                        found.append(path + ": marshiness() reads words")
        table = open(os.path.join(self.ROOT, "data", "vocab", "room_words.json"), encoding="utf-8").read()
        if "MARSH_WORDS" in table:
            found.append("data/vocab/room_words.json: MARSH_WORDS")
        self.assertEqual(found, [], "the marsh rule lives in bake/water/marsh.py alone")


if __name__ == "__main__":
    unittest.main()


class MarshRooms(unittest.TestCase):
    """marsh.marsh_rooms() (FIX.547): a SHALLOW room marshy enough, or open land named for a marsh; never a room whose name names a
    neighbouring marsh, nor a field with no marsh word; marsh_land() lists the open-land ones."""

    def test_marsh_rooms(self):
        from bake.water import marsh
        rooms = {1: {"terrain": "FIELD", "name": "Soggy Plains", "desc": "", "x": 0, "y": 0, "z": 0},
                 2: {"terrain": "FIELD", "name": "Edge of the Marshes", "desc": "", "x": 1, "y": 0, "z": 0},
                 3: {"terrain": "FIELD", "name": "A Dry Meadow", "desc": "The marsh to the south.", "x": 2, "y": 0, "z": 0},
                 4: {"terrain": "SHALLOW", "name": "A Bog", "desc": "Reeds stand in the mire.", "x": 3, "y": 0, "z": 0},
                 5: {"terrain": "SHALLOW", "name": "A Stream", "desc": "A brook runs over stones.", "x": 4, "y": 0, "z": 0},
                 6: {"terrain": "CAVERN", "name": "A Swampy Cave", "desc": "", "x": 5, "y": 0, "z": 0}}
        found = marsh.marsh_rooms(rooms)
        self.assertIn("1", found)
        self.assertIn("2", found)
        self.assertIn("4", found)
        self.assertNotIn("3", found)
        self.assertNotIn("5", found)
        self.assertNotIn("6", found)
        self.assertEqual("4" in marsh.marsh_land(rooms), False)


class Guard(unittest.TestCase):
    """marsh.guard(): a marsh room the shape's steps left dry keeps the noise's wet points of its rect (57 marsh reaches had none)."""

    def setUp(self):
        self.J, self.I = np.mgrid[0:24, 0:24]
        self.rects = [(8, 16, 8, 16, 0.35)]
        self.dry = marsh.dry(self.I.astype(float), self.J.astype(float), 0.35)

    def run_guard(self, wet):
        kw = np.full(wet.shape, -1, np.int64)
        levw = np.full(wet.shape, np.nan, np.float32)
        steps = {"12583": __import__("collections").Counter()}
        added = marsh.guard(wet, kw, levw, self.I, self.J, ["12583"], self.rects, self.dry, np.zeros(wet.shape, bool), {"12583": {}},
                            {"12583": 4}, np.arange(10, dtype=np.float32), {"noise": wet.copy()}, steps, (0, 24, 0, 24))
        return added, kw, levw, steps

    def test_a_dry_marsh_room_keeps_its_noise_water(self):
        wet = np.zeros((24, 24), bool)
        added, kw, levw, steps = self.run_guard(wet)
        rect = (self.I >= 8) & (self.I < 16) & (self.J >= 8) & (self.J < 16)
        self.assertEqual(added, int((rect & ~self.dry).sum()))
        self.assertGreater(added, 0)
        self.assertTrue((kw[wet] == 4).all() and (levw[wet] == 4.0).all())
        self.assertEqual(steps["12583"]["noise"], 0)
        self.assertEqual(steps["12583"]["guard"], added)

    def test_a_marsh_room_with_water_is_left_alone(self):
        wet = np.zeros((24, 24), bool)
        wet[10, 10] = True
        added, _kw, _levw, _steps = self.run_guard(wet)
        self.assertEqual(added, 0)


class PlanesGuard(unittest.TestCase):
    """marsh.planes_guard(): the planes stage's water keeps a marsh room some, at its stand's level, its bed under it."""

    def test_a_dry_marsh_rect_takes_the_noise_water(self):
        J, I = np.mgrid[0:24, 0:24]
        wet = np.zeros((24, 24), bool)
        lev = np.full((24, 24), np.nan)
        out = np.full((24, 24), 5.0)
        levels_at = np.full((24, 24), np.nan)
        levels_at[11:13, 11:13] = 2.0
        w, l, o = marsh.planes_guard(wet, lev, out, I, J, [(8, 16, 8, 16, 0.35, 2.0)], [(16, 24, 8, 16)], levels_at, 0.5)
        rect = (I >= 8) & (I < 16) & (J >= 8) & (J < 16)
        self.assertTrue(w.any() and not (w & ~rect).any())
        self.assertTrue((l[w] == 2.0).all() and (o[w] == 1.5).all())
        self.assertFalse(wet.any(), "the input is not changed")

    def test_another_rooms_water_in_the_rect_is_not_its_own(self):
        """12583 Muddy Bushes at -0.37: 4 points of 12163's water at -0.25 reach into its rect; it still takes its own."""
        J, I = np.mgrid[0:24, 0:24]
        wet = np.zeros((24, 24), bool)
        wet[8:10, 8:10] = True
        lev = np.where(wet, -0.25, np.nan)
        levels_at = np.full((24, 24), np.nan)
        levels_at[11:13, 11:13] = -0.37
        w, l, _o = marsh.planes_guard(wet, lev, np.full((24, 24), 1.0), I, J, [(8, 16, 8, 16, 0.45, -0.37)], [], levels_at, 0.5)
        self.assertGreater(int(w.sum()), 4)
        self.assertTrue((l[w & ~wet] == -0.37).all())

    def test_a_marsh_rect_with_water_is_left(self):
        J, I = np.mgrid[0:24, 0:24]
        wet = np.zeros((24, 24), bool)
        wet[8:16, 8:12] = True                 # half its rect its own water: more than TOP_UP of its noise's pools
        w, _l, _o = marsh.planes_guard(wet, np.full((24, 24), 2.0), np.full((24, 24), 5.0), I, J, [(8, 16, 8, 16, 0.35, 2.0)], [], np.full((24, 24), 2.0), 0.5)
        self.assertEqual(int(w.sum()), 32)


class PlanesGuardShare(unittest.TestCase):
    """marsh.planes_guard() (FIX.474): the quota is the room's share of its free rect, not the noise's pools in it."""

    def dry_rect(self, share, size=8):
        """A size x size rect where the marsh's noise leaves no pool at `share`, searched deterministically."""
        for i0 in range(0, 400, size):
            for j0 in range(0, 400, size):
                J, I = np.mgrid[j0:j0 + size, i0:i0 + size]
                if marsh.dry(I, J, share).all():
                    return i0, j0
        self.skipTest("no rect all dry")

    def test_a_marsh_room_where_the_noise_is_dry_still_holds_its_share(self):
        share, size = 0.35, 8
        i0, j0 = self.dry_rect(share, size)
        J, I = np.mgrid[j0 - 4:j0 + size + 4, i0 - 4:i0 + size + 4]
        wet = np.zeros(I.shape, bool)
        others = [(i0 + size, i0 + size + 4, j0, j0 + size)]
        w, l, o = marsh.planes_guard(wet, np.full(I.shape, np.nan), np.full(I.shape, 5.0), I, J, [(i0, i0 + size, j0, j0 + size, share, 3.0)],
                                     others, np.full(I.shape, np.nan), 0.5)
        rect = (I >= i0) & (I < i0 + size) & (J >= j0) & (J < j0 + size)
        taken = (I < i0 + size) | (I >= i0 + size + 4)
        self.assertGreaterEqual(int(w.sum()), int(np.ceil(marsh.TOP_UP * share * size * size)))
        self.assertFalse((w & ~rect).any())
        self.assertTrue((l[w] == 3.0).all() and (o[w] == 2.5).all())
        self.assertTrue(taken[w].all(), "none on the other rooms' water")

    def test_the_guard_never_takes_a_level_but_the_rooms_own(self):
        J, I = np.mgrid[0:24, 0:24]
        wet = np.zeros((24, 24), bool)
        wet[8:10, 8:10] = True
        lev = np.where(wet, 9.0, np.nan)             # a neighbour's water far from the room's level
        levels_at = np.full((24, 24), 9.0)           # ... and its plates' levels around: never the room's
        w, l, _o = marsh.planes_guard(wet, lev, np.full((24, 24), 20.0), I, J, [(8, 16, 8, 16, 0.45, 1.0)], [], levels_at, 0.5)
        added = w & ~wet
        self.assertTrue(added.any())
        self.assertTrue((l[added] == 1.0).all())

    def test_a_row_without_its_own_level_adds_nothing(self):
        J, I = np.mgrid[0:24, 0:24]
        w, _l, _o = marsh.planes_guard(np.zeros((24, 24), bool), np.full((24, 24), np.nan), np.full((24, 24), 5.0), I, J, [(8, 16, 8, 16, 0.35)], [],
                                       np.full((24, 24), 2.0), 0.5)
        self.assertFalse(w.any())


class OwnPoints(unittest.TestCase):
    """marsh.own_points() (FIX.474, "Keep it"): a marsh room's wet points at its own level stay its own, a neighbour's are not taken."""

    def test_own_level_points_only(self):
        J, I = np.mgrid[0:24, 0:24]
        wet = np.zeros((24, 24), bool)
        wet[9, 9] = wet[9, 10] = wet[10, 9] = True
        lev = np.full((24, 24), np.nan)
        lev[9, 9] = lev[9, 10] = -0.37
        lev[10, 9] = -0.25                     # the neighbour's water reaching in
        rows = [(8, 16, 8, 16, 0.45, -0.37, "12583"), (0, 4, 0, 4, 0.3, 1.0)]     # a row without its room is left
        out = marsh.own_points(wet, lev, I, J, rows)
        self.assertEqual([r for r, _ in out], ["12583"])
        self.assertEqual(int(out[0][1].sum()), 2)
        self.assertFalse(out[0][1][10, 9])

    def test_unclaimed_points_are_the_rooms_not_a_neighbours(self):
        """RC4: a wet point of the rect no reach claimed is the room's own, never filled from the lowest neighbouring reach (11898)."""
        J, I = np.mgrid[0:24, 0:24]
        wet = np.zeros((24, 24), bool)
        wet[9, 9] = wet[9, 10] = wet[2, 2] = True
        lev = np.full((24, 24), np.nan)
        lev[9, 9], lev[9, 10] = 1.075, -0.358   # a channel point at the river's level, unlabelled
        label = np.zeros((24, 24), np.int64)
        label[9, 9] = 0
        out = marsh.own_points(wet, lev, I, J, [(8, 16, 8, 16, 0.35, 1.075, "11898")], label)
        self.assertTrue(out[0][1][9, 10])
        self.assertFalse(out[0][1][2, 2])      # outside the rect: not the room's
        label[9, 10] = 7                        # a point another reach claimed stays that reach's
        out = marsh.own_points(wet, lev, I, J, [(8, 16, 8, 16, 0.35, 1.075, "11898")], label)
        self.assertFalse(out[0][1][9, 10])


class TopUp(unittest.TestCase):
    """planes_guard() tops a marsh room up to its noise's pools where its own are fewer than TOP_UP of them (12583: 3 of 16)."""

    def test_a_few_own_points_are_topped_up(self):
        J, I = np.mgrid[0:24, 0:24]
        wet = np.zeros((24, 24), bool)
        wet[8, 8] = True
        lev = np.where(wet, -0.37, np.nan)
        rows = [(8, 16, 8, 16, 0.45, -0.37, "12583")]
        w, l, _o = marsh.planes_guard(wet, lev, np.full((24, 24), 1.0), I, J, rows, [], np.full((24, 24), np.nan), 0.5)
        noise = (I >= 8) & (I < 16) & (J >= 8) & (J < 16) & ~marsh.dry(I.astype(float), J.astype(float), 0.45)
        self.assertGreaterEqual(int(w.sum()), int(noise.sum()))
        self.assertTrue((l[w] == -0.37).all())
