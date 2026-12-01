"""A Tripo Studio FBX download (the rigged body and its texture folder) as a GLB, for meshy_finish.py (FEAT.110).

    $BLENDER_BIN -b --factory-startup -P tools/blender/fbx_to_glb.py -- --input X.fbx --output X.glb

The texture the FBX names is packed in from its .fbm folder. Animations are left out: the library animates the body.
Prints one line starting "FBX " with a JSON object: meshes, triangles, bones, the bone names, the images and the size.
"""

import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import json
import sys

import bpy


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True)
    return write_guard.parse(p, argv)


def main():
    args = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=args.input, use_image_search=True, automatic_bone_orientation=False)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    armatures = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)
    depsgraph = bpy.context.evaluated_depsgraph_get()
    triangles = 0
    low, high = [float("inf")] * 3, [float("-inf")] * 3
    for obj in meshes:
        mesh = obj.evaluated_get(depsgraph).to_mesh()
        mesh.calc_loop_triangles()
        triangles += len(mesh.loop_triangles)
        for v in mesh.vertices:
            world = obj.matrix_world @ v.co
            low = [min(a, b) for a, b in zip(low, world)]
            high = [max(a, b) for a, b in zip(high, world)]
        obj.evaluated_get(depsgraph).to_mesh_clear()
    images = []
    for image in bpy.data.images:
        if image.source == "FILE":
            image.pack()
            images.append([image.name, list(image.size)])
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", export_animations=False,
                              export_yup=True, export_skins=True, export_image_format="AUTO")
    bones = [b.name for a in armatures for b in a.data.bones]
    print("FBX " + json.dumps({"meshes": len(meshes), "triangles": triangles, "bones": len(bones),
                               "bone_names": bones, "images": images,
                               "size": [round(h - l, 3) for l, h in zip(low, high)]}))


if __name__ == "__main__":
    main()
