import argparse
import os
import shutil
import sys
import tempfile
from functools import partial
from itertools import pairwise

import bpy
import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import closed_solids as C  # noqa: E402
import dwarven_gates as G  # noqa: E402
import rivendell_parts as R  # noqa: E402

LAYER_SIZE = 1024
ATLAS = os.path.join(G.ROOT, "assets", "house_materials", "house_albedo_height.webp")
PLASTER, WOOD, BOARDS = (0, 0), (0, 1), (0, 2)
LIME, OAK, LEAF, PAINT, PLANK = (0.835, 0.785, 0.69), (0.345, 0.262, 0.19), (0.43, 0.32, 0.215), (0.3, 0.375, 0.29), (0.56, 0.44, 0.31)
FINE = 160
PLASTER_METRES, WOOD_METRES, BOARD_METRES = 3.0, 1.4, 1.6
PLASTER_MARKS, WOOD_MARKS, BOARD_MARKS = 0.4, 0.8, 0.7
STRIP = 0.7
DEEP, FACE = R.DEEP, -0.05
HALF, TOP = R.HALF, C.HIGH
POST, BRACE, PLATE, SILL, RAIL = 0.20, 0.16, 0.22, 0.2, 0.18
CHAMFER = 0.014
CLEAR = 0.005
BREAST = 1.0
PROUD, RAIL_PROUD, BRACE_PROUD = 0.0, -0.008, -0.018
PLANK_WIDE, PLANK_PROUD = 0.24, FACE + 0.018
WINDOW_HALF, WINDOW_SILL, WINDOW_HEAD, CASING = 0.55, 1.15, 2.35, 0.12
GATE_HALF, GATE_HEAD, THICK, GATE_END = 1.0, 2.7, 0.64, 2.1
PIER, CORNER_TOP = 0.64, C.HIGH + 0.012
LEAF_WIDE, LEAF_HIGH, LEAF_THICK = 0.98, 2.66, 0.07
LEAF_PLANKS, GROOVE, GROOVE_DARK = 5, 0.007, 0.58


def layer(place):
    image = bpy.data.images.get(os.path.basename(ATLAS)) or bpy.data.images.load(ATLAS)
    wide, high = image.size
    pixels = np.empty(wide * high * 4, np.float32)
    image.pixels.foreach_get(pixels)
    rows = pixels.reshape(high, wide, 4)[::-1]
    top, left = place[0] * LAYER_SIZE, place[1] * LAYER_SIZE
    return rows[top:top + LAYER_SIZE, left:left + LAYER_SIZE, :3].copy()


def scaled(picture, side):
    index = (np.arange(side) + 0.5) / side * picture.shape[0]
    low = np.floor(index - 0.5).astype(int).clip(0, picture.shape[0] - 1)
    high = (low + 1) % picture.shape[0]
    share = index - 0.5 - low
    rows = picture[low] * (1.0 - share[:, None, None]) + picture[high] * share[:, None, None]
    return rows[:, low] * (1.0 - share[None, :, None]) + rows[:, high] * share[None, :, None]


