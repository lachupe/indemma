"""tools/landform_facts.py (landform audit 2026-10-31, C1 and F2): the readings' relief cliff and drop rows and the
landform verdicts as height hints, on made-up rooms.

- a relief cliff or drop on a side WITH a way: a rise across that exit (++ or the cliff_height), its way from the words
  or the landform, not halved by a slope row beside it; on a side with NO way: a blocked cliff row of the sides layer;
  with no compass side: counted only;
- a landform ring (ravine 2.4 under, ridge 1.5 over...): a rise and an order of its size to each compass neighbour,
  none to a neighbour of the same group, to water from a low room, on a way up or down, or where the way's own row is
  of an equal or better basis, or says the other way (any basis); a context landform written held;
- a compass word of a name ('the South Downs') is no side; a cliff the words leave open goes the room's own rises row
  that side, else falls from high ground; a way quoted level beside a cliff row keeps the cliff off the way.

    python3 -m unittest tests.test_landform_facts
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)  # the project, for the package bake
from bake.inputs import landform_facts as lf  # noqa: E402
from bake.inputs import readings_sides as rs  # noqa: E402
from bake.facts import terrain_facts as tf  # noqa: E402


def room(name, terrain, x, y, exs):
    return dict(name=name, desc="", area="A", server=name, terrain=terrain, x=x, y=y, z=0, at=[x, y, 0],
                ex={d: t[0] for d, t in exs.items()}, exs=exs, xf={d: set() for d in exs})


def reading(landform=None, rises=(), features=(), elevation=None):
    verdicts = {}
    if landform:
        verdicts["landform"] = list(landform)
    if elevation:
        verdicts["elevation"] = list(elevation)
    return {"verdicts": verdicts, "rises": [list(r) for r in rises], "features": [list(f) for f in features]}


def facts_of(mm, readings):
    keys = {i: "k%d" % i for i in mm}
    facts, info = tf.reading_facts(set(keys.values()), mm, keys, readings, "tiny")
    return {f["id"]: f for f in facts}, info


class Relief(unittest.TestCase):
    def setUp(self):
        # 1 in the middle; 2 north, 3 east, 4 south; nothing west.
        self.mm = {1: room("Ledge", "MOUNTAINS", 0, 0, {"n": [2], "e": [3], "s": [4]}),
                   2: room("North", "MOUNTAINS", 0, 1, {"s": [1]}),
                   3: room("East", "MOUNTAINS", 1, 0, {"w": [1]}),
                   4: room("South", "MOUNTAINS", 0, -1, {"n": [1]})}

    def test_drop_on_a_way_is_a_storey_sized_rise(self):
        facts, _ = facts_of(self.mm, {1: reading(features=[("relief", "drop", "south, abrupt", "stated", "falls off")])})
        self.assertEqual(facts["rr:k1>k4"]["kind"], "rise")
        self.assertAlmostEqual(facts["rr:k1>k4"]["value"], -4.6)       # k4 stands 4.6 under k1
        self.assertEqual(facts["ro:k4>k1"]["value"], 1.0)

    def test_cliff_way_from_words_then_landform_and_its_height(self):
        r = reading(features=[("relief", "cliff", "north, a rocky cliff up to the peak", "stated", "reaching up"),
                              ("relief", "cliff", "east", "stated", "a cliff"),
                              ("relief", "cliff_height", "low", "stated", "a low cliff")],
                    landform=("cliff_top", "stated", "at the top"))
        facts, _ = facts_of(self.mm, {1: r})
        self.assertAlmostEqual(facts["rr:k1>k2"]["value"], 2.4)        # up, by its words; low
        self.assertAlmostEqual(facts["rr:k1>k3"]["value"], -2.4)       # unsaid: from a cliff top it falls
        unsaid = reading(features=[("relief", "cliff", "east", "stated", "a cliff")])
        self.assertAlmostEqual(facts_of(self.mm, {1: unsaid})[0]["rr:k1>k3"]["value"], 4.6)   # a face rising

    def test_a_slope_row_beside_does_not_halve_the_cliff(self):
        r = reading(rises=[("south", "-", "stated", "the path goes down")],
                    features=[("relief", "drop", "south", "stated", "a sheer drop")])
        self.assertAlmostEqual(facts_of(self.mm, {1: r})[0]["rr:k1>k4"]["value"], -4.6)

    def test_no_way_is_a_blocked_cliff_row_and_no_side_is_counted(self):
        r = reading(features=[("relief", "cliff", "west, sheer", "stated", "a sheer cliff"),
                              ("relief", "cliff", "north", "stated", "a cliff"),
                              ("relief", "drop", "above", "implied", "fell"),
                              ("relief", "cliff", "south", "guess", "maybe")])
        rows = lf.blocked_rows(r)
        self.assertEqual([row[:4] for row in rows], [["blocked", "west", "cliff", "stated"],
                                                     ["blocked", "north", "cliff", "stated"]])
        self.assertEqual(lf.no_side(r), 1)
        keys = {i: "k%d" % i for i in self.mm}
        rooms, report = rs.plan(self.mm, keys, {"k1": r}, {})
        self.assertEqual(rooms["k1"]["boundaries"], {"west": "rock"})   # north has a way: the rise holds it
        self.assertEqual(report["rows"]["relief cliff/drop sides read as a blocked cliff row"], 2)
        _, info = facts_of(self.mm, {1: r})
        self.assertEqual(info["counts"]["relief cliff/drop with no compass side (waits for a sides reading)"], 1)

    def test_the_excepted_side_is_no_side(self):
        self.assertEqual(lf.sides_of('drops on all sides but north'), [])
        self.assertEqual(lf.sides_of('steep drop-off all round except south'), [])
        self.assertEqual(lf.sides_of('north, all sides but east'), ['n'])

    def test_a_name_is_no_side(self):
        self.assertEqual(lf.sides_of("southwest, edge of the South Downs"), [])
        self.assertEqual(lf.sides_of("North and west"), ["n", "w"])
        self.assertEqual(lf.sides_of("the cliff to the south"), ["s"])

    def test_unsaid_cliff_goes_the_room_own_way_or_falls_from_high_ground(self):
        cliff = ("relief", "cliff", "east", "stated", "the high cliff wall")
        own = reading(rises=[("east", "--", "implied", "no way down")], features=[cliff])
        self.assertAlmostEqual(facts_of(self.mm, {1: own})[0]["rr:k1>k3"]["value"], -4.6)
        high = reading(elevation=("high", "stated", "high up"), features=[cliff])
        self.assertAlmostEqual(facts_of(self.mm, {1: high})[0]["rr:k1>k3"]["value"], -4.6)

    def test_a_way_quoted_level_beside_a_cliff(self):
        r = reading(rises=[("east", "=", "stated", "this rocky plateau")],
                    features=[("relief", "cliff", "east", "stated", "a cliff")])
        facts, info = facts_of(self.mm, {1: r})
        self.assertEqual(facts["rr:k1>k3"]["value"], 0.0)              # the cliff runs beside the way
        self.assertEqual(info["counts"]["relief rows on a way quoted level (the cliff runs beside it)"], 1)

    def test_own_blocked_row_wins_the_side(self):
        r = reading(features=[("blocked", "west", "hedge", "stated", "a hedge"),
                              ("relief", "cliff", "west", "stated", "a cliff")])
        self.assertEqual(lf.blocked_rows(r), [])


class Ring(unittest.TestCase):
    def setUp(self):
        self.mm = {1: room("Ravine", "HILLS", 0, 0, {"n": [2], "e": [3], "s": [4], "w": [5], "u": [6]}),
                   2: room("Rim", "HILLS", 0, 1, {"s": [1]}),
                   3: room("Ravine east", "HILLS", 1, 0, {"w": [1]}),
                   4: room("Stream", "WATER", 0, -1, {"n": [1]}),
                   5: room("Rim west", "HILLS", -1, 0, {"e": [1]}),
                   6: room("Above", "HILLS", 0, 0, {"d": [1]})}

    def test_ravine_under_its_ring(self):
        readings = {1: reading(landform=("ravine", "stated", "a deep ravine")),
                    3: reading(landform=("gorge", "implied", "the gorge")),
                    5: reading(rises=[("east", "=", "stated", "level with the ravine")])}
        facts, _ = facts_of(self.mm, readings)
        self.assertAlmostEqual(facts["rr:k1>k2"]["value"], 2.4)
        self.assertEqual(facts["ro:k1>k2"]["value"], 2.4)              # the order holds the ring's size
        self.assertNotIn("rr:k1>k3", facts)                           # the next ravine room: same group
        self.assertNotIn("rr:k1>k4", facts)                           # the water lies lower still
        self.assertEqual(facts["rr:k1>k5"]["value"], 0.0)              # the way's own stated row wins
        self.assertNotIn("rr:k1>k6", facts)                           # a way up: no ring

    def test_ridge_over_and_context_held(self):
        facts, _ = facts_of(self.mm, {2: reading(landform=("ridge", "stated", "a narrow ridge")),
                                      5: reading(landform=("valley_floor", "context", "near:x"))})
        self.assertAlmostEqual(facts["rr:k1>k2"]["value"], 1.5)        # k2 over k1
        self.assertTrue(facts["rr:k1>k5"].get("held"))
        self.assertAlmostEqual(facts["rr:k1>k5"]["value"], -1.0)

    def test_no_ring_against_the_way_own_rows(self):
        readings = {1: reading(landform=("summit", "stated", "atop a tall hill")),
                    2: reading(landform=("plateau", "stated", "a plateau")),
                    3: reading(rises=[("west", "-", "context", "near:x")]),
                    5: reading(landform=("cliff_foot", "implied", "at the base"))}
        facts, _ = facts_of(self.mm, readings)
        self.assertAlmostEqual(facts["rr:k1>k2"]["value"], -2.4)       # a summit stands over a plateau beside it
        self.assertAlmostEqual(facts["rr:k1>k3"]["value"], 1.5)        # k3 says it stands over k1: the ring yields
        self.assertTrue(facts["rr:k1>k3"].get("held"))
        self.assertAlmostEqual(facts["rr:k1>k5"]["value"], -2.4)       # the summit's ring
        self.assertEqual(facts["rr:k1>k5"]["from"], "landform")

    def test_elevation_ring_without_a_landform(self):
        facts, _ = facts_of(self.mm, {2: reading(elevation=("peak", "stated", "the very top"))})
        self.assertAlmostEqual(facts["rr:k1>k2"]["value"], 1.5)

    def test_hillside_gentle_toward_its_side(self):
        r = reading(landform=("hillside", "stated", "a hillside"),
                    features=[("relief", "rises_toward", "north", "stated", "climbing north")])
        facts, _ = facts_of(self.mm, {1: r})
        self.assertAlmostEqual(facts["rr:k1>k2"]["value"], 1.0)
        self.assertEqual(facts["ro:k1>k2"]["value"], 0.5)
        self.assertNotIn("rr:k1>k5", facts)


if __name__ == "__main__":
    unittest.main()
