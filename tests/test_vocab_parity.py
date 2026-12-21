"""The shared vocabularies (ARCH.6, data/vocab/*.json): every Python name that holds one is the file's, and no copy of the tables is
left in the sources. tests/vocab_parity_smoke.gd is the GDScript twin (MapElevation, RoomBorders, FaceDressing).

    python3 -m unittest tests.test_vocab_parity
"""
# reads: world
import json
import os
import re
import sys
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)  # the project, for the package bake
from bake.land import story
from bake.shared import story_levels
from bake.shared import common, vocab  # noqa: E402
import vocab_directions as ways  # noqa: E402


def raw(name):
    with open(os.path.join(ROOT, "data", "vocab", name + ".json"), encoding="utf-8") as handle:
        return json.load(handle)


def source(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as handle:
        return handle.read()


class TerrainKinds(unittest.TestCase):
    def test_files_are_well_formed(self):
        kinds = raw("terrain_kinds")
        for kind in ("enclosed", "built_or_dug", "water", "water_and_under", "open_water", "natural", "closed_to_open_door", "rock_look", "surround_skipped",
                     "town", "walled", "pivot_barred", "indoor", "every"):
            self.assertTrue(kinds[kind], kind)
            self.assertEqual(len(set(kinds[kind])), len(kinds[kind]), kind + " lists a name twice")
            self.assertEqual(vocab.terrain(kind), tuple(kinds[kind]))

    def test_terrain_classes_across_ground_walls_and_caves(self):
        from bake.cave_shell import rooms
        from bake.inputs import readings_sides
        from bake.land import settle
        from bake.layout_py import ground_choice, map_layout
        from bake.room_rules.room_facts import look
        from bake.side_pieces import hold_proofs, side_compose
        from bake.surface import surface_io, surface_plates

        indoor = {"INDOORS", "TUNNEL", "CAVERN"}
        classes = {
            "town": ({"CITY", "INDOORS"}, (readings_sides.TOWN_TERRAIN,)),
            "indoor": (indoor, (rooms.CAVE_TERRAINS,)),
            "walled": (indoor | {"CITY"}, (look.WALLED, hold_proofs.BUILT_TERRAIN)),
            "enclosed": (indoor | {"UNDERWATER"}, (ground_choice.PLATE_TERRAINS, surface_plates.PLATE_TERRAINS)),
            "built_or_dug": (indoor | {"CITY", "UNDERWATER"}, (settle.BUILT_OR_DUG, map_layout.BUILT_OR_DUG,
                                                              story.STORY_INDOOR, story.DIP_TERRAIN, surface_io.BUILT_TERRAINS)),
        }
        for kind, (expected, readers) in classes.items():
            with self.subTest(kind=kind):
                self.assertEqual(set(vocab.terrain(kind)), expected)
                for names in readers:
                    self.assertEqual(set(names), expected)
        self.assertEqual(set(side_compose.PLATE_TERRAINS), set(look.WALLED) | {"BUILDING"})

    def test_bake_names_hold_the_file(self):
        self.assertEqual(common.ENCLOSED, set(vocab.terrain("enclosed")))
        self.assertEqual(common.ENCLOSED_TERRAIN, set(vocab.terrain("built_or_dug")))
        self.assertEqual(common.WATER_TERRAINS, vocab.terrain("water"))
        self.assertEqual(common.WATERY, set(vocab.terrain("water")))

    def test_tools_hold_the_file(self):
        from bake.inputs import room_reading
        import special_places
        from bake.facts import terrain_facts
        import relief_read
        import updown_steps
        self.assertEqual(room_reading.ENCLOSED, vocab.terrain("enclosed"))
        self.assertEqual(special_places.ENCLOSED, vocab.terrain("enclosed"))
        self.assertEqual(terrain_facts.ENCLOSED, set(vocab.terrain("enclosed")))
        self.assertEqual(relief_read.ENCLOSED, set(vocab.terrain("enclosed")))
        self.assertEqual(relief_read.WATERY, set(vocab.terrain("water")))
        self.assertEqual(updown_steps.WATER, vocab.terrain("water_and_under"))

    def test_no_local_copy_left(self):
        for path in ("bake/shared/common.py", "tools/room_reading.py", "tools/special_places.py", "tools/relief_read.py", "bake/facts/terrain_facts.py"):
            self.assertIsNone(re.search(r"['\"]INDOORS['\"], ['\"]TUNNEL['\"]", source(path)), path + " copies ENCLOSED")


class Directions(unittest.TestCase):
    def test_file_is_well_formed(self):
        spec = raw("directions")
        self.assertEqual(spec["order"], ["north", "east", "south", "west", "up", "down"])
        self.assertEqual(set(spec["letter"]), set(spec["order"]))
        self.assertEqual(len(set(spec["letter"].values())), 6)
        for name, back in spec["opposite"].items():
            self.assertEqual(spec["opposite"][back], name)

    def test_readers(self):
        spec = raw("directions")
        self.assertEqual(ways.directions(), tuple(spec["order"]))
        self.assertEqual(ways.directions(4), tuple(spec["order"][:4]))
        self.assertEqual(ways.letters(), spec["letter"])
        self.assertEqual(ways.names(), {v: k for k, v in spec["letter"].items()})
        self.assertEqual(ways.opposite(), spec["opposite"])
        self.assertEqual(ways.opposite(4), {k: spec["opposite"][k] for k in spec["order"][:4]})
        self.assertEqual(ways.opposite(letters=True), {"n": "s", "s": "n", "e": "w", "w": "e", "u": "d", "d": "u"})

    def test_tools_hold_the_file(self):
        import exits_census
        import pandora_place
        import reading_targets
        import readings_dryrun_heights
        import relief_read
        import room_scout
        import weather_logs
        self.assertEqual(relief_read.LETTER, ways.letters())
        self.assertEqual(relief_read.OPPOSITE, ways.opposite(letters=True))
        self.assertEqual(reading_targets.LETTER, ways.letters(4))
        self.assertEqual(readings_dryrun_heights.OPP, ways.opposite(letters=True))
        self.assertEqual(readings_dryrun_heights.SHORT, ways.letters())
        self.assertEqual(pandora_place.BACK, ways.opposite(letters=True))
        self.assertEqual(pandora_place.SIDE, ways.names())
        self.assertEqual(room_scout.DIRS, ways.directions())
        self.assertEqual(room_scout.LETTER, ways.letters())
        self.assertEqual(exits_census.DIRS, list(ways.directions()))
        self.assertEqual(exits_census.OPP, ways.opposite())
        self.assertEqual(weather_logs.OPPOSITE, ways.opposite(4))

    def test_no_local_copy_left(self):
        for path in ("tools/relief_read.py", "tools/reading_targets.py", "tools/readings_dryrun_heights.py", "tools/pandora_place.py",
                     "tools/room_scout.py", "tools/exits_census.py", "tools/weather_logs.py", "tools/block_texts_study.py"):
            self.assertIsNone(re.search(r"['\"]u['\"]: ['\"]d['\"]|['\"]up['\"]: ['\"]u['\"]|['\"]n['\"]: ['\"]s['\"], ['\"]s['\"]: ['\"]n['\"]|['\"]north['\"]: ['\"]south['\"]", source(path)),
                              path + " copies a direction table")


class StepWords(unittest.TestCase):
    def test_elevation_table_is_the_story(self):
        rows = raw("step_words")["elevation"]["rows"]
        self.assertEqual(len(rows), 4)
        self.assertEqual([(step, rx.pattern) for step, rx in story.STORY_STEPS], [(row["step"], row["pattern"]) for row in rows])
        self.assertEqual(story_levels.STORY_STEP_DEFAULT, raw("step_words")["elevation"]["default"])
        for row in rows:
            self.assertEqual(story.story_step_of({"name": "a " + row["word"], "desc": ""}), max(
                s for s, rx in story.STORY_STEPS if rx.search("a " + row["word"])))

    def test_strongest_first(self):
        steps = [row["step"] for row in raw("step_words")["elevation"]["rows"]]
        self.assertEqual(steps, sorted(steps, reverse=True))

    def test_planes_faces_table_is_the_file(self):
        from bake.planes import planes_faces as pf
        spec = raw("step_words")["planes_faces"]
        self.assertEqual([(rx.pattern, v) for rx, v in pf.STEP_WORDS], [(r["pattern"], r["far"]) for r in spec["rows"]])
        self.assertEqual(pf.STEP_DEFAULT, spec["far_default"])
        self.assertEqual([(rx.pattern, v) for rx, v in pf.STEP_WORDS_NEIGHBOUR], [(r["pattern"], r["neighbour"]) for r in spec["rows"]])
        self.assertEqual(pf.STEP_DEFAULT_NEIGHBOUR, spec["neighbour_default"])

    def test_planes_faces_stays_tuned_apart(self):
        spec = raw("step_words")["planes_faces"]
        elevation = raw("step_words")["elevation"]["rows"]
        self.assertNotEqual([r["neighbour"] for r in spec["rows"]], [r["step"] for r in elevation])

    def test_updown_steps_reads_the_neighbour_column(self):
        import updown_steps
        table, default = updown_steps.step_words()
        spec = raw("step_words")["planes_faces"]
        self.assertEqual([(rx.pattern, v) for rx, v in table], [(r["pattern"], r["neighbour"]) for r in spec["rows"]])
        self.assertEqual(default, spec["neighbour_default"])

    def test_no_local_copy_left(self):
        # a pattern of the file written out in a source: as a Python raw string, or as a GDScript string (backslashes doubled)
        spec = raw("step_words")
        patterns = [row["pattern"] for row in spec["elevation"]["rows"]] + [row["pattern"] for row in spec["planes_faces"]["rows"]]
        for path in ("bake/land/story.py", "bake/planes/planes_faces.py", "tools/updown_steps.py", "tools/found_gd/ground/map_elevation.gd"):
            text = source(path)
            for pattern in patterns:
                self.assertNotIn(pattern, text, path + " copies a step pattern")
                self.assertNotIn(pattern.replace("\\", "\\\\"), text, path + " copies a step pattern")

    def test_bake_holds_no_inline_water_set(self):
        # a set of two or more water terrains written inline in a collection (`in (...)`, `in {...}`, `& {...}`), anywhere in the bake
        # package: it is vocab.terrain(kind) (or common.WATERY)
        inline = re.compile(r"(?:\bin|&)\s*[({][^)}]*\"(?:WATER|SHALLOW|RAPIDS|UNDERWATER)\"[^)}]*\"(?:WATER|SHALLOW|RAPIDS|UNDERWATER)\"[^)}]*[)}]")
        folder = os.path.join(ROOT, "bake")
        for name in sorted(os.listdir(folder)):
            if name.endswith(".py"):
                with open(os.path.join(folder, name), encoding="utf-8") as handle:
                    for number, line in enumerate(handle, 1):
                        self.assertIsNone(inline.search(line), "bake/%s:%d writes a set of water terrains inline: %s" % (name, number, line.strip()))

    def test_bake_holds_no_direction_table_of_its_own(self):
        # the six ways' letters, opposites and names are directions.json's (bake/shared/vocab.py)
        table = re.compile(r"^[A-Z_]+ = \{[\"'](?:n|e|s|w|north|east|south|west)[\"']: [\"']\w+[\"']")
        folder = os.path.join(ROOT, "bake")
        for name in sorted(os.listdir(folder)):
            if name.endswith(".py"):
                with open(os.path.join(folder, name), encoding="utf-8") as handle:
                    for number, line in enumerate(handle, 1):
                        self.assertIsNone(table.search(line), "bake/%s:%d is a direction table: %s" % (name, number, line.strip()))

class HashNoise(unittest.TestCase):
    """data/vocab/hash_noise.json: the constants and vectors of the CPU hashes; ValueHash (GDScript), terrain.cpp and bake/shared/noise.py each keep one definition."""

    def spec(self):
        return raw("hash_noise")

    @staticmethod
    def cell(spec, a, b, salt):
        k1, k2, k3 = spec["multipliers"]
        h = ((a * k1) ^ (b * k2) ^ (salt * k3)) & 0xFFFFFFFF
        h ^= h >> spec["shifts"][0]
        h = (h * spec["mix"]) & 0xFFFFFFFF
        h ^= h >> spec["shifts"][1]
        return h & spec["keep"]

    @staticmethod
    def lattice(spec, i, j, offset):
        h = (i * spec["multipliers"][0] + j * spec["multipliers"][1] + offset) & spec["mask"]
        h = ((h ^ (h >> spec["shifts"][0])) * spec["mix"]) & spec["mask"]
        return (h ^ (h >> spec["shifts"][1])) & spec["keep"]

    def test_vectors_are_the_constants(self):
        spec = self.spec()
        for a, b, salt, want in spec["cell_hash"]["vectors"]:
            self.assertEqual(self.cell(spec["cell_hash"], a, b, salt), want, (a, b, salt))
        for i, j, offset, want in spec["lattice"]["vectors"]:
            self.assertEqual(self.lattice(spec["lattice"], i, j, offset), want, (i, j, offset))
        for x, y, want in spec["lattice24"]["vectors"]:
            self.assertEqual(self.lattice(spec["lattice24"], x, y, 0), want, (x, y))

    def test_bake_noise_is_the_lattice(self):
        import numpy as np
        from bake.shared import noise
        spec = self.spec()["lattice"]
        for i, j, offset, want in spec["vectors"]:
            if offset == 0:
                got = noise._lattice(np.array([i], dtype=np.int64), np.array([j], dtype=np.int64))[0]
                self.assertEqual(round(got * spec["keep"]), want, (i, j))
                mixed = noise._mixed(np.array([i], dtype=np.int64).astype(np.uint32) * noise._A + np.array([j], dtype=np.int64).astype(np.uint32) * noise._B)[0]
                self.assertEqual(float(mixed), float(got), (i, j))
        self.assertEqual([int(noise._A), int(noise._B), int(noise._K), int(noise._M)], spec["multipliers"] + [spec["mix"], spec["mask"]])

    def test_sources_hold_the_constants(self):
        spec = self.spec()
        cell, lattice, lattice24 = spec["cell_hash"], spec["lattice"], spec["lattice24"]
        numbers = re.compile(r"0[xX][0-9A-Fa-f]+|\d+")
        gd = source("src/shared/core/value_hash.gd")
        written = {int(token, 16 if token.lower().startswith("0x") else 10) for token in numbers.findall(gd)}
        for number in cell["multipliers"] + [cell["mix"], cell["keep"]] + lattice["multipliers"] + [lattice["mix"], lattice["mask"], lattice["keep"], lattice24["keep"]]:
            self.assertIn(number, written, "value_hash.gd lacks the spec's %d" % number)
        cpp = source("native/band_body/src/terrain.cpp")
        written = {int(token.rstrip("ul"), 16) if token.lower().startswith("0x") else int(token.rstrip("ul")) for token in re.findall(r"(?:0[xX][0-9A-Fa-f]+|\d+)(?:ull|u)?", cpp)}
        for number in cell["multipliers"][:2] + [cell["mix"], cell["keep"]] + lattice24["multipliers"] + [lattice24["mix"], lattice24["mask"], lattice24["keep"]]:
            self.assertIn(number, written, "terrain.cpp lacks the spec's %d" % number)

    def test_one_definition_per_language(self):
        # no other source of the client or the bake writes a hash this spec holds
        pairs = (("1597334677", "3812015801"), ("374761393", "668265263"))
        allowed = {"src/shared/core/value_hash.gd", "bake/shared/noise.py", "bake/land/land_blend.py"}
        for folder in ("src", "bake", "tools"):
            for base, _dirs, files in os.walk(os.path.join(ROOT, folder)):
                for name in files:
                    if not name.endswith((".gd", ".py")):
                        continue
                    path = os.path.relpath(os.path.join(base, name), ROOT)
                    if path in allowed:
                        continue
                    with open(os.path.join(base, name), encoding="utf-8") as handle:
                        text = handle.read()
                    for pair in pairs:
                        self.assertFalse(all(number in text for number in pair), path + " writes a hash of data/vocab/hash_noise.json out")


class GroundColours(unittest.TestCase):
    def test_reader_is_the_file(self):
        spec = raw("ground_colours")
        self.assertEqual(vocab.ground_colours(), spec["colours"])
        self.assertEqual(vocab.ground_colour("NO_SUCH_TERRAIN"), spec["none"])
        for name, value in list(spec["colours"].items()) + [("none", spec["none"])]:
            self.assertRegex(value, r"^[0-9a-f]{6}$", name)


if __name__ == "__main__":
    unittest.main()
