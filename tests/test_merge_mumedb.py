"""tools/merge_mumedb.py: MumeDB's archive into mobs.json and item_stats.json, without the network.

The parsers on pieces of real pages (divination, gear, identify, consider), and the merge on a small archive made
here: Faine's entries keep their numbers, a record of an entry's own name wins over one found by the looser match,
an item only MumeDB has becomes an entry of its own, and a second run changes nothing.

    python3 -m unittest tests.test_merge_mumedb
"""
from __future__ import annotations

import copy
import gzip
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tools"))
import merge_mumedb as m  # noqa: E402

CAPTAIN = {
    "kind": "mob", "name": "a dwarven captain", "url": "https://mumedb.org/mob/a+dwarven+captain/",
    "updated_at": "2026-08-06 19:48:12", "source_ids": {},
    "sections": [
        {"title": "Examine", "text": "This dwarf has some grey to his beard, but there is no hint of age in his frame.\n\n"
                                     "A dwarven captain is in an excellent condition."},
        {"title": "Gear", "text": "A dwarven captain is using:\n\n<wielded two-handed> a two-handed axe (satisfactory)\n\n"
                                  "<worn on body>       a guardsman's shirt (well-maintained)\n\n"
                                  "<worn around neck>   a captain's brooch"},
        {"title": "Divination", "text": "Arcane magic reveals that a dwarven captain is a level 20 Humanoid.\n\n"
                                        "He has a superb offensive bonus, a poor dodging bonus, and no parrying bonus.\n\n"
                                        "He is a well-meaning person, always glad to help friends.\n\n"
                                        "He has the Dwarven and physical defense aspects.\n\n"
                                        "He has the Dwarven and physical attack aspects."},
    ],
}

AXE = {
    "kind": "item", "name": "a two-handed axe", "url": "https://mumedb.org/item/a+two-handed+axe/",
    "updated_at": "2026-07-08 10:00:00", "source_ids": {"item_id": "382"},
    "sections": [
        {"title": "Examine", "text": "The head of this axe is forged from fine steel."},
        {"title": "Consider", "text": "It is a two-handed axe (satisfactory, seasoned).\n\nThis cleaving weapon, which has "
                                      "normal reach, can be wielded two-handed.\n\nIt is poor while attacking and awful while "
                                      "defending; its speed is very slow, and it inflicts massive damage upon\n\nhitting.\n\n"
                                      "It is too heavy for you to wield effectively one-handed.\n\nIt is made of metal."},
        {"title": "Identify", "text": "You identify a two-handed axe.\n\nIt is a metal cleaving weapon.\n\nIt is wielded "
                                      "two-handed.\n\nOffensive bonus 5, parry bonus -10, damage 14.3, and delay 150%.\n\n"
                                      "It weighs eight pounds and fifteen ounces, and it is worth about three gold.\n\n"
                                      "Its keywords are axe, twohanded, two, and tweapon."},
    ],
}


def item(name: str, identify: str, examine: str = "A thing.") -> dict:
    return {"kind": "item", "name": name, "url": "https://mumedb.org/item/%s/" % name.replace(" ", "+"),
            "updated_at": "2026-01-01 00:00:00", "source_ids": {},
            "sections": [{"title": "Examine", "text": examine}, {"title": "Consider", "text": "It is %s." % name},
                         {"title": "Identify", "text": identify}]}


class Words(unittest.TestCase):
    def test_numbers(self):
        self.assertEqual(m.words_to_number("forty-five"), 45)
        self.assertEqual(m.words_to_number("one hundred and twenty"), 120)
        self.assertEqual(m.words_to_number("2 thousand"), None)
        self.assertEqual(m.words_to_number("12"), 12)

    def test_weight_and_value(self):
        self.assertEqual(m.parse_weight("one pound and eleven ounces"), 27.0)
        self.assertEqual(m.parse_weight("eleven drams"), 11 / 16)
        self.assertIsNone(m.parse_weight("a couple of pounds"))
        self.assertEqual(m.parse_value("two lauren, two celeb, and fifty busc."), [[2, "lauren"], [2, "celeb"], [50, "busc"]])

    def test_lines_join_what_mume_wrapped(self):
        self.assertEqual(m.lines_of("it inflicts massive damage upon\n\nhitting.\n\nIt is made of metal."),
                         ["it inflicts massive damage upon hitting.", "It is made of metal."])


