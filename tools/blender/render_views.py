"""Off-screen stills of a GLB for judging it before it is installed (docs/current/assets-and-models.md, "Meshy").

    $BLENDER_BIN -b --factory-startup -P tools/blender/render_views.py -- \
        --input model.glb --output /path/stem [--views front,back,left,right,top,quarter,quarter_back] [--size 900]

Writes /path/stem_<view>.png, one per view: Workbench under FLAT light with the texture's own colours (studio light
shows a metal map as pale shards on flat faces; docs/current/assets-and-models.md, "Meshy"), an orthographic
camera framed on the model's box, a mid-grey background. "front" looks at the file's +Z face in glTF terms (Blender's
-Y), which is the face PortalIcon turns to the anchor; a wall kit piece faces glTF -Z, so its face is "back".
Nothing opens on a screen: Blender runs with -b.
"""

import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import math
import sys

import bpy
from mathutils import Vector


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True, help="path and stem; _<view>.png is added")
    p.add_argument("--views", default="front,quarter,top")
    p.add_argument("--size", type=int, default=900)
    return write_guard.parse(p, argv)


# The direction the camera stands in, from the model's middle, in Blender's axes (glTF +Z is Blender -Y).
VIEWS = {
    "front": Vector((0.0, -1.0, 0.0)),
    "back": Vector((0.0, 1.0, 0.0)),
    "left": Vector((-1.0, 0.0, 0.0)),
    "right": Vector((1.0, 0.0, 0.0)),
    "top": Vector((0.0, -0.001, 1.0)),
    "quarter": Vector((0.7, -1.0, 0.6)),
    "quarter_back": Vector((-0.7, 1.0, 0.6)),
    "below_front": Vector((0.0, -1.0, -0.35)),
}


def main():
    args = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    low = Vector([min(c[i] for c in corners) for i in range(3)])
    high = Vector([max(c[i] for c in corners) for i in range(3)])
    middle = (low + high) * 0.5
    reach = (high - low).length

    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "FLAT"
    scene.display.shading.color_type = "TEXTURE"
    scene.display.shading.show_backface_culling = False
    scene.render.resolution_x = args.size
    scene.render.resolution_y = args.size
    scene.render.film_transparent = False
    scene.world = bpy.data.worlds.new("grey")
    scene.world.color = (0.45, 0.45, 0.45)
    scene.view_settings.view_transform = "Standard"

    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    scene.collection.objects.link(camera)
    scene.camera = camera
    camera.data.type = "ORTHO"
    camera.data.clip_end = reach * 10.0

    for view in args.views.split(","):
        toward = VIEWS[view].normalized()
        camera.location = middle + toward * reach * 2.0
        camera.rotation_euler = (-toward).to_track_quat("-Z", "Y").to_euler()
        bpy.context.view_layer.update()
        # The model's box seen from the camera: the ortho scale that holds it with a margin.
        inverse = camera.matrix_world.inverted()
        seen = [inverse @ c for c in corners]
        wide = max(abs(c.x) for c in seen) * 2.0
        tall = max(abs(c.y) for c in seen) * 2.0
        camera.data.ortho_scale = max(wide, tall) * 1.08
        scene.render.filepath = "%s_%s.png" % (args.output, view)
        bpy.ops.render.render(write_still=True)
        print("VIEW %s %s" % (view, scene.render.filepath))


if __name__ == "__main__":
    main()
