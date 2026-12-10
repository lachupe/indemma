import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOLDERS = ("src", "bake", "tools", "tests", "scenes")
NULL_DEFAULT = re.compile(r"\.get_meta\([^()]*,\s*null\s*\)")


class MetaNullDefaultForbid(unittest.TestCase):
    def test_no_get_meta_with_a_null_default(self):
        found = []
        for folder in FOLDERS:
            for base, _dirs, files in os.walk(os.path.join(ROOT, folder)):
                for name in files:
                    if not name.endswith(".gd"):
                        continue
                    path = os.path.join(base, name)
                    with open(path, encoding="utf-8") as handle:
                        for number, line in enumerate(handle, 1):
                            if NULL_DEFAULT.search(line):
                                found.append("%s:%d" % (os.path.relpath(path, ROOT), number))
        self.assertEqual(found, [], "get_meta(name, null) logs an error when the meta is missing; use TypedRead.meta(object, name)")


if __name__ == "__main__":
    unittest.main()
