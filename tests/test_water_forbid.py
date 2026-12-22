"""The old ways of deciding the water are gone and stay gone: src/ asks no WaterSheet for a level, a fall or a pad, and the bake
keeps no second bed, slope or water level (water track S1; ADR 0021 keeps a check that forbids an old way)."""
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BAKE = ("tools", "bake")
FORBIDDEN = {
    "WaterSheet decides a sheet, a fall or a pad": (("src",), ".gd", r"WaterSheet\.(sheet\(|is_fall\(|padded_labels\(|PAD\b|RISE_MOST|SLOPE|ROUND\b|FALL_)"),
    "a corner's own water level": (("src",), ".gd", r"corner_level\("),
    "a river's own dip": (("src",), ".gd", r"river_dip\("),
    "the ground answers for the water": (("src",), ".gd", r"ground\.water_of\(|surface\.room_water\b"),
    "a closed step of the water's own": (("src",), ".gd", r"WATER_CLOSE|close_step_of\(|\bclose_step\("),
    "a deck's thickness": (("src",), ".gd", r"DECK_THICKNESS: float ="),
    "beds and pools beside the reaches": (BAKE, ".py", r"\b(water_bake|wbk|wb)\.(sheet_beds|plunge_pools|lip_beds)"),
    "a second water level in heights.json": (BAKE, ".py", r"\b(fine_)?extra\[\"water\"\]"),
    "closed zones": (BAKE, ".py", r"closed_zones\("),
    "a constant copied from the game's WaterSheet": (BAKE, ".py", r"# WaterSheet\.|SHEET_SLOPE|WATER_DRY_BESIDE_MOST"),
    "a fall decided in place": (BAKE, ".py", r"drop\"\]\) >= FALL_CURTAIN"),
}
OWNERS = {"a deck's thickness": {"land_codecs.gd"}}


def lines(folders, ending):
    for top in folders:
        for base, _dirs, files in os.walk(os.path.join(ROOT, top)):
            for name in sorted(files):
                if name.endswith(ending):
                    path = os.path.join(base, name)
                    with open(path, encoding="utf-8", errors="replace") as handle:
                        for number, line in enumerate(handle, 1):
                            yield name, "%s:%d" % (os.path.relpath(path, ROOT), number), line


def found(source=lines):
    out = []
    for folders, ending in {(rule[0], rule[1]) for rule in FORBIDDEN.values()}:
        rules = {why: re.compile(rule[2]) for why, rule in FORBIDDEN.items() if rule[:2] == (folders, ending)}
        for name, where, line in source(folders, ending):
            out += ["%s %s" % (where, why) for why, pattern in rules.items() if pattern.search(line) and name not in OWNERS.get(why, ())]
    return sorted(out)


class NoOldWaterPath(unittest.TestCase):
    def test_the_old_ways_of_deciding_the_water_stay_gone(self):
        self.assertEqual(found(), [])

    def test_an_old_way_is_found(self):
        said = {".gd": ["var y = WaterSheet.sheet(cell)", "const DECK_THICKNESS: float = 0.2"], ".py": ['if float(row["drop"]) >= FALL_CURTAIN:']}
        rows = found(lambda _folders, ending: (("a" + ending, "a%s:%d" % (ending, n), line) for n, line in enumerate(said[ending], 1)))
        self.assertEqual(rows, ["a.gd:1 WaterSheet decides a sheet, a fall or a pad", "a.gd:2 a deck's thickness", "a.py:1 a fall decided in place"])


if __name__ == "__main__":
    unittest.main()
