from __future__ import annotations

import json
import math

import numpy as np

from tools.house_lab import climb as climb_mod
from tools.house_lab import far as far_mod
from tools.house_lab import framing
from tools.house_lab import hull as H
from tools.house_lab import parts as P
from tools.house_lab import plan as plan_mod
from tools.house_lab.wall_fit import coverage_faults
from tools.house_lab.roof import Frame

JOINT_TOLERANCE = 0.001
GRID = plan_mod.GRID
SOLID_ROLES = ("exterior", "interior", "frame", "solid", "furnishing")
OPEN_ROLES = ("clear", "reserve", "anchor")
LOW_PIECE = 0.25


def reaching(role: str, top: float) -> bool:
    return role not in OPEN_ROLES and top >= LOW_PIECE


def extents(placement: dict) -> tuple[float, float, float, float, float, float]:
    sx, sy, sz = placement["size"]
    yaw = math.radians(placement["yaw"])
    pitch = math.radians(placement["pitch"])
    roll = math.radians(placement.get("roll", 0.0))
    cr, sr = abs(math.cos(roll)), abs(math.sin(roll))
    tx, ty = sx * cr + sy * sr, sx * sr + sy * cr
    cp, sp = abs(math.cos(pitch)), abs(math.sin(pitch))
    rz, ry = sz * cp + ty * sp, sz * sp + ty * cp
    hx = abs(math.cos(yaw)) * tx / 2 + abs(math.sin(yaw)) * rz / 2
    hz = abs(math.sin(yaw)) * tx / 2 + abs(math.cos(yaw)) * rz / 2
    hy = ry / 2
    o = placement["origin"]
    return o[0] - hx, o[1] - hy, o[2] - hz, o[0] + hx, o[1] + hy, o[2] + hz


def reach_past(doc: dict) -> dict[str, float]:
    return reach_of(doc["placements"], doc["jetty"]["plot"])


def reach_of(placements: list[dict], plot) -> dict[str, float]:
    w, d = (float(v) for v in plot)
    out = {"north": 0.0, "south": 0.0, "west": 0.0, "east": 0.0}
    for p in placements:
        e = extents(dict(p, origin=p["local"]["origin"], yaw=p["local"]["yaw"]))
        if not reaching(p["role"], e[4]):
            continue
        out["west"], out["east"] = max(out["west"], -e[0]), max(out["east"], e[3] - w)
        out["north"], out["south"] = max(out["north"], -e[2]), max(out["south"], e[5] - d)
    return out


JETTY_KINDS = ("joist_end", "jetty_bracket")
KEPT_CLEAR = ("door swing", "clear approach")


def jetty_faults(doc: dict) -> list[str]:
    out = []
    m = P.MEASURES[doc["inputs"]["family"]]
    spacing = float(m.joist[0])
    pieces = [p for p in doc["placements"] if p["part"] in JETTY_KINDS]
    keep = [p for p in doc["placements"] if p["role"] == "reserve" and p["source"].get("rule") in KEPT_CLEAR]
    for p in pieces:
        e = extents(p)
        for r in keep:
            k = extents(r)
            if min(e[3], k[3]) - max(e[0], k[0]) > plan_mod.TOUCH and min(e[5], k[5]) - max(e[2], k[2]) > plan_mod.TOUCH:
                out.append(f"{p['key']} reaches over {r['key']} ({r['source']['rule']})")
                break
    for o in doc["jetty"]["overhangs"]:
        mine = [p for p in pieces if p["source"].get("room") == o["room"] and p["source"].get("side") == o["side"]]
        joists = [p for p in mine if p["part"] == "joist_end"]
        if not joists:
            out.append(f"{o['room']} steps out {o['depth']:g} on {o['side']} with no joists under it")
            continue
        along = 0 if o["side"] in ("north", "south") else 2
        local = sorted(p["local"]["origin"][along] for p in joists)
        a, c = o["span"]
        gaps = [y - x for x, y in zip([a] + local, local + [c])]
        door = max([0.0] + [d["span"][1] - d["span"][0] + 2 * float(m.bracket[1]) for d in doc["doors"] if d["exterior"]])
        if max(gaps) > 2 * spacing + door + plan_mod.TOUCH:
            out.append(f"{o['room']} {o['side']} jetty leaves {max(gaps):.2f} without a joist")
        if not any(p["part"] == "jetty_bracket" for p in mine):
            out.append(f"{o['room']} {o['side']} jetty stands on no bracket")
    return out


KEPT_ROLES = SOLID_ROLES + ("clear", "reserve")


def aabb(p: dict) -> tuple[list[float], list[float]] | None:
    if p["shape"] not in ("box", "cylinder", "frustum", "hull") or abs(p["pitch"]) > 1e-9 or p["yaw"] % 90 > 1e-9:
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
        nxt = [b for b in runs if b["storey"] == a["storey"] and math.dist(a["end"][::2], b["start"][::2]) <= JOINT_TOLERANCE]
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
        if p["part"] not in P.POST_PARTS or "colonnade" in p["source"] or "stair" in p["source"]:
            continue
        key = p["source"].get("vertex")
        if key not in by_key:
            out.append(f"{p['key']} is a post that belongs to no vertex")
            continue
        posts.setdefault(key, []).append(p)
    halls = {r["key"]: r.get("hall") for r in doc["rooms"]}
    colonnaded = {c["hall"] for c in doc.get("colonnades", [])}
    for key, v in by_key.items():
        found = posts.get(key, [])
        stone = quoins.get(key, [])
        if v["through"] and (v["kind"] not in ("tee", "cross") or v["part"] is not None
                             or any(halls.get(k) not in colonnaded for k in v["rooms"])):
            out.append(f"{key} ({v['kind']}) is marked through but is not a postless tee or cross inside a colonnaded hall")
        if v["part"] is None and (found or stone):
            out.append(f"{key} ({v['kind']}) takes no post but has {len(found) + len(stone)}")
        if v["part"] is not None and v["box"] is not None and v.get("face") is None and (found or stone):
            out.append(f"{key} ({v['kind']}) yields its post to the touching neighbour but has {len(found) + len(stone)}")
        if v["part"] is not None and (v["box"] is None or v.get("face") is not None) and (
                len(found) > 1 or len(stone) > 1 or not (found or stone)):
            out.append(f"{key} ({v['kind']}) has {len(found)} posts and {len(stone)} quoins, not one of each at most")
        if found and stone and abs(min(_local_box(p)[0][1] for p in found) - max(_local_box(q)[1][1] for q in stone)) > JOINT_TOLERANCE:
            out.append(f"{key}: its quoin and its post do not meet at the stone line")
        for p in found:
            if p["part"] != v["part"] or p["source"].get("kind") != v["kind"]:
                out.append(f"{p['key']} is {p['part']} at a {v['kind']} vertex")
            box = v.get("face") or v["box"]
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
            if v["part"] is None and margin > 0 and not v["through"]:
                out.append(f"{r['key']} stops short of {k}, which has no post")
            out.extend(_stop_faults(r, k, v, at_end=bool(i), margin=margin, depth=doc["inputs"]["wall_depth"]))
            if r["kind"] == "exterior":
                legs.setdefault(k, set()).add(margin)
    for k, margins in legs.items():
        if len(margins) > 1:
            out.append(f"the exterior runs meeting at {k} stop at different distances {sorted(margins)}")
    return out


UNIT = {0: (1, 0), 90: (0, -1), 180: (-1, 0), 270: (0, 1)}
NORMAL = {0: (0, 1), 90: (1, 0), 180: (0, -1), 270: (-1, 0)}


def _band(r: dict, t0: float, t1: float, depth: float) -> list[float]:
    sx, sz = r["local"]["start"]
    yaw = r["local"]["yaw"]
    ux, uz = UNIT[yaw]
    nx, nz = NORMAL[yaw]
    pts = [(sx + ux * t - nx * d, sz + uz * t - nz * d) for t in (t0, t1) for d in (0.0, float(depth))]
    return [min(p[0] for p in pts), min(p[1] for p in pts), max(p[0] for p in pts), max(p[1] for p in pts)]


JOINT_KINDS = ("outside", "inside", "tee")


def _grown(r: dict, proud: float, depth: float) -> list[float]:
    x0, z0, x1, z1 = _band(r, -depth - proud, r["length"] + depth + proud, depth)
    nx, nz = NORMAL[r["local"]["yaw"]]
    gx, gz = abs(nx) * proud, abs(nz) * proud
    return [x0 - gx, z0 - gz, x1 + gx, z1 + gz]


