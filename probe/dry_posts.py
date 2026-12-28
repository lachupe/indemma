import copy
import glob
import json
import os
import subprocess
import sys

import numpy as np

sys.path.insert(0, os.getcwd())

from bake.cave_shell import shell_members
from bake.shared import grid, side_key
from bake.side_pieces import piece_footing
from bake.side_pieces import side_frames as sf
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_pieces as sp

OUT = sys.argv[1]
WORLD = os.environ.get("DRY_WORLD") or os.path.join("data", "world")
if not os.path.exists(os.path.join(WORLD, "sides.json")):
    planned = os.path.join(OUT, "world")
    os.makedirs(planned, exist_ok=True)
    for name in os.listdir(WORLD):
        os.symlink(os.path.abspath(os.path.join(WORLD, name)), os.path.join(planned, name))
    subprocess.run([sys.executable, "-m", "bake.side_pieces.side_compose", "--map", "data/map", "--edges", os.path.join(WORLD, "edges.json.gz"),
                    "--heights", os.path.join(WORLD, "heights.json"), "--out", os.path.join(planned, "sides.json")], check=True)
    WORLD = planned
real, rooms_under = sk.seat, piece_footing.rooms_under
NAMES = []


def under_named(rows, storey):
    out = rooms_under(rows, storey)
    NAMES.append((out, [rid for rid, row in rows.items() if row[4] < storey], storey))
    return out


def seat(pieces, ground):
    under = getattr(ground, "under", ())
    names, level = next(((n, s) for o, n, s in reversed(NAMES) if o is under), ([], 0))
    posts = [(key, i, p) for key, ps in pieces.items() for i, p in enumerate(ps) if p.role == "kit_post"]
    start = [(p.z, getattr(p, "floor", None)) for _, _, p in posts]
    old = {key: [copy.copy(p) for p in ps] for key, ps in pieces.items()}
    was = [old[key][i] for key, i, _ in posts]
    ground.under = ()
    real(old, ground)
    ground.under = under
    n = real(pieces, ground)
    if under and not any(o is under for o, _, _ in NAMES):
        raise RuntimeError("rooms under of an unknown storey")
    lines = []
    for (key, _, p), (laid, floor), q in zip(posts, start, was):
        floor = laid if floor is None else floor
        reach = max(p.wr, p.r) / grid.CELL_UNITS
        x, y = p.x / grid.CELL_UNITS + 0.5, p.y / grid.CELL_UNITS + 0.5
        lower = [(rid, *u) for rid, u in zip(names, under, strict=True)
                 if u[4] < floor - 0.01 and u[0] < x + reach and x - reach < u[2] and u[1] < y + reach and y - reach < u[3]]
        at = ground.of(key).at
        line = np.linspace(-reach, reach, 41)[1:-1]
        free = [(x + a, y + b) for a in line for b in line if not any(u[1] < x + a < u[3] and u[2] < y + b < u[4] for u in lower if u[6] > q.z + 0.01)]
        own = None
        if free:
            X, Y = ((np.array(v) - 0.5) * grid.CELL_UNITS for v in zip(*free, strict=True))
            own = float(np.min(at(X, Y)))
        surf = None
        if lower:
            drawn, top = getattr(ground, "drawn", ()), under
            z = piece_footing.open_ground((x - reach, y - reach, x + reach, y + reach), [], lambda a, b: piece_footing.surface(a, b, drawn, top, at, ground.per))
            surf = None if z == float("inf") else z
        row = {"surf": surf, "key": key, "px": p.x, "py": p.y, "level": level, "floor": floor, "old": q.z, "old_top": q.z + q.h, "reach": reach,
                            "lower": lower, "own": own, "free": len(free) / 39.0 ** 2, "new": p.z, "new_h": p.h}
        lines.append(json.dumps(row) + "\n")
    if lines:
        with open(os.path.join(OUT, "seat.%d.jsonl" % os.getpid()), "a", encoding="utf-8") as handle:
            handle.write("".join(lines))
    return n


