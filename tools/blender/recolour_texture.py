"""A body's texture with one range of hues moved to another, for a variant of a shared Tripo body (2026-10-28).

    $BLENDER_BIN -b --factory-startup -P tools/blender/recolour_texture.py -- \
        --input body.glb --output variant.glb --hues 70:170 --to 215 [--min-sat 0.15] [--sat 1.0] [--val 1.0]

Every texel whose hue (degrees) lies in --hues (wrapping past 360: 330:30 is the reds) and whose saturation is at
least --min-sat is turned to the hue --to, its saturation and value scaled by --sat and --val; the rest, skin,
hair, leather, iron, grey, stay as they were. Several moves: repeat --hues/--to in step (--hues 70:170 --to 215
--hues 15:40 --to 0). The ends of a range fade over FEATHER degrees, so no hard seam shows where a fold of cloth
crosses the edge. The mesh, rig and everything else are kept; nothing opens on a screen.

Hue alone picks the texels, so a range takes everything of that hue: skin, leather and brown cloth share the oranges
(15-50), and moving them turned an orc's skin blue with its leather (orc sentry test, 2026-10-28). Move cloth whose
colour stands apart, greens (70-170), blues (190-260), reds (330-15), and give a skin-coloured body a tint on its
pin instead. Prints one line starting
"RECOLOUR " with how many texels each move changed.
"""

import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import json
import sys

import bpy
import numpy

FEATHER = 12.0


def arguments():
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--hues", action="append", required=True, help="FROM:TO in degrees")
    p.add_argument("--to", action="append", type=float, required=True, help="the hue they become, degrees")
    p.add_argument("--min-sat", type=float, default=0.15)
    p.add_argument("--sat", type=float, default=1.0)
    p.add_argument("--val", type=float, default=1.0)
    return write_guard.parse(p, sys.argv[sys.argv.index("--") + 1:])


def rgb_to_hsv(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    high = rgb.max(-1)
    low = rgb.min(-1)
    spread = high - low
    hue = numpy.zeros_like(high)
    safe = numpy.where(spread == 0, 1, spread)
    hue = numpy.where(high == r, ((g - b) / safe) % 6, hue)
    hue = numpy.where(high == g, (b - r) / safe + 2, hue)
    hue = numpy.where(high == b, (r - g) / safe + 4, hue)
    hue = numpy.where(spread == 0, 0, hue) * 60.0
    sat = numpy.where(high == 0, 0, spread / numpy.where(high == 0, 1, high))
    return hue, sat, high


def hsv_to_rgb(hue, sat, val):
    h = (hue % 360.0) / 60.0
    c = val * sat
    x = c * (1 - numpy.abs(h % 2 - 1))
    m = val - c
    zero = numpy.zeros_like(h)
    sector = numpy.floor(h).astype(int) % 6
    r = numpy.choose(sector, [c, x, zero, zero, x, c])
    g = numpy.choose(sector, [x, c, c, x, zero, zero])
    b = numpy.choose(sector, [zero, zero, x, c, c, x])
    return numpy.stack([r + m, g + m, b + m], -1)


def weight(hue, start, end):
    """1 inside start..end (degrees, wrapping), fading to 0 over FEATHER outside it."""
    width = (end - start) % 360.0
    offset = (hue - start) % 360.0
    inside = offset <= width
    before = numpy.minimum((start - hue) % 360.0, 360.0)
    after = (hue - end) % 360.0
    fade = numpy.clip(1.0 - numpy.minimum(before, after) / FEATHER, 0.0, 1.0)
    return numpy.where(inside, 1.0, fade)


def main():
    args = arguments()
    if len(args.hues) != len(args.to):
        sys.exit("recolour_texture.py: give one --to for each --hues")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    images = [image for image in bpy.data.images if image.size[0] > 0 and image.users]
    report = {"images": len(images), "moves": []}
    for image in images:
        width, height = image.size
        pixels = numpy.empty(width * height * 4, dtype=numpy.float32)
        image.pixels.foreach_get(pixels)
        pixels = pixels.reshape(-1, 4)
        hue, sat, val = rgb_to_hsv(pixels[:, :3])
        for span, target in zip(args.hues, args.to):
            start, end = (float(v) for v in span.split(":"))
            amount = weight(hue, start, end) * (sat >= args.min_sat)
            if not amount.any():
                report["moves"].append({"hues": span, "texels": 0})
                continue
            moved = hsv_to_rgb(numpy.full_like(hue, target), numpy.clip(sat * args.sat, 0, 1),
                               numpy.clip(val * args.val, 0, 1))
            pixels[:, :3] = pixels[:, :3] * (1 - amount[:, None]) + moved * amount[:, None]
            hue = numpy.where(amount > 0.5, target, hue)
            report["moves"].append({"hues": span, "to": target, "texels": int((amount > 0.5).sum())})
        image.pixels.foreach_set(pixels.reshape(-1))
        image.update()
        image.pack()
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", export_animations=False,
                              export_yup=True, export_skins=True, export_image_format="AUTO")
    print("RECOLOUR " + json.dumps(report))


if __name__ == "__main__":
    main()