class Mobs(unittest.TestCase):
    def test_divination_gear_and_description(self):
        facts, left = m.mob_record(CAPTAIN, ["all_mobs", "mobs_good"], {"two-handed axe": "two-handed axe"})
        self.assertEqual(left, [])
        self.assertEqual((facts["level"], facts["kind"], facts["ob"], facts["db"], facts["pb"]),
                         ("20", "humanoid", "SP", "PO", "NO"))
        self.assertEqual((facts["alignment"], facts["alignment_class"], facts["sex"]), ("Well-meaning", "good", "male"))
        self.assertEqual(facts["attacks"], ["Dwarven", "physical"])
        self.assertNotIn("condition", facts["description"])
        self.assertEqual(facts["gear"][0], {"slot": "wielded two-handed", "item": "a two-handed axe",
                                            "condition": "satisfactory", "key": "two-handed axe"})
        self.assertEqual(facts["gear"][2], {"slot": "worn around neck", "item": "a captain's brooch"})

    def test_gear_flags_states_contents(self):
        keys = {"ring": "ring", "lantern": "lantern", "weapon sheath": "weapon sheath", "forest green cloak": "forest green cloak"}
        gear, _ = m.parse_gear("X is using:\n\n<worn on finger> a ring; it glows blue\n\n<worn on belt> a lit lantern\n\n"
                               "<worn on belt> a weapon sheath with a dagger\n\n"
                               "<worn about body> a forest green cloak (satisfactory); it glows blue", keys)
        self.assertEqual(gear[0], {"slot": "worn on finger", "item": "a ring", "flags": ["it glows blue"], "key": "ring"})
        self.assertEqual(gear[1]["key"], "lantern")
        self.assertEqual((gear[2]["key"], gear[2]["contents"]), ("weapon sheath", "a dagger"))
        self.assertEqual((gear[3]["condition"], gear[3]["key"]), ("satisfactory", "forest green cloak"))

    def test_no_gear(self):
        self.assertEqual(m.parse_gear("No gear is equipped.", {})[0], [])
        self.assertIsNone(m.parse_gear("No gear text available.", {})[0])


class Items(unittest.TestCase):
    def test_identify_and_consider(self):
        facts, left = m.item_record(AXE, ["all_items", "weapons_two_handed"], [], None)
        self.assertEqual(left, [])
        identify, consider = facts["identify"], facts["consider"]
        self.assertEqual(identify["type"], "metal cleaving weapon")
        self.assertEqual(identify["combat"], [{"ob": 5, "pb": -10, "damage": 14.3, "delay_pct": 150}])
        self.assertEqual((identify["weight_oz"], identify["value"]), (143.0, [[3, "gold"]]))
        self.assertEqual(identify["keywords"], ["axe", "twohanded", "two", "tweapon"])
        self.assertEqual((consider["condition"], consider["age"], consider["damage"], consider["material"]),
                         ("satisfactory", "seasoned", "massive", ["metal"]))
        self.assertNotIn("notes", consider, "what suits the one considering it is not kept")

    def test_flags_affects_absorption(self):
        facts, _ = m.parse_identify("It is an enchanted, unsellable, and anti-summoning object.\n\nThey absorb 30% of "
                                    "damage points, up to 12.\n\nThey decrease movement cost by three and defensive bonus by one.")
        self.assertEqual((facts["flags"], facts["type"]), (["enchanted", "unsellable", "anti-summoning"], "object"))
        self.assertEqual((facts["abs"], facts["max_abs"]), (30, 12))
        self.assertEqual(facts["affects"], {"movement cost": -3, "defensive bonus": -1})