def joint_faults(doc: dict) -> list[str]:
    proud, depth = doc["inputs"]["proud"], doc["inputs"]["wall_depth"]
    by_key = {v["key"]: v for v in doc["vertices"]}
    walls: dict[str, list[list[float]]] = {}
    for r in doc["runs"]:
        if r["kind"] != "open":
            for k in r["vertices"]:
                walls.setdefault(k, []).append(_grown(r, proud, depth))
    out = []
    for p in doc["placements"]:
        if p["part"] not in P.POST_PARTS or "colonnade" in p["source"] or "stair" in p["source"]:
            continue
        v = by_key.get(p["source"].get("vertex"))
        if v is None or v["kind"] not in JOINT_KINDS:
            continue
        (x0, _, z0), (x1, _, z1) = _local_box(p)
        bands = walls.get(v["key"], [])
        spots = [(x, z) for x in (x0, (x0 + x1) / 2, x1) for z in (z0, (z0 + z1) / 2, z1)]
        wide = [s for s in spots if not any(_inside(s, (b[0], b[2], b[1], b[3]), JOINT_TOLERANCE) for b in bands)]
        if wide:
            out.append(f"{p['key']} ({v['kind']}) is {x1 - x0:g} by {z1 - z0:g}, wider than its walls and the kit's "
                       f"{proud:g} projection")
    return out


def _stop_faults(r: dict, key: str, v: dict, at_end: bool, margin: float, depth: float) -> list[str]:
    along = "x" if r["local"]["yaw"] % 180 == 0 else "z"
    blocks = ([v["box"]] if v["box"] is not None else []) + [g["box"] for g in v["legs"] if g["axis"] != along]
    length = r["length"]
    lo, hi = (margin, length) if not at_end else (0.0, length - margin)
    out = []
    solid = _band(r, lo, hi, depth)
    for b in blocks:
        if min(solid[2], b[2]) - max(solid[0], b[0]) > 1e-6 and min(solid[3], b[3]) - max(solid[1], b[1]) > 1e-6:
            out.append(f"{r['key']} runs into the post of {key}")
    if margin > 1e-6:
        reach = _band(r, lo - 0.01, hi, depth) if not at_end else _band(r, lo, hi + 0.01, depth)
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


def standing(placements: list[dict]) -> list[tuple[str, tuple]]:
    return [(p["key"], b) for p in placements if p["role"] in KEPT_ROLES and p["layer"] not in ("floor", "ceiling", "roof")
            for b in [_local_box(p)] if b is not None]


def seam_clears(doc: dict) -> set[str]:
    halls = {r["key"]: r["hall"] for r in doc["rooms"]}
    return {f"{r['key']}/clear" for r in doc["runs"] if r["kind"] == "open" and len(r["rooms"]) == 2
            and len({halls.get(k) for k in r["rooms"]}) == 1 and halls.get(r["rooms"][0])}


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
    level = room["floor"]
    solids = [b for b in solids if b is not None and b[0][1] < level + 3.0 and b[1][1] > level + 0.2]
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
    floors = [(p["storey"], b) for p in doc["placements"] if p["part"] in P.FLOOR_PARTS for b in [_local_box(p)] if b is not None]
    for p in doc["placements"]:
        if p["part"] not in P.COLUMNS.values() or p["key"] != f"post/{p['source'].get('vertex') or p['source'].get('column')}":
            continue
        b = _local_box(p)
        cx, cz = (b[0][0] + b[1][0]) / 2, (b[0][2] + b[1][2]) / 2
        above = [c[0][1] for c in ceilings if c[0][0] <= cx <= c[1][0] and c[0][2] <= cz <= c[1][2] and c[0][1] >= b[1][1] - GRID]
        if not above:
            out.append(f"{p['key']} holds no ceiling")
        elif abs(min(above) - b[1][1]) > GRID:
            out.append(f"{p['key']} stops {min(above) - b[1][1]:.2f} under the ceiling it should hold")
        under = [f[1][1] for s, f in floors if s == p["storey"] and f[0][0] <= cx <= f[1][0] and f[0][2] <= cz <= f[1][2]]
        if under and not any(abs(b[0][1] - top) <= GRID for top in under):
            out.append(f"{p['key']} does not stand on the floor under it")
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
            inside = [k for k, b in over if b[0][0] < x < b[1][0] and b[0][2] < z < b[1][2]]
            under = [k for k, b in floors if b is not None and b[0][0] <= x <= b[1][0] and b[0][2] <= z <= b[1][2]]
            if not over or len(inside) > 1:
                out.append(f"({x:g}, {z:g}) in {room['key']} has {len(inside) if over else 0} ceilings")
            elif min(b[0][1] for _, b in over) - room["floor"] < CLEARANCE - 1e-6:
                low = min(over, key=lambda o: o[1][0][1])
                out.append(f"({x:g}, {z:g}) in {room['key']}: {low[1][0][1] - room['floor']:g} of clearance under {low[0]}")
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


WAY_WIDTH = 2.0
NO_WALL = "no wall face"


def ways(doc: dict) -> list[tuple[tuple[float, float], tuple[float, float]]]:
    centres = _way_centres(doc)
    group = _halls(doc)
    return [(a, b) for i, (a, rooms_a) in enumerate(centres) for b, rooms_b in centres[i + 1:]
            if {group[k] for k in rooms_a} & {group[k] for k in rooms_b}]


def way_name(way) -> str:
    (ax, az), (bx, bz) = way
    return f"the way from ({ax:g}, {az:g}) to ({bx:g}, {bz:g})"


def on_way(box, way, width: float = WAY_WIDTH) -> bool:
    a, b = way
    steps = max(int(math.dist(a, b) / 0.25), 1)
    for n in range(steps + 1):
        x, z = a[0] + (b[0] - a[0]) * n / steps, a[1] + (b[1] - a[1]) * n / steps
        dx = max(box[0][0] - x, 0.0, x - box[1][0])
        dz = max(box[0][2] - z, 0.0, z - box[1][2])
        if math.hypot(dx, dz) < width / 2:
            return True
    return False


def meets(box, kept: list[tuple[str, tuple]], way_list: list) -> list[str]:
    hits = sorted({k for k, other in kept if other is not None and overlap(box, other) > 1e-6})
    return hits + [way_name(w) for w in way_list if on_way(box, w)]


def column_path_faults(doc: dict) -> list[str]:
    way_list = ways(doc)
    return [f"{p['key']} stands on {way_name(w)}" for p in doc["placements"] if p["source"].get("part") in P.COLUMNS.values()
            for box in [_local_box(p)] if box is not None for w in way_list if on_way(box, w)]


def _hall_rect(doc: dict, hall: str) -> tuple[float, float, float, float]:
    rects = [r["rect"] for r in doc["rooms"] if r["hall"] == hall]
    return min(r[0] for r in rects), min(r[1] for r in rects), max(r[2] for r in rects), max(r[3] for r in rects)


def colonnade_faults(doc: dict) -> list[str]:
    out = []
    width = doc["inputs"]["column"] * 2
    kept = [(p["key"], _local_box(p)) for p in doc["placements"] if p["role"] in KEPT_ROLES]
    way_list = ways(doc)
    for c in doc["colonnades"]:
        hall, axis = c["hall"], c["axis"]
        x0, z0, x1, z1 = _hall_rect(doc, hall)
        u0, v0, u1, v1 = (x0, z0, x1, z1) if axis == "x" else (z0, x0, z1, x1)
        mine = [p for p in doc["placements"] if p["source"].get("hall") == hall and p["key"] in c["keys"]]

        def uv(p: dict) -> tuple[float, float]:
            b = _local_box(p)
            cx, cz = (b[0][0] + b[1][0]) / 2, (b[0][2] + b[1][2]) / 2
            return (cx, cz) if axis == "x" else (cz, cx)

        columns = [(p, uv(p)) for p in mine if p["source"].get("colonnade") == hall]
        pilasters = [(p, uv(p)) for p in mine if p["part"] == "pilaster"]
        missing = sorted(set(c["keys"]) - {p["key"] for p in mine})
        if missing:
            out.append(f"{hall}: the colonnade lists {', '.join(missing)} but they are not placed")

        def near(points, u: float, v: float) -> bool:
            return any(abs(a - u) <= GRID and abs(b - v) <= GRID for _, (a, b) in points)

        def on_wall(u: float, v: float) -> bool:
            return any(abs(a - u) <= GRID and abs(b - v) <= doc["inputs"]["wall_depth"] + 1.0 for _, (a, b) in pilasters)

        every = sorted(c["stations"] + [d["at"] for d in c["dropped"] if d["kind"] == "station"])
        if any(abs(a - b - c["spacing"]) > GRID for a, b in zip(every[1:], every)):
            out.append(f"{hall}: the stations are not {c['spacing']:g} apart")
        ends_dropped = {(round(d["at"], 3), round(d["wall"], 3)) for d in c["dropped"] if d["kind"] == "end"}
        for u in c["stations"]:
            for v in c["rows"]:
                if not near(columns, u, v):
                    out.append(f"{hall}: no column at station {u:g} of the row at {v:g}")
            for wall in (v0, v1):
                if not on_wall(u, wall):
                    out.append(f"{hall}: no pilaster at {u:g} on the wall at {wall:g} opposite the columns")
        for v in c["rows"]:
            for wall in (u0, u1):
                if (round(v, 3), round(wall, 3)) in ends_dropped:
                    continue
                if not any(abs(b - v) <= GRID and abs(a - wall) <= doc["inputs"]["wall_depth"] + 1.0 for _, (a, b) in pilasters):
                    out.append(f"{hall}: no pilaster ends the row at {v:g} on the wall at {wall:g}")
        for p, (u, v) in columns:
            if not any(abs(u - s) <= GRID for s in c["stations"]) or not any(abs(v - r) <= GRID for r in c["rows"]):
                out.append(f"{p['key']} stands off the colonnade's stations and rows")
            if not (u0 + width / 2 < u < u1 - width / 2 and v0 + width / 2 < v < v1 - width / 2):
                out.append(f"{p['key']} stands outside {hall}")
        for p, _ in columns + pilasters:
            others = [(k, b) for k, b in kept if k != p["key"] and not k.startswith(p["key"] + "/") and k not in c["keys"]]
            out.extend(f"{p['key']} meets {hit}" for hit in meets(_local_box(p), others, way_list))
        out.extend(_drop_faults(doc, c, axis, standing([p for p in doc["placements"] if p["key"] not in c["keys"]]), way_list))
    return out


