"""Measure the Shire's hobbit-hole models for SmialModel: where each one's round door is, so the game can stand it
with its door where a smial's door is, without rendering anything.

Run headless, at low priority, on the finished models (tools/blender/meshy_finish.py), front +Z, origin at the bottom
centre (tools/meshy_kit/split.py --whole):

    $BLENDER_BIN -b --factory-startup -P tools/blender/hobbit_hole_measure.py -- \
        --out data/props/hobbit_holes.json

For each model in MODELS:
- its bounds, in the file's own units (glTF: +Y up, +Z its front);
- its door: the model is looked at from the front by rays, the base colour sampled where each one hits, and the door is
  the patch of the door's colours (`classes`) joined to `seed` within `box`, both in the file's units: [x, y] and
  [x0, y0, x1, y1]. Its middle, width, height and how far forward its face stands (the median z of its hits).

Prints one line starting "HOLES " with a summary.
"""

import argparse
import colorsys
import json
import sys

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform

ROOT = "res://assets/town/meshy-shire/"
SOURCE = "assets/town/meshy-shire/"
## The models, their doors read off a front view of colour classes (tools: this script's classify()): each door's
## colour, a point on it and the box it lies in. "R" red, "G" bright green, "g" dark green, "#" near black.
MODELS = {
    # The user's downloads of 2026-10-10 ("Existing house is too catrooney and bright. Take over those."): each door's
    # box read off a front view with a grid (door_box, [x0, y0, x1, y1] in the file's units), its face found by rays.
    "hobbit_dome_hole": {"file": "Hobbit_Dome_Hole", "what": "a grassy dome over a green round door in a stone ring, a chimney, round bushes and a path",
                         "door_box": [-0.24, 0.14, 0.2, 0.57]},
    "hobbit_stone_cottage": {"file": "Hobbit_Stone_Cottage", "what": "a low house of pale stone under a mossy turf roof, an orange round door between two round windows",
                             "door_box": [-0.22, 0.05, 0.24, 0.55]},
    # Not the mossy burrow (bright green turf, a red round door): "too bright, we should remove this model" (the user,
    # 2026-10-10); its file is kept in storage/meshy-community/removed/.
    "hobbit_mossy_hole": {"file": "Hobbit_Mossy_Hole", "what": "a flowery turf hill with a green round door, a stone chimney and a low fence",
                          "door_box": [-0.26, 0.15, 0.09, 0.62]},
    "hobbit_mossy_house": {"file": "Hobbit_Mossy_House", "what": "a round earthen house woven with roots under a mossy dome, an arched plank door",
                           "door_box": [-0.15, 0.02, 0.16, 0.56]},
    "hobbit_thatched_house": {"file": "Hobbit_Thatched_House", "what": "a round two-storey hobbit house under a dark thatch, a round plank door",
                              "door_box": [-0.19, 0.08, 0.16, 0.59]},
    "hobbit_small_hole_a": {"file": "Hobbit_Small_Hole_A", "what": "a small round hobbit house under a grey thatch, a round door between round windows, a path",
                            "door_box": [-0.22, 0.08, 0.13, 0.45]},
    "hobbit_small_hole_b": {"file": "Hobbit_Small_Hole_B", "what": "a round white-walled hobbit house under a mossy thatch, a round arch with a plank door",
                            "door_box": [-0.32, 0.03, 0.15, 0.53]},
    "hobbit_thatched_cottage": {"file": "Hobbit_Thatched_Cottage", "what": "a small white hobbit cottage under a brown thatch with a chimney, a round door",
                                "door_box": [-0.12, 0.08, 0.12, 0.51]},
}


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--out")
    p.add_argument("--assets", default=SOURCE)
    p.add_argument("--grid", help="print a model's front as colour classes (rows from the top), to find its door: a file "
                   "name under --assets, without .glb")
    return p.parse_args(argv)


def classify(col):
    h, s, v = colorsys.rgb_to_hsv(*col)
    if v < 0.12:
        return "#"
    if s < 0.2:
        return "o" if v > 0.35 else ":"
    if h < 0.05 or h > 0.93:
        return "R"
    if h < 0.11:
        return "b"
    if h < 0.19:
        return "y"
    if h < 0.45:
        return "g" if v < 0.45 else "G"
    return "B"


class Model:
    def __init__(self, path):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=path)
        o = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
        me = o.data
        me.calc_loop_triangles()
        self.points = [o.matrix_world @ v.co for v in me.vertices]
        self.tris = list(me.loop_triangles)
        self.uv = me.uv_layers.active.data
        self.bvh = BVHTree.FromPolygons([tuple(p) for p in self.points], [tuple(t.vertices) for t in self.tris])
        image = None
        for node in o.material_slots[0].material.node_tree.nodes:
            if node.type == "TEX_IMAGE" and any(link.to_socket.name == "Base Color" for link in node.outputs[0].links):
                image = node.image
        self.w, self.h = image.size
        self.pixels = list(image.pixels[:])
        # glTF (x, y, z) is Blender (x, -z, y).
        xs = [p.x for p in self.points]
        ys = [-p.y for p in self.points]
        zs = [p.z for p in self.points]
        self.low = (min(xs), min(zs), min(ys))
        self.high = (max(xs), max(zs), max(ys))

    @staticmethod
    def to_blender(p):
        return Vector((p[0], -p[2], p[1]))

    def ray(self, start, way):
        return self.bvh.ray_cast(self.to_blender(start), self.to_blender(way))

    def colour(self, hit):
        tri = self.tris[hit[2]]
        a, b, c = (self.points[i] for i in tri.vertices)
        uv = [Vector((*self.uv[loop].uv, 0.0)) for loop in tri.loops]
        u = barycentric_transform(hit[0], a, b, c, uv[0], uv[1], uv[2])
        x = min(self.w - 1, max(0, int(u.x * self.w)))
        y = min(self.h - 1, max(0, int(u.y * self.h)))
        i = (y * self.w + x) * 4
        return self.pixels[i:i + 3]


