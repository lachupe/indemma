"""A gem's curtain walls from a wall kit (the user, 2026-11-24: "can we make sure this is reusable for other places? like fornost").

A big place built from parts names its kit on its hand row, and this lays the walls round its footprint, so a castle is not dozens of
hand-placed wall pieces and the next castle reuses the same rule:

    "curtain": {"kit": "grey-castle",        # WALL_KITS below
                "height": 9,                  # metres the wall stands (the kit's wall piece scaled to it)
                "towers": ["nw"],             # corners that get the kit's tower (ne, nw, se, sw)
                "tower_height": 19.5,         # metres (default: the kit's own tower height times the wall's scale)
                "gate": true,                 # stand the kit's gate piece in each door of the model (else only a gap)
                "gate_scale": 1.15,           # the gate piece's scale (default 1)
                "open": [["west", -47, 0]],   # stretches [side, from, to] (metres along the side, east or north from its middle) a
                                              # building closes, where no wall stands
                "stairs": [["west", 20]],     # the kit's stair wall in a side's run, at that many metres along it (its steps inward)
                "broken": 0.3,                # the share of wall pieces drawn from the kit's ruined runs (a ruin), chosen by the row's id
                "bare": ["ne", "nw"]}         # corners with no tower and no corner piece: a building part stands there (the Old Castle's
                                              # gate wall across its whole front, its citadel tower in a back corner); the runs reach them

The gem's own frame: east, north units from its middle at turn 0, its front north (as gem_layout.py). A side runs along the footprint's
edge, the wall's middle a half thickness in from it. Each door of the model (its piece's gem `doors`, a bearing and an `at`) leaves a gap
in its side as wide as the gate piece (or the door and a module's margin), with the gate piece in it, its front flush with the wall's
face. A tower stands in from its corner by its own radius, and the two runs beside it stop at it. A corner with no tower takes the kit's
corner piece, else the north and south runs reach past it to close it. A run is cut into the fewest pieces that cover it, the first and last flush with
its ends and the rest spaced evenly between (a piece overlaps the next a little; the pieces' ends are flat, so copies join). Every part is a hand part with `at` (gem_layout.wanted()
keeps it as written); the game stands them as any part (GemStand). A row with no piece (a place made only of parts, Fornost) is walled
round its own `size`, a gate at each exit of its table (pieceless_gem()).
"""
from __future__ import annotations

import math
import zlib

from bake.inputs.curtain_spec import CORNERS, SIDES, WALL_KITS, fault, number

# `buildings` (the user, 2026-11-24: "keep the pieces of the old castle, fornost etc and keep them as kits for future ruins"): the parts
# made for one place in the kit's stone, for the next ruin in it to stand as hand `parts`; nothing lays them on its own.

SIDE_BEARING = {"N": 90.0, "E": 0.0, "S": 270.0, "W": 180.0}               # an exit table side in the world (socket_fit.BEARING)


def pieceless_gem(row):
    """The gem block a row with no piece (a composed place: its `size`, its parts) is walled round: {size, doors}, a door at each exit of
    its table, its world side turned back into the gem's frame by the row's number `turn` ({} without a size or with `turn: auto`, which a
    row with no doors cannot solve: socket_bed.solve_turn())."""
    size, turn = row.get("size"), row.get("turn", 0)
    if not (isinstance(size, list) and len(size) == 2 and all(number(v) for v in size)) or not number(turn):
        return {}
    doors = [dict({"bearing": (SIDE_BEARING[e["side"]] - float(turn)) % 360.0, "at": float(e.get("at", 0.0))},
                  **({"leaf": e["leaf"]} if e.get("leaf") else {}))
             for e in row.get("exits") or () if e.get("side") in SIDE_BEARING]
    return {"size": list(size), "doors": doors}
TURN = {"north": 0.0, "west": 90.0, "south": 180.0, "east": 270.0}         # a part's front (north at turn 0) outward, counter clockwise
DOOR_SIDE = {90.0: "north", 0.0: "east", 270.0: "south", 180.0: "west"}    # a door's bearing in the gem's frame (socket_fit.BEARING)
GATE_MARGIN = 1.0       # metres of gap each side of a door with no gate piece
TOWER_IN = 0.6          # a tower's centre stands this many of its radii in from each edge of its corner


