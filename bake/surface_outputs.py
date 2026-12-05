"""The surface's outputs: the ownership mask, rock.bin, surface.json and corridors.bin.

Moved verbatim from tools/surface_bake.py (docs/tasks/optimize/PLAN.md B5), which re-exports every name."""
from __future__ import annotations

import collections
import math

import numpy as np

from bake.ctx import point_cell
from bake.grid import FINE
from bake.surface_plates import rim_of
from bake.surface_recipe import UNIT


# =============================================================================================================================
# Outputs: the ownership mask, cuts.bin, rock.bin, surface.json, corridors.bin
# =============================================================================================================================
def rect_cells(rect):
    """(xs, ys): every cell a room's rect (west, south, width, height in cells; a cell x spans x - 0.5 .. x + 0.5) lies over by more
    than a sliver. A rect of whole cells gives its cells; a rect set off them by half a cell (a hand's half-cell position: MAPEDIT.64's
    107789 On a Flat Shelf of Rock at -75.5) gives both cells it straddles, so the cell the client rounds it into (MapLayout.point_cell())
    is owned whichever way it rounds. Before, one cell by floor(middle + 0.5) was marked and the client's other one was not: the
    room stood on a plinth of its own beside the land (the user, 2026-10-25: "Floor is flat, this is not even a miniature")."""
    w, s, ww, hh = rect
    eps = 1e-6
    xs = list(range(int(math.ceil(w - 0.5 + eps)), int(math.floor(w + ww + 0.5 - eps)) + 1))
    ys = list(range(int(math.ceil(s - 0.5 + eps)), int(math.floor(s + hh + 0.5 - eps)) + 1))
    return xs, ys


def owned_cells(C):
    """A bool array over the box's cells (rows north to south): the cells whose ground is the solved surface: those of the plated rooms, of the
    miniatures' terraces (but over a cellar), of the deathtraps' cells, of the bridges' and of the portals' footprints, and the cells of a miniature's
    footprint no room of it takes on any storey (FIX.662, C.land_cells: bake/spaces.py land_cells() of the client's LayoutLand.ground_cells())."""
    rows, cols = C.box["north"] - C.box["south"] + 1, C.box["east"] - C.box["west"] + 1
    owned = np.zeros((rows, cols), bool)

    def mark(r):
        xs, ys = rect_cells(r["rect"])
        for x in xs:
            for y in ys:
                cx, cy = x - C.box["west"], C.box["north"] - y
                if 0 <= cx < cols and 0 <= cy < rows:
                    owned[cy, cx] = True
    # A miniature's footprint is the land's too (one ground, review 2026-10-18 E1, E3, E4, E10): its terrace (miniature_terraces()) IS its floor,
    # the land draws it and its rooms lay no plate over it (GroundHeight.land_holds()), but those that are buildings (a house's floor, which
    # the land gives way to); not a terrace over a cellar (the game keeps such a miniature's own ground: LayoutLand.miniature_on_land()).
    cellar = set(getattr(C, "realised_over_cellars", ()))
    terrace_of = {m: t["rooms"][0] for t in getattr(C, "terraces", []) for m in t["rooms"]}
    under = {terrace_of.get(i, i) for i in cellar}
    for r in C.rooms.values():
        if not r["realised"]:
            mark(r)
        elif terrace_of.get(r["id"], r["id"]) not in under:
            # every cell a realised room's rect reaches into (a miniature's rooms are small rects anywhere in its footprint)
            w, s, ww, hh = r["rect"]
            for x in range(int(math.floor(w - 0.5)) + 1, int(math.ceil(w + ww + 0.5))):
                for y in range(int(math.floor(s - 0.5)) + 1, int(math.ceil(s + hh + 0.5))):
                    cx, cy = x - C.box["west"], C.box["north"] - y
                    if 0 <= cx < cols and 0 <= cy < rows:
                        owned[cy, cx] = True
    for r in list(C.traps.values()) + list(C.bridges.values()):
        mark(r)
    # A miniature's ground is owned per cell (FIX.662, FEAT.216 point 2): the cells of its box no room of it takes are the world's land, drawn and
    # painted as the land round it; the client lays no ground of the miniature there (LocalSpaceRoot.build_ground()) and cuts no hole.
    for x, y in getattr(C, "land_cells", ()):
        cx, cy = int(x) - C.box["west"], C.box["north"] - int(y)
        if 0 <= cx < cols and 0 <= cy < rows:
            owned[cy, cx] = True
    # A portal's footprint in the world is the land's too (one ground, review 2026-10-18 8551): the land draws it at its heights and the
    # space draws no ground of its own there (GroundEdges.land_owns_foot()); left out, the footprint's own ground over a cliff hung as a dark
    # sheet down the face below High Ledge (the caves of 8566 and 8564). Its model stands on the land.
    for e in C.entrances or []:
        if e.get("display") != "portal":
            continue
        for c in e.get("cells") or []:
            if len(c) > 2 and int(c[2]) != 0:
                continue
            cx, cy = int(c[0]) - C.box["west"], C.box["north"] - int(c[1])
            if 0 <= cx < cols and 0 <= cy < rows:
                owned[cy, cx] = True
    return owned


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
        # each point: the steeper of the edges to its west and north, and (below) east and south
        d_e = np.zeros_like(a); d_e[:, :-1] = dx[:, 1:]; d_e[:, -1] = dx[:, -1]
        d_s = np.zeros_like(a); d_s[:-1, :] = dy[1:, :]; d_s[-1, :] = dy[-1, :]
        worst = np.maximum(np.maximum(dx, dy), np.maximum(d_e, d_s))[off:off + (r1 - r0)]
        steep = (worst / UNIT > 1.0).astype(np.float32)
        t0, t1 = r0 // k, r1 // k
        share[t0:t1] = np.clip(np.round(steep.reshape(t1 - t0, k, cols_t, k).mean(axis=(1, 3)) * 255.0), 0, 255).astype(np.uint8)
        drop[t0:t1] = np.clip(np.round(worst.reshape(t1 - t0, k, cols_t, k).max(axis=(1, 3)) * 8.0), 0, 255).astype(np.uint8)
    return np.stack([share, drop], axis=-1)


