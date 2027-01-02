"""The outline rule's polish (water track S7, rule R3 of water_verdict.py): what breaks the straight runs on cell lines and the square corners the
sources (water plates that own their rounded area, the closed sides' wandering cut) still leave. Last change to the water's shape."""
from __future__ import annotations

import numpy as np

from bake.shared import land_mask
from bake.shared.grid import FINE
from bake.water.water_verdict import BAND, CELL_LINE_TOL, CHANNEL_LEAST, CHANNEL_MARGIN, _window_min, deck_mask, link_fault, outline_faults, water_links

OUTLINE_LEFT = 2
MIDDLE_REACH = 6
OUTLINE_RISE = 0.1
OUTLINE_PASSES = 5
OUTLINE_RAISE_MOST = 2.0
OUTLINE_STEP = 0.15
OUTLINE_CHAMFER = 3
CHANNEL_KEEP = CHANNEL_LEAST + OUTLINE_LEFT


def middles(plates, box, shape, reach=MIDDLE_REACH):
    """Bool: the points within `reach` points of a room of water's middle (surface.json plates with a `water` level): the middle is always the
    room's water, so a straight edge beside it has no water to give up there."""
    out = np.zeros(shape, bool)
    for plate in plates.values():
        if "water" not in plate or plate.get("kind") == "bridge" or not plate.get("c"):
            continue
        ci, cj = (plate["c"][0] - box["west"] + 0.5) * FINE - 0.5, (box["north"] + 0.5 - plate["c"][1]) * FINE - 0.5
        j0, j1, i0, i1 = max(int(cj - reach) - 1, 0), min(int(cj + reach) + 2, shape[0]), max(int(ci - reach) - 1, 0), min(int(ci + reach) + 2, shape[1])
        if j0 >= j1 or i0 >= i1:
            continue
        J, I = np.mgrid[j0:j1, i0:i1]
        out[j0:j1, i0:i1] |= np.hypot(I - ci, J - cj) <= reach
    return out


def ledges(land, final, sheet, radius=3):
    """Bool: the points within `radius` of a point, wet or beside water, that stands more than OUTLINE_RAISE_MOST under that water's sheet (a stream on a
    ledge over a drop, banks.py): the water is not let go there, a wall would stand in its place."""
    out = np.zeros(final.shape, bool)
    rows, cols = final.shape
    for r0 in range(0, rows, BAND):
        r1 = min(r0 + BAND, rows)
        w0, w1 = max(r0 - radius - 1, 0), min(r1 + radius + 1, rows)
        wet = final[w0:w1] > 0
        top = np.where(wet, sheet[w0:w1], -np.inf).astype(np.float32)
        high = top.copy()
        for dj in (-1, 0, 1):
            for di in (-1, 0, 1):
                shifted = np.full(top.shape, -np.inf, np.float32)
                js, je, is_, ie = max(-dj, 0), top.shape[0] - max(dj, 0), max(-di, 0), cols - max(di, 0)
                shifted[js:je, is_:ie] = top[js + dj:je + dj, is_ + di:ie + di]
                high = np.maximum(high, shifted)
        bad = (high - land[w0:w1].astype(np.float32) > OUTLINE_RAISE_MOST)
        if not bad.any():
            continue
        grown = bad.copy()
        for _ in range(radius):
            g = grown.copy()
            g[1:] |= grown[:-1]
            g[:-1] |= grown[1:]
            g[:, 1:] |= grown[:, :-1]
            g[:, :-1] |= grown[:, 1:]
            grown = g
        out[r0:r1] = grown[r0 - w0:r1 - w0]
    return out


