import json
import math
import os
import pickle
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake.layout_py import boundary_dump, exact_compare, godot_values as gv
from bake.shared import vec32

OPS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fixtures", "layout_py", "godot_ops.json")


def godot_tree():
    rooms = {"d": [[str(i), {"d": [["cell", {"v3i": [i, -i, 0]}], ["rect", {"r2": [i + 0.25, 0.5, 1.0, 0.3333333432674408]}]]}] for i in range(70)],
             "id": 0}
    layout = {"id": 1, "o": "MapLayout", "p": [["rooms", rooms], ["chain", {"d": [["", {"t3": [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 2.5, 0.0, -1.0]}]]}],
                                                 ["ground", {"id": 2, "o": "GroundHeight", "p": [["layout", {"ref": 1}], ["raise", {"f": "nan"}]]}],
                                                 ["order", ["b", "a", "c"]], ["sizes", {"pv2": [1.0, 2.0, 0.5, 0.25]}],
                                                 ["hash", 4294967295], ["lock", {"native": "Mutex"}], ["blob", {"pb": "AAEC"}]]}
    catalogue = {"id": 3, "o": "MapCatalogue", "p": [["rooms", {"ref": 0}], ["layout", {"ref": 1}], ["open_skies", {"d": []}]]}
    return {"schema": boundary_dump.SCHEMA, "boundary": "B4", "godot": "test", "parts": [["layout", layout], ["catalogue", catalogue], ["extra", []]]}


class Values(unittest.TestCase):
    def test_decode_keeps_godot_types_order_and_sharing(self):
        dump = boundary_dump.from_tree(godot_tree())
        layout = dump.layout
        self.assertIsInstance(layout, gv.GodotObject)
        self.assertIs(dump.catalogue.rooms, layout.rooms)
        self.assertIs(layout.ground.layout, layout)
        self.assertEqual(list(layout.rooms)[:3], ["0", "1", "2"])
        self.assertIsInstance(layout.rooms["3"]["cell"], gv.Vector3i)
        self.assertIsInstance(layout.chain[""], gv.Transform3D)
        self.assertTrue(math.isnan(layout.ground.props["raise"]))
        self.assertEqual(layout.sizes, [gv.Vector2(1.0, 2.0), gv.Vector2(0.5, 0.25)])
        self.assertEqual(layout.blob, b"\x00\x01\x02")

    def test_round_trip_is_exact(self):
        first = boundary_dump.from_tree(godot_tree())
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "B4.json.gz")
            boundary_dump.write(path, first)
            again = boundary_dump.load(path)
        report = exact_compare.compare("B4", again, first)
        self.assertTrue(report.same, str(report))
        self.assertIs(again.catalogue.rooms, again.layout.rooms)

    def test_duplicate_keys_are_refused(self):
        tree = {"d": [["a", 1], ["a", 2]]}
        with self.assertRaises(gv.DuplicateKey):
            gv.decode(tree)


class Sharing(unittest.TestCase):
    def test_small_shared_containers_and_cycles_stay_one(self):
        front = {"room": "1", "dir": "north"}
        ring = ["x"]
        ring.append(ring)
        layout = gv.GodotObject("MapLayout", {"spaces": {"s": {"front": front}}, "front_ways": {"s": front}, "ring": ring},
                                {"water_flow": {"flows": {"1": gv.Vector2(0.5, -0.0)}}})
        again = gv.decode(gv.encode(layout))
        self.assertIs(again.spaces["s"]["front"], again.front_ways["s"])
        self.assertIs(again.ring[1], again.ring)
        self.assertEqual(again.meta["water_flow"]["flows"]["1"], gv.Vector2(0.5, 0.0))
        self.assertEqual(math.copysign(1.0, again.meta["water_flow"]["flows"]["1"].y), -1.0)
        self.assertTrue(exact_compare.compare("B4", {"layout": again}, {"layout": layout}).same)

    def test_a_copy_where_godot_shares_is_a_difference(self):
        front = {"room": "1", "dir": "north"}
        dump = gv.decode(gv.encode(gv.GodotObject("MapLayout", {"spaces": {"s": front}, "front_ways": {"s": front}})))
        mine = gv.GodotObject("MapLayout", {"spaces": {"s": dict(front)}, "front_ways": {"s": dict(front)}})
        report = exact_compare.compare("B4", {"layout": mine}, {"layout": dump})
        self.assertEqual(report.count, 1, str(report))
        self.assertEqual(report.fields["layout.front_ways.s"].kinds["sharing"], 1)

    def test_types_meta_and_signed_zero_are_compared(self):
        dump = gv.GodotObject("L", {"heights": gv.PackedFloat32Array([1.0]), "zero": 0.0}, {"water_flow": {"a": 1}})
        mine = gv.GodotObject("L", {"heights": gv.PackedFloat64Array([1.0]), "zero": -0.0}, {})
        report = exact_compare.compare("B8", {"layout": mine}, {"layout": dump})
        self.assertEqual(report.fields["layout.heights"].kinds["type"], 1)
        self.assertEqual(report.fields["layout.zero"].kinds["value"], 1)
        self.assertEqual(report.fields["layout.@meta.water_flow"].kinds["missing"], 1)
        self.assertTrue(exact_compare.compare("B8", {"layout": {"heights": [1.0], "zero": 0.0, "meta": {"water_flow": {"a": 1}}}},
                                              {"layout": dump}).same)


