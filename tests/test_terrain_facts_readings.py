"""Checks the `reading` source of tools/terrain_facts.py (TODO Y.1, archive: readings-proposals/heights.md (git tag docs-archive-2026-10-21)): the room
readings' heights as soft facts weighed by the reader's basis, `context` written held, lore and guess not used.

- the weights and the bake's ranking (under the hand and the map's exits; over the old word cues; Pandora ranks nothing);
- a made-up map: rises from both rooms counted once, the better basis kept, a contradiction left out, a `near:`
  naming another way dropped, a level `*` row, a storey, `drop_below`, peaks and valleys, a river read low by context
  held for decision D2, a cliff side as a cue;
- the no-change guarantee: no shipped area switches the source on, the shipped facts hold none of it, an area not
  switched on gives the same output with the readings loaded as without, and the bake never applies a held fact;
- with the map ($(tools/store_paths.py map), skipped without it): a few rooms of the misty block by key.

    python3 -m unittest tests.test_terrain_facts_readings
"""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)  # the project, for the package bake
import terrain_facts as tf  # noqa: E402
import world_bake  # noqa: E402
from bake import paths as store_paths  # noqa: E402  (the default map, S1)

MAP = store_paths.map_path()


def room(name, terrain, x, y, exs, server, desc=""):
    return dict(name=name, desc=desc, area="A", server=server, terrain=terrain, x=x, y=y, z=0,
                ex={d: t[0] for d, t in exs.items()}, exs=exs, xf={d: set() for d in exs})


def reading(rises=(), elevation=None, stance=None, features=()):
    verdicts = {}
    if elevation:
        verdicts["elevation"] = list(elevation)
    if stance:
        verdicts["stance"] = [stance, "stated", "x"]
    return {"verdicts": verdicts, "rises": [list(r) for r in rises], "features": [list(f) for f in features]}


def made_up():
    mm = {
        1: room("Foot of the Hill", "FIELD", 0, 0, {"n": [2], "e": [4], "w": [6]}, "1"),
        2: room("Hillside", "HILLS", 0, 1, {"s": [1], "n": [3]}, "2"),
        3: room("Hilltop", "HILLS", 0, 2, {"s": [2], "u": [5]}, "3"),
        4: room("Meadow", "FIELD", 1, 0, {"w": [1], "e": [7]}, "4"),
        5: room("Treetop", "FOREST", 0, 2, {"d": [3]}, "5"),
        6: room("The River", "WATER", -1, 0, {"e": [1]}, "6"),
        7: room("Far Meadow", "FIELD", 2, 0, {"w": [4]}, "7"),
    }
    keys = {i: "mume:%d" % i for i in mm}
    readings = {
        # 1 -> 2 north: both rooms say it climbs; 1 quotes (stated), 2 leans on its neighbour (context)
        1: reading([("north", "+", "stated", "the hill rises to the north"), ("east", "=", "context", "near:Hillside"),
                    ("west", "-", "lore", "rivers lie low")],
                   elevation=("low", "implied", "at the foot of the hill")),
        2: reading([("south", "-", "context", "near:Foot of the Hill"), ("north", "++", "implied", "a steep climb")]),
        # 3: a peak; up into a tree is a storey
        3: reading([("south", "--", "stated", "the slope falls away"), ("up", "++", "stated", "climb the oak")],
                   elevation=("peak", "stated", "the top of the hill"),
                   features=[("blocked", "west", "cliff", "stated", "a sheer cliff drops to the west")]),
        # 4: a level "*" row; it contradicts 7 about the way between them
        4: reading([("*", "=", "stated", "the meadow is flat all around"), ("east", "+", "stated", "the land rises east")]),
        5: reading([("down", "--", "context", "exit:down")], stance="aloft_tree",
                   features=[("height", "drop_below", "high", "stated", "far below you")]),
        6: reading([("east", "+", "context", "near:Foot of the Hill")], elevation=("low", "context", "terrain:WATER")),
        7: reading([("west", "+", "stated", "the meadow climbs west")], elevation=("high", "guess")),
    }
    return mm, keys, readings


