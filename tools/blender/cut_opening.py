"""Cuts a doorway's opening through a piece whose model came with its opening closed or too small to pass (the orcs'
smashed opening, 2026-10-08: the picture showed a ragged hole to the floor between two props, the model a window
1.1 m wide half a metre up).

    $BLENDER_BIN -b --factory-startup -P tools/blender/cut_opening.py -- \
        --input fitted.glb --output gate.glb --outline=-0.74,0,-0.8,1.3,-0.74,2.75,-0.3,2.95,0.2,2.85,0.74,2.78,0.82,1.5,0.75,0 \
        [--colour-at 0.5,0.5]

After fit_box.py (the piece on its box, glTF axes: X across, Y up, Z through the wall). --outline is the opening's
outline seen from the front as x,y pairs in metres, counter-clockwise or clockwise; it must be convex. The piece is cut
along each of the outline's edges (a plane through the wall), the faces inside taken out, and the hole lined with one
quad an edge from face to face (Blender's boolean left the cutter standing in Meshy's open shells). An uneven outline
keeps a smashed hole ragged. The cut's new
faces, the hole's sides, take the piece's own material with every corner on one texel (--colour-at u,v; default the
darkest grey of a 16 x 16 sample of the texture, the rock's shadow and not a timber's brown), so the inside of the hole is one dark tone and not a smear.
"""
import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import sys

import bmesh
import bpy


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--outline", required=True)
    p.add_argument("--colour-at", default="")
    args = write_guard.parse(p, argv)
    flat = [float(v) for v in args.outline.split(",")]
    outline = list(zip(flat[0::2], flat[1::2]))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    piece = meshes[0]
    bpy.context.view_layer.objects.active = piece
    for o in meshes:
        o.select_set(True)
    if len(meshes) > 1:
        bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    material = piece.data.materials[0]
    # The texel the hole's sides take.
    uv = None
    if args.colour_at:
        uv = tuple(float(v) for v in args.colour_at.split(","))
    else:
        image = next((n.image for n in material.node_tree.nodes if n.type == "TEX_IMAGE" and n.image), None)
        if image is not None:
            w, h = image.size
            px = image.pixels[:]
            best = None
            for i in range(16):
                for j in range(16):
                    x, y = int((i + 0.5) / 16 * w), int((j + 0.5) / 16 * h)
                    at = (y * w + x) * 4
                    lum = px[at] + px[at + 1] + px[at + 2]
                    grey = max(px[at:at + 3]) - min(px[at:at + 3]) < 0.012
                    if px[at + 3] > 0.5 and grey and (best is None or lum < best[0]) and lum > 0.25:
                        best = (lum, ((i + 0.5) / 16, (j + 0.5) / 16))
            uv = best[1] if best else (0.5, 0.5)
    uv = uv or (0.5, 0.5)
    # Blender: X across, Z up, Y depth. The outline counter-clockwise seen from the front, its foot a little under the floor.
    points = [(x, y if y > 0.001 else -0.2) for x, y in outline]
    area = sum(points[i][0] * points[(i + 1) % len(points)][1] - points[(i + 1) % len(points)][0] * points[i][1] for i in range(len(points)))
    if area < 0.0:
        points.reverse()
    n = len(points)
    bm = bmesh.new()
    bm.from_mesh(piece.data)
    before = len(bm.faces)
    for i in range(n):
        (x0, z0), (x1, z1) = points[i], points[(i + 1) % n]
        # The edge's plane, its normal pointing out of the opening.
        normal = (z1 - z0, 0.0, -(x1 - x0))
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=0.0001, plane_co=(x0, 0.0, z0), plane_no=normal)

    def inside(c):
        for i in range(n):
            (x0, z0), (x1, z1) = points[i], points[(i + 1) % n]
            if (z1 - z0) * (c.x - x0) - (x1 - x0) * (c.z - z0) > 0.00005:
                return False
        return True

    gone = [f for f in bm.faces if inside(f.calc_center_median())]
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    # The hole's sides: one quad an outline edge, from face to face of the wall, looking into the opening.
    layer = bm.loops.layers.uv.verify()
    # From the foremost to the hindmost of the hole's rim (the open edges the cut left), not of the whole piece: a
    # lining as deep as the piece's furthest boulder stood out of the rock's face.
    rim = [v.co.y for e in bm.edges if e.is_boundary for v in e.verts if inside(v.co)]
    y0, y1 = (min(rim), max(rim)) if rim else (min(v.co.y for v in bm.verts), max(v.co.y for v in bm.verts))
    for i in range(n):
        (xa, za), (xb, zb) = points[i], points[(i + 1) % n]
        if max(za, zb) <= 0.0:
            continue
        face = bm.faces.new([bm.verts.new((xa, y0, max(za, 0.0))), bm.verts.new((xa, y1, max(za, 0.0))), bm.verts.new((xb, y1, max(zb, 0.0))), bm.verts.new((xb, y0, max(zb, 0.0)))])
        face.normal_update()
        middle = face.calc_center_median()
        if face.normal.x * ((xa + xb) * 0.5 - sum(p[0] for p in points) / n) + face.normal.z * ((za + zb) * 0.5 - sum(p[1] for p in points) / n) > 0.0:
            face.normal_flip()
        face.material_index = 0
        for loop in face.loops:
            loop[layer].uv = uv
    bm.to_mesh(piece.data)
    bm.free()
    piece.data.update()
    print("CUT faces %d -> %d (%d taken out), the sides' texel %.3f,%.3f" % (before, len(piece.data.polygons), len(gone), uv[0], uv[1]))
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", export_yup=True)
    print("CUT wrote", args.output)


if __name__ == "__main__":
    main()