def door(model, spec):
    step = 0.01
    if "door_box" in spec:
        x0, y0, x1, y1 = spec["door_box"]
        # The face: the hits on the door and a ring round it, in front of the model's middle (a door some of these
        # models leave open lets the ray through to the back wall).
        zs = []
        for i in range(14):
            for j in range(14):
                hit = model.ray((x0 - 0.1 + (x1 - x0 + 0.2) * (i + 0.5) / 14, y0 + (y1 - y0 + 0.1) * (j + 0.5) / 14,
                                 model.high[2] + 1.0), (0.0, 0.0, -1.0))
                if hit[0] is not None and -hit[0].y > 0.0:
                    zs.append(-hit[0].y)
        zs.sort()
        return {"x": round((x0 + x1) / 2, 4), "middle": round((y0 + y1) / 2, 4), "width": round(x1 - x0, 4),
                "height": round(y1 - y0, 4), "front": round(zs[len(zs) // 2], 4), "cells": len(zs)}
    x0, y0, x1, y1 = spec["box"]
    cols = int(round((x1 - x0) / step))
    rows = int(round((y1 - y0) / step))
    cells = {}
    for i in range(cols):
        for j in range(rows):
            x = x0 + (i + 0.5) * step
            y = y0 + (j + 0.5) * step
            hit = model.ray((x, y, model.high[2] + 1.0), (0.0, 0.0, -1.0))
            if hit[0] is not None:
                cells[(i, j)] = (classify(model.colour(hit)), -hit[0].y)
    seed = (int((spec["seed"][0] - x0) / step), int((spec["seed"][1] - y0) / step))
    if cells.get(seed, ("-", 0))[0] not in spec["classes"]:
        sys.exit("the door's seed %s of %s is not on its colour" % (spec["seed"], spec["file"]))
    found, todo = {seed}, [seed]
    while todo:
        i, j = todo.pop()
        for n in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
            if n not in found and cells.get(n, ("-", 0))[0] in spec["classes"]:
                found.add(n)
                todo.append(n)
    xs = [x0 + (i + 0.5) * step for i, _ in found]
    ys = [y0 + (j + 0.5) * step for _, j in found]
    zs = sorted(cells[c][1] for c in found)
    return {"x": round((min(xs) + max(xs)) / 2, 4), "middle": round((min(ys) + max(ys)) / 2, 4),
            "width": round(max(xs) - min(xs) + step, 4), "height": round(max(ys) - min(ys) + step, 4),
            "front": round(zs[len(zs) // 2], 4), "cells": len(found)}


def grid(model, step=0.03):
    """The front of `model` as colour classes, a row per `step` from the top, each row's height and the columns' x."""
    xs = [model.low[0] + (i + 0.5) * step for i in range(int((model.high[0] - model.low[0]) / step))]
    rows = int((model.high[1] - model.low[1]) / step)
    print("x from %.2f by %.2f" % (xs[0], step))
    for j in range(rows):
        y = model.high[1] - (j + 0.5) * step
        line = ""
        for x in xs:
            hit = model.ray((x, y, model.high[2] + 1.0), (0.0, 0.0, -1.0))
            line += classify(model.colour(hit)) if hit[0] is not None else " "
        print("%6.2f %s" % (y, line))


def main():
    a = arguments()
    if a.grid:
        grid(Model(a.assets + a.grid + ".glb"))
        return
    out = {"_comment": "The Shire's hobbit-hole models (Meshy community, CC0 as marked on Meshy; data/asset-provenance.json "
                       "meshy-community-hobbit-houses-2026-10-10), measured by tools/blender/hobbit_hole_measure.py for "
                       "SmialModel: bounds in the file's units (+Y up, +Z its front) and its round door.",
           "models": {}}
    summary = {}
    for name, spec in MODELS.items():
        model = Model(a.assets + spec["file"] + ".glb")
        found = door(model, spec)
        out["models"][name] = {"path": ROOT + spec["file"] + ".glb", "what": spec["what"],
                               "low": [round(v, 4) for v in model.low], "high": [round(v, 4) for v in model.high],
                               "door": {k: v for k, v in found.items() if k != "cells"}}
        summary[name] = {"door": found}
    with open(a.out, "w") as f:
        json.dump(out, f, indent="\t")
        f.write("\n")
    print("HOLES " + json.dumps(summary))


if __name__ == "__main__":
    main()
