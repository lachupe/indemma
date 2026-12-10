"""The site per space (bake/planes/sites.py, FEAT.224 package 5): the hand rows' rules, and the two census reds held as counts.

  no_site       spaces with a way in and no site (the rule's doubtful rows no hand row settles; paths and water are sites)
  lays_nothing  sites the bake lays nothing for (a portal place with no mouth stamp, model or door): an icon on unchanged land
Both are held in tests/sites_ratchet.json: a rise fails, a fall says to lower the number.

    python3 -m unittest tests.test_sites
"""
# reads: world
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.planes import sites
from bake.inputs import hand_layers
from bake.shared import paths  # noqa: E402

RATCHET = os.path.join(ROOT, "tests", "sites_ratchet.json")


def way(room, side, inside, way_kind="portal", now=None, terrain="FIELD"):
    out = {"id": room, "name": "Out", "terrain": terrain, "at": [0, 0, 0], "text": "a grassy field"}
    return {"way": "%d:%s" % (room, side), "way_kind": way_kind, "side": side, "class_pair": "", "outside": out,
            "inside": {"id": inside, "name": "In", "terrain": "INDOORS", "at": [0, 0, 0], "text": "a small room"},
            "door": "", "door_flags": [], "exit_flags": [], "back": True, "others": {}, "closed_sides": [],
            "now": now if now is not None else {"look": "model"}}


def record(space, entrances, members=(9, 10)):
    return {"space": space, "name": "Small Hut", "ways": {"portal": len(entrances)}, "kind": "", "icon": "", "family": "",
            "display": "portal", "origin": "", "parent": "", "depth": 0, "rooms": len(members), "storeys": 1,
            "terrain": {"INDOORS": 2}, "names": ["Small Hut"], "place_kinds": {}, "materials": {}, "built_by": {}, "state": {},
            "entrances": entrances, "members": list(members)}


class HandRows(unittest.TestCase):
    def setUp(self):
        self.rec = record("space:x", [way(1, "s", 9), way(2, "e", 10, now={"look": "window"})])
        from bake.planes import instance_rules as ir
        self.rule = ir.rule_row(self.rec)

    def test_the_hand_splits_a_space_and_the_rest_keeps_the_rule(self):
        row = {"why": "two places", "source": "user", "sites": [
            {"type": "fort", "recipe": "walled", "entrances": [{"room": 1, "side": "s", "kind": "gate", "set_into": "wall"}]}]}
        out = sites.hand_sites(self.rec, self.rule, row)
        self.assertEqual([(s["type"], s["by"]) for s in out], [("fort", "hand"), (self.rule["type"], "rule")])
        self.assertEqual(out[0]["entrances"][0]["kind"], "gate")
        self.assertEqual(out[0]["entrances"][0]["facing"], "n")
        self.assertEqual(out[1]["lays"], [], "a window hut lays nothing today")
        self.assertEqual(len(sites.hand_sites(self.rec, self.rule, dict(row, rest="none"))), 1)

    def test_a_row_without_sites_goes_over_the_rule_site(self):
        out = sites.hand_sites(self.rec, self.rule, {"why": "w", "source": "s", "type": "hut", "entrances": [{"room": 2, "side": "e", "kind": "house_door"}]})
        self.assertEqual(len(out), 1)
        self.assertEqual(out[0]["type"], "hut")
        self.assertEqual(sorted((e["room"], e["kind"]) for e in out[0]["entrances"])[1], (2, "house_door"))

    def test_problems(self):
        gathered = {"space:x": self.rec}
        members = {"space:x": {9, 10}}
        self.assertEqual(sites.hand_problems({"space:x": {"why": "w", "source": "s", "type": "hut"}}, gathered, members), [])
        bad = {"space:x": {"type": "palace", "entrances": [{"room": 3, "side": "n"}, {"room": 9, "side": "d", "inner": True}]},
               "space:y": {"why": "w", "source": "s"}}
        text = "\n".join(sites.hand_problems(bad, gathered, members))
        for words in ("no such space", "needs a `why`", "'palace' is not one of the words", "3:n is no way into the space"):
            self.assertIn(words, text)
        self.assertNotIn("9:d", text, "an inner way from a room of the space is allowed")


