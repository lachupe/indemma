"""Closes a painted door of a model with its own wall (FEAT.271: a house has one door). The source file is only read; nothing is decimated or
remeshed: vertices of the door keep their faces and are moved onto the wall, and the door's texels are repainted from the wall beside it.

    $BLENDER_BIN -b --factory-startup -P tools/blender/close_door.py -- --input IN.glb --output OUT.glb --spec '{...}'

Spec, in metres of the model drawn with its longest side `long`, its middle on the origin and its foot at 0 (Blender axes, X east, Y north):
{"long": 7.2, "wall": "W", "from": -1.6, "to": 1.6, "low": 0.0, "high": 3.7, "reach": 1.25, "slab": 0.9}
`wall` E or W (a long wall on X), `from`..`to` the door and its frame along Y, `low`..`high` its height. Each half of the door takes the strip of wall `reach`
metres wide beside its own edge, repeated along the door, so the planks stand as planks and each repeat meets the last at a vertical joint.
`slab`: how far in from the wall's outer face a vertex still belongs to the door."""
import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import json
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

argv = sys.argv[sys.argv.index("--") + 1:]
args = write_guard.pairs(argv)
spec = json.loads(args["--spec"])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=args["--input"])
ob = next(o for o in bpy.context.scene.objects if o.type == "MESH")
me = ob.data
world = ob.matrix_world.copy()
back = world.inverted()
points = [world @ v.co for v in me.vertices]
low = Vector((min(p.x for p in points), min(p.y for p in points), min(p.z for p in points)))
high = Vector((max(p.x for p in points), max(p.y for p in points), max(p.z for p in points)))
scale = float(spec["long"]) / max(high.x - low.x, high.y - low.y)
middle = Vector(((low.x + high.x) / 2, (low.y + high.y) / 2, low.z))
SIGN = 1.0 if spec["wall"] == "E" else -1.0
A0, A1, Z0, Z1, REACH = float(spec["from"]), float(spec["to"]), float(spec["low"]), float(spec["high"]), float(spec["reach"])
SLAB = float(spec.get("slab", 0.9))
FOOT = 0.12                 # metres: a ray this close to the foot would pass under the wall, so the lowest texels take the course just above


def drawn(p):
    """A world point in the spec's metres."""
    q = (p - middle) * scale
    return q


def undrawn(q):
    return q / scale + middle


def donor(a):
    """The place along the wall whose planks a point of the door at `a` shows: the strip `reach` wide beside the door's nearer edge, repeated
    without mirroring, so each repeat meets the last at a plain vertical joint between planks."""
    if a <= (A0 + A1) / 2.0:
        return A0 - REACH + (a - A0) % REACH
    return A1 + (a - A1) % REACH


me.calc_loop_triangles()
tris = list(me.loop_triangles)
tree = BVHTree.FromPolygons([tuple(p) for p in points], [tuple(t.vertices) for t in tris], all_triangles=True)
uv = me.uv_layers.active.data
# The wall's own face, not the eaves over it: the median of the vertices on the wall beside the door, the rays start just outside it.
beside = [SIGN * drawn(p).x for p in points if SIGN * drawn(p).x > 0 and Z0 <= drawn(p).z <= Z1 and (A0 - REACH <= drawn(p).y < A0 or A1 < drawn(p).y <= A1 + REACH)]
FACE = float(np.percentile(beside, 80))
START = FACE + 0.3


def hit_wall(a, z):
    """(world point, triangle index) of the wall's outer face at (a, z), or None."""
    start = undrawn(Vector((SIGN * START, a, max(z, Z0 + FOOT))))
    got = tree.ray_cast(start, Vector((-SIGN, 0.0, 0.0)), 1.2 / scale)
    return None if got[0] is None else (got[0], got[2])


def uv_at(point, index):
    """The UV of `point` on triangle `index`, by its barycentric weights."""
    t = tris[index]
    a, b, c = (points[v] for v in t.vertices)
    v0, v1, v2 = b - a, c - a, point - a
    d00, d01, d11, d20, d21 = v0.dot(v0), v0.dot(v1), v1.dot(v1), v2.dot(v0), v2.dot(v1)
    den = d00 * d11 - d01 * d01
    if abs(den) < 1e-18:
        return np.array(uv[t.loops[0]].uv)
    w1, w2 = (d11 * d20 - d01 * d21) / den, (d00 * d21 - d01 * d20) / den
    return (1.0 - w1 - w2) * np.array(uv[t.loops[0]].uv) + w1 * np.array(uv[t.loops[1]].uv) + w2 * np.array(uv[t.loops[2]].uv)


