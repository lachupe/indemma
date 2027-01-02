import argparse
import itertools
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from carved_oak_leaf import HEIGHT, LIT, WIDTH, Leaf  # noqa: E402
from home_parts import CORE, object_of  # noqa: E402

CORE_Z, PLATE_Z, BAND_Z, STUD_Z, RING_Z = 0.024, 0.034, 0.044, 0.053, 0.0595
EDGE, SEAM = 0.11, 0.012
PLATES = (-1.14, -0.42, 0.42, 1.14)
BANDS = (-0.82, 0.0, 0.82)
BAND = 0.15
RING_AT = (-WIDTH / 2 + 0.17, -0.26)


def studs(part, spots, side, base, high, radius=0.02):
    for x, y in spots:
        part.boss(x, y, radius, side, base=base, high=high, surface="metal", sides=8)


def spread(low, high, pitch):
    count = max(1, round((high - low) / pitch))
    return [low + (high - low) * i / count for i in range(count + 1)]


def plates(part):
    x, y = WIDTH / 2, HEIGHT / 2
    part.bar((-x + 0.01, -y + 0.01, -CORE_Z), (x - 0.01, y - 0.01, CORE_Z), "metal", "y", CORE, tone=0.5)
    for low, high in itertools.pairwise(PLATES):
        for left, right in ((-x + EDGE, 0.0), (0.0, x - EDGE)):
            part.bar((left + SEAM / 2, low + SEAM / 2, -PLATE_Z), (right - SEAM / 2, high - SEAM / 2, PLATE_Z), "metal", "y", CORE, chamfer=0.006, edges="all")
    for hand in (-1, 1):
        low, high = sorted((hand * x, hand * (x - EDGE)))
        part.bar((low, -y, -BAND_Z), (high, y, BAND_Z), "metal", "y", CORE, chamfer=0.007, edges="all")
        low, high = sorted((hand * y, hand * (y - EDGE)))
        part.bar((-x + EDGE - 0.004, low, -BAND_Z + 0.001), (x - EDGE + 0.004, high, BAND_Z - 0.001), "metal", "x", CORE, chamfer=0.007, edges="all")
    for y in BANDS:
        part.bar((-x + 0.012, y - BAND / 2, -BAND_Z - 0.004), (x - 0.012, y + BAND / 2, BAND_Z + 0.004), "iron", "x", CORE, chamfer=0.006, edges="all")


def rivets(part, side):
    x, y = WIDTH / 2, HEIGHT / 2
    clear = [spot for spot in spread(-y + EDGE / 2, y - EDGE / 2, 0.145) if all(abs(spot - band) > BAND / 2 + 0.025 for band in BANDS)]
    studs(part, [(hand * (x - EDGE / 2), spot) for hand in (-1, 1) for spot in clear], side, BAND_Z, STUD_Z)
    across = spread(-x + EDGE / 2, x - EDGE / 2, 0.15)
    studs(part, [(spot, hand * (y - EDGE / 2)) for hand in (-1, 1) for spot in across[1:-1]], side, BAND_Z - 0.001, STUD_Z)
    for band in BANDS:
        studs(part, [(spot, band) for spot in across], side, BAND_Z + 0.004, RING_Z - 0.001, 0.026)


def ring(part, side):
    x, y = RING_AT
    part.boss(x, y, 0.062, side, base=PLATE_Z, high=0.042, surface="iron", sides=16)
    reach, tube, count = 0.068, 0.0095, 24
    points, faces = [], []
    for i in range(count):
        turn = math.tau * i / count
        for out, z in ((-tube, 0.041), (-tube * 0.5, RING_Z - 0.003), (tube * 0.5, RING_Z - 0.003), (tube, 0.041)):
            points.append((x + math.cos(turn) * (reach + out), y - 0.06 + math.sin(turn) * (reach + out), z, LIT))
        faces += [(i * 4 + k, i * 4 + k + 1, (i + 1) % count * 4 + k + 1, (i + 1) % count * 4 + k) for k in range(3)]
    part.relief(points, faces, side, "iron")
    part.boss(x, y + 0.006, 0.02, side, base=0.041, high=RING_Z, surface="iron", sides=8)


def leaf():
    part = Leaf("plated-metal-leaf", 1)
    plates(part)
    for side in (1, -1):
        rivets(part, side)
        ring(part, side)
    return part


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models one door leaf of riveted metal plates, both faces alike, its hinge at +x and its ring at -x, "
                                                 "with the materials metal and iron; writes one GLB and prints its triangles")
    parser.add_argument("--out", required=True, help="the GLB to write, assets/doors/plated-metal-leaf.glb")
    args = parser.parse_args(argv)
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    part = leaf()
    object_of(part)
    bpy.ops.export_scene.gltf(filepath=args.out, export_format="GLB", export_apply=True, export_yup=True, export_materials="EXPORT",
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_animations=False)
    print("plated_metal_leaf: %d triangles" % part.triangles())


if __name__ == "__main__":
    main()