def walls(sets):
    out = {}
    for result, storey in sets:
        for key, ps in result["pieces"].items():
            boxes = []
            for p in ps:
                if not p.role.startswith("kit_") or p.role == "kit_post":
                    continue
                file, _, mirror = p.mesh[4:].partition(":")
                if mirror == sk.LINED:
                    deep = sk.LINING_DEPTH
                elif mirror == sk.BOX:
                    deep = sf.PLANK_WALL[0]
                else:
                    deep = sk.depth_of(file)
                z = p.z + storey * grid.LEVEL_HEIGHT
                boxes.append((p.x, p.y, p.yaw, p.wr, deep * p.deep / 2.0, z, z + p.h, p.role))
            for rid in side_key.rooms_of(key.removeprefix("ring:")):
                out.setdefault(rid, []).extend(boxes)
    return out


def hidden(boxes, lo, hi):
    X, Y, Z = np.meshgrid(*(a + (b - a) * (np.arange(8) + 0.5) / 8.0 for a, b in zip(lo, hi, strict=True)), indexing="ij")
    seen = np.zeros(X.shape, bool)
    for x, y, yaw, half, deep, z0, z1, _ in boxes:
        along = (X - x) * np.cos(yaw) + (Y - y) * np.sin(yaw)
        across = -(X - x) * np.sin(yaw) + (Y - y) * np.cos(yaw)
        seen |= (np.abs(along) <= half + 0.01) & (np.abs(across) <= deep + 0.01) & (Z >= z0 - 0.01) & (Z <= z1 + 0.01)
    return float(seen.mean())


OFF = sys.argv[2:] == ["off"]
if OFF:
    sk.returns = lambda P, g, spans: []
piece_footing.rooms_under = under_named
sk.seat = seat
sp.shell_take = lambda shell_rooms, told: (lambda key, kit, entrance: sp.NOT_TAKEN)
os.makedirs(os.path.join(OUT, "frames"), exist_ok=True)
shell = shell_members.shell_record(os.path.join(WORLD, "edges.json.gz"), "data/map")
result, framed, text = sp.stage("data/map", WORLD, os.path.join("data", "overlays"), shell, os.path.join(OUT, "frames"))
print(text)
sets = [(result, 0)] + [(f["result"], f["storey"]) for f in framed]


def place(a, q):
    dx, dy = q.x - a.x, q.y - a.y
    return dx * np.cos(a.yaw) + dy * np.sin(a.yaw), -dx * np.sin(a.yaw) + dy * np.cos(a.yaw)


def parallel(a, q):
    return abs(np.cos(a.yaw - q.yaw)) > 0.99


def beside(a, q, side):
    along, _ = place(a, q)
    return along * side > 0 and abs(abs(along) - (a.wr + q.wr)) <= 0.35


def cut(spans, q):
    parts = [part for foot, top in spans for part in ((foot, min(top, q.z)), (max(foot, q.z + q.h), top))]
    return [(foot, top) for foot, top in parts if top > foot]


