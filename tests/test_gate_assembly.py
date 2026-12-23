import copy
import json
import os
import tempfile
import unittest
from itertools import pairwise
from unittest import mock

from bake import step_folders
from bake.inputs import gate_assembly, ring_course, town_hedge
from bake.shared import manifest
from bake.side_pieces import city_ring, frame_land, side_keys, side_kits

PIECES = {name: {"path": "res://assets/props/logs/%s.glb" % name} for name in ("run", "tower", "leaf", "post", "buttress", "arch")}
WIDTHS = {"props/logs/run": 4.0, "props/logs/tower": 3.2, "props/logs/arch": 9.0, "props/logs/leaf": 1.7, "props/logs/post": 1.0, "props/logs/buttress": 1.0}
ROW = {"opening": {"width": 3.4, "height": 4.2}, "wall": {"piece": "run", "length": 4.0, "handed": "alternate"},
       "joint": {"piece": "buttress", "every": 2, "forward": 0.3}, "tower": {"piece": "post"}, "corners": "all",
       "parts": {"left": {"piece": "tower", "position": [-3.5, 0, 0.0]}, "right": {"piece": "tower", "position": [3.5, 0, 0.0]}},
       "leaves": {"piece": "leaf", "offset": [0.85, 0.0, 0.0],
                  "left": {"hinge": [-1.7, 0.0, 0.2], "axis": [0.0, 1.0, 0.0], "stretch": [1.0, 1.0, 1.0]},
                  "right": {"hinge": [1.7, 0.0, 0.2], "axis": [0.0, -1.0, 0.0], "stretch": [-1.0, 1.0, 1.0]}}}
DOC = {"_comment": "words", "assemblies": {"log-gate": ROW, "plain-gate": {k: v for k, v in ROW.items() if k not in ("joint", "tower", "corners")}}}


def box(file):
    wide = WIDTHS[file]
    return ((-wide / 2.0, 0.0, -0.5), (wide / 2.0, 4.0, 0.5))


def changed(*path, value=None, drop=False, row="log-gate"):
    doc = copy.deepcopy(DOC)
    at = doc["assemblies"][row] if path else doc
    for key in path[:-1]:
        at = at[key]
    if drop:
        del at[path[-1]]
    else:
        at[path[-1]] = value
    return doc


