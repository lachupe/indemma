import argparse
import os
import sys
import tempfile

import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dwarven_gates as G  # noqa: E402

KIT = os.path.join(G.ROOT, "assets", "wallkits", "elven")
RISE, TREAD, UNDER, NOSE = 0.2, 0.3, 0.08, 0.02
LEFT, FOOT = 0.3, 0.3
JOINT = 0.05
LIGHT = ((1.05, 1.39, 0.65, 0.34), (2.5, 1.39, 0.8, 0.34), (1.33, 1.77, 0.65, 0.34))
DARK = (1.75, 1.39, 0.65, 0.34)
STONE = (0.9, 2.3, 1.6, 0.6)


def inside(place):
    x, y, wide, high = place
    return (x + JOINT, y + JOINT, wide - 2 * JOINT, high - 2 * JOINT)


def sheet_of():
    wall = G.picture("wall", tempfile.gettempdir(), kit=KIT)
    sheet = G.Sheet()
    for place in LIGHT:
        sheet.put("light", G.cut(wall, *inside(place)))
    sheet.put("dark", G.cut(wall, *inside(DARK)))
    sheet.put("dark", G.cut(wall, *inside(DARK))[::-1, ::-1])
    sheet.put("stone", G.cut(wall, *inside(STONE)))
    return sheet


def step(name, sheet):
    made = G.Gate(name, sheet, False)
    made.block((-1.0, -RISE, -TREAD / 2 - UNDER), (1.0, -0.045, TREAD / 2 + NOSE), "stone", 0.012)
    made.block((-1.0, -0.05, -TREAD / 2 - UNDER), (1.0, 0.0, TREAD / 2 + NOSE), "light", 0.01)
    return made


def cheek(name, sheet):
    made = G.Gate(name, sheet, False)
    made.block((-0.5, -0.55, -0.12), (0.5, 0.02, 0.12), "stone", 0.0)
    made.block((-0.49, -0.42, -0.135), (0.49, -0.1, 0.135), "dark", 0.012)
    made.block((-0.5, 0.0, -0.16), (0.5, 0.13, 0.16), "light", 0.0,
               shape=lambda co: Vector((co.x, co.y, co.z * (0.78 if co.y > 0.06 else 1.0))))
    return made


def newel(name, sheet):
    made = G.Gate(name, sheet, False)
    made.block((-0.2, 0.0, -0.2), (0.2, 0.2, 0.2), "dark", 0.02)
    made.block((-0.14, 0.2, -0.14), (0.14, 0.95, 0.14), "stone", 0.02)
    made.block((-0.19, 0.9, -0.19), (0.19, 1.0, 0.19), "light", 0.012)

    def point(co):
        share = max(0.0, (co.y - 1.0) / 0.2)
        keep = 1.0 - 0.9 * share
        return Vector((co.x * keep, co.y, co.z * keep))
    made.block((-0.15, 1.0, -0.15), (0.15, 1.2, 0.15), "light", 0.006, shape=point)
    return made


PARTS = {"stair-step": step, "stair-cheek": cheek, "stair-newel": newel}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models the elven stair's parts in the stone of the elven kit's own walls (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args(argv)
    os.makedirs(args.out, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        whole = sheet_of()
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
            print("elven_stairs: %s %d triangles" % (name, sum(len(face) - 2 for face in made.faces)))


if __name__ == "__main__":
    main()
