import json
import os
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
TABLE = os.path.join("data", "spells", "spells.json")
FAMILIES = {"fire", "lightning", "arcane", "dark", "earth", "mind", "heal", "ward", "travel", "create", "divine", "door", "other"}
LEVEL_FREE = (os.path.join("data", "fx"), os.path.join("data", "audio"))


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
            self.assertIn(row["family"], FAMILIES, name)
            for word in [name] + row["aliases"]:
                self.assertNotIn(word, names, word)
                names.add(word)

    def test_source_is_recorded(self):
        source = self.table["source"]
        self.assertTrue(source.get("spells") and source.get("made"))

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
