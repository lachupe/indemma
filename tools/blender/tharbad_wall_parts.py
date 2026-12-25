import argparse
import os
import shutil
import sys
import tempfile

import bpy
import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import closed_solids as C  # noqa: E402
import dwarven_gates as G  # noqa: E402
import glb_share_picture as S  # noqa: E402
import rivendell_parts as R  # noqa: E402

LAYER_ROW, LAYER_COLUMN, LAYER_SIZE = 2, 1, 1024
ATLAS = os.path.join(G.ROOT, "assets", "house_materials", "house_albedo_height.webp")
TINT = (0.957, 0.941, 0.91)
FINE = 160
TILE_METRES = 2.0
FACE, DEEP = R.FACE, R.DEEP
PLINTH = 0.34
WINDOW_HALF, WINDOW_SILL, WINDOW_HEAD, REVEAL = 0.5, 1.0, 2.3, 0.1
FRAME = 0.06
POST_HALF, POST_DEPTH = 0.53, 0.5
GATE_HALF, GATE_HEAD = 1.0, 3.0
PIER_HALF = (R.HALF - GATE_HALF) / 2
PARTS = ("street-wall", "street-wall-half", "street-wall-window", "street-corner", "street-gate")


def layer():
    image = bpy.data.images.load(ATLAS)
    wide, high = image.size
    pixels = np.empty(wide * high * 4, np.float32)
    image.pixels.foreach_get(pixels)
    rows = pixels.reshape(high, wide, 4)[::-1]
    top, left = LAYER_ROW * LAYER_SIZE, LAYER_COLUMN * LAYER_SIZE
    return rows[top:top + LAYER_SIZE, left:left + LAYER_SIZE, :3].copy()


def resized(picture, side):
    index = (np.arange(side) + 0.5) / side * picture.shape[0]
    low = np.floor(index - 0.5).astype(int).clip(0, picture.shape[0] - 1)
    high = (low + 1) % picture.shape[0]
    share = (index - 0.5 - low)[:, None, None]
    rows = picture[low] * (1.0 - share) + picture[high] * share
    share = (index - 0.5 - low)[None, :, None]
    return rows[:, low] * (1.0 - share) + rows[:, high] * share


