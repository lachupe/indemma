"""FIX.1773: the back of a closed side's bank. A dry room's stand box keeps its land from the bank pass (water_bake.closed_side_banks()),
and began one point behind the bank's crest: the crest stood there as a row of straight-edged shards. Behind each bank the land now comes down
by no more than the bank's own fall, into the box as far as it has to; the room's middle and the lines of its exits keep their
height. Only raises."""
from __future__ import annotations

import numpy as np

from bake.shared import exit_rule
from bake.shared.common import f16_up
from bake.water import water_ends

AWAY = {"north": (-1, 0), "south": (1, 0), "west": (0, -1), "east": (0, 1)}
STAND_RIM = 1
TOUCH = 0.0625


def fall_step():
    """The most a bank comes down from one point to the next away from the water: CLOSED_BANK over CLOSED_FALL."""
    from bake.water import water_bake as W
    return W.water_verdict.CLOSED_BANK * W.UNIT / W.CLOSED_FALL


def _crests(shape, box, plates, doc, levels):
    """(room, side, level, J, I) of each listed closed side: the points just across the water room's plate."""
    from bake.water import water_verdict as V
    open_at = {}
    for rid, side, perp in doc.get("open_corners") or []:
        open_at.setdefault((str(rid), side), set()).add(perp)
    rows, columns = shape
    for rid, side in V.listed_sides(doc):
        plate, reach = plates.get(rid), (doc.get("rooms") or {}).get(rid)
        if plate is None or reach is None or not (0 < int(reach) < len(levels)):
            continue
        strip = water_ends.strip_across(shape, box, plate, side, open_at.get((rid, side), ()))
        if strip is not None:
            yield rid, side, float(levels[int(reach)]), strip[0], strip[1]


def _middles(box, plates, doc, exits):
    """{cell (x, y): (the middle in points, [the lines from it to the sides with an exit])} of the dry rooms."""
    from bake.water import water_bake as W
    out = {}
    for rid, plate in plates.items():
        c = plate.get("c")
        if not c or rid in (doc.get("rooms") or {}):
            continue
        ci, cj = (c[0] - box["west"] + 0.5) * W.FINE - 0.5, (box["north"] + 0.5 - c[1]) * W.FINE - 0.5
        lines = [(ci, cj, ci + di * W.FINE / 2.0, cj + dj * W.FINE / 2.0) for side, (dj, di) in AWAY.items() if side in (exits or {}).get(rid, ())]
        out.setdefault((int(round(c[0])), int(round(c[1]))), ((ci, cj), lines))
    return out


def _kept_middle(i, j, box, middles):
    from bake.water import water_bake as W
    cell = (int(round((i + 0.5) / W.FINE - 0.5 + box["west"])), int(round(box["north"] + 0.5 - (j + 0.5) / W.FINE)))
    if cell not in middles:
        return False
    (ci, cj), lines = middles[cell]
    if np.hypot(i - ci, j - cj) * W.UNIT <= W.CLOSED_HOLD_DISC:
        return True
    return bool(lines) and bool(W._near_segments(np.float64(i), np.float64(j), lines, W.water_verdict.CHANNEL_HALF / W.UNIT))


def owed(land, box, plates, doc, levels, cores, exits=None, wet=None, keep=None):
    """The backs `land` still owes: ({(j, i): height}, [(room, side, points of the side whose bank ends abruptly)], {(room, side) whose back
    stops at a middle or an exit's line}). `cores` are the dry rooms' (i0, i1, j0, j1), `exits` {room: the sides with an exit}."""
    from bake.water import water_bake as W
    from bake.water import water_verdict as V
    rows, columns = land.shape
    stand = np.zeros(land.shape, bool)
    for i0, i1, j0, j1 in cores:
        stand[max(j0 - STAND_RIM, 0):max(j1 + STAND_RIM + 1, 0), max(i0 - STAND_RIM, 0):max(i1 + STAND_RIM + 1, 0)] = True
    middles, fall = _middles(box, plates, doc, exits), fall_step()
    need, bare, stopped = {}, [], set()
    for rid, side, level, J, I in _crests(land.shape, box, plates, doc, levels):
        low = level + V.CLOSED_BANK - V.step_of(level + V.CLOSED_BANK)
        high = level + V.CLOSED_BANK * (1.0 + W.CLOSED_CREST) + W.water_verdict.step_of(level + V.CLOSED_BANK)
        dj, di = AWAY[side]
        lacking = 0
        for j0, i0 in zip(J.tolist(), I.tolist()):
            top = float(land[j0, i0])
            if not low <= top <= high:
                continue
            raised = False
            for d in range(1, 2 * W.FINE):
                j, i = j0 + dj * d, i0 + di * d
                if not (0 <= j < rows and 0 <= i < columns):
                    break
                floor, under = top - fall, float(land[j, i])
                if under >= floor - TOUCH:
                    if not low <= under <= high:
                        break
                    top = under
                    continue
                if not stand[j, i] or under <= level - V.DROP_MOST or (wet is not None and wet[j, i]) or (keep is not None and keep[j, i]):
                    break
                if _kept_middle(i, j, box, middles):
                    stopped.add((rid, side))
                    break
                need[(j, i)] = max(need.get((j, i), under), float(f16_up(floor)))
                top, raised = floor, True
            lacking += raised
        if lacking:
            bare.append((rid, side, int(lacking)))
    return need, bare, stopped


def raise_backs(land, box, plates, doc, levels, cores, exits=None, wet=None, keep=None):
    """owed() laid on `land` (in place): {"points", "largest", "sides": the sides that lacked one, "stopped": those a middle or an exit cut short}."""
    need, bare, stopped = owed(land, box, plates, doc, levels, cores, exits, wet, keep)
    largest = 0.0
    for (j, i), height in need.items():
        largest = max(largest, height - float(land[j, i]))
        land[j, i] = height
    return {"points": len(need), "largest": round(largest, 3), "sides": len(bare),
            "stopped": [list(s) for s in sorted(stopped, key=lambda rs: (int(rs[0]), rs[1]))]}


def exit_sides(rooms):
    """{room: the sides with a way out that leads somewhere} of the surface inputs' map."""
    return {rid: {d for d, targets, flags in r.get("exits") or () if targets and exit_rule.is_exit(flags)} for rid, r in (rooms or {}).items()}