class Reader(unittest.TestCase):
    def test_every_row_number_and_model_of_the_table_is_read_by_name(self):
        got = gate_assembly.table_of(DOC, PIECES, box)
        self.assertEqual(sorted(got), ["log-gate", "plain-gate"])
        gate = got["log-gate"]
        self.assertEqual((gate.name, gate.width, gate.height, gate.wall, gate.wall_length, gate.handed, gate.leaf),
                         ("log-gate", 3.4, 4.2, "props/logs/run", 4.0, "alternate", "props/logs/leaf"))
        self.assertEqual(gate.joint, gate_assembly.GateJoint("props/logs/buttress", 2, 0.3))
        self.assertEqual((gate.tower, gate.corners), ("props/logs/post", "all"))
        self.assertEqual([part.position for part in gate.parts], [(-3.5, 0.0, 0.0), (3.5, 0.0, 0.0)])
        self.assertEqual(gate.leaf_offset, (0.85, 0.0, 0.0))
        self.assertEqual([leaf.hinge[0] for leaf in gate.leaves], [-1.7, 1.7])
        self.assertEqual([leaf.stretch for leaf in gate.leaves], [(1.0, 1.0, 1.0), (-1.0, 1.0, 1.0)])
        json.dumps(gate)
        bare = got["plain-gate"]
        self.assertEqual((bare.joint, bare.tower, bare.corners), (None, None, "outer"))

    def test_a_field_nobody_reads_a_missing_one_and_a_wrong_one_are_refused_naming_the_row(self):
        for doc in (changed("cabin", value={}), changed("parts", "left", "yaw_degrees", value=90.0),
                    changed("wall", drop=True), changed("leaves", "right", drop=True), changed("opening", "width", value=0.0),
                    changed("opening", "height", value=float("nan")), changed("parts", value={}), changed("wall", "piece", value="unknown"),
                    changed("wall", "length", value=0.0), changed("wall", "length", drop=True), changed("wall", "handed", value="mirrored"),
                    changed("wall", "extra", value=1), changed("joint", "piece", value="unknown"), changed("joint", "every", value=0),
                    changed("joint", "every", value=1.5), changed("joint", "forward", drop=True), changed("joint", "forward", value="far"),
                    changed("tower", "piece", value="unknown"), changed("tower", value={}), changed("corners", value="inner"),
                    changed("leaves", "offset", value=[1.0, 2.0]), changed("leaves", "left", "axis", value=[0.0, True, 0.0])):
            with self.assertRaisesRegex(ValueError, "gate_assembly log-gate"):
                gate_assembly.table_of(doc, PIECES, box)

    def test_the_table_itself_must_be_a_table_of_named_rows(self):
        for doc in ({}, {"assemblies": {}}, {"assemblies": []}, {"assemblies": {"": ROW}}, {"assemblies": {"log-gate": ROW}, "kit": "log-gate"}):
            with self.assertRaisesRegex(ValueError, "gate_assembly"):
                gate_assembly.table_of(doc, PIECES, box)

    def test_a_gap_no_whole_number_of_runs_closes_is_refused_naming_the_row(self):
        for length in (8.0, 10.0):
            with self.assertRaisesRegex(ValueError, "gate_assembly log-gate: a run of its wall ends"):
                gate_assembly.table_of(changed("wall", "length", value=length), PIECES, box)
        for position in (-6.0, -1.0, 0.0):
            with self.assertRaisesRegex(ValueError, "gate_assembly log-gate: a run of its wall ends"):
                gate_assembly.table_of(changed("parts", "left", "position", value=[position, 0.0, 0.0]), PIECES, box)

    def test_a_part_that_spans_the_opening_may_close_the_gap(self):
        arch = changed("parts", value={"arch": {"piece": "arch", "position": [0.0, 0.0, 0.0]}})
        self.assertIn("log-gate", gate_assembly.table_of(dict(arch), PIECES, box))

    def test_a_wall_of_whole_runs_meets_its_gate_on_a_joint_and_a_cut_one_with_a_runs_middle(self):
        whole = gate_assembly.table_of(DOC, PIECES, box)["log-gate"]
        self.assertTrue(whole.whole)
        self.assertEqual(gate_assembly.closing_half(whole, 4.0, box), 4.0)
        cut = whole._replace(handed="plain", joint=None)
        self.assertFalse(cut.whole)
        self.assertEqual(gate_assembly.closing_half(cut, 4.0, box), 2.0)

    def test_the_files_the_ring_lays_are_all_but_the_leaves(self):
        self.assertEqual(gate_assembly.laid_files(gate_assembly.table_of(DOC, PIECES, box)),
                         ["props/logs/buttress", "props/logs/post", "props/logs/run", "props/logs/tower"])


class AChangedTableWakesItsReaders(unittest.TestCase):
    ROWS = ("side_view", "frame_land", "frame_land_view", "frame_storeys", "frame_storeys_view")

    def test_a_changed_table_alone_changes_the_data_key_of_each_step_that_reads_it(self):
        def keys(project):
            with mock.patch.object(manifest, "PROJECT", project):
                return [step_folders.static_data("7s")] + [manifest.step_data(row, project) for row in self.ROWS]

        with tempfile.TemporaryDirectory() as project:
            table = os.path.join(project, os.path.relpath(gate_assembly.FILE, manifest.PROJECT))
            os.makedirs(os.path.dirname(table))
            seen = []
            for width in (3.4, 3.0):
                with open(table, "w", encoding="utf-8") as handle:
                    json.dump(changed("opening", "width", value=width), handle)
                seen.append(keys(project))
        for name, before, after in zip(("7s", *self.ROWS), *seen, strict=True):
            self.assertNotEqual(before, after, name)

    def test_a_changed_width_alone_changes_the_frame_land_view_of_the_town_with_that_gate_only(self):
        class Views:
            def by_view(self, _step, keys, compute, view):
                self.seen = {key: view(key) for key in keys}
                return compute(keys)

        def course(**gate):
            return {"parts": [{"kind": "stone", "points": [[-0.5, -0.5], [-0.5, 0.5], [0.5, 0.5], [0.5, -0.5], [-0.5, -0.5]], "reason": "quoted", **gate}]}

        rows = {"a": [-0.5, -0.5, 1.0, 1.0, 0, 0.0, 1.0, "----", "open", "CITY", "", ""]}
        table = {"frames": {name: {"rooms": rows} for name in ("space:gated", "space:walled", "space:bare")}, "edges": []}
        courses = {"space:gated": [course(assembly="log-gate")], "space:walled": [course()]}

        def views(width):
            memo = Views()
            gates = gate_assembly.table_of(changed("opening", "width", value=width), PIECES, box)
            with mock.patch.object(gate_assembly, "read", return_value=gates):
                frame_land.make_all(table, {}, courses=courses, ways={}, memo=memo)
            return memo.seen

        before, after = views(3.4), views(3.0)
        self.assertNotEqual(before["space:gated"], after["space:gated"])
        self.assertEqual(before["space:walled"], after["space:walled"])
        self.assertEqual(before["space:bare"], after["space:bare"])


