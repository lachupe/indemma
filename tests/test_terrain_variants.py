# tier: fast
# guards: src data/render tests/*.gd tools/*.gd
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GONE = re.compile(r'terrain_land|(?<![a-z_])terrain_(?:body|water|bottom)\b|\b(?:WATER|BOTTOM)_FLOOR\b')


def names_of_gone_shaders(top, suffixes):
    found = []
    for dirpath, _, names in os.walk(os.path.join(ROOT, top)):
        for name in names:
            if not name.endswith(suffixes):
                continue
            path = os.path.join(dirpath, name)
            with open(path, encoding='utf-8', errors='ignore') as handle:
                if GONE.search(handle.read()):
                    found.append(os.path.relpath(path, ROOT))
    return found


class TheOldFloors(unittest.TestCase):
    def test_nothing_names_a_shader_the_floor_shaders_replaced(self):
        found = names_of_gone_shaders('src', ('',)) + names_of_gone_shaders('data/render', ('',))
        found += names_of_gone_shaders('tests', ('.gd',)) + names_of_gone_shaders('tools', ('.gd',))
        self.assertEqual(found, [])


if __name__ == '__main__':
    unittest.main()
