#!/usr/bin/env python3
"""Water moves CLI (FIX.295): python3 -m bake.tools.water_moves [--folder data/world] [--top 12] [--json]

What the channels' new line does to the fixed things of a baked world, before anybody bakes: the channels of the rooms of water are
rebuilt from the baked rooms and plates, straight as they were and bent as bake/planes/channel_meander.py lays them now, and the
difference of the two is laid on the baked water. A bridge, ford, swim way, boat, mill, dock, shore stair, falls lip, road room or
dry room offends where the water under it changes, or the water beside it moves by more than one point."""
import argparse
import collections
import json
import os
import sys

import numpy as np

from bake.land.water_links import water_links
from bake.planes import channel_meander as cm
from bake.planes import planes_faces as pf
from bake.planes.deck_ends import deck_end_mask, deck_ends
from bake.shared import world_io
from bake.shared.common import PROJECT
from bake.shared.grid import FINE, UNIT, shift
from bake.shared.paths import read_json
from bake.water import water_verdict
from bake.water.deck_plates import _points_of, _rect, decks_of
from bake.water.water_joins import fall_links

BAND = 512
MARGIN = 40
LOOK = 9
WET_SHARE = 0.15
STAIRS = ("stairs", "winding")
STRAIGHT_RUN = 8


class Baked:
    def __init__(self, folder):
        meta = read_json(os.path.join(folder, "world.json"))
        self.box = meta["box"]
        self.shape = (meta["height_fine"]["height"], meta["height_fine"]["width"])
        self.wet = world_io.runs_labels(world_io.read_runs(folder), self.shape) > 0
        self.water = read_json(os.path.join(folder, "water.json"))
        self.rooms = read_json(os.path.join(folder, "rooms.json.gz"))["rooms"]
        self.plates = read_json(os.path.join(folder, "surface.json"))["plates"]
        self.cores = {i: r["core"] for i, r in read_json(os.path.join(folder, "heights.json"))["rooms"].items() if r.get("core")}
        level = {r["id"]: r["level"] for r in self.water["reaches"]}
        self.levels = {i: level[n] for i, n in self.water["rooms"].items() if n in level and i in self.plates and i in self.rooms}

    def pt(self, x, y):
        return (x - self.box["west"] + 0.5) * FINE - 0.5, (self.box["north"] + 0.5 - y) * FINE - 0.5


def segments(world):
    """The rooms' channels as planes_faces.carve_and_fill() lays them: between the plates of rooms of water joined by a compass exit,
    through a bridge, or by a fall."""
    lvl, rooms, plates = world.levels, world.rooms, world.plates
    canyon = {i for i in lvl if pf.CANYON_WORDS.search(rooms[i].get("text") or "")}
    centre = {i: world.pt(*plates[i]["c"]) for i in lvl}

    def channel(i):
        usual = pf.CHANNEL.get(rooms[i].get("floor_terrain"), pf.CHANNEL["WATER"])
        return pf.CANYON if i in canyon else usual

    def radius(i):
        return float(np.mean(plates[i]["rim"])) / UNIT

    def pair(a, b):
        up, dn = (a, b) if lvl[a] >= lvl[b] else (b, a)
        return (centre[up], centre[dn], lvl[up], lvl[dn], radius(up), radius(dn), channel(dn), (up, dn))

    segs, seen = [], set()
    for a in lvl:
        for way, leave in rooms[a]["exits"].items():
            for b in leave.get("targets") or ():
                if way in ("north", "east", "south", "west") and b in lvl and (a, b) not in seen and (b, a) not in seen \
                        and max(abs(plates[a]["c"][k] - plates[b]["c"][k]) for k in (0, 1)) <= 2.5:
                    seen.add((a, b))
                    segs.append(pair(a, b))

    def rect(i):
        x, y = plates[i]["c"]
        return {"rect": (x - 0.5, y - 0.5, 1.0, 1.0), "cx": float(x), "cy": float(y)}

    decks = {i: rect(i) for i, p in plates.items() if p.get("kind") == "bridge"}
    joins, nodes = water_links({i: rect(i) for i in lvl}, decks)[1:]
    for bid, near in sorted(nodes.items(), key=lambda kv: int(kv[0])):
        mid = world.pt(decks[bid]["cx"], decks[bid]["cy"])
        segs += [(centre[a], mid, lvl[a], lvl[a], radius(a), 0.0, channel(a), (a, a)) for a in near if a in lvl]
    drops = set(fall_links([{"top": a, "foot": b} for a, b, _f in fall_rooms(world)], lvl))
    segs += [pair(a, b) for a, b in sorted(joins) + sorted(drops) if (a, b) not in seen and (b, a) not in seen]
    return segs


