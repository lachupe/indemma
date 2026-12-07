import json
import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import wall_kits  # noqa: E402

FIXTURE = os.path.join(ROOT, "tests", "fixtures", "parity", "wall_kits.json")


def leaf(entry):
    return None if entry is None else [str(entry["file"]), [float(part) for part in entry["size"]], bool(entry.get("pair", False))]


def look_row(row):
    return [list(row.get("has", [])), bool(row.get("plain", False)), leaf(wall_kits.leaf_from(row))]


SHAPED = {"leaf_of": leaf, "tint_of": list, "look_row": look_row}


class WallKitsParity(unittest.TestCase):
    def test_the_python_reader_answers_the_shared_rows(self):
        with open(FIXTURE, encoding="utf-8") as handle:
            fixture = json.load(handle)
        self.assertTrue(fixture["rows"])
        with mock.patch.object(wall_kits, "table", lambda: fixture["table"]):
            for row in fixture["rows"]:
                answer = getattr(wall_kits, row["ask"])(*row["of"])
                self.assertEqual(SHAPED.get(row["ask"], lambda found: found)(answer), row["is"], "%s%s" % (row["ask"], row["of"]))

    def test_every_lookup_of_the_reader_has_a_row(self):
        with open(FIXTURE, encoding="utf-8") as handle:
            asked = {row["ask"] for row in json.load(handle)["rows"]}
        lookups = {name for name, held in vars(wall_kits).items()
                   if callable(held) and getattr(held, "__module__", "") == wall_kits.__name__} - {"table", "kits", "row", "leaf_from"}
        self.assertEqual(sorted(lookups - asked), [])


if __name__ == "__main__":
    unittest.main()
