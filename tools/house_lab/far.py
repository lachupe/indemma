from __future__ import annotations

import math
from itertools import pairwise

from tools.house_lab import hull as H
from tools.house_lab import parts as P
from tools.house_lab import plan
from tools.house_lab.roof import Frame

FAR_ROLE = "exterior"
FAR_ROOF_TOLERANCE = 0.001


def _range_rect(frame: Frame, r: dict) -> tuple[float, float, float, float]:
    (u0, u1), (v0, v1) = r["u"], r["v"]
    xa, za = frame.xz(u0, v0)
    xb, zb = frame.xz(u1, v1)
    return min(xa, xb), min(za, zb), max(xa, xb), max(za, zb)


def _walls(b: plan.Builder, key: str, rect, top: float) -> None:
    x0, z0, x1, z1 = rect
    stone = min(float(b.fixture.stone_to), top)
    bands = [(0.0, stone, "stone"), (stone, top, None)]
    for i, (lo, hi, material) in enumerate(bands):
        if hi - lo <= 1e-9:
            continue
        b.add(f"far/{key}/walls-{i}", "far_walls", "box", FAR_ROLE, "far", {"rule": "one block per roof range"},
              ((x0 + x1) / 2, (lo + hi) / 2, (z0 + z1) / 2), (x1 - x0, hi - lo, z1 - z0), material=material)


def top_plane(roof: dict, f: dict) -> tuple[float, float, float]:
    k, gx, gz = f["plane"]
    return (k + _thick(roof) * math.sqrt(1 + gx * gx + gz * gz), gx, gz)


def gable_cuts(roof: dict, r: dict) -> list[tuple[float, float, float]]:
    (u0, u1), along = r["u"], roof["axis"] == "x"
    cuts = [(-1.0, 0.0, u0) if along else (0.0, 1.0, u0), (1.0, 0.0, -u1) if along else (0.0, -1.0, -u1)]
    return [c for c, end in zip(cuts, r["cover_ends"]) if end != "hip"]


def field_poly(roof: dict, f: dict) -> list:
    r = next(r for r in roof["ranges"] if r["key"] == f["range"])
    poly = [tuple(p) for p in f["poly"]]
    for a, b, c in gable_cuts(roof, r):
        poly = H.clip(poly, a, b, c)
    return poly


def range_floor(roof: dict, key: str) -> float:
    fields = [f for f in roof["fields"] if f["range"] == key]
    return min(min([f["top"]] + [H.at(top_plane(roof, f), x, z) for x, z in field_poly(roof, f)]) for f in fields)


def field_solid(roof: dict, f: dict, floor: float) -> tuple[list, list]:
    return H.column(field_poly(roof, f), (floor, 0.0, 0.0), [top_plane(roof, f)])


def _roof(b: plan.Builder, roof: dict, r: dict, rect) -> None:
    fields = [f for f in roof["fields"] if f["range"] == r["key"]]
    material = P.COVERINGS[roof["covering"]].material
    if fields and roof["form"] == "flat":
        x0, z0, x1, z1 = rect
        top = max([p["top"] for p in roof["parapets"] if p["range"] == r["key"]] +
                  [H.at(top_plane(roof, f), *f["poly"][0]) for f in fields])
        b.add(f"far/{r['key']}/roof", "far_roof", "box", FAR_ROLE, "far", {"rule": "a flat block to its parapet"},
              ((x0 + x1) / 2, (r["top"] + top) / 2, (z0 + z1) / 2), (x1 - x0, top - r["top"], z1 - z0), group="lid",
              material=material)
        return
    floor = range_floor(roof, r["key"]) if fields else 0.0
    for f in fields:
        b.add_hull(f"far/{r['key']}/{f['key'].rsplit('/', 1)[-1]}", "far_roof", FAR_ROLE, "far",
                   {"rule": "one solid per roof field, down to its range's one floor, stopping at the gable walls",
                    "field": f["key"]}, field_solid(roof, f, floor), group="lid", material=material)


def _thick(roof: dict) -> float:
    return float(P.COVERINGS[roof["covering"]].thick)


def _height(r: dict) -> float:
    return (r["storey"] + r["levels"] - 1) * float(P.LEVEL) + float(P.STOREY)


