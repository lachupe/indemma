# reads: world
import gzip
import json
import os
import unittest

from bake.inputs import ring_course
from bake.shared import paths

EDGES = os.path.join(paths.ROOT, "data", "world", "edges.json.gz")
WAYS = os.path.join(paths.ROOT, "data", "world", "ways.json.gz")


class RingGatesBaked(unittest.TestCase):
    def test_ring_gate_faces_match_shipped_ways(self):
        if not (os.path.exists(EDGES) and os.path.exists(WAYS)):
            self.skipTest("no shipped world files here")
        with gzip.open(EDGES, "rt", encoding="utf-8") as handle:
            edges_doc = json.load(handle)
        with gzip.open(WAYS, "rt", encoding="utf-8") as handle:
            way_sides = (json.load(handle).get("sides") or {}).get("rows") or {}
        edge_sides = (edges_doc.get("sides") or {}).get("rows") or {}
        room_rows = ring_course.frame_rooms(edges_doc.get("frames") or {})
        courses = ring_course.read()
        matched = []
        for key, wrow in sorted(way_sides.items()):
            actual = tuple(sorted(((wrow.get("leaf") or {}).get("hung") or {}).get("stands") or ()))
            predicted = ring_course.gate_faces(edge_sides.get(key), room_rows, courses)
            self.assertEqual(predicted, actual, key)
            if actual:
                matched.append((key, actual))
        self.assertTrue(matched)


if __name__ == "__main__":
    unittest.main()