def parts(row, gem, records):
    """The curtain's parts [{piece, at, turn, scale}] for hand row `row` (its `curtain`; [] without one or with a fault) round the footprint
    of its model's gem block `gem` ({size, doors}), the pieces' sizes from `records` (imported_pieces.json)."""
    spec = row.get("curtain")
    if spec and not gem and not row.get("piece"):
        gem = pieceless_gem(row)
    if not spec or fault(spec) or not gem or not gem.get("size"):
        return []
    if spec.get("ring"):
        return ring_parts(row, spec, records)
    kit = WALL_KITS[spec["kit"]]
    wall = records.get(kit["wall"])
    if not wall:
        return []
    hx, hy = float(gem["size"][0]) / 2.0, float(gem["size"][1]) / 2.0
    k = float(spec.get("height", wall["height"])) / float(wall["height"])
    _length, thick = float(wall["width"]) * k, float(wall.get("depth", 1.0)) * k
    out = []
    # the towers, and how far each side's run keeps off its corners
    keep = {(side, end): 0.0 for side in SIDES for end in (-1, 1)}
    tower = records.get(kit["tower"]) if kit.get("tower") else None
    for name in spec.get("towers", []):
        if tower is None:
            break
        tk = float(spec.get("tower_height", float(tower["height"]) * k)) / float(tower["height"])
        r = max(float(tower["width"]), float(tower.get("depth", tower["width"]))) * tk / 2.0
        sx, sy = CORNERS[name]
        x, y = sx * (hx - TOWER_IN * r), sy * (hy - TOWER_IN * r)
        out.append(_part(kit["tower"], x, y, _facing(x, y), tk))
        for side in ("north", "south"):
            if (side == "north") == (sy > 0):
                keep[(side, sx)] = (hx - abs(x)) + r * 0.7
        for side in ("east", "west"):
            if (side == "east") == (sx > 0):
                keep[(side, sy)] = (hy - abs(y)) + r * 0.7
    corner = records.get(kit["corner"]) if kit.get("corner") else None
    for name, (sx, sy) in sorted(CORNERS.items()):
        if name in spec.get("towers", []):
            continue
        if corner is not None and name not in spec.get("bare", []):
            arm = float(corner["width"]) * k
            # the piece turned so that its elbow (at `corner_elbow`, its bearing at turn 0, counter clockwise from east) is the footprint's
            # corner and its arms run along the two sides (a turn of _facing() stood every L inward or across: Fornost, 2026-11-24)
            turn = (math.degrees(math.atan2(sy, sx)) - float(kit.get("corner_elbow", 225.0))) % 360.0
            out.append(_part(kit["corner"], sx * (hx - arm / 2.0), sy * (hy - arm / 2.0), turn, k))
            keep[("north" if sy > 0 else "south", sx)] = arm
            keep[("east" if sx > 0 else "west", sy)] = arm
        else:
            keep[("east" if sx > 0 else "west", sy)] = thick         # the north and south runs reach the corner and close it
    # the doors: a gap in their side, the gate piece in it
    gaps = {side: [] for side in SIDES}
    gate = records.get(kit["gate"]) if spec.get("gate", True) and kit.get("gate") else None
    gk = float(spec.get("gate_scale", 1.0))
    for d in gem.get("doors") or ():
        bearing = float(d["bearing"]) % 360.0 if isinstance(d, dict) else float(d) % 360.0
        side = DOOR_SIDE.get(round(bearing / 90.0) * 90.0 % 360.0)
        at = float(d.get("at", 0.0)) if isinstance(d, dict) else 0.0
        if side is None:
            continue
        if gate is not None:
            width, depth = float(gate["width"]) * gk, float(gate.get("depth", gate["width"])) * gk
            edge = hy if side in ("north", "south") else hx
            sign = 1 if side in ("north", "east") else -1
            inward = edge - depth / 2.0
            x, y = (at, sign * inward) if side in ("north", "south") else (sign * inward, at)
            out.append(_part(kit["gate"], x, y, TURN[side], gk))
            leaf = records.get(kit["leaf"]) if kit.get("leaf") and isinstance(d, dict) and d.get("leaf") == "double" else None
            if leaf is not None:
                lk = gk * float(kit.get("leaf_scale", 1.0))
                half = float(leaf["width"]) * lk / 2.0
                for s in (-1, 1):
                    # the two halves side by side in the gateway's middle depth, each hinge in its jamb: a part has no mirror, so the
                    # west half (on a north wall: the right one, seen from in front) is the same half turned about, its back outward
                    lx, ly = (x + s * half, y) if side in ("north", "south") else (x, y + s * half)
                    out.append(_part(kit["leaf"], lx, ly, (TURN[side] + (180.0 if s < 0 else 0.0)) % 360.0, lk))
        else:
            width = float(d.get("width", 2.0)) + 2 * GATE_MARGIN if isinstance(d, dict) else 2.0 + 2 * GATE_MARGIN
        gaps[side].append((at - width / 2.0, at + width / 2.0))
    for side, lo, hi in spec.get("open", []):
        gaps[side].append((float(lo), float(hi)))
    stair = records.get(kit["stair"]) if kit.get("stair") else None
    for side, at in spec.get("stairs", []) if stair is not None else ():
        sk = float(spec.get("height", wall["height"])) / float(stair["height"])
        width, depth = float(stair["width"]) * sk, float(stair.get("depth", 1.0)) * sk
        sign = 1 if side in ("north", "east") else -1
        edge = hy if side in ("north", "south") else hx
        x, y = (float(at), sign * (edge - depth / 2.0)) if side in ("north", "south") else (sign * (edge - depth / 2.0), float(at))
        out.append(_part(kit["stair"], x, y, (TURN[side] + 180.0) % 360.0, sk))     # its steps (its front) face inward
        gaps[side].append((float(at) - width / 2.0, float(at) + width / 2.0))
    for side in SIDES:
        half = hx if side in ("north", "south") else hy
        a, b = -half + keep[(side, -1)], half - keep[(side, 1)]
        line = hy if side in ("north", "south") else hx
        for lo, hi in _free(a, b, gaps[side]):
            out.extend(_run(row, spec, records, side, side, line, lo, hi))
    return out