def _shows(r: dict, rooms: list) -> bool:
    higher = [o["rect"] for o in rooms if _height(o) > _height(r)]
    x0, z0, x1, z1 = r["rect"]
    xs = sorted({x0, x1, *(x for o in higher for x in (o[0], o[2]) if x0 < x < x1)})
    zs = sorted({z0, z1, *(z for o in higher for z in (o[1], o[3]) if z0 < z < z1)})
    return any(not any(o[0] < (a + b) / 2 < o[2] and o[1] < (c + d) / 2 < o[3] for o in higher)
               for a, b in pairwise(xs) for c, d in pairwise(zs))


def far_model(fixture: plan.Fixture, heading: int = 0) -> dict:
    return far_of(fixture, plan.build(fixture, heading))


def far_of(fixture: plan.Fixture, doc: dict) -> dict:
    b = plan.Builder(fixture, doc["heading"], {}, False, doc["inputs"]["floor"])
    roof = doc["roof"]
    if roof is not None:
        frame = Frame(roof["axis"])
        for r in roof["ranges"]:
            rect = _range_rect(frame, r)
            _walls(b, r["key"], rect, r["top"])
            _roof(b, roof, r, rect)
    else:
        for r in doc["rooms"]:
            x0, z0, x1, z1 = r["rect"]
            if r["storey"] < 0 or not (r["top"] or _shows(r, doc["rooms"])):
                continue
            _walls(b, r["key"], (x0, z0, x1, z1), _height(r))
    keep = {"chimney"} | {f"{d['key']}/leaf" for d in doc["doors"] if d["exterior"] and not d["hidden"]}
    for p in doc["placements"]:
        if p["part"] == "chimney" or p["key"] in keep:
            b.add(f"far/{p['key']}", p["part"], p["shape"], p["role"], "far", {"rule": "kept at distance", "near": p["key"]},
                  p["local"]["origin"], p["size"], p["local"]["yaw"], p["local"]["pitch"], material=p["material"])
    return {"fixture": fixture.key, "heading": doc["heading"], "placements": b.placements, "near": doc}


def _box(p: dict):
    ox, oy, oz = p["local"]["origin"]
    sx, sy, sz = p["size"]
    if round(p["local"]["yaw"] / 90) % 2:
        sx, sz = sz, sx
    return ox - sx / 2, oy - sy / 2, oz - sz / 2, ox + sx / 2, oy + sy / 2, oz + sz / 2


def _column_top(near: dict, x: float, z: float) -> float | None:
    tops = [_height(r) for r in near["rooms"]
            if r["storey"] >= 0 and r["rect"][0] < x < r["rect"][2] and r["rect"][1] < z < r["rect"][3]]
    return max(tops) if tops else None


def _grid(x0: float, z0: float, x1: float, z1: float, step: float):
    nx, nz = max(1, int((x1 - x0) / step)), max(1, int((z1 - z0) / step))
    for i in range(nx):
        for j in range(nz):
            yield x0 + (i + 0.5) * (x1 - x0) / nx, z0 + (j + 0.5) * (z1 - z0) / nz


def _inside(roof: dict, f: dict, x: float, z: float) -> bool:
    poly = field_poly(roof, f)
    return len(poly) > 2 and H.contains(poly, x, z, 1e-6)


def _near_roof_top(roof: dict, x: float, z: float) -> float | None:
    tops = []
    for f in roof["fields"]:
        if not _inside(roof, f, x, z):
            continue
        tops.append(H.at(top_plane(roof, f), x, z))
        if roof["form"] == "flat":
            tops += [p["top"] for p in roof["parapets"] if p["range"] == f["range"]]
    return max(tops) if tops else None


def _spans(p: dict, x: float, z: float) -> tuple[float, float] | None:
    if p["shape"] == "hull":
        ox, oy, oz = p["local"]["origin"]
        cut = H.section(p["points"], p["faces"], x - ox, z - oz, 1e-6)
        return None if cut is None else (oy + cut[0], oy + cut[1])
    x0, y0, z0, x1, y1, z1 = _box(p)
    return (y0, y1) if x0 - 1e-6 <= x <= x1 + 1e-6 and z0 - 1e-6 <= z <= z1 + 1e-6 else None


def _closed_to(spans: list[tuple[float, float]]) -> float:
    reach = 0.0
    for lo, hi in sorted(spans):
        if lo > reach + 1e-3:
            break
        reach = max(reach, hi)
    return reach


def _footprint(p: dict):
    if p["shape"] == "box":
        x0, _, z0, x1, _, z1 = _box(p)
        return x0, z0, x1, z1
    ox, _, oz = p["local"]["origin"]
    sx, _, sz = p["size"]
    return ox - sx / 2, oz - sz / 2, ox + sx / 2, oz + sz / 2


