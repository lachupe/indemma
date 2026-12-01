"""Checks tools/mob_sides.py on small made-up mobs and rules, and the shipped data/mobs files.

    python3 -m unittest tests/test_import_mobs.py tests/test_mob_sides.py
"""
import copy
import json
import os
import sys
import unittest

HERE = os.path.dirname(__file__)
sys.path.insert(0, os.path.join(HERE, "..", "tools"))
import mob_sides  # noqa: E402

RULES = [
    {"words": ["orc", "orkish"], "race": "orc", "side": "shadow", "note": "orcs"},
    {"words": ["rabbit"], "race": "rabbit"},
    {"if_race": ["rabbit"], "side": "neutral"},
    {"words": ["elf", "elven"], "race": "elf", "side": "free", "not": ["slave"]},
    {"words": ["man", "woman"], "race": "man"},
    {"words": ["guard", "soldier"], "do_not_anger": True, "requires_side": True, "not": ["bandit"]},
    {"words": ["guard"], "with": ["bree"], "aggro_group": "bree-guards"},
    {"words": ["innkeeper"], "do_not_anger": True},
]
HAND = {
    "groups": {"bree-guards": {"label": "Bree's guards", "side": "free", "note": "n"},
               "dark-tower": {"label": "the Dark Tower's garrison", "side": "shadow", "note": "n"}},
    "rules": RULES,
    "mobs": {},
}


def mob(*names, wiki=None, flags=None, room=None):
    sources = {}
    if wiki:
        sources["wiki"] = [wiki]
    if flags:
        sources["mobs.yml"] = [{"flags": flags}]
    return {"names": list(names), "room": room or [], "sources": sources}


def data_of(**mobs):
    return {"mobs": mobs, "sources": {}}


def done(key, entry, hand=HAND):
    data = data_of(**{key: entry})
    mob_sides.apply(data, hand)
    return data["mobs"][key]


