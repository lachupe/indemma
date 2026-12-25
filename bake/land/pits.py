"""Pits: hollows among the rooms the rooms did not ask for (the user, 2026-10-22: "rooms are pressed in"; the valley south of the Misty
Mountains' pass dotted with round pits, one at each corner of the room cells, and deeper pockets in the gap cells among mountain rooms).

Two rules, read on the final land:
  hollows   no point of the land among the rooms (off their stands and flat cores: a corner where room cells meet, a gap cell among
            rooms, the land between two stands) lies in a closed hollow deeper than PIT_DEPTH units, as water would fill it within
            PIT_REACH cells: the window's edge, the water and the rooms' stands and cores drain it (a gully or a fall that runs out is no
            pit, a dip beside a room that meets its floor is none, a pocket is);
  ringed    no room's stand sits in a hollow: on a ring RING_OUT units off its plate's edge the land rises more than PIT_DEPTH over what
            the room asks there on at most RING_SHARE of the bearings; what it asks is its plane carried out, or the climb toward a
            neighbour room standing higher that way (the layout's valley, not the land's);
unless the words of a room beside it state a wall or a drop toward it (side_probes.json's facts: a gorge, a pit, a drop the readings
name) or it is water. fill() runs in the planes join (tools/planes_join.py join_tiles()) before the doors' hold and again after the banks and the side land; the mountains'
field digs no such hollow in the first place (bake/mountain/field.py unpit(), gap_open()). world_rows() reads both on a baked world (--verify:
there must be none unjustified); tests/test_bake_rules.py check_pits() holds the rules on made-up land."""
from __future__ import annotations

import json
import math
import os
import sys

import numpy as np

from bake.shared.world_io import read_runs, runs_mask
from bake.shared.common import is_deck
from bake.shared import vocab

PIT_DEPTH = 2.5             # units under the spill level (or over what a room asks): a hollow
PIT_REACH = 1.5             # cells round a point within which water would have to fill it (larger hollows are the land's own basins)
PIT_KEEP = 1.0              # units: fill() lifts a hollow to this under its spill level (the land's own grain stays)
LATTICE = 0.25              # cells: the points tested, over every room's cell and the cells beside it
SEED_RING = (0.3, 0.5)      # cells: a point is looked at closely where the land rises round it on these rings ...
SEED_SHARE = 0.6            # ... on this share of 16 bearings by PIT_DEPTH
CLUSTER = 0.5               # cells: hollows nearer than this are one
WATER_BANK = 2              # fine points round the water held with it (its bank: never filled nor raised)
NEAR_REACH = 1.0            # cells: a plate this near a hollow may justify it by its words (fill() and the bake keep this)
VERIFY_REACH = 1.0625       # cells: --verify credits a stating plate 1/16 cell farther (a stand middle moved one unit off its cell, FIX.323)
STAND_MARGIN = 1.0          # units round a plate's radius (each bearing's) that are its stand: held, an outlet
RING_OUT = (5.0, 9.0)       # units off a plate's edge: the rings a stand is read on (the worst of the two on each bearing)
RING_SHARE = 0.8            # of the ring risen: the stand sits in a hollow
BEARINGS = 24
NEIGHBOUR_REACH = 1.6       # cells: the rooms whose floors shape what a room asks round it
SIDE_OF = {"n": 0.5 * math.pi, "e": 0.0, "s": -0.5 * math.pi, "w": math.pi}
SIDE_NAME = vocab.names(4)


