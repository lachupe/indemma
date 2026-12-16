from __future__ import annotations

import math

from tools.house_lab import plan as plan_mod
from tools.house_lab.wall_fit import coverage_faults, fit

JOINT_TOLERANCE = 0.001
SOLID_ROLES = ("exterior", "interior", "frame", "solid", "furnishing")


def aabb(p: dict) -> tuple[list[float], list[float]] | None:
    if p["shape"] != "box" or abs(p["pitch"]) > 1e-9 or p["yaw"] % 90 > 1e-9:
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
        if d <= 1e-6:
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
        want = {"outside": 90, "inside": 270}.get(b["ends"][0])
        if want is None or abs(turn - want) > 1e-6:
            out.append(f"{a['key']} -> {b['key']} turns {turn} degrees at a corner marked {b['ends'][0]}")
    posts = [p for p in doc["placements"] if p["part"] == "corner_post" and p["role"] == "solid"]
    if runs and len(posts) != len(runs):
        out.append(f"{len(posts)} corner posts for {len(runs)} corners")
    return out


def coverage(fixture) -> list[str]:
    out = []
    for r in fixture.runs:
        result = fit(r.name, r.length, list(r.apertures), r.ends)
        if result.ok:
            out.extend(coverage_faults(result))
    if fixture.rooms:
        from tools.house_lab.footprint import derive
        lines, _ = derive(list(fixture.rooms), list(fixture.shared), list(fixture.openings))
        for result in plan_mod._fits(lines).values():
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
        for name, found in (("overlaps", solid_overlaps(doc)), ("clear", clear_faults(doc)), ("loop", loop_faults(doc))):
            if found:
                faults[f"heading {h} {name}"] = found
    cover = coverage(fixture)
    if cover:
        faults["coverage"] = cover
    return faults
