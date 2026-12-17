from __future__ import annotations

import math

from tools.house_lab import climb as climb_mod
from tools.house_lab import parts as P
from tools.house_lab import plan as plan_mod
from tools.house_lab.wall_fit import coverage_faults

JOINT_TOLERANCE = 0.001
GRID = plan_mod.GRID
SOLID_ROLES = ("exterior", "interior", "frame", "solid", "furnishing")


def aabb(p: dict) -> tuple[list[float], list[float]] | None:
    if p["shape"] not in ("box", "cylinder", "frustum") or abs(p["pitch"]) > 1e-9 or p["yaw"] % 90 > 1e-9:
        return None
    sx, sy, sz = p["size"]
    if round(p["yaw"] / 90) % 2:
        sx, sz = sz, sx
    o = p["origin"]
    return [o[0] - sx / 2, o[1] - sy / 2, o[2] - sz / 2], [o[0] + sx / 2, o[1] + sy / 2, o[2] + sz / 2]


def overlap(a, b) -> float:
    v = 1.0
    for i in range(3):
        d = min(a[1][i], b[1][i]) - max(a[0][i], b[0][i])
        if d <= GRID:
            return 0.0
        v *= d
    return v


def solid_overlaps(doc: dict) -> list[str]:
    boxes = [(p["key"], aabb(p)) for p in doc["placements"] if p["role"] in SOLID_ROLES]
    boxes = [(k, b) for k, b in boxes if b is not None]
    out = []
    for i, (ka, a) in enumerate(boxes):
        for kb, b in boxes[i + 1:]:
            v = overlap(a, b)
            if v > 1e-6:
                out.append(f"{ka} overlaps {kb} by {v:.4f}")
    return out


def clear_faults(doc: dict) -> list[str]:
    solids = [(p["key"], aabb(p)) for p in doc["placements"] if p["role"] in SOLID_ROLES]
    out = []
    for c in doc["placements"]:
        if c["role"] != "clear":
            continue
        box = aabb(c)
        depth = c["size"][2]
        if abs(depth - doc["inputs"]["wall_depth"]) > JOINT_TOLERANCE:
            out.append(f"{c['key']}: clear depth {depth} is not the wall's {doc['inputs']['wall_depth']}")
        for key, b in solids:
            if b is not None and overlap(box, b) > 1e-6:
                out.append(f"{c['key']}: {key} stands in the opening")
    return out


def loop_faults(doc: dict) -> list[str]:
    runs = [r for r in doc["runs"] if r.get("kind", "exterior") == "exterior" and r.get("loop", -1) >= 0]
    out = []
    for a in runs:
        nxt = [b for b in runs if b["storey"] == a["storey"] and math.dist(a["end"], b["start"]) <= JOINT_TOLERANCE]
        if len(nxt) != 1:
            out.append(f"{a['key']} has {len(nxt)} runs starting at its end")
            continue
        b = nxt[0]
        turn = (b["yaw"] - a["yaw"]) % 360
        want = {"outside": (90,), "inside": (270,), "tee": (0,), "cross": (0, 90, 270)}.get(b["ends"][0])
        if want is None or not any(abs(turn - w) <= 1e-6 for w in want):
            out.append(f"{a['key']} -> {b['key']} turns {turn} degrees at a vertex marked {b['ends'][0]}")
    return out


def vertex_faults(doc: dict) -> list[str]:
    out = []
    by_key: dict[str, dict] = {}
    places: dict[tuple, list[str]] = {}
    for v in doc["vertices"]:
        if v["key"] in by_key:
            out.append(f"{v['key']} is listed twice")
        by_key[v["key"]] = v
        places.setdefault((v["storey"], *(round(c, 3) for c in (v["at"][0], v["at"][2]))), []).append(v["key"])
    for where, keys in places.items():
        if len(keys) > 1:
            out.append(f"{len(keys)} vertices at {where}: {', '.join(keys)}")
    posts: dict[str, list[dict]] = {}
    quoins: dict[str, list[dict]] = {}
    for p in doc["placements"]:
        if p["part"] == "quoin":
            quoins.setdefault(p["source"].get("vertex"), []).append(p)
            continue
        if p["part"] not in P.POST_PARTS:
            continue
        key = p["source"].get("vertex")
        if key not in by_key:
            out.append(f"{p['key']} is a post that belongs to no vertex")
            continue
        posts.setdefault(key, []).append(p)
    for key, v in by_key.items():
        found = posts.get(key, [])
        stone = quoins.get(key, [])
        if v["part"] is None and (found or stone):
            out.append(f"{key} ({v['kind']}) takes no post but has {len(found) + len(stone)}")
        if v["part"] is not None and (len(found) > 1 or len(stone) > 1 or not (found or stone)):
            out.append(f"{key} ({v['kind']}) has {len(found)} posts and {len(stone)} quoins, not one of each at most")
        if found and stone and abs(min(_local_box(p)[0][1] for p in found) - max(_local_box(q)[1][1] for q in stone)) > JOINT_TOLERANCE:
            out.append(f"{key}: its quoin and its post do not meet at the stone line")
        for p in found:
            if p["part"] != v["part"] or p["source"].get("kind") != v["kind"]:
                out.append(f"{p['key']} is {p['part']} at a {v['kind']} vertex")
            box = v["box"]
            local = p["local"]["origin"]
            if box is not None and (abs(local[0] - (box[0] + box[2]) / 2) > JOINT_TOLERANCE
                                    or abs(local[2] - (box[1] + box[3]) / 2) > JOINT_TOLERANCE):
                out.append(f"{p['key']} is not on the post of {key}")
    legs: dict[str, set] = {}
    for r in doc["runs"]:
        for i, (k, end, kind, margin) in enumerate(zip(r["vertices"], (r["start"], r["end"]), r["ends"], r["margins"])):
            v = by_key.get(k)
            if v is None:
                out.append(f"{r['key']} ends on no vertex")
                continue
            if math.dist((v["at"][0], v["at"][2]), (end[0], end[2])) > JOINT_TOLERANCE:
                out.append(f"{r['key']} ends away from {k}")
            if v["kind"] != kind:
                out.append(f"{r['key']} end is marked {kind} but {k} is {v['kind']}")
            if v["part"] is None and margin > 0:
                out.append(f"{r['key']} stops short of {k}, which has no post")
            out.extend(_stop_faults(r, k, v, at_end=bool(i), margin=margin))
            if r["kind"] == "exterior":
                legs.setdefault(k, set()).add(margin)
    for k, margins in legs.items():
        if len(margins) > 1:
            out.append(f"the exterior runs meeting at {k} stop at different distances {sorted(margins)}")
    return out


