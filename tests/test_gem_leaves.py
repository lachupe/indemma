"""A gem model's movable leaves (FEAT.324): the rules that tie a cut to the row's exits, on made-up rows.

  - each shut exit is cut at the measured door on the wall it arrives at, at the turn the bake solves; the offset becomes the cutter's;
  - a way with no leaf is not cut; a shut exit on a wall with no measured door is reported, not guessed;
  - an opening is recorded under its door's name; the bake ties it to the exit of each gem that passes that door, so a second gem with the
    same piece gets its leaves; a model with no openings has no leaves (it draws as it always did);
  - gem_spec accepts a double leaf's two nodes as its exit's leaf;
  - a door's sill is the opening's bottom and the leaf's hinge height; no sill is the floor.

    python3 -m unittest tests.test_gem_leaves
"""
import json
import os
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))

import gem_leaves  # noqa: E402
import gem_spec  # noqa: E402
from bake.sockets import socket_bed  # noqa: E402

DOORS = [{"name": "front", "bearing": 90, "at": -1.4, "width": 2.4, "height": 2.6, "leaf": "double"},
         {"name": "right", "bearing": 0, "at": 4.0, "width": 0.9, "height": 2.1, "leaf": "single"},
         {"name": "left", "bearing": 180, "at": -2.0, "width": 1.2, "leaf": "stone", "cut": {"height": 1.3}}]


def row(**more):
    r = {"id": "gem.t", "turn": "auto", "exits": [
        {"key": "1 north", "side": "S", "way": "gate", "size": "large", "leaf": "double", "main": True},
        {"key": "2 west", "side": "E", "way": "door", "size": "small", "leaf": "stone"},
        {"key": "3 east", "side": "W", "way": "door", "size": "small", "leaf": "single"}]}
    r.update(more)
    return r


class WritePiece(unittest.TestCase):
    """The registry keeps its hand-kept layout: writing one piece's cut leaves every other line, and a `gem` kept on several lines is replaced whole."""

    def write(self, text, name="p"):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "pieces.json")
            with open(path, "w", encoding="utf-8") as handle:
                handle.write(text)
            was, gem_leaves.PIECES = gem_leaves.PIECES, path
            try:
                gem_leaves.write_piece(name, "res://new.glb", {"size": [1, 2], "doors": []})
            finally:
                gem_leaves.PIECES = was
            with open(path, encoding="utf-8") as handle:
                return handle.read()

    def test_a_gem_on_several_lines_is_replaced_whole(self):
        for tail in (',\n\t\t\t"kit": "k"', ""):     # with a field after it, and as the piece's last field
            text = ('{\n\t"pieces": {\n\t\t"p": {\n\t\t\t"path": "res://old.glb",\n\t\t\t"gem": {\n\t\t\t\t"size": [\n\t\t\t\t\t3\n\t\t\t\t],\n'
                    '\t\t\t\t"doors": [{"at": 1}]\n\t\t\t}' + tail + '\n\t\t},\n\t\t"q": {"path": "res://q.glb"}\n\t}\n}\n')
            got = json.loads(self.write(text))["pieces"]
            self.assertEqual(got["p"]["path"], "res://new.glb")
            self.assertEqual(got["p"]["gem"], {"size": [1, 2], "doors": []})
            self.assertEqual(got["q"], {"path": "res://q.glb"})
            self.assertEqual(got["p"].get("kit"), "k" if tail else None)

    def test_a_piece_on_one_line_stays_on_one_line(self):
        text = '{\n\t"pieces": {\n\t\t"p": {"path": "res://old.glb", "gem": {"size": [3]}},\n\t\t"q": {"path": "res://q.glb"}\n\t}\n}\n'
        out = self.write(text)
        self.assertEqual(json.loads(out)["pieces"]["p"]["gem"]["size"], [1, 2])
        self.assertEqual(len(out.split("\n")), len(text.split("\n")))