class RulesTest(unittest.TestCase):
    def test_word_rule_gives_race_and_side(self):
        got = done("orkish scout", mob("An orkish scout"))
        self.assertEqual((got["race"], got["side"]), ("orc", "shadow"))
        self.assertEqual(got["sources"]["sides"], {"race": "name", "side": "name"})

    def test_bare_man_has_no_side(self):
        for key in ("man", "old woman", "a man passes by"):
            got = done(key, mob())
            self.assertEqual(got.get("race"), "man", key)
            self.assertNotIn("side", got, key)
            self.assertNotIn("side", got["sources"]["sides"], key)

    def test_not_words_exclude(self):
        got = done("elven slave", mob())
        self.assertNotIn("side", got)
        self.assertNotIn("race", got)
        self.assertEqual(done("elven archer", mob()).get("side"), "free")

    def test_words_are_whole_words(self):
        self.assertNotIn("race", done("orchard keeper", mob()))
        self.assertEqual(done("orc-guard", mob()).get("race"), "orc")

    def test_if_race_and_requires_side(self):
        self.assertEqual(done("rabbit", mob()).get("side"), "neutral")
        self.assertNotIn("do_not_anger", done("rabbit guard", mob()))  # neutral: not a side to protect
        guard = done("elven guard", mob())
        self.assertTrue(guard["do_not_anger"])
        self.assertNotIn("do_not_anger", done("guard", mob()))  # side unknown
        self.assertNotIn("do_not_anger", done("elven bandit guard", mob()))

    def test_with_words(self):
        self.assertEqual(done("bree guard", mob()).get("aggro_group"), "bree-guards")
        self.assertNotIn("aggro_group", done("guard", mob()))

    def test_flags_make_do_not_anger(self):
        got = done("fat man", mob(flags=["shop"]))
        self.assertTrue(got["do_not_anger"])
        self.assertEqual(got["sources"]["sides"]["do_not_anger"], "flags")
        self.assertNotIn("do_not_anger", done("fat man", mob(flags=["quest", "mount"])))

    def test_mount_from_the_flag_or_a_hand_line_only(self):
        got = done("pack horse", mob(flags=["mount"]))
        self.assertIs(got["mount"], True)
        self.assertEqual(got["sources"]["sides"]["mount"], "flags")
        rules = copy.deepcopy(HAND)
        rules["rules"] = RULES + [{"words": ["horse"], "mount": True, "note": "a word rule must not make a mount"}]
        self.assertNotIn("mount", done("wild horse", mob(), rules))
        hand = copy.deepcopy(HAND)
        hand["mobs"] = {"pony": {"mount": True, "how": "hand", "note": "n"}}
        self.assertEqual(done("pony", mob(), hand)["sources"]["sides"]["mount"], "hand")

    def test_order_hand_over_wiki_over_flags_over_words(self):
        entry = mob("A troll", wiki={"kind_code": "TRO", "family": "Humanoids"}, flags=["shop"])
        # words say orc, the wiki says troll (and shadow): the wiki wins over the words
        words_orc = dict(HAND, rules=RULES + [{"words": ["troll"], "race": "orc", "side": "free"}])
        got = done("troll", entry, words_orc)
        self.assertEqual((got["race"], got["side"]), ("troll", "shadow"))
        self.assertEqual(got["sources"]["sides"]["race"], "wiki")
        # a hand line wins over the wiki, and a null in it means known to be none
        hand = dict(words_orc, mobs={"troll": {"race": "giant", "side": None, "do_not_anger": None, "how": "logs",
                                               "note": "x"}})
        got = done("troll", entry, hand)
        self.assertEqual(got["race"], "giant")
        self.assertEqual(got["sources"]["sides"]["race"], "logs")
        self.assertNotIn("side", got)
        self.assertNotIn("do_not_anger", got)  # the flag said shop; the hand line says no
        # flags win over words for do_not_anger
        got = done("fat man", mob(flags=["guild"]), HAND)
        self.assertEqual(got["sources"]["sides"]["do_not_anger"], "flags")

    def test_wiki_class_stands_when_no_word_says_more(self):
        entry = mob("A thing", wiki={"kind_code": "MULT", "family": "Animals"})
        got = done("thing", entry)
        self.assertEqual((got["race"], got["side"]), ("animal", "neutral"))
        # a word rule is more exact than the class
        got = done("black rabbit", mob("A black rabbit", wiki={"kind_code": "MULT", "family": "Animals"}))
        self.assertEqual(got["race"], "rabbit")
        self.assertEqual(got["sources"]["sides"]["race"], "name")

    def test_wiki_defence_column_names_a_race(self):
        got = done("maranwe", mob(wiki={"kind_code": "HUM", "family": "Humanoids", "defenses": "NORM ELF"}))
        self.assertEqual((got["race"], got["side"]), ("elf", "free"))
        got = done("karcarak", mob(wiki={"kind_code": "HUM", "family": "Humanoids", "defenses": "NORM TRO ORC GIA, +ACID"}))
        self.assertEqual((got["race"], got["side"]), ("troll", "shadow"))

    def test_in_room_reads_the_room_lines(self):
        hand = dict(HAND, rules=[{"words": ["elf"], "race": "elf", "side": "free", "in_room": True}])
        self.assertEqual(done("weaver", mob(room=["An old elf is here."]), hand).get("race"), "elf")
        self.assertNotIn("race", done("weaver", mob(room=["An old man is here."]), hand))


class ApplyTest(unittest.TestCase):
    def sample(self):
        return data_of(**{
            "elven guard": mob("An elven guard"),
            "orc": mob("An orc"),
            "bree guard": mob("A Bree guard"),
        })

    def test_idempotent(self):
        data = self.sample()
        mob_sides.apply(data, HAND)
        first = copy.deepcopy(data)
        mob_sides.apply(data, HAND)
        self.assertEqual(data, first)
        self.assertEqual(mob_sides.dump(data), mob_sides.dump(first))

    def test_stale_fields_are_removed(self):
        data = data_of(**{"plain": dict(mob("A thing"), side="free", race="elf", aggro_group="old", do_not_anger=True)})
        data["mobs"]["plain"]["sources"]["sides"] = {"side": "hand"}
        mob_sides.apply(data, HAND)
        got = data["mobs"]["plain"]
        for field in mob_sides.FIELDS:
            self.assertNotIn(field, got)
        self.assertNotIn("sides", got["sources"])

    def test_aggro_groups_table_lists_used_groups_only(self):
        data = self.sample()
        mob_sides.apply(data, HAND)
        self.assertEqual(data["aggro_groups"], {"bree-guards": {"label": "Bree's guards", "side": "free"}})
        data = data_of(plain=mob("A thing"))
        mob_sides.apply(data, HAND)
        self.assertEqual(data["aggro_groups"], {})

    def test_other_parts_of_a_mob_are_untouched(self):
        entry = mob("An orc")
        entry["sources"]["seen"] = [{"names": ["an orc"]}]
        entry["sources"]["examined"] = [{"description": "x"}]
        entry["model"] = {"by": "hand"}
        before = copy.deepcopy(entry)
        got = done("orc", entry)
        for part in ("names", "room", "model"):
            self.assertEqual(got[part], before[part])
        for source in ("seen", "examined"):
            self.assertEqual(got["sources"][source], before["sources"][source])

    def test_summary_counts(self):
        data = self.sample()
        result = mob_sides.apply(data, HAND)
        self.assertEqual(result["mobs"], 3)
        self.assertEqual(result["side"], {"free": 1, "shadow": 1})
        self.assertEqual(result["aggro_group"], {"bree-guards": 1})


class ShippedDataTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(mob_sides.MOBS, encoding="utf-8") as handle:
            cls.data = json.load(handle)
        cls.hand = mob_sides.load_hand()

    def test_values_are_allowed(self):
        table = self.data["aggro_groups"]
        for key, entry in self.data["mobs"].items():
            if "side" in entry:
                self.assertIn(entry["side"], mob_sides.SIDES, key)
            if "race" in entry:
                self.assertRegex(entry["race"], r"^[a-z][a-z-]*$", key)
            if "aggro_group" in entry:
                self.assertRegex(entry["aggro_group"], r"^[a-z0-9]+(-[a-z0-9]+)*$", key)
                self.assertIn(entry["aggro_group"], table, key)
                self.assertIn(entry["aggro_group"], self.hand["groups"], key)
            if "do_not_anger" in entry:
                self.assertIs(entry["do_not_anger"], True, key)
            if "mount" in entry:
                self.assertIs(entry["mount"], True, key)

    def test_the_obvious_mounts_are_mounts(self):
        for key in ("pony", "horse", "pack horse", "mountain mule", "brown donkey", "large warhorse"):
            self.assertIs(self.data["mobs"][key].get("mount"), True, key)
        for key in ("wild mare", "young colt", "rohir cavalier"):
            self.assertNotIn("mount", self.data["mobs"][key], key)

    def test_aggro_groups_table_matches_the_mobs(self):
        used = {e["aggro_group"] for e in self.data["mobs"].values() if "aggro_group" in e}
        self.assertEqual(set(self.data["aggro_groups"]), used)
        for name, group in self.data["aggro_groups"].items():
            self.assertEqual(set(group), {"label", "side"}, name)
            self.assertIn(group["side"], mob_sides.SIDES, name)
            self.assertTrue(group["label"] and not group["label"].endswith("."), name)
            self.assertEqual(group["label"], self.hand["groups"][name]["label"], name)

    def test_sources_sides_names_a_how_for_each_field_present(self):
        for key, entry in self.data["mobs"].items():
            how = entry.get("sources", {}).get("sides", {})
            present = {f for f in mob_sides.FIELDS if f in entry}
            self.assertEqual(set(how), present, key)
            for field, source in how.items():
                self.assertIn(source, mob_sides.HOWS, "%s.%s" % (key, field))

    def test_hand_file_is_well_formed(self):
        for name, group in self.hand["groups"].items():
            self.assertIn(group["side"], mob_sides.SIDES, name)
            self.assertTrue(group["label"], name)
        for key, line in self.hand["mobs"].items():
            self.assertIn(key, self.data["mobs"], "hand line for a mob that is not in mobs.json: " + key)
            self.assertTrue(line.get("note"), key)
            for field in ("aggro_group",):
                if line.get(field):
                    self.assertIn(line[field], self.hand["groups"], key)
        for rule in self.hand["rules"]:
            self.assertTrue(rule.get("note"), rule)
            if rule.get("aggro_group"):
                self.assertIn(rule["aggro_group"], self.hand["groups"])

    def test_the_shipped_file_is_what_the_tool_makes(self):
        data = copy.deepcopy(self.data)
        mob_sides.apply(data, self.hand)
        self.assertEqual(data, self.data, "run python3 tools/mob_sides.py")

    def test_a_bare_man_has_no_side(self):
        for key in ("man", "woman", "old man", "old woman"):
            if key in self.data["mobs"]:
                self.assertNotIn("side", self.data["mobs"][key], key)


if __name__ == "__main__":
    unittest.main()