def stone_patch(picture, wide_metres, high_metres):
    tile = resized(picture, round(TILE_METRES * FINE)) * np.array(TINT)
    columns, rows = round(wide_metres * FINE), round(high_metres * FINE)
    again = np.tile(tile, (rows // tile.shape[0] + 1, columns // tile.shape[1] + 1, 1))
    return np.clip(again[:rows, :columns], 0.0, 1.0)


def sheet_of(picture, half=False, window=False, gate=False):
    sheet = G.Sheet()
    patch = stone_patch(picture, C.WIDE, C.HIGH)
    if gate:
        sheet.put("stone", patch[:, :patch.shape[1] // 2])
        sheet.put("pier", patch[:, :patch.shape[1] // 4])
    else:
        sheet.put("stone", patch[:, :patch.shape[1] // 2] if half else patch)
    sheet.put("stone-shade", R.shade(tuple(float(v) * 0.95 for v in patch.mean((0, 1)))))
    if gate:
        sheet.put("pier-shade", R.shade(tuple(float(v) * 0.95 for v in patch.mean((0, 1)))))
    if window:
        sheet.put("oak", R.wood((0.3, 0.22, 0.15), 128, 128, 30, 1))
        sheet.put("oak-shade", R.shade((0.3, 0.22, 0.15)))
        sheet.put("pane", R.shade((0.1, 0.12, 0.14), 64, 64))
        sheet.put("pane-shade", R.shade((0.1, 0.12, 0.14), 64, 32))
    return sheet


def rectangle(half, foot, head):
    return [(-half, foot), (half, foot), (half, head), (-half, head)]


def masonry(seat=None, hole=None, half=R.HALF, kind="stone"):
    solid = C.Solid(kind, wide=2 * half)
    R.strips(solid, R.FOOT, (), (0.94, 1.0, 1.0, 0.92, 0.95, 0.88), half=half)
    R.strips(solid, R.HEAD, (), (0.86, 1.0, 1.0, 1.0, 0.8, 0.8, 1.0, 1.0), half=half)
    solid.fill([(-half, R.FOOT[-1][0]), (half, R.FOOT[-1][0]), (half, R.HEAD[0][0]), (-half, R.HEAD[0][0])], lambda x, y: (x, y, FACE), [seat] if seat else [])
    R.ends(solid, [*R.FOOT, *R.HEAD], DEEP, half)
    R.back(solid, DEEP, hole, half)
    return solid


def wall(part):
    C.laid(part, masonry(), R.about(DEEP))


def wall_half(part):
    C.laid(part, masonry(half=R.QUARTER), R.about(DEEP))


def wall_window(part):
    seat = rectangle(WINDOW_HALF + REVEAL, WINDOW_SILL - REVEAL, WINDOW_HEAD + REVEAL)
    hole = rectangle(WINDOW_HALF, WINDOW_SILL, WINDOW_HEAD)
    wall = masonry(seat, hole)
    ring = lambda half, foot, head, z: [(x, y, z) for x, y in rectangle(half, foot, head)]
    wall.loops([ring(WINDOW_HALF + REVEAL, WINDOW_SILL - REVEAL, WINDOW_HEAD + REVEAL, FACE), ring(WINDOW_HALF + 0.02, WINDOW_SILL - 0.02, WINDOW_HEAD + 0.02, -0.04),
                ring(WINDOW_HALF, WINDOW_SILL, WINDOW_HEAD, -0.06), ring(WINDOW_HALF, WINDOW_SILL, WINDOW_HEAD, -DEEP)], (0.84, 0.95, 1.0, 0.8))
    sill = C.box((-WINDOW_HALF - 0.12, WINDOW_SILL - 0.1, -0.06), (WINDOW_HALF + 0.12, WINDOW_SILL + 0.01, 0.0))
    solids = [wall, sill]
    depth_low, depth_high = -0.34, -0.22
    solids += [C.box((-WINDOW_HALF, WINDOW_SILL, depth_low), (-WINDOW_HALF + FRAME, WINDOW_HEAD, depth_high), "oak"),
               C.box((WINDOW_HALF - FRAME, WINDOW_SILL, depth_low), (WINDOW_HALF, WINDOW_HEAD, depth_high), "oak"),
               C.box((-WINDOW_HALF + FRAME, WINDOW_SILL, depth_low), (WINDOW_HALF - FRAME, WINDOW_SILL + FRAME, depth_high), "oak"),
               C.box((-WINDOW_HALF + FRAME, WINDOW_HEAD - FRAME, depth_low), (WINDOW_HALF - FRAME, WINDOW_HEAD, depth_high), "oak"),
               C.box((-FRAME / 2, WINDOW_SILL + FRAME, depth_low), (FRAME / 2, WINDOW_HEAD - FRAME, depth_high), "oak"),
               C.box((-WINDOW_HALF + FRAME, (WINDOW_SILL + WINDOW_HEAD) / 2 - FRAME / 2, depth_low), (WINDOW_HALF - FRAME, (WINDOW_SILL + WINDOW_HEAD) / 2 + FRAME / 2, depth_high), "oak")]
    pane = C.Solid("pane")
    inner = (WINDOW_HALF - FRAME, WINDOW_SILL + FRAME, WINDOW_HEAD - FRAME)
    pane.loops([ring(inner[0], inner[1], inner[2], z) for z in (-0.3, -0.282)], (1.0, 1.0))
    for z in (-0.3, -0.282):
        pane.fill(rectangle(*inner), lambda x, y, z=z: (x, y, z), paint=lambda x, y: ("pane", x / 2 + 0.5, (y - 1.0) / 2.2))
    solids.append(pane)
    reach = WINDOW_HALF + REVEAL + 0.02
    for side in (-1, 1):
        low, high = sorted((side * reach, side * (reach + 0.5)))
        solids.append(C.box((low, WINDOW_SILL - REVEAL, -0.02), (high, WINDOW_HEAD + REVEAL, 0.05), "oak"))
    for solid in solids:
        C.laid(part, solid, R.about(DEEP))


def lintel():
    solid = C.Solid(wide=2 * GATE_HALF)
    R.strips(solid, R.HEAD, (), (0.86, 1.0, 1.0, 1.0, 0.8, 0.8, 1.0, 1.0), half=GATE_HALF)
    top = R.HEAD[0][0]
    solid.fill(rectangle(GATE_HALF, GATE_HEAD, top), lambda x, y: (x, y, FACE))
    solid.fill([(-GATE_HALF, FACE), (GATE_HALF, FACE), (GATE_HALF, -DEEP), (-GATE_HALF, -DEEP)], lambda x, z: (x, GATE_HEAD, z))
    ring = [(FACE, GATE_HEAD), *((z, y) for y, z in R.HEAD), (-DEEP, R.TOP), (-DEEP, GATE_HEAD)]
    for x in (-GATE_HALF, GATE_HALF):
        solid.fill(ring, lambda z, y, x=x: (x, y, z))
    solid.band([(0, (-GATE_HALF, R.TOP, 0.0)), (1, (GATE_HALF, R.TOP, 0.0))], [(0, (-GATE_HALF, R.TOP, -DEEP)), (1, (GATE_HALF, R.TOP, -DEEP))])
    solid.fill(rectangle(GATE_HALF, GATE_HEAD, R.TOP), lambda x, y: (x, y, -DEEP))
    return solid


def gate(part):
    about = R.about(DEEP)
    turn = lambda point: (about(point)[0], about(point)[1], about(point)[2] + DEEP / 2)
    for side in (-1, 1):
        C.laid(part, masonry(half=PIER_HALF, kind="pier"), lambda point, side=side: turn((point[0] + side * (GATE_HALF + PIER_HALF), point[1], point[2])))
    C.laid(part, lintel(), turn)


def corner(part):
    foot = C.box((-POST_HALF - 0.03, 0.0, -POST_DEPTH - 0.03), (POST_HALF + 0.03, PLINTH, POST_DEPTH + 0.03), tone=0.94)
    shaft = C.box((-POST_HALF, PLINTH, -POST_DEPTH), (POST_HALF, 4.05, POST_DEPTH))
    head = C.box((-POST_HALF - 0.03, 4.05, -POST_DEPTH - 0.03), (POST_HALF + 0.03, C.HIGH, POST_DEPTH + 0.03), tone=0.9)
    for solid in (foot, shaft, head):
        C.laid(part, solid)


BUILD = {"street-wall": (wall, {}), "street-wall-half": (wall_half, {"half": True}), "street-wall-window": (wall_window, {"window": True}), "street-corner": (corner, {}), "street-gate": (gate, {"gate": True})}


def modelled(name, sheet):
    part = G.Gate(name, sheet, False)
    BUILD[name][0](part)
    return part


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models the stone street walls of Tharbad in the house kit's stone (docs/current/house-parts.md) and writes one GLB each; never over an existing file")
    parser.add_argument("--out", required=True)
    parser.add_argument("--part", action="append", choices=PARTS)
    args = parser.parse_args(argv)
    if not os.path.isfile(ATLAS):
        raise SystemExit("tharbad_wall_parts: %s is missing, nothing written (tools/store.sh pull)" % ATLAS)
    picture = layer()
    names = args.part or list(PARTS)
    os.makedirs(args.out, exist_ok=True)
    for name in names:
        target = os.path.join(args.out, name + ".glb")
        if os.path.exists(target):
            raise SystemExit("tharbad_wall_parts: %s exists, nothing written over it" % target)
    with tempfile.TemporaryDirectory() as folder:
        made = {name: G.write(name, sheet_of(picture, **BUILD[name][1]), folder, folder, lambda sheet, name=name: modelled(name, sheet)) for name in names}
        for name in names:
            shutil.copyfile(os.path.join(folder, name + ".glb"), os.path.join(args.out, name + ".glb"))
            if name == "street-corner":
                S.share(os.path.join(args.out, name + ".glb"), "street-wall_stone.jpg")
    for name, part in made.items():
        print("tharbad_wall_parts: %s %d triangles" % (name, sum(len(face) - 2 for face in part.faces)))


if __name__ == "__main__":
    main()