def wall_size(spec, records):
    wall = records[WALL_KITS[spec["kit"]]["wall"]]
    k = float(spec.get("height", wall["height"])) / float(wall["height"])
    return k, float(wall["width"]) * k, float(wall.get("depth", 1.0)) * k


def _run(row, spec, records, side, name, line, lo, hi, sound=(), flush=""):
    """The wall pieces of one free stretch `lo`..`hi` of a side whose outer face stands `line` out."""
    kit = WALL_KITS[spec["kit"]]
    k, length, thick = wall_size(spec, records)
    ruined = [p for p in kit.get("ruined", []) if records.get(p)]
    broken = float(spec.get("broken", 0.0))
    n = max(1, int(math.ceil((hi - lo) / length - 1e-6)))
    out = []
    for i in range(n):
        along = lo + length / 2.0 + i * (hi - lo - length) / (n - 1) if n > 1 else {
            "": (lo + hi) / 2.0, "lo": lo + length / 2.0, "hi": hi - length / 2.0}[flush]
        piece, scale = kit["wall"], k
        if i not in {j % n for j in sound} and ruined and broken > 0 and _share(row.get("id", ""), name, i) < broken:
            piece = ruined[zlib.crc32(("%s|%s|%d|r" % (row.get("id", ""), name, i)).encode()) % len(ruined)]
            scale = length / float(records[piece]["width"])
        across = (1 if side in ("north", "east") else -1) * (line - thick / 2.0)
        x, y = (along, across) if side in ("north", "south") else (across, along)
        out.append(_part(piece, x, y, TURN[side], scale))
    return out


JAMB = 1.0
TOWER_LAP = 0.3


