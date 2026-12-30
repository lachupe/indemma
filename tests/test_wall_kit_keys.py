import collections
import json
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]


class WallKitKeys(unittest.TestCase):
    def test_no_key_is_written_twice(self):
        doubled = []

        def pairs(found):
            doubled.extend(key for key, count in collections.Counter(key for key, _ in found).items() if count > 1)
            return dict(found)

        for path in ("data/props/wall_kits.json", "data/house_kit/materials.json", "data/house_kit/dwarven_stairs.json"):
            json.loads((ROOT / path).read_text(encoding="utf-8"), object_pairs_hook=pairs)
            self.assertEqual([], doubled, "%s: the last row wins silently" % path)


if __name__ == "__main__":
    unittest.main()