def fall_rooms(world):
    """[(top room, foot room, fall)] each baked fall with the rooms of water of its two reaches that lie nearest its lip."""
    reach = collections.defaultdict(list)
    for i, n in world.water["rooms"].items():
        if i in world.levels:
            reach[n].append(i)
    out = []
    for fall in world.water.get("falls") or ():
        if fall.get("lip") and reach[fall.get("upper")] and reach[fall.get("lower")]:
            mid = np.mean(fall["lip"], axis=0)
            ends = [min(reach[fall[k]], key=lambda i: float(np.hypot(*(np.array(world.pt(*world.plates[i]["c"])) - mid))))
                    for k in ("upper", "lower")]
            out.append((ends[0], ends[1], fall))
    return out


def held_land(world, y0, y1):
    """The dry rooms' cores of rows y0..y1, which a channel leaves alone unless the river runs through them."""
    held = np.zeros((y1 - y0, world.shape[1]), bool)
    for i, (i0, i1, j0, j1) in world.cores.items():
        if i not in world.levels and world.plates.get(i, {}).get("kind") != "bridge" and j1 >= y0 and j0 < y1:
            held[max(j0 - y0, 0):j1 + 1 - y0, i0:i1 + 1] = True
    return held


def fixed_points(world, y0, y1):
    """The two masks of rows y0..y1 the stage gives bend_share(): the dry rooms' cores with their DRY_CORE_BERTH and the decks' ends,
    and the bridges' decks."""
    near = held_land(world, y0, y1)
    for _ in range(pf.DRY_CORE_BERTH):
        near = near | shift(near, 1, 0) | shift(near, -1, 0) | shift(near, 0, 1) | shift(near, 0, -1)
    window = {"west": world.box["west"], "north": world.box["north"] - y0 / FINE}
    decks = np.zeros(near.shape, bool)
    for _pid, kind, _top, plate in decks_of(world.plates):
        if kind == "bridge":
            j0, j1, i0, i1 = _points_of(_rect(plate), window, near.shape)
            decks[j0:max(j1, j0), i0:max(i1, i0)] = True
    return near | deck_end_mask(world.plates, window, near.shape), decks


