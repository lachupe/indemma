"""What lies under a bridge's deck (FIX.271; the user, 2026-10-25, at 15265 Bridge in the Pass: "if there is a bridge, it has to be over
something. Description strongly suggests a canyon below", and at A Bridge over the Tributary 875: "the river actually does connect under
the bridge"). The rule: a bridge spans water where rooms of water lie beside its deck (water_bake.water_links() runs the river on under it,
BRIDGE_GAP off its sides), else a cut where its words name one (a gorge body under the deck, bake/surface/canyon_gorge.py: a gorge, a crevice, a gully, a dip), the
cut kept by the planes stage (planes_region: the gorge a soft area, the deck no dam over it).

The check, on the final grid (bake/tools/verify.py): under the middle of every such deck there is water (water.bin) or land at least
CLEAR_LEAST under the deck. The bridges neither rule covers (a causeway over the flats, a rope bridge between flets: no water beside, no
word of a cut) are listed apart, for the hand."""
from __future__ import annotations

import numpy as np

from bake.shared.common import COMPASS
from bake.shared.grid import east_cells, north_cells

CLEAR_LEAST = 1.0
MIDDLE = 0.5
CUT_POINTS = 2
F_ROUND = 1e-4
BESIDE_GAP = 0.5


NO_READING = {
    "11603": "The North-South Road: a causeway over the low muddy land, no water or cut in the words, the land under it the flats",
    "21924": "On a Rope Bridge: ropes between two flets in the mallorn branches, the ground far below the trees",
    "119249": "Natural Bridge to Nowhere: a rock jutting out of the mountainside into nothing, no far bank",
}


from bake.water.water_verdict import DECK_CLEAR, DECK_END, _ramp  # noqa: E402
ABOVE_MOST = 1.0


def _cell_points(plate, box, per_cell, shape):
    """The fine grid's points (rows j0..j1, columns i0..i1, half open) whose middles lie in the plate's rect (_rect())."""
    w, s, ww, hh = _rect(plate)
    i0 = int(np.ceil((w - box["west"] + 0.5) * per_cell - 0.5))
    i1 = int(np.floor((w + ww - box["west"] + 0.5) * per_cell - 0.5)) + 1
    j0 = int(np.ceil((box["north"] + 0.5 - (s + hh)) * per_cell - 0.5))
    j1 = int(np.floor((box["north"] + 0.5 - s) * per_cell - 0.5)) + 1
    return max(j0, 0), min(j1, shape[0]), max(i0, 0), min(i1, shape[1])


def _under_top(top):
    """top - DECK_CLEAR as a float16 never over it (the grid is float16: at 256 units its step is a quarter)."""
    want = float(top) - DECK_CLEAR
    v = np.float16(want)
    while float(v) > want:
        v = np.nextafter(v, np.float16(-np.inf))
    return v


def _f16_under(values):
    """The float16 values never over `values` (array)."""
    v = np.asarray(values, np.float64).astype(np.float16)
    over = v.astype(np.float64) > values
    return np.where(over, np.nextafter(v, np.float16(-np.inf)), v)


def _envelope(shape, top, per_cell):
    """The highest the land of a deck's cell may stand, per point: DECK_CLEAR under the top, but up to WALK_CLEAR under it on the cell's rim
    (the walked ends: water_verdict._ramp() over DECK_END units from the rim in, hidden by the abutment, never a step; never the top itself,
    FIX.525)."""
    rows, cols = np.indices(shape)
    rim = np.minimum(np.minimum(rows, shape[0] - 1 - rows), np.minimum(cols, shape[1] - 1 - cols)) * (16.0 / per_cell)
    low = float(_under_top(top))
    return np.maximum(_ramp(top, rim, top - low), low)


def clear_under_decks(fine, wet, box, plates, per_cell=8, doors=()):
    """Lets the dry land of every bridge's cell (`plates`, surface.json's, kind "bridge") down to DECK_CLEAR under its deck's top where it
    stands nearer it, or over it by ABOVE_MOST at most; `fine` (float16, rows north to south) is changed in place, `wet` (bool, the same
    shape, or None) points are the water's and kept; then the deck's ends rest on its banks (rest_ends()), away from `doors` (world.json's
    doors list: x, y in cells). Returns {bridge: points changed}."""
    out = {}
    for bid, b in sorted(plates.items(), key=lambda kv: int(kv[0])):
        if b.get("kind") != "bridge":
            continue
        j0, j1, i0, i1 = _cell_points(b, box, per_cell, fine.shape)
        if j0 >= j1 or i0 >= i1:
            continue
        top = float(b["f"])
        low = _under_top(top)
        sub = fine[j0:j1, i0:i1]
        h = sub.astype(np.float64)
        cap = _envelope(h.shape, top, per_cell)
        near = (h > cap + 1e-6) & (h <= top + ABOVE_MOST)
        if wet is not None:
            near &= ~wet[j0:j1, i0:i1]
        if near.any():
            sub[near] = _f16_under(cap)[near]
            out[bid] = int(near.sum())
        rested = rest_ends(fine, wet, j0, j1, i0, i1, top, low, per_cell, box, doors, b.get("along"))
        if rested:
            out[bid] = out.get(bid, 0) + rested
    return out


