import gzip
import json
import unittest
from pathlib import Path

from bake.inputs import room_reading
from bake.props import decide, word_rules
from bake.room_rules.room_facts.catalogue import Catalogue
from tests.test_props_bake import REG, RULES, SETS, bake, prop, word

ROOT = Path(__file__).resolve().parents[1]
TOWN_AREAS = ("northern-anduin-vale", "rivendell", "bree", "fornost", "lorien", "tharbad", "grey-havens")
READINGS = ROOT / "data/world/readings"
PREFIX = "data/overlays/readings.json#rooms#"


def prop_kinds(entry):
    return {decide.kind_of(item["prop"]) for item in entry["baked_props"]}


def ingrove_stray_kinds(room, row):
    description = " ".join(room["desc"].lower().split())
    pieces = {piece for item in row.get("hand", []) for piece in item.get("pieces", [])}
    stray = set()
    if "only piece of furniture" in description:
        stray.update(("counter", "shelf", "chest", "guild_banner"))
    if "vale_bear_cage" in pieces or ("cage" in description and "behind the opening" in description):
        stray.add("cage")
    if any(piece.startswith("vale_lane") for piece in pieces):
        stray.update(kind for kind in ("archway", "statue") if kind not in description)
    if "vale_lane_bear" in pieces:
        stray.add("fountain")
    return stray


class TownSuppressionTest(unittest.TestCase):
    def test_town_readings_lose_suppressed_kinds_through_the_real_resolver(self):
        authored = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        held = decide.hand_rooms({PREFIX + key: row for key, row in authored.items()})
        catalogue = Catalogue.read(ROOT / "data/map")
        mm = room_reading.load(ROOT / "data/map")
        town_readings, towns, stray = {}, {}, {}
        for area in TOWN_AREAS:
            with gzip.open(READINGS / f"{area}.jsonl.gz", "rt", encoding="utf-8") as handle:
                for line in handle:
                    reading = json.loads(line)
                    key = reading.get("key")
                    if key not in catalogue.ids:
                        continue
                    candidates = ingrove_stray_kinds(mm[int(catalogue.ids[key])], authored.get(key, {})) if area == "northern-anduin-vale" else set()
                    if candidates or held.get(key, {}).get("suppress"):
                        town_readings[key] = reading
                        towns[key] = area
                        stray[key] = candidates

        keys = {int(catalogue.ids[key]): key for key in town_readings}
        controls = {key: {**row, "suppress": set()} for key, row in held.items()}
        resolver = decide.Baker(mm, keys, town_readings, REG, RULES, hand=held, sets=SETS)
        without = decide.Baker(mm, keys, town_readings, REG, RULES, hand=controls, sets=SETS)
        active_towns = set()
        for rid, key in keys.items():
            with self.subTest(area=towns[key], room=town_readings[key].get("name")):
                answer = word_rules.answer(catalogue, str(rid))
                before, _ = without.room(key, rid, answer)
                after, _ = resolver.room(key, rid, answer)
                suppressed = held.get(key, {}).get("suppress", set())
                self.assertFalse(prop_kinds(after) & (suppressed | stray[key]))
                nominated = {item.get("kind") for item in town_readings[key].get("props", [])}
                self.assertTrue(stray[key] & (prop_kinds(before) | nominated) <= suppressed, "the town words and installed hand props require this suppression")
                if prop_kinds(before) & suppressed:
                    active_towns.add(towns[key])
        self.assertIn("northern-anduin-vale", active_towns, "the village suppressions must remove otherwise drawn props")
        self.assertGreater(len(active_towns), 1, "the control must draw suppressible props in more than one town")

    def test_town_prop_suppression_rejects_both_reading_items_and_word_fallbacks(self):
        for kind in ("cage", "counter", "shelf", "chest", "guild_banner", "archway", "statue", "fountain", "crops", "flowers", "anvil", "shield", "ale_barrels"):
            terrain = {"archway": "CITY", "statue": "CITY", "fountain": "CITY", "crops": "ROAD"}.get(kind, "INDOORS")
            spoken = kind.replace("_", " ")
            text = f"A {spoken} stands to the east. A bench stands here."
            source = {"props": [prop(kind, spoken, where="east"), prop("bench", "bench")]}
            fallback = {"words": [dict(word(kind, side="east", evidence=spoken), fill=True), dict(word("bench", evidence="bench"), fill=True)]}
            hand = decide.hand_rooms({PREFIX + "mume:1": {"suppress": [kind]}})
            for inputs in (source, fallback, {**source, **fallback}):
                with self.subTest(kind=kind, source=list(inputs)):
                    before, _, _ = bake(desc=text, terrain=terrain, **inputs)
                    after, _, _ = bake(desc=text, terrain=terrain, hand=hand, **inputs)
                    self.assertIn(kind, prop_kinds(before), "the unsuppressed control must actually resolve the prop")
                    self.assertIn("bench", prop_kinds(before))
                    self.assertEqual(prop_kinds(before) - {kind}, prop_kinds(after))


if __name__ == "__main__":
    unittest.main()
