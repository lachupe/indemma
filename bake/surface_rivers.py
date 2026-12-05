"""The surface's rivers finished on the whole grid and the FLOW exits drained (no water rising downstream).

Moved verbatim from tools/surface_bake.py (docs/tasks/optimize/PLAN.md B5), which re-exports every name."""
from __future__ import annotations

import math

import numpy as np

from bake.common import log
from bake import ctx, land_mask, surface_pieces, valleys
from bake.ctx import point_cell
from bake.grid import FINE
from bake.surface_plates import plate_sd
from bake.surface_recipe import CUT_GRADE, UNIT
from bake.surface_window import bilinear_pts, objects_for_window, raster_corridors, raster_plates, window_B


def held_skirt(held, grade, reach=24):
    """The least land round held heights (-inf elsewhere): each held point's height falling `grade` a unit with the distance (an 8-neighbour
    chamfer, `reach` points at most)."""
    out = held.astype(np.float64).copy()
    d1, d2 = grade * UNIT, grade * UNIT * math.sqrt(2.0)
    for _ in range(reach):
        p = np.pad(out, 1, constant_values=-np.inf)
        H, W = out.shape
        nxt = out.copy()
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if dy == 0 and dx == 0:
                    continue
                nxt = np.maximum(nxt, p[1 + dy:1 + dy + H, 1 + dx:1 + dx + W] - (d2 if dy and dx else d1))
        if np.array_equal(nxt, out):
            break
        out = nxt
    return out


def finish_rivers(C, h, pieces=None):
    """Hand courses: the bed never rises downstream (a running minimum), a canyon cuts the land beside it (surface.md 2.2); in place on h (global
    float32), course after course (_finish_course()). Returns one report row per course. `pieces` (surface_pieces.Pieces): a course without a
    canyon is a piece (kind RIVER, key its id) of the hash of what it reads (_course_digest()): a course whose inputs hash the same takes its
    land from the piece (FEAT.517 B1); a canyon's course reads the plates along its whole path and is made every time."""
    import json
    report = []
    keep = None
    kept, code = (pieces.kept(surface_pieces.RIVER), surface_pieces.code_of("bake.surface_rivers")) if pieces is not None else (None, None)
    for rv in C.rivers:
        digest = key = None
        if kept is not None and not rv.get("canyon"):
            if keep is None:
                keep = valleys.near_rooms((C.rows, C.columns), C.box, valleys.room_cells_of(C))
            Y0, Y1, X0, X1 = win = _course_window(C, rv)
            digest, key = _course_digest(C, h, rv, keep, win, code, pieces), str(rv["id"])
            got = surface_pieces.unwrap(kept.get(key), digest)
            if got is not None:
                n = int(np.frombuffer(got, "<i8", 1, 0)[0])
                report.append(json.loads(got[8:8 + n].decode()))
                h[Y0:Y1, X0:X1] = np.frombuffer(got, "<f4", (Y1 - Y0) * (X1 - X0), 8 + n).reshape(Y1 - Y0, X1 - X0)
                rv["canyon_used"] = None
                pieces.live_key(surface_pieces.RIVER, key)
                continue
        row, keep = _finish_course(C, h, rv, keep)
        report.append(row)
        if digest is not None:
            text = json.dumps(row).encode()        # (its keys in their order: the report is written as it is)
            pieces.put(surface_pieces.RIVER, key, surface_pieces.wrap(digest, np.array([len(text)], "<i8").tobytes() + text
                                                                      + np.ascontiguousarray(h[Y0:Y1, X0:X1], "<f4").tobytes()))
    return report


def _course_window(C, rv):
    """The points a course without a canyon reads and writes (its cut's window and gentle_bank()'s), (Y0, Y1, X0, X1)."""
    path = rv["dense"]
    pad = max(int(math.ceil(valleys.LIMIT / UNIT)) + 2, 7)
    return (max(int(path[:, 1].min() - pad), 0), min(int(path[:, 1].max() + pad + 1), C.rows),
            max(int(path[:, 0].min() - pad), 0), min(int(path[:, 0].max() + pad + 1), C.columns))