class Installed(unittest.TestCase):
    def setUp(self):
        self.table = gate_assembly.read(side_kits.box)

    def spans(self, part):
        lo, hi = side_kits.box(part.file)
        return [(part.position[i] + float(lo[i]), part.position[i] + float(hi[i])) for i in range(3)]

    def test_the_table_holds_rows_and_every_course_names_one_of_them(self):
        self.assertTrue(self.table)
        named = [part["assembly"] for courses in ring_course.read().values() for course in courses for part in ring_course.parts(course) if part.get("assembly")]
        self.assertTrue(named)
        self.assertEqual(set(named) - set(self.table), set())

    def test_whichever_storey_asks_for_the_ring_files_first_each_records_the_same_models(self):
        with mock.patch.object(city_ring, "_ASSEMBLY_FILES", None):
            first, second = (side_keys.isolated(city_ring.assembly_files) for _ in range(2))
        self.assertEqual(first[0], sorted({*gate_assembly.laid_files(self.table), *town_hedge.files()}))
        self.assertEqual(first[3], second[3])

    def test_each_row_is_named_by_its_key_and_its_runs_close_the_opening(self):
        for name, gate in self.table.items():
            self.assertEqual(gate.name, name)
            self.assertGreater(gate_assembly.closing_half(gate, gate.wall_length, side_kits.box), gate.width / 2.0, name)

    def test_the_wall_model_is_as_long_as_its_row_says(self):
        for name, gate in self.table.items():
            lo, hi = side_kits.box(gate.wall)
            self.assertAlmostEqual(float(hi[0] - lo[0]), gate.wall_length, delta=city_ring.RUN_TOL, msg=name)
            self.assertEqual(city_ring.assembly_wall(gate)[:2], (gate.wall, gate.wall_length))
            with self.assertRaisesRegex(ValueError, "gate_assembly %s" % name):
                city_ring.assembly_wall(gate._replace(wall_length=gate.wall_length + 0.01))

    def test_two_runs_side_by_side_are_never_one_model(self):
        for name, gate in self.table.items():
            files = [city_ring.run_file(gate, (at + 0.5) * gate.wall_length, side) for side in ("1:west", "2:east") for at in range(6)]
            self.assertEqual(set(files), {gate.wall, *gate.others}, name)
            if gate.others:
                self.assertTrue(all(a != b for a, b in pairwise(files[:6])), name)

    def test_the_shut_leaves_fill_the_opening_and_meet_in_its_middle(self):
        for name, gate in self.table.items():
            lo, hi = side_kits.box(gate.leaf)
            ends = []
            for leaf in gate.leaves:
                at = [leaf.hinge[0] + leaf.stretch[0] * (gate.leaf_offset[0] + float(x)) for x in (lo[0], hi[0])]
                ends.append((min(at), max(at)))
                self.assertEqual(leaf.hinge[1], 0.0, name)
            ends.sort()
            jambs = [span for span, low, _ in map(self.spans, gate.parts) if low[0] <= 0.0]
            for end, side in ((ends[0][0], -1.0), (ends[1][1], 1.0)):
                self.assertGreater(end * side, gate.width / 2.0 - 0.04, "%s: a slit beside the hinges" % name)
                self.assertTrue(any(lo < end < hi for lo, hi in jambs), "%s: a leaf stands through its jamb" % name)
            self.assertGreater(ends[0][1] - ends[1][0], -0.01, "%s: a slit between the shut leaves" % name)
            self.assertLess(ends[0][1] - ends[1][0], 0.1, "%s: the leaves stand in each other" % name)
            self.assertGreaterEqual(float(hi[1]) + 0.02, gate.height, name)

    def test_nothing_but_the_leaves_stands_in_the_opening(self):
        for name, gate in self.table.items():
            for part in gate.parts:
                if part.position[0]:
                    (x0, x1), (y0, _), _ = self.spans(part)
                    self.assertEqual(y0, 0.0, name)
                    self.assertTrue(x1 < -gate.width / 2.0 or x0 > gate.width / 2.0, name)
                if part.position[1] > 0.0:
                    self.assertGreater(self.spans(part)[1][0], gate.height, name)
            self.assertGreater(city_ring.gate_half(gate), gate.width / 2.0, name)


if __name__ == "__main__":
    unittest.main()
