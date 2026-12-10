"""The land's byte codecs, named once (BAKE.20): what the bytes of classes.bin, cuts.bin and faces.bin mean. Every Python writer and
reader imports these names; the client's GDScript (src/shared/map/land_codecs.gd) and the terrain shader (src/runtime/world/shaders/land_codecs.gdshaderinc)
are generated from this file by tools/gen_land_codecs.py, and tests/test_land_codecs.py regenerates both and compares them.

classes.bin, RGBA8: blue is water (the sea and lakes WATER_SEA / WATER_LAKE, rivers WATER_RIVER, 0 on land), red forest, green marsh,
alpha roads. A reader's cut between water and land is a named level (READ_*) chosen against these.

cuts.bin, R8 a fine point: bit CUT_EAST a cut to the east, bit CUT_SOUTH a cut to the south; bits EAST_Q_SHIFT.. (3 bits) where along
the east edge the cut line crosses it, bits SOUTH_Q_SHIFT.. (3 bits) the same along the south edge, each (q + 0.5) / Q_STEPS of the edge.

faces.bin, RG8 two texels a cell: R the share of soft faces; G FAMILY_STEP * family + VARIANT_STEP * variant + FACE_BIAS, the family
a number of SOFT_ORDER_NAMES, plus FACE_ABRUPT where an abrupt face (bake/planes/abrupt_face.py: a hill's side to other land) lies in the texel:
the shader draws it rock from a lower slope than open land.

water_sheet.bin, deflated: `runs_count` runs of four int32 [row, first column, length, reach] over the fine grid (a reach above 0 a water
point, below 0 a dry point 8-adjacent to water of reach -r: the shore ring), then `points` float16, the water's sheet at each point in run
order (a shore point's: the lowest sheet of the water beside it). The bake decides it (bake/water/water_verdict.py); the client draws it.
"""
import numpy as np

# classes.bin blue
WATER_SEA = 255
WATER_LAKE = 255            # the sea and the lakes share the level (the sea mask, bake/land/sea.py, tells them apart)
WATER_RIVER = 200
WATER_SEA_READ = 230        # bake/land/sea.py: a texel at or above this is the sea's or a lake's water, never a river's
# a river's edge texel is graded by the share of its points that are water: the readers' cut (READ_RIVER) falls where the share is 0.25, as it
# always did, and a river's full blue from 0.75, so that the shader's blend across the edge follows the water's own shape, not the texel grid
RIVER_EDGE = (0.05, 0.25, 0.75)


def river_paint(share):
    """The blue of a river texel under `share` (0..1, number or array) of its points water: 0 under RIVER_EDGE[0], up to the reader's cut
    (127) at RIVER_EDGE[1], to WATER_RIVER at RIVER_EDGE[2]."""
    a, b, c = RIVER_EDGE
    share = np.asarray(share, dtype=np.float64)
    low = 127.0 * (share - a) / (b - a)
    return np.where(share < a, 0.0, np.where(share < b, low, np.where(share < c, 127.0 + (WATER_RIVER - 127.0) * (share - b) / (c - b), float(WATER_RIVER)))).round().astype(np.uint8)


# The readers' cuts, as fractions of a byte (blue / 255): each purposeful, each between the levels it parts.
READ_SEA = 0.86             # PathRules.SEA: water this blue is the sea (or a lake): a river (0.78) is under it
READ_SEA_FULL = 0.95        # the shader's smoothstep end of the sea
READ_RIVER = 0.5            # any water: a river is over it
READ_RIVER_FULL = 0.7       # the shader's smoothstep end of the river
READ_BOAT = 0.6             # PropSlots.WORLD_WATER: a boat's water
READ_BAND = 0.25            # ForestBand.WATER_CLASS: a wood's band stops at water this blue

# cuts.bin
CUT_EAST = 1
CUT_SOUTH = 2
EAST_Q_SHIFT = 2
SOUTH_Q_SHIFT = 5
Q_STEPS = 8
Q_MASK = 7
Q_MIDDLE = Q_STEPS // 2     # a crossing at the edge's middle
CUT_EDGES = ((CUT_EAST, EAST_Q_SHIFT), (CUT_SOUTH, SOUTH_Q_SHIFT))     # (the bit, its crossing's shift), the east edge's first

# faces.bin
SOFT_ORDER_NAMES = ("clay", "sandstone", "ice", "bank", "chalk")       # the family numbers 0..4
FAMILY_STEP = 32
VARIANT_STEP = 8
FACE_BIAS = 4
FACE_ABRUPT = 1                # G's bit 0: an abrupt face lies in the texel (under FACE_BIAS: family and variant read as before)