def _course_digest(C, h, rv, keep, win, code, pieces):
    """The hash of what _finish_course() reads for a course without a canyon: the course, the land and the rooms' keep over its window, and
    for the window the plates, corridors (their indexes and values), the land under them (window_B()) and the hand courses near it (the
    plates' river_distance())."""
    Y0, Y1, X0, X1 = win
    hx = surface_pieces.Hasher(code, C.box, C.rows, C.columns, win)
    hx.value(rv)
    hx.array(h[Y0:Y1, X0:X1])
    hx.array(keep[Y0:Y1, X0:X1])
    hx.text(surface_pieces.objects_digest(C, objects_for_window(C, win), pieces))
    B, wet, _ = window_B(C, *win)
    hx.array(B)
    hx.array(wet)
    hx.value([(r["bbox"], r["dense"]) for r in C.rivers
              if not (r["bbox"][2] < X0 - 4 or r["bbox"][0] > X1 + 3 or r["bbox"][3] < Y0 - 4 or r["bbox"][1] > Y1 + 3)])
    return hx.hexdigest()


def _finish_course(C, h, rv, keep):
    """One hand course of finish_rivers(), in place on h: (its report row, the rooms' keep of gentle_bank())."""
    path = rv["dense"].copy()
    canyon = dict(rv["canyon"]) if rv.get("canyon") else None
    if canyon and "bed0" not in canyon:
        lake = C.lakes.get(rv.get("from_lake"))
        levels = [C.plate_by_id[m]["f"] for m in (lake["rooms"] if lake else []) if m in C.plate_by_id]
        canyon["bed0"] = min(levels) if levels else float(bilinear_pts(h, path[:1])[0])
    rv["canyon_used"] = canyon
    end_plate = None
    if canyon:
        for k in range(8, len(path)):
            x, y = point_cell(path[k, 0], path[k, 1])
            hit = None
            for rid in C.index.near(x, y, 0):
                p = C.plate_by_id.get(rid)
                if p and p["kind"] != "bridge":
                    dx, dy = (path[k, 0] - p["ci"]) * UNIT, -(path[k, 1] - p["cj"]) * UNIT
                    if float(plate_sd(p, np.array([dx]), np.array([dy]))[0]) <= 0:
                        hit = p
            if hit is not None:
                path = path[:k + 1]
                end_plate = hit["f"]
                break
    before = bilinear_pts(h, path)
    if canyon:
        level = np.minimum.accumulate(np.minimum(canyon["bed0"], before - canyon["depth"]))
        level = np.maximum(level, end_plate if end_plate is not None else before[-1])
    else:
        level = np.minimum.accumulate(before)
    rise_before = float(np.max(before - np.minimum.accumulate(before)))
    hw = rv.get("width", 0.5) * 16.0 / 2.0
    X0, X1 = max(int(path[:, 0].min() - 6), 0), min(int(path[:, 0].max() + 7), C.columns)
    Y0, Y1 = max(int(path[:, 1].min() - 6), 0), min(int(path[:, 1].max() + 7), C.rows)
    win = (Y0, Y1, X0, X1)
    idx = objects_for_window(C, win)
    B, wet, _ = window_B(C, *win)
    owner, _, _, _ = raster_plates(C, win, idx["plates"], B, wet)
    ctarget, _ = raster_corridors(C, win, idx["corridors"], owner)
    X, Y = np.meshgrid(np.arange(X0, X1), np.arange(Y0, Y1))
    P = np.stack([X.ravel(), Y.ravel()], 1).astype(np.float64)
    thin = path[::2]
    d2 = np.full(len(P), np.inf)
    kk = np.zeros(len(P), np.int64)
    for s in range(0, len(thin), 200):
        part = thin[s:s + 200]
        dd = np.hypot(P[:, None, 0] - part[None, :, 0], P[:, None, 1] - part[None, :, 1])
        m = dd.min(1)
        better = m < d2
        kk = np.where(better, dd.argmin(1) + s, kk)
        d2 = np.minimum(d2, m)
    dm = d2 * UNIT
    lv = level[::2][kk]
    if canyon:
        bank = lv + canyon["wall"] * np.maximum(dm - canyon["half"], 0.0)
    else:
        bank = lv + 0.35 * np.maximum(dm - 2.0, 0.0)
    sub = h[Y0:Y1, X0:X1].ravel()
    free = (owner.ravel() < 0) & np.isnan(ctarget.ravel()) & (dm <= (hw + 8.0 if not canyon else 40.0))
    # the land falls from the rooms' plates and walks to the canyon in a steep slope (CUT_GRADE), not in faces round them: a canyon
    # carved round the held points left them standing as pillars and blades (the user, 2026-10-18: 8260 "very peaky rooms", the
    # fins of the 8698 / 8087 gorge); the bed itself (its half width and a unit) is the canyon's
    held = np.where(owner >= 0, h[Y0:Y1, X0:X1], np.where(~np.isnan(ctarget), h[Y0:Y1, X0:X1], -np.inf))
    skirt = held_skirt(held, CUT_GRADE)
    bed_core = (dm <= (canyon["half"] if canyon else 2.0) + 1.0)
    bank = np.where(bed_core, bank, np.maximum(bank, skirt.ravel()))
    land_mask.write(h, np.minimum(sub, bank).reshape(X.shape), free.reshape(X.shape), win=(Y0, Y1, X0, X1),
                    keep=(owner >= 0) | ~np.isnan(ctarget))
    if not canyon:      # then the gentle bank away from the rooms (FIX.372, bake/valleys.py), the cut above left as it was
        keep = gentle_bank(C, h, path, level, keep)
    after = bilinear_pts(h, path)
    row = {"id": rv["id"], "bed_start": round(float(level[0]), 2), "bed_end": round(float(level[-1]), 2), "max_rise_before": round(rise_before, 2),
                   "max_rise_after": round(float(np.max(after - np.minimum.accumulate(after))), 2), "canyon": bool(canyon)}
    return row, keep