def water_of(world, segs, y0, y1, bent):
    """The water the channels `segs` alone would lay on rows y0..y1: their tubes off the held land, the rooms' discs, and the closing."""
    H, W = y1 - y0, world.shape[1]
    best = np.full((H, W), np.inf, np.float32)
    half = np.zeros((H, W), np.float32)
    bank = np.zeros((H, W), np.float32)
    seg_at = np.full((H, W), -1, np.int32)
    rpt = int(pf.CHANNEL_REACH / UNIT) + 2
    share = cm.bend_share((H, W), segs, *fixed_points(world, y0, y1), y0, 0) if bent else None
    for n, seg in enumerate(segs):
        a = np.array(seg[0]) - (0.0, y0)
        b = np.array(seg[1]) - (0.0, y0)
        xa, xb = max(int(min(a[0], b[0])) - rpt, 0), min(int(max(a[0], b[0])) + rpt + 2, W)
        ya, yb = max(int(min(a[1], b[1])) - rpt, 0), min(int(max(a[1], b[1])) + rpt + 2, H)
        if xa >= xb or ya >= yb:
            continue
        if bent:
            X, Y = cm.meander_points(xa, xb, ya, yb, y0, 0, seg, world.levels, share)
        else:
            Y, X = np.mgrid[ya:yb, xa:xb].astype(np.float64)
        ab = b - a
        s = np.clip(((X - a[0]) * ab[0] + (Y - a[1]) * ab[1]) / max(float((ab ** 2).sum()), 1e-9), 0, 1)
        dd = np.hypot(X - (a[0] + s * ab[0]), Y - (a[1] + s * ab[1])) * UNIT
        view = best[ya:yb, xa:xb]
        take = dd < view
        view[take] = dd[take]
        half[ya:yb, xa:xb][take] = seg[6][0]
        bank[ya:yb, xa:xb][take] = seg[6][2]
        seg_at[ya:yb, xa:xb][take] = n
    has = np.isfinite(best)
    half = pf.channel_half(half, bank, y0, 0, np.where(has, water_verdict.CHANNEL_HALF, 0.0))
    held = held_land(world, y0, y1)
    wet = has & (best <= half) & (~held | (best <= pf.RIVER_THROUGH))
    for i in world.levels:
        ci, cj = world.pt(*world.plates[i]["c"])
        r = int(pf.STAND_DISC) + 1
        ys, xs = slice(max(int(cj) - r - y0, 0), max(int(cj) + r + 2 - y0, 0)), slice(max(int(ci) - r, 0), int(ci) + r + 2)
        jj, ii = np.mgrid[ys.indices(H)[0]:ys.indices(H)[1], xs.indices(W)[0]:xs.indices(W)[1]]
        wet[ys, xs] |= (ii - ci) ** 2 + (jj + y0 - cj) ** 2 <= pf.STAND_DISC ** 2
    for turn in range(6):
        add = np.zeros((H, W), bool)
        pairs = cm.closing_pairs(segs, seg_at, world.levels, turn > 0, share) if bent else [(dy, dx, np.False_) for dy, dx in cm.PAIRS]
        for dy, dx, own in pairs:
            one = np.zeros((H, W), bool)
            other = np.zeros((H, W), bool)
            for k in range(1, pf.CLOSE_REACH + 1):
                one |= shift(wet, dy * k, dx * k)
                other |= shift(wet, -dy * k, -dx * k)
            add |= one & other & ~own
        add &= ~wet & ~held
        if not add.any():
            break
        wet |= add
    if bent:
        wet |= cm.specks(wet) & ~held & ~fixed_points(world, y0, y1)[0]
    return wet


def predicted(world):
    """The baked water with the difference of the bent and the straight channels laid on it and its specks closed; with it the
    two channel waters by themselves, straight and bent."""
    segs = segments(world)
    out = world.wet.copy()
    straight, winding = np.zeros(world.shape, bool), np.zeros(world.shape, bool)
    H = world.shape[0]
    for top in range(0, H, BAND):
        y0, y1 = max(top - MARGIN, 0), min(top + BAND + MARGIN, H)
        keep = slice(top - y0, min(top + BAND, H) - y0)
        near = [s for s in segs if min(s[0][1], s[1][1]) < y1 + MARGIN and max(s[0][1], s[1][1]) >= y0 - MARGIN]
        if not near:
            continue
        old = water_of(world, near, y0, y1, False)[keep]
        new = water_of(world, near, y0, y1, True)[keep]
        rows = slice(top, min(top + BAND, H))
        out[rows] = (world.wet[rows] | (new & ~old)) & ~(old & ~new)
        straight[rows], winding[rows] = old, new
    out |= open_specks(world, out, lambda y0, y1: fixed_points(world, y0, y1)[0])
    return out, straight, winding


def open_specks(world, wet, held):
    """channel_meander.specks() of the whole map, a band at a time, off the points `held`(y0, y1) holds in rows y0..y1."""
    H = world.shape[0]
    left = np.zeros(world.shape, bool)
    for top in range(0, H, BAND):
        y0, y1 = max(top - MARGIN, 0), min(top + BAND + MARGIN, H)
        rows = slice(top, min(top + BAND, H))
        left[rows] = (cm.specks(wet[y0:y1]) & ~held(y0, y1))[top - y0:rows.stop - y0]
    return left


