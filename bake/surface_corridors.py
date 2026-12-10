"""The surface's walked corridors (surface.md 3.1, 3.2).

Moved verbatim from tools/surface_bake.py (docs/tasks/optimize/PLAN.md B5), which re-exports every name."""
from __future__ import annotations

import math

import numpy as np

from bake.shared import exit_rule
from bake.shared.noise import value_noise
from bake.surface_plates import plate_sd
from bake.shared.surface_recipe import G_CLIMB, G_STAIR, G_WALK, STEEP_CUT, UNIT, WIDTH


END_INSIDE = 1.0         # units: a corridor that ends at a door (corridor() `ends`) aims this far inside its plate's rim, through the door point
NEED_PAD = 1.2           # a corridor's run takes this over its rise at its grade (the S-bend's aim; a corridor bent to it is at its limit)


# =============================================================================================================================
# Walked corridors (surface.md 3.1, 3.2)
# =============================================================================================================================
def walked_pairs(rooms, bridges):
    """{(a, b): {"climb", "flow", "kind"}} for every plain compass touch pair, the up/down links of rooms standing close, and the
    bridges' ends (a bank and the bridge's strip)."""
    pairs = {}
    allr = dict(rooms)
    allr.update(bridges)

    def touches(a, b):
        ra, rb = allr[a]["rect"], allr[b]["rect"]
        ov_x = min(ra[0] + ra[2], rb[0] + rb[2]) - max(ra[0], rb[0])
        ov_y = min(ra[1] + ra[3], rb[1] + rb[3]) - max(ra[1], rb[1])
        return ov_x > -1e-6 and ov_y > -1e-6
    for i, r in allr.items():
        for direction, targets, flags in r["exits"]:
            if not exit_rule.is_exit(flags):
                continue
            for t in targets:
                if t not in allr or t == i:
                    continue
                key = tuple(sorted((i, t), key=int))
                if direction in ("north", "east", "south", "west"):
                    if not touches(i, t):
                        continue
                    p = pairs.setdefault(key, {"climb": False, "flow": None, "kind": "walk"})
                    p["climb"] = p["climb"] or ("CLIMB" in flags)
                    if "FLOW" in flags:
                        p["flow"] = (i, t)
                elif direction in ("up", "down") and key not in pairs and i in rooms and t in rooms:
                    a, b = allr[i], allr[t]
                    dist = math.hypot(a["cx"] - b["cx"], a["cy"] - b["cy"]) * 16.0
                    if abs(a["f"] - b["f"]) >= STEEP_CUT and touches(i, t):
                        # a way up or down over a drop the side's cut takes (room_cuts(): an up/down pair across a side is a cliff the map
                        # says): a climb up the face, no walked ramp carved through it (fix10 round 2, 101787: "you have to climb")
                        continue
                    if dist < 20.0:
                        pairs[key] = {"climb": True, "flow": None, "kind": "updown"}
    return pairs


def apply_walks(pairs, grades):
    """The hand's walks (bake/inputs/hand_readers.py walk_grades(): {frozenset({a, b}): grade}) on walked_pairs()'s `pairs` (changed in place): each named pair's
    info gets its `grade`, which corridor() walks at where it is gentler than the rooms' class; a climbed pair keeps its climb. Returns the
    pairs given a grade."""
    done = 0
    for key, info in pairs.items():
        grade = grades.get(frozenset(key))
        if grade is not None and not info.get("climb"):
            info["grade"] = float(grade)
            done += 1
    return done


def bezier(a, c, b, n):
    t = np.linspace(0, 1, n)[:, None]
    return (1 - t) ** 2 * a + 2 * (1 - t) * t * c + t ** 2 * b


def plate_outside(p, path):
    """Whether each sample of a path (global points) lies outside the plate."""
    dx = (path[:, 0] - p["ci"]) * UNIT
    dy = -(path[:, 1] - p["cj"]) * UNIT
    return plate_sd(p, dx, dy) > 0