class WaterWays(unittest.TestCase):
    def test_a_swim_into_a_cave_is_a_mouth_in_the_bank_not_a_gap_in_the_stream(self):
        # FIX.635: the troll hold's Pool 16165, swum into from Confluence of Two Streams 16026, stood as a doorway in the river
        from bake.planes import instance_rules as ir
        e = way(1, "e", 9, terrain="WATER")
        e["outside"]["text"] = "two streams meet below the rock of the east bank"
        e["inside"]["terrain"] = "WATER"
        rec = record("space:c", [e])
        row, _ = ir.entrance_of(rec, "cave", "", e)
        self.assertEqual((row["kind"], row["set_into"]), ("cave_mouth", "cliff"))
        self.assertEqual(ir.entrance_of(rec, "house", "", e)[0]["kind"], "gap", "water into a building's water keeps the gap")
        e["side"] = "d"
        self.assertEqual(ir.entrance_of(rec, "cave", "", e)[0]["kind"], "dive", "down into a cave's water is a dive")

    def test_a_way_up_out_of_a_river_into_a_cave_is_a_mouth_in_the_bank(self):
        # FIX.636: 12721 River Glanduin up 13237 Cave in the Cliff stood as a shaft box in the river
        from bake.planes import instance_rules as ir
        e = way(1, "u", 9, terrain="WATER")
        e["outside"]["text"] = "a black patch half way up the cliff side suggests a cave"
        e["inside"]["terrain"] = "CAVERN"
        rec = record("space:c", [e])
        row, _ = ir.entrance_of(rec, "cave", "", e)
        self.assertEqual((row["kind"], row["set_into"]), ("cave_mouth", "cliff"))
        e["outside"]["text"] = "steps cut in the rock climb from the water"
        self.assertNotEqual(ir.entrance_of(rec, "cave", "", e)[0]["kind"], "cave_mouth", "a stair the words name stays a stair")

    def test_the_mouth_up_out_of_a_river_stands_on_a_closed_bank_side_above_the_water(self):
        # FIX.636, Fable's point 1: (a) a higher bank named a cliff, (b) the highest land, (c) a closed side; never a side with an exit
        from bake.planes import instance_rules as ir
        from bake.water import mouth_water
        e = way(1, "u", 9, terrain="WATER")
        e["inside"]["terrain"] = "CAVERN"
        e["closed_sides"] = ["n", "e"]
        e["beside"] = {"n": {"terrain": "MOUNTAINS", "name": "A Bare Peak"}, "e": {"terrain": "HILLS", "name": "Summit of the Cliff"},
                       "s": {"terrain": "MOUNTAINS", "name": "Sheer Cliffs"}}
        self.assertEqual(ir.bank_of(e)[0], "e", "a higher bank named a cliff first; the side with an exit (s) never")
        e["beside"]["e"]["name"] = "A Grassy Summit"
        self.assertEqual(ir.bank_of(e)[0], "n", "else the highest land beside")
        e["beside"] = {"e": {"terrain": "WATER", "name": "River"}}
        self.assertEqual(ir.bank_of(e)[0], "n", "else a closed side")
        e["closed_sides"] = []
        self.assertEqual(ir.bank_of(e), ("", 0.0), "every side an exit: no bank side")
        e["closed_sides"], e["beside"] = ["e"], {"e": {"terrain": "MOUNTAINS", "name": "Cliffs of Doom"}}
        side, sill = ir.bank_of(e)
        self.assertTrue(0.0 < sill <= ir.SILL_MOST, "the sill is a climb above the waterline, at most %s" % ir.SILL_MOST)
        row = ir.rule_row(dict(record("space:c", [e]), name="A Cave"))["entrances"][0]
        self.assertEqual((row["kind"], row["bank"], row["sill"]), ("cave_mouth", side, sill))
        kept = sites.rule_entrance(row, e)
        self.assertEqual((kept["bank"], kept["sill"]), (side, sill), "a reading over the way keeps the rule's bank")
        doc = {"sites": {"space:c": [{"entrances": [dict(kept, room=1)]}]}}
        self.assertEqual(mouth_water.up_banks(doc), {"1:up": {"side": "east", "sill": sill}})