UNIT = {0: (1, 0), 90: (0, -1), 180: (-1, 0), 270: (0, 1)}
NORMAL = {0: (0, 1), 90: (1, 0), 180: (0, -1), 270: (-1, 0)}


def _band(r: dict, t0: float, t1: float) -> list[float]:
    sx, sz = r["local"]["start"]
    yaw = r["local"]["yaw"]
    ux, uz = UNIT[yaw]
    nx, nz = NORMAL[yaw]
    depth = P.WALL_DEPTH
    pts = [(sx + ux * t - nx * d, sz + uz * t - nz * d) for t in (t0, t1) for d in (0.0, float(depth))]
    return [min(p[0] for p in pts), min(p[1] for p in pts), max(p[0] for p in pts), max(p[1] for p in pts)]


def _stop_faults(r: dict, key: str, v: dict, at_end: bool, margin: float) -> list[str]:
    along = "x" if r["local"]["yaw"] % 180 == 0 else "z"
    blocks = ([v["box"]] if v["box"] is not None else []) + [g["box"] for g in v["legs"] if g["axis"] != along]
    length = r["length"]
    lo, hi = (margin, length) if not at_end else (0.0, length - margin)
    out = []
    solid = _band(r, lo, hi)
    for b in blocks:
        if min(solid[2], b[2]) - max(solid[0], b[0]) > 1e-6 and min(solid[3], b[3]) - max(solid[1], b[1]) > 1e-6:
            out.append(f"{r['key']} runs into the post of {key}")
    if margin > 1e-6:
        reach = _band(r, lo - 0.01, hi) if not at_end else _band(r, lo, hi + 0.01)
        if not any(min(reach[2], b[2]) - max(reach[0], b[0]) > 1e-6 and min(reach[3], b[3]) - max(reach[1], b[1]) > 1e-6
                   for b in blocks):
            out.append(f"{r['key']} stops short of the post of {key}")
    return out


def _shared_edge(a: dict, b: dict) -> float:
    ax0, az0, ax1, az1 = a["rect"]
    bx0, bz0, bx1, bz1 = b["rect"]
    if ax1 == bx0 or bx1 == ax0:
        return max(0.0, min(az1, bz1) - max(az0, bz0))
    if az1 == bz0 or bz1 == az0:
        return max(0.0, min(ax1, bx1) - max(ax0, bx0))
    return 0.0


def wall_faults(doc: dict) -> list[str]:
    out = []
    depth = doc["inputs"]["wall_depth"]
    by_key = {p["key"]: p for p in doc["placements"]}
    have: dict[tuple, float] = {}
    for r in doc["runs"]:
        if r["kind"] != "exterior":
            have[(r["storey"], tuple(sorted(r["rooms"])))] = have.get((r["storey"], tuple(sorted(r["rooms"]))), 0.0) + r["length"]
    real = [r for r in doc["rooms"] if not r["decorative"]]
    for i, a in enumerate(real):
        for b in real[i + 1:]:
            if a["storey"] != b["storey"]:
                continue
            edge = _shared_edge(a, b)
            got = have.pop((a["storey"], tuple(sorted((a["key"], b["key"])))), 0.0)
            if abs(got - edge) > JOINT_TOLERANCE:
                out.append(f"{a['key']}|{b['key']}: {got:g} of wall stands on a shared side of {edge:g}")
    for (storey, pair), length in have.items():
        out.append(f"{pair[0]}|{pair[1]}: a wall of {length:g} stands where the rooms do not touch")
    for r in doc["runs"]:
        if r["kind"] == "open":
            continue
        low, high = r["margins"][0], r["length"] - r["margins"][1]
        for seg in r["segments"]:
            key = f"{r['key']}/{seg['start']:g}-{seg['end']:g}"
            if min(seg["end"], high) - max(seg["start"], low) <= 1e-9 or seg["part"] in P.PARTS and P.PARTS[seg["part"]].key in ("secret_panel",):
                continue
            opening = P.PARTS[seg["part"]].opening
            outer, inner = by_key.get(f"{key}/exterior"), by_key.get(f"{key}/interior")
            if opening is None:
                if outer is None or inner is None:
                    out.append(f"{key}: a wall bay without both of its two finishes")
                    continue
                if abs(outer["size"][2] + inner["size"][2] - depth) > JOINT_TOLERANCE:
                    out.append(f"{key}: the finishes are {outer['size'][2] + inner['size'][2]:g} thick, the wall {depth:g}")
                gap = math.dist((outer["local"]["origin"][0], outer["local"]["origin"][2]),
                                (inner["local"]["origin"][0], inner["local"]["origin"][2]))
                if abs(gap - (outer["size"][2] + inner["size"][2]) / 2) > JOINT_TOLERANCE:
                    out.append(f"{key}: the two finishes do not meet on one wall")
                if r["kind"] in ("partition", "door") and (outer["role"] != "interior" or inner["role"] != "interior"):
                    out.append(f"{key}: a partition without lining on a side")
                if r["kind"] == "exterior" and r["shell"] == "full" and (outer["role"], inner["role"]) != ("exterior", "interior"):
                    out.append(f"{key}: an outer wall without an exterior and an interior finish")
            elif r["shell"] != "dressing":
                if outer is not None or inner is not None:
                    out.append(f"{key}: a finish stands in the opening")
                clears = [p for p in doc["placements"] if p["key"] == f"{key}/clear"]
                if len(clears) != 1:
                    out.append(f"{key}: {len(clears)} holes for one opening")
                elif abs(clears[0]["size"][2] - depth) > JOINT_TOLERANCE:
                    out.append(f"{key}: the hole is {clears[0]['size'][2]:g} deep, the wall {depth:g}")
    return out