image = next(n.image for n in me.materials[0].node_tree.nodes if n.type == "TEX_IMAGE" and n.image)
W, H = image.size
px = np.array(image.pixels[:], dtype=np.float32).reshape(H, W, 4)
source = px.copy()
outer = FACE + 0.25


def in_door(q):
    return A0 <= q.y <= A1 and Z0 <= q.z <= Z1 and SIGN * q.x >= outer - SLAB


painted = 0
for tri in tris:
    corners = [drawn(points[v]) for v in tri.vertices]
    if not any(in_door(c) for c in corners) or SIGN * Vector(tri.normal).x < -0.1:
        continue
    uvs = np.array([uv[l].uv for l in tri.loops]) * (W, H)
    x0, y0 = np.floor(uvs.min(0)).astype(int)
    x1, y1 = np.ceil(uvs.max(0)).astype(int)
    d = (uvs[1, 1] - uvs[2, 1]) * (uvs[0, 0] - uvs[2, 0]) + (uvs[2, 0] - uvs[1, 0]) * (uvs[0, 1] - uvs[2, 1])
    if abs(d) < 1e-9:
        continue
    for ty in range(max(y0, 0), min(y1 + 1, H)):
        for tx in range(max(x0, 0), min(x1 + 1, W)):
            u, v = tx + 0.5, ty + 0.5
            b0 = ((uvs[1, 1] - uvs[2, 1]) * (u - uvs[2, 0]) + (uvs[2, 0] - uvs[1, 0]) * (v - uvs[2, 1])) / d
            b1 = ((uvs[2, 1] - uvs[0, 1]) * (u - uvs[2, 0]) + (uvs[0, 0] - uvs[2, 0]) * (v - uvs[2, 1])) / d
            b2 = 1.0 - b0 - b1
            if min(b0, b1, b2) < -0.02:
                continue
            q = corners[0] * b0 + corners[1] * b1 + corners[2] * b2
            if not (A0 <= q.y <= A1 and Z0 <= q.z <= Z1):
                continue
            got = hit_wall(donor(q.y), q.z)
            if got is None:
                continue
            s = uv_at(got[0], got[1]) * (W, H)
            sx, sy = int(s[0]) % W, int(s[1]) % H
            px[ty, tx] = source[sy, sx]
            painted += 1
image.pixels.foreach_set(px.ravel())
image.pack()

# The slot a door leaves over its threshold (open edges, seen through to the far side): its upper edge is laid on its lower one.
uses = {}
for poly in me.polygons:
    for edge in poly.edge_keys:
        uses[edge] = uses.get(edge, 0) + 1
rim = [v for v in {v for edge, n in uses.items() if n == 1 for v in edge} if in_door(drawn(points[v])) and drawn(points[v]).z < Z0 + 0.4]
open_at = [Z0 + i * 0.005 for i in range(80)
           if sum(tree.ray_cast(undrawn(Vector((SIGN * START, A0 + (A1 - A0) * f, Z0 + i * 0.005))), Vector((-SIGN, 0.0, 0.0)), 1.2 / scale)[0] is None
                  for f in (0.3, 0.4, 0.5, 0.6, 0.7)) >= 3]
runs = []                       # the slot is the longest unbroken run of heights the rays pass through
for z in open_at:
    if runs and z - runs[-1][-1] < 0.0075:
        runs[-1].append(z)
    else:
        runs.append([z])
run = max(runs, key=len) if runs else None
slot = (run[0] - 0.005, run[-1] + 0.005) if run else None
if slot:
    for v in rim:
        q = drawn(points[v])
        if slot[0] + (slot[1] - slot[0]) / 2.0 <= q.z <= slot[1] + 0.04:
            points[v] = undrawn(Vector((q.x, q.y, slot[0])))
print("close_door: threshold slot %s, %d open vertices" % ("%.3f..%.3f" % slot if slot else "none", len(rim)))

moved = 0
for vert, p in zip(me.vertices, points):
    q = drawn(p)
    if not in_door(q):
        continue
    got = hit_wall(donor(q.y), q.z)
    if got is None:
        continue
    q.x = drawn(got[0]).x
    vert.co = back @ undrawn(q)
    moved += 1
me.update()
print("close_door: %d texels repainted, %d of %d vertices laid on the wall, faces %d" % (painted, moved, len(me.vertices), len(me.polygons)))
bpy.ops.export_scene.gltf(filepath=args["--output"], export_format="GLB", export_apply=False, export_yup=True)