def wet_under_decks(fine, final, box, plates, levels, per_cell=8, held=None, sheet_of=None, pieces=None):
    """The rule "a carved bed point is wet, or not carved", for the land let down under a deck (FIX.345: clear_under_decks() lowers the dry
    land of a deck's cell to DECK_CLEAR under its top, and a deck standing less than DECK_CLEAR over the river leaves that under the water's
    level: 110702 under 110559 had dry bed points at -0.48 in a river at 0.0, the walked surface averaging 0.12 off). In each bridge's cell
    that holds water, the dry points under the level of the cell's main reach (`levels`, indexed by reach label) become that reach's water, their
    bed at least SHEET_BED under it. `fine` (float16) and `final` (reach labels, rows north to south) are changed in place; returns {bridge: points
    made wet}.

    The new water has no bank yet (the bank rule ran before the decks): the dry land within its reach lower than its sheet made R1/R2 faults
    (q of 2026-11-03: 13 points at bridges 238 and 902). Given `held` (bool, the points the bank rule leaves: plates, cores, decks, doors) and
    `sheet_of` (final -> the sheet grid, water_verdict.sheet_grid()), the bank rule's settle() raises that land to the new sheet as it does for
    every water: the decks, which are `held`, stay as they are."""
    from bake.shared.common import f16_down
    from bake.water.water_verdict import SHEET_BED, step_of
    out = {}
    for bid, b in sorted(plates.items(), key=lambda kv: int(kv[0])):
        if b.get("kind") != "bridge":
            continue
        j0, j1, i0, i1 = _cell_points(b, box, per_cell, fine.shape)
        if j0 >= j1 or i0 >= i1:
            continue
        lab = final[j0:j1, i0:i1]
        if not (lab > 0).any():
            continue
        reach = int(np.bincount(lab[lab > 0]).argmax())
        if not 0 < reach < len(levels) or not np.isfinite(levels[reach]):
            continue
        level = np.float32(levels[reach])
        sub = fine[j0:j1, i0:i1]
        under = (lab == 0) & (sub.astype(np.float32) < level - step_of(level))
        if under.any():
            lab[under] = reach
            sub[under] = np.minimum(sub[under], f16_down(np.float32(level - SHEET_BED)))
            out[bid] = int(under.sum())
    if out and held is not None and sheet_of is not None:
        from bake.water import banks
        banks.settle(fine, final, sheet_of(final), held, pieces=pieces)
    return out


DECK_REST = 4.0
END_MEET = 1.0
REST_SIDES = {"x": ("west", "east"), "y": ("north", "south")}


def rest_ends(fine, wet, j0, j1, i0, i1, top, low, per_cell, box=None, doors=(), along=None):
    """rest_ends() of one deck's cell (rows j0..j1, columns i0..i1 of `fine`, changed in place), `along` its plate's ("x", "y" or None);
    returns the points raised."""
    rows, columns = fine.shape
    reach = max(int(round(DECK_REST * per_cell / 16.0)), 1)
    raised = 0
    h, w = j1 - j0, i1 - i0
    quarter_h, quarter_w = h // 4, w // 4
    ends = REST_SIDES.get(along, ("west", "east", "north", "south"))
    near_door = np.zeros((h, w), bool)
    if box is not None and doors:
        from bake.edges.door_sites import threshold
        xs = east_cells(box, np.arange(i0, i1), per_cell)
        ys = north_cells(box, np.arange(j0, j1), per_cell)
        for d in doors:
            near_door |= threshold(d, xs, ys)[0] > 0.0
    def dist(shape, axis, reverse):
        k = np.arange(shape[axis], dtype=np.float64)
        k = k[::-1] if reverse else k
        return np.broadcast_to(k[:, None] if axis == 0 else k[None, :], shape)
    sides = [("west", (slice(j0 + quarter_h, j1 - quarter_h), slice(i0, i0 + reach)), (slice(j0 + quarter_h, j1 - quarter_h), slice(max(i0 - 1, 0), i0)), (1, False)),
             ("east", (slice(j0 + quarter_h, j1 - quarter_h), slice(i1 - reach, i1)), (slice(j0 + quarter_h, j1 - quarter_h), slice(i1, min(i1 + 1, columns))), (1, True)),
             ("north", (slice(j0, j0 + reach), slice(i0 + quarter_w, i1 - quarter_w)), (slice(max(j0 - 1, 0), j0), slice(i0 + quarter_w, i1 - quarter_w)), (0, False)),
             ("south", (slice(j1 - reach, j1), slice(i0 + quarter_w, i1 - quarter_w)), (slice(j1, min(j1 + 1, rows)), slice(i0 + quarter_w, i1 - quarter_w)), (0, True))]
    unit = 16.0 / per_cell
    clear = float(top) - float(low)
    for side, strip, outside, (axis, reverse) in sides:
        if side not in ends:
            continue
        land = fine[outside].astype(np.float64)
        if land.size == 0 or abs(float(np.median(land)) - top) > END_MEET:
            continue
        sub = fine[strip]
        ramp = _ramp(float(top), dist(sub.shape, axis, reverse) * unit, clear)
        low_points = (sub.astype(np.float64) < _f16_under(ramp).astype(np.float64) - 1e-6) & ~near_door[strip[0].start - j0:strip[0].stop - j0, strip[1].start - i0:strip[1].stop - i0]
        if wet is not None:
            low_points &= ~wet[strip]
        if low_points.any():
            sub[low_points] = _f16_under(ramp)[low_points]
            raised += int(low_points.sum())
    return raised


