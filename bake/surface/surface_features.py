"""The surface's features from the words: open water sides, ridge areas, hand summits (a fall's chasm and the gorge under a bridge are
canyon bodies: tools/land_trench.py, bake/surface/canyon_gorge.py, bake/planes/canyon_planes.py).

Moved verbatim from tools/surface_bake.py (docs/tasks/optimize/PLAN.md B5), which re-exports every name."""
from __future__ import annotations

import math

import numpy as np

from bake.shared import exit_rule
from bake.shared.common import WATERY
from bake.shared.ctx import pt_of
from bake.surface.surface_cuts import SIDE_BEARINGS, SIDE_NAME, SIDE_VEC, make_area
from bake.coarse_plan.ridge_raise import RAISE
from bake.shared.surface_math import ang_dir
from bake.shared.lexicon import drop_kind  # noqa: F401 (re-exported by tools/surface_bake.py)
from bake.shared.surface_recipe import SUMMIT_TOP, UNIT


# =============================================================================================================================
# Features from the words: open water sides, ridge areas, hand summits
# =============================================================================================================================
def water_areas(rooms, plates):
    """A river room's banks: the land round its plate falls to the water, never over the floor + 0.4 for each unit beyond the rim, so that a river
    does not run along a ridge of the cell and the water never rises downstream on the mean of its cell."""
    areas = []
    for rid, r in rooms.items():
        if r["cls"] != "water" or r["terrain"] not in WATERY or r["realised"]:
            continue
        if not any("FLOW" in fl for _, _, fl in r["exits"]):
            continue
        p = plates[rid]
        r0 = float(np.mean(p["radii"]))
        reach = 13.0
        a = make_area("rect", (p["ci"], p["cj"], reach, reach), r["f"], mode="min", weight=4.0, fade=1.0, why="bank:" + rid)
        a.update(kind="disc", disc=(r0, 0.4, reach), bbox=(p["ci"] - reach / UNIT - 2, p["cj"] - reach / UNIT - 2, p["ci"] + reach / UNIT + 2, p["cj"] + reach / UNIT + 2))
        areas.append(a)
    return areas


def re_search(pattern, text):
    import re
    return re.search(pattern, text, re.I) is not None


def open_sides_sets(C, rooms):
    """(room, bearing) and (room, letter) of the sides that open on water (sea_sides_hand.json, land_hand.json open_water_sides): the plate rule
    sees water level there and no cut is made on them."""
    bearings, letters, sides_of = set(), set(), {}
    for rid, sides in sorted(C.open_sides.items(), key=lambda kv: int(kv[0])):
        r = rooms.get(rid)
        if r is None:
            continue
        wanted = list(sides) if sides else [SIDE_NAME[l] for l in "nesw" if not any(d == SIDE_NAME[l] and exit_rule.is_exit(fl) for d, _, fl in r["exits"])]
        sides_of[rid] = wanted
        for name in wanted:
            for k in SIDE_BEARINGS[name[0]]:
                bearings.add((rid, k))
            letters.add((rid, name[0]))
    return bearings, letters, sides_of