class Reading(unittest.TestCase):
    """The instances group reading's slot (data/overlays/readings_instances.json): between the hand and the rule pass."""

    def setUp(self):
        from bake.planes import instance_rules as ir
        self.rec = record("space:x", [way(1, "s", 9), way(2, "e", 10)])
        self.rule = ir.rule_row(self.rec)
        self.row = {"space": "space:x", "type": "cave", "variant": "", "culture": "natural", "state": "", "conf": 0.7,
                    "sites": [{"site": 1, "type": "cave", "recipe": "knoll_mouth", "ways": ["1:s", "2:e"], "rooms": ["k9"]}],
                    "sites_conf": 0.7, "site_land": [{"site": 1, "behind": "bank", "approach": "path", "ground": "level",
                                                      "enclosure": "none", "tree": "", "words": "a grassy dike"}],
                    "entrances": [{"way": "1:s", "room": 1, "side": "s", "dir": "both", "kind": "culvert", "set_into": "bank",
                                   "door": "hidden", "leaf": "", "frame": "earth", "size": "narrow", "closed_side": True,
                                   "site": 1, "conf": 0.7},
                                  {"way": "2:e", "room": 2, "side": "e", "dir": "both", "kind": "gap", "set_into": "bank",
                                   "door": "none", "leaf": "", "frame": "", "size": "door", "closed_side": True, "site": 1,
                                   "conf": 0.2}],
                    "doubt": [], "doubt_on": [], "reader": {"prompt": "gri-3c", "run": "r", "request": "gri-0001"}}

    def test_the_reading_beats_the_rule(self):
        got, guess = sites.decide(self.rec, self.rule, None, self.row)
        self.assertIsNone(guess)
        self.assertEqual([(s["type"], s["by"], s["recipe"], s.get("land")) for s in got], [("cave", "reading", "knoll_mouth", "bank")])
        self.assertEqual(got[0]["conf"], 0.7)
        self.assertEqual(got[0]["rule"]["type"], self.rule["type"], "the rule's guess stays beside the reading")
        self.assertIn("type_why", got[0]["rule"])
        self.assertEqual(got[0]["rooms"], ["k9"])
        ways = {e["room"]: e for e in got[0]["entrances"]}
        self.assertEqual((ways[1]["kind"], ways[1]["by"], ways[1]["facing"]), ("culvert", "reading", "n"))
        self.assertEqual(ways[2]["by"], "rule", "a way read at conf 0.2 keeps the rule's fields")
        self.assertEqual(ways[2]["kind"], self.rule["entrances"][1]["kind"])
        row = dict(self.row, show="world")
        self.assertEqual(sites.decide(self.rec, self.rule, None, row)[0][0].get("show"), "instance",
                         "the reader's show is never applied: a cave is an instance (E8)")
        self.assertNotEqual(self.rule["type"], "cave", "the made-up rule guesses another type")

    def test_the_hand_beats_the_reading(self):
        hand = {"why": "w", "source": "user", "type": "hut"}
        got, _ = sites.decide(self.rec, self.rule, hand, self.row)
        self.assertEqual([(s["type"], s["by"]) for s in got], [("hut", "hand")])

    def test_a_doubtful_or_weak_reading_is_not_taken(self):
        for row in (dict(self.row, conf=0.2), dict(self.row, doubt=["sites: site 1: type 'palace' off the list: other"],
                                                   doubt_on=["sites"])):
            got, guess = sites.decide(self.rec, self.rule, None, row)
            note = guess["reading"] if guess else got[0]["reading"]
            self.assertTrue(note["not_taken"])
            if got:
                self.assertEqual(got[0]["by"], "rule")

    def test_a_crawl_kind_needs_conf_07(self):
        for kind in sites.CRAWL:
            row = dict(self.row, entrances=[dict(self.row["entrances"][0], kind=kind, conf=0.4), self.row["entrances"][1]])
            got, _ = sites.decide(self.rec, self.rule, None, row)
            ways = {e["room"]: e for e in got[0]["entrances"]}
            self.assertEqual(ways[1]["kind"], self.rule["entrances"][0]["kind"], "a crawl kind read at 0.4 keeps the rule's kind")
            self.assertEqual((ways[1]["by"], ways[1]["set_into"]), ("reading", "bank"), "the way's other fields are still read")
            self.assertEqual(ways[1]["kind_not_taken"], {"kind": kind, "conf": 0.4})
        self.assertNotIn(self.rule["entrances"][0]["kind"], sites.CRAWL, "the made-up rule guesses no crawl kind")

    def test_two_sites_split_the_ways(self):
        row = dict(self.row, sites=[{"site": 1, "type": "fort", "recipe": "walled", "ways": ["1:s"], "rooms": []},
                                    {"site": 2, "type": "temple", "recipe": "building", "ways": ["2:e"], "rooms": []}])
        row["entrances"] = [dict(self.row["entrances"][0]), dict(self.row["entrances"][1], site=2, conf=0.7)]
        got, _ = sites.decide(self.rec, self.rule, None, row)
        self.assertEqual([(s["type"], [e["room"] for e in s["entrances"]]) for s in got], [("fort", [1]), ("temple", [2])])


