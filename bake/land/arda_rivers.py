"""The far rivers: ME-GIS' Rivers layer drawn in the warped frame, straight onto the box's texel grid (FEAT.197 step 4).

One rule, no list of places beyond bake.json `rivers` (the mapped big rivers, by the start of their NAME):
- the lines' points are carried from Arda's metres into MMapper cells (invert(): the warp's inverse, found on the warp grid), and each line
  is drawn there as a continuous anti-aliased polyline (coverage(): drawn 4 times finer, averaged), never resampled from the 4000 px picture;
- the width comes from the river's size, not from the shapefile's TYPE: the mapped rivers are wide (NAMED_TEXELS); the others grow with
  the streams that join them (order_segments(): Strahler's order, found from the lines' geometry: a line whose mouth touches a vertex of
  another joins it), thin and never under MIN_TEXELS, so that coverage never breaks;
- the coverage is the ground's river colour (blended by it) and, graded into the classes' water blue (grade_class(): from COVER_CLASS up a river's 150-200), the same class
  the hand courses are painted as, so the bed is carved and the sheet made as for a hand course of that width.
The hand courses' coverage (hand_coverage()) uses the same drawing, for their ground colour's smooth edge."""
from __future__ import annotations

import math

import numpy as np
from PIL import Image, ImageDraw

from bake.shared.common import log
from bake.shared.shapefile import layer

SUPER = 4                # texels are drawn this many times finer and averaged
MIN_TEXELS = 1.4         # no river is drawn thinner: a line this wide keeps its coverage connected at any angle
NAMED_TEXELS = 2.4       # the mapped rivers (bake.json `rivers`)
STREAM_TEXELS = (1.4, 0.3, 2.2)   # a river of order 1, the growth with each order, the widest a stream grows
COVER_CLASS = 0.42       # coverage from which the class blue is a river's (>= 150, where carve_rivers() takes it: land_codecs.river_paint())
NEAR_ROOMS = 2.5         # cells from a mapped room's cell within which no far river is drawn (the rooms own the land there)
FULL_ROOMS = 4.0         # cells from a room's cell from which a far river is drawn whole
TOUCH_M = 300.0          # metres within which a line's end touches another line's vertex


# --- the width: Strahler's order from the lines' geometry ---------------------------------------

