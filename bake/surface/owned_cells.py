import math

import numpy as np

from bake.inputs.rect_points import rect_cells


def gem_cells(sockets, entrances):
    """The cells of the laid gems whose space opens no portal on a cell: no portal's footprint, no plate and no ground of the space's own
    covers them, so the bed's land is all there is."""
    opened = {e.get("space") for e in entrances or () if e.get("display") == "portal" and e.get("cells")}
    return [(int(c[0]), int(c[1])) for row in sockets or () if row.get("laid") and row.get("bed") and row.get("space") and row["space"] not in opened
            for c in row.get("cells") or ()]


def owned_cells(C):
    """A bool array over the box's cells (rows north to south): the cells whose ground is the solved surface: those of the plated rooms, of the
    miniatures' terraces (but over a cellar), of the deathtraps' cells, of the bridges' and of the portals' footprints, and the cells of a miniature's
    footprint no room of it takes on any storey (FIX.662, C.land_cells: bake/inputs/spaces.py land_cells() of the client's LayoutLand.ground_cells()), and
    the cells of a laid gem's bed whose space opens no portal on a cell (gem_cells())."""
    rows, cols = C.box["north"] - C.box["south"] + 1, C.box["east"] - C.box["west"] + 1
    owned = np.zeros((rows, cols), bool)

    def mark(r):
        xs, ys = rect_cells(r["rect"])
        for x in xs:
            for y in ys:
                cx, cy = x - C.box["west"], C.box["north"] - y
                if 0 <= cx < cols and 0 <= cy < rows:
                    owned[cy, cx] = True
    cellar = set(getattr(C, "realised_over_cellars", ()))
    terrace_of = {m: t["rooms"][0] for t in getattr(C, "terraces", []) for m in t["rooms"]}
    under = {terrace_of.get(i, i) for i in cellar}
    for r in C.rooms.values():
        if not r["realised"]:
            mark(r)
        elif terrace_of.get(r["id"], r["id"]) not in under:
            w, s, ww, hh = r["rect"]
            for x in range(int(math.floor(w - 0.5)) + 1, int(math.ceil(w + ww + 0.5))):
                for y in range(int(math.floor(s - 0.5)) + 1, int(math.ceil(s + hh + 0.5))):
                    cx, cy = x - C.box["west"], C.box["north"] - y
                    if 0 <= cx < cols and 0 <= cy < rows:
                        owned[cy, cx] = True
    for r in list(C.traps.values()) + list(C.bridges.values()):
        mark(r)
    for x, y in [*getattr(C, "land_cells", ()), *gem_cells(getattr(C, "sockets", ()), C.entrances)]:
        cx, cy = int(x) - C.box["west"], C.box["north"] - int(y)
        if 0 <= cx < cols and 0 <= cy < rows:
            owned[cy, cx] = True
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