def speck_count(world, wet):
    """How many shut-in dry pieces of a few points off the dry rooms' cores the water `wet` leaves."""
    left = open_specks(world, wet, lambda y0, y1: held_land(world, y0, y1))
    pieces, seen = 0, set()
    for j, i in zip(*np.nonzero(left), strict=True):
        if (j, i) in seen:
            continue
        pieces, stack = pieces + 1, [(j, i)]
        seen.add((j, i))
        while stack:
            y, x = stack.pop()
            for p in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if p not in seen and p[0] < left.shape[0] and p[1] < left.shape[1] and left[p]:
                    seen.add(p)
                    stack.append(p)
    return pieces


def footprints(world):
    """{kind: [(label, rows, columns)]}: the points of every fixed thing."""
    out = collections.defaultdict(list)
    lvl, rooms = world.levels, world.rooms
    ends_of = {tuple(_rect(p)): pid for pid, kind, _top, p in decks_of(world.plates) if kind == "bridge"}

    def box_points(i):
        i0, i1, j0, j1 = world.cores[i]
        J, I = np.mgrid[j0:j1 + 1, i0:i1 + 1]
        return J.ravel(), I.ravel()

    def near_water(i):
        i0, i1, j0, j1 = world.cores[i]
        return world.wet[max(j0 - LOOK + 1, 0):j1 + LOOK, max(i0 - LOOK + 1, 0):i1 + LOOK].any()

    docks = {d["room"] for d in world.water.get("docks") or ()} | set(world.water.get("decks") or ())
    waded = {str(i) for i in world.water.get("waded") or ()}
    boats = {str(i) for i in world.water.get("vessels") or ()}
    for i, room in rooms.items():
        if i not in world.cores or not near_water(i):
            continue
        name = (room.get("name") or "").lower()
        exits = room["exits"]
        kinds = [k for k, yes in (
            ("ford", i in waded or "ford" in name.split()), ("boat", i in boats),
            ("mill", "mill" in name.split() or "mill" in (room.get("house_model") or "").lower()),
            ("dock", i in docks or room.get("wharf") or room.get("waterfront_deck")),
            ("shore stair", any(e.get("derived_kind") in STAIRS for e in exits.values())),
            ("road", i not in lvl and room.get("roads")), ("dry room", i not in lvl and not room.get("bridge"))) if yes]
        for kind in kinds:
            out[kind].append((i,) + box_points(i))
    seen = set()
    for i, room in rooms.items():
        for leave in room["exits"].values():
            for t in leave.get("targets") or ():
                if (i in lvl) != (t in lvl) and i in world.plates and t in world.plates and frozenset((i, t)) not in seen:
                    seen.add(frozenset((i, t)))
                    a, b = world.pt(*world.plates[i]["c"]), world.pt(*world.plates[t]["c"])
                    n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1]))) + 1
                    if n <= 3 * FINE:
                        I = np.rint(np.linspace(a[0], b[0], n)).astype(int)
                        J = np.rint(np.linspace(a[1], b[1], n)).astype(int)
                        out["swim way"].append(("%s-%s" % (i, t), J, I))
    rooms_at = {id(f): "%s>%s" % (a, b) for a, b, f in fall_rooms(world)}
    for n, fall in enumerate(world.water.get("falls") or ()):
        if fall.get("lip"):
            I, J = np.array(fall["lip"]).T
            out["falls lip"].append((rooms_at.get(id(fall), "lip%d" % n), J, I))
    for pid, kind, _top, plate in decks_of(world.plates):
        if kind == "bridge":
            add_rect(world, out["bridge"], pid, _rect(plate))
    for side, line, _lo, _hi, (w, s, ww, hh) in deck_ends(world.plates):
        edge = (line - 0.15, s, 0.8, hh) if side == "west" else (line - 0.65, s, 0.8, hh) if side == "east" else \
            (w, line - 0.15, ww, 0.8) if side == "south" else (w, line - 0.65, ww, 0.8)
        add_rect(world, out["abutment"], "%s:%s" % (ends_of[(w, s, ww, hh)], side), edge)
    return out