def gentle_bank(C, h, path, level, keep=None):
    """A hand course's gentle bank (bake/valleys.py profile()), in place on h: the land within valleys.LIMIT of its line let down to its bed
    `level` (per point of `path`) by valleys.SLOPE a unit, off the rooms' plates and walked corridors and off the land within
    valleys.ROOM_KEEP of a room's cell (`keep`, made once and returned: the rooms shape that land, finish_rivers()' own cut stands there)."""
    if keep is None:
        keep = valleys.near_rooms((C.rows, C.columns), C.box, valleys.room_cells_of(C))
    pad = int(math.ceil(valleys.LIMIT / UNIT)) + 2
    X0, X1 = max(int(path[:, 0].min() - pad), 0), min(int(path[:, 0].max() + pad + 1), C.columns)
    Y0, Y1 = max(int(path[:, 1].min() - pad), 0), min(int(path[:, 1].max() + pad + 1), C.rows)
    away = ~keep[Y0:Y1, X0:X1]
    if not away.any():
        return keep
    win = (Y0, Y1, X0, X1)
    idx = objects_for_window(C, win)
    B, wet, _ = window_B(C, *win)
    owner, _, _, _ = raster_plates(C, win, idx["plates"], B, wet)
    ctarget, _ = raster_corridors(C, win, idx["corridors"], owner)
    X, Y = np.meshgrid(np.arange(X0, X1), np.arange(Y0, Y1))
    P = np.stack([X.ravel(), Y.ravel()], 1).astype(np.float64)
    thin = path[::2]
    d2 = np.full(len(P), np.inf)
    kk = np.zeros(len(P), np.int64)
    for s in range(0, len(thin), 200):
        part = thin[s:s + 200]
        dd = np.hypot(P[:, None, 0] - part[None, :, 0], P[:, None, 1] - part[None, :, 1])
        m = dd.min(1)
        better = m < d2
        kk = np.where(better, dd.argmin(1) + s, kk)
        d2 = np.minimum(d2, m)
    dm = d2 * UNIT
    sub = h[Y0:Y1, X0:X1].ravel()
    free = away.ravel() & (owner.ravel() < 0) & np.isnan(ctarget.ravel()) & (dm <= valleys.LIMIT)
    land_mask.write(h, np.minimum(sub, valleys.profile(sub, level[::2][kk], dm, 2.0)).reshape(X.shape), free.reshape(X.shape),
                    win=(Y0, Y1, X0, X1), keep=(owner >= 0) | ~np.isnan(ctarget))
    return keep


def _drain_bump():
    t = (np.arange(FINE) + 0.5) / FINE
    w = np.sin(np.pi * t) ** 2
    return np.outer(w, w)


def _held_cell(C, j0, i0):
    """The held (plate or walked-corridor) points of the one-cell window at row j0, column i0."""
    win = (j0, j0 + FINE, i0, i0 + FINE)
    idx = objects_for_window(C, win)
    B, wet, _ = window_B(C, *win)
    owner, _, _, _ = raster_plates(C, win, idx["plates"], B, wet)
    ctarget, _ = raster_corridors(C, win, idx["corridors"], owner)
    return (owner >= 0) | ~np.isnan(ctarget)


def _held_of(C, _shared, cell):
    return _held_cell(C, *cell)