def deck_ground_faults(fine, wet, box, plates, per_cell=8):
    """The check of clear_under_decks() on the final grid: ({bridge: dry points of its cell nearer its deck's top than DECK_CLEAR, or over
    it by ABOVE_MOST at most}, {bridge: (points, the most) of the land higher over it})."""
    near_of, over_of = {}, {}
    for bid, b in sorted(plates.items(), key=lambda kv: int(kv[0])):
        if b.get("kind") != "bridge":
            continue
        j0, j1, i0, i1 = _cell_points(b, box, per_cell, fine.shape)
        if j0 >= j1 or i0 >= i1:
            continue
        top = float(b["f"])
        h = fine[j0:j1, i0:i1].astype(np.float64)
        dry = ~wet[j0:j1, i0:i1] if wet is not None else np.ones(h.shape, bool)
        near = dry & (h > _envelope(h.shape, top, per_cell) + 1e-6) & (h <= top + ABOVE_MOST)
        over = dry & (h > top + ABOVE_MOST)
        if near.any():
            near_of[bid] = int(near.sum())
        if over.any():
            over_of[bid] = (int(over.sum()), round(float(h[over].max() - top), 2))
    return near_of, over_of


def _rect(plate):
    cx, cy = plate["c"]
    pw, ph = (plate.get("part") or (16.0, 16.0))[:2]
    return (cx - pw / 32.0, cy - ph / 32.0, pw / 16.0, ph / 16.0)


def beside(deck, rect):
    """Whether a room's rect (cells) faces the deck's rect along a side within BESIDE_GAP."""
    ov_x = min(deck[0] + deck[2], rect[0] + rect[2]) - max(deck[0], rect[0])
    ov_y = min(deck[1] + deck[3], rect[1] + rect[3]) - max(deck[1], rect[1])
    return (ov_x > 0.1 and ov_y > -BESIDE_GAP - 1e-6) or (ov_y > 0.1 and ov_x > -BESIDE_GAP - 1e-6)


def under_decks(fine, wet, box, plates, cut_bridges, per_cell=8):
    """Every bridge plate of `plates` (surface.json's, kind "bridge"): ({bridge: what lies under its middle, "water", "cut" (land
    CLEAR_LEAST under the deck at least), or None}, the bridges the rule covers (water beside, or in `cut_bridges`), the others)."""
    wet_plates = [(_rect(p)) for p in plates.values() if "water" in p and p.get("kind") != "bridge"]
    found, covered, others = {}, [], []
    rows, columns = fine.shape
    for bid, b in sorted(plates.items(), key=lambda kv: int(kv[0])):
        if b.get("kind") != "bridge":
            continue
        cx, cy = b["c"]
        deck = (cx - 0.5, cy - 0.5, 1.0, 1.0)
        along_x = b.get("along", "x") == "x"
        ci = (cx - box["west"] + 0.5) * per_cell - 0.5
        cj = (box["north"] + 0.5 - cy) * per_cell - 0.5
        half = MIDDLE / 2 * per_cell
        if along_x:
            i0, i1, j0, j1 = int(np.floor(ci - half)), int(np.ceil(ci + half)) + 1, int(round(cj)) - 1, int(round(cj)) + 2
        else:
            i0, i1, j0, j1 = int(round(ci)) - 1, int(round(ci)) + 2, int(np.floor(cj - half)), int(np.ceil(cj + half)) + 1
        i0, i1, j0, j1 = max(i0, 0), min(i1, columns), max(j0, 0), min(j1, rows)
        if i0 >= i1 or j0 >= j1:
            continue
        low = fine[j0:j1, i0:i1].astype(np.float64) <= float(b["f"]) - CLEAR_LEAST + F_ROUND
        if wet is not None and wet[j0:j1, i0:i1].any():
            found[bid] = "water"
        elif int((low.any(axis=0) if along_x else low.any(axis=1)).sum()) >= CUT_POINTS:
            found[bid] = "cut"
        else:
            found[bid] = None
        water_near = any(beside(deck, r) for r in wet_plates if abs(r[0] - deck[0]) < 2.0 and abs(r[1] - deck[1]) < 2.0)
        (covered if water_near or bid in cut_bridges else others).append(bid)
    return found, covered, others