def _walled(doc: dict, storey: int, point) -> bool:
    for r in doc["runs"]:
        if r["kind"] == "open" or r["storey"] != storey:
            continue
        sx, sz = r["local"]["start"]
        ux, uz = UNIT[r["local"]["yaw"]]
        t = (point[0] - sx) * ux + (point[1] - sz) * uz
        if -GRID <= t <= r["length"] + GRID and math.dist(point, (sx + ux * t, sz + uz * t)) <= GRID:
            return True
    return False


def _drop_faults(doc: dict, c: dict, axis: str, kept: list, way_list: list) -> list[str]:
    out = []
    for d in c["dropped"]:
        found = set()
        for piece in d["pieces"]:
            x, z = piece["point"]
            u, v = (x, z) if axis == "x" else (z, x)
            if abs((u if d["kind"] == "station" else v) - d["at"]) > GRID:
                out.append(f"{c['hall']}: the dropped {piece['piece']} at {d['at']:g} stands elsewhere")
            if piece["box"] is None:
                if _walled(doc, c["storey"], piece["point"]):
                    out.append(f"{c['hall']}: the dropped {piece['piece']} at {d['at']:g} finds no wall where one stands")
                found.add(NO_WALL)
                continue
            found.update(meets(piece["box"], kept, way_list))
        if not d["met"] or not set(d["met"]) <= found:
            out.append(f"{c['hall']}: the {d['kind']} dropped at {d['at']:g} names {', '.join(d['met']) or 'nothing'} "
                       f"but meets {', '.join(sorted(found)) or 'nothing'}")
    return out


BACKING_ROLES = ("exterior", "interior", "solid")


def _cut(pieces: list[tuple[float, float]], a: float, b: float) -> list[tuple[float, float]]:
    out = []
    for lo, hi in pieces:
        out.extend(p for p in ((lo, min(hi, a)), (max(lo, b), hi)) if p[1] - p[0] > 1e-6)
    return out


def _span(run: dict, box, along: bool) -> tuple[float, float]:
    sx, sz = run["local"]["start"]
    yaw = run["local"]["yaw"]
    dx, dz = (math.cos(math.radians(yaw)), -math.sin(math.radians(yaw))) if along else (math.sin(math.radians(yaw)), math.cos(math.radians(yaw)))
    values = [(x - sx) * dx + (z - sz) * dz for x in (box[0][0], box[1][0]) for z in (box[0][2], box[1][2])]
    return min(values), max(values)


def _backed(run: dict, boxes: list, depth: float, y0: float, y1: float) -> list[tuple[float, float]]:
    behind = []
    for b in boxes:
        n0, n1 = _span(run, b, False)
        if n1 <= -depth + GRID or n0 >= -GRID:
            continue
        behind.append((_span(run, b, True), (b[0][1], b[1][1])))
    marks = sorted({0.0, run["length"]} | {t for (t0, t1), _ in behind for t in (t0, t1) if 0.0 < t < run["length"]})
    out = []
    for a, b in zip(marks, marks[1:]):
        heights = sorted(h for (t0, t1), h in behind if t0 <= a + 1e-6 and t1 >= b - 1e-6)
        reach = y0
        for h0, h1 in heights:
            if h0 <= reach + 1e-6:
                reach = max(reach, h1)
        if reach >= y1 - 1e-6:
            if out and abs(out[-1][1] - a) < 1e-6:
                out[-1] = (out[-1][0], b)
            else:
                out.append((a, b))
    return out


def _wall_bays(doc: dict, n: dict) -> tuple[dict, dict]:
    depth = doc["inputs"]["wall_depth"]
    rooms = {r["key"]: r for r in doc["rooms"]}
    boxes = [b for b in (_local_box(p) for p in doc["placements"] if p["role"] in BACKING_ROLES) if b is not None]
    front = [b for k, b in standing(doc["placements"]) if k not in seam_clears(doc)]
    least = n["least_picture"] + 2 * (n["margin"] + n["frame_border"])
    out, backing = {}, {}
    for run in doc["runs"]:
        height = run["top"] - run["base"]
        y0 = run["base"] + height * n["foot_share"]
        y1 = run["base"] + height * max(n["head_share"], n["centre_head_share"])
        backing[run["key"]] = _backed(run, boxes, depth, y0, y1)
        sx, sz = run["local"]["start"]
        nx, nz = round(math.sin(math.radians(run["local"]["yaw"]))), round(math.cos(math.radians(run["local"]["yaw"])))
        walls: dict[tuple[str, int], list] = {}
        for key in run["rooms"]:
            room = rooms.get(key)
            if room is None or room["decorative"] or room["storey"] != run["storey"]:
                continue
            x0, z0, x1, z1 = room["rect"]
            side = 1 if ((x0 + x1) / 2 - sx) * nx + ((z0 + z1) / 2 - sz) * nz > 0 else -1
            ends = _span(run, ([x0, 0, z0], [x1, 0, z1]), True)
            walls.setdefault((room["hall"] or key, room["storey"], side), []).append((max(0.0, ends[0]), min(run["length"], ends[1])))
        for (name, storey, side), spans in sorted(walls.items()):
            face = 0.0 if side > 0 else -depth
            pieces = []
            for a, b in sorted(spans):
                if pieces and a <= pieces[-1][1] + 1e-6:
                    pieces[-1] = (pieces[-1][0], max(pieces[-1][1], b))
                else:
                    pieces.append((a, b))
            gaps = [(a, b) for (_, a), (b, _) in zip([(None, 0.0)] + backing[run["key"]], backing[run["key"]] + [(run["length"], None)])]
            for a, b in gaps:
                pieces = _cut(pieces, a, b)
            slab = sorted((face, face + side * 0.1))
            for b in front:
                if b[1][1] <= y0 + 1e-6 or b[0][1] >= y1 - 1e-6:
                    continue
                n0, n1 = _span(run, b, False)
                if n1 <= slab[0] + 1e-6 or n0 >= slab[1] - 1e-6:
                    continue
                pieces = _cut(pieces, *_span(run, b, True))
            i = 0
            for a, b in pieces:
                if b - a < least - 1e-6:
                    continue
                count = max(1, math.ceil((b - a) / n["most_bay"] - 1e-6))
                for k in range(count):
                    out[f"{run['key']}/{name}/{i}"] = {"run": run, "space": f"{name}@{storey}",
                                                       "side": side, "face": face, "normal": (nx * side, nz * side),
                                                       "t": (a + (b - a) * k / count, a + (b - a) * (k + 1) / count)}
                    i += 1
    return out, backing


def _wall_centres(doc: dict, bays: dict) -> dict[str, str]:
    rooms = {r["key"]: r for r in doc["rooms"]}
    runs = {r["key"]: r for r in doc["runs"]}
    out = {}
    for space in sorted({b["space"] for b in bays.values()}):
        members = {r["key"] for r in doc["rooms"] if f"{r['hall'] or r['key']}@{r['storey']}" == space}
        doors = []
        for d in doc["doors"]:
            run = runs[d["run"]]
            inside = [k for k in run["rooms"] if k in members]
            if not inside:
                continue
            x0, z0, x1, z1 = rooms[inside[0]]["rect"]
            sx, sz = run["local"]["start"]
            yaw = math.radians(run["local"]["yaw"])
            ux, uz, nx, nz = round(math.cos(yaw)), -round(math.sin(yaw)), round(math.sin(yaw)), round(math.cos(yaw))
            sign = 1 if ((x0 + x1) / 2 - sx) * nx + ((z0 + z1) / 2 - sz) * nz > 0 else -1
            mid = (d["clear"][0] + d["clear"][1]) / 2
            doors.append(((run["kind"] != "exterior", -(d["clear"][1] - d["clear"][0]), d["key"]),
                          (sx + ux * mid, sz + uz * mid), (nx * sign, nz * sign)))
        if not doors:
            continue
        _, (ex, ez), (ix, iz) = min(doors)
        found = []
        for key, b in bays.items():
            if b["space"] != space or b["normal"] != (-ix, -iz):
                continue
            run = b["run"]
            sx, sz = run["local"]["start"]
            yaw = math.radians(run["local"]["yaw"])
            mid = (b["t"][0] + b["t"][1]) / 2
            mx, mz = sx + math.cos(yaw) * mid + math.sin(yaw) * b["face"], sz - math.sin(yaw) * mid + math.cos(yaw) * b["face"]
            found.append((-round((mx - ex) * ix + (mz - ez) * iz, 3), round(abs((mx - ex) * iz - (mz - ez) * ix), 3), key))
        if found:
            out[space] = min(found)[2]
    return out


