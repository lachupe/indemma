import argparse
import os
import sys
import tempfile

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dwarven_gates as G  # noqa: E402

RISE, TREAD, UNDER, NOSE = 0.2, 0.3, 0.08, 0.02


def hollowed(co):
    share = max(0.0, 1.0 - (co.x / 0.85) ** 2)
    if co.y > -0.03:
        co.y -= 0.012 * share * (1.0 if co.z > 0.0 else 0.4)
    return co


def cut_lengths(made, low, high, kind, cuts, shape, chamfer=0.014):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector([(low[i] + high[i]) / 2 + v.co[i] * (high[i] - low[i]) for i in range(3)])
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=chamfer, segments=1, affect="EDGES", profile=0.5, clamp_overlap=True)
    for x in cuts:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(x, 0, 0), plane_no=(1, 0, 0))
    for v in bm.verts:
        v.co = shape(v.co)
    made.solid(bm, kind)


def step(name, sheet):
    made = G.Gate(name, sheet, False)
    cut_lengths(made, (-1.0, -RISE, -TREAD / 2 - UNDER), (1.0, 0.0, TREAD / 2 + NOSE), "stone", (-0.5, 0.0, 0.5), hollowed)
    return made


def broken(name, sheet):
    made = G.Gate(name, sheet, True)
    made.rng.seed("broken stair")
    low, high = (-1.0, -RISE, -TREAD / 2 - UNDER), (0.18, 0.0, TREAD / 2 + NOSE)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector([(low[i] + high[i]) / 2 + v.co[i] * (high[i] - low[i]) for i in range(3)])
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=0.014, segments=1, affect="EDGES", profile=0.5, clamp_overlap=True)
    for at, aim in (((0.1, -0.05, 0.0), (0.9, 0.2, 0.45)), ((-0.05, 0.0, 0.17), (0.5, 0.25, 0.8)), ((0.05, 0.0, -0.05), (0.75, 0.62, -0.1))):
        got = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=at, plane_no=Vector(aim).normalized(), clear_outer=True)
        rim = [e for e in got["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
        if rim:
            bmesh.ops.holes_fill(bm, edges=rim, sides=0)
    made.solid(bm, "stone")
    for middle, size, turn in (((0.42, -0.15, -0.04), (0.3, 0.1, 0.2), 0.5), ((0.7, -0.165, 0.05), (0.18, 0.07, 0.14), -0.7), ((0.86, -0.17, -0.1), (0.1, 0.06, 0.09), 1.2)):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            v.co = Vector([v.co[i] * size[i] * made.rng.uniform(0.72, 1.0) for i in range(3)])
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=0.012, segments=1, affect="EDGES", profile=0.5, clamp_overlap=True)
        bmesh.ops.transform(bm, matrix=Matrix.Translation(Vector(middle)) @ Matrix.Rotation(turn, 4, "Y"), verts=bm.verts)
        made.solid(bm, "stone")
    return made


def cheek(name, sheet):
    made = G.Gate(name, sheet, False)
    made.block((-0.5, -0.55, -0.12), (0.5, 0.02, 0.12), "stone", 0.0)
    made.block((-0.5, 0.0, -0.16), (0.5, 0.13, 0.16), "light", 0.0, shape=lambda co: Vector((co.x, co.y, co.z * (0.8 if co.y > 0.06 else 1.0))))
    made.block((-0.5, -0.09, -0.14), (0.5, -0.03, 0.14), "light", 0.0)
    G.knot_run(made, -0.5, 0.5, -0.4, -0.14, 0.128)
    return made


def newel(name, sheet):
    made = G.Gate(name, sheet, False)
    made.block((-0.24, 0.0, -0.24), (0.24, 0.24, 0.24), "dark", 0.02)
    made.block((-0.2, 0.22, -0.2), (0.2, 0.93, 0.2), "stone", 0.025)
    made.block((-0.215, 0.34, -0.215), (0.215, 0.4, 0.215), "light", 0.01)
    made.block((-0.25, 0.9, -0.25), (0.25, 1.02, 0.25), "light", 0.03)
    made.block((-0.17, 1.0, -0.17), (0.17, 1.16, 0.17), "dark", 0.02, shape=lambda co: Vector((co.x * (0.55 if co.y > 1.08 else 1.0), co.y, co.z * (0.55 if co.y > 1.08 else 1.0))))
    return made


def landing(name, sheet):
    made = G.Gate(name, sheet, False)
    for i, (x0, x1) in enumerate(((-1.0, -0.36), (-0.36, 0.3), (0.3, 1.0))):
        cut = (0.12, -0.2, 0.2)[i]
        made.block((x0 + 0.002, -0.25, -1.0), (x1 - 0.002, 0.0, cut - 0.002), "stone", 0.012)
        made.block((x0 + 0.002, -0.25, cut + 0.002), (x1 - 0.002, 0.0, 1.0), "stone", 0.012)
    return made


PARTS = {"stair-step": step, "stair-step-broken": broken, "stair-cheek": cheek, "stair-newel": newel, "stair-landing": landing}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models the dwarven stair's parts in the stone of the kit's own walls (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args(argv)
    os.makedirs(args.out, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        whole = G.sheet_of(False, folder)
        half = whole.pixels[::2, ::2]
        for name, build in PARTS.items():
            bpy.ops.wm.read_factory_settings(use_empty=True)
            side = G.SIDE // 2
            image = bpy.data.images.new(name, side, side)
            image.pixels.foreach_set(np.concatenate([half[::-1], np.ones((side, side, 1), np.float32)], 2).astype(np.float32).ravel())
            image.filepath_raw, image.file_format = os.path.join(folder, "stone.png"), "PNG"
            image.save()
            made = build(name, whole)
            made.object(bpy.data.images.load(image.filepath_raw))
            bpy.ops.export_scene.gltf(filepath=os.path.join(args.out, name + ".glb"), export_format="GLB", export_apply=True, export_yup=True,
                                      export_image_format="JPEG", export_image_quality=88, export_animations=False)
            print("dwarven_stairs: %s %d triangles" % (name, sum(len(face) - 2 for face in made.faces)))


if __name__ == "__main__":
    main()
