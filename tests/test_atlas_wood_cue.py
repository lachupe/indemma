"""The atlas cues read baked sRGB colours: wood, grass, open water and marsh (FEAT.626). The water and marsh colours are read
from the baked far levels at named rooms, so a bake with other colours is judged by the shader's own lines.

    python3 -m unittest tests.test_atlas_wood_cue
"""
# reads: world
import functools
import json
import math
import os
import re
import types
import unittest

import numpy as np

from bake.far import far_levels_file
from bake.shared import mapxml

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORLD = os.path.join(ROOT, "data", "world")
SHADER = os.path.join(ROOT, "src/runtime/world/shaders/world_terrain_sampled_body.gdshaderinc")
LUMA = (0.2126, 0.7152, 0.0722)
WOODS_LINE = re.compile(r"float woods = ([^;]+);")
STEP = re.compile(r"smoothstep\(\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*,\s*(\w+)\s*\)")
WET_LINES = re.compile(r"^\t(?:float )?(\w+) = ([^;]+);$", re.M)
BAKED_WOOD = (64, 79, 64)
PALE_DRY = (123, 121, 107)
LEVEL_GRASS = (99, 110, 66)
UNITS_A_CELL = 16.0
LEVELS_JUDGED = (0, 1)
COARSEST = 2
LAST_MIP = 2


def smoothstep(low, high, value):
    t = min(1.0, max(0.0, (value - low) / (high - low)))
    return t * t * (3.0 - 2.0 * t)


def wood_cue(code, rgb):
    expression = WOODS_LINE.search(code).group(1)
    red, green, blue = (channel / 255.0 for channel in rgb)
    names = {
        "lightness": red * LUMA[0] + green * LUMA[1] + blue * LUMA[2],
        "yellow": green - blue,
        "ruddy": red - green,
        "atlas_marsh": 0.0,
    }
    expression = STEP.sub(lambda m: repr(smoothstep(float(m.group(1)), float(m.group(2)), names[m.group(3)])), expression)
    return eval(expression, {"__builtins__": {}}, names)


def shader_code():
    with open(SHADER, encoding="utf-8") as handle:
        return handle.read()


@functools.lru_cache(None)
def wet_lines(code):
    body = code[code.index("vec3 atlas_colour("):]
    lines = []
    for name, expression in WET_LINES.findall(body[:body.index("\n}")]):
        lines.append((name, compile(expression, name, "eval")))
        if name == "atlas_marsh":
            return lines
    raise AssertionError("atlas_colour() sets no atlas_marsh")


def wet_cues(code, rgb, water, marsh, marshland):
    names = {
        "atlas_base": types.SimpleNamespace(r=rgb[0], g=rgb[1], b=rgb[2]),
        "COVER_LUMA": LUMA,
        "atlas_water": water,
        "atlas_marsh": marsh,
        "marshland": marshland,
        "smoothstep": smoothstep,
        "max": max,
        "dot": lambda colour, weights: colour.r * weights[0] + colour.g * weights[1] + colour.b * weights[2],
    }
    for name, expression in wet_lines(code):
        names[name] = eval(expression, {"__builtins__": {}}, names)
    return names


class Baked:
    def __init__(self):
        self.levels, self.blobs = far_levels_file.read(WORLD)
        with open(os.path.join(WORLD, "surface.json"), encoding="utf-8") as handle:
            self.plates = json.load(handle)["plates"]
        self.rooms = mapxml.read_map(mapxml.default_map())
        self.tiles = {}

    def tile(self, key):
        if key not in self.tiles:
            shape = self.levels[key[0]]
            self.tiles[key] = [[mip.astype(np.float32) / 255.0 for mip in far_levels_file.mips_in(shape, data)]
                               for data in far_levels_file.passes_of(shape, self.blobs[key])]
        return self.tiles[key]

    def place(self, level, cell):
        shape = self.levels[level]
        east, south = cell[0] * UNITS_A_CELL, -cell[1] * UNITS_A_CELL
        column, row = far_levels_file.tile_of(shape, east, south)
        span = shape["texel"] * shape["tile"]
        return (level, column, row), (east - column * span) / shape["texel"] + shape["apron"], (south - row * span) / shape["texel"] + shape["apron"]

    def marshland(self, cell):
        key, x, y = self.place(COARSEST, cell)
        if key not in self.blobs:
            return 0.0
        marsh = self.tile(key)[0][LAST_MIP][..., 3]
        x, y = x / 2 ** LAST_MIP - 0.5, y / 2 ** LAST_MIP - 0.5
        left, top = math.floor(x), math.floor(y)
        across, down = x - left, y - top
        four = marsh[top:top + 2, left:left + 2]
        return float((four[0, 0] * (1 - across) + four[0, 1] * across) * (1 - down) + (four[1, 0] * (1 - across) + four[1, 1] * across) * down)

    def texels(self, level, room):
        cell = self.plates[room]["c"]
        key, x, y = self.place(level, cell)
        colour, bump, cover = (passes[0] for passes in self.tile(key))
        near = self.marshland(cell)
        return [(colour[row, column, :3], max(bump[row, column, 2], cover[row, column, 2]), colour[row, column, 3], near)
                for row in range(int(y) - 1, int(y) + 2) for column in range(int(x) - 1, int(x) + 2)]

    def named(self, name, terrain):
        found = [str(room) for room, row in self.rooms.items()
                 if name in row["name"] and row["terrain"] in terrain and str(room) in self.plates]
        if not found:
            raise AssertionError("no %s room named %s" % (terrain, name))
        return found