def at_steps(final, sheet, radius=3):
    """Bool: the points within `radius` of two waters at levels more than OUTLINE_STEP apart (a fall's lip and foot, a reach's join): their outline
    is the step's, not a cell line's; the outline rule leaves them (a dry point between the two pools would stand under the upper one)."""
    out = np.zeros(final.shape, bool)
    wet = final > 0
    for r0 in range(0, final.shape[0], BAND):
        r1 = min(r0 + BAND, final.shape[0])
        w0, w1 = max(r0 - 2 * radius, 0), min(r1 + 2 * radius, final.shape[0])
        lo = np.where(wet[w0:w1], sheet[w0:w1], np.inf).astype(np.float32)
        hi = np.where(wet[w0:w1], sheet[w0:w1], -np.inf).astype(np.float32)
        lo_w, hi_w = _window_min(lo, radius), -_window_min(-hi, radius)
        step = np.isfinite(lo_w) & np.isfinite(hi_w) & (hi_w - lo_w > OUTLINE_STEP + 2 * radius * 0.1)
        grown = _window_min(np.where(step, 0.0, 1.0).astype(np.float32), radius) < 0.5
        out[r0:r1] = grown[r0 - w0:r1 - w0]
    return out


def thin_water(final, width=None):
    """Bool: the water narrower than `width` points (default CHANNEL_KEEP: no `width` x `width` square of water covers it; a rill, a stream's
    thread, a river's narrow channel) and the dry points beside it. The polish has no water to give up there: a point let go off a channel
    that narrow would leave it under CHANNEL_LEAST across (water_verdict R10), so its line along a cell line is the stream's course."""
    width = CHANNEL_KEEP if width is None else width
    wet = final > 0
    rows, cols = wet.shape
    lo, hi = width // 2, width - 1 - width // 2
    pad = np.pad(wet, ((lo, hi), (lo, hi)), constant_values=False)
    core = np.ones(wet.shape, bool)
    rowwise = np.ones((rows + width - 1, cols), bool)
    for di in range(width):
        rowwise &= pad[:, di:di + cols]
    for dj in range(width):
        core &= rowwise[dj:dj + rows]
    pad = np.pad(core, ((hi, lo), (hi, lo)), constant_values=False)
    rowwise = np.zeros((rows + width - 1, cols), bool)
    for di in range(width):
        rowwise |= pad[:, di:di + cols]
    thick = np.zeros(wet.shape, bool)
    for dj in range(width):
        thick |= rowwise[dj:dj + rows]
    thin = wet & ~thick
    pad = np.pad(thin, 1, constant_values=False)
    out = np.zeros(wet.shape, bool)
    for dj in range(3):
        for di in range(3):
            out |= pad[dj:dj + rows, di:di + cols]
    return out


SEVERITY = {None: 0, "narrow": 1, "apart": 2}


def channel_guard(wet, drop, links):
    """The points of `drop` (bool, in place) given back where letting them go would part two rooms of water side by side, or narrow their
    channel under CHANNEL_LEAST (water_verdict R10, link_fault()): every point let go in the two rooms' window of such a link is kept.
    `links`: water_verdict.water_links(). Returns the links that kept their water."""
    kept = 0
    while True:
        after = wet & ~drop
        worse = []
        for _ra, _rb, a, b in links:
            j0, j1 = max(min(a[0], b[0]) - CHANNEL_MARGIN - 1, 0), max(a[1], b[1]) + CHANNEL_MARGIN + 1
            i0, i1 = max(min(a[2], b[2]) - CHANNEL_MARGIN - 1, 0), max(a[3], b[3]) + CHANNEL_MARGIN + 1
            if not drop[j0:j1, i0:i1].any():
                continue
            if SEVERITY[link_fault(after, a, b)] > SEVERITY[link_fault(wet, a, b)]:
                worse.append((j0, j1, i0, i1))
        if not worse:
            return kept
        for j0, j1, i0, i1 in worse:
            drop[j0:j1, i0:i1] = False
        kept += len(worse)