class Copies(unittest.TestCase):
    def test_an_object_comes_back_from_a_worker_whole(self):
        back = pickle.loads(pickle.dumps(gv.GodotObject("L", {"zero": 0.5}, {"flow": 1})))
        self.assertEqual((back.cls, back.zero, back.meta), ("L", 0.5, {"flow": 1}))

    def test_an_object_not_yet_filled_has_no_attribute(self):
        with self.assertRaises(AttributeError):
            _ = gv.GodotObject.__new__(gv.GodotObject).zero


class Compare(unittest.TestCase):
    def test_differences_are_reported_by_field_with_sizes(self):
        dump = boundary_dump.from_tree(godot_tree())
        mine = boundary_dump.from_tree(godot_tree())
        rect = mine.layout.rooms["5"]["rect"]
        mine.layout.rooms["5"]["rect"] = rect._replace(w=vec32.r(rect.w + 2.0 ** -20))
        mine.layout.order.append("d")
        del mine.layout.rooms["7"]
        mine.layout.props["chain"] = {"": dump.layout.chain[""], "x": dump.layout.chain[""]}
        report = exact_compare.compare("B4", mine, dump)
        fields = report.fields
        self.assertEqual(fields["layout.rooms.*.rect"].kinds["float"], 1)
        self.assertAlmostEqual(fields["layout.rooms.*.rect"].worst, 2.0 ** -20, places=12)
        self.assertEqual(fields["layout.order"].sizes, [(4, 3)])
        self.assertEqual(fields["layout.rooms.*"].kinds["missing"], 1)
        self.assertEqual(fields["layout.chain.x"].kinds["extra"], 1)
        self.assertFalse(report.same)
        self.assertIn("layout.rooms.*.rect: 1", str(report))

    def test_insertion_order_counts(self):
        dump = gv.decode({"d": [["b", 1], ["a", 2]]})
        report = exact_compare.compare("B3", {"extra": {"a": 2, "b": 1}}, {"extra": dump})
        self.assertEqual(report.fields["extra"].kinds["order"], 1)

    def test_python_objects_are_read_by_attribute(self):
        dump = boundary_dump.from_tree(godot_tree())

        class Port:
            pass

        port = Port()
        for name, value in dump.layout.props.items():
            setattr(port, name, value)
        port.ground = gv.GodotObject("GroundHeight", {"layout": port, "raise": math.nan})
        report = exact_compare.compare("B4", {"layout": port}, dump, parts=["layout"])
        self.assertTrue(report.same, str(report))
        port.ground = dump.layout.ground
        self.assertEqual(exact_compare.compare("B4", {"layout": port}, dump, parts=["layout"]).fields["layout.ground.layout"].kinds["sharing"], 1)


class Float32(unittest.TestCase):
    def test_basis_and_transform_match_godot(self):
        with open(OPS, encoding="utf-8") as handle:
            cases = boundary_dump.from_tree(json.load(handle)).ops
        self.assertGreater(len(cases), 0)
        up = (0.0, 1.0, 0.0)
        for case in cases:
            radians = vec32.deg_to_rad(case["degrees"])
            self.assertEqual(radians, case["radians"])
            point = tuple(case["point"])
            turn = vec32.basis_axis_angle(up, -radians)
            scaled = vec32.basis_mul(turn, vec32.basis_scale((1.25, 0.8, 2.0 / 3.0)))
            placed = vec32.transform(scaled, point)
            other = vec32.transform(turn, vec32.sub(vec32.mul(point, 0.37), (0.5, 0.0, 0.25)))
            inverse = vec32.transform_affine_inverse(placed)
            rect = vec32.rect((point[0], point[2], 2.5, 1.0 / 3.0))
            tilted = vec32.basis_axis_angle(vec32.div((1.0, 2.0, 2.0), 3.0), radians)
            made = {"tilted": tilted, "tilted_inverse": vec32.basis_inverse(tilted), "turn": turn, "scaled": scaled, "turn_inverse": vec32.basis_inverse(turn), "scaled_inverse": vec32.basis_inverse(scaled),
                    "xform": vec32.basis_xform(scaled, point), "compose": vec32.transform_mul(placed, other), "affine_inverse": inverse,
                    "inverse_xform": vec32.transform_xform(inverse, point), "normalized": vec32.normalized(point), "length": vec32.length(point),
                    "rect_grow": vec32.grow(rect, 0.37), "rect_center": vec32.center(rect), "rect_end": vec32.end(rect)}
            for name, value in made.items():
                expected = case[name]
                self.assertEqual(tuple(value) if isinstance(value, tuple) else value, tuple(expected) if isinstance(expected, tuple) else expected,
                                 "%s at %r degrees" % (name, case["degrees"]))


if __name__ == "__main__":
    unittest.main()
