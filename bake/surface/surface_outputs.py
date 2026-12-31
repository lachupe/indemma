"""The surface's outputs: the ownership mask, rock.bin, surface.json and corridors.bin.

Moved verbatim from tools/surface_bake.py (docs/tasks/optimize/PLAN.md B5), which re-exports every name."""
from __future__ import annotations

import collections

import numpy as np

from bake.shared import ctx
from bake.shared.grid import FINE
from bake.surface.corridor_rows import corridor_rows
from bake.surface.surface_plates import rim_of
from bake.shared.surface_recipe import UNIT


def rock_channels(C, h):
    """rock.bin: per coarse texel (texels to a cell) the share of its points with an edge steeper than 1 (45 degrees) in R, and the largest
    drop between two neighbouring points in G (units * 8, 255 = 31.9 and over). h: float32 rows x columns."""
    k = FINE // C.texels
    rows_t, cols_t = C.rows // k, C.columns // k
    share = np.zeros((rows_t, cols_t), np.uint8)
    drop = np.zeros((rows_t, cols_t), np.uint8)
    step = 64 * k
    for r0 in range(0, C.rows, step):
        r1 = min(C.rows, r0 + step)
        a = h[max(r0 - 1, 0):min(r1 + 1, C.rows)]
        off = r0 - max(r0 - 1, 0)
        dx = np.zeros_like(a)
        dy = np.zeros_like(a)
        dx[:, 1:] = np.abs(a[:, 1:] - a[:, :-1])
        dx[:, 0] = dx[:, 1]
        dy[1:, :] = np.abs(a[1:, :] - a[:-1, :])
        dy[0, :] = dy[1, :]
        d_e = np.zeros_like(a); d_e[:, :-1] = dx[:, 1:]; d_e[:, -1] = dx[:, -1]
        d_s = np.zeros_like(a); d_s[:-1, :] = dy[1:, :]; d_s[-1, :] = dy[-1, :]
        worst = np.maximum(np.maximum(dx, dy), np.maximum(d_e, d_s))[off:off + (r1 - r0)]
        steep = (worst / UNIT > 1.0).astype(np.float32)
        t0, t1 = r0 // k, r1 // k
        share[t0:t1] = np.clip(np.round(steep.reshape(t1 - t0, k, cols_t, k).mean(axis=(1, 3)) * 255.0), 0, 255).astype(np.uint8)
        drop[t0:t1] = np.clip(np.round(worst.reshape(t1 - t0, k, cols_t, k).max(axis=(1, 3)) * 8.0), 0, 255).astype(np.uint8)
    return np.stack([share, drop], axis=-1)


def _rim_chunk(places):
    plates = ctx.fork_context().plates
    return [rim_of(plates[k]) for k in places]


def plate_rims(C, workers):
    """{plate id: rim_of()} of every plate surface_documents() writes a rim of. C: the fork context, its plates final."""
    beds = getattr(C, "beds", {})
    places = [k for k, p in enumerate(C.plates) if p["kind"] != "bridge" and p["id"] not in beds]
    return {C.plates[k]["id"]: rim for k, rim in zip(places, ctx.pmap(_rim_chunk, places, workers), strict=True)}


def surface_documents(C, mode, rivers_report, rims):
    """(surface.json's document, the corridors' rows). `rims`: plate_rims(), kept with the solved surface."""
    plates = {}
    beds = getattr(C, "beds", {})
    for p in C.plates:
        if p["id"] in beds:
            continue
        if p["kind"] == "bridge":
            plates[p["id"]] = {"kind": "bridge", "f": round(p["f"], 3), "c": [round(p["cx"], 3), round(p["cy"], 3)], "along": p["along"]}
            continue
        plates[p["id"]] = {"f": round(p["f"], 3), "c": [round(p["cx"], 3), round(p["cy"], 3)], "class": p["cls"], "rim": rims[p["id"]],
                           "tilt": [round(p["tilt"][0], 4), round(p["tilt"][1], 4)], "part": [round(p["w"], 1), round(p["h"], 1)]}
        if p["kind"] in ("built", "floor"):
            plates[p["id"]]["kind"] = p["kind"]
        if p.get("edge"):
            plates[p["id"]]["edge"] = p["edge"]
        if p["fits"]:
            plates[p["id"]]["stand_does_not_fit"] = p["fits"]
    steep = [{"a": r["a"], "b": r["b"], "d": round(r["d"], 2), "run": round(r["run"], 2), "grade": round(1.2 * r["d"] / max(r["run"], 1e-6), 2), "limit": r["g_walk"],
              "climb": r["climb"]} for r in C.corridor_records if r.get("steep")]
    steep.sort(key=lambda x: -x["d"])
    cuts_by = collections.Counter(c.get("why", "?") for c in C.cuts)
    doc = {"schema": 1, "mode": mode, "tool": "tools/surface_bake.py",
           "what": "The solved surface (docs/world-surface.md): plates (blobs at the rooms' floors, radii in units for the 8 bearings from east, counter clockwise; tilt "
                   "per unit east/north), steep_walks (pairs that stay stairs: the longest S-bend still over the grade), the cuts by origin, the features read from the words.",
           "plates": plates, "steep_walks": steep, "cuts": dict(cuts_by),
           "features": C.reports, "rivers": rivers_report,
           "corridors": {"count": len(C.corridor_records), "bent": sum(1 for r in C.corridor_records if r.get("bend")), "touching": sum(1 for r in C.corridor_records if r.get("touching")),
                         "steep": len(steep), "file": "corridors.bin"},
           "stand_does_not_fit": sorted(i for i, p in plates.items() if p.get("stand_does_not_fit")),
           "edge_content": {i: p["edge"] for i, p in plates.items() if p.get("edge")}, "deathtraps": sorted(C.traps, key=int)}
    return doc, corridor_rows(C)