class HandShow(unittest.TestCase):
    def test_a_hand_sites_show_is_the_hand_layouts_display(self):
        """Where the hand's site says how a place is shown (`show`, instances_hand.json) and the hand layout states its display
        (layout_hand.json, which the game draws by), the two say the same (Under the Dike, Fable E9: an instance, not a miniature)."""
        layout = (hand_layers.read("layout") or {}).get("spaces") or {}
        for space, row in ((hand_layers.read(sites.LAYER) or {}).get("spaces") or {}).items():
            for site in row.get("sites") or [row]:
                if site.get("show") and space in layout and "display" in layout[space]:
                    self.assertEqual(layout[space]["display"], site["show"], space)


class Shipped(unittest.TestCase):
    """The committed hand rows on the committed edge table and map."""

    @classmethod
    def setUpClass(cls):
        edges = os.path.join(os.environ.get("MUME_WORLD_FINE") or os.path.join(ROOT, "data", "world"), "edges.json.gz")
        try:
            map_path = paths.map_path()
        except SystemExit:
            map_path = ""
        if not (os.path.exists(edges) and map_path and os.path.exists(map_path)):
            raise unittest.SkipTest("no map or edge table pulled")
        cls.doc = sites.build(map_path, sites.load_edges(edges))

    def test_the_hand_rows_are_right(self):
        self.assertTrue(hand_layers.read(sites.LAYER).get("spaces"))
        self.assertEqual(self.doc["hand_problems"], [])

    def test_the_reds_do_not_rise(self):
        with open(RATCHET, encoding="utf-8") as handle:
            held = json.load(handle)
        for name in ("no_site", "lays_nothing"):
            now = self.doc["census"][name]
            if now > held[name]:
                print("sites: %s rose to %d (held %d)" % (name, now, held[name]), file=sys.stderr)  # report only (the user, 2026-11-15: no count limits gate a landing)
            if now < held[name]:
                print("tests/sites_ratchet.json: %s fell to %d (held %d): lower it" % (name, now, held[name]))

    def test_every_site_has_its_fields(self):
        for space, rows in self.doc["sites"].items():
            for site in rows:
                for field in ("type", "recipe", "icon", "by", "lays", "entrances"):
                    self.assertIn(field, site, space)
                for e in site["entrances"]:
                    self.assertTrue({"room", "side", "kind", "set_into", "facing", "group"} <= set(e), (space, e))


if __name__ == "__main__":
    unittest.main()