CLEARANCE = float(P.FOLK["door_tall"][1])
ROOF_PARTS = ("roof_plane", "gable", "ridge", "flashing", "lean_to", "chimney", "chimney_cap")


def _local_box(p: dict):
    return aabb(dict(p, origin=p["local"]["origin"], yaw=p["local"]["yaw"]))


def rock_faults(doc: dict) -> list[str]:
    out = []
    if doc["roof"] is not None:
        out.append("a roof stands over rock")
    for p in doc["placements"]:
        if p["part"] in ROOF_PARTS or p["layer"] == "roof":
            out.append(f"{p['key']}: a roof part over rock")
        if p["role"] == "exterior":
            out.append(f"{p['key']}: an exterior finish on a rock-backed wall")
    for r in doc["runs"]:
        if r["kind"] == "exterior" and r["shell"] != "rock":
            out.append(f"{r['key']}: an outer wall that is not rock-backed")
    outer = {r["key"] for r in doc["runs"] if r["kind"] == "exterior"}
    for p in doc["placements"]:
        if p["key"].endswith("/exterior") and p["key"].rsplit("/", 2)[0] in outer and p["role"] != "solid":
            out.append(f"{p['key']}: the rock face is {p['role']}, not backing")
    halls: dict[str, str] = {r["key"]: r["hall"] for r in doc["rooms"]}
    for v in doc["vertices"]:
        if v["part"] in P.COLUMNS.values():
            in_hall = {halls.get(k, "") for k in v["rooms"]}
            if len(in_hall) != 1 or "" in in_hall:
                out.append(f"{v['key']}: a column that is not free in one hall")
    return out


def _walkable(doc: dict, room: dict, step: float = 1.0):
    solids = [_local_box(p) for p in doc["placements"] if p["role"] in ("exterior", "interior", "frame", "solid")
              and p["layer"] not in ("ceiling", "floor") and p["part"] not in P.FLOOR_PARTS]
    solids = [b for b in solids if b is not None and b[0][1] < 3.0 and b[1][1] > 0.2]
    x0, z0, x1, z1 = room["rect"]
    i = 0
    while x0 + (i + 0.5) * step < x1:
        j = 0
        while z0 + (j + 0.5) * step < z1:
            x, z = x0 + (i + 0.5) * step, z0 + (j + 0.5) * step
            if not any(b[0][0] < x < b[1][0] and b[0][2] < z < b[1][2] for b in solids):
                yield x, z
            j += 1
        i += 1


def column_faults(doc: dict) -> list[str]:
    out = []
    ceilings = [b for b in (_local_box(p) for p in doc["placements"] if p["part"] in P.CEILING_PARTS + P.FLOOR_PARTS)
                if b is not None]
    floor_tops = {p["storey"]: _local_box(p)[1][1] for p in doc["placements"] if p["part"] in P.FLOOR_PARTS}
    for p in doc["placements"]:
        if p["part"] not in P.COLUMNS.values() or p["key"] != f"post/{p['source'].get('vertex')}":
            continue
        b = _local_box(p)
        cx, cz = (b[0][0] + b[1][0]) / 2, (b[0][2] + b[1][2]) / 2
        above = [c[0][1] for c in ceilings if c[0][0] <= cx <= c[1][0] and c[0][2] <= cz <= c[1][2] and c[0][1] >= b[1][1] - GRID]
        if not above:
            out.append(f"{p['key']} holds no ceiling")
        elif abs(min(above) - b[1][1]) > GRID:
            out.append(f"{p['key']} stops {min(above) - b[1][1]:.2f} under the ceiling it should hold")
        if p["storey"] in floor_tops and abs(b[0][1] - floor_tops[p["storey"]]) > GRID:
            out.append(f"{p['key']} does not stand on its floor")
    return out


def battlement_faults(doc: dict) -> list[str]:
    out = []
    level, storey, slab = doc["inputs"]["level"], doc["inputs"]["storey"], float(P.JOIST_ZONE)
    breast, high = float(P.BREAST), float(P.MERLON_HIGH)
    rooms = {r["key"]: r for r in doc["rooms"]}

    def walk_y(r: dict) -> float:
        return (r["storey"] + r["levels"] - 1) * level + storey + slab

    def tallest(keys) -> dict:
        return max((rooms[k] for k in keys if k), key=lambda r: r["levels"])

    boxes = {p["key"]: _local_box(p) for p in doc["placements"]}
    walks = [b for k, b in boxes.items() if k.startswith("walk/") and b is not None]
    risers = [b for p in doc["placements"] if p["layer"] == "walls" and p["role"] in SOLID_ROLES
              for b in [boxes[p["key"]]] if b is not None]
    for r in rooms.values():
        if not r["top"] or r["decorative"]:
            continue
        y = walk_y(r)
        cover = [(b[0][0], b[0][2], b[1][0], b[1][2]) for b in walks if abs(b[1][1] - y) < GRID]
        cover += [(b[0][0], b[0][2], b[1][0], b[1][2]) for b in risers if b[0][1] < y - slab / 2 < b[1][1]]
        for x0, z0, x1, z1 in climb_mod.rect_minus(tuple(r["rect"]), cover):
            if x1 - x0 > GRID and z1 - z0 > GRID:
                out.append(f"{r['key']} has no walk at {y:g} over ({x0:g}, {z0:g})-({x1:g}, {z1:g})")
    for run in doc["runs"]:
        keys = [k for k in run["rooms"] if k]
        if not keys:
            continue
        tall = tallest(keys)
        if not tall["top"] or not (run["kind"] == "exterior" or any(rooms[k]["levels"] < tall["levels"] for k in keys)):
            continue
        parapet = boxes.get(f"battlement/{run['key']}/parapet")
        if parapet is None:
            out.append(f"{run['key']}: a top edge without a parapet")
            continue
        if abs(parapet[0][1] - run["top"]) > GRID:
            out.append(f"{run['key']}: the parapet starts at {parapet[0][1]:g}, not on its wall at {run['top']:g}")
        if abs(parapet[1][1] - (walk_y(tall) + breast)) > GRID:
            out.append(f"{run['key']}: the parapet is not breast high over the walk")
        merlons = [b for k, b in boxes.items() if k.startswith(f"battlement/{run['key']}/merlon-")]
        if not merlons:
            out.append(f"{run['key']}: a parapet without merlons")
        for b in merlons:
            inside = all(parapet[0][i] - GRID <= b[0][i] and b[1][i] <= parapet[1][i] + GRID for i in (0, 2))
            if not inside or abs(b[0][1] - parapet[1][1]) > GRID:
                out.append(f"{run['key']}: a merlon off its parapet")
    for v in doc["vertices"]:
        if not v["outer"] or not v["rooms"] or v["box"] is None or not tallest(v["rooms"])["top"]:
            continue
        cap = boxes.get(f"battlement/{v['key']}")
        if cap is None:
            out.append(f"{v['key']}: an outer corner without its merlon")
        elif abs(cap[1][1] - (walk_y(tallest(v["rooms"])) + breast + high)) > GRID:
            out.append(f"{v['key']}: the corner merlon does not reach the merlons' height")
    sockets = {s["key"] for s in doc["sockets"]}
    for d in doc["doors"]:
        if d["part"] == "gate_arch" and f"gate/{d['key']}/portcullis" not in sockets:
            out.append(f"{d['key']}: a gate without its portcullis socket")
    return out