UNDER_BAND = DECK_REST
FLAT_ABOVE = 0.05


def under_rooms(plates, floors, low):
    """The rooms under a deck: [(room, floor)] of the plates (not bridges, not water) whose middle lies in the deck's cell, floor
    CLEAR_LEAST or more under `low` (the deck's underside); `plates` [(id, plate)] near the deck, `floors` {room: floor}."""
    out = []
    for rid, p in plates:
        floor = floors.get(rid)
        if floor is not None and float(floor) <= float(low) - CLEAR_LEAST:
            out.append((rid, float(floor)))
    return out


def open_under_decks(fine, wet, box, plates, floors, exits, per_cell=8, doors=()):
    """Lets the land over the floor in every bridge's cell with a room under it down to that room's floor (FEAT.120: all of it, the
    flats under the Great Causeway), keeping a bank only on a side the deck's own end or a way up onto the land beside meets that the
    rooms under do not walk out of to a room under the deck too (the rule above). `fine` (float16, rows north to south) changed in place, `wet` (bool or None) kept;
    `plates` surface.json's, `floors` {room: floor} (heights.json rooms'), `exits` {room: [(direction, [targets])]} (the map's), `doors`
    world.json's (their thresholds never touched). Returns {bridge: points let down}."""
    rows, columns = fine.shape
    lands = [(rid, p) for rid, p in plates.items() if p.get("kind") != "bridge" and p.get("class") != "water" and "c" in p]
    out = {}
    for bid, b in sorted(plates.items(), key=lambda kv: int(kv[0])):
        if b.get("kind") != "bridge" or "c" not in b:
            continue
        bx, by = b["c"]
        top = float(b["f"])
        low = float(_under_top(top))
        near = [(rid, p) for rid, p in lands if abs(p["c"][0] - bx) < 0.5 and abs(p["c"][1] - by) < 0.5]
        under = under_rooms(near, floors, low)
        if not under:
            continue
        j0, j1, i0, i1 = _cell_points(b, box, per_cell, fine.shape)
        if j0 >= j1 or i0 >= i1:
            continue
        sub = fine[j0:j1, i0:i1]
        h = sub.astype(np.float64)
        band = int(round(UNDER_BAND * per_cell / 16.0))
        rr, cc = np.indices(h.shape)
        keep = np.zeros(h.shape, bool)
        if box is not None and doors:
            from bake.edges.door_sites import threshold
            xs = east_cells(box, np.arange(i0, i1), per_cell)
            ys = north_cells(box, np.arange(j0, j1), per_cell)
            for d in doors:
                keep |= threshold(d, xs, ys)[0] > 0.0
        if wet is not None:
            keep |= wet[j0:j1, i0:i1]
        floor = min(f for _r, f in under)
        walked = set()
        for rid, _f in under:
            for way, targets in exits.get(rid) or ():
                if way in COMPASS and any(t in floors and float(floors[t]) < low for t in targets):
                    walked.add(way)
        for way, targets in exits.get(bid) or ():
            if way in walked and not any((plates.get(t) or {}).get("kind") == "bridge" for t in targets):
                walked.discard(way)
        if not walked:
            continue
        met = {way for way, _t in exits.get(bid) or ()}
        for rid, _f in under:
            met |= {way for way, targets in exits.get(rid) or () if any(t in floors and float(floors[t]) >= low for t in targets)}
        closed = {"north": rr < band, "south": rr >= h.shape[0] - band, "west": cc < band, "east": cc >= h.shape[1] - band}
        for way, mask in closed.items():
            if way not in walked and way in met:
                keep |= mask
        at_deck = (h > floor + FLAT_ABOVE) & (h <= top + ABOVE_MOST) & ~keep
        if at_deck.any():
            sub[at_deck] = np.float16(floor)
            out[bid] = int(at_deck.sum())
    return out