# the client's deck (ObjectBridges): a plank or slab deck this thick (units); the bake keeps the land DECK_THICKNESS + a margin under its top
# (water_verdict.DECK_CLEAR), so no land sits inside the slab
DECK_THICKNESS = 0.35
# how far a dock's or pier's deck top stands over its water (units): the planks' thickness and a margin, so the slab never lies in the water
# (bake/water/water_bake.py DOCK_OVER; FIX.481: at 0.3 every dock's planks dipped 0.05 into their water)
DECK_OVER_WATER = DECK_THICKNESS + 0.15

# water_sheet.bin
SHEET_RUN_INTS = 4
SHEET_RUN_BYTES = 4 * SHEET_RUN_INTS
SHEET_POINT_BYTES = 2


def q_shift(bit):
    """The shift of the crossing that belongs to the cut bit CUT_EAST or CUT_SOUTH."""
    return EAST_Q_SHIFT if bit == CUT_EAST else SOUTH_Q_SHIFT


def cut_crossing(b, shift):
    """Where along an edge a cut crosses it, 0..1: the crossing at `shift` of byte (or array) `b`, (q + 0.5) / Q_STEPS."""
    return (((b >> shift) & Q_MASK) + 0.5) / float(Q_STEPS)


def east_crossing(b):
    return cut_crossing(b, EAST_Q_SHIFT)


def south_crossing(b):
    return cut_crossing(b, SOUTH_Q_SHIFT)


def pack_cuts(east, south, east_q, south_q):
    """One cuts.bin byte (or array): the cut flags (truthy) and the two crossings' q."""
    return (np.asarray(east) != 0).astype(np.uint8) * CUT_EAST | (np.asarray(south) != 0).astype(np.uint8) * CUT_SOUTH \
        | (np.asarray(east_q).astype(np.uint8) << EAST_Q_SHIFT) | (np.asarray(south_q).astype(np.uint8) << SOUTH_Q_SHIFT)


def split_cuts(b):
    """(east cut, south cut, east q, south q) of a cuts.bin byte (or array)."""
    b = np.asarray(b)
    return (b & CUT_EAST) != 0, (b & CUT_SOUTH) != 0, (b >> EAST_Q_SHIFT) & Q_MASK, (b >> SOUTH_Q_SHIFT) & Q_MASK


def set_crossing(bits, shift, q):
    """`bits` (uint8 array, or selection of one) with the crossing at `shift` replaced by `q`."""
    return (bits & ~np.uint8(Q_MASK << shift)) | (np.asarray(q).astype(np.uint8) << shift)


def face_byte(family, variant, abrupt=False):
    """faces.bin's G for a family number, a variant and whether an abrupt face lies in the texel."""
    return FAMILY_STEP * family + VARIANT_STEP * variant + FACE_BIAS + FACE_ABRUPT * np.asarray(abrupt, np.int64)


# world.json's entries for the rasters above: structured, so that a reader checks a file against its entry (BakedFile) and a test
# can list who reads what. `readers`: "client" (a src/ file opens it), "preview" (a picture for people, not read by the client),
# "checks" (the bake's own checks).
def classes_spec():
    return {"format": "RGBA8", "codec": "deflate", "readers": ["client"], "channels": {"r": "forest", "g": "marsh", "b": "water", "a": "roads"},
            "water": {"sea": WATER_SEA, "lake": WATER_LAKE, "river": WATER_RIVER},
            "layout": "RGBA8, deflated: blue is water (the sea and lakes sea/lake, rivers river, of 255), red forest, green marsh, alpha roads"}


def ground_spec():
    return {"format": "RGB8", "codec": "deflate", "readers": ["preview"]}


def cuts_spec():
    return {"format": "R8", "codec": "deflate", "readers": ["client"],
            "bits": {"east": CUT_EAST, "south": CUT_SOUTH, "east_crossing_shift": EAST_Q_SHIFT, "south_crossing_shift": SOUTH_Q_SHIFT,
                     "crossing_steps": Q_STEPS},
            "layout": "R8 a fine point, deflated: bit 0 cut to the east, bit 1 cut to the south, bits 2-4 and 5-7 where along the east and south edge the cut crosses it"}


def faces_spec():
    return {"format": "RG8", "codec": "deflate", "readers": ["client"], "families": list(SOFT_ORDER_NAMES), "family_step": FAMILY_STEP,
            "variant_step": VARIANT_STEP, "bias": FACE_BIAS, "abrupt": FACE_ABRUPT}


def water_sheet_spec():
    return {"codec": "deflate", "readers": ["client", "checks"], "run_ints": SHEET_RUN_INTS, "point_bytes": SHEET_POINT_BYTES,
            "layout": "deflated: runs_count runs of 4 int32 [row, first column, length, reach] (reach < 0: a dry point beside the water of reach -r), "
                      "then points float16, the water's sheet at each point in run order"}


def _same_side(fx, fy, a, b, c):
    """Whether (fx, fy) lies on the side of the line a-b that c does (on the line: with c). a, b: arrays (x, y); c: a point."""
    dx = b[0] - a[0]; dy = b[1] - a[1]
    sf = dx * (fy - a[1]) - dy * (fx - a[0])
    sc = dx * (c[1] - a[1]) - dy * (c[0] - a[0])
    return sf * sc >= 0.0