def ring_edges(outline):
    """[(side, line, lo, hi, start, end)] of a clockwise outline: the way each edge faces, how far out its line stands on that axis, its
    stretch along it, and at its `lo` and `hi` ends whether the corner turns outward ("convex") or inward ("concave")."""
    n = len(outline)
    steps = [(outline[(i + 1) % n][0] - outline[i][0], outline[(i + 1) % n][1] - outline[i][1]) for i in range(n)]
    out = []
    for i, (dx, dy) in enumerate(steps):
        side = ("north" if dx > 0 else "south") if dx else ("west" if dy > 0 else "east")
        a, b = outline[i], outline[(i + 1) % n]
        axis = 0 if dx else 1
        line = a[1 - axis] * (1 if side in ("north", "east") else -1)
        ends = [("convex" if p[0] * q[1] - p[1] * q[0] < 0 else "concave") for p, q in ((steps[i - 1], steps[i]), (steps[i], steps[(i + 1) % n]))]
        if a[axis] > b[axis]:
            a, b, ends = b, a, ends[::-1]
        out.append((side, float(line), float(a[axis]), float(b[axis]), *ends))
    return out


def ring_opening(opening, path, edges, thick):
    """The index of the ring's edge a waterway's opening is cut in (its line within a wall's thickness of the opening), else None."""
    at = path[opening["vertex"]]
    axis = 0 if opening["side"] in ("north", "south") else 1
    sign = 1 if opening["side"] in ("north", "east") else -1
    return next((i for i, (side, line, lo, hi, _a, _b) in enumerate(edges)
                 if side == opening["side"] and lo <= at[axis] <= hi and -FACE_NEAR <= line - sign * at[1 - axis] <= thick + FACE_NEAR), None)


FACE_NEAR = 0.05


def ring_openings(row, records):
    """A walled ring's waterway openings with what each is built as: `wall` {at (the wall's middle), half (the clear half width, the
    channel's own), frame (half the masonry's width), depth, top (over the bed)}."""
    spec, way = row.get("curtain") or {}, row.get("waterway")
    if not way or not spec.get("ring"):
        return (way or {}).get("openings", [])
    k, _length, thick = wall_size(spec, records)
    edges = ring_edges(spec["ring"]["outline"])
    out = []
    for opening in way["openings"]:
        edge = ring_opening(opening, way["path"], edges, thick)
        if edge is None:
            raise ValueError("%s: a waterway opening stands in no wall of the ring" % row.get("id"))
        at = way["path"][opening["vertex"]]
        side, line = edges[edge][:2]
        across = (1 if side in ("north", "east") else -1) * (line - thick / 2.0)
        middle = [at[0], across] if side in ("north", "south") else [across, at[1]]
        half = way["width"] / 2.0
        out.append(dict(opening, wall={"at": [round(v, 3) for v in middle], "half": half, "frame": half + JAMB, "depth": round(thick, 3),
                                       "top": round(k * float(records[WALL_KITS[spec["kit"]]["wall"]]["height"]), 3)}))
    return out