def _points(p: dict) -> list:
    ox, oy, oz = p["local"]["origin"]
    return [(q[0] + ox, q[1] + oy, q[2] + oz) for q in p["points"]]


def _range_faults(roof: dict, roofs: list) -> list[str]:
    out = []
    for r in roof["ranges"]:
        own = [p for p in roofs if p["shape"] == "hull" and p["key"].startswith(f"far/{r['key']}/")]
        floors = sorted({round(min(q[1] for q in _points(p)), 3) for p in own})
        if len(floors) > 1:
            out.append(f"{r['key']}: the far roof steps at the ridge, its solids stand on {', '.join(f'{y:.3f}' for y in floors)}")
        for p in own:
            past = [max(a * x + b * z + c for x, _, z in _points(p)) for a, b, c in gable_cuts(roof, r)]
            if any(d > 1e-3 for d in past):
                out.append(f"{p['key']}: the far roof stands {max(past):.3f} past its gable wall")
    return out


def far_faults(far: dict, step: float = 1.0) -> list[str]:
    near, out = far["near"], []
    pieces = [p for p in far["placements"] if p["part"] in ("far_walls", "far_roof")]
    walls = [_box(p) for p in pieces if p["part"] == "far_walls"]
    roofs = [p for p in pieces if p["part"] == "far_roof"]
    roof = near["roof"]
    for r in near["rooms"]:
        if r["storey"] < 0:
            continue
        for x, z in _grid(*r["rect"], step):
            top = _column_top(near, x, z)
            over = [w for w in walls if w[0] - 1e-6 <= x <= w[3] + 1e-6 and w[2] - 1e-6 <= z <= w[5] + 1e-6]
            if not over:
                out.append(f"({x:.2f}, {z:.2f}) of {r['key']} has no far block")
                continue
            if abs(max(w[4] for w in over) - top) > 1e-3 or min(w[1] for w in over) > 1e-3:
                out.append(f"({x:.2f}, {z:.2f}) far block runs {min(w[1] for w in over):.3f} to {max(w[4] for w in over):.3f}, "
                           f"the house 0 to {top:.3f}")
    if roof is not None:
        frame = Frame(roof["axis"])
        for r in roof["ranges"]:
            own = [p for p in pieces if p["key"].startswith(f"far/{r['key']}/")]
            for x, z in _grid(*_range_rect(frame, r), step):
                spans = [s for s in (_spans(p, x, z) for p in own) if s is not None]
                reach = _closed_to(spans)
                if not spans or reach < max(hi for _, hi in spans) - 1e-3:
                    out.append(f"{r['key']}: the far model is open above {reach:.3f} at ({x:.2f}, {z:.2f})")
    for w in walls:
        for x, z in _grid(w[0], w[2], w[3], w[5], step):
            if _column_top(near, x, z) is None:
                out.append(f"a far block stands outside the house at ({x:.2f}, {z:.2f})")
                break
    if roof is not None:
        for f in roof["fields"]:
            for x, z in [q for q in _grid(f["plan"][0], f["plan"][2], f["plan"][1], f["plan"][3], step) if _inside(roof, f, *q)]:
                tops = [s[1] for s in (_spans(p, x, z) for p in roofs) if s is not None]
                surface = _near_roof_top(roof, x, z)
                if not tops:
                    out.append(f"{f['key']}: ({x:.2f}, {z:.2f}) has no far roof")
                elif abs(max(tops) - surface) > FAR_ROOF_TOLERANCE:
                    out.append(f"{f['key']}: the far roof at ({x:.2f}, {z:.2f}) is {max(tops):.3f}, the roof {surface:.3f}")
    if roof is not None and roof["form"] != "flat":
        out += _range_faults(roof, roofs)
    for p in roofs:
        for x, z in _grid(*_footprint(p), step):
            if _spans(p, x, z) is None:
                continue
            surface = None if roof is None else _near_roof_top(roof, x, z)
            if surface is None:
                out.append(f"{p['key']}: the far roof reaches past the house at ({x:.2f}, {z:.2f})")
                break
    kept = {p["source"]["near"] for p in far["placements"] if p["source"].get("near")}
    for d in near["doors"]:
        if d["exterior"] and not d["hidden"] and f"{d['key']}/leaf" not in kept:
            out.append(f"{d['key']}: the entrance is missing at distance")
    if any(p["part"] == "chimney" for p in near["placements"]) and not any(p["part"] == "chimney" for p in far["placements"]):
        out.append("the chimney is missing at distance")
    return out