def sample(fine, box, east, north, per_cell=8):
    """The fine grid bilinearly at (east, north) in cells (land_samples.sample()'s arithmetic, vectorised)."""
    rows, columns = fine.shape
    fx = (np.asarray(east, np.float64) - box["west"] + 0.5) * per_cell - 0.5
    fy = (box["north"] + 0.5 - np.asarray(north, np.float64)) * per_cell - 0.5
    i0 = np.clip(np.floor(fx).astype(np.int64), 0, columns - 2)
    j0 = np.clip(np.floor(fy).astype(np.int64), 0, rows - 2)
    tx, ty = np.clip(fx - i0, 0.0, 1.0), np.clip(fy - j0, 0.0, 1.0)

    def at(j, i):
        return fine[j, i].astype(np.float64)
    return (at(j0, i0) * (1 - tx) + at(j0, i0 + 1) * tx) * (1 - ty) + (at(j0 + 1, i0) * (1 - tx) + at(j0 + 1, i0 + 1) * tx) * ty


def spill_levels(windows, outlets=None):
    """For windows (n, s, s) of land, the level water would fill each point to, draining 8 ways over the window's edge and the
    `outlets` (same shape, bool): the land itself where it drains, a closed hollow's spill level where it does not."""
    L = np.asarray(windows, np.float64)
    n, s, _ = L.shape
    fixed = np.zeros(L.shape, bool) if outlets is None else np.asarray(outlets, bool).copy()
    fixed[:, 0, :] = fixed[:, -1, :] = True
    fixed[:, :, 0] = fixed[:, :, -1] = True
    F = np.where(fixed, L, np.inf)
    pad = np.full((n, s + 2, s + 2), np.inf)
    for _ in range(4 * s * s):
        pad[:, 1:-1, 1:-1] = F
        m = F.copy()
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if dy or dx:
                    m = np.minimum(m, pad[:, 1 + dy:s + 1 + dy, 1 + dx:s + 1 + dx])
        G = np.where(fixed, L, np.maximum(L, m))
        if np.array_equal(G, F):
            break
        F = G
    return F


def held_mask(shape, box, plates, cores=(), wet=None, per_cell=8):
    """The points no pass of the pits moves and water drains into: the water and its bank (WATER_BANK points), the rooms' flat cores
    ([i0, i1, j0, j1] of the grid) and each plate's stand (its disc, the largest of its radii and STAND_MARGIN)."""
    held = np.zeros(shape, bool)
    if wet is not None:
        # the water and its bank, WATER_BANK points round it: a hollow that holds water is no pit, and its shore keeps its wander
        held = np.asarray(wet, bool).copy()
        for _ in range(WATER_BANK):
            grown = held.copy()
            grown[1:, :] |= held[:-1, :]
            grown[:-1, :] |= held[1:, :]
            grown[:, 1:] |= held[:, :-1]
            grown[:, :-1] |= held[:, 1:]
            held = grown
    for i0, i1, j0, j1 in cores:
        held[max(j0, 0):j1, max(i0, 0):i1] = True
    for p in plates.values():
        r = (max(p.get("rim") or [3.0]) + STAND_MARGIN) / 16.0 * per_cell
        ci = (p["c"][0] - box["west"] + 0.5) * per_cell - 0.5
        cj = (box["north"] + 0.5 - p["c"][1]) * per_cell - 0.5
        a, b = max(int(math.floor(cj - r)), 0), min(int(math.ceil(cj + r)) + 1, shape[0])
        c, d = max(int(math.floor(ci - r)), 0), min(int(math.ceil(ci + r)) + 1, shape[1])
        if a < b and c < d:
            J, I = np.mgrid[a:b, c:d]
            held[a:b, c:d] |= np.hypot(J - cj, I - ci) <= r
    return held


