"""Natural faces standing straight on a cell's line, in a baked world (the user's rule: nothing natural on a cell line; the land itself is
the cliff; bake/land/face_line.py is the line the makers follow).

A face on the fine grid is a crease: two neighbouring points differ by SHEER or more and that step stands KINK over the steps beside it
across the neighbouring lines (the land is cut there, not a steep slope that is steep everywhere). A run is a stretch of such steps
along one line of the grid, one point after another; it lies on a cell line where that line parts two cells (between points 8k+7 and
8k+8). A run is natural where neither cell holds a built room (surface.json plate kind built, floor or bridge, class city) and at least
one is the surface's own (surface_mask.bin): a natural room's side, toward a natural room or free land.

A wandering line keeps a cell line's two points for a point or two where it crosses it (face_line: never a cell's length,
tests.test_face_line). A face that follows the line instead runs the side's whole length on it.

Each run is filed by what lies across it (`between`): "rooms" (two natural rooms of land: the planes stage's faces, bands, strips,
steps and word cliffs, which stand on face_line), "open land" (a natural room and a cell no room holds: the surface's FACED edge of a
room over or under the land beside it, FIX.121's item 3, which the surface lays on the room's rect) and "water" (a room of water on
either side: a fall's lip on its reaches' line, a flume's sheet ending on the cell line, bake/land/pits.py's straight banks).
bake/tools/verify.py lists the runs of HALF (half a cell) or more and fails on a run between rooms of RUN_FAIL (a cell's whole side,
16 units) or more; the other two classes are counted and listed, and the off-line runs (the same creases on the seven lines inside the
cells) given for scale.

    python3 bake/straight_faces.py [WORLD] [--json] [--npz=SNAPSHOT]    the counts (and with --npz a stage snapshot's grid)
"""
from __future__ import annotations

import collections
import json
import os
import sys
import zlib

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(HERE)

if PROJECT not in sys.path:
    sys.path.insert(0, PROJECT)
from bake.planes.face_crease import KINK, RUN_FAIL, SHEER  # noqa: E402
from bake.shared import land_mask  # noqa: E402
from bake.shared.grid import FINE  # noqa: E402
from bake.water.cell_classes import cell_classes  # noqa: E402
HALF = 4                    # points: a run of half a cell's side is listed


def creases(fine):
    """{"v": steps across the lines between columns c and c+1 (rows x columns-1), "h": across the lines between rows r and r+1, as
    (columns x rows-1), each along axis 0}: True where the step is a face's (SHEER and KINK)."""
    f = np.asarray(fine, np.float32)
    out = {}
    for axis, d in (("v", f[:, 1:] - f[:, :-1]), ("h", (f[1:, :] - f[:-1, :]).T)):
        a = np.abs(d)
        nb = np.empty_like(a)
        nb[:, 1:-1] = np.maximum(a[:, :-2], a[:, 2:])
        nb[:, 0], nb[:, -1] = a[:, 1], a[:, -2]
        out[axis] = (a >= SHEER) & (a - nb >= KINK)
    return out


def _runs(mask, least):
    """[(line, first, end)] of the runs of True along axis 0 of mask (lines on axis 1) at least `least` long."""
    z = np.zeros((1, mask.shape[1]), np.int8)
    dm = np.diff(np.vstack([z, mask.astype(np.int8), z]), axis=0)
    st, en = np.argwhere(dm == 1), np.argwhere(dm == -1)
    st, en = st[np.lexsort((st[:, 0], st[:, 1]))], en[np.lexsort((en[:, 0], en[:, 1]))]
    keep = (en[:, 0] - st[:, 0]) >= least
    return [(int(c), int(a), int(b)) for (a, c), (b, _) in zip(st[keep], en[keep])]