def patch(picture, metres, colour, marks, wide, high):
    tile = scaled(picture, round(metres * FINE))
    light = tile.mean(2, keepdims=True) / tile.mean()
    tile = np.array(colour) * (1.0 + (light - 1.0) * marks)
    columns, rows = round(wide * FINE), round(high * FINE)
    again = np.tile(tile, (rows // tile.shape[0] + 1, columns // tile.shape[1] + 1, 1))
    return np.clip(again[:rows, :columns], 0.0, 1.0)


def grooved(board, planks, wide, high):
    """Planks side by side cut from one board picture, the grooves between them painted: a cut groove is thinner than a pixel and flickers."""
    columns = round(wide * FINE)
    across = (np.arange(columns) + 0.5) / columns * planks
    plank = across.astype(int)
    start = (plank * 0.137 % 1.0 * (board.shape[1] - columns / planks)).astype(int)
    picture = board[:round(high * FINE), start + ((across - plank) * columns / planks).astype(int)]
    joint = np.round(across).clip(1, planks - 1)
    away = np.abs(across - joint) / planks * wide
    return picture * (1.0 - GROOVE_DARK * np.exp(-((away / GROOVE) ** 2)))[None, :, None]


def sheet_of(scans, wide=C.WIDE, plaster=True, window=False, leaf=False, planked=False):
    sheet = G.Sheet()
    if planked:
        for kind in ("plaster", "plaster-shade"):
            sheet.put(kind, np.full((64, 64, 3), np.array(PLANK) * 0.62))
        sheet.put("plank", patch(scans["boards"], BOARD_METRES, PLANK, BOARD_MARKS, STRIP, C.HIGH))
    elif plaster:
        sheet.put("plaster", patch(scans["plaster"], PLASTER_METRES, LIME, PLASTER_MARKS, wide, C.HIGH))
        sheet.put("plaster-shade", R.shade(tuple(v * 0.96 for v in LIME)))
    sheet.put("oak", patch(scans["wood"], WOOD_METRES, OAK, WOOD_MARKS, STRIP, C.HIGH))
    if window or leaf:
        sheet.put("board", patch(scans["boards"], BOARD_METRES, PAINT if window else LEAF, BOARD_MARKS, STRIP, C.HIGH))
    if window:
        sheet.put("pane", R.shade((0.1, 0.12, 0.14), 64, 64))
    if leaf:
        sheet.put("planks", grooved(patch(scans["boards"], BOARD_METRES, LEAF, BOARD_MARKS, STRIP, C.HIGH), LEAF_PLANKS, LEAF_WIDE, C.HIGH))
        sheet.put("iron", R.shade((0.13, 0.125, 0.12), 64, 64))
    return sheet


def beam(start, end, wide, low, high, seed=0, kind="oak", chamfer=CHAMFER, both=False):
    a, b = np.array(start, float), np.array(end, float)
    along = b - a
    long = float(np.hypot(*along))
    along /= long
    across = np.array([-along[1], along[0]])
    room = max(wide, high - low)
    span = max(STRIP, room)
    shift = (seed * 0.137) % 1.0 * (1.0 - room / span)
    solid = C.Solid(kind)

    def ring(z, less):
        half = wide / 2 - less
        return [(less, -half, z), (long - less, -half, z), (long - less, half, z), (less, half, z)]

    def put(spot):
        s, t, z = spot
        x, y = a + along * s + across * t
        return float(x), float(y), z

    def skin(spots, edge):
        return [(kind, shift + ((t + wide / 2) if not edge else (z - low)) / span, min(1.0, max(0.0, s / C.HIGH))) for s, t, z in spots]

    def quad(p, q, r, s, edge):
        for made in ((p, q, r), (p, r, s)):
            solid.face([put(v) for v in made], coords=skin(made, edge))

    rings = ([ring(low, chamfer), ring(low + chamfer, 0.0)] if both else [ring(low, 0.0)]) + [ring(high - chamfer, 0.0), ring(high, chamfer)]
    for lower, upper in pairwise(rings):
        for i in range(4):
            quad(lower[i], lower[(i + 1) % 4], upper[(i + 1) % 4], upper[i], True)
    quad(*rings[0], False)
    quad(*rings[-1], False)
    return solid


def upright(x, wide, foot, head, low, high, seed=0, **more):
    return beam((x, foot), (x, head), wide, low, high, seed, **more)


def lying(left, right, y, wide, low, high, seed=0, **more):
    return beam((left, y), (right, y), wide, low, high, seed, **more)


def under_oak(place):
    return lambda point: place((point[0], point[1] * (1.0 - CLEAR / TOP), point[2]))


def set_in(part, solids, place):
    for solid in solids:
        C.laid(part, solid, under_oak(place) if solid.kind == "plaster" else place)


def rectangle(half, foot, head):
    return [(-half, foot), (half, foot), (half, head), (-half, head)]


def plaster(half=HALF, hole=None):
    solid = C.Solid("plaster", wide=2 * half)
    profile = ((0.0, FACE), (TOP, FACE))
    solid.fill(rectangle(half, 0.0, TOP), lambda x, y: (x, y, FACE), [hole] if hole else [])
    R.ends(solid, profile, DEEP, half)
    R.back(solid, DEEP, hole, half)
    if hole:
        solid.loops([[(x, y, z) for x, y in hole] for z in (FACE, -DEEP)], (1.0, 1.0))
    return solid


def frame(posts, half=HALF, low=FACE - 0.03, breasts=(), seed=0):
    foot, head = SILL, TOP - PLATE
    out = [lying(-half, half, SILL / 2, SILL, low, PROUD, seed), lying(-half, half, TOP - PLATE / 2, PLATE, low, PROUD, seed + 1)]
    for side in (-1, 1):
        out.append(upright(side * (half - POST / 4), POST / 2, foot, head, low, PROUD, seed + 2, chamfer=0.006))
    out += [upright(x, POST, foot, head, low, PROUD, seed + 3 + i) for i, x in enumerate(posts)]
    out += [lying(left, right, BREAST, RAIL, low, RAIL_PROUD, seed + 5 + i) for i, (left, right) in enumerate(breasts)]
    return out


def head_brace(x, side, low=FACE - 0.03, seed=0):
    head = TOP - PLATE
    return beam((x, head - 1.0), (x + side * 0.98, head + 0.02), BRACE, low, BRACE_PROUD, seed)


def planks(left, right, foot, head, seed=0, face=1, low=FACE - 0.01, high=PLANK_PROUD):
    count = max(1, round((right - left) / PLANK_WIDE))
    step = (right - left) / count
    near, far = sorted((face * low, face * high))
    return [upright(left + step * (i + 0.5), step, foot, head, near, far, seed + i, kind="plank", chamfer=0.007, both=face < 0) for i in range(count)]


def panels(spans, seed=0):
    return [plank for i, (left, right) in enumerate(spans) for plank in planks(left, right, SILL - 0.01, TOP - PLATE + 0.01, seed + 20 * i)]


def wall(part, planked=False):
    inside = POST / 2
    solids = [plaster(), *frame((0.0,), breasts=((-HALF + inside, -inside), (inside, HALF - inside)))]
    if planked:
        solids += panels(((-HALF, 0.0), (0.0, HALF)))
    else:
        solids += [head_brace(0.0, side, seed=8 + side) for side in (-1, 1)]
    set_in(part, solids, R.about(DEEP))


def wall_half(part, planked=False):
    half = R.QUARTER
    solids = [plaster(half), *frame((), half, breasts=((-half + POST / 2, half - POST / 2),))]
    set_in(part, solids + (panels(((-half, half),)) if planked else []), R.about(DEEP))


def wall_window(part, planked=False):
    low = FACE - 0.03
    post = WINDOW_HALF + CASING + POST / 2
    hole = rectangle(WINDOW_HALF + CLEAR, WINDOW_SILL - CLEAR, WINDOW_HEAD + 2 * CLEAR)
    solids = [plaster(hole=hole), *frame((-post, post), breasts=((-HALF + POST / 2, -post - POST / 2), (post + POST / 2, HALF - POST / 2)))]
    reach = post - POST / 2
    solids += [lying(-reach, reach, WINDOW_SILL - RAIL / 2, RAIL, low, 0.03, 11), lying(-reach, reach, WINDOW_HEAD + RAIL / 2, RAIL, low, RAIL_PROUD, 12)]
    solids += [upright(side * (WINDOW_HALF + CASING / 2), CASING, WINDOW_SILL, WINDOW_HEAD, low, RAIL_PROUD, 13 + side) for side in (-1, 1)]
    bars = -0.3, -0.24
    solids += [upright(side * (WINDOW_HALF - 0.03), 0.06, WINDOW_SILL, WINDOW_HEAD, *bars, 15 + side) for side in (-1, 1)]
    solids += [lying(-WINDOW_HALF + 0.06, WINDOW_HALF - 0.06, y, 0.06, *bars, 17) for y in (WINDOW_SILL + 0.03, WINDOW_HEAD - 0.03)]
    solids += [upright(0.0, 0.05, WINDOW_SILL + 0.06, WINDOW_HEAD - 0.06, *bars, 18), lying(-WINDOW_HALF + 0.06, WINDOW_HALF - 0.06, 1.85, 0.04, -0.295, -0.245, 19, chamfer=0.006)]
    if planked:
        solids += panels(((-HALF, -post), (post, HALF)))
        solids += planks(-reach, reach, SILL - 0.01, WINDOW_SILL - RAIL + 0.01, 40) + planks(-reach, reach, WINDOW_HEAD + RAIL - 0.01, TOP - PLATE + 0.01, 50)
    solids.append(pane())
    for side in (-1, 1):
        solids += shutter(side)
    set_in(part, solids, R.about(DEEP))


def pane():
    solid = C.Solid("pane")
    ring = rectangle(WINDOW_HALF - 0.05, WINDOW_SILL + 0.05, WINDOW_HEAD - 0.05)
    paint = lambda x, y: ("pane", x / 2 + 0.5, 0.9)
    flat = [[(x, y, z) for x, y in ring] for z in (-0.275, -0.265)]
    for i in range(4):
        corners = flat[0][i], flat[0][(i + 1) % 4], flat[1][(i + 1) % 4], flat[1][i]
        for made in (corners[:3], (corners[0], corners[2], corners[3])):
            solid.face(made, coords=[paint(x, y) for x, y, _ in made])
    for z in (-0.275, -0.265):
        solid.fill(ring, lambda x, y, z=z: (x, y, z), paint=paint)
    return solid


def shutter(side):
    near, wide, foot, head = WINDOW_HALF + CASING + 0.02, WINDOW_HALF, WINDOW_SILL - 0.02, WINDOW_HEAD + 0.02
    planks = 3
    step = wide / planks
    out = [upright(side * (near + step * (i + 0.5)), step, foot, head, 0.004, 0.032, i, kind="board", chamfer=0.006) for i in range(planks)]
    ends = sorted((side * (near + 0.02), side * (near + wide - 0.02)))
    return out + [lying(*ends, y, 0.09, 0.03, 0.052, 3, kind="board", chamfer=0.006) for y in (foot + 0.2, head - 0.2)]


def corner(part, planked=False):
    body = C.box((-PIER, 0.0, -PIER), (PIER, CORNER_TOP - 0.005, PIER), "plaster")
    C.laid(part, body)
    edge = PIER + 0.05
    if planked:
        for face in (-1, 1):
            for turned in (False, True):
                for plank in planks(-PIER, PIER, SILL - 0.01, CORNER_TOP - PLATE + 0.01, 10, face, PIER - 0.02, PIER + 0.02):
                    C.laid(part, plank, (lambda point: (point[2], point[1], -point[0])) if turned else (lambda point: point))
    for i, (x, z) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1))):
        low, high = sorted((z * edge, z * (edge - POST)))
        C.laid(part, upright(x * (edge - POST / 2), POST, SILL, CORNER_TOP - PLATE, low, high, i, both=True))
    for i, (y, wide) in enumerate(((SILL / 2, SILL), (CORNER_TOP - PLATE / 2, PLATE))):
        for turn in range(2):
            for side in (-1, 1):
                low, high = sorted((side * edge, side * (edge - POST)))
                reach = edge if turn == 0 else edge - POST
                solid = lying(-reach, reach, y, wide, low, high, 4 + i + turn, both=True)
                C.laid(part, solid, (lambda point: (point[2], point[1], -point[0])) if turn else (lambda point: point))