class Weights(unittest.TestCase):
    def test_sigma_by_basis(self):
        self.assertEqual(tf.READING_SIGMA, {"stated": 0.8, "compared": 0.8, "implied": 1.2, "context": 1.5})
        self.assertEqual(tf.READING_HELD, {"context"})
        self.assertEqual(tf.GRADE_UNITS, {"++": 4.6, "+": 1.5, "+~": 0.75, "=": 0.0, "-~": -0.75, "-": -1.5, "--": -4.6})
        self.assertIn("reading", tf.SOURCES)

    def test_bake_rank(self):
        rank = world_bake.SOURCE_RANK
        self.assertEqual(sorted(rank, key=rank.get), ["hand", "exits", "exit_desc", "reading", "room_desc"])

    def test_bake_keeps_an_order_as_a_bound(self):
        src = open(os.path.join(ROOT, "bake/area_solve.py"), encoding="utf-8").read()
        self.assertIn('("flow", "river", "way", "order")', src)


class MadeUp(unittest.TestCase):
    def setUp(self):
        self.mm, self.keys, self.readings = made_up()
        mask = {self.keys[i] for i in (1, 2, 3, 4, 5, 6)}
        facts, self.info = tf.reading_facts(mask, self.mm, self.keys, self.readings, "rev", "tiny")
        self.by_id = {f["id"]: f for f in facts}

    def test_rise_from_both_rooms_once_the_better_basis(self):
        f = self.by_id["rr:mume:1>mume:2"]
        self.assertEqual((f["kind"], f["value"], f["basis"], f["sigma"], f["source"]), ("rise", 1.5, "stated", 0.8, "reading"))
        self.assertNotIn("held", f)
        self.assertIn("the hill rises to the north", f["evidence"])
        self.assertTrue(f["evidence"].startswith("mume:1 north"), "the kept row's quote comes first")

    def test_orientation_and_implied(self):
        f = self.by_id["rr:mume:2>mume:3"]          # 2 says north ++ (implied), 3 says south -- (stated): 3 is higher
        self.assertEqual((f["value"], f["basis"], f["sigma"]), (4.6, "stated", 0.8))

    def test_storey_kept_out_of_the_terrain(self):
        f = self.by_id["rr:mume:3>mume:5"]
        self.assertEqual((f["kind"], f["value"], f["basis"]), ("storey", 4.6, "stated"))
        drop = self.by_id["rr:drop:mume:3>mume:5"]
        self.assertEqual((drop["kind"], drop["value"]), ("storey", 9.2))

    def test_context_is_held_and_lore_dropped(self):
        f = self.by_id["rr:mume:1>mume:6"]           # only 6's context row (1's west row is lore)
        self.assertEqual((f["value"], f["basis"], f["held"]), (-1.5, "context", True))
        self.assertIn("near:Foot of the Hill = the east room", f["evidence"])
        self.assertGreaterEqual(self.info["counts"]["rows of basis lore (not used)"], 1)

    def test_near_naming_another_way_is_dropped(self):
        # 1's east row leans on "Hillside", which is its north room: no fact for 1 -> 4 from that row; 4's own row
        # is the level "*" one (stated)
        f = self.by_id["rr:mume:1>mume:4"]
        self.assertEqual((f["value"], f["basis"]), (0.0, "stated"))
        self.assertEqual(self.info["counts"]["context rows whose reference is another way (not used)"], 1)

    def test_contradiction_goes_to_the_queue(self):
        self.assertNotIn("rr:mume:4>mume:7", self.by_id)
        pair = [(c["a"], c["b"]) for c in self.info["contradictions"]]
        self.assertEqual(pair, [("mume:4", "mume:7")])

    def test_peak_valley_and_the_rivers(self):
        self.assertEqual(self.by_id["rr:peak:mume:3"]["value"], tf.PEAK_VALUE)
        self.assertNotIn("held", self.by_id["rr:valley:mume:1"])
        river = self.by_id["rr:valley:mume:6"]
        self.assertTrue(river["held"])
        self.assertIn("D2", river["held_why"])
        self.assertNotIn("rr:peak:mume:7", self.by_id, "a guess is not used (and 7 is outside the mask)")

    def test_order_beside_each_rise(self):
        # the user's correction: the ORDER a quote states is near-hard, the amount soft
        o = self.by_id["ro:mume:1>mume:2"]
        self.assertEqual((o["kind"], o["a"], o["b"], o["value"], o["order"], o["tier"], o["rise"]),
                         ("order", "mume:1", "mume:2", 0.5, "hard", "exit", "rr:mume:1>mume:2"))
        self.assertEqual(self.by_id["ro:mume:2>mume:3"]["value"], 1.0, "a ++ keeps a margin of 1.0")
        held = self.by_id["ro:mume:6>mume:1"]
        self.assertEqual((held["order"], held["held"]), ("soft", True))
        self.assertFalse([i for i in self.by_id if i.startswith("ro:") and self.by_id[i]["kind"] != "order"])
        self.assertNotIn("ro:mume:1>mume:4", self.by_id, "a level rise gives no order")

    def test_long_range_from_a_quote(self):
        mm, keys, readings = made_up()
        readings[4]["features"].append(["view", "north", "a hilltop", "stated", "you stand below the hilltop"])
        facts, _ = tf.reading_facts({keys[4]}, mm, keys, readings, "rev", "tiny")
        far = [f for f in facts if f.get("tier") == "long"]
        self.assertEqual([(f["a"], f["b"], f["held"]) for f in far], [("mume:4", "mume:3", True)])
        self.assertEqual(tf.release_long(far, "soft+long")[0].get("held"), None)

    def test_cliff_side_is_a_cue(self):
        cues = [c for c in self.info["cues"] if c["key"] == "mume:3"]
        self.assertEqual([(c["side"], c["sense"], c["steep"]) for c in cues], [("west", "low", True)])

    def test_validates(self):
        facts = list(self.by_id.values())
        keyset = set(self.keys.values())
        self.assertEqual(tf.validate(facts, keyset, {"tiny": {self.keys[i] for i in (1, 2, 3, 4, 5, 6)}}), [])

    def test_held_facts_are_no_sign_conflict(self):
        held = dict(self.by_id["rr:mume:1>mume:6"])
        other = dict(held, id="x", value=2.0, held=False, source="pandora")
        del other["held"]
        self.assertEqual(tf.sign_conflicts([held, other]), [])