def _fit(b: dict, n: dict, aspect: float, centre: bool) -> tuple[float, float, float]:
    run = b["run"]
    height = run["top"] - run["base"]
    y0 = run["base"] + height * n["foot_share"]
    y1 = run["base"] + height * (n["centre_head_share"] if centre else n["head_share"])
    w = min(b["t"][1] - b["t"][0] - 2 * (n["margin"] + n["frame_border"]), (y1 - y0 - 2 * n["frame_border"]) * aspect)
    return w, w / aspect, (y0 + y1) / 2


def _misfit(b: dict, n: dict, aspect: float, centre: bool) -> float:
    run = b["run"]
    height = run["top"] - run["base"]
    band = height * ((n["centre_head_share"] if centre else n["head_share"]) - n["foot_share"]) - 2 * n["frame_border"]
    across = b["t"][1] - b["t"][0] - 2 * (n["margin"] + n["frame_border"])
    return round(abs(math.log(aspect * band / across)), 6)


def _bay_box(b: dict):
    run = b["run"]
    sx, sz = run["local"]["start"]
    yaw = math.radians(run["local"]["yaw"])
    ends = [(sx + math.cos(yaw) * t + math.sin(yaw) * b["face"], sz - math.sin(yaw) * t + math.cos(yaw) * b["face"]) for t in b["t"]]
    return ([min(e[0] for e in ends), 0.0, min(e[1] for e in ends)], [max(e[0] for e in ends), 0.0, max(e[1] for e in ends)])


def _plan_gap(a, b) -> float:
    dx = max(a[0][0] - b[1][0], b[0][0] - a[1][0], 0.0)
    dz = max(a[0][2] - b[1][2], b[0][2] - a[1][2], 0.0)
    return math.hypot(dx, dz)


def _plan_overlap(a, b) -> bool:
    return min(a[1][0], b[1][0]) - max(a[0][0], b[0][0]) > GRID and min(a[1][2], b[1][2]) - max(a[0][2], b[0][2]) > GRID


def _covers(outer, inner) -> bool:
    return all(outer[0][i] <= inner[0][i] + 1e-6 and inner[1][i] <= outer[1][i] + 1e-6 for i in (0, 2))


def stair_faults(doc: dict) -> list[str]:
    out = []
    boxes = {p["key"]: _local_box(p) for p in doc["placements"]}
    solids = [(p["key"], boxes[p["key"]]) for p in doc["placements"] if p["role"] in SOLID_ROLES
              and p["layer"] not in ("floor", "ceiling") and boxes[p["key"]] is not None]
    rooms = {r["key"]: r for r in doc["rooms"]}
    runs = {r["key"]: r for r in doc["runs"]}
    riser, tread, landing, flight = float(P.RISER), float(P.TREAD), float(P.LANDING), P.FLIGHT
    headroom, breast = float(climb_mod.HEADROOM), float(P.BREAST)
    for s in doc["stairs"]:
        name = s["key"]
        missing = [k for k in s["walk"] + [s["foot"], f"{s['run']}/sole"] if boxes.get(k) is None]
        if missing or not s["walk"]:
            out.append(f"{name} misses {', '.join(missing) or 'every step'}")
            continue
        walk = [(k, boxes[k]) for k in s["walk"]]
        tops = [s["high"]] + [b[1][1] for _, b in walk] + [s["low"]]
        for (k, _), a, c in zip(walk + [(s["foot"], None)], tops, tops[1:]):
            if abs(a - c - riser) > 1e-6:
                out.append(f"{k} lies {a - c:g} under the step above it, not one riser of {riser:g}")
        risers = 0
        for k, b in walk:
            least = min(b[1][0] - b[0][0], b[1][2] - b[0][2])
            need = landing if k in s["landings"] else tread
            if least < need - 1e-6:
                out.append(f"{k} is {least:g} deep, under the {need:g} a {'landing' if need == landing else 'tread'} needs")
            risers += 1
            if k in s["landings"]:
                if risers > flight:
                    out.append(f"{name} climbs {risers} risers to {k}, more than a flight of {flight}")
                risers = 0
        if risers + 1 > flight:
            out.append(f"{name} climbs {risers + 1} risers from its foot, more than a flight of {flight}")
        chain = [(f"{s['run']}/sole", boxes[f"{s['run']}/sole"])] + walk + [(s["foot"], boxes[s["foot"]])]
        for (ka, a), (kb, b) in zip(chain, chain[1:]):
            if _plan_gap(a, b) > 1e-6 or _plan_overlap(a, b):
                out.append(f"{kb} does not join {ka} edge to edge")
        foot, lower = boxes[s["foot"]], rooms[s["lower"]]
        rect = lower["rect"]
        if abs(foot[0][1] - lower["floor"]) > 1e-6 or not _covers(([rect[0], 0, rect[1]], [rect[2], 0, rect[3]]), foot):
            out.append(f"{s['foot']} does not stand on the floor of {s['lower']}")
        if foot[1][1] - foot[0][1] < headroom - 1e-6:
            out.append(f"{s['foot']} leaves {foot[1][1] - foot[0][1]:g} of headroom, under {headroom:g}")
        for k, b in walk:
            clear = boxes.get(s["clears"].get(k, ""))
            if clear is None:
                out.append(f"{k} has no clear above it")
                continue
            if not _covers(clear, b) or abs(clear[0][1] - b[1][1]) > 1e-6 or clear[1][1] - clear[0][1] < headroom - 1e-6:
                out.append(f"{s['clears'][k]} does not keep {headroom:g} clear over all of {k}")
        for k in [s["clears"].get(k, "") for k, _ in walk] + [s["foot"]]:
            if boxes.get(k) is None:
                continue
            out += [f"{other} blocks {k}" for other, b in solids if overlap(boxes[k], b) > 1e-6]
    stairs = {t["run"] for t in doc["terraces"]}
    for r in doc["runs"]:
        floors = [rooms[k]["floor"] for k in r["rooms"] if k in rooms]
        if r["kind"] != "open" or len(floors) < 2 or max(floors) - min(floors) <= float(P.STEPS_DROP) + 1e-6:
            continue
        if r["key"] not in stairs:
            out.append(f"{r['key']} drops {max(floors) - min(floors):g} with no terrace edge")
    for t in doc["terraces"]:
        r = runs[t["run"]]
        rails = [boxes.get(k) for k in t["rails"]]
        if any(b is None for b in rails):
            out.append(f"{t['run']} misses a rail")
            continue
        low_rails = [k for k, b in zip(t["rails"], rails) if b[0][1] > t["high"] + 1e-6 or b[1][1] < t["high"] + breast - 1e-6]
        out += [f"{k} does not stand {breast:g} high on the terrace edge" for k in low_rails]
        open_ = [(r["margins"][0], r["length"] - r["margins"][1])]
        for b in rails:
            open_ = _cut(open_, *_span(r, b, True))
        if t["opening"]:
            open_ = _cut(open_, *t["opening"])
        out += [f"{t['run']} has no rail from {a:g} to {c:g} over a drop of {t['high'] - t['low']:g}" for a, c in open_]
    return out