def faces(fine, box, plates, owned, least=HALF):
    """{"cell": [rows], "off_line": {length: count}, "off_line_lines": 7}: the natural runs of `least` points or more on cell lines,
    each {"axis": "v" (a line running north-south, between two cells east and west) or "h", "cells": [[x, y], [x, y]] (the two cells at the
    run's middle), "between": "rooms", "open land" or "water", "points": length, "drop": the mean step}, the longest first; and the
    natural runs off the cell lines by length."""
    built, water, room = cell_classes(box, plates)
    cr = creases(fine)
    f = np.asarray(fine, np.float32)
    rows, off = [], collections.Counter()
    for axis in ("v", "h"):
        m = cr[axis]
        for line, a, b in _runs(m, least):
            on = (line + 1) % FINE == 0
            mid = (a + b) // 2 // FINE
            cells = [(mid, line // FINE), (mid, (line + 1) // FINE)] if axis == "v" else [(line // FINE, mid), ((line + 1) // FINE, mid)]
            if not all(0 <= c[0] < built.shape[0] and 0 <= c[1] < built.shape[1] for c in cells):
                continue
            if any(built[c] for c in cells) or not any(owned[c] for c in cells):
                continue
            if not on:
                off[b - a] += 1
                continue
            if axis == "v":
                drop = float(np.abs(f[a:b, line + 1] - f[a:b, line]).mean())
            else:
                drop = float(np.abs(f[line + 1, a:b] - f[line, a:b]).mean())
            between = "water" if any(water[c] for c in cells) else ("rooms" if all(room[c] for c in cells) else "open land")
            rows.append({"axis": axis, "cells": [[box["west"] + c[1], box["north"] - c[0]] for c in cells], "between": between,
                         "points": b - a, "drop": round(drop, 2)})
    rows.sort(key=lambda r: (-r["points"], r["cells"]))
    return {"cell": rows, "off_line": dict(sorted(off.items())), "off_line_lines": FINE - 1}


# --- the last pass: no natural face stays straight on a cell line (the planes stage's join calls wander_off() before the doors are held) --
NUDGE_RUN = 3               # points: a face moves off its cell line by one point into one cell for this many points, then into the other
NUDGE_KEEP = 3.0            # units: no point this near a room's middle (a place's plate whose middle lies by a line) is moved
NUDGE_DOOR = 6.0            # ... nor this near a portal door's threshold (doors.DOOR_OPEN_HALF 4.5 along the side and its fade)


def kept_points(box, plates, doors=()):
    """{(row, column)} of the fine points wander_off() leaves alone: within NUDGE_KEEP of a plate's middle (its floor is exact there,
    --verify) or of a portal door's threshold (bake/edges/door_sites.py holds it after)."""
    keep = set()
    centres = [(p["c"][0], p["c"][1], NUDGE_KEEP) for p in plates.values()]
    centres += [(d["x"], d["y"], NUDGE_DOOR) for d in doors if "x" in d and "y" in d]
    for cx, cy, units in centres:
        fx = (cx - box["west"] + 0.5) * FINE - 0.5
        fy = (box["north"] + 0.5 - cy) * FINE - 0.5
        r = units / 2.0 + 0.5                        # in points (2 units apart)
        for j in range(int(fy - r) - 1, int(fy + r) + 2):
            for i in range(int(fx - r) - 1, int(fx + r) + 2):
                if (i - fx) ** 2 + (j - fy) ** 2 <= r * r:
                    keep.add((j, i))
    return keep


def wander_off(fine, box, plates, owned, least=HALF, doors=(), hold=None, cuts=None):
    """Moves every natural face that runs `least` points or more on a cell line off it, in place: along the run the face steps one point
    into one cell for NUDGE_RUN points, then one point into the other, the edge point taking the height across (a bay a point deep each
    way), so it crosses the line at a slope and keeps its two points for NUDGE_RUN at the most, never a cell's side. Whatever stage
    made it (a cut, a band, a held floor's rect, a summit's shelf, a water hold): one rule after all of them (the user's rule, nothing
    natural on a cell line; FEAT.91, the combined trial of 2026-10-25, four room-pair faces from four stages). Runs toward a built room
    or water are left alone (their straight edges are theirs). `hold` (a bool mask of the fine grid, or None): points never written, so a
    platform's edge wanders only outward, over the drop (FIX.619). `cuts`: the land's cut bits (land_mask.write()). Returns {"runs", "points"}."""
    built, water, _room = cell_classes(box, plates)
    alone = np.zeros(fine.shape, bool)
    for j, i in kept_points(box, plates, doors):
        if 0 <= j < fine.shape[0] and 0 <= i < fine.shape[1]:
            alone[j, i] = True
    keep = alone if hold is None else alone | hold
    cr = creases(fine)
    runs = points = 0
    for axis in ("v", "h"):
        for line, a, b in _runs(cr[axis], least):
            if (line + 1) % FINE != 0:
                continue
            mid = (a + b) // 2 // FINE
            cells = [(mid, line // FINE), (mid, (line + 1) // FINE)] if axis == "v" else [(line // FINE, mid), ((line + 1) // FINE, mid)]
            if not all(0 <= c[0] < built.shape[0] and 0 <= c[1] < built.shape[1] for c in cells):
                continue
            if any(built[c] or water[c] for c in cells) or not any(owned[c] for c in cells):
                continue
            runs += 1
            phase = (line * 7 + a) % (2 * NUDGE_RUN)
            targets, heights = [], []
            for k in range(a, b):
                into_b = ((k + phase) // NUDGE_RUN) % 2 == 0
                pair = [(k, line), (k, line + 1)] if axis == "v" else [(line, k), (line + 1, k)]
                source, target = (pair[0], pair[1]) if into_b else (pair[1], pair[0])
                if alone[source] or keep[target]:
                    continue
                targets.append(target)
                heights.append(fine[source])
            if targets:
                land_mask.write_points(fine, *np.transpose(targets), heights, keep=keep, cuts=cuts)
                points += len(targets)
    return {"runs": runs, "points": points}


def wander_held(fine, box, plates, owned, faces, doors=(), hold=None, cuts=None):
    """wander_off() for the held sharp faces (`faces`: abrupt_face.Guard) that run a cell's whole side (RUN_FAIL) on its line: two rooms'
    rims that meet there, each at its own height (111448 | 111654). Only walls and lips move, never a held bed or the points of `hold`,
    and the guard holds them where they then stand, or it would put the straight face back."""
    fixed = faces.mask & ~faces.walls()
    before = fine.copy()
    moved = wander_off(fine, box, plates, owned, least=RUN_FAIL, doors=doors, hold=fixed if hold is None else fixed | hold, cuts=cuts)
    faces.follow(fine, fine != before)
    return moved


def owned_mask(folder, world):
    m = world["surface"]["mask"]
    from bake.shared.world_io import as_folder
    raw = zlib.decompress(as_folder(folder).read_bytes(m["file"]))
    bits = np.unpackbits(np.frombuffer(raw, np.uint8), bitorder="little")[:m["width"] * m["height"]]
    return bits.reshape(m["height"], m["width"]).astype(bool)


def said(found, plates, facts=(), canyon=()):
    """FIX (the map of 2026-11-25, 2550 By a Small Stream): a run between rooms that is a canyon's held face where a room's words state it
    passes, as bake/land/pits.py's "unless the words say so": one of the two cells is a canyon member's (`canyon`, room ids:
    bake/land/landform_field.py canyon_rooms(), whose lip the join holds as laid) and a room of the two states a wall or a drop on its side
    toward the other (`facts`: side_probes.json's, bake/land/pits.py words_of()). Such rows get "said" (the reason); `found` in place."""
    from bake.land.pits import words_of
    words = words_of(facts)
    canyon = {str(k) for k in canyon}
    at = {}
    for key, p in plates.items():
        if "c" in p:
            at.setdefault((int(round(p["c"][0])), int(round(p["c"][1]))), []).append(str(key))
    for r in found["cell"]:
        if r["between"] != "rooms":
            continue
        (ax, ay), (bx, by) = r["cells"]
        rooms_a, rooms_b = at.get((ax, ay), []), at.get((bx, by), [])
        if not any(k in canyon for k in rooms_a + rooms_b):
            continue
        toward_b = "e" if bx > ax else "w" if bx < ax else "n" if by > ay else "s"
        toward_a = {"e": "w", "w": "e", "n": "s", "s": "n"}[toward_b]
        for rooms, side in ((rooms_a, toward_b), (rooms_b, toward_a)):
            stating = [k for k in rooms if side in words.get(k, [])]
            if stating:
                r["said"] = "%s's words state a wall or a drop on its %s side, a canyon's held face" % (stating[0], side)
                break
    return found


def summary(found):
    """{"half": runs of HALF or more on cell lines, "whole": {between: runs of RUN_FAIL or more}, "off_line": the off-line runs of
    RUN_FAIL or more a line inside the cells, "failing": the runs between rooms of RUN_FAIL or more}."""
    cell = found["cell"]
    whole = collections.Counter(r["between"] for r in cell if r["points"] >= RUN_FAIL)
    off_long = sum(n for k, n in found["off_line"].items() if int(k) >= RUN_FAIL)
    return {"half": len(cell), "whole": {k: whole.get(k, 0) for k in ("rooms", "open land", "water")},
            "off_line": round(off_long / float(found["off_line_lines"]), 1),
            "failing": [r for r in cell if r["points"] >= RUN_FAIL and r["between"] == "rooms" and not r.get("said")]}


def load(folder):
    """(fine grid, box, plates, owned cells) of a baked world."""
    from bake.shared.world_io import fine_box_plates
    fine, box, plates = fine_box_plates(folder)
    with open(os.path.join(folder, "world.json")) as handle:
        world = json.load(handle)
    return fine, box, plates, owned_mask(folder, world)


def main(argv):
    folder = next((a for a in argv if not a.startswith("--")), os.path.join(PROJECT, "data", "world"))
    fine, box, plates, owned = load(folder)
    npz = next((a.split("=", 1)[1] for a in argv if a.startswith("--npz=")), None)
    if npz:
        fine = np.load(npz)["fine"]
    found = faces(fine, box, plates, owned)
    if "--json" in argv:
        print(json.dumps(found, indent=1))
        return 0
    sm = summary(found)
    print("natural faces on a cell line: %d runs of %d points or more; of %d or more %s (between rooms failing); off the cell lines %.1f a line"
          % (sm["half"], HALF, RUN_FAIL, sm["whole"], sm["off_line"]))
    for r in found["cell"]:
        if r["points"] >= RUN_FAIL:
            print("  %-9s %s %s %d points, drop %.1f" % (r["between"], r["axis"], r["cells"], r["points"], r["drop"]))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
