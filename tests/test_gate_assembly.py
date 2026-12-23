import copy
import json
import unittest

from bake.inputs import gate_assembly, ring_course
from bake.side_pieces import city_ring, side_kits

PIECES = {name: {"path": "res://assets/props/logs/%s.glb" % name} for name in ("run", "tower", "leaf")}
DOC = {"_comment": "words", "kit": "log-gate", "opening": {"width": 3.4, "height": 4.2}, "wall": {"piece": "run"},
       "parts": {"left": {"piece": "tower", "position": [-2.5, 0, 0.0]}},
       "leaves": {"piece": "leaf", "offset": [0.85, 0.0, 0.0],
                  "left": {"hinge": [-1.7, 0.0, 0.2], "axis": [0.0, 1.0, 0.0], "stretch": [1.0, 1.0, 1.0]},
                  "right": {"hinge": [1.7, 0.0, 0.2], "axis": [0.0, -1.0, 0.0], "stretch": [-1.0, 1.0, 1.0]}}}


class Reader(unittest.TestCase):
    def test_every_number_and_model_of_the_file_is_read(self):
        got = gate_assembly.assembly_of(DOC, PIECES)
        self.assertEqual((got.kit, got.width, got.height, got.wall, got.leaf), ("log-gate", 3.4, 4.2, "props/logs/run", "props/logs/leaf"))
        self.assertEqual(got.parts, (gate_assembly.GatePart("props/logs/tower", (-2.5, 0.0, 0.0)),))
        self.assertEqual(got.leaf_offset, (0.85, 0.0, 0.0))
        self.assertEqual([leaf.hinge[0] for leaf in got.leaves], [-1.7, 1.7])
        self.assertEqual([leaf.stretch for leaf in got.leaves], [(1.0, 1.0, 1.0), (-1.0, 1.0, 1.0)])
        json.dumps(got)

    def test_a_field_nobody_reads_a_missing_one_and_a_wrong_one_are_refused(self):
        def changed(*path, value=None, drop=False):
            doc = copy.deepcopy(DOC)
            at = doc
            for key in path[:-1]:
                at = at[key]
            if drop:
                del at[path[-1]]
            else:
                at[path[-1]] = value
            return doc
        for doc in (changed("cabin", value={}), changed("parts", "left", "yaw_degrees", value=90.0), changed("wall", drop=True), changed("leaves", "right", drop=True),
                    changed("opening", "width", value=0.0), changed("opening", "height", value=float("nan")), changed("parts", value={}), changed("kit", value=""),
                    changed("wall", "piece", value="unknown"), changed("leaves", "offset", value=[1.0, 2.0]), changed("leaves", "left", "axis", value=[0.0, True, 0.0])):
            with self.assertRaises(ValueError):
                gate_assembly.assembly_of(doc, PIECES)


class Installed(unittest.TestCase):
    def setUp(self):
        self.gate = gate_assembly.read()
        self.half = city_ring.gate_half(self.gate)

    def spans(self, part):
        lo, hi = side_kits.box(part.file)
        return [(part.position[i] + float(lo[i]), part.position[i] + float(hi[i])) for i in range(3)]

    def test_every_palisade_of_a_course_names_the_installed_gate(self):
        named = [part["assembly"] for course in ring_course.read().values() for part in ring_course.parts(course) if part["kind"] == "palisade"]
        self.assertEqual(set(named) - {self.gate.kit}, set())

    def test_the_shut_leaves_fill_the_opening_and_meet_in_its_middle(self):
        lo, hi = side_kits.box(self.gate.leaf)
        ends = []
        for leaf in self.gate.leaves:
            at = [leaf.hinge[0] + leaf.stretch[0] * (self.gate.leaf_offset[0] + float(x)) for x in (lo[0], hi[0])]
            ends.append((min(at), max(at)))
            self.assertEqual(leaf.hinge[1], 0.0)
        ends.sort()
        self.assertAlmostEqual(ends[0][0], -self.gate.width / 2.0, delta=0.02)
        self.assertAlmostEqual(ends[1][1], self.gate.width / 2.0, delta=0.02)
        self.assertAlmostEqual(ends[0][1], ends[1][0], delta=0.02)
        self.assertAlmostEqual(float(hi[1]), self.gate.height, delta=0.02)

    def test_nothing_but_the_leaves_stands_in_the_opening(self):
        towers = [self.spans(part) for part in self.gate.parts if part.position[0]]
        self.assertEqual(len(towers), 2)
        for (x0, x1), (y0, _), _ in towers:
            self.assertEqual(y0, 0.0)
            self.assertTrue(x1 < -self.gate.width / 2.0 or x0 > self.gate.width / 2.0)
        for part in self.gate.parts:
            if part.position[1] > 0.0:
                self.assertGreater(self.spans(part)[1][0], self.gate.height)
        self.assertGreater(self.half, self.gate.width / 2.0)


if __name__ == "__main__":
    unittest.main()