def drain_flows(C, h, say=log, pieces=None):
    """After the solve and the detail: no water rises downstream. For every FLOW exit between two plated rooms in different cells, the mean of the downstream cell's
    points (what height.bin and the rivers' check read) is brought to at most the upstream cell's mean + 0.05, by letting down the points of that cell that
    are neither plates nor corridors (a floor is never moved). Passes repeat until none rises. Returns {"pairs", "lowered_cells", "residual", "unfixable"}.

    Network by network (the exits joined by the cells they share; no network reads or writes another's cells), each pass in the exits'
    order, until a pass moves nothing (or 40 passes): a network's land is its own, whatever the others do. `pieces` (surface_pieces.Pieces): a network is a piece (kind DRAIN, key its first exit)
    of the hash of what it reads (_network_digest()): a network whose inputs hash the same takes its cells from the piece (FEAT.517 B1)."""
    import json
    pairs = []
    for rid, r in C.rooms.items():
        for direction, targets, flags in r["exits"]:
            if "FLOW" in flags and direction in ("north", "east", "south", "west"):
                for t in targets:
                    if t in C.rooms and t != rid:
                        pairs.append((rid, t))
    pairs = sorted(set(pairs), key=lambda p: (int(p[0]), int(p[1])))

    def cell_block(rid):
        r = C.rooms[rid]
        cx, cy = r["cell"] if r.get("cell") and r["cell"][0] is not None else (int(math.floor(r["cx"] + 0.5)), int(math.floor(r["cy"] + 0.5)))
        i0, j0 = (cx - C.box["west"]) * FINE, (C.box["north"] - cy) * FINE
        return (cx, cy), j0, i0
    networks = _networks(pairs, cell_block)
    kept, code = (pieces.kept(surface_pieces.DRAIN), surface_pieces.code_of("bake.surface_rivers")) if pieces is not None else (None, None)
    lowered, worst_all, todo = set(), 0.0, []
    for net in networks:
        key = digest = None
        if kept is not None:
            digest, key = _network_digest(C, h, net, cell_block, code, pieces), "%s>%s" % net[0]
            got = surface_pieces.unwrap(kept.get(key), digest)
            if got is not None:
                n = int(np.frombuffer(got, "<i8", 1, 0)[0])
                doc = json.loads(got[8:8 + n].decode())
                at = 8 + n
                for cx, cy in doc["cells"]:
                    j0, i0 = (C.box["north"] - cy) * FINE, (cx - C.box["west"]) * FINE
                    h[j0:j0 + FINE, i0:i0 + FINE] = np.frombuffer(got, "<f4", FINE * FINE, at).reshape(FINE, FINE)
                    at += 4 * FINE * FINE
                lowered.update(tuple(c) for c in doc["lowered"])
                worst_all = max(worst_all, doc["worst"])
                pieces.live_key(surface_pieces.DRAIN, key)
                continue
        todo.append((net, key, digest))
    # the held cells, which read the context and not h: raster them ahead over the workers (the cells the passes below ask for are among
    # them; one rastered and not asked for is no harm), then free_of() is a lookup
    cells = {}
    for net, _key, _digest in todo:
        for _up, down in net:
            cell, j0, i0 = cell_block(down)
            cells.setdefault(cell, (j0, i0))
    order = sorted(cells)
    protected = dict(zip(order, ctx.pmap_shared(_held_of, [cells[c] for c in order], ctx.machine_workers()))) if len(order) >= 8 else {}

    def free_of(rid):
        cell, j0, i0 = cell_block(rid)
        if cell not in protected:
            protected[cell] = _held_cell(C, j0, i0)
        # (a lone free point between held ones took the whole let down alone: a pit one point wide, FEAT.517 needles)
        return land_mask.clean(~protected[cell], keep=protected[cell])
    for net, key, digest in todo:
        mine, worst = _drain_network(C, h, net, cell_block, free_of)
        lowered |= mine
        worst_all = max(worst_all, worst)
        if digest is not None:
            down = sorted({cell_block(d)[0] for u, d in net if cell_block(u)[0] != cell_block(d)[0]})
            text = json.dumps({"cells": [list(c) for c in down], "lowered": sorted(list(c) for c in mine), "worst": worst}).encode()
            blocks = [np.ascontiguousarray(h[j0:j0 + FINE, i0:i0 + FINE], "<f4").tobytes()
                      for j0, i0 in (((C.box["north"] - cy) * FINE, (cx - C.box["west"]) * FINE) for cx, cy in down)]
            pieces.put(surface_pieces.DRAIN, key, surface_pieces.wrap(digest, np.array([len(text)], "<i8").tobytes() + text + b"".join(blocks)))
    return {"pairs": len(pairs), "lowered_cells": len(lowered), "residual": round(max(worst_all, 0.0), 3)}