def corridor(key, info, plates, rooms_all):
    """One walked corridor between plates a and b: a Bezier through a noisy crossing point, an S-bend when the grade needs more run."""
    a, b = key
    pa, pb = plates[a], plates[b]
    # FEAT.349: an end at a door (`ends` {plate id: ((i, j) the door point on its plate's edge, (di, dj) its outward normal), points}: an AWAY
    # gem's bed, socket_bed.approaches()) aims at the door, END_INSIDE units in from the rim so that rim_split() crosses the rim there, and
    # leaves it along the door's normal (the control point out on it; no noisy crossing)
    ends = info.get("ends") or {}

    def end_of(k, p):
        if k not in ends:
            return np.array([p["ci"], p["cj"]], float)
        (i, j), (ni, nj) = ends[k]
        return np.array([i - ni * END_INSIDE / UNIT, j - nj * END_INSIDE / UNIT], float)
    A, Bc = end_of(a, pa), end_of(b, pb)
    mid = (A + Bc) / 2.0
    straight = Bc - A
    L = float(np.hypot(*straight))
    if L < 1e-6:
        return None
    nrm = np.array([-straight[1], straight[0]]) / L
    hv = int(a) * 31 + int(b)
    ca, cb = pa["cls"], pb["cls"]
    lat = (value_noise(np.array([hv * 0.37]), np.array([1.7]))[0] - 0.5) * 2.0 * (3.0 if ca != "city" else 1.5) / 2.0
    ctrl = 2 * (mid + nrm * lat) - (A + Bc) / 2.0
    for k in (a, b):
        if k in ends:
            (i, j), (ni, nj) = ends[k]
            ctrl = np.array([i, j], float) + np.array([ni, nj], float) * (L / 2.0)
    # (a stair on a walked way, FEAT.287 bake/socket_fit.py stairs(): the stair's grade, its S-bends kept as a walk's)
    gw = G_CLIMB if info["climb"] else G_STAIR if info.get("stair") else max(G_WALK[ca], G_WALK[cb])
    hand = info.get("grade") is not None and not info["climb"] and not info.get("stair")
    if hand:
        gw = min(gw, float(info["grade"]))          # a hand's walk (apply_walks()): softer than the class, never steeper
    width = max(WIDTH[ca], WIDTH[cb])
    nsamp = max(60, int(L * 14))

    def path_of(amp, k):
        base = bezier(A, ctrl, Bc, nsamp)
        if amp == 0:
            return base
        seg = np.gradient(base, axis=0)
        nn = np.stack([-seg[:, 1], seg[:, 0]], 1)
        nn /= np.maximum(np.hypot(nn[:, 0], nn[:, 1])[:, None], 1e-9)
        t = np.linspace(0, 1, len(base))
        return base + nn * (amp * np.sin(k * np.pi * t) * np.sin(np.pi * t) ** 0.5)[:, None]

    def rim_split(path):
        outside = plate_outside(pa, path) & plate_outside(pb, path)
        idx = np.flatnonzero(outside)
        if len(idx) == 0:
            return None
        return int(idx[0]), int(idx[-1])

    def plane(p, pt):
        dx, dy = (pt[0] - p["ci"]) * UNIT, -(pt[1] - p["cj"]) * UNIT
        return p["f"] + p["tilt"][0] * dx + p["tilt"][1] * dy

    def run_of(path, s0, s1):
        seg = path[s0:s1 + 1]
        return float(np.sum(np.hypot(*np.diff(seg, axis=0).T))) * UNIT

    rec = {"a": a, "b": b, "climb": info["climb"], "kind": info["kind"], "width": width, "g_walk": gw, "flow": info["flow"], "bend": False,
           "stair": bool(info.get("stair"))}
    if hand:
        rec["hand_grade"] = gw
    base = path_of(0, 1)
    split = rim_split(base)
    if split is None:
        rec.update(touching=True, d=abs(pa["f"] - pb["f"]), run=0.0, need=0.0, steep=False)
        return rec
    s0, s1 = split
    ha, hb = plane(pa, base[max(s0 - 1, 0)]), plane(pb, base[min(s1 + 1, len(base) - 1)])
    d = abs(ha - hb)
    run0 = run_of(base, s0, s1)
    need = NEED_PAD * d / gw
    best = base
    if need > run0 and not info["climb"] and d > 0:
        for k in (3, 2, 4):
            lo, hi = 0.0, 5.0
            cand = None
            for _ in range(20):
                amp = (lo + hi) / 2
                pp = path_of(amp, k)
                sp = rim_split(pp)
                ln = run_of(pp, *sp) if sp else 0
                if ln < (need if hand else min(need, 1.9 * run0)):     # a hand's walk bends as far as the gap lets it (the amplitude's cap)
                    lo = amp
                else:
                    hi = amp
                cand = (pp, sp)
            if cand[1] is not None:
                best = cand[0]
                s0, s1 = cand[1]
                rec["bend"] = True
                break
    run = run_of(best, s0, s1)
    ha, hb = plane(pa, best[max(s0 - 1, 0)]), plane(pb, best[min(s1 + 1, len(best) - 1)])
    d = abs(ha - hb)
    steep = (NEED_PAD * d / max(run, 1e-6)) > gw + 1e-9
    seg = best[s0:s1 + 1]
    arc = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(seg, axis=0).T))])
    tt = arc / max(arc[-1], 1e-9)
    prof = ha + (hb - ha) * (0.6 * tt + 0.4 * (tt * tt * (3 - 2 * tt)))
    rec.update(touching=False, d=float(d), run=float(run), need=float(need), steep=bool(steep), ha=float(ha), hb=float(hb),
               seg=seg.astype(np.float32), prof=prof.astype(np.float32), bbox=(float(seg[:, 0].min()), float(seg[:, 1].min()), float(seg[:, 0].max()), float(seg[:, 1].max())))
    return rec