def ring_parts(row, spec, records):
    """The walls of one closed ring: a run along each edge of its outline, cut where a gatehouse's body (its piece's `wall_width`), a
    waterway's opening, a tower or a building of the ring (`closed`) stands."""
    kit, ring = WALL_KITS[spec["kit"]], spec["ring"]
    k, length, thick = wall_size(spec, records)
    edges = ring_edges(ring["outline"])
    cuts = [[] for _ in edges]
    out = []

    def cut_by(box, lap=0.0):
        for i, (side, line, _lo, _hi, _a, _b) in enumerate(edges):
            axis = 0 if side in ("north", "south") else 1
            sign = 1 if side in ("north", "east") else -1
            band = sorted((sign * line, sign * (line - thick)))
            if min(band[1], box[1 - axis][1]) - max(band[0], box[1 - axis][0]) > 0.0:
                cuts[i].append((box[axis][0] + lap, box[axis][1] - lap, "tower" if lap else "cut"))

    tower = records[kit["tower"]]
    tk = float(spec.get("tower_height", float(tower["height"]) * k)) / float(tower["height"])
    wide, deep = float(tower["width"]) * tk / 2.0, float(tower["depth"]) * tk / 2.0
    corners = ring["outline"]
    for corner, facing in ring.get("towers", []):
        x, y = corners[int(corner)]
        inset = TOWER_IN * max(wide, deep)
        near = [e for e in edges if x in _span_x(e) and y in _span_y(e)]
        x -= inset * next((1 if e[0] == "east" else -1) for e in near if e[0] in ("east", "west"))
        y -= inset * next((1 if e[0] == "north" else -1) for e in near if e[0] in ("north", "south"))
        hx, hy = (wide, deep) if facing in ("north", "south") else (deep, wide)
        out.append(_part(kit["tower"], x, y, TURN[facing], tk))
        cut_by(((x - hx, x + hx), (y - hy, y + hy)), TOWER_LAP)
    for box in ring.get("closed", []):
        cut_by(((box[0], box[2]), (box[1], box[3])))
    for part in row.get("parts", []):
        body = (records.get(part["piece"]) or {}).get("wall_width")
        if body:
            half = float(body) * float(part.get("scale", 1.0)) / 2.0
            side = next(s for s, turn in TURN.items() if turn == float(part.get("turn", 0)) % 360.0)
            axis = 0 if side in ("north", "south") else 1
            for i, edge in enumerate(edges):
                if edge[0] == side and edge[2] <= part["at"][axis] <= edge[3]:
                    cuts[i].append((part["at"][axis] - half, part["at"][axis] + half, "cut"))
    for opening in ring_openings(row, records) if row.get("waterway") else ():
        axis = 0 if opening["side"] in ("north", "south") else 1
        at, frame = opening["wall"]["at"][axis], opening["wall"]["frame"]
        cuts[ring_opening(opening, row["waterway"]["path"], edges, thick)].append((at - frame, at + frame, "cut"))
    for i, (side, line, lo, hi, start, end) in enumerate(edges):
        lies = side in ("north", "south")
        lo += {"convex": 0.0 if lies else thick, "concave": -thick if lies else 0.0}[start]
        hi -= {"convex": 0.0 if lies else thick, "concave": -thick if lies else 0.0}[end]
        for a, b in _free(lo, hi, [c[:2] for c in cuts[i]]):
            if b - a < thick / 2.0:
                continue
            sound = (0, -1)
            hard = [name for name, at in (("lo", a), ("hi", b)) if any(at in c[:2] and c[2] == "cut" for c in cuts[i])]
            if b - a < length - 1e-6 and len(hard) == 2:
                raise ValueError("%s: the ring's %s wall has %.2f between two openings, less than a wall piece" % (row.get("id"), side, b - a))
            out.extend(_run(row, spec, records, side, "%s%d" % (side, i), line, a, b, sound, hard[0] if hard else ""))
    if row.get("waterway"):
        for part in out:
            part["quay"] = True
    return out


def _span_x(edge):
    side, line, lo, hi = edge[:4]
    return (lo, hi) if side in ("north", "south") else (line if side == "east" else -line,)


def _span_y(edge):
    side, line, lo, hi = edge[:4]
    return (lo, hi) if side in ("east", "west") else (line if side == "north" else -line,)


def _free(a, b, gaps):
    """The stretches of [a, b] outside every gap."""
    out, at = [], a
    for lo, hi in sorted(gaps):
        if hi <= at or lo >= b:
            continue
        if lo > at:
            out.append((at, lo))
        at = max(at, hi)
    if at < b:
        out.append((at, b))
    return [(lo, hi) for lo, hi in out if hi - lo > 0.25]


def _share(ident, side, i):
    return (zlib.crc32(("%s|%s|%d" % (ident, side, i)).encode()) % 1000) / 1000.0


def _facing(x, y):
    """The turn that faces a part's front (north at turn 0) out from the middle, in 90-degree steps."""
    if abs(x) >= abs(y):
        return TURN["east"] if x > 0 else TURN["west"]
    return TURN["north"] if y > 0 else TURN["south"]


def _part(piece, x, y, turn, scale):
    return {"piece": piece, "at": [round(x, 3), round(y, 3)], "turn": float(turn), "scale": round(scale, 4)}