def _hash(lines, cell):
    table = {}
    for k, points in enumerate(lines):
        for n, (x, y) in enumerate(points):
            table.setdefault((int(x // cell), int(y // cell)), []).append((k, n, float(x), float(y)))
    return table


def _touching(table, cell, k, x, y):
    found = []
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for k2, n, x2, y2 in table.get((int(x // cell) + dx, int(y // cell) + dy), ()):
                if k2 != k and math.hypot(x - x2, y - y2) <= TOUCH_M:
                    found.append((k2, n))
    return found


def orient(lines):
    """The lines with each one's mouth last: a line that touches another only at its first point flows the other way. Returns the new list."""
    cell = TOUCH_M * 1.5
    table = _hash(lines, cell)
    out = []
    for k, points in enumerate(lines):
        first, last = bool(_touching(table, cell, k, *points[0])), bool(_touching(table, cell, k, *points[-1]))
        out.append(points[::-1] if first and not last else points)
    return out


def order_segments(lines):
    """Strahler's order of every stretch of the (oriented, orient()) lines: [(line, from vertex, to vertex, order)]. A stretch runs between two
    joins; a line's first stretch is order 1; at a join the stretch below takes the highest order of what comes in, one more when two of the
    highest meet. A line that closes a loop of joins counts as order 1 there."""
    cell = TOUCH_M * 1.5
    table = _hash(lines, cell)
    joins = [dict() for _ in lines]        # line -> {vertex: [tributary lines]}
    for k, points in enumerate(lines):
        for k2, n in _touching(table, cell, k, *points[-1]):
            joins[k2].setdefault(n, []).append(k)
    done, visiting = {}, set()

    def stretches(k):
        if k in done:
            return done[k]
        if k in visiting:
            return [(0, len(lines[k]) - 1, 1)]
        visiting.add(k)
        current, start, found = 1, 0, []
        for n in sorted(joins[k]):
            incoming = [current] + [stretches(t)[-1][2] for t in joins[k][n]]
            top = max(incoming)
            found.append((start, n, current))
            current, start = (top + 1 if incoming.count(top) >= 2 else top), n
        found.append((start, len(lines[k]) - 1, current))
        visiting.discard(k)
        done[k] = found
        return found

    return [(k, a, b, order) for k in range(len(lines)) for a, b, order in stretches(k) if b > a]


def texels_of(order, named):
    """A river's width in texels: the mapped rivers NAMED_TEXELS, the rest growing with their order up to a stream's widest."""
    if named:
        return NAMED_TEXELS
    base, step, widest = STREAM_TEXELS
    return min(widest, base + step * (order - 1))


# --- the warp's inverse -------------------------------------------------------------------------

def invert(grid, east_km, north_km):
    """(x, y) in cells, NaN where the iteration does not reach the point (solve()'s residual over 0.02 km)."""
    x, y, residual = solve(grid, east_km, north_km)
    bad = ~(residual <= 0.02)
    x[bad], y[bad] = np.nan, np.nan
    return x, y


def solve(grid, east_km, north_km):
    """(x, y, residual km) in cells, arrays, of the points (east_km, north_km) of Arda: Newton's method on the WarpGrid's bilinear map, started
    from the nearest of a coarse subset of its nodes."""
    nodes = np.asarray(grid.grid, dtype=np.float64)            # (ny, nx, 2) of (east km, north km)
    ny, nx = nodes.shape[:2]
    step = float(grid.STEP)
    east_km, north_km = np.asarray(east_km, dtype=np.float64), np.asarray(north_km, dtype=np.float64)
    coarse = nodes[::4, ::4].reshape(-1, 2)
    cj, ci = np.divmod(np.arange(len(coarse)), nodes[::4, ::4].shape[1])
    fx, fy = np.empty(len(east_km)), np.empty(len(east_km))
    for lo in range(0, len(east_km), 4000):
        part = slice(lo, lo + 4000)
        d = (east_km[part, None] - coarse[None, :, 0]) ** 2 + (north_km[part, None] - coarse[None, :, 1]) ** 2
        best = d.argmin(axis=1)
        fx[part], fy[part] = ci[best] * 4.0, cj[best] * 4.0
    for _ in range(12):
        i = np.clip(np.floor(fx).astype(int), 0, nx - 2)
        j = np.clip(np.floor(fy).astype(int), 0, ny - 2)
        tx, ty = fx - i, fy - j
        a, b, c, d = nodes[j, i], nodes[j, i + 1], nodes[j + 1, i], nodes[j + 1, i + 1]
        value = (a * ((1 - tx) * (1 - ty))[:, None] + b * (tx * (1 - ty))[:, None] + c * ((1 - tx) * ty)[:, None] + d * (tx * ty)[:, None])
        dtx = (b - a) * (1 - ty)[:, None] + (d - c) * ty[:, None]
        dty = (c - a) * (1 - tx)[:, None] + (d - b) * tx[:, None]
        rx, ry = east_km - value[:, 0], north_km - value[:, 1]
        det = dtx[:, 0] * dty[:, 1] - dtx[:, 1] * dty[:, 0]
        det = np.where(np.abs(det) < 1e-12, np.nan, det)
        fx += (rx * dty[:, 1] - ry * dty[:, 0]) / det
        fy += (ry * dtx[:, 0] - rx * dtx[:, 1]) / det
        fx, fy = np.clip(fx, -2.0, nx + 1.0), np.clip(fy, -2.0, ny + 1.0)
    i = np.clip(np.floor(fx).astype(int), 0, nx - 2)
    j = np.clip(np.floor(fy).astype(int), 0, ny - 2)
    tx, ty = fx - i, fy - j
    a, b, c, d = nodes[j, i], nodes[j, i + 1], nodes[j + 1, i], nodes[j + 1, i + 1]
    value = (a * ((1 - tx) * (1 - ty))[:, None] + b * (tx * (1 - ty))[:, None] + c * ((1 - tx) * ty)[:, None] + d * (tx * ty)[:, None])
    residual = np.hypot(east_km - value[:, 0], north_km - value[:, 1])
    return grid.x0 + fx * step, grid.y0 + fy * step, residual


# --- the drawing --------------------------------------------------------------------------------

def coverage(lines, widths, box, per_room, margin_texels=4):
    """The share (0..1, float32, rows x columns of the box's texels at `per_room` to a cell, north up) each texel is covered by the polylines
    `lines` (arrays of (x, y) in cells) `widths` texels wide: drawn SUPER times finer, joints round, then averaged. A polyline is cut where a
    point is NaN, and points further than `margin_texels` beyond the box are not drawn."""
    width = (box["east"] - box["west"] + 1) * per_room
    height = (box["north"] - box["south"] + 1) * per_room
    canvas = Image.new("L", (width * SUPER, height * SUPER), 0)
    draw = ImageDraw.Draw(canvas)
    for points, texels in zip(lines, widths):
        pts = np.asarray(points, dtype=np.float64)
        px = (pts[:, 0] - (box["west"] - 0.5)) * per_room
        py = ((box["north"] + 0.5) - pts[:, 1]) * per_room
        inside = np.isfinite(px) & np.isfinite(py) & (px > -margin_texels) & (px < width + margin_texels) & (py > -margin_texels) & (py < height + margin_texels)
        run = []
        for k in range(len(px) + 1):
            if k < len(px) and inside[k]:
                run.append((float(px[k]) * SUPER - 0.5, float(py[k]) * SUPER - 0.5))
                continue
            if len(run) >= 2:
                draw.line(_thinned(run), fill=255, width=max(1, int(round(texels * SUPER))), joint="curve")
            elif len(run) == 1:
                r = texels * SUPER / 2.0
                draw.ellipse([run[0][0] - r, run[0][1] - r, run[0][0] + r, run[0][1] + r], fill=255)
            run = []
    small = canvas.reduce(SUPER)
    return np.asarray(small, dtype=np.float32) / 255.0


def _thinned(run, least=0.5 * SUPER):
    """The points of a run with none closer than `least` super-pixels to the one kept before it (the last is always kept)."""
    out = [run[0]]
    for p in run[1:-1]:
        if math.hypot(p[0] - out[-1][0], p[1] - out[-1][1]) >= least:
            out.append(p)
    out.append(run[-1])
    return out


def paint_river(ground, cover, colour_hex):
    """`ground` (RGB) with the river colour blended in by `cover` (0..1, its texels)."""
    colour = np.array([int(colour_hex[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float32)
    pixels = np.asarray(ground, dtype=np.float32)
    share = cover[..., None]
    return Image.fromarray((pixels * (1 - share) + colour * share + 0.5).astype(np.uint8), "RGB").copy()


def room_distance(cells, box, per_room, reach=FULL_ROOMS):
    """Cells from each texel's middle to the nearest room cell (`cells`: (x, y) of any level), float32 rows x columns of the box's texels, exact up
    to `reach` and `reach` + 1 beyond it."""
    cols, rows = box["east"] - box["west"] + 1, box["north"] - box["south"] + 1
    held = np.zeros((rows, cols), dtype=bool)
    for x, y in cells:
        if box["west"] <= x <= box["east"] and box["south"] <= y <= box["north"]:
            held[box["north"] - y, x - box["west"]] = True
    r = int(math.ceil(reach))
    big = np.pad(held.repeat(per_room, 0).repeat(per_room, 1), r * per_room)
    height, width = rows * per_room, cols * per_room
    frac = ((np.arange(per_room) + 0.5) / per_room - 0.5)
    fy = np.tile(frac, rows)[:, None]
    fx = np.tile(frac, cols)[None, :]
    best = np.full((height, width), reach + 1.0, dtype=np.float32)
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            top, left = (r + dy) * per_room, (r + dx) * per_room
            here = big[top:top + height, left:left + width]
            if here.any():
                distance = np.hypot(dx - fx, dy - fy).astype(np.float32)
                np.minimum(best, np.where(here, distance, np.float32(reach + 1.0)), out=best)
    return best


def room_ramp(distance):
    """0 within NEAR_ROOMS of a room's cell, 1 from FULL_ROOMS on, smooth between (smoothstep)."""
    t = np.clip((distance - NEAR_ROOMS) / (FULL_ROOMS - NEAR_ROOMS), 0.0, 1.0)
    return (t * t * (3.0 - 2.0 * t)).astype(np.float32)


def grade_class(water, cover):
    """The classes' water mask (PIL "L") with a river's blue laid in by `cover` (0..1 over its texels) the way planes_faces paints a river
    texel by its water share (land_codecs.river_paint()): graded at the edge so the shader's blend follows the line, not the texel grid;
    the sea's and lakes' blue stay."""
    from bake.shared import land_codecs
    # (.copy(): a PIL image made from an array is read-only, and carve_coast() and the land stage paint into the masks)
    return Image.fromarray(np.maximum(np.asarray(water, dtype=np.uint8), land_codecs.river_paint(cover)), "L").copy()


def paint_hand(ground, water, courses, box, per_room, colour):
    """(ground, water) with the hand courses' coverage in the ground's river colour and in the classes' blue (grade_class())."""
    cover = hand_coverage(courses, box, per_room)
    return paint_river(ground, cover, colour), grade_class(water, cover)


def hand_coverage(courses, box, per_room):
    """The coverage of the hand's river courses (read_hand_rivers(): "points" in cells, "width" in cells)."""
    return coverage([c["points"] for c in courses], [c["width"] * per_room for c in courses], box, per_room)


def far_rivers(grid, gis_root, recipe, box, per_room):
    """The coverage (float32) of ME-GIS' Rivers on the box's texels, and a report. `grid` is the WarpGrid of the cache's warp."""
    words = [w for w in recipe["rivers"].values() if isinstance(w, str)]
    parts = []
    for row, shape in layer(gis_root, "Rivers"):
        name = row.get("NAME") or ""
        for part in shape:
            if len(part) >= 2:
                parts.append((name, np.asarray(part, dtype=np.float64)))
    lines = orient([p for _, p in parts])
    named = [any(name.startswith(w) for w in words) for name, _ in parts]
    sizes = [len(p) for p in lines]
    flat = np.concatenate(lines)
    x, y = invert(grid, flat[:, 0] / 1000.0, flat[:, 1] / 1000.0)
    cells = np.stack([x, y], axis=1)
    at = np.cumsum([0] + sizes)
    drawn, widths, orders = [], [], {}
    for k, a, b, order in order_segments(lines):
        drawn.append(cells[at[k] + a:at[k] + b + 1])
        widths.append(texels_of(order, named[k]))
        orders[order] = orders.get(order, 0) + 1
    report = {"lines": len(lines), "stretches": len(drawn), "orders": dict(sorted(orders.items())), "named": int(sum(named)),
              "points_lost": int(np.isnan(x).sum())}
    log("  the far rivers: %s" % report)
    return coverage(drawn, widths, box, per_room), report


## The far rivers' own blue (classes.bin's channel, texel for texel), kept beside the world's files for the planes stage: its tiles paint the
## blue anew from their water's labels, and a far river has none, so they painted it out round every mapped room's tile (FIX.372: the Lune
## stood 23 cells off the Lhun's course RV.12, every far river 5-11 cells off the courses that end on its line).
FAR_FILE = "far_rivers.bin"


def far_blue(water):
    """The classes' blue (a PIL "L" or an array) of the far rivers alone: the river's graded values (under the lakes' and the sea's 240), 0
    elsewhere. Read off the warp cache's mask, before the rooms' and the hand courses' water are painted into it (world_bake.land_stage())."""
    blue = np.asarray(water, dtype=np.uint8)
    return np.where(blue < 240, blue, 0).astype(np.uint8)


def far_kept(folder, shape):
    """far_blue() as the land stage kept it in `folder` (FAR_FILE, deflated), uint8 of `shape`; zeros where there is none."""
    from bake.shared import world_io
    world = world_io.as_folder(folder)
    if not world.exists(FAR_FILE):
        return np.zeros(shape, np.uint8)
    try:
        return world_io.read_raster(world, {"file": FAR_FILE, "width": shape[1], "height": shape[0]}, np.uint8)
    except ValueError:                  # (a raster of another size: an older folder)
        return np.zeros(shape, np.uint8)