def mural_faults(doc: dict) -> list[str]:
    from tools.house_lab import murals as M
    n = json.loads(M.LAYOUT_PATH.read_text())["numbers"]
    chosen = M.picture_set(doc["art"])
    if chosen is None:
        return [f"no picture set {doc['art']}"]
    aspects = {p["id"]: p["aspect"] for p in chosen["pictures"]}
    if None in aspects.values():
        return [f"a picture of {doc['art']} has no readable file"]
    bays, backing = _wall_bays(doc, n)
    centres = _wall_centres(doc, bays)
    centre_bays = set(centres.values())
    readable = {k: any(min(_fit(b, n, a, k in centre_bays)[:2]) >= n["least_picture"] - 1e-6 for a in aspects.values())
                for k, b in bays.items()}
    pieces = {p["key"]: p for p in doc["placements"]}
    seams = seam_clears(doc)
    kept = [(p["key"], _local_box(p)) for p in doc["placements"] if p["role"] in KEPT_ROLES and p["key"] not in seams]
    out, hung, frames = [], {}, {}
    for m in doc["murals"]:
        hung.setdefault(m["bay"], []).append(m)
    boxes = {k: _bay_box(b) for k, b in bays.items()}
    used: dict[str, int] = {}
    for m in doc["murals"]:
        used[m["picture"]] = used.get(m["picture"], 0) + 1

    def fitting(key: str) -> list[str]:
        return [p for p, a in aspects.items() if min(_fit(bays[key], n, a, key in centre_bays)[:2]) >= n["least_picture"] - 1e-6]

    def beside(key: str) -> set[str]:
        return {m["picture"] for o, rows in hung.items() if o != key and o in bays and bays[o]["space"] == bays[key]["space"]
                and _plan_gap(boxes[key], boxes[o]) <= n["neighbour_reach"] + 1e-6 for m in rows}

    plain = {p["bay"] for p in doc["plain_bays"]}
    for key in sorted(plain):
        if key not in bays or key in hung:
            out.append(f"bay {key} is recorded plain but is no bay or holds a picture")
    for key in sorted(k for k in bays if readable[k] and k not in hung):
        free = sorted(set(fitting(key)) - beside(key))
        if key not in plain:
            out.append(f"bay {key} holds no picture")
        elif free:
            out.append(f"bay {key} is left plain though {', '.join(free)} could hang there")
    for key, rows in sorted(hung.items()):
        if len(rows) > 1:
            out.append(f"bay {key} holds {len(rows)} pictures")
        elif key in bays and not readable[key]:
            out.append(f"bay {key} is too small for a readable picture but holds {rows[0]['key']}")
    for m in doc["murals"]:
        b = bays.get(m["bay"])
        panel, frame = pieces.get(f"{m['key']}/panel"), pieces.get(f"{m['key']}/frame")
        if b is None:
            out.append(f"{m['key']} hangs in no bay")
            continue
        if panel is None or frame is None:
            out.append(f"{m['key']} has no frame and panel placed")
            continue
        picture = panel["source"].get("picture")
        if m["picture"] != picture or picture not in aspects:
            out.append(f"{m['key']}: {m['picture']} is not in the set {doc['art']} or not the picture shown")
            continue
        box, fbox = _local_box(panel), _local_box(frame)
        frames[m["key"]] = (m, fbox)
        run = b["run"]
        t0, t1 = _span(run, box, True)
        n0, n1 = _span(run, fbox, False)
        w, h = t1 - t0, box[1][1] - box[0][1]
        aspect = aspects[picture]
        if abs(w / h - aspect) > 0.01:
            out.append(f"{m['key']}: {w:.2f} by {h:.2f} is not {picture}'s proportion {aspect:.3f}")
        if min(w, h) < n["least_picture"] - 0.01:
            out.append(f"{m['key']}: {w:.2f} by {h:.2f} is smaller than a readable {n['least_picture']:g}")
        fw, fh, fy = _fit(b, n, aspect, m["bay"] in centre_bays)
        if abs(fw - w) > 0.02 or abs(fh - h) > 0.02 or abs(fy - (box[0][1] + box[1][1]) / 2) > 0.02:
            out.append(f"{m['key']}: {w:.2f} by {h:.2f} where its bay fits {fw:.2f} by {fh:.2f}")
        mine = _misfit(b, n, aspect, m["bay"] in centre_bays)
        better = sorted(p for p in set(fitting(m["bay"])) - beside(m["bay"])
                        if _misfit(b, n, aspects[p], m["bay"] in centre_bays) < mine - 1e-6)
        if better:
            out.append(f"{m['key']}: {picture} hangs where {', '.join(better)} fits the bay's proportion better")
        rarer = sorted(p for p in set(fitting(m["bay"])) - beside(m["bay"])
                       if abs(_misfit(b, n, aspects[p], m["bay"] in centre_bays) - mine) <= 1e-6 and used.get(p, 0) < used[picture] - 1)
        if rarer:
            out.append(f"{m['key']}: {picture} hangs {used[picture]} times where {', '.join(rarer)} fits as well and hangs fewer")
        if m["centrepiece"] != (m["bay"] in centre_bays):
            out.append(f"{m['key']}: the centrepiece hangs in {m['bay'] if m['centrepiece'] else 'another bay'}, "
                       f"not in {centres.get(b['space'], 'no bay')} facing the entrance")
        edge = n["margin"] + n["frame_border"] - 0.01
        if t0 < b["t"][0] + edge or t1 > b["t"][1] - edge:
            out.append(f"{m['key']} reaches past its bay {b['t'][0]:.2f}..{b['t'][1]:.2f}")
        if abs((n0 if b["side"] > 0 else n1) - b["face"]) > 0.01:
            out.append(f"{m['key']} stands off the wall face")
        if not any(a - 1e-6 <= t0 - n["frame_border"] and t1 + n["frame_border"] <= c + 1e-6 for a, c in backing[run["key"]]):
            out.append(f"{m['key']} hangs over an opening of {run['key']}")
        for key, other in kept:
            if other is not None and overlap(fbox, other) > 1e-6:
                out.append(f"{m['key']} hangs over {key}")
    listed = sorted(frames.items())
    for i, (key, (m, box)) in enumerate(listed):
        for other, (o, obox) in listed[i + 1:]:
            if bays[m["bay"]]["space"] == bays[o["bay"]]["space"] and m["picture"] == o["picture"] \
                    and _plan_gap(box, obox) <= n["neighbour_reach"] + 1e-6:
                out.append(f"{m['picture']} hangs twice side by side, in {m['bay']} and {o['bay']}")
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
        if not (faced or post) or P.material(p["part"]) == "glass":
            continue
        b = _local_box(p)
        if b is None:
            continue
        stone = P.material(p["part"]) == "stone"
        if not stone and b[0][1] < line - GRID and b[1][1] > line + GRID:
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
        level = r["floor"]
        floors = [b for b in _floor_tops(doc, r["storey"]) if abs(b[1][1] - level) <= 1e-6]
        floors += [b for b in (_local_box(p) for p in doc["placements"] if p["layer"] == "walls" and p["role"] in SOLID_ROLES)
                   if b is not None and b[0][1] - 1e-6 <= level <= b[1][1] + 1e-6]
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
    for result in plan_mod._fits(lines, fixture).values():
        if result.ok:
            out.extend(coverage_faults(result))
    return out


def level_faults(doc: dict) -> list[str]:
    out = []
    rooms = {r["key"]: r for r in doc["rooms"]}
    riser, headroom = float(P.RISER), float(climb_mod.HEADROOM)
    lift, slope = doc["inputs"]["floor"], doc["inputs"]["slope"]
    for r in doc["runs"]:
        floors = [rooms[k]["floor"] for k in r["rooms"] if k in rooms]
        if floors and abs(r["base"] - min(floors)) > 1e-6:
            out.append(f"{r['key']} stands at {r['base']:g}, not on the lowest floor of its rooms ({min(floors):g})")
    for p in doc["placements"]:
        rule = p["source"].get("rule", "")
        b = _local_box(p)
        if b is None:
            continue
        if p["part"] == "step" and "split level" in rule and abs((h := b[1][1] - b[0][1]) / riser - round(h / riser)) > 1e-6:
            out.append(f"{p['key']} rises {h:g}, not a whole number of {riser:g} risers")
        if rule == "stair clear" and b[1][1] - b[0][1] < headroom - 1e-6:
            out.append(f"{p['key']} leaves {b[1][1] - b[0][1]:g} of headroom over the stair, under {headroom:g}")
    built = {k for run in doc["runs"] if run["kind"] == "exterior" and run["shell"] == "full" for k in run["rooms"]}
    for r in doc["rooms"]:
        if r["storey"] != 0 or r["key"] not in built:
            continue
        ground = max(slope * x for x in (r["rect"][0], r["rect"][2])) - lift
        if r["floor"] < ground - 1e-6:
            out.append(f"{r['key']} is sunk {ground - r['floor']:g} under the ground")
    return out


def _front_pieces(doc: dict, run: dict) -> list[tuple[float, float, float, float, str]]:
    verts = set(run["vertices"])
    out = []
    for p in doc["placements"]:
        s = p["source"]
        if p["storey"] != run["storey"] or p["shape"] != "box" or p["role"] not in ("frame", "exterior", "solid", "walls", "clear"):
            continue
        if s.get("run") != run["key"] and s.get("vertex") not in verts:
            continue
        box = _local_box(p)
        if box is None or _span(run, box, False)[1] < -GRID:
            continue
        t0, t1 = _span(run, box, True)
        if min(t1, run["length"]) - max(t0, 0.0) > -GRID:
            out.append((t0, t1, box[0][1], box[1][1], "clear" if p["role"] == "clear" else p["material"]))
    return out


def front_shares(doc: dict) -> list[tuple[str, float, float]]:
    out = []
    face = doc["inputs"].get("face", {})
    if face.get("pattern") == "boards" or face.get("infill") == "stone":
        return out
    for run in doc["runs"]:
        if run["kind"] != "exterior":
            continue
        pieces = _front_pieces(doc, run)
        length = run["length"]
        frame = sum(max(0.0, min(t1, length) - max(t0, 0.0)) * (y1 - y0) for t0, t1, y0, y1, mat in pieces if mat == "timber")
        plaster = sum(max(0.0, min(t1, length) - max(t0, 0.0)) * (y1 - y0) for t0, t1, y0, y1, mat in pieces if mat in P.INFILL_MATERIALS)
        if plaster > 0:
            out.append((run["key"], frame, plaster))
    return out


def _spans_cover(spans: list[tuple[float, float]], a: float, c: float) -> bool:
    reach = a
    for t0, t1 in sorted(spans):
        if t0 > reach + GRID:
            return False
        reach = max(reach, t1)
    return reach >= c - GRID