def ceiling_faults(doc: dict) -> list[str]:
    out = []
    ceilings = [(p["key"], _local_box(p)) for p in doc["placements"] if p["part"] in P.CEILING_PARTS]
    floors = [(p["key"], _local_box(p)) for p in doc["placements"] if p["part"] in P.FLOOR_PARTS and p["storey"] == 0]
    for room in doc["rooms"]:
        if room["decorative"] or room["storey"] != 0:
            continue
        for x, z in _walkable(doc, room):
            over = [(k, b) for k, b in ceilings if b is not None and b[0][0] <= x <= b[1][0] and b[0][2] <= z <= b[1][2]]
            under = [k for k, b in floors if b is not None and b[0][0] <= x <= b[1][0] and b[0][2] <= z <= b[1][2]]
            if len(over) != 1:
                out.append(f"({x:g}, {z:g}) in {room['key']} has {len(over)} ceilings")
            elif over[0][1][0][1] < CLEARANCE:
                out.append(f"({x:g}, {z:g}) in {room['key']}: {over[0][1][0][1]:g} of clearance under {over[0][0]}")
            if len(under) != 1:
                out.append(f"({x:g}, {z:g}) in {room['key']} has {len(under)} floors")
    return out


def _way_centres(doc: dict) -> list[tuple[tuple[float, float], set]]:
    runs = {r["key"]: r for r in doc["runs"]}
    out = []
    for d in doc["doors"]:
        r = runs[d["run"]]
        sx, sz = r["local"]["start"]
        ux, uz = UNIT[r["local"]["yaw"]]
        t = (d["clear"][0] + d["clear"][1]) / 2
        out.append(((sx + ux * t, sz + uz * t), set(r["rooms"])))
    return out


def _halls(doc: dict) -> dict[str, str]:
    parent = {r["key"]: r["key"] for r in doc["rooms"]}

    def root(k):
        while parent[k] != k:
            k = parent[k]
        return k

    for r in doc["runs"]:
        if r["kind"] == "open":
            a, b = (root(k) for k in r["rooms"])
            parent[a] = b
    return {k: root(k) for k in parent}


def column_path_faults(doc: dict, width: float = 2.0) -> list[str]:
    out = []
    ways = _way_centres(doc)
    group = _halls(doc)
    columns = [(p["key"], b) for p in doc["placements"] if p["source"].get("part") in P.COLUMNS.values()
               for b in [_local_box(p)] if b is not None]
    for i, (a, rooms_a) in enumerate(ways):
        for b, rooms_b in ways[i + 1:]:
            if not ({group[k] for k in rooms_a} & {group[k] for k in rooms_b}):
                continue
            steps = max(int(math.dist(a, b) / 0.25), 1)
            for key, box in columns:
                for n in range(steps + 1):
                    x, z = a[0] + (b[0] - a[0]) * n / steps, a[1] + (b[1] - a[1]) * n / steps
                    dx = max(box[0][0] - x, 0.0, x - box[1][0])
                    dz = max(box[0][2] - z, 0.0, z - box[1][2])
                    if math.hypot(dx, dz) < width / 2:
                        out.append(f"{key} stands on the way from ({a[0]:g}, {a[1]:g}) to ({b[0]:g}, {b[1]:g})")
                        break
    return out


def _in_rect(rect, x: float, z: float) -> bool:
    return rect[0] - 1e-6 <= x <= rect[2] + 1e-6 and rect[1] - 1e-6 <= z <= rect[3] + 1e-6


def _floor_tops(doc: dict, storey: int) -> list[tuple[list[float], list[float]]]:
    return [b for b in (_local_box(p) for p in doc["placements"] if p["part"] in P.FLOOR_PARTS and p["storey"] == storey)
            if b is not None]