def surface_documents(C, mode, pairs, stats, rivers_report, timing):
    plates = {}
    beds = getattr(C, "beds", {})
    for p in C.plates:
        if p["id"] in beds:
            continue            # FEAT.349: an AWAY gem's bed is no room's plate: its row in `sockets` (`bed`, `centre`, `half`, `level`) is the game's
        if p["kind"] == "bridge":
            plates[p["id"]] = {"kind": "bridge", "f": round(p["f"], 3), "c": [round(p["cx"], 3), round(p["cy"], 3)], "along": p["along"]}
            continue
        plates[p["id"]] = {"f": round(p["f"], 3), "c": [round(p["cx"], 3), round(p["cy"], 3)], "class": p["cls"], "rim": rim_of(p),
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
           "edge_content": {i: p["edge"] for i, p in plates.items() if p.get("edge")}, "deathtraps": sorted(C.traps, key=int),
           "timing": timing}
    return doc, corridor_rows(C)


def corridor_rows(C):
    """corridors.bin's rows [a, b, width, grade, end a's floor, end b's floor, bend, steep, [x, y, z, ...]] as the surface solve made them (the
    line's z is the solve's profile): bake/paint_stage.py sets the floors and the line's z from the final land."""
    corridors = []
    for r in C.corridors:
        step = max(1, len(r["seg"]) // 8)
        seg = r["seg"][::step].astype(np.float64)
        prof = r["prof"][::step]
        flat = []
        for (x, y), v in zip(seg, prof):
            cx, cy = point_cell(x, y)
            flat.extend([round(cx, 3), round(cy, 3), round(float(v), 3)])
        corridors.append([r["a"], r["b"], r["width"], r["g_walk"], round(r["ha"], 3), round(r["hb"], 3), r["bend"], r["steep"], flat])
    return corridors
