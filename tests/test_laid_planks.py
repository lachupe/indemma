# tier: fast
import json
import unittest
from pathlib import Path
from unittest import mock

from tools.house_lab import whole_plan

ROOT = Path(__file__).resolve().parents[1]
KIT = ROOT / "data" / "house_kit"
MATERIALS = json.loads((KIT / "materials.json").read_text(encoding="utf-8"))["materials"]
LAID = {name for name, row in MATERIALS.items() if row.get("level_grain")}
FLAT = {"box", "hull"}


def rows_in(held):
    if isinstance(held, dict):
        if "material" in held and "shape" in held:
            yield held
        held = list(held.values())
    if isinstance(held, list):
        for each in held:
            yield from rows_in(each)


def curved(rows):
    return [row["key"] for row in rows if row["material"] in LAID and row["shape"] not in FLAT]


def look(name):
    return {field: value for field, value in MATERIALS[name].items() if field not in ("own_grain", "level_grain")}


class LaidPlanks(unittest.TestCase):
    def test_a_level_grain_is_read_from_the_part_s_own_coordinates(self):
        self.assertTrue(LAID)
        for name in LAID:
            with self.subTest(name=name):
                self.assertIs(MATERIALS[name].get("own_grain"), True)
                self.assertFalse(MATERIALS[name].get("courses"))

    def test_the_laid_plank_is_the_plank_s_own_scan_and_colour(self):
        self.assertEqual(look("laid_plank"), look("plank"))

    def test_only_flat_faces_are_laid(self):
        self.assertEqual(curved([{"key": "post", "material": "laid_plank", "shape": "cylinder"}]), ["post"])
        seen = 0
        for path in KIT.rglob("*.json"):
            text = path.read_text(encoding="utf-8")
            if not any(f'"{name}"' in text for name in LAID) or path.name == "materials.json":
                continue
            rows = list(rows_in(json.loads(text)))
            seen += sum(row["material"] in LAID for row in rows)
            with self.subTest(file=path.name):
                self.assertEqual(curved(rows), [])
        self.assertGreater(seen, 0)

    def test_a_house_on_the_land_has_one_sort_of_plank_in_its_walls(self):
        laid = 0
        for room, form in whole_plan.forms().items():
            wanted = whole_plan.choice(form, "land_plank", "plank")
            laid += wanted in LAID
            for path in (KIT / "whole_outside").glob("*.json"):
                doc = json.loads(path.read_text(encoding="utf-8"))
                found = {row["material"] for row in doc["placements"] + doc.get("shut", []) if row["key"].startswith(f"{room}/") and row["material"] in LAID | {"plank"}}
                with self.subTest(room=room, file=path.name):
                    self.assertLessEqual(found, {wanted})
        self.assertGreater(laid, 0)

    def test_the_form_s_own_row_switches_the_plank_and_nothing_else(self):
        row = {"key": "south/a", "part": "plain_end", "role": "exterior", "material": "plank", "origin": [1.0, 2.0, 3.0]}
        beam = {**row, "key": "south/b", "part": "stud", "material": "timber"}
        made = whole_plan.Laid({}, [], {"south": [row, beam]})
        form = {"wall_material": {"is": "plank"}, "wall_colour": {"is": "8f7d66"}}
        with mock.patch.object(whole_plan.broken_roof, "shut", return_value={"placements": []}):
            plain = whole_plan.land_rows("1", form, made, 0.0)
            switched = whole_plan.land_rows("1", {**form, "land_plank": {"is": "laid_plank"}}, made, 0.0)
        self.assertEqual([each["material"] for each in plain], ["plank", "timber"])
        self.assertEqual([each["material"] for each in switched], ["laid_plank", "timber"])
        self.assertEqual([{**each, "material": ""} for each in switched], [{**each, "material": ""} for each in plain])


if __name__ == "__main__":
    unittest.main()
