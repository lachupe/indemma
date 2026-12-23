import argparse
import os
import sys
import tempfile
from itertools import pairwise

import numpy as np
from mathutils import Vector

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import dwarven_gates as G  # noqa: E402
import elven_gates as E  # noqa: E402

NAME = "gate-wide-leaf"
WIDE, HIGH, THICK = E.CLEAR, E.CROWN, 0.06
STILE, RAIL = 0.1, 0.3
RIMS = ((0.0, THICK), (0.1, THICK), (0.115, 0.042), (0.345, 0.042), (0.36, 0.054), (0.395, 0.054), (0.41, 0.035))
FIELD = RIMS[-1][0]
FINE = 270
VINE = (0.27, 0.72)
TIER = (0.36, 0.49, 0.4375)
ARCADE = (1.745, 3.535, 0.49, 0.55)
STONE = (1.7, 2.97, 0.45, 0.42)
LIGHT, GROUND = 0.74, 0.6


def faced(x, y, z):
    return (x - WIDE / 2, y, z), ("face", x, y)


def curve(inset):
    points = [(WIDE - inset, RAIL)] + [E.ARCH.at(i / E.STEPS, -inset) for i in range(E.STEPS + 1)]
    kept = [point for point in points if point[0] > STILE]
    (x0, y0), (x1, y1) = kept[-1], points[len(kept)]
    return [*kept, (STILE, y0 + (y1 - y0) * (x0 - STILE) / (x0 - x1))]


def numbered(points, z):
    last = len(points) - 1
    return [(i / last, faced(x, y, z)) for i, (x, y) in enumerate(points)]


def rims():
    faces = []
    for (a, z0), (b, z1) in pairwise(RIMS):
        faces += E.strip(numbered(curve(b), z1), numbered(curve(a), z0))
    return faces


def flats():
    ends = sorted(curve(inset)[-1][1] for inset, _ in RIMS)
    panel = [(y, faced(x, y, RIMS[-1][1])) for x, y in curve(FIELD)]
    stile = [(y, faced(STILE, y, THICK)) for y in (RAIL, *ends)]
    rail = [0.0, STILE, *(WIDE - inset for inset, _ in RIMS[::-1])]
    faces = E.strip([(RAIL, faced(STILE, RAIL, RIMS[-1][1]))], panel)
    faces += E.strip([(RAIL, faced(0.0, RAIL, THICK)), (HIGH, faced(0.0, HIGH, THICK))], stile)
    return faces + E.strip([(x, faced(x, RAIL, THICK)) for x in rail], [(x, faced(x, 0.0, THICK)) for x in (0.0, WIDE)])


def rim(a, b):
    return lambda point: (point, ("face", min(max(point[0] + WIDE / 2, 0.02), WIDE - 0.02), point[1]))


def shell():
    front = rims() + flats()
    return front + E.mirrored(front, 2) + E.sides(front, rim)


def inset_of(x, y):
    round_part = y > E.SPRING
    reach = np.hypot(x - E.ARCH.middle, y - E.SPRING)
    inset = np.where(round_part, E.ARCH.radius - reach, WIDE - x)
    most = np.arccos(np.clip(-E.ARCH.middle / np.maximum(reach, -E.ARCH.middle), -1.0, 1.0))
    share = np.arctan2(y - E.SPRING, x - E.ARCH.middle) / np.maximum(most, 1e-6)
    return inset, np.where(round_part, E.JAMB + (1.0 - E.JAMB) * np.clip(share, 0.0, 1.0), E.JAMB * np.clip((y - RAIL) / (E.SPRING - RAIL), 0.0, 1.0))


def smoothed(gate, x, y):
    left, low, wide, high = STONE
    there_and_back = lambda v, length: length - np.abs(v % (2 * length) - length)
    patch = E.taken(gate, left + there_and_back(x, wide), low + there_and_back(y, high))
    return (patch - patch.mean((0, 1))) * 0.6


def leaf_picture(gate, band):
    wide, high = round(WIDE * FINE), round(HIGH * FINE)
    x, y = np.meshgrid((np.arange(wide) + 0.5) / FINE, HIGH - (np.arange(high) + 0.5) / FINE)
    inset, along = inset_of(x, y)
    plate = (y < RAIL) | (x < STILE)
    grain = smoothed(gate, x, y)
    out = np.where((plate | (inset < RIMS[1][0]) | ((inset > RIMS[3][0]) & (inset < FIELD)))[..., None], LIGHT, GROUND) + grain
    vine = ~plate & (inset >= RIMS[1][0]) & (inset <= RIMS[3][0])
    rows = np.clip(((1.0 - along) * E.LONG).astype(int), 0, E.LONG - 1)
    share = (RIMS[3][0] - inset) / (RIMS[3][0] - RIMS[1][0])
    columns = np.clip(((VINE[0] + (VINE[1] - VINE[0]) * share) * E.BAND).astype(int), 0, E.BAND - 1)
    out[vine] = band[rows, columns][vine]
    foot, tall, bay = TIER
    tier = ~plate & (inset > FIELD) & (y >= foot) & (y <= foot + tall)
    left, low, span, rise = ARCADE
    carved = E.taken(gate, left - ((x - STILE) % bay) / bay * span, low + np.clip((y - foot) / tall, 0.0, 1.0) * rise)
    out[tier] = carved[tier]
    for edge in (STILE - 0.012, STILE):
        out[(np.abs(x - edge) < 0.006) & (y > RAIL)] *= 0.8
    out[(np.abs(y - RAIL) < 0.006)] *= 0.8
    grey = out.mean(2, keepdims=True)
    return np.clip(grey + (out - grey) * 0.4, 0.0, 1.0)


def sheet_of(folder):
    gate = G.picture(E.FROM, folder, E.KIT)
    sheet = G.Sheet()
    sheet.put("face", leaf_picture(gate, E.patches(gate)[1]))
    return sheet


def leaf(sheet):
    made = G.Gate(NAME, sheet, False)
    points, made.faces, made.uvs = E.meshed(shell(), sheet.places, (WIDE, HIGH))
    made.verts = [Vector(point) for point in points]
    return made


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models the leaf of the elven kit's wide doorway, half of its pointed arch (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args(argv)
    os.makedirs(args.out, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        made = G.write(NAME, sheet_of(folder), folder, args.out, leaf)
    print("elven_leaves: %s %d triangles" % (NAME, len(made.faces)))


if __name__ == "__main__":
    main()