def hollows(fine, box, cells, held=None, per_cell=8):
    """The closed hollows among the rooms on `fine` (rows x columns, per_cell points a cell, box: the world's): cells, the rooms' cells
    (x, y); held (same shape, bool; held_mask()) drain them and are never one. Returns [(x, y, depth)] in cells, the deepest of each
    cluster, deepest first."""
    if not cells:
        return []
    steps = int(round(1.0 / LATTICE))
    offsets = np.array([(dx, dy) for dx in range(-steps, steps + 1) for dy in range(-steps, steps + 1)], dtype=np.int64)
    raw = ((np.asarray(list(cells), dtype=np.int64) * steps)[:, None, :] + offsets[None, :, :]).reshape(-1, 2)
    packed = ((raw[:, 0] + (1 << 30)) << 32) | (raw[:, 1] + (1 << 30))
    uniq = np.unique(packed)
    pts = np.column_stack(((uniq >> 32) - (1 << 30), (uniq & ((1 << 32) - 1)) - (1 << 30))).astype(np.float64) / steps
    xs, ys = pts[:, 0], pts[:, 1]
    fj = np.round((box["north"] + 0.5 - ys) * per_cell - 0.5).astype(np.int64)
    fi = np.round((xs - box["west"] + 0.5) * per_cell - 0.5).astype(np.int64)
    inside = (fj >= 0) & (fj < fine.shape[0]) & (fi >= 0) & (fi < fine.shape[1])
    seed = inside.copy()
    if held is not None:
        seed[inside] &= ~held[fj[inside], fi[inside]]
    # the rings are read only at the points still a seed (a point's reading is its own: the same verdicts, a fraction of the samples)
    for r in SEED_RING:
        at = np.nonzero(seed)[0]
        x, y = xs[at], ys[at]
        c = sample(fine, box, x, y, per_cell)
        risen = np.zeros(len(at))
        for k in range(16):
            a = 2.0 * math.pi * k / 16
            risen += sample(fine, box, x + r * math.cos(a), y + r * math.sin(a), per_cell) - c > PIT_DEPTH
        seed[at] = risen / 16.0 >= SEED_SHARE
    idx = np.nonzero(seed)[0]
    if not len(idx):
        return []
    h = int(round(PIT_REACH * per_cell))
    padded = np.pad(np.asarray(fine, np.float32), h, mode="edge")
    held_p = np.pad(np.asarray(held, bool), h, mode="edge") if held is not None else None
    found = []
    for start in range(0, len(idx), 2048):
        part = idx[start:start + 2048]
        windows = np.stack([padded[fj[k]:fj[k] + 2 * h + 1, fi[k]:fi[k] + 2 * h + 1] for k in part])
        outlets = None if held_p is None else np.stack([held_p[fj[k]:fj[k] + 2 * h + 1, fi[k]:fi[k] + 2 * h + 1] for k in part])
        depth = spill_levels(windows, outlets)[:, h, h] - windows[:, h, h]
        found += [(float(xs[k]), float(ys[k]), float(d)) for k, d in zip(part, depth) if d > PIT_DEPTH]
    found.sort(key=lambda r: -r[2])
    kept = []
    for x, y, d in found:
        if all(math.hypot(x - a, y - b) >= CLUSTER for a, b, _ in kept):
            kept.append((x, y, d))
    return kept


def asked(plate, east, north, neighbours):
    """What a room asks at offsets (east, north) (units) from its middle: its plane carried out, or the climb toward a higher neighbour
    (neighbours: [((dx, dy) in units, floor)]) where the point lies toward it."""
    want = plate["f"] + plate["tilt"][0] * east + plate["tilt"][1] * north
    for (dx, dy), floor in neighbours:
        d2 = dx * dx + dy * dy
        if floor <= plate["f"] or d2 < 1e-6:
            continue
        along = (east * dx + north * dy) / d2
        across = np.abs(east * dy - north * dx) / math.sqrt(d2)
        toward = np.clip(along, 0.0, 1.0) * (across <= 0.75 * math.sqrt(d2))
        want = np.maximum(want, plate["f"] + (floor - plate["f"]) * toward)
    return want


