import json
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.layout_py import found_fresh


NOW = {"rules": "r1", "rule_inputs": "a", "layout_inputs": "L1"}


def valid_found(**overrides):
    doc = {
        "found": {"rules": "r1", "layers": {"rule_inputs": "a", "layout_inputs": "L1"}},
        "spaces": {"s1": {"rooms": ["mume:1"]}},
        "bake": {"layers": "L1", "spaces": {"s1": {}}, "positions": {}},
    }
    doc.update(overrides)
    return doc


class FoundFreshTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.found = os.path.join(self.tmp.name, "found.json")
        self.sides = os.path.join(self.tmp.name, "readings_sides.json")

    def write(self, path, data):
        with open(path, "w", encoding="utf-8") as handle:
            json.dump(data, handle)

    def test_fresh_found_and_readings_sides_pass(self):
        self.write(self.found, valid_found())
        self.write(self.sides, {"rooms": {"mume:1": {"boundaries": {"north": "wall"}}}})
        with mock.patch("bake.inputs.readings_sides.build", return_value=({"mume:1": {"boundaries": {"north": "wall"}}}, {})), \
                mock.patch("bake.layout_py.found_fresh.current_stamps", return_value=NOW):
            self.assertEqual(found_fresh.main(["--map=m", "--found=" + self.found, "--sides=" + self.sides]), 0)

    def test_missing_or_stale_found_is_refused(self):
        with self.assertRaises(found_fresh.StaleAuthoring):
            found_fresh.check_found(self.found, NOW)
        self.write(self.found, valid_found(bake={"layers": "OLD", "spaces": {"s1": {}}}))
        with self.assertRaises(found_fresh.StaleAuthoring):
            found_fresh.check_found(self.found, NOW)
        self.write(self.found, valid_found(bake={}))
        with self.assertRaises(found_fresh.StaleAuthoring):
            found_fresh.check_found(self.found, NOW)
        doc = valid_found()
        doc["found"]["layers"]["land"] = "L0"
        self.write(self.found, doc)
        with self.assertRaises(found_fresh.StaleAuthoring):
            found_fresh.check_found(self.found, NOW)
        doc = valid_found()
        doc["spaces"]["s1"]["placed"] = {"at": [0, 0]}
        self.write(self.found, doc)
        with self.assertRaises(found_fresh.StaleAuthoring):
            found_fresh.check_found(self.found, NOW)

    def test_found_made_from_other_inputs_than_now_is_refused(self):
        self.write(self.found, valid_found())
        self.assertEqual(found_fresh.check_found(self.found, NOW)["layers"], "L1")
        for name in NOW:
            with self.assertRaises(found_fresh.StaleAuthoring):
                found_fresh.check_found(self.found, dict(NOW, **{name: "moved"}))

    def test_missing_or_stale_readings_sides_is_refused(self):
        with self.assertRaises(found_fresh.StaleAuthoring):
            found_fresh.check_readings_sides("m", self.sides)
        self.write(self.sides, {"rooms": {"mume:1": {"boundaries": {"north": "wall"}}}})
        with mock.patch("bake.inputs.readings_sides.build", return_value=({"mume:1": {"boundaries": {"north": "cliff"}}}, {})):
            with self.assertRaises(found_fresh.StaleAuthoring):
                found_fresh.check_readings_sides("m", self.sides)
        self.write(self.found, valid_found())
        with mock.patch("bake.inputs.readings_sides.build", return_value=({"mume:2": {}}, {})), \
                mock.patch("bake.layout_py.found_fresh.current_stamps", return_value=NOW):
            self.assertEqual(found_fresh.main(["--map=m", "--found=" + self.found, "--sides=" + self.sides]), 1)


if __name__ == "__main__":
    unittest.main()
