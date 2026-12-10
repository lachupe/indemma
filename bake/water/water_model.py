"""The water's one model (BAKE.3 step 2b): the numbers and rules of a step between two reaches, and the writer of water.bin / water.json.

    CASCADE_LEAST, FALL_LEAST, FALL_CURTAIN   WaterSheet's constants (src/shared/map/water_sheet.gd): a step under CASCADE_LEAST is foam, a
                                              cascade up to FALL_LEAST, a fall over it; a step across its way FALL_CURTAIN or more is a curtain
    step_drop(drop)                           a step's drop as water.json ships it (DROP_DIGITS places): its kind is read from this value
    step_kind(drop)                           "foam", "cascade" or "fall": the `kind` of a step in water.json
    is_fall(step)                             WaterSheet.is_fall(): named and FALL_LEAST or more, or across and FALL_CURTAIN or more
    write_runs(world, runs, level)            water.bin: the runs [row, first column, length, reach id] as int32, deflated at `level`
    write_document(world, doc, end, **options) water.json as json.dumps(doc, **options) then end
    paints_room(room, box, core)              whether a tile names a room's reach in water.json `rooms`: the room's middle in its own cells
    join_level(final, doc)                    reaches side by side at one level that no step joins: a step of no drop between them (FIX.372)

`world` is a WorldFolder (bake/shared/world_io.py), on the disk or held. Every maker of a step's kind (bake/water/water_bake.py's reaches, the planes
stage's join) and every reader of a step (bake/tools/water_spikes.py, bake/held_over_drops.py) takes it from here; the shipped water.json is held
to it by tests/test_water_model.py."""
import numpy as np

WATER_RUNS = "water.bin"
WATER_DOCUMENT = "water.json"
CASCADE_LEAST = 0.3
FALL_LEAST = 1.2
FALL_CURTAIN = 3.0
DROP_DIGITS = 3


def step_drop(drop):
    """A step's drop as water.json ships it: rounded once, here, so its kind (step_kind) and its shipped drop are one value (a drop
    a hair under CASCADE_LEAST or FALL_LEAST was foam by the exact value and shipped as the bound, a cascade to every reader)."""
    return round(float(drop), DROP_DIGITS)


def step_kind(drop):
    """A step's kind by its drop (units): foam under CASCADE_LEAST, a cascade under FALL_LEAST, else a fall."""
    return "foam" if drop < CASCADE_LEAST else ("cascade" if drop < FALL_LEAST else "fall")


def is_fall(step):
    """WaterSheet.is_fall(): a step the bake marks named, FALL_LEAST or more; or one across its way FALL_CURTAIN or more."""
    drop = float(step.get("drop", 0.0))
    return (bool(step.get("named")) and drop >= FALL_LEAST) or (drop >= FALL_CURTAIN and bool(step.get("across", True)))


def runs_of(final):
    out = []
    rows_with = np.nonzero((final > 0).any(axis=1))[0]
    for j in rows_with:
        row = final[j]
        change = np.nonzero(np.diff(np.concatenate([[0], row, [0]])))[0]
        for a, b in zip(change[:-1], change[1:]):
            if row[a] > 0:
                out.append((j, a, b - a, row[a]))
    return np.array(out, np.int32).reshape(-1, 4)


def write_runs(world, runs, level):
    """water.bin written: the runs as int32 little-endian, deflated at `level`."""
    world.put_raster(WATER_RUNS, np.asarray(runs).astype("<i4"), level)


def write_document(world, doc, end="", **options):
    """water.json written as json.dumps(doc, **options) then `end` (WorldFolder.dump())."""
    world.dump(WATER_DOCUMENT, doc, end=end, **options)


def recount(doc, final):
    """`doc` (water.json) with each reach's `points` the labels of `final` hold (the water as shipped): the water stage counted them before the
    planes stage drew its own water, so a marsh reach read 0 with pools (117514) or its count with none (12583, 2026-11-12). Changed in place."""
    count = np.bincount(final[final > 0].ravel(), minlength=len(doc.get("reaches") or []) + 2)
    for r in doc.get("reaches") or []:
        if "points" in r and 0 < int(r["id"]) < len(count):
            r["points"] = int(count[int(r["id"])])
    return doc


def paints_room(room, box, core, per_cell=8):
    """Whether a tile of the planes stage paints a room of water (its middle, {cx, cy} in cells, on a point of the tile's own cells `core`,
    (J0, J1, I0, I1) fine points of the grid of `box`, `per_cell` points to a cell): the one tile whose reach water.bin draws there, so the
    one that names the room's reach in water.json `rooms`. A tile whose window only reaches the room (its reach painted nowhere there)
    named it after the painting tile when it came later: the Glanduin's 12353 mapped to a reach of 0 points, its fall's verdict `missing`
    while the drawn step dropped 3.0 (FEAT.137 P3)."""
    j = int(np.floor((box["north"] + 0.5 - room["cy"]) * per_cell))
    i = int(np.floor((room["cx"] - box["west"] + 0.5) * per_cell))
    return core[0] <= j < core[1] and core[2] <= i < core[3]


## Two reaches side by side whose levels lie this close are at one level (bake/water_bake.find_steps(): a step is a drop of more).
ONE_LEVEL = 0.02


def join_level(final, doc):
    """Reaches side by side at one level are one water (water_bake.merge_levels() makes them one reach; FIX.372): two that came to touch after
    it, where a later stage grew a room's water to its plate's line (River Lhun 104303's water and its course RV.12 at the sea's 0.0), stood
    as two sheets at one height, drawn over each other in alternating squares. Each such pair no step joins yet gets a step of no drop (foam:
    the client draws nothing, WaterSheet.groups() makes them one sheet, as water_verdict.SheetModel does). Each keeps its own look: a
    course out of the sea's water stays a river, the colour of the far river it runs on into (the user, 2026-11-05). In place on `doc`;
    returns the steps added."""
    level = {int(r["id"]): float(r["level"]) for r in doc["reaches"]}
    have = {frozenset((int(s["upper"]), int(s["lower"]))) for s in doc["steps"]}
    pairs = {}
    rows, columns = final.shape
    for dy, dx in ((0, 1), (1, 0), (1, 1), (1, -1)):
        a = final[0:rows - dy, max(-dx, 0):columns - max(dx, 0)]
        b = final[dy:rows, max(dx, 0):columns - max(-dx, 0)]
        m = (a > 0) & (b > 0) & (a != b)
        if not m.any():
            continue
        ys, xs = np.nonzero(m)
        for y, x, u, v in zip(ys.tolist(), xs.tolist(), a[m].tolist(), b[m].tolist()):
            if u in level and v in level and abs(level[u] - level[v]) <= ONE_LEVEL and frozenset((u, v)) not in have:
                lo, hi = min(u, v), max(u, v)
                p, q = (x + max(-dx, 0), y), (x + max(-dx, 0) + dx, y + dy)
                pairs.setdefault((lo, hi), []).append((p, q) if u == lo else (q, p))
    for (u, v), points in sorted(pairs.items()):
        lip, foot = sorted({p for p, _ in points}), sorted({q for _, q in points})
        drop = step_drop(abs(level[u] - level[v]))
        doc["steps"].append({"upper": u, "lower": v, "drop": drop, "kind": step_kind(drop), "lip": [list(p) for p in lip],
                             "foot": [list(q) for q in foot], "width": round(len(lip) * 2.0, 1), "way": [0.0, 0.0], "across": False,
                             "named": False, "join": True})
    return len(pairs)
