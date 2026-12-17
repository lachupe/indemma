from __future__ import annotations

import math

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


def _groups(frame: Frame, roof: dict, r: dict) -> list[dict]:
    fields = [f for f in roof["fields"] if f["range"] == r["key"]]
    if not fields or roof["form"] == "flat":
        return []
    groups: dict[tuple, list[dict]] = {}
    for g in fields:
        lo, hi = (g["plan"][2], g["plan"][3]) if roof["axis"] == "x" else (g["plan"][0], g["plan"][1])
        groups.setdefault((round(min(lo, hi), 4), round(max(lo, hi), 4), g["ridge"]), []).append(g)
    out = []
    for (v_lo, v_hi, ridge), group in sorted(groups.items()):
        tan = group[0]["tan"]
        ridge_y = group[0]["ridge_y"] + _thick(roof) / math.cos(math.atan(tan))
        out.append({"v": (v_lo, v_hi), "ridge": ridge, "ridge_y": ridge_y,
                    "base": ridge_y - max(abs(v_lo - ridge), abs(v_hi - ridge)) * tan,
                    "u": (min(g["u"][0] for g in group), max(g["u"][1] for g in group))})
    return out


def _closed_top(r: dict, groups: list[dict]) -> float:
    if not groups or min(g["base"] for g in groups) <= r["top"]:
        return r["top"]
    (u0, u1), (v0, v1) = r["u"], r["v"]
    if any(g["u"][0] > u0 + 1e-6 or g["u"][1] < u1 - 1e-6 for g in groups):
        return r["top"]
    reach = sorted((max(g["v"][0], v0), min(g["v"][1], v1)) for g in groups)
    at = v0
    for lo, hi in reach:
        if lo > at + 1e-6:
            return r["top"]
        at = max(at, hi)
    return min(g["base"] for g in groups) if at >= v1 - 1e-6 else r["top"]


def _under_top(b: plan.Builder, r: dict, rect, groups: list[dict], roof: dict) -> float:
    top = _closed_top(r, groups)
    if top > r["top"] + 1e-6:
        x0, z0, x1, z1 = rect
        b.add(f"far/{r['key']}/under", "far_roof", "box", FAR_ROLE, "far", {"rule": "closes the wall top to a roof flush on every side"},
              ((x0 + x1) / 2, (r["top"] + top) / 2, (z0 + z1) / 2), (x1 - x0, top - r["top"], z1 - z0), group="lid",
              material=P.COVERINGS[roof["covering"]].material)
    return top


def _roof(b: plan.Builder, frame: Frame, roof: dict, r: dict, rect, groups: list[dict], top: float) -> None:
    fields = [f for f in roof["fields"] if f["range"] == r["key"]]
    if not fields:
        return
    material = P.COVERINGS[roof["covering"]].material
    x0, z0, x1, z1 = rect
    if roof["form"] == "flat":
        top = max([p["top"] for p in roof["parapets"] if p["range"] == r["key"]] + [_field_top(f, f["plan"][0], f["plan"][2], _thick(roof)) for f in fields])
        b.add(f"far/{r['key']}/roof", "far_roof", "box", FAR_ROLE, "far", {"rule": "a flat block to its parapet"},
              ((x0 + x1) / 2, (r["top"] + top) / 2, (z0 + z1) / 2), (x1 - x0, top - r["top"], z1 - z0), group="lid",
              material=material)
        return
    for i, g in enumerate(groups):
        (v_lo, v_hi), ridge, ridge_y, base = g["v"], g["ridge"], g["ridge_y"], g["base"]
        lo_u, hi_u = g["u"]
        width = v_hi - v_lo
        x, z = frame.xz((lo_u + hi_u) / 2, (v_lo + v_hi) / 2)
        b.add(f"far/{r['key']}/roof-{i}", "far_roof", "prism", FAR_ROLE, "far", {"rule": "one roof prism per roof side"},
              (x, (base + ridge_y) / 2, z), (width, ridge_y - base, hi_u - lo_u), 90.0 + frame.turn, group="lid",
              apex=round((v_hi - ridge) / width, 6), material=material)
        if base <= top + 1e-6:
            continue
        ua, va = frame.xz(max(lo_u, r["u"][0]), max(v_lo, r["v"][0]))
        ub, vb = frame.xz(min(hi_u, r["u"][1]), min(v_hi, r["v"][1]))
        fx0, fz0, fx1, fz1 = max(min(ua, ub), x0), max(min(va, vb), z0), min(max(ua, ub), x1), min(max(va, vb), z1)
        if fx1 - fx0 <= 1e-6 or fz1 - fz0 <= 1e-6:
            continue
        b.add(f"far/{r['key']}/roof-{i}-under", "far_roof", "box", FAR_ROLE, "far", {"rule": "closes the wall top to the roof"},
              ((fx0 + fx1) / 2, (top + base) / 2, (fz0 + fz1) / 2), (fx1 - fx0, base - top, fz1 - fz0), group="lid",
              material=material)


def _thick(roof: dict) -> float:
    return float(P.COVERINGS[roof["covering"]].thick)


def far_model(fixture: plan.Fixture, heading: int = 0) -> dict:
    return far_of(fixture, plan.build(fixture, heading))