def climb_faults(doc: dict) -> list[str]:
    out = []
    rooms = {r["key"]: r for r in doc["rooms"]}
    boxes = {p["key"]: (p, _local_box(p)) for p in doc["placements"]}
    wall = doc["inputs"]["wall_depth"]
    for c in doc["climbs"]:
        low, high = rooms[c["low"]], rooms[c["high"]]
        x0, z0, x1, z1 = low["rect"]
        inner = (x0 + wall, z0 + wall, x1 - wall, z1 - wall)
        own = [(k, b) for k, (p, b) in boxes.items() if p["group"] == c["key"] and p["layer"] == "climb" and b is not None]
        for k, b in own:
            if _outside(b, inner):
                out.append(f"{k} stands outside {c['low']} or in its walls")
        floors = _floor_tops(doc, high["storey"])
        for w in c["wells"]:
            for b in floors:
                if min(w[2], b[1][0]) - max(w[0], b[0][0]) > 1e-6 and min(w[3], b[1][2]) - max(w[1], b[0][2]) > 1e-6:
                    out.append(f"{c['key']}: the floor of storey {high['storey']} is not cut over its well")
                    break
        ax, az = c["arrive"]
        for key, (p, b) in boxes.items():
            if b is not None and p["role"] in SOLID_ROLES and p["layer"] != "floor" and b[0][1] < c["top"] + climb_mod.HEADROOM \
                    and b[1][1] > c["top"] + 1e-6 and b[0][0] - 0.4 < ax < b[1][0] + 0.4 and b[0][2] - 0.4 < az < b[1][2] + 0.4:
                out.append(f"{c['key']}: {key} blocks the way off the top")
        if not _in_rect(high["rect"], ax, az) or not any(b[0][0] <= ax <= b[1][0] and b[0][2] <= az <= b[1][2] for b in floors):
            out.append(f"{c['key']}: it does not arrive on the floor of {c['high']}")
        if c["kind"] in ("stair", "turning"):
            tops = sorted(boxes[k][1][1][1] for k in c["pieces"])
            steps = [b - a for a, b in zip([c["base"]] + tops, tops + [c["top"]])]
            if max(steps) - min(steps) > 1e-3 or max(steps) > float(P.RISER) + 1e-6:
                out.append(f"{c['key']}: uneven or too high risers {min(steps):.3f} to {max(steps):.3f}")
            for k in c["pieces"]:
                tread = boxes[k][1]
                above = [b[0][1] for key, (p, b) in boxes.items() if b is not None and p["role"] in SOLID_ROLES
                         and p["layer"] != "climb" and b[0][1] > tread[1][1] - 1e-6
                         and min(tread[1][0], b[1][0]) - max(tread[0][0], b[0][0]) > 1e-6
                         and min(tread[1][2], b[1][2]) - max(tread[0][2], b[0][2]) > 1e-6]
                if above and min(above) - tread[1][1] < climb_mod.HEADROOM - 1e-6:
                    out.append(f"{k}: {min(above) - tread[1][1]:.2f} headroom, under {climb_mod.HEADROOM:g}")
    return out


def _outside(b, rect) -> bool:
    return b[0][0] < rect[0] - 1e-6 or b[0][2] < rect[1] - 1e-6 or b[1][0] > rect[2] + 1e-6 or b[1][2] > rect[3] + 1e-6


def stone_faults(doc: dict) -> list[str]:
    line = doc["inputs"]["stone_to"]
    exterior = {r["key"] for r in doc["runs"] if r["kind"] == "exterior"}
    out = []
    for p in doc["placements"]:
        faced = p["layer"] == "walls" and p["role"] in ("exterior", "frame") and p["source"].get("run") in exterior
        post = p["source"].get("outer", False) and p["part"] != "anchor"
        if not (faced or post):
            continue
        b = _local_box(p)
        if b is None:
            continue
        stone = P.material(p["part"]) == "stone"
        if b[0][1] < line - GRID and b[1][1] > line + GRID:
            out.append(f"{p['key']} crosses the stone line at {line:g}")
        elif b[1][1] <= line + GRID and not stone:
            out.append(f"{p['key']} is {P.material(p['part'])} below the stone line at {line:g}")
        elif b[0][1] >= line - GRID and p["part"] in ("base_course", "quoin"):
            out.append(f"{p['key']} is base stone above the stone line at {line:g}")
    return out


def reach_faults(doc: dict) -> list[str]:
    real = {r["key"] for r in doc["rooms"] if not r["decorative"]}
    if not real:
        return []
    runs = {r["key"]: r for r in doc["runs"]}
    links: dict[str, set[str]] = {k: set() for k in real}
    for r in doc["runs"]:
        if r["kind"] in ("door", "open", "secret") and len(r["rooms"]) == 2:
            a, b = r["rooms"]
            links[a].add(b)
            links[b].add(a)
    out = []
    for c in doc["climbs"]:
        if c["low"] not in real or c["high"] not in real:
            out.append(f"{c['key']} leads to a decorative room")
            continue
        links[c["low"]].add(c["high"])
        links[c["high"]].add(c["low"])
    start = {room for d in doc["doors"] if d["exterior"] for room in runs[d["run"]]["rooms"]}
    seen, todo = set(start), list(start)
    while todo:
        for nxt in links.get(todo.pop(), ()):
            if nxt not in seen:
                seen.add(nxt)
                todo.append(nxt)
    if not start:
        return out + ["no room has a door to the outside"]
    return out + [f"{k} is not reached through doors and climbs" for k in sorted(real - seen)]


def floor_cover_faults(doc: dict, step: float = 1.0) -> list[str]:
    out = []
    half = doc["inputs"]["wall_depth"] / 2
    for r in doc["rooms"]:
        if r["decorative"]:
            continue
        floors = _floor_tops(doc, r["storey"])
        storeys = {room["key"]: room["storey"] for room in doc["rooms"]}
        wells = [w for c in doc["climbs"] if storeys[c["high"]] == r["storey"] for w in c["wells"]]
        x0, z0, x1, z1 = r["rect"]
        x = x0 + half + step / 2
        while x < x1 - half:
            z = z0 + half + step / 2
            while z < z1 - half:
                held = any(b[0][0] - 1e-6 <= x <= b[1][0] + 1e-6 and b[0][2] - 1e-6 <= z <= b[1][2] + 1e-6 for b in floors)
                if not held and not any(_in_rect(w, x, z) for w in wells):
                    out.append(f"{r['key']}: no floor under ({x:g}, {z:g})")
                    break
                z += step
            x += step
    return out


def coverage(fixture) -> list[str]:
    out = []
    lines, _, _ = plan_mod.lone_or_rooms(fixture)
    for result in plan_mod._fits(lines, fixture.family).values():
        if result.ok:
            out.extend(coverage_faults(result))
    return out


