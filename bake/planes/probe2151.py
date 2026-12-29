import numpy as np

from bake.planes import mouth_body

ROOM, SIDE, NAMED = "111495", "s", "111495:south"
ROWS, COLUMNS = range(1990, 1997), range(7583, 7594)
STATE = {}


def ours(m):
    return str(m["room"]) == ROOM and m["side"] in (SIDE, "south")


def say(*parts):
    print("P2151", *parts, flush=True)


def window(fine):
    for j in ROWS:
        say("  j %d  " % j + " ".join("%6.2f" % fine[j, i] for i in COLUMNS))


def pair(land, footprint, outside_walled, j0, i0):
    best = {}
    for dj, di in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        for j, i in zip(*np.nonzero(footprint)):
            y, x = j + dj, i + di
            if 0 <= y < land.shape[0] and 0 <= x < land.shape[1] and not footprint[y, x] and not outside_walled[y, x]:
                d = float(land[j, i]) - float(land[y, x])
                for name, v in (("up", d), ("down", -d)):
                    if name not in best or v > best[name][0]:
                        best[name] = (v, (int(j + j0), int(i + i0)), round(float(land[j, i]), 2), (int(y + j0), int(x + i0)), round(float(land[y, x]), 2))
    return best


def measure(label, land, mask, stood, part, floor, j0, i0):
    canyon = mouth_body.canyon_rim(part, floor) if part is not None and part.any() and floor is not None else {}
    up, down = mouth_body.mouth_rim(land, mask, stood, None, **canyon)
    walled = stood.copy() if stood is not None else np.zeros(mask.shape, bool)
    if "walled" in canyon:
        walled |= canyon["walled"]
    inner = mask if stood is None else mask & ~stood
    say(label, "up %.3f down %.3f" % (up, down), "pair", pair(land, inner, walled, j0, i0))


def unrun(text, j0, i0, shape):
    mask = np.zeros(shape, bool)
    for run in (text or "").split():
        j, span = run.split(":")
        a, b = (int(v) for v in span.split("-"))
        if 0 <= int(j) - j0 < shape[0]:
            mask[int(j) - j0, max(a - i0, 0):max(b - i0, 0)] = True
    return mask


def at(stage, fine):
    if fine is None or fine.shape[0] <= max(ROWS) or fine.shape[1] <= max(COLUMNS):
        return
    say("STAGE", stage)
    window(fine)
    if "win" not in STATE:
        return
    j0, j1, i0, i1 = STATE["win"]
    measure("  rim of the stored footprint:", fine[j0:j1, i0:i1], STATE["mask"], STATE["stood"], STATE["part"], STATE["floor"], j0, i0)


def committed(win, row, footprint, part, floor, fine):
    j0, j1, i0, i1 = win
    pts = np.nonzero(footprint)
    a, b = max(pts[0].min() - 1, 0), pts[0].max() + 2
    c, d = max(pts[1].min() - 1, 0), pts[1].max() + 2
    box = (j0 + a, j0 + b, i0 + c, i0 + d)
    shape = (box[1] - box[0], box[3] - box[2])
    STATE.update(win=box, mask=footprint[a:b, c:d].copy(), floor=floor if np.isscalar(floor) else None,
                 stood=unrun(row.get("stood"), box[0], box[2], shape), part=None if part is None else part[a:b, c:d].copy())
    say("row", {k: row.get(k) for k in ("seat", "unseated", "unlaid", "framed", "run", "rim_margin")})
    say("footprint", row.get("footprint"))
    say("stood", row.get("stood"), "canyon", row.get("canyon"), "floor", floor if np.isscalar(floor) else np.unique(floor))
    at("mouth_land: right after this mouth is committed", fine)


def stored(label, doc, fine):
    say("STAGE", label)
    window(fine)
    text = (doc.get("laid") or {}).get(NAMED)
    say("laid", text, "stood", (doc.get("stood") or {}).get(NAMED), "canyon", (doc.get("canyon") or {}).get(NAMED))
    if not text:
        return
    j0, i0 = 1980, 7575
    shape = (30, 30)
    part = np.zeros(shape, np.int8)
    for k, runs in ((doc.get("canyon") or {}).get(NAMED) or {}).items():
        part[unrun(runs, j0, i0, shape)] = int(k)
    measure("  rim as the verify reads it:", fine[j0:j0 + 30, i0:i0 + 30], unrun(text, j0, i0, shape),
            unrun((doc.get("stood") or {}).get(NAMED), j0, i0, shape), part, STATE.get("floor"), j0, i0)


def lay_time(win, footprint_final, mine, up, down, up_most, down_most, seat):
    j0, _, i0, _ = win
    say("lay-time: chosen seat", seat, "up %.3f down %.3f" % (up, down), "allowed", (up_most, down_most))
    if footprint_final is None:
        return
    for name, mask in (("in lay-time mine only", mine & ~footprint_final), ("in stored footprint only", footprint_final & ~mine)):
        say("lay-time vs stored:", name, int(mask.sum()), [(int(j + j0), int(i + i0)) for j, i in zip(*np.nonzero(mask))][:60])
