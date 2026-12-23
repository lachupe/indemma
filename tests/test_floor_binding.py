# tier: fast
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHADER = "src/runtime/world/shaders/terrain_floor.gdshaderinc"
SLOTS = "src/runtime/rooms/floor_slots.gd"
DEFAULTED = {"seep", "groove"}


def read(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as handle:
        return handle.read()


def names(source, constant):
    body = re.search(r"const %s: Array\[StringName\] = \[(.*?)\]" % constant, source, re.S).group(1)
    return set(re.findall(r'&"(\w+)"', body))


class FloorBinding(unittest.TestCase):
    def test_every_uniform_has_a_binder_and_every_binder_a_uniform(self):
        declared = set(re.findall(r"^uniform\s+\w+\s+(\w+)", read(SHADER), re.M))
        slots = read(SLOTS)
        bound = names(slots, "BOUND") | names(slots, "PASSED")
        self.assertEqual(sorted(declared - bound - DEFAULTED), [])
        self.assertEqual(sorted(bound - declared), [])

    def test_fitted_facts_are_not_uniforms(self):
        declared = set(re.findall(r"^uniform\s+\w+\s+(\w+)", read(SHADER), re.M))
        self.assertEqual(sorted(names(read(SLOTS), "FITTED") & declared), [])


if __name__ == "__main__":
    unittest.main()