def far_of(fixture: plan.Fixture, doc: dict) -> dict:
    b = plan.Builder(fixture, doc["heading"], {}, False, doc["inputs"]["floor"])
    roof = doc["roof"]
    if roof is not None:
        frame = Frame(roof["axis"])
        for r in roof["ranges"]:
            rect = _range_rect(frame, r)
            groups = _groups(frame, roof, r)
            _walls(b, r["key"], rect, r["top"])
            _roof(b, frame, roof, r, rect, groups, _under_top(b, r, rect, groups, roof))
    else:
        tops = [r for r in doc["rooms"] if r["top"]]
        for r in tops:
            x0, z0, x1, z1 = r["rect"]
            top = (r["storey"] + r["levels"] - 1) * float(P.LEVEL) + float(P.STOREY)
            if r["storey"] < 0:
                continue
            _walls(b, r["key"], (x0, z0, x1, z1), top)
    keep = {"chimney"} | {f"{d['key']}/leaf" for d in doc["doors"] if d["exterior"] and not d["hidden"]}
    for p in doc["placements"]:
        if p["part"] == "chimney" or p["key"] in keep:
            b.add(f"far/{p['key']}", p["part"], p["shape"], p["role"], "far", {"rule": "kept at distance", "near": p["key"]},
                  p["local"]["origin"], p["size"], p["local"]["yaw"], p["local"]["pitch"], material=p["material"])
    return {"fixture": fixture.key, "heading": doc["heading"], "placements": b.placements, "near": doc}


def _prism_top(p: dict, x: float, z: float) -> float | None:
    ox, oy, oz = p["local"]["origin"]
    sx, sy, sz = p["size"]
    yaw = math.radians(p["local"]["yaw"])
    dx, dz = math.cos(yaw), -math.sin(yaw)
    s = (x - ox) * dx + (z - oz) * dz
    w = (x - ox) * -dz + (z - oz) * dx
    if abs(s) > sx / 2 + 1e-6 or abs(w) > sz / 2 + 1e-6:
        return None
    ax = -sx / 2 + p.get("apex", 0.5) * sx
    if s <= ax:
        rise = 1.0 if ax + sx / 2 <= 1e-9 else (s + sx / 2) / (ax + sx / 2)
    else:
        rise = 1.0 if sx / 2 - ax <= 1e-9 else (sx / 2 - s) / (sx / 2 - ax)
    return oy - sy / 2 + sy * rise


def _field_top(f: dict, x: float, z: float, thick: float) -> float | None:
    x0, x1, z0, z1 = f["plan"]
    if not (min(x0, x1) - 1e-6 <= x <= max(x0, x1) + 1e-6 and min(z0, z1) - 1e-6 <= z <= max(z0, z1) + 1e-6):
        return None
    v = z if f["axis"] == "x" else x
    return f["ridge_y"] - abs(v - f["ridge"]) * f["tan"] + thick / math.cos(math.atan(f["tan"]))


def _box(p: dict):
    ox, oy, oz = p["local"]["origin"]
    sx, sy, sz = p["size"]
    if round(p["local"]["yaw"] / 90) % 2:
        sx, sz = sz, sx
    return ox - sx / 2, oy - sy / 2, oz - sz / 2, ox + sx / 2, oy + sy / 2, oz + sz / 2


def _column_top(near: dict, x: float, z: float) -> float | None:
    tops = [(r["storey"] + r["levels"] - 1) * float(P.LEVEL) + float(P.STOREY) for r in near["rooms"]
            if r["storey"] >= 0 and r["rect"][0] < x < r["rect"][2] and r["rect"][1] < z < r["rect"][3]]
    return max(tops) if tops else None


def _grid(x0: float, z0: float, x1: float, z1: float, step: float):
    nx, nz = max(1, int((x1 - x0) / step)), max(1, int((z1 - z0) / step))
    for i in range(nx):
        for j in range(nz):
            yield x0 + (i + 0.5) * (x1 - x0) / nx, z0 + (j + 0.5) * (z1 - z0) / nz


def _near_roof_top(roof: dict, x: float, z: float) -> float | None:
    tops = []
    for f in roof["fields"]:
        t = _field_top(f, x, z, _thick(roof))
        if t is None:
            continue
        tops.append(t)
        if roof["form"] == "flat":
            tops += [p["top"] for p in roof["parapets"] if p["range"] == f["range"]]
    return max(tops) if tops else None


def _spans(p: dict, x: float, z: float) -> tuple[float, float] | None:
    if p["shape"] == "prism":
        top = _prism_top(p, x, z)
        return None if top is None else (p["local"]["origin"][1] - p["size"][1] / 2, top)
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
    yaw = math.radians(p["local"]["yaw"])
    hx = abs(math.cos(yaw)) * sx / 2 + abs(math.sin(yaw)) * sz / 2
    hz = abs(math.sin(yaw)) * sx / 2 + abs(math.cos(yaw)) * sz / 2
    return ox - hx, oz - hz, ox + hx, oz + hz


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
            for x, z in _grid(f["plan"][0], f["plan"][2], f["plan"][1], f["plan"][3], step):
                tops = [s[1] for s in (_spans(p, x, z) for p in roofs) if s is not None]
                surface = _near_roof_top(roof, x, z)
                if not tops:
                    out.append(f"{f['key']}: ({x:.2f}, {z:.2f}) has no far roof")
                elif abs(max(tops) - surface) > FAR_ROOF_TOLERANCE:
                    out.append(f"{f['key']}: the far roof at ({x:.2f}, {z:.2f}) is {max(tops):.3f}, the roof {surface:.3f}")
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
