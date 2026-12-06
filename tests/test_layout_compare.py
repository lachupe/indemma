import io
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))

import layout_compare


def room(world, storey=0, scale=1.0, display="world", space="world", centre=(0.0, 0.0), area="Bree"):
    return {"key": "", "name": "a room", "frame": space, "space": space, "display": display, "world": list(world),
            "centre": list(centre), "storey": storey, "scale": scale, "size": [1.0, 1.0], "area": area}


REFERENCE = {
    "rooms": {
        "1": room((0.0, 0.0, 0.0)),
        "2": room((10.0, 0.0, 0.0)),
        "3": room((0.0, 0.0, 5.0), space="house:1", display="portal"),
        "4": room((20.0, 0.0, 0.0)),
    },
    "spaces": {"house:1": {"kind": "house", "display": "portal", "members": ["3"], "scale": 1.0,
                           "world": {"origin": [0.0, 0.0, 5.0]}}},
}

NOW = {
    "rooms": {
        "1": room((0.0, 0.0, 0.0)),
        "2": room((13.0, 0.0, 4.0), storey=1),
        "3": room((0.0, 0.0, 5.0), space="house:1", display="miniature", scale=0.5),
        "5": room((0.0, 0.0, 0.0)),
    },
    "spaces": {"house:1": {"kind": "house", "display": "miniature", "members": ["3"], "scale": 0.5,
                           "world": {"origin": [0.0, 0.0, 7.0]}}},
}


class LayoutCompareTest(unittest.TestCase):
    def test_every_change_is_listed_with_its_distance(self):
        rows = layout_compare.compare(REFERENCE, NOW)
        found = {(row["what"], row["id"], row["change"]): row["distance"] for row in rows}
        self.assertAlmostEqual(found[("room", "2", "moved")], 5.0)
        self.assertEqual(found[("room", "2", "storey")], 1)
        self.assertIn(("room", "3", "display"), found)
        self.assertIn(("room", "3", "scale"), found)
        self.assertIn(("room", "4", "gone"), found)
        self.assertIn(("room", "5", "added"), found)
        self.assertAlmostEqual(found[("space", "house:1", "moved")], 2.0)
        self.assertIn(("space", "house:1", "display"), found)
        self.assertNotIn("1", {row["id"] for row in rows})

    def test_places_sorted_by_largest_change(self):
        grouped = layout_compare.by_place(layout_compare.compare(REFERENCE, NOW))
        self.assertEqual(grouped[0][0], "Bree")
        self.assertEqual(grouped[0][1][0]["distance"], 5.0)

    def test_report_and_csv(self):
        rows = layout_compare.compare(REFERENCE, NOW)
        out = io.StringIO()
        layout_compare.report(rows, out, 10, 5)
        self.assertIn("room moved", out.getvalue())
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "changes.csv")
            layout_compare.write_csv(rows, path)
            with open(path) as handle:
                self.assertEqual(len(handle.read().strip().splitlines()), len(rows) + 1)


if __name__ == "__main__":
    unittest.main()