def _let_go(land, final, sheet, drop):
    """The points of `drop` turned to dry land, each at the highest sheet beside it and OUTLINE_RISE over; returns how many."""
    from bake.shared.common import f16_up
    js, is_ = np.nonzero(drop)
    want = np.array([np.nanmax(np.where(final[max(j - 1, 0):j + 2, max(i - 1, 0):i + 2] > 0, sheet[max(j - 1, 0):j + 2, max(i - 1, 0):i + 2], np.nan))
                     for j, i in zip(js.tolist(), is_.tolist())], np.float32) + OUTLINE_RISE
    want = np.where(np.isfinite(want), want, land[js, is_].astype(np.float32))
    shore = np.maximum(land[js, is_].astype(np.float32), f16_up(want))
    land_mask.write_points(land, js, is_, shore, floor=f16_up(want))
    final[js, is_] = 0
    return len(js)


def break_left(land, final, sheet, keep, exempt, links=None):
    """A straight run the passes left is one whose wet side they would not give up beside a step, its dry side lying outside the step: break it
    by one point, the nearest its middle that has no other water beside it and OUTLINE_LEFT points of its own water behind, never a `keep`
    point. Returns (points let go, links kept)."""
    rows, cols = final.shape
    total = guarded = 0
    for _ in range(OUTLINE_PASSES):
        wet = final > 0
        drop = np.zeros(wet.shape, bool)
        for axis, line, start, length in outline_faults(wet, exempt=exempt)["runs"]:
            for k in sorted(range(start, start + length), key=lambda k: (abs(2 * (k - start) - length + 1), k)):
                near, far = ((k, line - 1), (k, line)) if axis == "v" else ((line - 1, k), (line, k))
                inward = 1 if wet[far] else -1
                j, i = far if wet[far] else near
                dj, di = (0, inward) if axis == "v" else (inward, 0)
                behind = [(j + dj * m, i + di * m) for m in range(1, OUTLINE_LEFT + 1)]
                if not all(0 <= y < rows and 0 <= x < cols and final[y, x] == final[j, i] for y, x in behind):
                    continue
                beside = final[max(j - 1, 0):j + 2, max(i - 1, 0):i + 2]
                if keep[j, i] or ((beside > 0) & (beside != final[j, i])).any() or not sheet[j, i] - land[j, i] <= OUTLINE_RAISE_MOST:
                    continue
                drop[j, i] = True
                break
        if links:
            guarded += channel_guard(wet, drop, links)
        if not drop.any():
            break
        total += _let_go(land, final, sheet, drop)
    return total, guarded


