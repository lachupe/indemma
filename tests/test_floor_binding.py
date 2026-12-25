# tier: fast
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHADERS = ("src/runtime/world/shaders/terrain_floor.gdshaderinc", "src/runtime/world/shaders/floor_where.gdshaderinc")
SLOTS = "src/runtime/rooms/floor_slots.gd"
DEFAULTED = {"seep", "groove"}


def read(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as handle:
        return handle.read()


def declared_uniforms():
    return {name for path in SHADERS for name in re.findall(r"^uniform\s+\w+\s+(\w+)", read(path), re.M)}


def names(source, constant):
    body = re.search(r"const %s: Array\[StringName\] = \[(.*?)\]" % constant, source, re.S).group(1)
    return set(re.findall(r'&"(\w+)"', body))


class FloorBinding(unittest.TestCase):
    def test_every_uniform_has_a_binder_and_every_binder_a_uniform(self):
        declared = declared_uniforms()
        slots = read(SLOTS)
        bound = names(slots, "BOUND") | names(slots, "PASSED")
        self.assertEqual(sorted(declared - bound - DEFAULTED), [])
        self.assertEqual(sorted(bound - declared), [])

    def test_the_worn_ground_is_a_fact_and_no_shader_asks_for_it(self):
        self.assertIn("weathered", names(read(SLOTS), "FITTED"))
        self.assertNotIn("weathered", declared_uniforms())
        self.assertNotRegex(read(SHADERS[0]), r"\bweathered\b")

    def test_the_fronts_are_read_by_their_numbers(self):
        source = read(SHADERS[0])
        for name in ("wall_runs", "wall_feet", "entry_centres", "entry_half_widths", "street_widths"):
            self.assertIn("uniform vec4 %s" % name, source)
        self.assertNotIn("house_fronts", source)
        self.assertEqual(len(re.findall(r"textureGrad\(floor_stain, vec3\(p / STAIN_SPAN, feet_layer\)", source)), 1)

    def test_fitted_facts_are_not_uniforms(self):
        declared = declared_uniforms()
        self.assertEqual(sorted(names(read(SLOTS), "FITTED") & declared), [])


if __name__ == "__main__":
    unittest.main()