def run_all(fixture, headings=(0, 90, 180, 270)) -> dict[str, list[str]]:
    faults: dict[str, list[str]] = {}
    for h in headings:
        doc = plan_mod.build(fixture, h)
        if doc["diagnostics"]:
            faults[f"heading {h} diagnostics"] = [f"{d['code']}: {d['reason']}" for d in doc["diagnostics"]]
            continue
        found_all = [("overlaps", solid_overlaps(doc)), ("clear", clear_faults(doc)), ("loop", loop_faults(doc)),
                     ("vertex", vertex_faults(doc)), ("walls", wall_faults(doc)), ("climb", climb_faults(doc)),
                     ("reach", reach_faults(doc)), ("floor", floor_cover_faults(doc)), ("stone", stone_faults(doc)),
                     ("base", base_closed_faults(doc)), ("column", column_faults(doc))]
        if fixture.roof == plan_mod.BATTLEMENTS:
            found_all.append(("battlement", battlement_faults(doc)))
        if doc["roof"] is not None:
            found_all.append(("roof", roof_faults(doc)))
        found_all.append(("footing", footing_faults(doc)))
        if doc["inputs"]["setting"] == "rock":
            found_all += [("rock", rock_faults(doc)), ("ceiling", ceiling_faults(doc)), ("way", column_path_faults(doc))]
        for name, found in found_all:
            if found:
                faults[f"heading {h} {name}"] = found
    cover = coverage(fixture)
    if cover:
        faults["coverage"] = cover
    return faults


def _inside(pt, rect, tol=1e-6) -> bool:
    return rect[0] - tol <= pt[0] <= rect[1] + tol and rect[2] - tol <= pt[1] <= rect[3] + tol


def door_faults(doc: dict) -> list[str]:
    out = []
    depth = doc["inputs"]["wall_depth"]
    for d in doc["doors"]:
        c0, c1 = d["clear"]
        env = d["envelope"]
        states = d["states"]
        closed = states["closed"]["corners"]
        ts = sorted(p[0] for p in closed)
        if ts[0] > c0 + 1e-6 or ts[-1] < c1 - 1e-6:
            out.append(f"{d['key']}: the closed leaf does not cover the opening")
        for name, row in states.items():
            for p in row["corners"]:
                if not d["hidden"] and not _inside(p, env):
                    out.append(f"{d['key']}: {name} leaf corner {p} leaves the swing envelope")
        open_ = states["open"]["corners"]
        lo, hi = min(p[0] for p in open_), max(p[0] for p in open_)
        if not d["hidden"] and (hi > c0 + 1e-6 and lo < c1 - 1e-6):
            out.append(f"{d['key']}: the open leaf stands in the passage")
        if states["return"]["angle"] != states["opening"]["angle"] or DOOR_CYCLE[-1] != "closed":
            out.append(f"{d['key']}: the return does not retrace the opening to closed")
        a, b, z0, z1 = d["approach_swing"]
        if not d["hidden"] and min(z1, env[3]) - max(z0, env[2]) > 1e-6:
            out.append(f"{d['key']}: the swing-side approach stands in the swing")
        a, b, z0, z1 = d["approach_other"]
        if min(z1, env[3]) - max(z0, env[2]) > 1e-6 and abs(z1 - z0) > 0:
            out.append(f"{d['key']}: the far-side approach stands in the swing")
        if d["swing"] < 0 and env[3] > (0.0 if d["hidden"] else -depth) + 1e-6:
            out.append(f"{d['key']}: the swing crosses to the other face")
    return out


DOOR_CYCLE = ("closed", "opening", "open", "return", "closed")


def face_cover(doc: dict, run: str, roles=("exterior", "interior", "frame", "solid", "leaf")) -> set:
    cells = set()
    for p in doc["placements"]:
        if p["source"].get("run") != run and not p["key"].startswith(run + "/"):
            continue
        if p["role"] not in roles or p["shape"] != "box":
            continue
        cells.add((p["part"] if p["part"] not in ("secret_panel", "secret_leaf") else "wall", tuple(p["origin"]),
                   tuple(p["size"]), p["role"] if p["role"] != "leaf" else "interior"))
    return cells


def face_samples(doc: dict, run: str, step: float = 0.25) -> set:
    line = next(r for r in doc["runs"] if r["key"] == run)
    boxes = [aabb(p) for p in doc["placements"] if p["role"] in ("exterior", "interior", "frame", "solid", "leaf")
             and (p["source"].get("run") == run or p["key"].startswith(run + "/")) and aabb(p) is not None]
    sx, sy, sz = line["start"]
    ex, _, ez = line["end"]
    length = line["length"]
    ux, uz = (ex - sx) / length, (ez - sz) / length
    nx, nz = -uz, ux
    hits = set()
    n = int(length / step)
    for i in range(n):
        t = (i + 0.5) * step
        for depth in (-0.15, -0.65):
            x, z = sx + ux * t - nx * depth, sz + uz * t - nz * depth
            for j in range(int(line["top"] - line["base"]) * 4):
                y = line["base"] + (j + 0.5) * 0.25
                if any(b[0][0] <= x <= b[1][0] and b[0][1] <= y <= b[1][1] and b[0][2] <= z <= b[1][2] for b in boxes):
                    hits.add((round(t, 3), round(y, 3), depth))
    return hits


def field_height(f: dict, x: float, z: float) -> float:
    v = z if f["axis"] == "x" else x
    return f["ridge_y"] - abs(v - f["ridge"]) * f["tan"]


def roof_cover_faults(doc: dict, step: float = 1.0) -> list[str]:
    out = []
    roof = doc["roof"]
    fields = roof["fields"]
    rooms = doc["rooms"]
    top = {}
    for r in rooms:
        x0, z0, x1, z1 = r["rect"]
        i = 0
        while x0 + (i + 0.5) * step < x1:
            j = 0
            while z0 + (j + 0.5) * step < z1:
                key = (round(x0 + (i + 0.5) * step, 3), round(z0 + (j + 0.5) * step, 3))
                top[key] = max(top.get(key, 0), r["storey"] + 1)
                j += 1
            i += 1
    for (x, z), h in top.items():
        over = [f for f in fields if f["height"] == h and f["plan"][0] <= x < f["plan"][1] and f["plan"][2] <= z < f["plan"][3]]
        if len(over) != 1:
            out.append(f"({x}, {z}) at height {h} lies under {len(over)} roof fields")
    eave = doc["inputs"]["stand_ins"]["roof"]["eave"]
    for x0, z0, x1, z1 in doc["holes"]:
        x, z = x0 + eave + 0.01, z0 + eave + 0.01
        while x < x1 - eave:
            z = z0 + eave + 0.01
            while z < z1 - eave:
                if any(f["plan"][0] < x < f["plan"][1] and f["plan"][2] < z < f["plan"][3] for f in fields):
                    out.append(f"the hole at ({x:.2f}, {z:.2f}) is roofed")
                z += step
            x += step
    return out


