"""A room's drawn relief floor at a local point (ReliefHeight.drawn_height over ReliefMaths, src/shared/map/height): the Python side
of the game's pure maths on the ground record's `rl` (relief) and `ed` (edge) rows, read by the bake where a rule asks the floor
under a spot, as bake/shared/land_samples.py is for the surfaced land. Vectors are Godot's float32, scalars its double."""
from __future__ import annotations

import math
import struct

from bake.shared import grid
from bake.shared.noise import cell_hash
from bake.shared.way_shape import fposmod

SIZE = float(grid.CELL_UNITS)
_PACK = struct.Struct("<f")
LEVEL_MIDDLE = 4.4
ABUTMENT_CODE = 4
STRAIGHT_CODE = 8
RAMP_CODE = 16
LINE_LEVEL = 0.875
RAMP_LEVEL = 0.375
RAMP_CHEEK = 0.125
RAMP_REACH = 5.0
WALL_REACH = 1.0
LAND_AT = 11
LIFT_AT = 12
LAND_BITS = 9
LAND_MASK = (1 << LAND_BITS) - 1
BANK_AT = LAND_BITS
BANK_MASK = (1 << 4) - 1
WAY_AT = BANK_AT + 4
WAY_MASK = (1 << 4) - 1
BUILT_AT = WAY_AT + 4
RECT_EPSILON = 0.001
RELIEF_FLAT = 4.4
RELIEF_FULL = 7.6
KNOLL_SHARE = 0.6
KNOLL_OFFSET = 4.5
KNOLL_RADIUS = (3.0, 6.5)
KNOLL_HEIGHT = (0.4000000059604645, 1.2000000476837158)
RELIEF_STEP = 1.0
WAY_LEVEL = 2.3
WAY_EASE = 5.4
WAY_WOBBLE = 0.45
WAY_START = 4.0
WAY_LAND_LINE = (0.8, 0.995)
WAY_SHARPNESS = 6.0
BANK_WHOLE = 3.5
BANK_GONE = 7.0
LAND_FADE = 2.0
EDGE_WANDER = 3.6
PLAY_RADIUS = 3.0
EASE_TAPER = 4.0
CLIFF_LEAST = 2.56
CLIFF_WANDER = 4.5
CLIFF_TOE = (1.5, 5.0)
NONE, MERGED, FACED = 0, 1, 2
WALL_STANDS_FROM = 0.1
WALL_OR_GATE, WALL = 1, 2
EASE_REACH = 12.0
EDGE_LATTICE = 5
EDGE_STEP = 4.0
EDGE_BITS = 2 + EDGE_LATTICE * EDGE_LATTICE
EDGE_MASK = EDGE_BITS + 1
EDGE_SIZE = EDGE_MASK + 1
GRID_REACH = 9
GRID_COUNT = 2 * GRID_REACH + 1
GRID_AT = 3
GRID_SIZE = GRID_AT + GRID_COUNT * GRID_COUNT


def r(value):
    value = float(value)
    if not math.isfinite(value):
        return value
    return _PACK.unpack(_PACK.pack(value))[0]


