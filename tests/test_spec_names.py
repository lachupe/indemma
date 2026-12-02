"""FIX.791 step 3: a hand spec or a row's source is never named by a day that reads as a ticket number. Specs named
`mapedit_MMDD_place` (a batch's day) made MAPEDIT.1111, 1114, 1116, 1119, 1122, 1123, 1129 and 1130 "have a hand spec" they
never had. A dated spec is `hand_2026MMDD_place` (its rows `hand-2026MMDD-place`); one written for a ticket says the ticket's
id, `hand_mapedit.NNNN_place`. The pattern ends in (?!\\d), not \\b: `_` after the digits is a word character, so `\\b` let
`mapedit_1119_place` through."""
import gzip
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATE_AS_ID = re.compile(r"mapedit[_-]?\d{4}(?!\d)")
TAG = re.compile(r"\(tools/place_by_hand\.py, ([^)]+)\)")


class SpecNames(unittest.TestCase):
    def test_no_spec_or_applied_list_is_named_mapedit_and_four_digits(self):
        folder = os.path.join(ROOT, "tools", "place_by_hand")
        found = [os.path.relpath(os.path.join(base, name), ROOT) for base, _, names in os.walk(folder) for name in names
                 if DATE_AS_ID.search(name)]
        self.assertEqual(found, [])

    def test_no_spec_names_itself_so(self):
        import json
        found = []
        for base, _, names in os.walk(os.path.join(ROOT, "tools", "place_by_hand")):
            for name in names:
                if name.endswith((".json", ".held")) and base.endswith("place_by_hand"):
                    try:
                        spec = json.load(open(os.path.join(base, name), encoding="utf-8"))
                    except ValueError:
                        continue
                    if isinstance(spec, dict) and DATE_AS_ID.search(str(spec.get("name", ""))):
                        found.append("%s: %s" % (name, spec["name"]))
        self.assertEqual(found, [])

    def test_no_row_source_is_named_so(self):
        found = []
        for base, _, names in os.walk(os.path.join(ROOT, "data")):
            for name in names:
                path = os.path.join(base, name)
                if name.endswith(".json"):
                    text = open(path, encoding="utf-8", errors="replace").read()
                elif name.endswith(".json.gz"):
                    text = gzip.open(path).read().decode("utf-8", "replace")
                else:
                    continue
                found += ["%s: %s" % (os.path.relpath(path, ROOT), tag) for tag in set(TAG.findall(text)) if DATE_AS_ID.search(tag)]
        self.assertEqual(found, [])


if __name__ == "__main__":
    unittest.main()