def gate(part, planked=False):
    lining = GATE_HALF + POST / 2
    end = GATE_END - CLEAR
    outline = [(-end, 0.0), (-lining, 0.0), (-lining, GATE_HEAD + PLATE / 2), (lining, GATE_HEAD + PLATE / 2), (lining, 0.0), (end, 0.0), (end, TOP), (-end, TOP)]
    body = C.Solid("plaster", wide=2 * GATE_END)
    skin = THICK - 0.05
    body.loops([[(x, y, z) for x, y in outline] for z in (-skin, skin)], (1.0, 1.0))
    for z in (-skin, skin):
        body.fill(outline, lambda x, y, z=z: (x, y, z))
    solids = [body]
    solids += [upright(side * lining, POST, 0.0, GATE_HEAD + 0.01, -THICK, THICK, 3 + side, both=True) for side in (-1, 1)]
    solids.append(lying(-lining - POST / 2, lining + POST / 2, GATE_HEAD + PLATE / 2, PLATE, -THICK, THICK, 6, both=True))
    outer = lining + POST / 2
    for face in (-1, 1):
        low, high = sorted((face * THICK, face * (skin - 0.03)))
        rail = sorted((face * (THICK - 0.008), face * (skin - 0.03)))
        solids.append(lying(-GATE_END, GATE_END, TOP - PLATE / 2, PLATE, low, high, 7, both=True))
        for side in (-1, 1):
            ends = sorted((side * outer, side * GATE_END))
            solids += [lying(*ends, SILL / 2, SILL, low, high, 8, both=True), lying(*ends, BREAST, RAIL, *rail, 9, both=True),
                       upright(side * HALF, POST, SILL, TOP - PLATE, low, high, 10, both=True),
                       upright(side * lining, POST, GATE_HEAD + PLATE, TOP - PLATE, low, high, 11, both=True)]
    if planked:
        for face in (-1, 1):
            for left, right in ((-GATE_END, -lining), (lining, GATE_END)):
                solids += planks(left, right, SILL - 0.01, TOP - PLATE + 0.01, 60, face, skin - 0.01, skin + 0.018)
            solids += planks(-lining, lining, GATE_HEAD + PLATE - 0.01, TOP - PLATE + 0.01, 70, face, skin - 0.01, skin + 0.018)
    set_in(part, solids, lambda point: point)