def open_water_areas(rooms, plates, sides_of, sea_water=(), sea_level=None):
    """The land across an open-water side, within OPEN_APRON of the room's edge, lies just under the room's water (D3: no strip of land, no
    bank wall): under its floor, or, for a room of the sea's water (`sea_water`, the rooms the floor stage stood at the sea's level,
    water_bake.sea_reaches(), FIX.271), SEA_FLOOR_UNDER under the sea's level, the sea's floor there: the land past the gulf's
    open sides was held at their floor, 1.85 under the sea, and climbed back to it beyond, the bank seen from River Lhun 104394."""
    from bake.side_plan import open_sides as OS
    areas, report = [], []
    for rid, wanted in sides_of.items():
        r = rooms[rid]
        if rid not in plates:
            continue
        p = plates[rid]
        for name in wanted:
            letter = name[0]
            ex, ny = SIDE_VEC[letter]
            half_len = (r["h"] if ex else r["w"]) / 2.0
            depth = OS.OPEN_APRON
            ce = ex * ((r["w"] if ex else r["h"]) / 2.0 + depth / 2.0)
            cn = ny * ((r["w"] if ex else r["h"]) / 2.0 + depth / 2.0)
            ci, cj = p["ci"] + ce / UNIT, p["cj"] - cn / UNIT
            hx, hy = (depth / 2.0, half_len) if ex else (half_len, depth / 2.0)
            sea = sea_level is not None and rid in sea_water
            hold = float(sea_level) - OS.SEA_FLOOR_UNDER if sea else r["f"] - 0.25
            areas.append(make_area("rect", (ci, cj, hx, hy), hold, weight=6.0, fade=2.0, why="open_water:%s:%s" % (rid, name)))
            report.append({"room": rid, "side": name})
    return areas, report


def ridge_areas(ridges, plates):
    """Land raised behind rooms (D1): from each listed room's centre toward `toward`, a strip of land at least the room's floor, falling by `grade`."""
    areas = []
    for ridge in ridges:
        ex, ny = ang_dir(float(ridge.get("toward", 180)))
        for rid in ridge["rooms"]:
            p = plates.get(rid)
            if p is None:
                continue
            length = float((ridge.get("lengths") or {}).get(rid, ridge.get("cells", 3))) * 16.0 + float((ridge.get("wander") or {}).get(rid, 0.0))      # the line wanders across the side (coarse_bodies.wander_at())
            i1, j1 = p["ci"] + ex * length / UNIT, p["cj"] - ny * length / UNIT
            extra = {}
            if ridge.get("coarse"):
                # coarse_bodies' per-room clear rects and caps (cell offsets from the room) in points: see surface_window.raster_areas
                k = 16.0 / UNIT
                extra["toe"] = RAISE[1]
                extra["crest_at"] = float(ridge.get("crest_at") or 0.0)
                extra["prom"] = float((ridge.get("proms") or {}).get(rid, 0.0))
                extra["avoid"] = [(p["ci"] + a0 * k, p["cj"] - b1 * k, p["ci"] + a1 * k, p["cj"] - b0 * k) for a0, b0, a1, b1 in (ridge.get("avoid") or {}).get(rid, ())]
                extra["caps"] = [(p["ci"] + dx * k, p["cj"] - dy * k, f) for dx, dy, f in (ridge.get("caps") or {}).get(rid, ())]
            areas.append(make_area("strip", (p["ci"], p["cj"], i1, j1, 9.0), p["f"], mode="max", weight=6.0, fade=3.0, grade=float(ridge.get("grade", 0.5)),
                                   length=length, crest=(ridge.get("crests") or {}).get(rid, ridge.get("crest")), lifts=bool(ridge.get("coarse")),
                                   why="ridge:" + ridge["id"], **extra))
    return areas


def summit_features(summits):
    out = []
    for s in summits:
        ci, cj = pt_of(*s["at"])
        # a held height is an AREA with a feathered skirt (root C, review 2026-10-18 point 6: LH.1 held at a 4-unit disc stood as a
        # needle 30 over the land 8 units off): a top of SUMMIT_TOP units, then a dome down to the land round it over the hand's
        # radius (cells), shorter toward the hand's steep side
        R = max(float(s.get("radius", 1.0)) * 16.0, SUMMIT_TOP + 4.0)
        steep = s.get("steep") or {}
        reach = int(math.ceil(R / UNIT)) + 2
        out.append({"id": s["id"], "ci": ci, "cj": cj, "height": s["height"], "radius": R,
                    "steep_toward": steep.get("toward"), "steep_radius": max(float(steep.get("radius", 0.0)) * 16.0, SUMMIT_TOP + 3.0) if steep else None,
                    "bbox": (ci - reach, cj - reach, ci + reach, cj + reach)})
    return out