def smoothstep(a, b, s):
    if math.isclose(a, b, rel_tol=1e-5, abs_tol=1e-5):
        return (0.0 if s <= a else 1.0) if a <= b else (1.0 if s <= b else 0.0)
    t = min(max((s - a) / (b - a), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


def roundf(x):
    return math.copysign(math.floor(abs(x) + 0.5), x)


def lerp(a, b, w):
    return a + (b - a) * w


def v2(x, y):
    return r(x), r(y)


def length(p):
    return r(math.sqrt(r(r(p[0] * p[0]) + r(p[1] * p[1]))))


def eased(p):
    cell = (math.floor(p[0]), math.floor(p[1]))
    f = v2(p[0] - cell[0], p[1] - cell[1])
    return cell, tuple(r(r(c * c) * r(3.0 - r(2.0 * c))) for c in f)


def lattice(x, y):
    return fposmod(math.sin(x * 127.1 + y * 311.7) * 43758.5453, 1.0)


def relief_noise(p):
    (cx, cy), f = eased(p)
    a, b, c, d = lattice(cx, cy), lattice(cx + 1.0, cy), lattice(cx, cy + 1.0), lattice(cx + 1.0, cy + 1.0)
    return lerp(lerp(a, b, f[0]), lerp(c, d, f[0]), f[1])


def edge_noise(p):
    (cx, cy), f = eased(p)
    i, j = int(cx), int(cy)
    h = [float(cell_hash(i + dx, j + dy)) for dy in (0, 1) for dx in (0, 1)]
    return lerp(lerp(h[0], h[1], f[0]), lerp(h[2], h[3], f[0]), f[1])


def edge_reach(p):
    n = edge_noise(v2(p[0] * r(0.19), p[1] * r(0.19))) * 0.7 + edge_noise(v2(r(p[0] * r(0.71)) + 17.0, r(p[1] * r(0.71)) + 5.0)) * 0.3
    return EDGE_WANDER * smoothstep(0.18, 0.82, n)


def limited_slope(before, after):
    if before * after <= 0.0:
        return 0.0
    return 2.0 * before * after / (before + after)


def hermite(v0, v1, m0, m1, t):
    t2 = t * t
    t3 = t2 * t
    return v0 * (1.0 - 3.0 * t2 + 2.0 * t3) + v1 * (3.0 * t2 - 2.0 * t3) + m0 * (t - 2.0 * t2 + t3) + m1 * (t3 - t2)


def piece_height(start, end, middle, at_from, at_to, along):
    centre = (start + end) * 0.5
    half = max((end - start) * 0.5, 0.0001)
    t = abs(along - centre) / half
    outward = 1.0 if along >= centre else -1.0
    far = at_to if along >= centre else at_from
    return hermite(middle, far, limited_slope(middle - at_from, at_to - middle) * outward, far - middle, t)


def straight_height(start, end, middle, at_from, at_to, along):
    centre = (start + end) * 0.5
    t = abs(along - centre) / max((end - start) * 0.5, 0.0001)
    if t <= LINE_LEVEL:
        return middle
    return lerp(middle, at_to if along >= centre else at_from, min((t - LINE_LEVEL) / (1.0 - LINE_LEVEL), 1.0))


def shared_rise(heights):
    total = 0.0
    for height in heights:
        if height < 0.0:
            return 0.0
        total += height
    return total / len(heights)


def stretch_height(stretches, along):
    for stretch in stretches:
        if stretch[0] - RECT_EPSILON <= along <= stretch[1] + RECT_EPSILON:
            shape = straight_height if len(stretch) > 5 and stretch[5] >= STRAIGHT_CODE else piece_height
            return shape(stretch[0], stretch[1], stretch[2], stretch[3], stretch[4], along)
    return 0.0


def held_side(relief, base, side):
    k = base + 10
    while k + 5 < len(relief):
        if int(relief[k]) == side + ABUTMENT_CODE:
            return True
        k += 6
    return False


def side_row(relief, base, side, at):
    half = SIZE * 0.5
    plain = -1
    for k in range(base + 10, len(relief) - 5, 6):
        coded = int(relief[k])
        if coded % ABUTMENT_CODE != side or not relief[k + 1] - 0.001 <= at <= relief[k + 2] + 0.001:
            continue
        if plain >= 0:
            if coded >= RAMP_CODE:
                return k
        elif coded < ABUTMENT_CODE and relief[k + 1] <= -half and relief[k + 2] >= half:
            plain = k
        else:
            return k
    return plain


def side_lift(relief, base, side, along):
    half = SIZE * 0.5
    at = min(max(along, -half), half)
    k = side_row(relief, base, side, at)
    if k >= 0:
        coded = int(relief[k])
        if coded >= STRAIGHT_CODE:
            return straight_height(relief[k + 1], relief[k + 2], relief[k + 3], relief[k + 4], relief[k + 5], along)
        if coded >= ABUTMENT_CODE:
            t = min(max((at - relief[k + 1]) / max(relief[k + 2] - relief[k + 1], 0.0001), 0.0), 1.0)
            return lerp(relief[k + 4], relief[k + 5], smoothstep(0.0, 1.0, t))
        return piece_height(relief[k + 1], relief[k + 2], relief[k + 3], relief[k + 4], relief[k + 5], along)
    ends = ((5, 8), (5, 6), (6, 7), (8, 7))
    return piece_height(-half, half, relief[base + 1 + side], relief[base + ends[side][0]], relief[base + ends[side][1]], along)


def lift_at(relief, base, local, level_middle=False):
    if len(relief) < base + 9:
        return 0.0
    if level_middle:
        share_x = smoothstep(LEVEL_MIDDLE, SIZE * 0.5, abs(local[0]))
        share_z = smoothstep(LEVEL_MIDDLE, SIZE * 0.5, abs(local[1]))
        keep = 1.0 - (1.0 - share_x * share_x * share_x) * (1.0 - share_z * share_z * share_z)
        return relief[base] + (lift_at(relief, base, local) - relief[base]) * keep
    east, south = local[0] >= 0.0, local[1] >= 0.0
    tx, ty = abs(local[0]) / (SIZE * 0.5), abs(local[1]) / (SIZE * 0.5)
    centre = relief[base]
    across_x = relief[base + (3 if east else 1)]
    opposite_x = relief[base + (1 if east else 3)]
    across_z = relief[base + (4 if south else 2)]
    opposite_z = relief[base + (2 if south else 4)]
    corner = relief[base + ((7 if south else 6) if east else (8 if south else 5))]
    corner_along_x = relief[base + ((6 if south else 7) if east else (5 if south else 8))]
    corner_along_z = relief[base + ((8 if south else 5) if east else (7 if south else 6))]
    middle_x = limited_slope(centre - opposite_x, across_x - centre)
    middle_z = limited_slope(centre - opposite_z, across_z - centre)
    if len(relief) > base + 10:
        held = any(held_side(relief, base, side) for side in range(4))
        start = LEVEL_MIDDLE / (SIZE * 0.5) if held else 0.0
        u, v = smoothstep(start, 1.0, tx), smoothstep(start, 1.0, ty)
        if held:
            u, v = u * u, v * v
        line_x = hermite(centre, across_x, middle_x, across_x - centre, tx)
        line_z = hermite(centre, across_z, middle_z, across_z - centre, ty)
        along_x = side_lift(relief, base, 2 if east else 0, local[1])
        along_z = side_lift(relief, base, 3 if south else 1, local[0])
        return (1.0 - u) * line_z + u * along_x + (1.0 - v) * line_x + v * along_z \
            - (centre * (1.0 - u) * (1.0 - v) + across_x * u * (1.0 - v) + across_z * (1.0 - u) * v + corner * u * v)
    ax = (1.0 - 3.0 * tx * tx + 2.0 * tx * tx * tx, 3.0 * tx * tx - 2.0 * tx * tx * tx)
    bx = (tx - 2.0 * tx * tx + tx * tx * tx, tx * tx * tx - tx * tx)
    az = (1.0 - 3.0 * ty * ty + 2.0 * ty * ty * ty, 3.0 * ty * ty - 2.0 * ty * ty * ty)
    bz = (ty - 2.0 * ty * ty + ty * ty * ty, ty * ty * ty - ty * ty)
    points = ((centre, middle_x, middle_z),
              (across_x, across_x - centre, limited_slope(across_x - corner_along_x, corner - across_x)),
              (across_z, limited_slope(across_z - corner_along_z, corner - across_z), across_z - centre),
              (corner, corner - across_z, corner - across_x))
    total = 0.0
    for k in range(4):
        i, j = k % 2, k // 2
        p = points[k]
        total += p[0] * ax[i] * az[j] + p[1] * bx[i] * az[j] + p[2] * ax[i] * bz[j]
    return total


def built_floor(relief):
    return len(relief) > LAND_AT and (int(relief[LAND_AT]) >> BUILT_AT) & 1 == 1


def side_rise(relief, side):
    half = int(SIZE * 0.5)
    return max([0.0] + [side_lift(relief, LIFT_AT, side, float(along)) for along in range(-half, half + 1)])


def ramped(relief, side):
    return any(int(relief[k]) >= RAMP_CODE and int(relief[k]) % ABUTMENT_CODE == side for k in range(LIFT_AT + 10, len(relief) - 5, 6))


def level_sides(relief, sides):
    half = SIZE * 0.5
    rows_at = LIFT_AT + 10
    ends = ((5, 8), (5, 6), (6, 7), (8, 7))
    levelled = list(relief[:rows_at])
    for side in sides:
        levelled += [STRAIGHT_CODE + side, -half, half, 0.0, 0.0, 0.0]
    levelled += relief[rows_at:]
    for side in range(4):
        if side not in sides:
            levelled += [side, -half, half, relief[LIFT_AT + 1 + side], relief[LIFT_AT + ends[side][0]], relief[LIFT_AT + ends[side][1]]]
    for side in sides:
        levelled[LIFT_AT + 1 + side] = 0.0
        for corner in ends[side]:
            levelled[LIFT_AT + corner] = 0.0
    return levelled


def wall_holds(relief, side, cover):
    if cover is None:
        return False
    rise = side_rise(relief, side)
    reach, covered = cover[0] / 100.0, cover[1]
    return rise > WALL_STANDS_FROM and reach >= rise - WALL_STANDS_FROM and covered >= (WALL_OR_GATE if ramped(relief, side) else WALL)


def level_on_walls(relief, covers):
    if len(relief) < LIFT_AT + 10 or not built_floor(relief):
        return relief
    held = [side for side, cover in enumerate(covers) if wall_holds(relief, side, cover)]
    return level_sides(relief, held) if held else relief


def ramp_height(relief, k, local):
    side, middle = int(relief[k]) % ABUTMENT_CODE, relief[k + 3]
    toward = (-local[0], -local[1], local[0], local[1])[side]
    along = local[1] if side % 2 == 0 else local[0]
    reach = min(max(math.ceil(2.0 * middle - 0.001), WALL_REACH), RAMP_REACH)
    rise = min(max(1.0 - (SIZE * 0.5 - toward) / reach, 0.0), 1.0)
    t = abs(along - (relief[k + 1] + relief[k + 2]) * 0.5) / max((relief[k + 2] - relief[k + 1]) * 0.5, 0.0001)
    return middle * rise * min(max((RAMP_LEVEL + RAMP_CHEEK - t) / RAMP_CHEEK, 0.0), 1.0)


def built_lift(relief, base, local):
    east, south = local[0] >= 0.0, local[1] >= 0.0
    u = min(max(1.0 - (SIZE * 0.5 - abs(local[0])) / WALL_REACH, 0.0), 1.0)
    v = min(max(1.0 - (SIZE * 0.5 - abs(local[1])) / WALL_REACH, 0.0), 1.0)
    corner = relief[base + ((7 if south else 6) if east else (8 if south else 5))]
    lift = u * side_lift(relief, base, 2 if east else 0, local[1]) + v * side_lift(relief, base, 3 if south else 1, local[0]) - u * v * corner
    k = base + 10
    while k + 5 < len(relief):
        if int(relief[k]) >= RAMP_CODE:
            lift = max(lift, ramp_height(relief, k, local))
        k += 6
    return lift


def way_bits(relief):
    return (int(relief[LAND_AT]) >> WAY_AT) & WAY_MASK if len(relief) > LAND_AT else 0


def way_share(relief, local, side, ways):
    toward = (-local[0], -local[1], local[0], local[1])[side]
    if toward < 0.0:
        return 0.0
    off = abs(local[1] if side % 2 == 0 else local[0])
    if off >= WAY_EASE + WAY_WOBBLE:
        return 0.0
    world = v2(relief[0] + local[0], relief[1] + local[1])
    wobble = (relief_noise(v2(r(world[0] * r(0.23)) + 41.0, r(world[1] * r(0.23)) + 13.0)) - 0.5) * 2.0 * WAY_WOBBLE
    held = 1.0 if ways & (1 << ((side + 2) % 4)) else smoothstep(0.0, WAY_START, toward)
    return (1.0 - smoothstep(WAY_LEVEL + wobble, WAY_EASE + wobble, off)) * held


def way_cover(relief, local):
    ways = way_bits(relief)
    if ways == 0:
        return 0.0
    return max([way_share(relief, local, side, ways) for side in range(4) if ways & (1 << side)] + [0.0])


def bank_half(side_height):
    return min(max(abs(side_height) * 2.0, 1.5), 3.0)


def bank_profile(side_height, from_side, half=-1.0):
    reach = half if half > 0.0 else bank_half(side_height)
    if from_side < 0.0:
        return 2.0 * side_height - bank_profile(side_height, -from_side, reach)
    s = min(max(1.0 - from_side / reach, 0.0), 1.0)
    return side_height * s * s * (1.5 - 0.5 * s)


def bank_lift(relief, local, banks):
    total = 0.0
    for side in range(4):
        if not banks & (1 << side):
            continue
        toward = (-local[0], -local[1], local[0], local[1])[side]
        if toward <= 0.0:
            continue
        along = local[1] if side % 2 == 0 else local[0]
        weight = 1.0 - smoothstep(BANK_WHOLE, BANK_GONE, abs(along))
        if weight <= 0.0:
            continue
        side_height = relief[LIFT_AT + 1 + side] - relief[LIFT_AT]
        map_along = along + (relief[1] if side % 2 == 0 else relief[0])
        half = bank_half(side_height) * (0.8 + 0.4 * relief_noise(v2(map_along * 0.31, 7.3)))
        t = toward / (SIZE * 0.5)
        total += weight * (bank_profile(side_height, SIZE * 0.5 - toward, half) - side_height * (2.0 * t * t - t * t * t))
    return total


def lift_lie(relief, local):
    lift = lift_at(relief, LIFT_AT, local, relief[2] < 0.0)
    banks = (int(relief[LAND_AT]) >> BANK_AT) & BANK_MASK
    if banks == 0 or relief[2] < 0.0:
        return lift
    return lift + bank_lift(relief, local, banks)


def lift_height(relief, local):
    if len(relief) < LIFT_AT + 9:
        return 0.0
    if built_floor(relief):
        return built_lift(relief, LIFT_AT, local)
    lift = lift_lie(relief, local)
    ways = way_bits(relief)
    if ways == 0 or relief[2] < 0.0:
        return lift
    most = weights = bed = 0.0
    for side in range(4):
        if not ways & (1 << side):
            continue
        share = way_share(relief, local, side, ways)
        if share <= 0.0:
            continue
        weight = math.pow(share, WAY_SHARPNESS)
        most = max(most, share)
        weights += weight
        bed += weight * lift_lie(relief, (local[0], 0.0) if side % 2 == 0 else (0.0, local[1]))
    if weights <= 0.0:
        return lift
    return lerp(lift, bed / weights, most)


def _outside(local, k):
    middle = ((k % 3 - 1) * SIZE, -(k // 3 - 1) * SIZE)
    return length(tuple(r(max(abs(r(local[i] - middle[i])) - SIZE * 0.5, 0.0)) for i in range(2)))


def land_fade(relief, local, world):
    bits = int(relief[LAND_AT]) & LAND_MASK if len(relief) > LAND_AT else 0
    if bits == 0:
        return 1.0
    to_land = min([_outside(local, k) for k in range(LAND_BITS) if bits & (1 << k)] + [math.inf])
    if to_land >= EDGE_WANDER + RELIEF_STEP + LAND_FADE:
        return 1.0
    return smoothstep(RELIEF_STEP, RELIEF_STEP + LAND_FADE, to_land - edge_reach(world))


def knolls(world):
    best = 0.0
    base = v2(math.floor((world[0] + SIZE * 0.5) / SIZE), math.floor((world[1] + SIZE * 0.5) / SIZE))
    for dy in range(2):
        for dx in range(2):
            corner = v2(r((base[0] + dx) * SIZE) - SIZE * 0.5, r((base[1] + dy) * SIZE) - SIZE * 0.5)
            for k in range(2):
                seed = v2(corner[0] / SIZE + 131.0 * k, corner[1] / SIZE - 71.0 * k)
                if lattice(seed[0] + 17.0, seed[1] - 5.0) > (KNOLL_SHARE if k == 0 else KNOLL_SHARE * 0.45):
                    continue
                angle = lattice(seed[0], seed[1] + 41.0) * math.tau
                spread = r(math.sqrt(lattice(seed[0] - 23.0, seed[1])))
                turn = v2(math.cos(angle), math.sin(angle))
                site = v2(corner[0] + r(r(turn[0] * KNOLL_OFFSET) * spread), corner[1] + r(r(turn[1] * KNOLL_OFFSET) * spread))
                middle = v2(roundf(site[0] / SIZE) * SIZE, roundf(site[1] / SIZE) * SIZE)
                room_space = length((r(site[0] - middle[0]), r(site[1] - middle[1]))) - RELIEF_FLAT - 0.6
                radius = min(lerp(KNOLL_RADIUS[0], KNOLL_RADIUS[1], lattice(seed[0] + 3.0, seed[1] + 7.0)), room_space)
                if radius < 2.2:
                    continue
                gap = (r(world[0] - site[0]), r(world[1] - site[1]))
                t = min(max(1.0 - r(r(gap[0] * gap[0]) + r(gap[1] * gap[1])) / (radius * radius), 0.0), 1.0)
                best = max(best, t * t * lerp(KNOLL_HEIGHT[0], KNOLL_HEIGHT[1], lattice(seed[0] - 9.0, seed[1] + 13.0)))
    return best


def hill_height(relief, local):
    if len(relief) < 11 or relief[2] < 0.0:
        return 0.0
    world = v2(relief[0] + local[0], relief[1] + local[1])
    mask = smoothstep(RELIEF_FLAT + relief_noise(v2(world[0] * r(0.19), world[1] * r(0.19))) * 0.6, RELIEF_FULL, length(local))
    if mask <= 0.0:
        return 0.0
    u = smoothstep(0.0, 1.0, abs(local[0]) / 8.0)
    v = smoothstep(0.0, 1.0, abs(local[1]) / 8.0)
    across = relief[5] if local[0] >= 0.0 else relief[3]
    along = relief[6] if local[1] >= 0.0 else relief[4]
    corner = (relief[9] if local[1] >= 0.0 else relief[8]) if local[0] >= 0.0 else (relief[10] if local[1] >= 0.0 else relief[7])
    rise = relief[2] * (1.0 - u) * (1.0 - v) + across * u * (1.0 - v) + along * (1.0 - u) * v + corner * u * v
    if rise <= 0.0:
        return 0.0
    swell = relief_noise(v2(world[0] * r(0.043), world[1] * r(0.043))) * 0.6 + relief_noise(v2(world[0] * r(0.11), world[1] * r(0.11))) * 0.28 \
        + relief_noise(v2(world[0] * r(0.29), world[1] * r(0.29))) * 0.12
    shape = 0.05 + smoothstep(0.3, 0.72, swell) * 0.15 + knolls(world)
    return rise * mask * shape * land_fade(relief, local, world) * (1.0 - way_cover(relief, local))


def relief_height(relief, local):
    if len(relief) < 11:
        return 0.0
    return hill_height(relief, local) + lift_height(relief, local)


def grid_height(edge, local):
    p = v2(local[0] / RELIEF_STEP + GRID_REACH, local[1] / RELIEF_STEP + GRID_REACH)
    corner = (math.floor(p[0]), math.floor(p[1]))
    f = v2(p[0] - corner[0], p[1] - corner[1])
    x0 = min(max(int(corner[0]), 0), GRID_COUNT - 1)
    z0 = min(max(int(corner[1]), 0), GRID_COUNT - 1)
    x1, z1 = min(x0 + 1, GRID_COUNT - 1), min(z0 + 1, GRID_COUNT - 1)
    top = lerp(edge[GRID_AT + z0 * GRID_COUNT + x0], edge[GRID_AT + z0 * GRID_COUNT + x1], f[0])
    bottom = lerp(edge[GRID_AT + z1 * GRID_COUNT + x0], edge[GRID_AT + z1 * GRID_COUNT + x1], f[0])
    return lerp(top, bottom, f[1])


def ease_weight(edge, local):
    bits = int(edge[EDGE_BITS])
    to_land = min([_outside(local, k) for k in range(9) if bits & (1 << k)] + [math.inf])
    if to_land == math.inf:
        return 0.0
    world = v2(edge[0] + local[0], edge[1] + local[1])
    past = to_land - edge_reach(world)
    weight = 1.0
    if past > 0.0:
        room = max(length(local) - PLAY_RADIUS, 0.0)
        weight = 0.0 if room <= 0.0 else 1.0 - smoothstep(0.0, 1.0, past / (past + room))
        weight *= 1.0 - smoothstep(EASE_REACH - 4.0, EASE_REACH, past)
    mask = int(edge[EDGE_MASK])
    if mask != 0 and weight > 0.0:
        for k in range(9):
            if mask & (1 << k):
                weight *= smoothstep(0.0, EASE_TAPER, _outside(local, k))
    return weight


def edge_target(edge, local):
    fx = min(max((local[0] + 8.0) / EDGE_STEP, 0.0), EDGE_LATTICE - 1)
    fy = min(max((local[1] + 8.0) / EDGE_STEP, 0.0), EDGE_LATTICE - 1)
    i0, j0 = min(math.floor(fx), EDGE_LATTICE - 2), min(math.floor(fy), EDGE_LATTICE - 2)
    tx, ty = fx - i0, fy - j0

    def at(i, j):
        return edge[2 + j * EDGE_LATTICE + i]
    return lerp(lerp(at(i0, j0), at(i0 + 1, j0), tx), lerp(at(i0, j0 + 1), at(i0 + 1, j0 + 1), tx), ty)


def ground_height(relief, edge, local):
    if len(edge) == GRID_SIZE:
        return grid_height(edge, local)
    own = relief_height(relief, local)
    if len(edge) < EDGE_SIZE:
        return own
    cover = way_cover(relief, local)
    weight = ease_weight(edge, local)
    weight *= 1.0 - cover * (1.0 - smoothstep(WAY_LAND_LINE[0], WAY_LAND_LINE[1], weight))
    if weight <= 0.0:
        return own
    return lerp(own, edge_target(edge, local), weight)


def drawn_height(relief, edge, at):
    at = v2(*at)
    x0 = -8.0 + math.floor((at[0] + 8.0) / RELIEF_STEP) * RELIEF_STEP
    z0 = -8.0 + math.floor((at[1] + 8.0) / RELIEF_STEP) * RELIEF_STEP
    fx, fz = (at[0] - x0) / RELIEF_STEP, (at[1] - z0) / RELIEF_STEP
    a = ground_height(relief, edge, v2(x0, z0))
    c = ground_height(relief, edge, v2(x0 + RELIEF_STEP, z0 + RELIEF_STEP))
    if fx >= fz:
        b = ground_height(relief, edge, v2(x0 + RELIEF_STEP, z0))
        return a + fx * (b - a) + fz * (c - b)
    d = ground_height(relief, edge, v2(x0, z0 + RELIEF_STEP))
    return a + fz * (d - a) + fx * (c - d)