def ringed(fine, box, plates, per_cell=8):
    """The rooms whose stand sits in a hollow: [(room, share of the ring risen, risen bearings (bool, BEARINGS), worst rise)]."""
    keys = [k for k, p in plates.items() if "f" in p and "tilt" in p]
    if not keys:
        return []
    centres = np.array([plates[k]["c"] for k in keys], np.float64)
    fs = np.array([plates[k]["f"] for k in keys], np.float64)
    tilts = np.array([plates[k]["tilt"] for k in keys], np.float64)
    bearings = np.arange(BEARINGS) * 2.0 * math.pi / BEARINGS
    cos_b, sin_b = np.cos(bearings), np.sin(bearings)
    radii = np.empty((len(keys), BEARINGS), np.float64)
    x_cache = {}
    for n, key in enumerate(keys):
        rim = plates[key].get("rim")
        if not rim:
            radii[n] = 3.0
        elif len(rim) == BEARINGS:
            radii[n] = rim
        else:
            m_len = len(rim)
            xp = x_cache.get(m_len)
            if xp is None:
                xp = np.arange(m_len + 1) * (2.0 * math.pi / m_len)
                x_cache[m_len] = xp
            arr = np.asarray(rim, np.float64)
            radii[n] = np.interp(bearings, xp, np.append(arr, arr[0]))
    ring_out = np.asarray(RING_OUT, np.float64)
    r_all = radii[:, :, None] + ring_out[None, None, :]
    east_all = r_all * cos_b[None, :, None]
    north_all = r_all * sin_b[None, :, None]
    v_all = sample(fine, box, centres[:, 0, None, None] + east_all / 16.0, centres[:, 1, None, None] + north_all / 16.0, per_cell)
    base_want = fs[:, None, None] + tilts[:, 0, None, None] * east_all + tilts[:, 1, None, None] * north_all
    base_rise = np.max(v_all - base_want, axis=2)
    candidates = np.nonzero((base_rise > PIT_DEPTH).mean(axis=1) > RING_SHARE)[0]
    if not len(candidates):
        return []
    buckets = {}
    for m in range(len(keys)):
        bx, by = int(math.floor(centres[m, 0] / NEIGHBOUR_REACH)), int(math.floor(centres[m, 1] / NEIGHBOUR_REACH))
        buckets.setdefault((bx, by), []).append(m)
    out = []
    for n in candidates:
        key = keys[n]
        plate = plates[key]
        cx, cy = float(centres[n, 0]), float(centres[n, 1])
        bx, by = int(math.floor(cx / NEIGHBOUR_REACH)), int(math.floor(cy / NEIGHBOUR_REACH))
        near = []
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for m in buckets.get((bx + dx, by + dy), ()):
                    ox, oy = float(centres[m, 0]) - cx, float(centres[m, 1]) - cy
                    dist = math.hypot(ox, oy)
                    if 1e-6 < dist <= NEIGHBOUR_REACH:
                        near.append((m, ((ox * 16.0, oy * 16.0), float(fs[m]))))
        near.sort(key=lambda item: item[0])
        neighbours = [row for _m, row in near]
        rise = np.full(BEARINGS, -1e9)
        for k in range(len(RING_OUT)):
            rise = np.maximum(rise, v_all[n, :, k] - asked(plate, east_all[n, :, k], north_all[n, :, k], neighbours))
        risen = rise > PIT_DEPTH
        if risen.mean() > RING_SHARE:
            out.append((key, float(risen.mean()), risen, float(rise.max())))
    return out


def words_of(facts):
    """{room: [side letter]}: the sides whose words state a wall or a cliff, or let the land down beyond (side_probes.json's facts going
    up or down)."""
    out = {}
    for fact in facts:
        if fact.get("way") in ("up", "down") and fact.get("side") in SIDE_OF:
            out.setdefault(str(fact["room"]), []).append(fact["side"])
    return out


