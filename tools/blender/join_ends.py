"""Makes a short wall piece from a long wall run: its two own ends, moved together, so both ends of the piece are the ones the model was made with.

    $BLENDER_BIN -b --factory-startup -P tools/blender/join_ends.py -- --input wall.glb --output short.glb --length 1.05 [--left 0.4 0.65]

The run lies along the model's own X (glTF frame, model units). The left end is kept up to a cut A, the right end from a cut B, and the right one is
moved until the piece is --length long, the two overlapping by LAP. A is searched within --left (the share of the piece the left end makes), with B
following from the length, over a small slide of the seam; the pair wins whose two sections (front, back and top outline, and the colour of
the stones along them) are the most alike. A loose bit (a tuft) that a cut would split is left out whole. Prints one line starting "JOIN_ENDS".
Never writes over the input.
"""
import argparse
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402

LAP = 0.02
STEP = 0.01
LEVELS = 28
COLOUR = 0.25


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--length", type=float, default=1.05)
    p.add_argument("--left", type=float, nargs=2, default=(0.4, 0.65))
    return write_guard.parse(p, argv)


def section(tree, bm, uvl, pixels, x, high, deep):
    """Along the height at `x`: the front and back face's y and the stone's colour there."""
    out = []
    for i in range(LEVELS):
        z = high * (i + 0.5) / LEVELS
        for side in (-1.0, 1.0):
            hit, _, index, _ = tree.ray_cast(Vector((x, side * deep * 2.0, z)), Vector((0.0, -side, 0.0)))
            if hit is None:
                out.append((0.0, 0.0, 0.0, 0.0))
                continue
            face = bm.faces[index]
            uv = sum((loop[uvl].uv for loop in face.loops), Vector((0.0, 0.0))) / len(face.loops)
            tall, wide = pixels.shape[:2]
            colour = pixels[int(uv.y * tall) % tall, int(uv.x * wide) % wide]
            out.append((hit.y, *(COLOUR * colour)))
    return np.array(out)


def loose_bits(bm):
    seen, bits = set(), []
    for v in bm.verts:
        if v in seen:
            continue
        stack, bit = [v], []
        seen.add(v)
        while stack:
            at = stack.pop()
            bit.append(at)
            for edge in at.link_edges:
                other = edge.other_vert(at)
                if other not in seen:
                    seen.add(other)
                    stack.append(other)
        bits.append(bit)
    return sorted(bits, key=len)[:-1]


def kept(source, cut, outer, shift):
    bm = source.copy()
    split = [v for bit in loose_bits(bm) for v in bit if min(p.co.x for p in bit) < cut < max(p.co.x for p in bit)]
    bmesh.ops.delete(bm, geom=split, context="VERTS")
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(cut, 0, 0), plane_no=(1, 0, 0),
                           clear_inner=not outer, clear_outer=outer, dist=1e-7)
    for v in bm.verts:
        v.co.x += shift
    return bm


def main():
    a = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=a.input)
    ob = next(x for x in bpy.data.objects if x.type == "MESH")
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bm.faces.ensure_lookup_table()
    uvl = bm.loops.layers.uv.active
    image = ob.data.materials[0].node_tree.nodes["Principled BSDF"].inputs["Base Color"].links[0].from_node.image
    pixels = np.array(image.pixels[:], np.float32).reshape(image.size[1], image.size[0], 4)[..., :3]
    x0, x1 = min(v.co.x for v in bm.verts), max(v.co.x for v in bm.verts)
    high, deep = max(v.co.z for v in bm.verts), max(abs(v.co.y) for v in bm.verts)
    tree = BVHTree.FromBMesh(bm)
    held = {}

    def at(x):
        x = round(x, 4)
        if x not in held:
            held[x] = section(tree, bm, uvl, pixels, x, high, deep)
        return held[x]

    best = None
    for left in np.arange(a.left[0] * a.length, a.left[1] * a.length, STEP):
        for slack in np.arange(-0.08, 0.0801, STEP):
            cut_a, cut_b = x0 + left, x1 - (a.length + slack - left)
            score = float(np.abs(at(cut_a) - at(cut_b)).mean())
            if best is None or score < best[0]:
                best = (score, float(cut_a), float(cut_b))
    score, cut_a, cut_b = best
    one = kept(bm, cut_a, True, 0.0)
    two = kept(bm, cut_b, False, cut_a - cut_b - LAP)
    made = bpy.data.meshes.new("made")
    two.to_mesh(made)
    one.from_mesh(made)
    middle = (min(v.co.x for v in one.verts) + max(v.co.x for v in one.verts)) / 2.0
    for v in one.verts:
        v.co.x -= middle
    one.to_mesh(ob.data)
    ob.data.update()
    size = [round(max(v.co[i] for v in ob.data.vertices) - min(v.co[i] for v in ob.data.vertices), 4) for i in range(3)]
    print("JOIN_ENDS", {"score": round(score, 4), "cut_a": round(cut_a, 3), "cut_b": round(cut_b, 3), "size": size, "faces": len(ob.data.polygons)})
    bpy.ops.export_scene.gltf(filepath=a.output, export_format="GLB")


if __name__ == "__main__":
    main()
