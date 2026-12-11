"""Roads step 3 (FEAT.248): the builders' table (data/vocab/road_words.json `builders`, `builder_looks`; bake/surface/road_surfaces.py) and the
loose stones' rules (CoverPlan.ROAD_STONE_DENSITY, the road_stone piece's row in data/render/piece_kinds.json, CoverClutter's centre-line share), read from their sources."""
import json
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import cover_codecs as cc  # noqa: E402
from bake.surface import road_surfaces as rs  # noqa: E402

WORDS = rs.load_words()
BUILDERS = rs.load_builders()
PLAN = open(os.path.join(ROOT, "src/runtime/world/cover_plan.gd"), encoding="utf-8").read()
CLUTTER = open(os.path.join(ROOT, "src/runtime/world/cover_clutter.gd"), encoding="utf-8").read()
with open(os.path.join(ROOT, "data/render/piece_kinds.json"), encoding="utf-8") as _kinds:
    KINDS = json.load(_kinds)["cover"]["kinds"]


def built(who, basis="stated", what=None):
    return {"features": [["provenance", "built_by", {"who": who, "what": what} if what else who, basis, "q"]]}


def path(text):
    return ["ground", "path", text, "stated", text]


def surface(stored, text):
    stored = dict(stored)
    stored["features"] = stored["features"] + [path(text)]
    return rs.own_road("ROAD", None, stored, None, WORDS, {}, BUILDERS)[0]


class Builders(unittest.TestCase):
    def test_a_builder_word_picks_its_peoples_stone(self):
        for who, text, want in (("elven_silvan", "paved road", "white_stone"), ("elven", "cobbled road", "white_stone"),
                                ("dwarven", "paved road", "dwarven_tiles"), ("orcish", "paved road", "stony"),
                                ("trollish", "flagstone road", "stony"), ("hobbit", "flagstone road", "paved"),
                                ("numenorean", "paved road", "flagstones")):
            self.assertEqual(surface(built(who), text), want, (who, text))

    def test_unknown_or_unsure_builders_change_nothing(self):
        for stored in (built("unknown"), built("natural"), built("spiders"), built("elven", basis="guess"), {"features": []}):
            self.assertEqual(surface(stored, "paved road"), "paved")
        self.assertEqual(surface(built("mannish"), "paved road"), "paved")

    def test_earth_and_grass_stay_the_words(self):
        for who in ("elven", "dwarven", "orcish", "hobbit", "numenorean"):
            for text, want in (("grassy trail", "grassy"), ("muddy path", "mud"), ("packed dirt trail", "dirt")):
                self.assertEqual(surface(built(who), text), want, (who, text))

    def test_a_who_what_row_counts_only_for_a_way(self):
        self.assertEqual(rs.builder_of(built("dwarven", what="the old road"), BUILDERS), "dwarven")
        self.assertIsNone(rs.builder_of(built("dwarven", what="the great hall"), BUILDERS))

    def test_a_street_keeps_its_floor(self):
        got = rs.own_road("CITY", None, built("elven"), "flags", WORDS, {}, BUILDERS)[0]
        self.assertEqual(got, "flagstones")

    def test_the_table_is_closed_and_has_no_room_ids(self):
        with open(rs.WORDS, encoding="utf-8") as handle:
            table = json.load(handle)
        for key in ("builders", "builder_looks"):
            self.assertNotRegex(json.dumps(table[key]), r"\d{3,}")
        for people, rows in table["builder_looks"].items():
            self.assertIn(people, [k for k, _p in table["builders"]])
            for a, b in rows.items():
                self.assertIn(a, cc.ROAD_SURFACES)
                self.assertIn(b, cc.ROAD_SURFACES)


def density():
    body = re.search(r"const ROAD_STONE_DENSITY: Dictionary = \{(.*?)\n\}", PLAN, re.S).group(1)
    return {k: [float(x) for x in v.split(",")] for k, v in re.findall(r'"(\w+)": \[([^\]]*)\]', body)}


class LooseStones(unittest.TestCase):
    def test_none_on_kept_made_roads(self):
        d = density()
        for name in ("paved", "cobbles", "white_stone", "flagstones", "setts", "dwarven_tiles"):
            self.assertEqual(d[name][0], 0.0, name)

    def test_more_with_worse_condition(self):
        for name, row in density().items():
            self.assertEqual(row, sorted(row), name)
            self.assertGreater(row[3], row[1], name)

    def test_mud_and_sand_have_none_and_surfaces_are_known(self):
        d = density()
        self.assertNotIn("mud", d)
        self.assertNotIn("sand", d)
        for name in d:
            self.assertIn(name, cc.ROAD_SURFACES)

    def test_size_within_the_cap(self):
        low, high = KINDS["road_stone"]["height"]
        knee = 0.45     # a figure's knee height in units
        self.assertLessEqual(high, knee / 4.0)
        self.assertLess(low, high)

    def test_few_on_the_centre_line(self):
        keep = float(re.search(r"ROAD_STONE_CENTRE_KEEP: float = ([\d.]+)", CLUTTER).group(1))
        reach = float(re.search(r"ROAD_STONE_REACH: float = ([\d.]+)", CLUTTER).group(1))
        self.assertLessEqual(keep, 0.25)
        self.assertLess(reach, 0.5)


if __name__ == "__main__":
    unittest.main()