def door_leaf(part):
    half = LEAF_THICK / 2
    solids = [upright(0.0, LEAF_WIDE, 0.0, LEAF_HIGH, -half + 0.012, half - 0.012, kind="planks", chamfer=0.007, both=True)]
    for face in (-1, 1):
        low, high = sorted((face * half, face * (half - 0.03)))
        solids += [lying(-LEAF_WIDE / 2 + 0.03, LEAF_WIDE / 2 - 0.03, y, 0.16, low, high, 5 + i, chamfer=0.008, both=True) for i, y in enumerate((0.32, 1.35, 2.34))]
        plate = sorted((face * (half + 0.008), face * (half - 0.01)))
        solids += [lying(-LEAF_WIDE / 2 + 0.03, LEAF_WIDE / 2 - 0.03, y, 0.045, *plate, 0, kind="iron", chamfer=0.003, both=True) for y in (0.32, 2.34)]
    for solid in solids:
        C.laid(part, solid)


PLASTERED = {"wall": (wall, {}), "wall-half": (wall_half, {"wide": C.WIDE / 2}), "wall-window": (wall_window, {"window": True}), "corner": (corner, {}), "gate": (gate, {})}
BUILD = {**PLASTERED, **{"board-" + name: (partial(make, planked=True), {**sheet, "planked": True}) for name, (make, sheet) in PLASTERED.items()},
         "door-leaf": (door_leaf, {"plaster": False, "leaf": True})}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models Bree's inside walls, lime plaster or planks in an oak frame, in the scans of the house kit (docs/current/house-parts.md) and writes one GLB each; never over an existing file")
    parser.add_argument("--out", required=True)
    parser.add_argument("--part", action="append", choices=tuple(BUILD))
    args = parser.parse_args(argv)
    if not os.path.isfile(ATLAS):
        raise SystemExit("bree_wall_parts: %s is missing, nothing written (tools/store.sh pull)" % ATLAS)
    names = args.part or list(BUILD)
    os.makedirs(args.out, exist_ok=True)
    for name in names:
        if os.path.exists(os.path.join(args.out, name + ".glb")):
            raise SystemExit("bree_wall_parts: %s exists, nothing written over it" % os.path.join(args.out, name + ".glb"))
    scans = {"plaster": layer(PLASTER), "wood": layer(WOOD), "boards": layer(BOARDS)}
    with tempfile.TemporaryDirectory() as folder:
        made = {name: G.write(name, sheet_of(scans, **BUILD[name][1]), folder, folder, partial(G.modelled, BUILD, name)) for name in names}
        for name in names:
            shutil.copyfile(os.path.join(folder, name + ".glb"), os.path.join(args.out, name + ".glb"))
    for name, part in made.items():
        print("bree_wall_parts: %s %d triangles" % (name, sum(len(face) - 2 for face in part.faces)))


if __name__ == "__main__":
    main()
