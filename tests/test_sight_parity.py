#!/usr/bin/env python3
# tier: fast
# guards: src/runtime/ground/sight_cone.gd src/runtime/ground/palette.gd src/runtime/world/shaders/sight_cone.gdshaderinc src/runtime/world/shaders/land_vertex.gdshaderinc bake/land_painter/land_vertex.gdshaderinc
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OWNER = "src/runtime/ground/sight_cone.gd"
CONE = "src/runtime/world/shaders/sight_cone.gdshaderinc"
LAND = "src/runtime/world/shaders/land_vertex.gdshaderinc"
PAINTER = "bake/land_painter/land_vertex.gdshaderinc"
LEAVES = {"SIGHT_AT_EYE": "AT_EYE", "FOLIAGE_CORE": "CORE", "HOUSE_KNEE": "KNEE"}
SHELL = {"HOUSE_%s" % name: "House.%s" % name for name in ("WIDE", "TALL", "CLEAR", "SOLID", "SOLID_SQUARED", "FAINT", "SILL")}
OPAQUE = {"PROP_CORE": "Props.CORE", "PROP_SPARE": "Props.SPARE", "PROP_KNEE": "Props.KNEE"}
CUT = {"cut_width": ("Land.RADIUS", "Land.WIDENS", "Land.PARALLEL_TIMES"), "cut_under": ("Land.DEPTH_HIGH",),
       "cut_away": ("Land.FROM_HIGH", "Land.FULL_HIGH")}
PAINTED = {"CUT_RADIUS": "Land.RADIUS", "CUT_WIDENS": "Land.WIDENS"}


def read(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
        return handle.read()


def script_numbers():
    out, scope = {}, ""
    for line in read(OWNER).splitlines():
        if line.startswith("class "):
            scope = line.split()[1].rstrip(":") + "."
        elif line and not line[0].isspace():
            scope = ""
        found = re.match(r"\s*const (\w+): float = (-?[0-9.]+(?:e[0-9]+)?)$", line)
        if found:
            out[scope + found[1]] = float(found[2])
    return out


def shader_consts(rel):
    return {name: float(value) for name, value in re.findall(r"^const float (\w+) = (-?[0-9.]+);$", read(rel), re.M)}


def shader_default(name, rel=LAND):
    value = re.search(r"^uniform \w+ %s = (?:vec\d\()?([-0-9., ]+)\)?;$" % name, read(rel), re.M)
    return tuple(float(part) for part in value[1].split(",")) if value else ()


class SightParity(unittest.TestCase):
    def setUp(self):
        self.script = script_numbers()

    def same(self, pairs, shader):
        for twin, owned in pairs.items():
            self.assertEqual(shader.get(twin), self.script.get(owned), "%s is not SightCone.%s" % (twin, owned))

    def test_roof_and_leaves(self):
        self.same(LEAVES, shader_consts(CONE))

    def test_opaque_things(self):
        self.same(OPAQUE, shader_consts(CONE))

    def test_opened_house_shell(self):
        self.same(SHELL, shader_consts(CONE))
        self.assertAlmostEqual(self.script["House.SOLID_SQUARED"], self.script["House.SOLID"] ** 2)
        self.assertIn("\nconst FADE_OPACITY: float = %s\n" % self.script["House.FAINT"], read("src/runtime/ground/palette.gd"))

    def test_every_number_of_the_shader_cone_has_an_owner(self):
        self.assertEqual(set(shader_consts(CONE)), set(LEAVES) | set(OPAQUE) | set(SHELL))

    def test_land_cut(self):
        for uniform, owned in CUT.items():
            self.assertEqual(shader_default(uniform), tuple(self.script.get(name) for name in owned),
                             "%s is not SightCone's %s" % (uniform, ", ".join(owned)))
        self.same(PAINTED, shader_consts(PAINTER))
        for uniform in ("cut_under", "cut_away"):
            self.assertEqual(shader_default(uniform, PAINTER), shader_default(uniform), "the painter's %s" % uniform)


if __name__ == "__main__":
    unittest.main()