def judged(found, ring, plates, facts=(), reach=NEAR_REACH, canyon=(), gorges=()):
    """The rows of both rules, each with the rooms beside it and whether the words justify it: [{kind, x, y, depth, rooms, justified,
    why}], hollows first. `canyon` (room ids: the canyon bodies' members, bake/land/landform_field.py): a hollow at a member is its bed, sunk
    by its own words (FEAT.227: a canyon is as deep as its words, a dead end or an exit still to cut is closed). `gorges` ([(deck, x, y)]:
    the memberless bodies' decks, which `plates` leaves out): a hollow within `reach` of one is the gorge's bed under it."""
    words = words_of(facts)
    canyon = {str(k) for k in canyon}
    keys = list(plates)
    xy = np.array([plates[k]["c"] for k in keys], np.float64).reshape(-1, 2)
    rows = []
    for x, y, d in found:
        dist = np.hypot(xy[:, 0] - x, xy[:, 1] - y)
        near = [keys[n] for n in np.argsort(dist)[:4] if dist[n] <= reach]
        why = None
        bed = [k for k in near[:1] if k in canyon]
        if bed:
            why = "%s is a canyon's bed, as deep as its words" % bed[0]
        for deck, gx, gy in gorges if why is None else ():
            if math.hypot(gx - x, gy - y) <= reach:
                why = "the gorge's bed under the deck %s" % deck
                break
        for k in near if why is None else ():
            px, py = plates[k]["c"]
            toward = math.atan2(y - py, x - px)
            for side in words.get(k, []):
                if abs((toward - SIDE_OF[side] + math.pi) % (2 * math.pi) - math.pi) <= math.pi / 4 + 1e-9:
                    why = "%s's words state a wall or a drop on its %s side" % (k, SIDE_NAME[side])
        rows.append({"kind": "hollow", "x": round(x, 2), "y": round(y, 2), "depth": round(d, 1), "rooms": near,
                     "justified": why is not None, "why": why or "unsaid"})
    bearings = np.arange(BEARINGS) * 2.0 * math.pi / BEARINGS
    for key, share, risen, worst in ring:
        covered = np.zeros(BEARINGS, bool)
        for side in words.get(key, []):
            covered |= np.abs((bearings - SIDE_OF[side] + math.pi) % (2.0 * math.pi) - math.pi) <= math.pi / 4.0 + 1e-9
        cover = float((risen & covered).sum() / max(risen.sum(), 1))
        ok = cover >= 0.5 or key in canyon
        rows.append({"kind": "ringed", "x": plates[key]["c"][0], "y": plates[key]["c"][1], "depth": round(worst, 1), "rooms": [key],
                     "justified": ok, "why": ("a canyon's bed between its walls" if key in canyon else
                                              "its words state %s, %.0f%% of the risen ring" % (",".join(words.get(key, [])), 100 * cover))
                     if ok else "unsaid (the ring risen on %.0f%%)" % (100 * share)})
    return rows


def basins(rows, fine, box, per_cell=8):
    """FIX.550: the words justify a hollow's basin, not one point of it. An unsaid hollow row (judged()) joined to a said one within PIT_REACH
    cells by land lower than both their water levels (the point's land plus its depth: its spill level), the line between them sampled every
    1/per_cell cell, is the same basin and takes the said one's reason. One basin straddling a stating room's reach was judged per lattice point,
    its deepest point said or unsaid by which side of the reach it fell (High Ledge 8604 north: 448.50 said at 0.90 cells, 449.00 unsaid at
    1.25), flipped by any land change nearby (the trivial-1115 edits, m1115i/ao/ap; FIX.550). `rows` in place; returns them."""
    said = [r for r in rows if r["kind"] == "hollow" and r["justified"]]
    for r in rows:
        if r["kind"] != "hollow" or r["justified"]:
            continue
        for s in said:
            n = int(math.ceil(math.hypot(r["x"] - s["x"], r["y"] - s["y"]) * per_cell))
            if n == 0 or n > PIT_REACH * per_cell:
                continue
            t = np.linspace(0.0, 1.0, n + 1)
            line = sample(fine, box, r["x"] + (s["x"] - r["x"]) * t, r["y"] + (s["y"] - r["y"]) * t, per_cell)
            if line.max() < min(line[0] + r["depth"], line[-1] + s["depth"]) - 0.05:
                r.update(justified=True, why="%s (the same basin as (%.2f, %.2f))" % (s["why"], s["x"], s["y"]))
                break
    return rows


