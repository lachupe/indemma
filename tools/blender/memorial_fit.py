"""Prepares a memorial statue's model before it is installed (indemma-knowledge proposals/statues/prominent-statues.md): what the installer's
uniform height cannot do.

    $BLENDER_BIN -b --factory-startup -P tools/blender/memorial_fit.py -- \
        --input model.glb --output fitted.glb [--turn DEG] [--wide 1.25] [--open INNER,CLEAR,BELOW] [--pair] [--way 0.35]

--turn    turns the model about the vertical first (its face must look along glTF +Z, as a statue's does).
--wide    stretches it across (glTF X) by this factor: a dwarf colossus broader, and the way between its legs with it.
--open    spreads the strip |x| < INNER (as a share of the model's height) to CLEAR below the height BELOW (a share
          too), fading out above it up to 1.5 BELOW: the way between a colossus' legs made wide enough for a figure
          without touching its body. The legs move outwards whole; nothing is squeezed.
--pair    makes the model a pair facing the same way: itself on the left (-X) and its mirror image on the right, each
          with its hammer raised towards the other, so the two cross over the way between them. --way is the clear
          way left between the two bodies (their plinths), as a share of the height. The mirror stands a little
          behind (-Z), so the two hafts pass each other instead of sharing one plane.

Everything stands on y = 0, centred across and in depth. Prints the box, and for --open and --pair what was measured.
"""
import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import math
import sys

import bpy
from mathutils import Matrix, Vector


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:]
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--turn", type=float, default=0.0)
    p.add_argument("--wide", type=float, default=1.0)
    p.add_argument("--open", default="")
    p.add_argument("--pair", action="store_true")
    p.add_argument("--way", type=float, default=0.35, help="the clear way between the two bodies, as a share of the height")
    p.add_argument("--behind", type=float, default=0.06, help="how far the mirror stands back, as a share of the height")
    return write_guard.parse(p, argv)


def meshes():
    return [o for o in bpy.context.scene.objects if o.type == "MESH"]


def apply_all():
    """Every mesh's transform baked into its vertices, parents cleared, so the vertices are in Blender's world."""
    for o in meshes():
        world = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = Matrix.Identity(4)
        o.data.transform(world)
        o.data.update()


def box():
    lo = Vector((math.inf,) * 3)
    hi = Vector((-math.inf,) * 3)
    for o in meshes():
        for v in o.data.vertices:
            for i in range(3):
                lo[i] = min(lo[i], v.co[i])
                hi[i] = max(hi[i], v.co[i])
    return lo, hi


def stand():
    """On the ground (Blender z = 0), centred across (x) and in depth (y)."""
    lo, hi = box()
    shift = Vector((-(lo.x + hi.x) / 2.0, -(lo.y + hi.y) / 2.0, -lo.z))
    for o in meshes():
        o.data.transform(Matrix.Translation(shift))


def main():
    a = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=a.input)
    apply_all()
    if a.turn:
        for o in meshes():
            o.data.transform(Matrix.Rotation(math.radians(a.turn), 4, "Z"))
    stand()
    lo, hi = box()
    height = hi.z
    print("memorial_fit: as made %.3f wide, %.3f deep, %.3f high" % (hi.x - lo.x, hi.y - lo.y, height))
    if a.wide != 1.0:
        for o in meshes():
            o.data.transform(Matrix.Diagonal((a.wide, 1.0, 1.0, 1.0)))
    if a.open:
        inner, clear, below = [float(x) * height for x in a.open.split(",")]
        push = clear - inner
        moved = 0
        for o in meshes():
            for v in o.data.vertices:
                # Whole below BELOW, fading to nothing at 1.5 BELOW: the legs lean outwards, the body stays.
                share = 1.0 if v.co.z <= below else max(0.0, 1.0 - (v.co.z - below) / (0.5 * below))
                if share > 0.0 and abs(v.co.x) > 1e-5:
                    v.co.x += math.copysign(push * share, v.co.x)
                    moved += 1
        print("memorial_fit: the way spread from %.3f to %.3f (half, of the height: %.3f to %.3f) below %.3f; %d vertices"
              % (inner, clear, inner / height, clear / height, below, moved))
    if a.pair:
        # The raised hammer must lean to +X, towards the mirror: where the top of the model lies on -X, mirror it first.
        top = [v.co.x for o in meshes() for v in o.data.vertices if v.co.z > 0.85 * height]
        if sum(top) / len(top) < 0.0:
            for o in meshes():
                o.data.transform(Matrix.Diagonal((-1.0, 1.0, 1.0, 1.0)))
                o.data.flip_normals()
            print("memorial_fit: the hammer was raised to -X: mirrored first")
        # The body is the lower part (its plinth); what reaches beyond it on +X higher up is the raised hammer.
        body = max(v.co.x for o in meshes() for v in o.data.vertices if v.co.z < 0.45 * height)
        reach = max(v.co.x for o in meshes() for v in o.data.vertices)
        apart = body + 0.5 * a.way * height
        originals = meshes()
        for o in originals:
            twin = o.copy()
            twin.data = o.data.copy()
            bpy.context.scene.collection.objects.link(twin)
            twin.data.transform(Matrix.Diagonal((-1.0, 1.0, 1.0, 1.0)))
            twin.data.flip_normals()
            twin.data.transform(Matrix.Translation(Vector((apart, a.behind * height, 0.0))))
            o.data.transform(Matrix.Translation(Vector((-apart, 0.0, 0.0))))
        print("memorial_fit: a pair, each %.3f from the middle (body to %.3f, raised reach %.3f); clear between the bodies %.3f; the hammers pass the middle by %.3f"
              % (apart, body, reach, 2.0 * (apart - body), reach - apart))
    stand()
    lo, hi = box()
    print("memorial_fit: now %.3f wide, %.3f deep, %.3f high" % (hi.x - lo.x, hi.y - lo.y, hi.z))
    # One mesh with one primitive, as Meshy writes them and the installer's split expects (a pair shares its material).
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes():
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes()[0]
    if len(meshes()) > 1:
        bpy.ops.object.join()
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=a.output, export_format="GLB", export_yup=True, export_apply=True)


if __name__ == "__main__":
    main()