class NoChange(unittest.TestCase):
    def test_no_shipped_area_switches_it_on(self):
        with open(os.path.join(ROOT, "data/world/pandora_areas.json"), encoding="utf-8") as handle:
            areas = json.load(handle)["areas"]
        self.assertEqual([a["name"] for a in areas if "readings" in a], [])

    def test_shipped_facts_hold_none(self):
        with open(os.path.join(ROOT, "data/world/terrain_facts.json"), encoding="utf-8") as handle:
            facts = json.load(handle)["facts"]
        self.assertFalse([f["id"] for f in facts if f["source"] == "reading" or f.get("held")])

    def test_an_area_not_switched_on_is_the_same(self):
        mm, k, match = tf.synthetic()
        bake = os.path.join(ROOT, "data/world/bake.json")
        hand = {"schema": 1, "facts": [], "veto": [], "height": {}}
        readings = {1: reading([("north", "++", "stated", "a steep climb north")], elevation=("peak", "stated", "x"))}
        plain, _ = tf.generate(mm, k, match, [{"name": "tiny", "step": 2.0}], hand, bake, None, "a" * 40)
        loaded, _ = tf.generate(mm, k, match, [{"name": "tiny", "step": 2.0}], hand, bake, None, "a" * 40,
                                readings=readings)
        self.assertEqual(json.dumps(plain, sort_keys=True), json.dumps(loaded, sort_keys=True))
        on, report = tf.generate(mm, k, match, [{"name": "tiny", "step": 2.0, "readings": "soft"}], hand, bake, None,
                                 "a" * 40, readings=readings)
        self.assertEqual(report["problems"], [])
        mine = [f for f in on["facts"] if f["source"] == "reading"]
        rise = "rr:%s>%s" % tuple(sorted((k[1], k[2])))
        self.assertEqual(sorted(f["id"] for f in mine), sorted(["ro:%s>%s" % (k[1], k[2]), rise, "rr:peak:" + k[1]]))
        self.assertEqual(on["areas"]["tiny"]["readings"], {"mode": "soft", "held": 0, "contradictions": 0})
        self.assertEqual([f for f in on["facts"] if f["source"] != "reading"], plain["facts"])

    def test_bake_never_applies_a_held_fact(self):
        generated = {"facts": [{"id": "b", "area": "x", "source": "reading", "held": True},
                               {"id": "a", "area": "x", "source": "reading"},
                               {"id": "c", "area": "y", "source": "pandora"},
                               {"id": "d", "area": "x", "source": "pandora"}]}
        taken, held = world_bake.area_facts(generated, "x")
        self.assertEqual(([f["id"] for f in taken], held), (["a"], 2))     # Pandora seeds only: none of its facts


