# tier: fast
import os
import re
import sys
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, ROOT)

from bake.room_rules.room_facts import presentation  # noqa: E402

TWIN = os.path.join(ROOT, "tools", "found_gd", "rooms", "settlements.gd")
LISTS = ("OPEN_PLACE_NAMES", "ROOFLESS_BUILDING_NAMES", "ROOFLESS_OPEN_NAMES", "ENCLOSURE_NAMES", "BESIDE_NAMES")


def gd_list(source, name):
    body = re.search(r"^const %s: Array\[String\] = \[(.*?)\]" % name, source, re.M | re.S)
    return tuple(re.findall(r'"([^"]*)"', body.group(1))) if body else None


class RooflessNames(unittest.TestCase):
    def test_the_found_pass_holds_the_bake_s_name_lists(self):
        with open(TWIN, encoding="utf-8") as handle:
            source = handle.read()
        for name in LISTS:
            with self.subTest(name):
                self.assertEqual(gd_list(source, name), getattr(presentation, name))


if __name__ == "__main__":
    unittest.main()