class Plan(unittest.TestCase):
    def test_each_shut_exit_is_cut_at_the_door_on_its_wall(self):
        todo, turn, missing = gem_leaves.plan(row(), {"doors": DOORS})
        self.assertEqual((turn, missing), (180.0, []))
        got = {e["key"]: o for _n, e, o in todo}
        self.assertEqual((got["1 north"]["wall"], got["1 north"]["at"], got["1 north"]["leaf"]), ("S", 1.4, "from_wall_double"))
        self.assertEqual((got["2 west"]["wall"], got["2 west"]["at"], got["2 west"]["leaf"], got["2 west"]["height"]), ("E", 2.0, "from_wall", 1.3))
        self.assertEqual((got["3 east"]["wall"], got["3 east"]["at"], got["3 east"]["leaf"]), ("W", 4.0, "planks"))
        self.assertEqual(got["3 east"]["name"], gem_spec.leaf_name("3 east"))

    def test_a_way_with_no_leaf_is_not_cut(self):
        r = row()
        r["exits"][2]["leaf"] = "none"
        self.assertNotIn("3 east", [e["key"] for _n, e, _o in gem_leaves.plan(r, {"doors": DOORS})[0]])

    def test_a_shut_exit_with_no_measured_door_is_reported(self):
        _todo, _turn, missing = gem_leaves.plan(row(turn=0.0), {"doors": DOORS[:1]})
        self.assertTrue(any("1 north" in line for line in missing), missing)


class Sill(unittest.TestCase):
    FIXTURE = """
import bpy, sys
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.mesh.primitive_cube_add(size=8, location=(0, 0, 4))
ob = bpy.context.object
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.subdivide(number_cuts=7); bpy.ops.uv.smart_project(); bpy.ops.object.mode_set(mode="OBJECT")
img = bpy.data.images.new("t", 8, 8); img.pixels = [0.4, 0.4, 0.4, 1.0] * 64; img.pack()
mat = bpy.data.materials.new("m"); mat.use_nodes = True
tex = mat.node_tree.nodes.new("ShaderNodeTexImage"); tex.image = img
mat.node_tree.links.new(tex.outputs[0], mat.node_tree.nodes["Principled BSDF"].inputs[0])
ob.data.materials.append(mat)
bpy.ops.export_scene.gltf(filepath=sys.argv[-1], export_format="GLB")
"""

    def test_the_plan_carries_the_doors_sill(self):
        doors = [dict(DOORS[0], sill=1.5)] + DOORS[1:]
        got = {e["key"]: o for _n, e, o in gem_leaves.plan(row(), {"doors": doors})[0]}
        self.assertEqual((got["1 north"]["sill"], got["3 east"]["sill"]), (1.5, 0.0))

    @unittest.skipUnless(os.path.exists(gem_leaves.BLENDER), "no Blender")
    def test_the_cut_hangs_the_leaf_on_the_sill(self):
        with tempfile.TemporaryDirectory() as tmp:
            model, script = os.path.join(tmp, "m.glb"), os.path.join(tmp, "fixture.py")
            with open(script, "w", encoding="utf-8") as handle:
                handle.write(self.FIXTURE)
            subprocess.run([gem_leaves.BLENDER, "-b", "--factory-startup", "-P", script, "--", model], check=True, capture_output=True)
            hinge = {}
            for sill in (0.0, 1.5):
                spec, stem = os.path.join(tmp, "s.json"), os.path.join(tmp, "cut%g" % sill)
                with open(spec, "w", encoding="utf-8") as handle:
                    json.dump({"openings": [{"name": "leaf_a", "wall": "S", "at": 0.0, "width": 2.0, "height": 2.0, "sill": sill, "leaf": "from_wall_double"}]}, handle)
                subprocess.run([gem_leaves.BLENDER, "-b", "--factory-startup", "-P", gem_leaves.CUTTER, "--", "--input", model, "--spec", spec, "--output", stem],
                               check=True, capture_output=True)
                with open(stem + "_openings.json", encoding="utf-8") as handle:
                    hinge[sill] = [n["hinge"][1] for n in json.load(handle)["nodes"]]
            self.assertEqual(hinge[0.0], [0.0, 0.0])
            self.assertEqual(hinge[1.5], [1.5, 1.5])