def frame_gaps(doc: dict, m) -> list[str]:
    face = doc["inputs"].get("face", {})
    if face.get("pattern") == "boards" or face.get("infill") == "stone":
        return []
    beam = float(m.trim)
    foot_line = doc["inputs"]["stone_to"]
    vertices = {v["key"]: v for v in doc["vertices"]}
    out = []
    for run in doc["runs"]:
        if run["kind"] != "exterior":
            continue
        pieces = _front_pieces(doc, run)
        if not any(mat in P.INFILL_MATERIALS for *_, mat in pieces):
            continue
        foot, top, length = max(run["base"], foot_line), run["top"], run["length"]
        timber = [(t0, t1, y0, y1) for t0, t1, y0, y1, mat in pieces if mat == "timber"]
        for end, sides in zip(run["vertices"], (((0.0, beam), (-beam, 0.0)), ((length - beam, length), (length, length + beam)))):
            v = vertices.get(end)
            if v is None or v["part"] is None or v["face"] is None:
                continue
            if not any(_spans_cover([(y0, y1) for t0, t1, y0, y1 in timber if t0 <= a + GRID and t1 >= c - GRID], foot, top)
                       for a, c in sides):
                out.append(f"{run['key']}: the post at {end} shows no {beam:g} m timber face from {foot:g} to {top:g}")
        bands = []
        for y in sorted({y0 for *_, y0, _ in timber if foot - GRID <= y0 <= top - beam + GRID}):
            spans = [(t0, t1) for t0, t1, y0, y1, mat in pieces if mat in ("timber", "clear") and y0 <= y + GRID and y1 >= y + beam - GRID]
            if _spans_cover(spans, 0.0, length):
                bands.append(y)
        if not bands:
            out.append(f"{run['key']}: storey {run['storey']} shows no {beam:g} m timber rail across its front")
    return out


def front_faults(doc: dict, m) -> list[str]:
    return [f"{key}: frame {frame:.1f} is more than {float(m.frame_share):.2f} of plaster {plaster:.1f}"
            for key, frame, plaster in front_shares(doc) if frame > float(m.frame_share) * plaster + 1e-6] + frame_gaps(doc, m)


def _timber_axes(p: dict) -> tuple[tuple, tuple, tuple]:
    yaw, roll = math.radians(p["local"]["yaw"]), math.radians(p["roll"])
    along = (math.cos(yaw), 0.0, -math.sin(yaw))
    x = tuple(a * math.cos(roll) + u * math.sin(roll) for a, u in zip(along, (0.0, 1.0, 0.0), strict=False))
    y = tuple(u * math.cos(roll) - a * math.sin(roll) for a, u in zip(along, (0.0, 1.0, 0.0), strict=False))
    return x, y, (math.sin(yaw), 0.0, math.cos(yaw))


def timber_faults(doc: dict) -> list[str]:
    held = [(p, _timber_axes(p)) for p in doc["placements"] if p["shape"] == "box" and (p["part"] in framing.TIMBERS or p["material"] == "timber")]
    if not held:
        return []
    origins = np.array([p["local"]["origin"] for p, _ in held], dtype=np.float64)
    axes = np.array([ax for _, ax in held], dtype=np.float64)
    limits = np.array([p["size"] for p, _ in held], dtype=np.float64) * 0.5 + np.array([0.03, 0.03, 0.05])
    half = np.einsum("nk,nkj->nj", limits, np.abs(axes)) + 1e-9
    low = origins - half
    high = origins + half
    out = []
    post_half = framing.POST / 2
    for i, (p, _) in enumerate(held):
        if p["part"] not in framing.TIMBERS:
            continue
        long = 0 if p["size"][0] >= p["size"][1] else 1
        size_l = p["size"][long] * 0.5
        size_c = p["size"][1 - long] * 0.5
        origin_i = origins[i]
        ax_l = axes[i, long]
        ax_c = axes[i, 1 - long]
        for hand in (-1, 1):
            e0 = origin_i + hand * size_l * ax_l
            base = origin_i + hand * (size_l - post_half) * ax_l
            pts = np.stack((e0, base - size_c * ax_c, base + size_c * ax_c))
            near = np.nonzero(((low <= pts.max(axis=0)) & (high >= pts.min(axis=0))).all(axis=1))[0]
            near = near[near != i]
            hit = False
            if near.size:
                diff = pts[:, None, :] - origins[near][None, :, :]
                proj = np.abs(np.einsum("pkj,kmj->pkm", diff, axes[near]))
                hit = bool(np.any(np.all(proj <= limits[near][None, :, :], axis=2)))
            if not hit:
                out.append(f"{p['key']}: its end at ({', '.join(f'{v:.2f}' for v in e0)}) meets no timber")
    return out


def run_all(fixture, headings=(0, 90, 180, 270)) -> dict[str, list[str]]:
    faults: dict[str, list[str]] = {}
    for h in headings:
        doc = plan_mod.build(fixture, h)
        if doc["diagnostics"]:
            faults[f"heading {h} diagnostics"] = [f"{d['code']}: {d['reason']}" for d in doc["diagnostics"]]
            continue
        found_all = [("overlaps", solid_overlaps(doc)), ("clear", clear_faults(doc)), ("loop", loop_faults(doc)),
                     ("vertex", vertex_faults(doc)), ("joint", joint_faults(doc)), ("walls", wall_faults(doc)), ("climb", climb_faults(doc)),
                     ("reach", reach_faults(doc)), ("floor", floor_cover_faults(doc)), ("stone", stone_faults(doc)),
                     ("base", base_closed_faults(doc)), ("column", column_faults(doc)),
                     ("level", level_faults(doc))]
        if P.MEASURES[fixture.family].trim is not None:
            found_all += [("front", front_faults(doc, P.MEASURES[fixture.family])), ("timber", timber_faults(doc))]
        if fixture.roof == plan_mod.BATTLEMENTS:
            found_all.append(("battlement", battlement_faults(doc)))
        if doc["roof"] is not None:
            found_all.append(("roof", roof_faults(doc)))
        found_all.append(("footing", footing_faults(doc)))
        if doc["jetty"]["overhangs"]:
            found_all.append(("jetty", jetty_faults(doc)))
        if doc["rooms"]:
            found_all.append(("far", far_mod.far_faults(far_mod.far_of(fixture, doc))))
        if doc["inputs"]["setting"] == "rock":
            found_all += [("rock", rock_faults(doc)), ("ceiling", ceiling_faults(doc)), ("way", column_path_faults(doc))]
        if doc["colonnades"]:
            found_all.append(("colonnade", colonnade_faults(doc)))
        if doc["stairs"] or doc["terraces"]:
            found_all.append(("stair", stair_faults(doc)))
        if doc["art"]:
            found_all.append(("mural", mural_faults(doc)))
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
    return H.at(tuple(f["plane"]), x, z)


def poly_of(f: dict) -> list:
    return [tuple(p) for p in f["poly"]]


def under(f: dict, x: float, z: float, slack: float = 1e-9) -> bool:
    return H.contains(poly_of(f), x, z, slack)


def roof_under(fields: list[dict], x: float, z: float) -> float | None:
    heights = [field_height(f, x, z) for f in fields if under(f, x, z, 1e-6)]
    return min(heights) if heights else None


def hull_section(p: dict, x: float, z: float) -> tuple[float, float] | None:
    ox, oy, oz = p["local"]["origin"]
    cut = H.section(p["points"], p["faces"], x - ox, z - oz, 1e-6)
    return None if cut is None else (oy + cut[0], oy + cut[1])


SAMPLE_OFFSET = (0.013, 0.007)


def roof_cover_faults(doc: dict, step: float = 1.0) -> list[str]:
    out = []
    roof = doc["roof"]
    fields = roof["fields"]
    rooms = doc["rooms"]
    points = set()
    for r in rooms:
        x0, z0, x1, z1 = r["rect"]
        i = 0
        while x0 + (i + 0.5) * step < x1:
            j = 0
            while z0 + (j + 0.5) * step < z1:
                points.add((round(x0 + (i + 0.5) * step + SAMPLE_OFFSET[0], 3), round(z0 + (j + 0.5) * step + SAMPLE_OFFSET[1], 3)))
                j += 1
            i += 1
    for x, z in sorted(points):
        h = max(r["storey"] + 1 for r in rooms if r["rect"][0] <= x < r["rect"][2] and r["rect"][1] <= z < r["rect"][3])
        over = [f for f in fields if f["height"] == h and under(f, x, z)]
        if len(over) != 1:
            out.append(f"({x}, {z}) at height {h} lies under {len(over)} roof fields")
    eave = doc["inputs"]["stand_ins"]["roof"]["eave"]
    for x0, z0, x1, z1 in doc["holes"]:
        x, z = x0 + eave + 0.01, z0 + eave + 0.01
        while x < x1 - eave:
            z = z0 + eave + 0.01
            while z < z1 - eave:
                if any(under(f, x, z, -1e-9) for f in fields):
                    out.append(f"the hole at ({x:.2f}, {z:.2f}) is roofed")
                z += step
            x += step
    return out