def add_rect(world, things, label, rect):
    j0, j1, i0, i1 = _points_of(rect, world.box, world.shape)
    if j0 < j1 and i0 < i1 and world.wet[max(j0 - LOOK, 0):j1 + LOOK, max(i0 - LOOK, 0):i1 + LOOK].any():
        J, I = np.mgrid[j0:j1, i0:i1]
        things.append((str(label), J.ravel(), I.ravel()))


def outline(wet):
    """(straight, all) point edges of the water's outline, straight being in a straight run of more than one cell."""
    total = straight = 0
    for view in (wet, wet.T):
        padded = np.pad(view, 1)
        for edge in (padded[1:] & ~padded[:-1], ~padded[1:] & padded[:-1]):
            d = np.diff(np.pad(edge, ((0, 0), (1, 1))).astype(np.int8), axis=1)
            length = np.nonzero(d == -1)[1] - np.nonzero(d == 1)[1]
            total += int(length.sum())
            straight += int(length[length > STRAIGHT_RUN].sum())
    return straight, total


def reach_of(wet, J, I):
    """Points from the footprint to the nearest water, LOOK at most."""
    j0, i0 = max(J.min() - LOOK, 0), max(I.min() - LOOK, 0)
    crop = wet[j0:J.max() + LOOK + 1, i0:I.max() + LOOK + 1]
    wj, wi = np.nonzero(crop)
    if not len(wj):
        return LOOK
    return int(min(np.maximum(np.abs(wj[:, None] + j0 - J[None, :]), np.abs(wi[:, None] + i0 - I[None, :])).min(), LOOK))


def offenders(world, new):
    """{kind: (things beside water, [(label, wet points before, after, points to water before, after)])}."""
    out = {}
    for kind, things in sorted(footprints(world).items()):
        bad = []
        for label, J, I in things:
            before, after = int(world.wet[J, I].sum()), int(new[J, I].sum())
            gained = int((new[J, I] & ~world.wet[J, I]).sum())
            lost = int((world.wet[J, I] & ~new[J, I]).sum())
            near, then = reach_of(world.wet, J, I), reach_of(new, J, I)
            if gained + lost > WET_SHARE * len(J) or abs(then - near) > 1:
                bad.append((label, before, after, near, then))
        out[kind] = (len(things), bad)
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--folder", default=os.path.join(PROJECT, "data", "world"))
    ap.add_argument("--top", type=int, default=12)
    ap.add_argument("--json", action="store_true")
    a = ap.parse_args()
    world = Baked(a.folder)
    new, straight, winding = predicted(world)
    found = offenders(world, new)
    if a.json:
        print(json.dumps({k: {"of": n, "offenders": bad} for k, (n, bad) in found.items()}))
        return 0
    print("water moves: %d wet points today, %d gained, %d lost" % (
        world.wet.sum(), (new & ~world.wet).sum(), (world.wet & ~new).sum()))
    print("straight outline: %.1f%% today, %.1f%% with the new line" % tuple(
        100 * a / max(b, 1) for a, b in (outline(world.wet), outline(new))))
    print("shut-in dry specks: %d today, %d in today's water with the new line; channels alone: %d straight, %d bent" % tuple(
        speck_count(world, w) for w in (world.wet, new, straight, winding)))
    print("straight outline edges: %d of %d today, %d of %d with the new line" % (outline(world.wet) + outline(new)))
    for kind, (n, bad) in found.items():
        print("%s: %d of %d" % (kind, len(bad), n))
        print("  " + " ".join(str(b[0]) for b in (bad if not a.top else bad[:a.top])))
    return 0


if __name__ == "__main__":
    sys.exit(main())
