from __future__ import annotations

GATES = {"11543": "north"}
KIND = "gate_tower"
LEAF = "timber_gate"
FOOT = ((10.6, 9.6), (15.1, 3.3))
LEGS = {"inner": 3.2, "outer": 11.4, "deep": 12.0}
PASSAGE = {"half": 3.6, "soffit": [[0.0, 9.19], [1.0, 9.08], [2.0, 8.6], [2.5, 8.15], [3.0, 7.55], [3.4, 6.4]]}


def holds(room, side):
    return GATES.get(str(room)) == side


def way(record):
    return bool(record.get("door")) and any(holds(record.get(f, ""), str(record.get("dir_" + f, ""))) for f in ("a", "b"))


def frame():
    return {"kind": KIND, "file": "", "piece": KIND, "passage": {"half": PASSAGE["half"], "soffit": [list(p) for p in PASSAGE["soffit"]]}, "legs": dict(LEGS)}


def covered(tower, x, y, dx, dy):
    X, Y, along_x, along_y, out_x, out_y = tower
    start = ((x - X) * along_x + (y - Y) * along_y, (x - X) * out_x + (y - Y) * out_y)
    step = (dx * along_x + dy * along_y, dx * out_x + dy * out_y)
    spans = []
    for halves in FOOT:
        lo, hi = float("-inf"), float("inf")
        for at, move, half in zip(start, step, halves):
            if abs(move) < 1e-9:
                if abs(at) >= half:
                    lo, hi = 1.0, 0.0
                continue
            ends = sorted(((-half - at) / move, (half - at) / move))
            lo, hi = max(lo, ends[0]), min(hi, ends[1])
        if hi - lo > 1e-6:
            spans.append((lo, hi))
    if not spans:
        return []
    spans.sort()
    out = [spans[0]]
    for lo, hi in spans[1:]:
        if lo <= out[-1][1] + 1e-6:
            out[-1] = (out[-1][0], max(out[-1][1], hi))
        else:
            out.append((lo, hi))
    return out


def inside(tower, x, y):
    return any(lo < 0.0 < hi for lo, hi in covered(tower, x, y, 1.0, 0.0))