def _extent(p: dict):
    return aabb(dict(p, shape="box", origin=p["local"]["origin"], yaw=p["local"]["yaw"]))


def prism_peak(p: dict) -> tuple[float, float, float]:
    ox, oy, oz = p["local"]["origin"]
    sx, sy, _ = p["size"]
    yaw = math.radians(p["local"]["yaw"])
    off = -sx / 2 + p.get("apex", 0.5) * sx
    return ox + math.cos(yaw) * off, oy + sy / 2, oz - math.sin(yaw) * off


def _top_at(doc: dict, x: float, z: float) -> int:
    return max([r["storey"] + 1 for r in doc["rooms"] if r["rect"][0] < x < r["rect"][2] and r["rect"][1] < z < r["rect"][3]]
               or [0])


def _drawn(doc: dict, parts: tuple[str, ...], x: float, z: float) -> list:
    out = []
    for p in doc["placements"]:
        if p["part"] in parts:
            box = _extent(p)
            if box is not None and box[0][0] - 1e-6 <= x <= box[1][0] + 1e-6 and box[0][2] - 1e-6 <= z <= box[1][2] + 1e-6:
                out.append((p, box))
    return out


def _edge_samples(f: dict, axis: str, along: tuple[float, float], at: float, out_dir: int, step: float = 0.5):
    a, c = along
    n = max(1, int((c - a) / step))
    for i in range(n):
        u = a + (i + 0.5) * (c - a) / n
        if axis == "x":
            yield (u, at - out_dir * 0.01), (u, at + out_dir * 0.01)
        else:
            yield (at - out_dir * 0.01, -u), (at + out_dir * 0.01, -u)


def drawn_gables(doc: dict) -> list[tuple[dict, list[dict]]]:
    walls = [p for p in doc["placements"] if p["part"] == "gable"]
    whole = {p["key"] for p in walls}
    return [(g, [p for p in walls if g["key"] in whole and f"{p['key']}/".startswith(g["key"] + "/")]) for g in doc["roof"]["gables"]]


def roof_form_faults(doc: dict) -> list[str]:
    roof, out = doc["roof"], []
    span = doc["inputs"]["roof_range"]
    covering = P.COVERINGS[roof["covering"]]
    form, axis = roof["form"], roof["axis"]
    ranges = {r["key"]: r for r in roof["ranges"]}
    depth = doc["inputs"]["wall_depth"]
    for f in roof["fields"]:
        rng = ranges[f["range"]]
        deg = math.degrees(math.atan(f["tan"]))
        if (rng["kind"] == "gable" or rng["free"]) and not span[0] - 1e-6 <= deg <= span[1] + 1e-6:
            out.append(f"{f['key']} lies at {deg:.2f} degrees, a {form} roof of {covering.key} at {span[0]:g} to {span[1]:g}")
        if form == "low" and not f["walkable"]:
            out.append(f"{f['key']} at {deg:.2f} degrees is too steep to walk on")
    for g, drawn in drawn_gables(doc):
        if not drawn:
            out.append(f"{g['key']} is listed but not drawn")
            continue
        fields = [f for f in roof["fields"] if f["range"] == g["range"]]
        (ax, az), (bx, bz) = g["outer"]
        nx, nz = g["xz"][0] - ax, g["xz"][1] - az
        dx, dz = bx - ax, bz - az
        length = math.hypot(dx, dz)
        nx, nz = nx - (nx * dx + nz * dz) / length ** 2 * dx, nz - (nx * dx + nz * dz) / length ** 2 * dz
        norm = math.hypot(nx, nz) or 1.0
        for i in range(1, 20):
            x = ax + dx * i / 20 + (nx / norm if g["step"] else 0.0) * 1e-3
            z = az + dz * i / 20 + (nz / norm if g["step"] else 0.0) * 1e-3
            want, cut = roof_under(fields, x, z), max((c for p in drawn if (c := hull_section(p, x, z))), key=lambda c: c[1], default=None)
            if want is None or cut is None or abs(cut[1] - want) > 1e-3:
                out.append(f"{g['key']} stands {'nothing' if cut is None else f'{cut[1]:.3f}'} high at ({x:.2f}, {z:.2f}), "
                           f"not up to the roof's underside {'(none)' if want is None else f'{want:.3f}'}")
                break
    for p in doc["placements"]:
        if p["part"] == "roof_plane" and p["material"] != covering.material:
            out.append(f"{p['key']} is {p['material']}, the roof is {covering.material}")
    for f in roof["fields"]:
        rng = ranges[f["range"]]
        if not rng["free"]:
            continue
        surface = f["ridge_y"] + covering.thick / math.cos(math.atan(f["tan"]))
        high_dir = -1 if f["ridge"] < f["edge_at"] else 1
        for inside, outside in _edge_samples(f, axis, tuple(f["u"]), f["ridge"], high_dir):
            beyond = _top_at(doc, *outside)
            if _top_at(doc, *inside) != f["height"] or beyond > f["height"]:
                continue
            if form == "flat" and beyond < f["height"]:
                continue
            walls = [(p, b) for p, b in _drawn(doc, ("mono_wall",), *inside) if p["shape"] == "box"]
            wedges = [(p, b) for p, b in _drawn(doc, ("mono_wall",), *inside) if p["shape"] == "prism"]
            inner = f["ridge_y"] - depth * f["tan"]
            if len(walls) != 1 or len(wedges) != 1:
                out.append(f"{f['key']}: the high edge at ({inside[0]:.2f}, {inside[1]:.2f}) has {len(walls)} walls and "
                           f"{len(wedges)} wedges, not one each")
                continue
            (_, wb), (wedge, eb) = walls[0], wedges[0]
            px, py, pz = prism_peak(wedge)
            if abs((pz if axis == "x" else px) - f["ridge"]) > 1e-3 or abs(py - f["ridge_y"]) > 1e-3:
                out.append(f"{f['key']}: the wedge peaks at {(pz if axis == 'x' else px):.3f}, {py:.3f}, not over the high "
                           f"edge {f['ridge']:g} at {f['ridge_y']:.3f}")
            near = (wb[0][2], wb[1][2]) if axis == "x" else (wb[0][0], wb[1][0])
            if abs(min(abs(near[0] - f["ridge"]), abs(near[1] - f["ridge"]))) > 1e-6 or abs(near[1] - near[0] - depth) > 1e-6:
                out.append(f"{f['key']}: the high wall stands off the high edge {f['ridge']:g}")
            if abs(wb[0][1] - f["top"]) > 1e-3 or abs(wb[1][1] - inner) > 1e-3:
                out.append(f"{f['key']}: the high wall runs {wb[0][1]:.3f} to {wb[1][1]:.3f}, not the wall top "
                           f"{f['top']:g} to the roof's underside {inner:.3f} at its inner face")
            if abs(eb[0][1] - inner) > 1e-3 or abs(eb[1][1] - f["ridge_y"]) > 1e-3:
                out.append(f"{f['key']}: the wedge runs {eb[0][1]:.3f} to {eb[1][1]:.3f}, not {inner:.3f} to {f['ridge_y']:.3f}")
        if form != "flat":
            continue
        x0, x1, z0, z1 = f["plan"]
        need = surface + float(P.ROOF_PARAPET)
        sides = [((x0, x1), z0, -1, "x"), ((x0, x1), z1, 1, "x"), ((-z1, -z0), x0, -1, "z"), ((-z1, -z0), x1, 1, "z")]
        for along, at, out_dir, line in sides:
            for inside, outside in _edge_samples(f, line, along, at, out_dir):
                if _top_at(doc, *inside) != f["height"] or _top_at(doc, *outside) >= f["height"]:
                    continue
                probe = (inside[0] - (out_dir * depth / 2 if line == "z" else 0), inside[1] - (out_dir * depth / 2 if line == "x" else 0))
                found = _drawn(doc, ("roof_parapet",), *probe)
                if not found:
                    out.append(f"{f['key']}: no parapet at ({inside[0]:.2f}, {inside[1]:.2f}) over the open edge")
                    break
                lo = min(b[0][1] for _, b in found)
                hi = max(b[1][1] for _, b in found)
                if lo > f["top"] + 1e-3 or hi < need - 1e-3:
                    out.append(f"{f['key']}: the parapet at ({inside[0]:.2f}, {inside[1]:.2f}) runs {lo:.3f} to {hi:.3f}, "
                               f"not from the wall top {f['top']:g} to {need:.3f}")
                    break
        for cx, cz in ((x0, z0), (x0, z1), (x1, z0), (x1, z1)):
            if not any(r["rect"][0] - 1e-6 <= cx <= r["rect"][2] + 1e-6 and r["rect"][1] - 1e-6 <= cz <= r["rect"][3] + 1e-6
                       for r in doc["rooms"]):
                out.append(f"{f['key']} reaches past the walls at ({cx:.2f}, {cz:.2f}): a flat roof has no eave")
    return out


def roof_faults(doc: dict) -> list[str]:
    return (roof_cover_faults(doc) + seam_faults(doc) + valley_faults(doc) + seat_faults(doc) + clash_faults(doc)
            + roof_form_faults(doc) + ridge_faults(doc) + gable_step_faults(doc) + roof_end_faults(doc))