def split_heights(tri, hs, b00, b10, b01, fx, fy):
    """GroundHeight.split_height() over arrays (--surface split): where a cut (cuts.bin) crosses a quad, a point stands at its side's
    group of corners, bilinear-weighted; `tri` where none does."""
    top = (b00 & CUT_EAST) != 0; bottom = (b01 & CUT_EAST) != 0; left = (b00 & CUT_SOUTH) != 0; right = (b10 & CUT_SOUTH) != 0
    anyc = top | bottom | left | right
    if not anyc.any():
        return tri
    g = [np.zeros(len(fx), dtype=np.int64), np.ones(len(fx), dtype=np.int64), np.full(len(fx), 2, dtype=np.int64), np.full(len(fx), 3, dtype=np.int64)]
    for _ in range(2):
        for open_, i, j in ((~top, 0, 1), (~bottom, 2, 3), (~left, 0, 2), (~right, 1, 3)):
            m = np.minimum(g[i], g[j]); g[i] = np.where(open_, m, g[i]); g[j] = np.where(open_, m, g[j])
    whole = (g[0] == g[1]) & (g[1] == g[2]) & (g[2] == g[3])
    ct = (east_crossing(b00), np.zeros(len(fx)))
    cb = (east_crossing(b01), np.ones(len(fx)))
    cl = (np.zeros(len(fx)), south_crossing(b00))
    cr = (np.ones(len(fx)), south_crossing(b10))
    region = np.full(len(fx), -1, dtype=np.int64)
    done = np.zeros(len(fx), dtype=bool)
    for cond, gi in ((top & left & _same_side(fx, fy, ct, cl, (0.0, 0.0)), 0), (top & right & _same_side(fx, fy, ct, cr, (1.0, 0.0)), 1),
                     (left & bottom & _same_side(fx, fy, cl, cb, (0.0, 1.0)), 2), (right & bottom & _same_side(fx, fy, cr, cb, (1.0, 1.0)), 3)):
        c = cond & ~done; region = np.where(c, g[gi], region); done |= c
    c = top & bottom & ~left & ~right & ~done
    region = np.where(c, np.where(_same_side(fx, fy, ct, cb, (0.0, 0.0)), g[0], g[1]), region); done |= c
    c = left & right & ~top & ~bottom & ~done
    region = np.where(c, np.where(_same_side(fx, fy, cl, cr, (0.0, 0.0)), g[0], g[2]), region); done |= c
    iso = [top & left, top & right, left & bottom, right & bottom]
    rest = ~done
    r2 = np.full(len(fx), -1, dtype=np.int64)
    for ci in range(4):
        r2 = np.where(~iso[ci], g[ci], r2)
    lowest = np.full(len(fx), np.inf); r3 = np.full(len(fx), -1, dtype=np.int64)
    for ci in range(4):
        lower = hs[ci] < lowest; r3 = np.where(lower, g[ci], r3); lowest = np.where(lower, hs[ci], lowest)
    r2 = np.where(r2 < 0, r3, r2)
    region = np.where(rest, r2, region)
    w = [(1 - fx) * (1 - fy), fx * (1 - fy), (1 - fx) * fy, fx * fy]
    total = np.zeros(len(fx)); acc = np.zeros(len(fx)); first = np.full(len(fx), np.nan)
    for ci in range(4):
        m = g[ci] == region
        total += np.where(m, w[ci], 0.0); acc += np.where(m, w[ci] * hs[ci], 0.0)
        first = np.where(m & np.isnan(first), hs[ci], first)
    split = np.where(total < 1e-6, first, acc / np.maximum(total, 1e-9))
    return np.where(anyc & ~whole, split, tri)


def encode_sheet(runs, heights):
    """water_sheet.bin's bytes before the deflate: the runs as little-endian int32, then the heights as little-endian float16."""
    return np.ascontiguousarray(runs.astype("<i4")).tobytes() + np.ascontiguousarray(heights.astype("<f2")).tobytes()


def decode_sheet(raw, run_count, point_count):
    """(runs int32 (n, 4), heights float16) from water_sheet.bin's inflated bytes."""
    cut = run_count * 16
    return np.frombuffer(raw[:cut], "<i4").reshape(-1, 4), np.frombuffer(raw[cut:cut + point_count * 2], "<f2")


def sheet_points(runs, heights, shape):
    """(reach int32, height float32) over a grid of `shape` from the file's arrays (reach 0 and NaN where the file holds no point)."""
    reach = np.zeros(shape, np.int32)
    height = np.full(shape, np.nan, np.float32)
    at = 0
    for row, first, length, r in runs:
        reach[row, first:first + length] = r
        height[row, first:first + length] = heights[at:at + length]
        at += length
    return reach, height
