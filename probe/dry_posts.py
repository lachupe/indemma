import copy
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
WORLD = os.path.join("data", "world")
if not os.path.exists(os.path.join(WORLD, "sides.json")):
    planned = os.path.join(OUT, "world")
    os.makedirs(planned, exist_ok=True)
    for name in os.listdir(WORLD):
        os.symlink(os.path.abspath(os.path.join(WORLD, name)), os.path.join(planned, name))
    subprocess.run([sys.executable, "-m", "bake.side_pieces.side_compose", "--map", "data/map", "--edges", os.path.join(WORLD, "edges.json.gz"),
                    "--heights", os.path.join(WORLD, "heights.json"), "--out", os.path.join(planned, "sides.json")], check=True)
    WORLD = planned
real, rooms_under = sk.seat, piece_footing.rooms_under
NAMES, POSTS = [], {}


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
    for (key, _, p), (laid, floor), q in zip(posts, start, was):
        floor = laid if floor is None else floor
        reach = max(p.wr, p.r) / grid.CELL_UNITS
        x, y = p.x / grid.CELL_UNITS + 0.5, p.y / grid.CELL_UNITS + 0.5
        lower = [(rid, *u) for rid, u in zip(names, under, strict=True)
                 if u[4] < floor - 0.01 and u[0] < x + reach and x - reach < u[2] and u[1] < y + reach and y - reach < u[3]]
        at = ground.of(key).at
        line = np.linspace(-reach, reach, 41)[1:-1]
        free = [(x + a, y + b) for a in line for b in line if not any(u[1] < x + a < u[3] and u[2] < y + b < u[4] for u in lower)]
        own = None
        if free:
            X, Y = ((np.array(v) - 0.5) * grid.CELL_UNITS for v in zip(*free, strict=True))
            own = float(np.min(at(X, Y)))
        POSTS[id(p)] = (p, {"key": key, "px": p.x, "py": p.y, "level": level, "floor": floor, "old": q.z, "old_top": q.z + q.h, "reach": reach,
                            "lower": lower, "own": own, "free": len(free) / 39.0 ** 2})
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


piece_footing.rooms_under = under_named
sk.seat = seat
sp.shell_take = lambda shell_rooms, told: (lambda key, kit, entrance: sp.NOT_TAKEN)
os.makedirs(os.path.join(OUT, "frames"), exist_ok=True)
shell = shell_members.shell_record(os.path.join(WORLD, "edges.json.gz"), "data/map")
result, framed, text = sp.stage("data/map", WORLD, os.path.join("data", "overlays"), shell, os.path.join(OUT, "frames"))
print(text)
sets = [(result, 0)] + [(f["result"], f["storey"]) for f in framed]
alive = {id(p) for r, _ in sets for ps in r["pieces"].values() for p in ps if p.role == "kit_post"}
boxes = walls(sets)
with open(os.path.join(OUT, "posts.jsonl"), "w", encoding="utf-8") as handle:
    for ident, (p, row) in POSTS.items():
        lift = row["level"] * grid.LEVEL_HEIGHT
        shown = []
        for rid, x0, y0, x1, y1, bottom, top in row["lower"]:
            rx0, rx1 = ((v - 0.5) * grid.CELL_UNITS for v in (x0, x1))
            ry0, ry1 = ((v - 0.5) * grid.CELL_UNITS for v in (y0, y1))
            half = row["reach"] * grid.CELL_UNITS
            lo = (max(rx0, p.x - half), max(ry0, p.y - half), max(bottom, p.z) + lift)
            hi = (min(rx1, p.x + half), min(ry1, p.y + half), min(top, p.z + p.h) + lift)
            deep, wide = hi[2] - lo[2], (hi[0] - lo[0], hi[1] - lo[1])
            if deep > 0.01 and min(wide) > 0.01:
                shown.append({"room": rid, "bottom": bottom, "top": top, "deep": deep, "wide": wide, "post": 2.0 * half,
                              "hidden": hidden(boxes.get(rid, []), lo, hi), "walls": len(boxes.get(rid, []))})
        row["lower"] = [[r[0], r[5], r[6]] for r in row["lower"]]
        row.update(new=p.z, new_h=p.h, gone=ident not in alive, shown=shown)
        handle.write(json.dumps(row) + "\n")
if WORLD.startswith(OUT):
    import shutil
    shutil.rmtree(WORLD)