BAKE_NODES = {name: [{"node": "leaf_" + name, "hinge": [0, 0, 0], "turn": -80.0}] for name in ("front", "right", "left")}
BAKE_GEM = {"leaves": {"openings": {name: {"kind": "planks", "nodes": nodes} for name, nodes in BAKE_NODES.items()}}}


class Bake(unittest.TestCase):
    def leaves(self, exits, turn):
        table = [dict(e, room=e["key"].split()[0], direction=e["key"].split()[1]) for e in exits]
        return [(x["room"], x["direction"], x["nodes"]) for x in socket_bed.leaves_of(table, turn, DOORS, BAKE_GEM)]

    def test_an_opening_is_tied_to_the_exit_that_passes_its_door(self):
        self.assertEqual(self.leaves(row()["exits"], 180.0),
                         [("1", "north", BAKE_NODES["front"]), ("2", "west", BAKE_NODES["left"]), ("3", "east", BAKE_NODES["right"])])

    def test_a_second_gem_with_the_same_piece_gets_its_leaves(self):
        second = [{"key": "8 west", "side": "E", "leaf": "double"}, {"key": "9 east", "side": "W", "leaf": "none"}]
        self.assertEqual(self.leaves(second, 270.0), [("8", "west", BAKE_NODES["front"])])

    def test_a_model_with_no_openings_has_no_leaves(self):
        table = [dict(e, room="1", direction="north") for e in row()["exits"]]
        self.assertEqual(socket_bed.leaves_of(table, 180.0, DOORS, {"doors": DOORS}), [])
        self.assertEqual(socket_bed.leaves_of(table, 180.0, DOORS, None), [])

    def test_a_door_two_rows_pass_is_cut_once(self):
        found, missing = gem_leaves.cuts([row(), row()], {"doors": DOORS})
        self.assertEqual((sorted(found), missing), (["front", "left", "right"], []))


class Registry(unittest.TestCase):
    """write_piece() changes one piece's path and gem block, whatever the shape of that block in the file, and refuses anything else."""
    TEXT = ('{\n\t"pieces": {\n\t\t"a": {"path": "a.glb"},\n\t\t"b": {\n\t\t\t"path": "b.glb",\n\t\t\t"gem": {\n\t\t\t\t"size": [1, 2],\n'
            '\t\t\t\t"doors": []\n\t\t\t},\n\t\t\t"height": 3\n\t\t},\n\t\t"c": {"path": "c.glb"}\n\t}\n}\n')

    def test_a_gem_block_over_several_lines_is_replaced_whole(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "pieces.json")
            with open(path, "w", encoding="utf-8") as handle:
                handle.write(self.TEXT)
            kept, gem_leaves.PIECES = gem_leaves.PIECES, path
            try:
                gem_leaves.write_piece("b", "b_Leaves.glb", {"size": [1, 2], "leaves": {"openings": {}}})
            finally:
                gem_leaves.PIECES = kept
            with open(path, encoding="utf-8") as handle:
                got = json.load(handle)["pieces"]
        self.assertEqual(got["b"], {"path": "b_Leaves.glb", "gem": {"size": [1, 2], "leaves": {"openings": {}}}, "height": 3})
        self.assertEqual((got["a"], got["c"]), ({"path": "a.glb"}, {"path": "c.glb"}))


class Spec(unittest.TestCase):
    def test_a_double_leaf_is_its_two_nodes(self):
        spec = {"walls": {"front": [{"kind": "gate", "shut": True, "exit": "1 north"}], "back": [], "left": [], "right": []}}
        self.assertEqual(gem_spec.leaf_rows(spec, {"leaves": ["leaf_north_1_l", "leaf_north_1_r"]})[0][3], "pass")
        self.assertEqual(gem_spec.leaf_rows(spec, {"leaves": ["leaf_north_1_l"]})[0][3], "FAIL")


if __name__ == "__main__":
    unittest.main()
