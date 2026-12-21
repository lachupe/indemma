from __future__ import annotations

from itertools import pairwise

from bake.inputs.curtain_spec import SIDES, number


def fault(row):
    """Why a row's `waterway` is refused ("" when sound). The same rule as GemSchema._waterway_fault()."""
    spec = row["waterway"]
    if not isinstance(spec, dict) or not number(spec.get("width")) or spec["width"] <= 0 or row.get("turn", 0) != 0:
        return "waterway needs a positive width and unturned bed"
    if any(not isinstance(spec.get(k), str) or not spec[k] for k in ("inlet", "outlet")):
        return "waterway needs two ends"
    path = spec.get("path")
    if not isinstance(path, list) or len(path) < 4 or any(
            not isinstance(p, list) or len(p) != 2 or not all(map(number, p)) for p in path) or any(
            a == b for a, b in pairwise(path)):
        return "invalid waterway path"
    openings = spec.get("openings")
    if not isinstance(openings, list) or len(openings) < 2 or not all(isinstance(o, dict) for o in openings):
        return "waterway needs two openings"
    at = [o.get("vertex") for o in openings]
    if any(type(i) is not int for i in at) or at != sorted(set(at)) or not 0 < at[0] or at[-1] >= len(path) - 1:
        return "invalid waterway opening positions"
    for o in openings:
        if o.get("side") not in SIDES or not number(o.get("crown")) or o["crown"] <= 0:
            return "waterway opening needs a side and a crown"
        if "portal" in o and (not isinstance(o["portal"], str) or not o["portal"]):
            return "waterway opening portal is not a room"
    return ""