def fill(fine, box, plates, cores=(), wet=None, facts=(), per_cell=8, sheet=None, keep=None):
    """The land's pass against pits (tools/planes_join.py join_tiles(): once before the doors' thresholds, and again after the last pass
    that raises land, the banks and the side land, so a rim any pass closed leaves no pit, FIX.442): every closed hollow among the rooms
    (hollows()) that no room's words justify is filled, within its window, to PIT_KEEP under its spill level; the held points
    (held_mask(): the water, the rooms' cores and stands; and `keep`, same shape, bool: the doors, decks and open sides the later passes
    hold) stay as they are and drain it, the water at its `sheet` (water_verdict.sheet_grid(), NaN
    dry) and not at its bed: a hollow beside a river fills to the river's surface, never a dry hole under the water. `fine` in place; returns {"hollows", "filled",
    "points", "most"}."""
    held = held_mask(fine.shape, box, plates, cores, wet, per_cell)
    if keep is not None:
        held |= np.asarray(keep, bool)
    cells = {(int(round(p["c"][0])), int(round(p["c"][1]))) for p in plates.values()}
    report = {"hollows": 0, "filled": 0, "points": 0, "most": 0.0}
    h = int(round(PIT_REACH * per_cell))
    water = None if sheet is None else np.isfinite(sheet)
    seen = fine if sheet is None else np.where(water, np.maximum(fine, sheet.astype(fine.dtype)), fine)      # the land as the water drains over it
    for round_ in range(3):
        todo = [r for r in basins(judged(hollows(seen, box, cells, held, per_cell), [], plates, facts), seen, box, per_cell) if not r["justified"]]
        if round_ == 0:
            report["hollows"] = len(todo)
        if not todo:
            break
        for r in todo:
            j = int(round((box["north"] + 0.5 - r["y"]) * per_cell - 0.5))
            i = int(round((r["x"] - box["west"] + 0.5) * per_cell - 0.5))
            a, b, c, d = max(j - h, 0), min(j + h + 1, fine.shape[0]), max(i - h, 0), min(i + h + 1, fine.shape[1])
            L = fine[a:b, c:d].astype(np.float64)
            F = spill_levels(seen[a:b, c:d].astype(np.float64)[None], held[a:b, c:d][None])[0]
            new = np.where(held[a:b, c:d], L, np.maximum(L, F - PIT_KEEP))
            moved = new - L
            if (moved > 0.01).any():
                report["filled"] += 1
                report["points"] += int((moved > 0.01).sum())
                report["most"] = round(max(report["most"], float(moved.max())), 2)
                fine[a:b, c:d] = new.astype(fine.dtype)
                if sheet is not None:
                    seen[a:b, c:d] = np.where(water[a:b, c:d], np.maximum(fine[a:b, c:d], sheet[a:b, c:d].astype(fine.dtype)), fine[a:b, c:d])
    return report


def straight_banks(fine, box, plates, per_cell=8):
    """Where a lake shows its rooms' cells: the points along the open sides of the water rooms' cells (a side no other water room shares)
    where the land just outside stands under the room's water level, so that the water's sheet ends on the cell line. Returns
    (points, of points) over every open side."""
    water = {(int(round(p["c"][0])), int(round(p["c"][1]))): p["water"] for p in plates.values() if "water" in p}
    under = total = 0
    for (x, y), level in water.items():
        i0, j0 = (x - box["west"]) * per_cell, (box["north"] - y) * per_cell
        for dx, dy, at in ((1, 0, (slice(j0, j0 + per_cell), i0 + per_cell)), (-1, 0, (slice(j0, j0 + per_cell), i0 - 1)),
                           (0, 1, (j0 - 1, slice(i0, i0 + per_cell))), (0, -1, (j0 + per_cell, slice(i0, i0 + per_cell)))):
            if (x + dx, y + dy) in water:
                continue
            side = np.asarray(fine[at], np.float64)
            under += int((side < level - 0.05).sum())
            total += side.size
    return under, total