def polish(land, final, sheet, keep, exempt=None, say=None, links=None):
    """The outline rule's polish (water track S7), the last change to the water's shape: a straight run of STRAIGHT_RUN shore edges on a cell
    line, or a square convex corner on a cell corner, is broken by letting the water go OUTLINE_DEPTH (or one more, with the world noise) points
    in (the nearest depths that take the edge off the cell line, one or two more with the world noise): those points are dry land at their sheet and OUTLINE_RISE over (never lowered water, never a bank under the sheet), so R1 and R2 hold. Off
    the `keep` points (bool: rooms' middles, plates, decks, doors), and only where OUTLINE_LEFT points of the same water remain behind and no
    other water touches the strip. Never parts two rooms of water side by side nor narrows their channel (channel_guard(), `links`:
    water_verdict.water_links(), R10). `land` (float16) and `final` (reach ids) change in place; `sheet` as water_verdict.sheet_grid() before.
    Returns {"runs": the runs found, "points": the points let go, "left": the runs and corners it could not break, "guarded": links kept}."""
    from bake.shared.noise import value_noise
    rows, cols = final.shape
    total = 0
    guarded = 0
    first = None
    steps = at_steps(final, sheet)
    steps_and_thin = steps | thin_water(final) | ledges(land, final, sheet)
    exempt = steps_and_thin if exempt is None else exempt | steps_and_thin
    for it in range(OUTLINE_PASSES):
        wet = final > 0
        found = outline_faults(wet, exempt=exempt)
        if first is None:
            first = len(found["runs"])
        if not found["runs"] and not found["corners"]:
            return {"runs": first, "points": total, "left": 0, "guarded": guarded}
        drop = np.zeros(wet.shape, bool)
        for axis, line, start, length in found["runs"]:
            for k in range(start, start + length):
                j, i = (k, line) if axis == "v" else (line, k)
                a = (j, i - 1) if axis == "v" else (j - 1, i)
                b = (j, i) if axis == "v" else (j, i)
                inward = 1 if wet[b] else -1
                at = b if wet[b] else a
                lab = final[at]
                noise = float(value_noise(k / 2.2 + 3.1 * it, line / 7.0 + 11.3))
                fits = [d for d in range(1, 9) if CELL_LINE_TOL < (line + inward * d) % FINE < FINE - CELL_LINE_TOL]
                depth = fits[min(int(noise * 2) + it, len(fits) - 1)]
                cells = []
                for m in range(depth + OUTLINE_LEFT):
                    jj, ii = (at[0], at[1] + inward * m) if axis == "v" else (at[0] + inward * m, at[1])
                    if not (0 <= jj < rows and 0 <= ii < cols) or final[jj, ii] != lab or drop[jj, ii]:
                        cells = None
                        break
                    cells.append((jj, ii))
                if cells is None:
                    continue
                strip = cells[:depth]
                if any(keep[c] or not sheet[c] - land[c] <= OUTLINE_RAISE_MOST for c in strip):
                    continue
                for c in strip:
                    drop[c] = True
        for jj, ii in found["corners"]:
            dj = 1 if jj + 1 < rows and wet[jj + 1, ii] and not (jj > 0 and wet[jj - 1, ii]) else -1
            di = 1 if ii + 1 < cols and wet[jj, ii + 1] and not (ii > 0 and wet[jj, ii - 1]) else -1
            reach_i = reach_j = 0
            while 0 <= ii + di * (reach_i + 1) < cols and wet[jj, ii + di * (reach_i + 1)]:
                reach_i += 1
            while 0 <= jj + dj * (reach_j + 1) < rows and wet[jj + dj * (reach_j + 1), ii]:
                reach_j += 1
            size = min(OUTLINE_CHAMFER, reach_i + 1 - OUTLINE_LEFT, reach_j + 1 - OUTLINE_LEFT)
            if size < 0:
                continue
            for a_ in range(size + 1):
                for b_ in range(size + 1 - a_):
                    j, i = jj + dj * a_, ii + di * b_
                    if 0 <= j < rows and 0 <= i < cols and final[j, i] > 0 and not keep[j, i] and sheet[j, i] - land[j, i] <= OUTLINE_RAISE_MOST:
                        drop[j, i] = True
        drop &= ~steps
        if links:
            guarded += channel_guard(wet, drop, links)
        if not drop.any():
            continue
        total += _let_go(land, final, sheet, drop)
    more, kept = break_left(land, final, sheet, keep | thin_water(final), exempt, links)
    total += more
    guarded += kept
    found = outline_faults(final > 0, exempt=exempt)
    return {"runs": first or 0, "points": total, "left": len(found["runs"]) + len(found["corners"]), "guarded": guarded}


def polish_stage(land, final, sheet, held, surface_doc, box):
    """polish() as the planes stage calls it: the decks' footprints and the open-water sides' aprons are left (R3's exceptions); prints and
    returns its report."""
    from bake.water import banks
    exempt = middles(surface_doc["plates"], box, final.shape) | deck_mask(surface_doc["plates"], box, final.shape) | banks.open_side_mask(final.shape, box, surface_doc["plates"], (surface_doc.get("features") or {}).get("open_water") or [])
    report = polish(land, final, sheet, held, exempt=exempt, links=water_links(surface_doc["plates"], box, final.shape))
    print("planes and faces: outlines: %(runs)d straight runs found, %(points)d points of water let go, %(left)d runs and corners left, "
          "%(guarded)d channels kept" % report, flush=True)
    return report
