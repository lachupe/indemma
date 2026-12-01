"""Cuts away everything of a model above a height: the wooden peg Meshy put on the top of the hanged corpse's rope
(MAPEDIT.18, 2026-10-15), so that the rope ends where the gallows' own rope takes it on.

    $BLENDER_BIN -b --factory-startup -P tools/blender/cut_above.py -- \
        --input model.glb --output cut.glb --above 0.88

--above is a share of the model's height, from its lowest point (glTF Y up). Faces with any vertex above it go, and
the vertices left with no face. Nothing else changes: the texture, the UVs and the size of what is kept stay as they
were, so the result goes through tools/blender/meshy_finish.py (tools/meshy_kit/install.py) like any Meshy model.
It prints the height before and after.
"""

import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import sys

import bmesh
import bpy


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--above", type=float, required=True, help="share of the height above which faces are cut")
    return write_guard.parse(p, argv)


def world_heights(objects):
    heights = []
    for obj in objects:
        for v in obj.data.vertices:
            heights.append((obj.matrix_world @ v.co).z)
    return heights


def main():
    a = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=a.input)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    heights = world_heights(meshes)
    low, high = min(heights), max(heights)
    cut = low + (high - low) * a.above
    print(f"cut_above: {high - low:.4f} high, cutting above {cut:.4f} ({a.above:.3f})")
    for obj in meshes:
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        world = obj.matrix_world
        doomed = [f for f in bm.faces if any((world @ v.co).z > cut for v in f.verts)]
        bmesh.ops.delete(bm, geom=doomed, context="FACES")
        loose = [v for v in bm.verts if not v.link_faces]
        bmesh.ops.delete(bm, geom=loose, context="VERTS")
        bm.to_mesh(obj.data)
        bm.free()
        obj.data.update()
    heights = world_heights(meshes)
    print(f"cut_above: now {max(heights) - min(heights):.4f} high")
    bpy.ops.export_scene.gltf(filepath=a.output, export_format="GLB")


if __name__ == "__main__":
    main()