def roof_form_faults(doc: dict) -> list[str]:
    roof, out = doc["roof"], []
    span = doc["inputs"]["roof_range"]
    covering = P.COVERINGS[roof["covering"]]
    ranges = {r["key"]: r for r in roof["ranges"]}
    for f in roof["fields"]:
        rng = ranges[f["range"]]
        deg = math.degrees(math.atan(f["tan"]))
        if (rng["kind"] == "gable" or rng["free"]) and not span[0] - 1e-6 <= deg <= span[1] + 1e-6:
            out.append(f"{f['key']} lies at {deg:.2f} degrees, a {roof['form']} roof of {covering.key} at {span[0]:g} to {span[1]:g}")
        if roof["form"] == "low" and not f["walkable"]:
            out.append(f"{f['key']} at {deg:.2f} degrees is too steep to walk on")
    for p in doc["placements"]:
        if p["part"] == "roof_plane" and p["material"] != covering.material:
            out.append(f"{p['key']} is {p['material']}, the roof is {covering.material}")
    if roof["form"] == "flat":
        rects = [r["rect"] for r in doc["rooms"]]
        for f in roof["fields"]:
            x0, x1, z0, z1 = f["plan"]
            for x, z in ((x0, z0), (x0, z1), (x1, z0), (x1, z1)):
                if not any(r[0] - 1e-6 <= x <= r[2] + 1e-6 and r[1] - 1e-6 <= z <= r[3] + 1e-6 for r in rects):
                    out.append(f"{f['key']} reaches past the walls at ({x:.2f}, {z:.2f}): a flat roof has no eave")
        parapets = {(p["range"], p["edge"]): p for p in roof["parapets"]}
        drawn = {p["key"]: p for p in doc["placements"] if p["part"] == "roof_parapet"}
        for r in roof["ranges"]:
            edges = [f"v{i}" for i in (0, 1) if r["open"][i]] + [f"u{i}" for i in (0, 1) if r["ends"][i] in ("free", "lower")]
            for edge in edges:
                row = parapets.get((r["key"], edge))
                if row is None or row["key"] not in drawn:
                    out.append(f"{r['key']}: no parapet on its open edge {edge}")
                    continue
                if abs(row["base"] - r["top"]) > 1e-6:
                    out.append(f"{row['key']} stands at {row['base']:g}, off the wall top {r['top']:g}")
                if abs(row["top"] - row["surface"] - float(P.ROOF_PARAPET)) > 1e-6:
                    out.append(f"{row['key']} rises {row['top'] - row['surface']:.3f} over the roof, not {float(P.ROOF_PARAPET):g}")
                if abs(drawn[row["key"]]["size"][1] - (row["top"] - row["base"])) > 1e-3:
                    out.append(f"{row['key']} is drawn {drawn[row['key']]['size'][1]:.3f} tall, not {row['top'] - row['base']:.3f}")
    if roof["form"] == "mono":
        walls = {w["range"]: w for w in roof["walls"]}
        for r in roof["ranges"]:
            if not r["free"]:
                continue
            w = walls.get(r["key"])
            ridge = max(f["ridge_y"] for f in roof["fields"] if f["range"] == r["key"])
            if w is None:
                out.append(f"{r['key']}: a one-sided roof with no high wall")
            elif abs(w["base"] - r["top"]) > 1e-6 or abs(w["top"] - ridge) > 1e-6:
                out.append(f"{w['key']} runs {w['base']:g} to {w['top']:g}, not the wall top {r['top']:g} to the roof {ridge:g}")
    return out


def roof_faults(doc: dict) -> list[str]:
    return (roof_cover_faults(doc) + seam_faults(doc) + valley_faults(doc) + seat_faults(doc) + clash_faults(doc)
            + roof_form_faults(doc))


def seam_faults(doc: dict) -> list[str]:
    out = []
    roof = doc["roof"]
    lines = set()
    for r in doc["rooms"]:
        x0, z0, x1, z1 = r["rect"]
        lines |= {x0, x1} if roof["axis"] == "x" else {-z0, -z1}
    for f in roof["fields"]:
        rng = next(r for r in roof["ranges"] if r["key"] == f["range"])
        for u in f["u"]:
            if rng["u"][0] < u < rng["u"][1] and any(abs(u - c) < 1e-6 for c in lines):
                out.append(f"{f['key']} ends on the internal room boundary {u:g}")
    for g in roof["gables"]:
        rng = next(r for r in roof["ranges"] if r["key"] == g["range"])
        if rng["ends"][0 if abs(g["at"] - rng["u"][0]) < 1e-9 else 1] not in ("free", "lower"):
            out.append(f"{g['key']} stands on an internal boundary")
    return out


def valley_faults(doc: dict) -> list[str]:
    return [f"{v['key']} has no outlet" for v in doc["roof"]["valleys"] if not any(o["open"] for o in v["outlets"])]


def seat_faults(doc: dict) -> list[str]:
    out = []
    for f in doc["roof"]["fields"]:
        x0, x1, z0, z1 = f["plan"]
        edge = f["edge_at"]
        mid_u = (f["u"][0] + f["u"][1]) / 2
        x, z = (mid_u, edge) if f["axis"] == "x" else (edge, -mid_u)
        if abs(field_height(f, x, z) - f["top"]) > JOINT_TOLERANCE:
            out.append(f"{f['key']}: underside {field_height(f, x, z):.4f} at the wall line, wall top {f['top']}")
        p = next(p for p in doc["placements"] if p["key"] == f["key"])
        drawn = box_underside(p, doc, x, z)
        if drawn is not None and abs(drawn - field_height(f, x, z) - doc["inputs"]["floor"]) > 0.01:
            out.append(f"{f['key']}: drawn underside {drawn:.4f} differs from the field {field_height(f, x, z):.4f}")
    for g in doc["roof"]["gables"]:
        p = next(p for p in doc["placements"] if p["key"] == g["key"])
        base = p["local"]["origin"][1] - p["size"][1] / 2
        if abs(base - g["base"]) > JOINT_TOLERANCE:
            out.append(f"{g['key']}: gable base {base} is not the wall top {g['base']}")
    return out


