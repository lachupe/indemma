import json
import os
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
TABLE = os.path.join("data", "spells", "spells.json")
LEVEL_FREE = (os.path.join("data", "fx"), os.path.join("data", "audio"))
VOICES = os.path.join("data", "spells", "voices.json")
GROUPS = {"light", "shadow", "fire", "lightning", "frost", "earth", "force", "bane", "mind", "ward", "mend", "sight",
          "travel", "make"}
SHAMAN = {"cure light": 1, "create water": 2, "detect invisibility": 2, "detect magic": 2, "detect poison": 2,
    "armour": 3, "chill touch": 3, "create food": 3, "smother": 3, "cure blindness": 4, "locate magic": 4,
    "burning hands": 5, "cure serious": 5, "shroud": 5, "blindness": 6, "earthquake": 7, "sense life": 7,
    "shocking grasp": 7, "strength": 7, "poison": 8, "cure critic": 9, "lightning bolt": 9, "remove poison": 9,
    "breath of briskness": 10, "control weather": 10, "curse": 10, "remove curse": 11, "word of recall": 11,
    "black breath": 12, "darkness": 13, "energy drain": 13, "shield": 13, "call familiar": 15, "fear": 15,
    "harm": 15, "hold": 16, "break door": 17, "raise dead": 18}


def data_tables():
    for folder, _dirs, files in os.walk(os.path.join(ROOT, "data")):
        for name in files:
            if name.endswith(".json"):
                path = os.path.join(folder, name)
                yield os.path.relpath(path, ROOT), path


def keys_of(value, found):
    if isinstance(value, dict):
        for key, inner in value.items():
            found.add(key)
            keys_of(inner, found)
    elif isinstance(value, list):
        for inner in value:
            keys_of(inner, found)
    return found


class SpellTable(unittest.TestCase):
    def setUp(self):
        with open(os.path.join(ROOT, TABLE), encoding="utf-8") as handle:
            self.table = json.load(handle)
        with open(os.path.join(ROOT, "data", "fx", "effects.json"), encoding="utf-8") as handle:
            self.effects = json.load(handle)

    def test_every_spell_is_whole(self):
        spells = self.table["spells"]
        self.assertGreaterEqual(len(spells), 73)
        schools = set(self.effects["schools"])
        names = set()
        for name, row in spells.items():
            self.assertEqual(name, name.lower().strip(), name)
            self.assertIn(row["school"], schools, name)
            self.assertIn(row["class"], {"cleric", "mage", "shaman", "all"}, name)
            self.assertTrue(row["level"] is None or 1 <= row["level"] <= 50, name)
            self.assertTrue(row["help"].endswith(".txt"), name)
            self.assertIn(row["aim"], {"self", "target", "area"}, name)
            for word in [name] + row["aliases"]:
                self.assertNotIn(word, names, word)
                names.add(word)

    def test_every_spell_has_one_of_the_groups(self):
        for name, row in self.table["spells"].items():
            self.assertIn(row["group"], GROUPS, name)
            self.assertNotIn("family", row, name)
            self.assertNotIn("side", row, name)

    def test_shaman_levels_are_the_shamans_list(self):
        self.assertEqual(len(SHAMAN), 38)
        spells = self.table["spells"]
        self.assertLessEqual(set(SHAMAN), set(spells))
        for name, row in spells.items():
            self.assertEqual(row["shaman"], SHAMAN.get(name), name)
        self.assertIn("shaman", self.table["source"])

    def test_voices_name_only_voices(self):
        with open(os.path.join(ROOT, VOICES), encoding="utf-8") as handle:
            voices = json.load(handle)
        known = set(voices["voices"])
        self.assertIn(voices["default"], known)
        for voice in list(voices["races"].values()) + list(voices["sides"].values()):
            self.assertIn(voice, known)
        for side, other in voices["enemy_of"].items():
            self.assertIn(side, voices["sides"])
            self.assertIn(other, voices["sides"])

    def test_source_is_recorded(self):
        source = self.table["source"]
        self.assertTrue(source.get("spells") and source.get("made"))

    def test_spell_words_are_clean_and_unique(self):
        self.assertIn("words", self.table["source"])
        seen = {}
        for name, row in self.table["spells"].items():
            if "words" not in row:
                continue
            words = row["words"]
            self.assertIsInstance(words, str, name)
            self.assertEqual(words, words.strip().lower(), name)
            self.assertTrue(words, name)
            self.assertNotIn(words, seen, f"{words} shared by {seen.get(words)} and {name}")
            seen[words] = name
        self.assertGreaterEqual(len(seen), 38)

    def test_no_other_table_holds_a_spell_school_or_level(self):
        for rel, path in data_tables():
            if rel == TABLE:
                continue
            try:
                with open(path, encoding="utf-8") as handle:
                    value = json.load(handle)
            except (UnicodeDecodeError, json.JSONDecodeError):
                continue
            keys = keys_of(value, set())
            self.assertNotIn("school", keys, rel)
            if rel.startswith(LEVEL_FREE):
                self.assertNotIn("level", keys, rel)


if __name__ == "__main__":
    unittest.main()