def joints():
    found = {}
    count = {}
    for r, storey in sets:
        for key, ps in r["pieces"].items():
            walls_of = [p for p in ps if p.role.startswith("kit_") and p.role != "kit_post"]
            for i, a in enumerate(walls_of):
                for b in walls_of[i + 1:]:
                    if not parallel(a, b):
                        continue
                    along, across = place(a, b)
                    step = abs(across)
                    if not (sk.LIFT_IN / 2.0 < step <= 1.6) or abs(abs(along) - (a.wr + b.wr)) > 0.35:
                        continue
                    side = 1.0 if along > 0 else -1.0
                    spans = [(max(a.z, b.z), min(a.z + a.h, b.z + b.h))]
                    if spans[0][1] - spans[0][0] <= 0.2:
                        continue
                    for q in walls_of:
                        if q is a or q is b:
                            continue
                        qa, qc = place(a, q)
                        if abs(np.cos(a.yaw - q.yaw)) < 0.3:
                            if abs(qa - side * a.wr) <= 0.7 and min(0.0, across) - 0.3 <= qc <= max(0.0, across) + 0.3:
                                spans = cut(spans, q)
                        elif parallel(a, q):
                            if abs(qc) < step / 2.0 and beside(a, q, side):
                                spans = cut(spans, q)
                            elif abs(qc - across) < step / 2.0:
                                ba, _ = place(a, q)
                                if abs(abs(ba - along) - (b.wr + q.wr)) <= 0.35 and (ba - along) * side < 0:
                                    spans = cut(spans, q)
                    spans = [(foot, top) for foot, top in spans if top - foot > 0.2]
                    if spans:
                        x, y = a.x + side * a.wr * np.cos(a.yaw), a.y + side * a.wr * np.sin(a.yaw)
                        ident = (key, storey, round(float(x)), round(float(y)))
                        found[ident] = "%s storey %d at (%.1f, %.1f) step %.2f open %s roles %s/%s" % (
                            key, storey, x, y, step, " ".join("%.2f..%.2f" % s for s in spans), a.role, b.role)
            for p in ps:
                count[p.role] = count.get(p.role, 0) + 1
    return found, count


found, count = joints()
with open(os.path.join(OUT, "joints.txt"), "w", encoding="utf-8") as handle:
    handle.write("returns %s\nopen joints %d\npieces %s\n" % ("off" if OFF else "on", len(found), sorted(count.items())))
    handle.writelines(found[k] + "\n" for k in sorted(found))
if OFF:
    sys.exit(0)


def mark(key, px, py, z, h):
    return (key, round(px, 3), round(py, 3), round(z, 3), round(h, 3))


alive = {}
for r, storey in sets:
    for key, ps in r["pieces"].items():
        for p in ps:
            if p.role == "kit_post":
                alive.setdefault(mark(key, p.x, p.y, p.z, p.h), set()).add(storey)
boxes = walls(sets)
POSTS = {}
for path in glob.glob(os.path.join(OUT, "seat.*.jsonl")):
    with open(path, encoding="utf-8") as handle:
        for line in handle:
            row = json.loads(line)
            POSTS[mark(row["key"], row["px"], row["py"], row["new"], row["new_h"]) + (row["level"], round(row["floor"], 3))] = row
print("posts seated", len(POSTS), "posts in the results", len(alive), "seated not in the results", sum(k[:5] not in alive for k in POSTS), "in the results not seated", len(set(alive) - {k[:5] for k in POSTS}))
with open(os.path.join(OUT, "posts.jsonl"), "w", encoding="utf-8") as handle:
    for ident, row in POSTS.items():
        lift = row["level"] * grid.LEVEL_HEIGHT
        shown = []
        for rid, x0, y0, x1, y1, bottom, top in row["lower"]:
            rx0, rx1 = ((v - 0.5) * grid.CELL_UNITS for v in (x0, x1))
            ry0, ry1 = ((v - 0.5) * grid.CELL_UNITS for v in (y0, y1))
            half = row["reach"] * grid.CELL_UNITS
            lo = (max(rx0, row["px"] - half), max(ry0, row["py"] - half), max(bottom, row["new"]) + lift)
            hi = (min(rx1, row["px"] + half), min(ry1, row["py"] + half), min(top, row["new"] + row["new_h"]) + lift)
            deep, wide = hi[2] - lo[2], (hi[0] - lo[0], hi[1] - lo[1])
            if deep > 0.01 and min(wide) > 0.01:
                shown.append({"room": rid, "bottom": bottom, "top": top, "deep": deep, "wide": wide, "post": 2.0 * half,
                              "hidden": hidden(boxes.get(rid, []), lo, hi), "walls": len(boxes.get(rid, []))})
        row["lower"] = [[r[0], r[5], r[6]] for r in row["lower"]]
        row.update(gone=ident[:5] not in alive, shown=shown)
        handle.write(json.dumps(row) + "\n")
if WORLD.startswith(OUT):
    import shutil
    shutil.rmtree(WORLD)