def world_rows(folder, fine, reach=NEAR_REACH, loaded=None):
    """judged() of both rules on a baked world folder (surface.json's plates, heights.json's cores, water.bin, side_probes.json) and its
    fine grid; None without a surface."""
    if loaded is not None:
        world = loaded["world"]
        surface = world.get("surface")
        if not surface:
            return None
        surface_doc = loaded["surface"]
        fine = np.asarray(fine)
        wet = loaded["wet"]
        heights_doc = loaded["heights"]
        cores = [r["core"] for r in heights_doc["rooms"].values() if r.get("core")] if heights_doc else []
        facts = loaded["facts"]
        bodies = loaded["bodies"]
    else:
        with open(os.path.join(folder, "world.json")) as handle:
            world = json.load(handle)
        surface = world.get("surface")
        if not surface:
            return None
        with open(os.path.join(folder, surface["document"])) as handle:
            surface_doc = json.load(handle)
        fine = np.asarray(fine)
        runs = read_runs(folder)
        wet = None if runs is None else runs_mask(runs, fine.shape)
        cores = []
        if os.path.exists(os.path.join(folder, "heights.json")):
            with open(os.path.join(folder, "heights.json")) as handle:
                cores = [r["core"] for r in json.load(handle)["rooms"].values() if r.get("core")]
        facts = []
        if os.path.exists(os.path.join(folder, "side_probes.json")):
            with open(os.path.join(folder, "side_probes.json")) as handle:
                facts = json.load(handle).get("facts", [])
        from bake.land import landform_field
        bodies = landform_field.load(folder)
    plates = surface_doc["plates"]
    plates = {k: p for k, p in plates.items() if p.get("kind") != "bridge" and not is_deck(p) and not p.get("afloat")}
    cells = {(int(round(p["c"][0])), int(round(p["c"][1]))) for p in plates.values()}
    held = held_mask(fine.shape, world["box"], plates, cores, wet)
    land = {k: p for k, p in plates.items() if "water" not in p}
    from bake.land import landform_field
    canyon = landform_field.canyon_rooms(bodies)
    decks = surface_doc["plates"]
    gorges = [(t["gorge"]["deck"], *decks[str(t["gorge"]["deck"])]["c"]) for t in bodies.canyons
              if t.get("gorge") and str(t["gorge"]["deck"]) in decks]
    return basins(judged(hollows(fine, world["box"], cells, held), ringed(fine, world["box"], land), plates, facts, reach, canyon, gorges), fine, world["box"])


def main(argv):
    """python3 -m bake.land.pits WORLD_DIR [--all]: the hollows among the rooms and the ringed stands of a bake, the unsaid ones (all with
    --all). Exit 1 when any is unsaid."""
    from bake.shared import land_samples
    rows = world_rows(argv[0], land_samples.load_fine(argv[0]))
    bad = [r for r in rows if not r["justified"]]
    print("pits: %d hollows among the rooms (deeper than %.1f within %.1f cells) and %d ringed stands; %d unsaid, %d justified by the words"
          % (sum(r["kind"] == "hollow" for r in rows), PIT_DEPTH, PIT_REACH, sum(r["kind"] == "ringed" for r in rows), len(bad),
             len(rows) - len(bad)))
    for r in (rows if "--all" in argv else bad)[:200]:
        print("  %-6s (%7.2f, %7.2f) %5.1f  %s  rooms %s" % (r["kind"], r["x"], r["y"], r["depth"], r["why"], ",".join(r["rooms"])))
    return 1 if bad else 0


if __name__ == "__main__":
    import sys
    sys.exit(main(sys.argv[1:]))