def _networks(pairs, cell_block):
    """The FLOW exits (in their order) as networks: exits sharing a cell (up or down) are one network; an exit within one cell drains nothing
    and is left out. Each network's exits in the order given, the networks by their first exit."""
    parent = {}

    def find(c):
        while parent.setdefault(c, c) != c:
            parent[c] = parent[parent[c]]
            c = parent[c]
        return c
    live = [(u, d) for u, d in pairs if cell_block(u)[0] != cell_block(d)[0]]
    for u, d in live:
        a, b = find(cell_block(u)[0]), find(cell_block(d)[0])
        if a != b:
            parent[b] = a
    out = {}
    for u, d in live:
        out.setdefault(find(cell_block(u)[0]), []).append((u, d))
    return sorted(out.values(), key=lambda net: (int(net[0][0]), int(net[0][1])))


def _network_digest(C, h, net, cell_block, code, pieces):
    """The hash of what a network's passes read: its exits, their rooms' cells and the downstream floors, the land of every cell it touches,
    and for each downstream cell what its held points are rastered from (_held_cell(): the plates and corridors of its window, the land
    under them)."""
    hx = surface_pieces.Hasher(code, C.box, C.rows, C.columns)
    cells = set()
    for up, down in net:
        cu, cd = cell_block(up)[0], cell_block(down)[0]
        hx.value((up, down, cu, cd, C.rooms[down]["f"]))
        cells.update((cu, cd))
    for cx, cy in sorted(cells):
        j0, i0 = (C.box["north"] - cy) * FINE, (cx - C.box["west"]) * FINE
        hx.array(h[j0:j0 + FINE, i0:i0 + FINE])
    for cx, cy in sorted({cell_block(d)[0] for _u, d in net}):
        j0, i0 = (C.box["north"] - cy) * FINE, (cx - C.box["west"]) * FINE
        win = (j0, j0 + FINE, i0, i0 + FINE)
        hx.text(surface_pieces.objects_digest(C, objects_for_window(C, win), pieces))
        B, wet, _ = window_B(C, *win)
        hx.array(B)
        hx.array(wet)
        hx.value([(r["bbox"], r["dense"]) for r in C.rivers
                  if not (r["bbox"][2] < i0 - 4 or r["bbox"][0] > i0 + FINE + 3 or r["bbox"][3] < j0 - 4 or r["bbox"][1] > j0 + FINE + 3)])
    return hx.hexdigest()


def _drain_network(C, h, net, cell_block, free_of):
    """drain_flows()' passes over one network, in place on h: (the cells let down, the last pass's worst rise left)."""
    lowered = set()
    worst = 0.0
    for _ in range(40):
        worst, moved = 0.0, False
        for up, down in net:
            cu, ju, iu = cell_block(up)
            cd, jd, id_ = cell_block(down)
            if cu == cd:
                continue
            m_up = float(h[ju:ju + FINE, iu:iu + FINE].mean())
            blk = h[jd:jd + FINE, id_:id_ + FINE]
            rise = float(blk.mean()) - m_up - 0.05
            if rise <= 0:
                continue
            free = free_of(down)
            n = int(free.sum())
            if n == 0:
                worst = max(worst, rise)
                continue
            floor = C.rooms[down]["f"]
            # let down most in the cell's middle and nothing at its lines (a bump, not the cell's square: a square pit with a strip left
            # standing beside a cut was a blade, review 2026-10-18 point 23)
            wb = _drain_bump() * free
            delta = rise * FINE * FINE / max(float(wb.sum()), 1e-6) * wb
            new = np.where(free, np.maximum(blk - delta, min(floor - 3.0, float(blk.min()))), blk)
            blk = blk.copy()
            land_mask.write(h, new, free, win=(jd, jd + FINE, id_, id_ + FINE), keep=~free)
            new = h[jd:jd + FINE, id_:id_ + FINE]
            moved = moved or bool((new != blk).any())
            lowered.add(cd)
            worst = max(worst, rise - (float(blk.mean()) - float(new.mean())))
        # done when a pass moved nothing: a pass that let a cell down can leave an exit before it rising again (its upstream cell let down
        # after it was read); the old stop (no rise left in the pass) depended on whether another network still ran
        if not moved:
            break
    return lowered, worst