class Merge(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.mkdtemp()
        records = [AXE,
                   item("a soft leather helmet", "It absorbs 20% of damage points, up to 5.\n\nIt weighs one pound."),
                   item("a leather helmet", "It weighs two pounds."),
                   item("a dead rudd", "It is food.\n\nIt weighs one pound and eleven ounces, and it is worth about six busc.")]
        with gzip.open(os.path.join(self.dir, "items.jsonl.gz"), "wt", encoding="utf-8") as handle:
            for record in records:
                handle.write(json.dumps(record) + "\n")
        with gzip.open(os.path.join(self.dir, "mobs.jsonl.gz"), "wt", encoding="utf-8") as handle:
            handle.write(json.dumps(CAPTAIN) + "\n")
        self.faine = {"two-handed axe": {"name": "Two-handed axe", "type": "Two-Handed Weapons", "ob": 15, "pb": -10,
                                         "damage": 16.3, "basis": "max_enchanted", "source": "faine"},
                      "soft leather helmet": {"name": "Soft leather helmet", "slot": "Head", "abs": 25,
                                              "aliases": ["Leather helmet"], "source": "faine"}}

    def test_items(self):
        doc = {"about": "", "sources": [], "items": copy.deepcopy(self.faine)}
        self.assertEqual(m.apply_items(doc, self.dir), 4)
        items = doc["items"]
        axe = items["two-handed axe"]
        self.assertEqual((axe["ob"], axe["damage"], axe["delay_pct"], axe["basis"], axe["source"], axe["also_in"]),
                         (5, 14.3, 150, "as_identified", "mumedb", ["faine"]), "MumeDB's numbers come first")
        self.assertEqual(axe["other"]["faine"], {"ob": 15, "damage": 16.3, "basis": "max_enchanted"},
                         "Faine's stay beside them, with what they are the numbers of")
        self.assertEqual(axe["name"], "Two-handed axe", "the entry keeps its name and kind")
        helmet = items["soft leather helmet"]
        self.assertEqual(helmet["mumedb"]["name"], "a soft leather helmet", "the record of its own name wins")
        self.assertEqual((helmet["abs"], helmet["max_abs"], helmet["other"]["faine"]), (20, 5, {"abs": 25}))
        self.assertEqual(items["leather helmet"]["source"], "mumedb", "the loosely matched one is its own entry")
        rudd = items["dead rudd"]
        self.assertEqual((rudd["source"], rudd["type"], rudd["weight"], rudd["value"]), ("mumedb", "Food", 74, "6 busc"))
        once = json.dumps(doc, sort_keys=True)
        m.apply_items(doc, self.dir)
        self.assertEqual(json.dumps(doc, sort_keys=True), once, "a second run changes nothing")
        empty = os.path.join(self.dir, "none")
        os.makedirs(empty)
        with gzip.open(os.path.join(empty, "items.jsonl.gz"), "wt", encoding="utf-8") as handle:
            handle.write("")
        m.apply_items(doc, empty)
        self.assertEqual(doc["items"], self.faine, "a run without MumeDB's records gives Faine's entries back as they were")

    def test_examined(self):
        doc = {"items": {"two-handed axe": {"kind": "carried", "names": ["a two-handed axe"], "description": "Mine.",
                                            "with": "look axe"},
                         "dead rudd": {"kind": "carried", "names": ["a dead rudd"], "description": "Old copy.",
                                       "with": "mumedb", "model": {"path": "res://x.glb"}}}}
        self.assertEqual(m.apply_examined(doc, self.dir), 3)
        items = doc["items"]
        self.assertEqual(items["two-handed axe"]["description"], "Mine.", "this client's own examine is kept")
        self.assertEqual((items["dead rudd"]["description"], items["dead rudd"]["model"]), ("A thing.", {"path": "res://x.glb"}),
                         "an earlier copy is brought up to date and keeps what else was filed with it")
        self.assertEqual((items["leather helmet"]["with"], items["leather helmet"]["source"]),
                         ("mumedb", "https://mumedb.org/item/a+leather+helmet/"))
        stats = {"about": "", "sources": [], "items": {}}
        m.apply_items(stats, self.dir)
        self.assertNotIn("description", stats["items"]["dead rudd"]["mumedb"], "the description is in items.json only")

    def test_mobs(self):
        data = {"mobs": {"dwarven captain": {"names": ["A dwarven captain"], "room": [],
                                             "sources": {"seen": [{"rooms": ["mume:1"]}]}}}, "ratings": {"SP": "superb (inferred)"}}
        self.assertEqual(m.apply_mobs(data, self.dir, {}), 1)
        entry = data["mobs"]["dwarven captain"]
        self.assertEqual(entry["sources"]["seen"], [{"rooms": ["mume:1"]}], "what the client saw is kept")
        self.assertEqual(entry["sources"]["mumedb"][0]["level"], "20")
        self.assertEqual(entry["names"], ["A dwarven captain", "a dwarven captain"])
        self.assertEqual(data["ratings"]["SP"], "superb")
        once = json.dumps(data, sort_keys=True)
        m.apply_mobs(data, self.dir, {})
        self.assertEqual(json.dumps(data, sort_keys=True), once, "a second run changes nothing")


if __name__ == "__main__":
    unittest.main()
