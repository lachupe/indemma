from __future__ import annotations

import math

from tools.house_lab import plan as plan_mod
from tools.house_lab.wall_fit import coverage_faults, fit_run

JOINT_TOLERANCE = 0.001
SOLID_ROLES = ("exterior", "interior", "frame", "solid")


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
    runs = doc["runs"]
    out = []
    if len(runs) < 2 or not all(all(r["ends"]) for r in runs):
        return out
    for a, b in zip(runs, runs[1:] + runs[:1]):
        gap = math.dist(a["end"], b["start"])
        if gap > JOINT_TOLERANCE:
            out.append(f"{a['key']} ends {gap:.4f} from {b['key']}'s start")
        turn = (b["yaw"] - a["yaw"]) % 360
        if abs(turn - 90) > 1e-6:
            out.append(f"{a['key']} -> {b['key']} turns {turn} degrees, not one corner")
    corners = [p for p in doc["placements"] if p["part"] == "corner_post" and p["role"] == "solid"]
    if len(corners) != len(runs):
        out.append(f"{len(corners)} corner posts for {len(runs)} corners")
    return out


def coverage(fixture) -> list[str]:
    out = []
    for r in fixture.runs:
        result = fit_run(r.name, r.length, list(r.apertures), r.ends)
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