def roof_end_faults(doc: dict) -> list[str]:
    roof, out = doc["roof"], []
    frame = Frame(roof["axis"])
    rects = [r["rect"] for r in doc["rooms"]]
    plot = ([min(r[0] for r in rects), max(r[2] for r in rects)] if frame.axis == "x"
            else [-max(r[3] for r in rects), -min(r[1] for r in rects)])
    abut = doc["roof_ends"]["abut"]
    for r in roof["ranges"]:
        for idx, end in enumerate(r["cover_ends"]):
            at = r["u"][idx]
            gables = [g for g in roof["gables"] if g["range"] == r["key"] and abs(g["at"] - at) < 1e-9]
            hips = [f for f in roof["fields"] if f["range"] == r["key"] and f["axis"] != roof["axis"]
                    and (min(frame.uv(x, z)[0] for x, z in f["poly"]) < at - 1e-6 if idx == 0
                         else max(frame.uv(x, z)[0] for x, z in f["poly"]) > at + 1e-6)]
            if end == "gable":
                if hips:
                    out.append(f"{r['key']} end {idx} is a gable but carries a hip field")
                continue
            if frame.name(("u", idx)) in abut and abs(at - plot[idx]) < 1e-9:
                out.append(f"{r['key']} end {idx} is {end} on the flush {frame.name(('u', idx))} side")
            if not hips:
                out.append(f"{r['key']} end {idx} is {end} but has no hip field")
            if end == "hip" and gables:
                out.append(f"{r['key']} end {idx} is a hip but stands a gable")
            if end == "half" and not gables:
                out.append(f"{r['key']} end {idx} is half-hipped but has no gable under its hip")
    return out


def gable_step_faults(doc: dict) -> list[str]:
    roof, jetty, out = doc["roof"], doc["jetty"], []
    word = jetty.get("gable", "")
    frame = Frame(roof["axis"])
    rects = [r["rect"] for r in doc["rooms"]]
    plot = ([min(r[0] for r in rects), max(r[2] for r in rects)] if frame.axis == "x"
            else [-max(r[3] for r in rects), -min(r[1] for r in rects)])
    size = (float(P.jetty_size(P.MEASURES[doc["inputs"]["family"]], word))
            if word in P.JETTY_WORDS and any(w != "none" for w in jetty["words"]) else 0.0)
    verge = doc["inputs"]["stand_ins"]["roof"]["verge"]
    ranges = {r["key"]: r for r in roof["ranges"]}
    placed = {p["key"]: p for p in doc["placements"]}
    steps = {s["key"]: s for s in roof.get("steps", [])}
    soffits = [_extent(p) for p in doc["placements"] if p["part"] == "soffit"]
    for g in roof["gables"]:
        rng = ranges[g["range"]]
        idx = 0 if abs(g["at"] - rng["u"][0]) < 1e-9 else 1
        side = frame.name(("u", idx))
        on_plot = abs(g["at"] - plot[idx]) < 1e-9 and rng["kind"] == "gable" and rng["ends"][idx] == "free"
        want = size if on_plot and side in jetty["reach"] else 0.0
        out_dir = {"north": -1, "west": -1, "south": 1, "east": 1}[side]
        line = g["at"] if frame.axis == "x" else -g["at"]
        axis = 0 if side in ("west", "east") else 2
        drawn = placed.get(g["key"])
        if drawn is not None:
            lo, hi = _extent(drawn)
            face = hi[axis] if out_dir > 0 else lo[axis]
            if abs(face - (line + out_dir * want)) > 1e-6:
                out.append(f"{g['key']}: the gable's {side} face stands at {face:.3f}, not {line + out_dir * want:.3f} "
                           f"for a gable step of {want:g}")
        fields = [f for f in roof["fields"] if f["range"] == g["range"]]
        if fields and want:
            ends = [f["plan"][1 if out_dir > 0 else 0] if axis == 0 else f["plan"][3 if out_dir > 0 else 2] for f in fields]
            reach = max(ends) if out_dir > 0 else min(ends)
            if abs(reach - (line + out_dir * (want + verge))) > 1e-6:
                out.append(f"{g['key']}: the verge reaches {reach:.3f}, not {line + out_dir * (want + verge):.3f} past a "
                           f"gable step of {want:g}")
        step = steps.get(g["key"])
        if want and (step is None or step["side"] != side or abs(step["depth"] - want) > 1e-9):
            out.append(f"{g['key']}: steps out {want:g} on {side} but lists no such step for its joists")
        if not want and step is not None:
            out.append(f"{g['key']} steps out on {step['side']}, which is no reach side of a jettied gable end")
        if want and step is not None:
            out.extend(_soffit_gaps(g["key"], step, out_dir, axis, soffits))
    return out


def _soffit_gaps(key: str, step: dict, out_dir: int, axis: int, soffits: list) -> list[str]:
    a, c = step["span"]
    for i in range(1, 10):
        for j in range(1, 10):
            across = step["line"] + out_dir * step["depth"] * i / 10
            along = a + (c - a) * j / 10
            x, z = (across, along) if axis == 0 else (along, across)
            if not any(lo[0] <= x <= hi[0] and lo[2] <= z <= hi[2] and abs(hi[1] - step["top"]) < 1e-6
                       for lo, hi in soffits):
                return [f"{key}: the underside of the gable step is open at ({x:.2f}, {z:.2f}), no soffit closes it"]
    return []


def ridge_faults(doc: dict) -> list[str]:
    words, street = doc["ridge"]["words"], doc["ridge"]["street"]
    if not words or not street:
        return []
    ends = Frame(doc["roof"]["axis"]).side(street)[0] == "u"
    if ends != (words == "across"):
        return [f"the ridge should run {words} the {street} street, but the street side is a roof {'end' if ends else 'eave'}"]
    return []


def seam_faults(doc: dict) -> list[str]:
    out = []
    roof = doc["roof"]
    lines = set()
    for r in doc["rooms"]:
        x0, z0, x1, z1 = r["rect"]
        lines |= {x0, x1} if roof["axis"] == "x" else {-z0, -z1}
    for f in roof["fields"]:
        rng = next(r for r in roof["ranges"] if r["key"] == f["range"])
        if f["axis"] != roof["axis"]:
            continue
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
        if abs(field_height(f, x, z) - f["seat"]) > JOINT_TOLERANCE:
            out.append(f"{f['key']}: underside {field_height(f, x, z):.4f} at the wall line, its seat {f['seat']}")
        p = next((p for p in doc["placements"] if p["key"] == f["key"]), None)
        if p is None:
            out.append(f"{f['key']} is listed but not drawn")
            continue
        inner = edge + math.copysign(0.02, f["ridge"] - edge)
        x, z = (mid_u, inner) if f["axis"] == "x" else (inner, -mid_u)
        cut = hull_section(p, x, z)
        if cut is None or abs(cut[0] - field_height(f, x, z)) > 0.01:
            out.append(f"{f['key']}: drawn underside {'(none)' if cut is None else f'{cut[0]:.4f}'} differs from the field "
                       f"{field_height(f, x, z):.4f}")
    for g, drawn in drawn_gables(doc):
        if not drawn:
            out.append(f"{g['key']} is listed but not drawn")
            continue
        base = min(p["local"]["origin"][1] - p["size"][1] / 2 for p in drawn)
        if abs(base - g["base"]) > JOINT_TOLERANCE:
            out.append(f"{g['key']}: gable base {base} is not the wall top {g['base']}")
    return out


def clash_faults(doc: dict, step: float = 1.0) -> list[str]:
    out = []
    fields = doc["roof"]["fields"]
    thick = doc["inputs"]["stand_ins"]["roof"]["thick"]
    for i, a in enumerate(fields):
        for b in fields[i + 1:]:
            shared = H.intersect(poly_of(a), poly_of(b))
            if not shared or abs(H.area(shared)) <= 1e-6:
                continue
            if a["height"] == b["height"]:
                out.append(f"{a['key']} and {b['key']} overlap in plan")
                continue
            hi, lo = (a, b) if a["height"] > b["height"] else (b, a)
            cx, cz = sum(p[0] for p in shared) / len(shared), sum(p[1] for p in shared) / len(shared)
            for px, pz in shared + [(cx, cz)]:
                for x, z in ((px + (cx - px) * 0.01, pz + (cz - pz) * 0.01),):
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
            while y < run["base"]:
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
    course = float(P.COURSE)
    for p in doc["placements"]:
        if p["part"] != "footing":
            continue
        lo, hi = _local_box(p)
        ground = min(slope * lo[0], slope * hi[0])
        bottom = lo[1] + floor
        if bottom > ground + 1e-6:
            out.append(f"{p['key']}: bottom {bottom:.3f} floats over ground {ground:.3f}")
        steps = (hi[1] - lo[1]) / course
        if abs(steps - round(steps)) > GRID / course:
            out.append(f"{p['key']}: {hi[1] - lo[1]:.3f} high, not a whole number of courses")
    return out