def box_underside(p: dict, doc: dict, x: float, z: float) -> float | None:
    ox, oy, oz = p["local"]["origin"]
    yaw, pitch = math.radians(p["local"]["yaw"]), math.radians(p["local"]["pitch"])
    sx, sy, sz = p["size"]
    fwd = (math.sin(yaw) * math.cos(pitch), -math.sin(pitch), math.cos(yaw) * math.cos(pitch))
    up = (math.sin(yaw) * math.sin(pitch), math.cos(pitch), math.cos(yaw) * math.sin(pitch))
    bx, by, bz = ox - up[0] * sy / 2, oy - up[1] * sy / 2, oz - up[2] * sy / 2
    if abs(up[1]) < 1e-9:
        return None
    return by - (up[0] * (x - bx) + up[2] * (z - bz)) / up[1] + doc["inputs"]["floor"]


def clash_faults(doc: dict, step: float = 1.0) -> list[str]:
    out = []
    fields = doc["roof"]["fields"]
    thick = doc["inputs"]["stand_ins"]["roof"]["thick"]
    for i, a in enumerate(fields):
        for b in fields[i + 1:]:
            x0, x1 = max(a["plan"][0], b["plan"][0]), min(a["plan"][1], b["plan"][1])
            z0, z1 = max(a["plan"][2], b["plan"][2]), min(a["plan"][3], b["plan"][3])
            if x1 - x0 <= 1e-6 or z1 - z0 <= 1e-6:
                continue
            if a["height"] == b["height"]:
                out.append(f"{a['key']} and {b['key']} overlap in plan")
                continue
            hi, lo = (a, b) if a["height"] > b["height"] else (b, a)
            for x in (x0 + 0.01, (x0 + x1) / 2, x1 - 0.01):
                for z in (z0 + 0.01, (z0 + z1) / 2, z1 - 0.01):
                    top = field_height(lo, x, z) + thick / math.cos(math.atan(lo["tan"]))
                    if field_height(hi, x, z) < top - 1e-6:
                        out.append(f"{hi['key']} cuts {lo['key']} at ({x:.2f}, {z:.2f})")
    return out


def absent_storey_faults(doc: dict) -> list[str]:
    out = []
    real = {(r["storey"], tuple(r["rect"])) for r in doc["rooms"] if not r["decorative"]}
    storeys = {r["storey"] for r in doc["rooms"] if not r["decorative"]}
    for p in doc["placements"]:
        if p["role"] in ("interior", "furnishing") or p["part"] in P.FLOOR_PARTS:
            if p["storey"] not in storeys:
                out.append(f"{p['key']} stands at storey {p['storey']} which has no room")
    return out


def group_faults(doc: dict) -> list[str]:
    keys = {p["key"]: p for p in doc["placements"]}
    out = []
    for p in doc["placements"]:
        if p["parent"]:
            parent = keys.get(p["parent"])
            if parent is None:
                out.append(f"{p['key']}: parent {p['parent']} is missing")
            elif parent["group"] != p["group"]:
                out.append(f"{p['key']}: group {p['group']!r} differs from its parent's {parent['group']!r}")
    return out


def visible(doc: dict, viewer: int | None) -> set[str]:
    if viewer is None:
        return {p["key"] for p in doc["placements"]}
    return {p["key"] for p in doc["placements"] if p["group"] != "lid" and p["storey"] <= viewer}


def base_closed_faults(doc: dict, step: float = 0.25) -> list[str]:
    floor, slope = doc["inputs"]["floor"], doc["inputs"]["slope"]
    if floor <= 0:
        return []
    px, pz = doc["pivot_local"][0], doc["pivot_local"][2]
    solids = [b for b in (_local_box(p) for p in doc["placements"] if p["role"] in SOLID_ROLES) if b is not None]
    out = []
    for run in doc["runs"]:
        if run["kind"] != "exterior" or run["storey"] != 0:
            continue
        sx, sz = run["local"]["start"]
        a = math.radians(run["local"]["yaw"])
        ux, uz, nx, nz = math.cos(a), -math.sin(a), math.sin(a), math.cos(a)
        t = step / 2
        while t < run["length"]:
            x, z = sx + ux * t - nx * 0.5, sz + uz * t - nz * 0.5
            ground = slope * x - floor
            y = ground + step / 2
            while y < 0.0:
                if not any(b[0][0] - 1e-6 <= x <= b[1][0] + 1e-6 and b[0][1] - 1e-6 <= y <= b[1][1] + 1e-6
                           and b[0][2] - 1e-6 <= z <= b[1][2] + 1e-6 for b in solids):
                    out.append(f"{run['key']}: open under the wall at {t:g}, height {y + floor:.2f} above the ground line")
                    break
                y += step
            t += step
    return out


def footing_faults(doc: dict) -> list[str]:
    out = []
    slope, floor = doc["inputs"]["slope"], doc["inputs"]["floor"]
    course = 0.5
    for p in doc["placements"]:
        if p["part"] != "footing":
            continue
        lo, hi = aabb(p)
        px = doc["pivot_local"][0]
        ground_min = min(slope * (lo[0] + px), slope * (hi[0] + px)) if doc["heading"] == 0 else None
        if ground_min is not None and lo[1] > ground_min + 1e-6:
            out.append(f"{p['key']}: bottom {lo[1]:.3f} floats over ground {ground_min:.3f}")
        steps = (floor - 0.3 - lo[1]) / course
        if abs(steps - round(steps)) > GRID / course:
            out.append(f"{p['key']}: bottom {lo[1]:.3f} is not a whole course below the floor")
    return out