@unittest.skipUnless(os.path.exists(MAP), "needs the map %s" % MAP)
class MistyBlock(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from bake import pandora_match as pm
        cls.mm = pm.load_mmapper(MAP)
        cls.keys = pm.overlay_keys(cls.mm, pm.file_hash(MAP, "sha256"))
        with open(os.path.join(ROOT, "data/world/pandora_match.json"), encoding="utf-8") as handle:
            mask = json.load(handle)["areas"]["misty-block"]["mask"]
        readings = tf.load_readings(cls.mm, os.path.join(ROOT, "data/world/readings"))
        facts, cls.info = tf.reading_facts(mask, cls.mm, cls.keys, readings, "rev", "misty-block")
        cls.by_id = {f["id"]: f for f in facts}

    def test_slope_up_the_mountain(self):
        # "You can also head north, heading further up the mountain": the north room is the higher (Pandora says
        # the other way: a strong conflict of the measurement)
        f = self.by_id["rr:mume:213084>mume:275377"]
        self.assertEqual((f["kind"], f["value"], f["basis"]), ("rise", -1.5, "stated"))

    def test_river_toward_its_source(self):
        # "to the east it continues toward its source": the east room is the higher
        f = self.by_id["rr:mume:14962609>mume:2764404"]
        self.assertEqual((f["value"], f["basis"], f["sigma"]), (-1.5, "stated", 0.8))

    def test_slope_room_is_raised_not_a_peak(self):
        self.assertNotIn("rr:peak:mume:275377", self.by_id)

    def test_counts_hold_their_shape(self):
        counts = self.info["counts"]
        self.assertGreater(counts["rise soft"], 300)
        self.assertGreater(counts["rise held"], counts["rise soft"])
        self.assertLess(counts["exit pairs the two rooms contradict (queue)"], 0.03 * counts["exit pairs with a row"])


class Everywhere(unittest.TestCase):
    """--readings-everywhere (TODO Y.1 option A): the whole map's readings in one file for the bake's first solve, the
    context and long-range facts still held, every id once, and terrain_facts.json left alone."""

    def setUp(self):
        mm, keys, readings = made_up()
        readings[4]["features"].append(["view", "north", "a hilltop", "stated", "you stand below the hilltop"])
        self.data = tf.readings_everywhere(mm, keys, readings, "rev")

    def test_no_context_or_long_fact_unheld(self):
        facts = self.data["facts"]
        self.assertTrue(facts)
        for f in facts:
            if f.get("basis") == "context" or f.get("tier") == "long":
                self.assertTrue(f.get("held"), f["id"])
        self.assertTrue(any(f.get("tier") == "long" for f in facts), "the long tier is written, held")
        self.assertTrue(all(f["area"] == "*" for f in facts))

    def test_unique_ids_and_the_bake_reads_only_unheld_rises_and_exit_orders(self):
        ids = [f["id"] for f in self.data["facts"]]
        self.assertEqual(len(ids), len(set(ids)))
        self.assertEqual(ids, sorted(ids))
        taken = [f for f in self.data["facts"] if not f.get("held") and f["kind"] in ("rise", "order")
                 and f.get("tier", "exit") == "exit"]
        self.assertTrue(any(f["kind"] == "order" for f in taken) and any(f["kind"] == "rise" for f in taken))

    def test_the_same_as_the_area_of_every_room(self):
        mm, keys, readings = made_up()
        facts, _ = tf.reading_facts(set(keys.values()), mm, keys, readings, "rev", "*")
        self.assertEqual(facts, tf.readings_everywhere(mm, keys, readings, "rev")["facts"])

    def test_the_cli_writes_only_its_file(self):
        import inspect
        source = inspect.getsource(tf.readings_everywhere_main)
        self.assertIn("reading_facts.json", source)
        self.assertNotIn("terrain_facts.json", source)


if __name__ == "__main__":
    unittest.main()