@functools.lru_cache(None)
def baked():
    return Baked()


class AtlasWoodCue(unittest.TestCase):
    def test_baked_wood_is_wood_and_level_grass_is_not(self):
        code = shader_code()
        self.assertGreater(wood_cue(code, BAKED_WOOD), 0.5)
        self.assertLess(wood_cue(code, LEVEL_GRASS), 0.1)

    def test_pale_dry_ground_in_a_drawn_marsh_takes_no_marsh_tint(self):
        pale = [channel / 255.0 for channel in PALE_DRY]
        self.assertLess(wet_cues(shader_code(), pale, 0.0, 1.0, 1.0)["atlas_marsh"], 0.1)

    def test_linear_limits_would_miss_baked_wood(self):
        linear = "float woods = smoothstep(0.0, 0.065, yellow) * (1.0 - smoothstep(0.01, 0.09, ruddy)) * (1.0 - smoothstep(0.045, 0.19, lightness));"
        self.assertLess(wood_cue(linear, BAKED_WOOD), 0.5)


@unittest.skipUnless(os.path.exists(os.path.join(WORLD, "far_levels.0.bin")) and os.path.exists(os.path.join(WORLD, "surface.json")), "no baked world")
class AtlasWaterOnTheBakedLand(unittest.TestCase):
    def greens(self, level, rooms):
        code = shader_code()
        return {room: sum(wet_cues(code, *texel)["wet"] for texel in baked().texels(level, room)) / 9.0 for room in rooms}

    def test_named_rivers_lakes_and_the_sea_never_turn_to_marsh(self):
        for name in ("Celebrant", "Brandywine", "Wide Lake", "Gulf of Lhun"):
            for level in LEVELS_JUDGED:
                for room, green in self.greens(level, baked().named(name, ("WATER", "RAPIDS"))).items():
                    self.assertLess(green, 0.35, "%s, room %s, level %d" % (name, room, level))

    def test_no_water_room_of_the_map_reads_as_marsh_on_the_fine_level(self):
        rooms = [str(room) for room, row in baked().rooms.items() if row["terrain"] in ("WATER", "RAPIDS") and str(room) in baked().plates]
        self.assertGreater(len(rooms), 1000)
        self.assertEqual([room for room, green in self.greens(0, rooms).items() if green > 0.5], [])

    def test_the_midgewater_reads_as_marsh(self):
        for level in LEVELS_JUDGED:
            greens = self.greens(level, baked().named("Midgewater Marshes", ("SHALLOW",)))
            self.assertGreater(sum(green > 0.5 for green in greens.values()) / len(greens), 0.75, "level %d" % level)

    def test_full_water_is_blue_by_its_colour_alone(self):
        code = shader_code()
        for name in ("Brandywine", "Wide Lake", "Gulf of Lhun"):
            full = [texel for room in baked().named(name, ("WATER",)) for texel in baked().texels(0, room) if texel[1] > 0.9]
            self.assertGreater(len(full), 5, name)
            opened = [wet_cues(code, colour, water, marsh, 1.0)["open_water"] for colour, water, marsh, _near in full]
            self.assertGreater(sum(opened) / len(opened), 0.95, name)

    def test_a_mixed_bank_of_the_celebrant_stays_blue(self):
        code = shader_code()
        banks = [texel for room in baked().named("Celebrant", ("WATER",)) for texel in baked().texels(0, room) if 0.2 < texel[1] < 0.6]
        self.assertGreater(len(banks), 20)
        for texel in banks:
            cues = wet_cues(code, *texel)
            self.assertGreater(cues["covered"], 0.1)
            self.assertLess(cues["wet"], 0.1)


if __name__ == "__main__":
    unittest.main()
